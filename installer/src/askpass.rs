//! sudo password helper over a private unix socket.
//!
//! The window holds the password in memory and serves it on a socket in
//! $XDG_RUNTIME_DIR (a folder only this user can open) with owner-only
//! permissions. sudo is pointed at this same binary via SUDO_ASKPASS; started
//! that way it finds the socket in LSND_ASKPASS_SOCK, prints the password and
//! exits. Nothing is written to disk, and the socket is removed on close.
//!
//! The password is checked with unix_chkpwd before sudo ever sees it. A wrong
//! password tried through sudo counts toward Arch's pam_faillock lockout
//! (3 failures = 10 minutes locked) -- and sudo's own retry counts again --
//! while unix_chkpwd checks it without touching that counter.

use std::io::{Read, Write};
use std::os::unix::fs::PermissionsExt;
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
        let path = runtime_dir().join(format!("{SOCK_PREFIX}{}.sock", std::process::id()));
        let _ = std::fs::remove_file(&path);
        let listener = UnixListener::bind(&path)?;
        std::fs::set_permissions(&path, std::fs::Permissions::from_mode(0o600))?;

        let password = Arc::new(Mutex::new(String::new()));
        let served = Arc::clone(&password);
        std::thread::spawn(move || {
            for mut stream in listener.incoming().flatten() {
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
