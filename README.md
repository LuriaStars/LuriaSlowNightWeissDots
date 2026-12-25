# Luria Slow Night - Weiss

**v1.0.1**

An Arch Linux desktop built on Hyprland (Lua config) and a customised
[Caelestia](https://github.com/caelestia-dots/shell) shell, with a day/night colour scheme that
follows real sunrise and sunset.

## Install

```
git clone https://github.com/LuriaStars/LuriaSlowNightDOTS ~/LuriaSlowNightDOTS && cd ~/LuriaSlowNightDOTS
./install.sh --dry-run   # see what it would do
./install.sh             # asks before every step
./install.sh --help      # every answer can also be given as an option, e.g. --automount=no --city="Lisbon"
```

**Requirements:** Arch Linux with `paru` or `yay`. The package step installs Hyprland, Quickshell
and Caelestia for you. It's tested on a clean Arch container, but not yet on a real first boot and
login, and AUR packages can change or fail to build. The safest start is a machine already running
Hyprland + Caelestia (or Hyprland + Quickshell): answer no to the package set, or use
`--packages=no`, and install anything missing yourself. The shell here needs the `caelestia-shell` package's compiled parts.

**Tested with** (December 2026): caelestia-shell 2.6.0, caelestia-cli 1.1.4, quickshell-git `9b0f339`,
qtengine-git r48 (`df169d5`), Qt 6.12.1, Hyprland 0.57.2, mpvpaper 1.9. `quickshell-git` and
`qtengine-git` build from upstream's latest commit, so a newer one may differ from what's tested
here. The shell is a fork that lives in this repo (`config/quickshell/caelestia/`), so it keeps
working even if upstream Caelestia slows down; what can break it is a newer Quickshell. To stay on
the tested commits, fetch the package (`paru -G quickshell-git`), change its `source=` line to end
in `#commit=9b0f339` (or `#commit=df169d5` for qtengine-git), and build it with `makepkg -si`.

**After any Qt update, even a patch release (6.12.0 → 6.12.1), rebuild `quickshell-git` and
`qtengine-git`.** Both use Qt's private API, which isn't stable across releases, and qtengine is the
Qt platform theme, so it loads into the shell too. Until you rebuild, `quickshell
--private-check-compat` warns and the shell MAY CRASH on its next start. Rebuild before you reboot
or restart the shell; with paru: `paru -S --rebuild quickshell-git qtengine-git`.
You can check shallow changes using the SUPER+CTRL+ALT+R 2 times (not an automatic toggle)

**How I run this:** I stay behind on updates on purpose, and that's what saved me during the AUR
supply-chain attack in June 2026. Everything here is what I actually run, so if something's
compromised, I'm likely the first to hit it. But this is my personal setup, not a maintained
distro: the installer pulls today's packages, not my lag. If you want the same safety margin, pin
the tested versions above and update when you've checked what changed, like I do. Chances are this
project will only get one major update, and it's going to be the installer, precisely to get around
the flaws in how package permissions flow, using HITL (human in the loop) principles. So, just
letting you know in advance: this is yours to break, and to use at your own risk of installing
something you haven't reviewed.

**Security and previews:** with `--yes` or the graphical installer, the install runs without
confirmations, to give the smoothest, MSI-style experience. That also means AUR packages are built
without showing you their PKGBUILDs first. You should always have the option to preview, which is
why there's a dry run: `./install.sh --dry-run` prints every step and changes nothing. If you have
a security concern, such as a supply-chain attack on the AUR like the one in June 2026, dry run it
first, and/or run `./install.sh` in a terminal without `--yes`, so your AUR helper shows you the
diffs to check manually. To be plain about what "without confirmations" means: the graphical
installer answers sudo for you, so a malicious PKGBUILD built during that install could run
`sudo -A` and act as root, and with root it can read anything, including the password you typed
into the installer. Treat a graphical install as trusting every PKGBUILD it builds. That's the
same exposure as `yay --noconfirm` with sudo already unlocked, and it's why the terminal path exists.
That isn't limited to PKGBUILDs. Any program running as you can do it while the installer window
is open. That's the usual Linux rule, since a compromised user account can already wait for your
next `sudo` in a terminal. If you were already infected by malware that is targetting for next sudo
applications, then that's on you brother, I am sorry, I can only make this so redundant until I
need to work on a v2 of the installer as stated on the security and preview header.
You can also edit the script yourself. When I know something isn't 100%
safe, I'll make sure to issue an alert here, and I hope you do too.

**It might take a while:** several packages are compiled from the AUR. Allow about 15 minutes on a recent 8-thread machine and a good connection, longer on slower ones. It's fine to leave it running.

Configs are **symlinked** from the repo, so `git pull` updates
them; anything already in the way is moved to `~/.dotfiles-backup/<timestamp>/`. Packages install
in layers, essentials first: if an optional layer fails to build (the shell, desktop tools, extras),
the install carries on and tells you what to retry; re-running is safe. The steps:
packages → configs → scripts and services → your location → timers → login screen (optional,
sudo) → extras (fail2ban, herdr). The repo is also laid out so an AI coding agent can install it
by hand from this README.

**Trying it in a VM:** under QEMU, use plain `virtio-vga` [I BEG OF YOU] rather than the 3D `virtio-vga-gl` (virgl): with virgl, Wayland apps fail with EGL errors, so kitty, Nexus and the wallpaper don't appear, blame everything being gpu accelerated nowadays. Everything runs on the CPU then, so expect it to be slow. Use one virtual screen for the graphical installer (`max_outputs=1`): with two, the window spans both, so its Next button lands on the other screen and clicks miss. Add `vmport=off` to `-machine` if the mouse doesn't work. Your host usually grabs `Super`.

### Graphical installer

`installer/` is a small Dioxus app with the same steps as screens: welcome and system check →
password → choices → review → install → done. It doesn't do the work itself; it runs
`install.sh` with your answers as options (the review screen shows the exact command), so the
two always behave the same. As you'll find out yourself, the installer has kinks that will be
ironed out on later versions.

```
cd installer && cargo build --release && ./target/release/lsnd-installer
```

RUN IT AS YOUR NORMAL USER, not with sudo. It asks for your password once, checks it without
counting toward the account lockout after failed logins, keeps it in dyn memory only, and hands it
to sudo and the AUR helper for the steps that need it. **Dry run** lists every command it would
run without running any; it isn't a preview of the desktop. Needs `webkit2gtk-4.1` so you'll have
to bear with it for now.

## What's inside

| Path | What it is |
|---|---|
| `config/hypr/` | Hyprland, Lua config (`hyprland.lua` + `hyprland/*.lua`) |
| `config/caelestia/` | Caelestia overrides: `shell.json`, `hypr-vars.lua` (terminal, keybinds), `hypr-user.lua` |
| `config/quickshell/caelestia/` | The shell itself — a modified caelestia-shell, see its `MODIFICATIONS.md` |
| `config/uwsm/` | Session environment for uwsm |
| `config/kitty/`, `config/fish/`, `config/starship.toml`, `config/fastfetch/` | Terminal and shell |
| `config/fuzzel/`, `config/cava/` | Launcher and audio visualiser (colours are rewritten by the scheme switch) |
| `config/pipewire/` | Low-latency audio (`reaper.conf`: quantum 256, min 32, max 512) |
| `config/herdr/` | herdr config (optional) |
| `config/udiskie/` | Automount for USB drives, with notifications and a tray icon |
| `config/yazi/` | Optional terminal file manager |
| `config/YouTube Music Desktop App/` | YouTube Music Desktop settings |
| `home/.local/bin/`, `home/.config/systemd/user/` | Scheme automation, video wallpaper, Discord wrapper |
| `system/sddm/` | Login screen: Sugar Candy theme with a video background |
| `assets/` | The starfield video shared by the desktop and login screen |
| `system/optional/` | Optional system add-ons (fail2ban) |

## Apps

**Core:** hyprland, quickshell-git, caelestia-shell + caelestia-cli and their companions, uwsm, sddm, pipewire + wireplumber,
udisks2 + udiskie, hyprpolkitagent, gnome-keyring, bluez + blueman (Bluetooth pairing in Nexus needs
`blueman-applet`)

**Terminal and shell:** kitty, fish, starship, fastfetch, git + lazygit (fish `g*` / `lg` abbreviations)

**Look and feel:** fuzzel, cava, mpvpaper (video wallpaper), fonts: `ttf-rubik-vf`,
`ttf-cascadia-code-nerd`, `ttf-material-symbols-variable`

**Files:** nemo (default) · yazi (optional)

**Apps:** Obsidian (the default editor), YouTube Music Desktop, zen-browser · Discord (optional)

**Optional system:** fail2ban, herdr

`Super + Return` opens kitty (set in `config/caelestia/hypr-vars.lua`). The full keybind list is in
Nexus › Shell › Shortcuts.

## Set these to your own

- **Location for the day/night scheme:** `install.sh` asks for your city (looked up through
  Open-Meteo's free geocoding, no account) or raw coordinates, rounds them to about 1 km, and
  writes `~/.config/caelestia-sundown/location` (`LAT="..."` / `LON="..."`), outside the repo.
  Sunrise/sunset are estimates from that approximate position, good to a few minutes. Without a
  location the scheme switches at fixed 08:00 / 19:00.
- **Monitors:** workspaces 1-5 go on the main monitor and 6-10 on the second. By default monitors
  are detected and the leftmost counts as main. For an exact layout (or to choose the main one),
  list them, main first, in `~/.config/lsnd-local/hypr/monitors.lua`; `config/hypr/monitors.lua`
  shows the format.
- **Weather:** `services.weatherLocation` in `config/caelestia/shell.json` (`"lat,lon"`); empty
  means caelestia locates you by IP.
- **Video wallpaper:** on by default, playing `assets/cosmic_long.mp4`, a starfield loop made by
  the repo author (copied to `~/Pictures/Wallpapers/` by the installer; the login screen uses it
  too). Recommended alternative: [Ethereal Moonrise Over Grim Peaks](https://moewalls.com/landscape/ethereal-moonrise-over-grim-peaks-live-wallpaper/)
  on MoeWalls — not bundled, since it isn't ours to redistribute; download it and pick it under
  **Video file**. Nexus › Wallpaper & style › **Video wallpaper** starts or stops
  mpvpaper and hides caelestia's static wallpaper (they share a layer); off brings it back. Set the
  file under **Video file** and the **Video memory limit**: mpvpaper slowly leaks memory, so systemd
  restarts it fresh at that ceiling; the row shows live usage. Settings are saved to
  `~/.config/mpvpaper/env` and systemd's own override folder, never the repo. The GPU defaults to
  `/dev/dri/renderD128`; change `VAAPI_DEVICE` in that env file if your monitors run off another.

## Notes

- **Day/night scheme (Sundown):** `caelestia-sundown-fetch` (daily timer) looks up sunrise/sunset from
  Open-Meteo and schedules the switch between Gruvbox soft (day) and Catppuccin macchiato (night);
  `caelestia-sundown-reconcile` (every 15 min, and on Hyprland start) catches anything missed.
  Enable with `systemctl --user enable --now caelestia-sundown-fetch.timer caelestia-sundown-reconcile.timer`.
- **fish helpers:** `aqua <cmd>` runs a command fully detached from the terminal (closing the
  terminal won't kill it); `play <file>` plays video inside kitty via mpv; `rice-environment` prints
  a map of where the shell's modules, widgets and settings live.
- **herdr (optional):** [herdr](https://herdr.dev) keeps terminals for AI coding agents running in
  a background server. `install.sh` offers to install it with its official script
  (`curl -fsSL https://herdr.dev/install.sh | sh`, into `~/.local/bin`) and links
  `config/herdr/config.toml`.
- **Lights page (optional):** Nexus › Connectivity › Lights controls a Tuya smart bulb through a
  small local bridge, `bulbd`, which isn't published yet and there's no set in stone date for release, but
  the gist of it, being a bridge between an already paired w/phone bulb. Without it the page stays idle and says
  so. It speaks one JSON object per line on `$XDG_RUNTIME_DIR/bulbd.sock`: `on`, `off`,
  `colour {r,g,b}`, `white {colourtemp, brightness}`, `brightness {value}` (0–100) and `state`.
- **USB drives:** udiskie notifies you and shows a tray icon only while a drive is plugged in;
  "Browse" opens Nemo. `install.sh` asks whether to automount (under `/run/media/$USER/`) or let
  you mount each drive yourself (recommended if you got unconventional fs partition tables and want
  to fully control how everything interacts), and writes `~/.config/udiskie/config.yml` from the template in
  `config/udiskie/` — a local copy, so your choice never changes the repo.
- **Copied rather than linked:** files apps keep writing your settings into are copied, so your
  changes never land in this repo: caelestia's `shell.json` (Nexus saves settings such as your
  weather location there; the rest of `config/caelestia/` is linked) and YouTube Music's
  `config.json`. If you already have one, yours is kept, even when it's reached through a
  whole-folder link from an older dotfiles setup; that link goes to the backup. herdr gets only
  its `config.toml` linked, since it keeps logs, sockets and sessions next to it.
- **Your own additions:** anything personal goes in `~/.config/lsnd-local/`, which this repo
  never touches. fish loads every `~/.config/lsnd-local/fish/*.fish` (in all shells, like
  `conf.d`), the place for your own abbreviations, PATH tweaks or a custom greeting.
  In `hypr/`, `vars.lua` overrides settings from `hypr-vars.lua` and `user.lua` adds your own
  Hyprland rules, both applied over this repo.
- **Login screen:** Sugar Candy (AUR `sddm-theme-sugar-candy-git`, GPL-3.0) with a modified
  `Main.qml` that plays a muted, looping video as the background (QtMultimedia) and a translucent
  login box. The installer copies the stock theme to its own folder,
  `/usr/share/sddm/themes/sugar-candy-video/`, and applies the changes there, so updates to the
  theme package can't undo them. It's selected by `/etc/sddm.conf.d/zz-dotfiles-theme.conf`,
  named to be read last (SDDM uses the last `Current=` it finds). If another login manager is
  enabled, the installer asks before switching. Set the video in
  `system/sddm/Sugar-Candy/theme.conf` (`Background=`, relative to the theme folder). The bundled
  starfield video, `assets/cosmic_long.mp4`, is AI-generated by the repo author.
  NOTE: Remember mpvpaper does not hold an auto-clean routine for memory, so to prevent unintended
  overflows, I would suggest choosing lighter media in the ~10-40mb depending on RAM.
- **Discord:** `home/.local/bin/discord` forces XWayland so push-to-talk works as a global
  shortcut.
- **fail2ban (optional):** `system/optional/jail.local` enables the `sshd` jail; only useful if
  you run SSH. If fail2ban is already installed or configured, `install.sh` leaves it alone.

## Next changes

- **v1.0.1, scheme picker:** choose which colour schemes to use and at what times, not just the
  built-in day/night pair.
- **Service checker for Nexus:** a plugin that shows whether what you asked for is really working,
  not just running. A service can report "active" while drawing nothing, as mpvpaper does when it
  can't get a graphics surface [thinking of submitting this as an issue on the main caelestia repo.
  It would also let the wallpaper fall back to a static image.
- **bulbd bridge:** publish `bulbd` as its own minimal project (`bulbd-bridge`) and integrate it into
  this Caelestia fork, so the Nexus Lights page works out of the box.

## Licence

This repo is licensed under the GNU GPL v3.0 (see `LICENSE`), except for the third-party pieces noted below.

`config/quickshell/caelestia/` is a modified copy of caelestia-shell and stays under the GNU GPL
v3.0 — see its `LICENSE` and `MODIFICATIONS.md`. `system/sddm/Sugar-Candy/Main.qml` is a modified
file from Sugar Candy, also GPL-3.0. Bundled third-party pieces (yazi flavour and
plugin, Google Sans Flex) keep their own licence files.
