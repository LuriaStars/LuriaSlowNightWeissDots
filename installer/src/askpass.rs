//! sudo password helper over a private unix socket.
//!
//! The window holds the password in memory and serves it on a socket in
//! $XDG_RUNTIME_DIR (a folder only this user can open) with owner-only
//! permissions. sudo is pointed at this same binary via SUDO_ASKPASS; started
//! that way it finds the socket in LSND_ASKPASS_SOCK, prints the password and
//! exits. Nothing is written to disk, and the socket is removed on close.
//!
//! The socket's permissions only keep other users out. Everything the install
//! runs (makepkg, PKGBUILDs, post-install hooks) is this same user, so each
//! connection is also checked with SO_PEERCRED: the password is only written
//! to our own helper binary, running as us, whose parent is sudo running as
//! root. Anything else gets an empty answer. The binary is matched by file
//! (device + inode), not by path: target/release is ours to write, so a path
//! can be renamed away and refilled with something else.
//!
//! This keeps out processes that merely connect. It can't keep out a process
//! that can start sudo itself: that gets root, and with root, anything. The
//! README says so; the only real guard there is not answering sudo at all.
//!
//! The password is checked with unix_chkpwd before sudo ever sees it. A wrong
//! password tried through sudo counts toward Arch's pam_faillock lockout
//! (3 failures = 10 minutes locked) -- and sudo's own retry counts again --
//! while unix_chkpwd checks it without touching that counter.

use std::io::{Read, Write};
use std::os::fd::AsRawFd;
use std::os::unix::fs::{MetadataExt, PermissionsExt};
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex, OnceLock};

use tokio::io::AsyncWriteExt;

pub const SOCK_ENV: &str = "LSND_ASKPASS_SOCK";
const SOCK_PREFIX: &str = "lsnd-askpass-";

/// If this process was started by sudo as the askpass helper, answer and
/// return true (the caller must then exit without opening a window).
pub fn run_as_helper() -> bool {
    let Some(sock) = std::env::var_os(SOCK_ENV) else {
        return false;
    };
    let mut password = String::new();
    if let Ok(mut stream) = UnixStream::connect(sock) {
        let _ = stream.read_to_string(&mut password);
    }
    if password.is_empty() {
        // Nothing to give: failing makes sudo stop instead of retrying
        std::process::exit(1);
    }
    println!("{password}");
    true
}

pub struct Server {
    path: PathBuf,
    password: Arc<Mutex<String>>,
}

impl Server {
    fn start() -> std::io::Result<Self> {
        // /proc/self/exe follows to the running file, even if its path moves
        Self::start_for(PathBuf::from("/proc/self/exe"))
    }

    /// `helper_exe` is the binary sudo will run as the askpass helper (this
    /// one; the tests point it at the built installer).
    fn start_for(helper_exe: PathBuf) -> std::io::Result<Self> {
        let path = runtime_dir().join(format!("{SOCK_PREFIX}{}.sock", std::process::id()));
        let _ = std::fs::remove_file(&path);
        let listener = UnixListener::bind(&path)?;
        std::fs::set_permissions(&path, std::fs::Permissions::from_mode(0o600))?;

        let password = Arc::new(Mutex::new(String::new()));
        let served = Arc::clone(&password);
        std::thread::spawn(move || {
            let exe = std::fs::metadata(&helper_exe).ok().map(|m| (m.dev(), m.ino()));
            for mut stream in listener.incoming().flatten() {
                if !exe.is_some_and(|exe| peer_is_helper_under_sudo(&stream, exe)) {
                    continue; // dropping the stream answers with nothing
                }
                let pw = served.lock().map(|p| p.clone()).unwrap_or_default();
                let _ = stream.write_all(pw.as_bytes());
            }
        });
        Ok(Self { path, password })
    }

    fn set(&self, pw: &str) {
        if let Ok(mut p) = self.password.lock() {
            *p = pw.to_owned();
        }
    }

    pub fn path(&self) -> &Path {
        &self.path
    }
}

/// The kernel's record of who connected (taken at connect time, so it can't be
/// spoofed by the peer). True only for: our own binary, same uid as us, whose
/// parent process is `sudo` with effective uid 0. Only root can produce a
/// parent with euid 0, so a user process can't fake the sudo half; and the
/// helper half rules out a script that simply connects to the socket.
fn peer_is_helper_under_sudo(stream: &UnixStream, our_exe: (u64, u64)) -> bool {
    let mut cred = libc::ucred { pid: 0, uid: 0, gid: 0 };
    let mut len = std::mem::size_of::<libc::ucred>() as libc::socklen_t;
    // SAFETY: getsockopt writes at most `len` bytes into `cred`
    let rc = unsafe {
        libc::getsockopt(
            stream.as_raw_fd(),
            libc::SOL_SOCKET,
            libc::SO_PEERCRED,
            (&raw mut cred).cast(),
            &mut len,
        )
    };
    if rc != 0 || cred.pid <= 0 || cred.uid != unsafe { libc::getuid() } {
        return false;
    }
    let proc = PathBuf::from(format!("/proc/{}", cred.pid));
    // Our own binary: the same file (device + inode), wherever its path is now
    let Ok(exe) = std::fs::metadata(proc.join("exe")) else { return false };
    if (exe.dev(), exe.ino()) != our_exe {
        return false;
    }
    let Some(ppid) = parent_pid(&proc) else { return false };
    // /proc/<sudo>/exe isn't readable (root process), but status is
    let Ok(status) = std::fs::read_to_string(format!("/proc/{ppid}/status")) else {
        return false;
    };
    let field = |key: &str| {
        status.lines().find_map(|l| l.strip_prefix(key)).map(|v| v.trim().to_owned())
    };
    let name_is_sudo = field("Name:").as_deref() == Some("sudo");
    // Uid: real effective saved fs
    let euid_is_root = field("Uid:")
        .and_then(|v| v.split_whitespace().nth(1).map(|e| e == "0"))
        .unwrap_or(false);
    name_is_sudo && euid_is_root
}

/// Field 4 of /proc/<pid>/stat. The command name (field 2) may hold spaces
/// and parentheses, so parse after the last ')'.
fn parent_pid(proc: &Path) -> Option<i32> {
    let stat = std::fs::read_to_string(proc.join("stat")).ok()?;
    let rest = &stat[stat.rfind(')')? + 1..];
    rest.split_whitespace().nth(1)?.parse().ok()
}

fn runtime_dir() -> PathBuf {
    std::env::var_os("XDG_RUNTIME_DIR").map(PathBuf::from).unwrap_or_else(std::env::temp_dir)
}

/// Sockets left by installers that didn't close cleanly (killed, crashed).
/// Called at startup, before any socket of our own exists.
pub fn remove_stale_sockets() {
    let dir = runtime_dir();
    let Ok(entries) = std::fs::read_dir(&dir) else { return };
    for entry in entries.flatten() {
        let name = entry.file_name().to_string_lossy().into_owned();
        let Some(pid) = name.strip_prefix(SOCK_PREFIX).and_then(|s| s.strip_suffix(".sock")) else {
            continue;
        };
        if !Path::new("/proc").join(pid).exists() {
            let _ = std::fs::remove_file(entry.path());
        }
    }
}

static SERVER: OnceLock<Option<Server>> = OnceLock::new();

/// The process-wide helper socket, started on first use.
pub fn server() -> Option<&'static Server> {
    SERVER.get_or_init(|| Server::start().ok()).as_ref()
}

/// Forget the password and remove the socket. Statics are never dropped, so
/// this runs explicitly when the window closes.
pub fn shutdown() {
    if let Some(Some(server)) = SERVER.get() {
        server.set("");
        let _ = std::fs::remove_file(server.path());
    }
}

/// Environment that routes sudo (and the AUR helper's sudo) through us.
pub fn sudo_env() -> Vec<(String, String)> {
    let (Some(server), Ok(exe)) = (server(), std::env::current_exe()) else {
        return Vec::new();
    };
    vec![
        ("SUDO_ASKPASS".into(), exe.to_string_lossy().into_owned()),
        (SOCK_ENV.into(), server.path().to_string_lossy().into_owned()),
    ]
}

pub enum Verify {
    Ok,
    Wrong,
    /// Couldn't check at all (no unix_chkpwd, no socket, ...)
    Unavailable(String),
}

/// Checks the password with unix_chkpwd, pam_unix's own helper, which never
/// counts toward the faillock lockout. If it's right, it's kept for sudo.
pub async fn verify(pw: &str) -> Verify {
    let Some(server) = server() else {
        return Verify::Unavailable("couldn't create the password socket".into());
    };
    let user = std::env::var("USER").unwrap_or_default();
    let child = tokio::process::Command::new("/usr/bin/unix_chkpwd")
        .args([user.as_str(), "nullok"])
        .stdin(std::process::Stdio::piped())
        .stdout(std::process::Stdio::null())
        .stderr(std::process::Stdio::null())
        .spawn();
    let mut child = match child {
        Ok(c) => c,
        Err(e) => return Verify::Unavailable(format!("couldn't run unix_chkpwd: {e}")),
    };
    // unix_chkpwd reads one NUL-terminated password from stdin
    if let Some(mut stdin) = child.stdin.take() {
        let mut input = pw.as_bytes().to_vec();
        input.push(0);
        let _ = stdin.write_all(&input).await;
    }
    match child.wait().await.map(|s| s.code()) {
        Ok(Some(0)) => {
            server.set(pw);
            Verify::Ok
        }
        Ok(Some(_)) => {
            server.set("");
            Verify::Wrong
        }
        _ => Verify::Unavailable("unix_chkpwd didn't finish".into()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The leak this module used to have: any process of this user could
    /// connect and read the password. A plain connect must now get nothing.
    #[test]
    fn plain_connect_gets_nothing() {
        let server = Server::start().expect("socket");
        server.set("hunter2");
        let mut got = String::new();
        UnixStream::connect(server.path()).unwrap().read_to_string(&mut got).unwrap();
        let _ = std::fs::remove_file(server.path());
        assert_eq!(got, "");
    }

    /// Rename-and-replace: a different file at the helper's old path must not
    /// count as the helper (the path-based check let it through).
    #[test]
    fn replaced_binary_is_not_the_helper() {
        let dir = std::env::temp_dir().join(format!("lsnd-rn-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("helper");
        std::fs::write(&path, b"a").unwrap();
        let original = std::fs::metadata(&path).unwrap();
        std::fs::rename(&path, dir.join("helper.orig")).unwrap();
        std::fs::write(&path, b"b").unwrap();
        let now = std::fs::metadata(&path).unwrap();
        let _ = std::fs::remove_dir_all(&dir);
        assert_ne!((original.dev(), original.ino()), (now.dev(), now.ino()));
    }

    /// The real path: sudo runs the built installer as askpass and gets the
    /// password. Needs the real password on stdin, so it's opt-in:
    ///   cargo build --release && cargo test --release -- --ignored --nocapture
    #[test]
    #[ignore]
    fn sudo_gets_password_through_helper() {
        let mut pw = String::new();
        std::io::stdin().read_line(&mut pw).unwrap();
        let pw = pw.trim_end_matches('\n');
        let helper = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("target/release/lsnd-installer");
        let server = Server::start_for(helper.clone()).expect("socket");
        server.set(pw);
        let status = std::process::Command::new("sudo")
            .args(["-A", "-k", "/usr/bin/true"])
            .env("SUDO_ASKPASS", &helper)
            .env(SOCK_ENV, server.path())
            .status()
            .unwrap();
        server.set("");
        let _ = std::fs::remove_file(server.path());
        assert!(status.success(), "sudo didn't accept the helper's answer");
    }
}
