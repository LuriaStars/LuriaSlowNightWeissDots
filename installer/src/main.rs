//! Graphical installer for LuriaSlowNightDOTS. All the real work is done by the
//! repo's install.sh (the "engine"); this app collects the answers, runs it with
//! them as options, and shows its progress.
//!
//! The same binary is also the sudo password helper: sudo runs it (through
//! SUDO_ASKPASS) and it answers with the password the window is holding, so
//! sudo and the AUR helper never need a terminal.

mod askpass;
mod engine;
mod geo;
mod state;
mod system;
mod views;

use dioxus::prelude::*;
use state::{AppState, Page};

const STYLE: &str = include_str!("style.css");

fn main() {
    if askpass::run_as_helper() {
        return;
    }
    askpass::remove_stale_sockets();
    dioxus::LaunchBuilder::desktop()
        .with_cfg(dioxus::desktop::Config::new().with_window(
            dioxus::desktop::WindowBuilder::new()
                .with_title("LuriaSlowNightDOTS installer")
                .with_inner_size(dioxus::desktop::LogicalSize::new(960.0, 640.0)),
        ))
        .launch(App);
}

#[component]
fn App() -> Element {
    let state = use_context_provider(AppState::new);
    let page = state.page;
    // Closing the window any other way (title bar, compositor) also forgets the
    // password and removes its socket
    use_drop(askpass::shutdown);

    rsx! {
        style { {STYLE} }
        div { class: "app",
            views::Sidebar {}
            main { class: "body",
                match page() {
                    Page::Welcome => rsx! { views::Welcome {} },
                    Page::Password => rsx! { views::Password {} },
                    Page::Choices => rsx! { views::ChoicesPage {} },
                    Page::Review => rsx! { views::Review {} },
                    Page::Install => rsx! { views::Install {} },
                    Page::Done => rsx! { views::Done {} },
                }
            }
        }
    }
}
