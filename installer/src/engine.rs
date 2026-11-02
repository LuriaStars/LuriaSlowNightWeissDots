//! Runs install.sh with the user's choices and turns its @@ progress lines
//! (see install.sh --progress) into the progress bar and log.

use dioxus::prelude::*;
use std::process::Stdio;
use tokio::io::{AsyncBufReadExt, AsyncRead, BufReader};
use tokio::sync::mpsc;

use crate::askpass;
use crate::state::{AppState, LogKind, LogLine, RunStatus};

pub async fn run(mut state: AppState) {
    let Some(repo) = state.sys.read().repo.clone() else {
        state.status.set(RunStatus::Failed("install.sh not found".into()));
        return;
    };
    let mut args = state.choices.read().args();
    args.push("--progress".into());

    state.log.write().clear();
    state.status.set(RunStatus::Running);

    let child = tokio::process::Command::new("bash")
        .arg(repo.join("install.sh"))
        .args(&args)
        .current_dir(&repo)
        .envs(askpass::sudo_env())
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn();
    let mut child = match child {
        Ok(c) => c,
        Err(e) => {
            state.status.set(RunStatus::Failed(format!("couldn't start install.sh: {e}")));
            return;
        }
    };

    // Merge stdout and stderr into one ordered stream of lines
    let (tx, mut rx) = mpsc::unbounded_channel::<String>();
    spawn_reader(child.stdout.take(), tx.clone());
    spawn_reader(child.stderr.take(), tx);

    let mut saw_done = false;
    let mut last_error = None;
    while let Some(line) = rx.recv().await {
        let entry = match parse(&line) {
            Parsed::Step(n, total, title) => {
                state.progress.set((n, total, title.clone()));
                LogLine { kind: LogKind::Step, text: title }
            }
            Parsed::Done => {
                saw_done = true;
                continue;
            }
            Parsed::Line(kind, text) => {
                if kind == LogKind::Error {
                    last_error = Some(text.clone());
                }
                LogLine { kind, text }
            }
        };
        state.log.write().push(entry);
    }

    let ok = child.wait().await.map(|s| s.success()).unwrap_or(false);
    state.status.set(if ok && saw_done {
        RunStatus::Finished
    } else {
        RunStatus::Failed(last_error.unwrap_or_else(|| "install.sh stopped before finishing".into()))
    });
}

fn spawn_reader(stream: Option<impl AsyncRead + Unpin + Send + 'static>, tx: mpsc::UnboundedSender<String>) {
    let Some(stream) = stream else { return };
    tokio::spawn(async move {
        let mut lines = BufReader::new(stream).lines();
        while let Ok(Some(line)) = lines.next_line().await {
            if tx.send(line).is_err() {
                break;
            }
        }
    });
}

enum Parsed {
    Step(u32, u32, String),
    Done,
    Line(LogKind, String),
}

fn parse(line: &str) -> Parsed {
    let Some(rest) = line.strip_prefix("@@") else {
        return Parsed::Line(LogKind::Tool, strip_ansi(line));
    };
    let (tag, text) = rest.split_once(' ').unwrap_or((rest, ""));
    match tag {
        "step" => {
            let mut parts = text.splitn(3, ' ');
            let n = parts.next().and_then(|s| s.parse().ok()).unwrap_or(0);
            let total = parts.next().and_then(|s| s.parse().ok()).unwrap_or(8);
            Parsed::Step(n, total, parts.next().unwrap_or("").to_string())
        }
        "done" => Parsed::Done,
        "warn" => Parsed::Line(LogKind::Warn, text.to_string()),
        "error" => Parsed::Line(LogKind::Error, text.to_string()),
        _ => Parsed::Line(LogKind::Info, text.to_string()),
    }
}

/// Tools like paru colour their output; the log shows plain text
fn strip_ansi(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    let mut chars = s.chars().peekable();
    while let Some(c) = chars.next() {
        if c == '\x1b' {
            if chars.peek() == Some(&'[') {
                chars.next();
                for c in chars.by_ref() {
                    if c.is_ascii_alphabetic() {
                        break;
                    }
                }
            }
        } else if c != '\r' {
            out.push(c);
        }
    }
    out
}
