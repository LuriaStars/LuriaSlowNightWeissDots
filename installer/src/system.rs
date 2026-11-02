//! What's already on this machine: decides which checks pass on the welcome
//! page and which choices are offered.

use std::path::{Path, PathBuf};

#[derive(Clone, PartialEq, Default)]
pub struct SystemInfo {
    pub arch: bool,
    pub root: bool,
    pub aur_helper: Option<String>,
    /// The LuriaSlowNightDOTS checkout holding install.sh
    pub repo: Option<PathBuf>,
    pub has_location: bool,
    /// Another enabled login manager (gdm, lightdm, ...), if not sddm
    pub other_dm: Option<String>,
    pub fail2ban_present: bool,
    pub herdr_present: bool,
}

impl SystemInfo {
    pub fn detect() -> Self {
        let home = PathBuf::from(std::env::var_os("HOME").unwrap_or_default());
        Self {
            arch: Path::new("/etc/arch-release").exists(),
            root: std::process::Command::new("id")
                .arg("-u")
                .output()
                .map(|o| o.stdout.starts_with(b"0\n"))
                .unwrap_or(false),
            aur_helper: ["paru", "yay"].into_iter().find(|h| in_path(h)).map(String::from),
            repo: find_repo(),
            has_location: home.join(".config/caelestia-sundown/location").exists(),
            other_dm: std::fs::read_link("/etc/systemd/system/display-manager.service")
                .ok()
                .and_then(|p| p.file_stem().map(|s| s.to_string_lossy().into_owned()))
                .filter(|dm| dm != "sddm"),
            fail2ban_present: Path::new("/etc/fail2ban/jail.local").exists()
                || std::process::Command::new("pacman")
                    .args(["-Qq", "fail2ban"])
                    .output()
                    .map(|o| o.status.success())
                    .unwrap_or(false),
            herdr_present: in_path("herdr") || home.join(".local/bin/herdr").exists(),
        }
    }

    /// Problems that stop the install, in plain words
    pub fn blockers(&self) -> Vec<&'static str> {
        let mut b = Vec::new();
        if !self.arch {
            b.push("This setup is for Arch Linux.");
        }
        if self.root {
            b.push("Run the installer as your normal user, not as root or with sudo.");
        }
        if self.aur_helper.is_none() {
            b.push("Needs an AUR helper: install paru or yay first.");
        }
        if self.repo.is_none() {
            b.push("Can't find install.sh: run the installer from inside the LuriaSlowNightDOTS folder.");
        }
        b
    }
}

fn in_path(cmd: &str) -> bool {
    std::env::var_os("PATH")
        .map(|paths| std::env::split_paths(&paths).any(|dir| dir.join(cmd).is_file()))
        .unwrap_or(false)
}

/// The repo is wherever install.sh sits next to config/caelestia: looked for
/// above the executable (installer/target/release/...) and the working folder.
fn find_repo() -> Option<PathBuf> {
    let is_repo = |dir: &Path| dir.join("install.sh").is_file() && dir.join("config/caelestia").is_dir();
    let mut starts = Vec::new();
    if let Some(dir) = std::env::var_os("LSND_REPO") {
        starts.push(PathBuf::from(dir));
    }
    if let Ok(exe) = std::env::current_exe() {
        starts.push(exe);
    }
    if let Ok(cwd) = std::env::current_dir() {
        starts.push(cwd);
    }
    starts.iter().flat_map(|s| s.ancestors()).find(|d| is_repo(d)).map(Path::to_path_buf)
}
