use dioxus::prelude::*;

use crate::state::{AppState, Location, LogKind, Page, RunStatus};
use crate::{askpass, engine, geo};

#[component]
pub fn Sidebar() -> Element {
    let state = use_context::<AppState>();
    let current = (state.page)();
    let current_idx = Page::ALL.iter().position(|(p, _)| *p == current).unwrap_or(0);

    rsx! {
        nav { class: "sidebar",
            div { class: "brand",
                div { class: "brand-name", "LuriaSlowNightDOTS" }
                div { class: "brand-sub", "installer" }
            }
            ol { class: "steps",
                for (i, (_, label)) in Page::ALL.iter().enumerate() {
                    li {
                        class: if i == current_idx { "current" } else if i < current_idx { "done" } else { "" },
                        "{label}"
                    }
                }
            }
        }
    }
}

/// Back / Next row at the bottom of a page
#[component]
fn Nav(back: Option<Page>, next_label: String, next_enabled: bool, onnext: EventHandler<()>) -> Element {
    let mut page = use_context::<AppState>().page;
    rsx! {
        div { class: "nav",
            if let Some(back) = back {
                button { class: "secondary", onclick: move |_| page.set(back), "Back" }
            }
            div { class: "spacer" }
            button { class: "primary", disabled: !next_enabled, onclick: move |_| onnext.call(()), "{next_label}" }
        }
    }
}

#[component]
fn Toggle(label: String, #[props(default)] sub: Option<String>, checked: bool, #[props(default)] disabled: bool, onchange: EventHandler<bool>) -> Element {
    rsx! {
        label { class: if disabled { "toggle disabled" } else { "toggle" },
            input {
                r#type: "checkbox",
                checked,
                disabled,
                onchange: move |e: Event<FormData>| onchange.call(e.checked()),
            }
            div {
                div { class: "toggle-label", "{label}" }
                if let Some(sub) = sub {
                    div { class: "toggle-sub", "{sub}" }
                }
            }
        }
    }
}

#[component]
pub fn Welcome() -> Element {
    let state = use_context::<AppState>();
    let mut page = state.page;
    let sys = state.sys.read().clone();
    let blockers = sys.blockers();
    let check = |ok: bool| if ok { "check ok" } else { "check bad" };

    rsx! {
        h1 { "Welcome" }
        p { "This sets up the LuriaSlowNightDOTS desktop: Hyprland with a customised Caelestia shell, a colour scheme that follows sunrise and sunset, and a starfield video wallpaper." }
        p { class: "muted", "Your existing configs are moved to a backup folder, never deleted. Nothing changes until you press Install on the Review page." }
        h2 { "System check" }
        ul { class: "checks",
            li { class: check(sys.arch), "Arch Linux" }
            li { class: check(!sys.root), "Running as your normal user" }
            li { class: check(sys.aur_helper.is_some()),
                match &sys.aur_helper {
                    Some(h) => rsx! { "AUR helper: {h}" },
                    None => rsx! { "AUR helper (paru or yay)" },
                }
            }
            li { class: check(sys.repo.is_some()),
                match &sys.repo {
                    Some(r) => rsx! { "install.sh found in {r.display()}" },
                    None => rsx! { "install.sh found" },
                }
            }
        }
        for b in blockers.iter() {
            p { class: "error", "{b}" }
        }
        Nav { back: None, next_label: "Next", next_enabled: blockers.is_empty(), onnext: move |_| page.set(Page::Password) }
    }
}

#[component]
pub fn Password() -> Element {
    let state = use_context::<AppState>();
    let (mut page, mut authorized, mut choices) = (state.page, state.authorized, state.choices);
    let mut pw = use_signal(String::new);
    let mut visible = use_signal(|| false);
    let mut checking = use_signal(|| false);
    let mut error = use_signal(|| None::<String>);

    let mut check = move || {
        if checking() || pw.read().is_empty() {
            return;
        }
        checking.set(true);
        error.set(None);
        spawn(async move {
            let result = askpass::verify(&pw.read()).await;
            checking.set(false);
            match result {
                askpass::Verify::Ok => {
                    authorized.set(true);
                    choices.write().dry_run = false;
                    page.set(Page::Choices);
                }
                askpass::Verify::Wrong => {
                    error.set(Some("That password didn't work. Check it (the eye shows what you typed) and try again.".into()));
                }
                askpass::Verify::Unavailable(why) => {
                    error.set(Some(format!("Couldn't check the password ({why}). You can still do a dry run, or run ./install.sh from a terminal.")));
                }
            }
        });
    };

    rsx! {
        h1 { "Your password" }
        p { "Some steps need administrator rights: installing packages and, if you choose it, the login screen. Enter your password once and the installer uses it for those steps." }
        p { class: "muted", "It's kept in memory only, never saved, and forgotten when the installer closes. Checking it here never counts toward your account's lockout after failed logins, so typos are safe." }
        div { class: "password",
            input {
                class: "field",
                r#type: if visible() { "text" } else { "password" },
                placeholder: "Password",
                autofocus: true,
                spellcheck: false,
                value: "{pw}",
                oninput: move |e| pw.set(e.value()),
                onkeydown: move |e: KeyboardEvent| {
                    if e.key() == Key::Enter {
                        check();
                    }
                },
            }
            button {
                class: "eye",
                title: if visible() { "Hide password" } else { "Show password" },
                onclick: move |_| visible.toggle(),
                svg { view_box: "0 0 24 24", width: "18", height: "18", fill: "none", stroke: "currentColor", stroke_width: "2", stroke_linecap: "round", stroke_linejoin: "round",
                    path { d: "M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z" }
                    circle { cx: "12", cy: "12", r: "3" }
                    if visible() {
                        line { x1: "3", y1: "3", x2: "21", y2: "21" }
                    }
                }
            }
        }
        if let Some(err) = error() {
            p { class: "error", "{err}" }
        }
        p {
            button {
                class: "link",
                onclick: move |_| {
                    authorized.set(false);
                    choices.write().dry_run = true;
                    page.set(Page::Choices);
                },
                "Skip: dry run only (lists what the installer would do, changes nothing)"
            }
        }
        Nav {
            back: Some(Page::Welcome),
            next_label: if checking() { "Checking..." } else { "Check password" },
            next_enabled: !checking() && !pw.read().is_empty(),
            onnext: move |_| check(),
        }
    }
}

#[component]
pub fn ChoicesPage() -> Element {
    let state = use_context::<AppState>();
    let (mut page, mut choices) = (state.page, state.choices);
    let sys = state.sys.read().clone();
    let c = choices.read().clone();

    let mut city = use_signal(String::new);
    let mut results = use_signal(Vec::<geo::Place>::new);
    let mut searching = use_signal(|| false);
    let mut search_msg = use_signal(|| None::<String>);
    let mut search = move || {
        if searching() || city.read().trim().is_empty() {
            return;
        }
        searching.set(true);
        search_msg.set(None);
        spawn(async move {
            match geo::search(city.read().trim()).await {
                Ok(found) if found.is_empty() => search_msg.set(Some(format!("No matches for \"{}\".", city.read().trim()))),
                Ok(found) => results.set(found),
                Err(e) => search_msg.set(Some(e)),
            }
            searching.set(false);
        });
    };

    rsx! {
        h1 { "Choices" }

        h2 { "Packages" }
        Toggle {
            label: "Install the package set",
            sub: "Hyprland, the Caelestia shell, kitty, fish, fonts, Nemo, YouTube Music, Zen browser and their helpers",
            checked: c.packages,
            onchange: move |v| choices.write().packages = v,
        }
        Toggle { label: "yazi", sub: "Terminal file manager (optional; Nemo is the default)", checked: c.yazi, onchange: move |v| choices.write().yazi = v }
        Toggle { label: "Discord", sub: "With a wrapper that makes push-to-talk work under Wayland", checked: c.discord, onchange: move |v| choices.write().discord = v }

        h2 { "USB drives" }
        Toggle {
            label: "Mount USB drives automatically",
            sub: "Off: you get a notification and tray icon, and mount each drive yourself",
            checked: c.automount,
            onchange: move |v| choices.write().automount = v,
        }

        h2 { "Location" }
        p { class: "muted", "Used only to look up sunrise and sunset, so the colours switch around dawn and dusk. The times are estimates from your city's approximate position, good to a few minutes." }
        div { class: "radios",
            if sys.has_location {
                label {
                    input { r#type: "radio", name: "loc", checked: c.location == Location::Keep, onchange: move |_| choices.write().location = Location::Keep }
                    "Keep my current location"
                }
            }
            label {
                input { r#type: "radio", name: "loc", checked: c.location == Location::Skip, onchange: move |_| choices.write().location = Location::Skip }
                "Skip: switch at fixed 08:00 / 19:00"
            }
            if let Location::Place(p) = &c.location {
                label {
                    input { r#type: "radio", name: "loc", checked: true }
                    "{p.label}"
                }
            }
        }
        div { class: "search",
            input {
                class: "field",
                placeholder: "Search for your city",
                value: "{city}",
                oninput: move |e| city.set(e.value()),
                onkeydown: move |e: KeyboardEvent| {
                    if e.key() == Key::Enter {
                        search();
                    }
                },
            }
            button { class: "secondary", disabled: searching(), onclick: move |_| search(), if searching() { "Searching..." } else { "Search" } }
        }
        if let Some(msg) = search_msg() {
            p { class: "error", "{msg}" }
        }
        div { class: "results",
            for place in results() {
                button {
                    class: "result",
                    onclick: move |_| {
                        choices.write().location = Location::Place(place.clone());
                        results.write().clear();
                    },
                    "{place.label}"
                }
            }
        }

        h2 { "Day/night scheme" }
        Toggle { label: "Switch colour schemes at sunrise and sunset", sub: "Gruvbox by day, Catppuccin by night", checked: c.timers, onchange: move |v| choices.write().timers = v }

        h2 { "Login screen" }
        Toggle {
            label: "Set up the SDDM login screen",
            sub: "Sugar Candy with the starfield video behind a translucent login box",
            checked: c.sddm,
            onchange: move |v| choices.write().sddm = v,
        }
        if let Some(dm) = sys.other_dm.clone() {
            if c.sddm {
                Toggle {
                    label: "Replace {dm} with SDDM",
                    sub: "Off: the theme is installed, and {dm} stays your login manager",
                    checked: c.switch_dm,
                    onchange: move |v| choices.write().switch_dm = v,
                }
            }
        }

        h2 { "Extras" }
        Toggle {
            label: "fail2ban",
            sub: if sys.fail2ban_present { "Already set up on this machine; left alone" } else { "Bans repeated failed SSH logins; only useful if you run SSH" },
            checked: c.fail2ban && !sys.fail2ban_present,
            disabled: sys.fail2ban_present,
            onchange: move |v| choices.write().fail2ban = v,
        }
        Toggle {
            label: "herdr",
            sub: if sys.herdr_present { "Already installed; its config gets linked" } else { "Background terminal server for AI coding agents (herdr.dev)" },
            checked: c.herdr || sys.herdr_present,
            disabled: sys.herdr_present,
            onchange: move |v| choices.write().herdr = v,
        }

        Nav { back: Some(Page::Password), next_label: "Next", next_enabled: true, onnext: move |_| page.set(Page::Review) }
    }
}

#[component]
pub fn Review() -> Element {
    let state = use_context::<AppState>();
    let (mut page, mut choices, authorized) = (state.page, state.choices, state.authorized);
    let c = choices.read().clone();
    let command = format!("./install.sh {}", c.args().join(" "));
    let yn = |b: bool| if b { "yes" } else { "no" };
    let location = match &c.location {
        Location::Keep => "keep current".to_string(),
        Location::Skip => "fixed 08:00 / 19:00".to_string(),
        Location::Place(p) => p.label.clone(),
    };

    rsx! {
        h1 { "Review" }
        table { class: "summary",
            tr { td { "Package set" } td { "{yn(c.packages)}" } }
            tr { td { "yazi / Discord" } td { "{yn(c.yazi)} / {yn(c.discord)}" } }
            tr { td { "Automount USB drives" } td { "{yn(c.automount)}" } }
            tr { td { "Location" } td { "{location}" } }
            tr { td { "Day/night timers" } td { "{yn(c.timers)}" } }
            tr { td { "SDDM login screen" } td { "{yn(c.sddm)}" } }
            tr { td { "fail2ban / herdr" } td { "{yn(c.fail2ban)} / {yn(c.herdr)}" } }
        }
        p { class: "muted", "This is the exact command the installer runs; you could run it yourself from a terminal:" }
        pre { class: "command", "{command}" }
        Toggle {
            label: "Dry run",
            sub: if authorized() { "Lists every command the installer would run, without running any. Not a preview of the desktop: nothing is installed or changed" } else { "No password was given, so this can only be a dry run: it lists the commands without running any" },
            checked: c.dry_run || !authorized(),
            disabled: !authorized(),
            onchange: move |v| choices.write().dry_run = v,
        }
        Nav {
            back: Some(Page::Choices),
            next_label: if c.dry_run || !authorized() { "Start dry run" } else { "Install" },
            next_enabled: true,
            onnext: move |_| {
                if !authorized() {
                    choices.write().dry_run = true;
                }
                page.set(Page::Install);
            },
        }
    }
}

#[component]
pub fn Install() -> Element {
    let state = use_context::<AppState>();
    let mut page = state.page;
    // Start the engine once, when this page first appears
    use_hook(move || {
        spawn(engine::run(state));
    });

    let (step, total, title) = (state.progress)();
    let status = (state.status)();
    let percent = match status {
        RunStatus::Finished => 100,
        _ => step.saturating_sub(1) * 100 / total.max(1),
    };
    let log = state.log.read().clone();

    rsx! {
        h1 { if (state.choices)().dry_run { "Dry run" } else { "Installing" } }
        div { class: "progress",
            div { class: "bar", style: "width: {percent}%" }
        }
        p { class: "step-title",
            match &status {
                RunStatus::Finished => rsx! { "Finished" },
                RunStatus::Failed(_) => rsx! { "Stopped at step {step} of {total}: {title}" },
                _ => rsx! { "Step {step} of {total}: {title}" },
            }
        }
        // column-reverse keeps the newest line in view
        div { class: "log",
            for line in log.iter().rev() {
                div {
                    class: match line.kind {
                        LogKind::Step => "l-step",
                        LogKind::Warn => "l-warn",
                        LogKind::Error => "l-error",
                        LogKind::Tool => "l-tool",
                        LogKind::Info => "l-info",
                    },
                    "{line.text}"
                }
            }
        }
        if let RunStatus::Failed(err) = &status {
            p { class: "error", "{err}" }
        }
        if matches!(status, RunStatus::Finished | RunStatus::Failed(_)) {
            Nav { back: None, next_label: "Continue", next_enabled: true, onnext: move |_| page.set(Page::Done) }
        }
    }
}

#[component]
pub fn Done() -> Element {
    let state = use_context::<AppState>();
    let status = (state.status)();
    let dry_run = (state.choices)().dry_run;
    let backup = state
        .log
        .read()
        .iter()
        .find_map(|l| l.text.strip_prefix("Your previous files are in ").map(str::to_string));

    rsx! {
        match status {
            RunStatus::Finished if dry_run => rsx! {
                h1 { "Dry run finished" }
                p { "That was the list of what the installer would do; nothing was installed or changed. Run it again with Dry run off to install for real." }
            },
            RunStatus::Finished => rsx! {
                h1 { "All set" }
                p { "Log out, then pick the Hyprland (uwsm) session on the login screen." }
                p { "Super + Return opens a terminal. Nexus › Shell › Shortcuts lists every keybind." }
                if let Some(dir) = backup {
                    p { class: "muted", "Your previous files are in {dir}" }
                }
            },
            _ => rsx! {
                h1 { "Install stopped" }
                p { "Something went wrong; the Install page log shows where. Nothing already done is undone, and running the installer again picks up safely." }
                p { class: "muted", "To see every detail, run ./install.sh from a terminal in the LuriaSlowNightDOTS folder." }
            },
        }
        div { class: "nav",
            div { class: "spacer" }
            button {
                class: "primary",
                onclick: move |_| {
                    askpass::shutdown();
                    dioxus::desktop::window().close();
                },
                "Close"
            }
        }
    }
}
