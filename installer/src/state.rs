use dioxus::prelude::*;

use crate::geo::Place;
use crate::system::SystemInfo;

#[derive(Clone, Copy, PartialEq)]
pub enum Page {
    Welcome,
    Password,
    Choices,
    Review,
    Install,
    Done,
}

impl Page {
    pub const ALL: [(Page, &'static str); 6] = [
        (Page::Welcome, "Welcome"),
        (Page::Password, "Password"),
        (Page::Choices, "Choices"),
        (Page::Review, "Review"),
        (Page::Install, "Install"),
        (Page::Done, "Done"),
    ];
}

#[derive(Clone, PartialEq)]
pub enum Location {
    /// Leave an existing location file as it is
    Keep,
    /// Fixed 08:00 / 19:00
    Skip,
    Place(Place),
}

#[derive(Clone, PartialEq)]
pub struct Choices {
    pub packages: bool,
    pub yazi: bool,
    pub discord: bool,
    pub automount: bool,
    pub location: Location,
    pub timers: bool,
    pub sddm: bool,
    pub switch_dm: bool,
    pub fail2ban: bool,
    pub herdr: bool,
    pub dry_run: bool,
}

impl Choices {
    /// Same defaults as install.sh
    fn defaults(sys: &SystemInfo) -> Self {
        Self {
            packages: true,
            yazi: false,
            discord: false,
            automount: true,
            location: if sys.has_location { Location::Keep } else { Location::Skip },
            timers: true,
            sddm: false,
            switch_dm: false,
            fail2ban: false,
            herdr: false,
            dry_run: false,
        }
    }

    /// The install.sh options for these choices: what the Review page shows
    /// and exactly what gets run.
    pub fn args(&self) -> Vec<String> {
        let yn = |b: bool| if b { "yes" } else { "no" };
        let optional: Vec<&str> = [("yazi", self.yazi), ("discord", self.discord)]
            .into_iter()
            .filter_map(|(name, on)| on.then_some(name))
            .collect();
        let mut args = vec![
            format!("--packages={}", yn(self.packages)),
            format!("--optional={}", if optional.is_empty() { "none".into() } else { optional.join(",") }),
            format!("--automount={}", yn(self.automount)),
            match &self.location {
                Location::Keep => "--location=keep".into(),
                Location::Skip => "--location=skip".into(),
                Location::Place(p) => format!("--location={},{}", p.lat, p.lon),
            },
            format!("--timers={}", yn(self.timers)),
            format!("--sddm={}", yn(self.sddm)),
            format!("--switch-dm={}", yn(self.switch_dm)),
            format!("--fail2ban={}", yn(self.fail2ban)),
            format!("--herdr={}", yn(self.herdr)),
        ];
        if self.dry_run {
            args.insert(0, "--dry-run".into());
        }
        args
    }
}

#[derive(Clone, PartialEq)]
pub enum LogKind {
    Step,
    Info,
    Warn,
    Error,
    /// Raw output from the tools install.sh runs (pacman, paru, ...)
    Tool,
}

#[derive(Clone, PartialEq)]
pub struct LogLine {
    pub kind: LogKind,
    pub text: String,
}

#[derive(Clone, PartialEq)]
pub enum RunStatus {
    NotStarted,
    Running,
    Finished,
    Failed(String),
}

#[derive(Clone, Copy)]
pub struct AppState {
    pub page: Signal<Page>,
    pub sys: Signal<SystemInfo>,
    pub choices: Signal<Choices>,
    /// Set once the password checked out; a dry run doesn't need it
    pub authorized: Signal<bool>,
    pub log: Signal<Vec<LogLine>>,
    /// (current step, total steps, step title)
    pub progress: Signal<(u32, u32, String)>,
    pub status: Signal<RunStatus>,
}

impl AppState {
    pub fn new() -> Self {
        let sys = SystemInfo::detect();
        let choices = Choices::defaults(&sys);
        Self {
            page: Signal::new(Page::Welcome),
            sys: Signal::new(sys),
            choices: Signal::new(choices),
            authorized: Signal::new(false),
            log: Signal::new(Vec::new()),
            progress: Signal::new((0, 8, String::new())),
            status: Signal::new(RunStatus::NotStarted),
        }
    }
}
