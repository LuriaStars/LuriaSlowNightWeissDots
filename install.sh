#!/usr/bin/env bash
# Installer for this Hyprland + Caelestia setup (Arch Linux). Also the engine
# behind the graphical installer in installer/, which drives it with the
# options below.
#
#   ./install.sh                walk through every step, asking before each one
#   ./install.sh --dry-run      print what each step would do, change nothing
#   ./install.sh --yes          use the default answer for every question
#   ./install.sh --help         list every option
#
# Configs are symlinked from this repo, so `git pull` updates them in place.
# Anything already in the way is moved to ~/.dotfiles-backup/<timestamp>/ first.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
DRY_RUN=0
ASSUME_DEFAULTS=0
PROGRESS=0
CITY=""
declare -A ANSWERS=()

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

  --dry-run              print what would happen, change nothing
  --yes                  use the default answer for every question not given below
  --progress             also print machine-readable @@ lines (for the GUI installer)

Answers (yes/no unless noted); anything not given is asked, or defaulted with --yes:
  --packages=yes|no      install the package set                  (default yes)
  --optional=LIST        optional apps: comma list of yazi,discord, or none
                                                                  (default none)
  --automount=yes|no     automount USB drives                     (default yes)
  --location=VALUE       keep | skip | LAT,LON                    (default keep, else skip)
  --city=NAME            look up NAME and use the first match
  --timers=yes|no        enable the day/night scheme timers       (default yes)
  --sddm=yes|no          set up the SDDM login screen             (default no)
  --switch-dm=yes|no     replace another enabled login manager    (default no)
  --fail2ban=yes|no      install fail2ban if not present          (default no)
  --herdr=yes|no         install herdr if not present             (default no)

Password prompts: with SUDO_ASKPASS set, sudo and the AUR helper use it.
EOF
}

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=1 ;;
        --yes) ASSUME_DEFAULTS=1 ;;
        --progress) PROGRESS=1 ;;
        --help | -h) usage; exit 0 ;;
        --city=*) CITY="${arg#*=}" ;;
        --location=*) ANSWERS[location]="${arg#*=}" ;;
        --optional=*)
            list="${arg#*=}"
            for app in yazi discord; do
                [[ ",$list," == *",$app,"* ]] && ANSWERS[optional-$app]=yes || ANSWERS[optional-$app]=no
            done
            ;;
        --packages=* | --automount=* | --timers=* | --sddm=* | --switch-dm=* | --fail2ban=* | --herdr=*)
            key="${arg%%=*}"
            ANSWERS[${key#--}]="${arg#*=}"
            ;;
        *) echo "Unknown option: $arg (see --help)"; exit 2 ;;
    esac
done

# Asked questions only make sense with someone at a terminal
INTERACTIVE=1
(( ASSUME_DEFAULTS )) || [[ ! -t 0 ]] && INTERACTIVE=0

# --- helpers -----------------------------------------------------------------

# With --progress, messages come out only as @@ lines (the GUI renders them);
# otherwise as plain text for a person at a terminal
STEP=0
STEPS=8
step() {
    STEP=$((STEP + 1))
    if (( PROGRESS )); then
        printf '@@step %s %s %s\n' "$STEP" "$STEPS" "$*"
    else
        printf '\n\e[1m%s/%s  %s\e[0m\n' "$STEP" "$STEPS" "$*"
    fi
}
info() {
    if (( PROGRESS )); then printf '@@info %s\n' "$*"; else printf '  %s\n' "$*"; fi
}
warn() {
    if (( PROGRESS )); then printf '@@warn %s\n' "$*"; else printf '  ! %s\n' "$*"; fi
}

trap 'rc=$?; (( PROGRESS )) && printf "@@error line %s: exit %s\n" "$LINENO" "$rc"' ERR

# ask KEY "question" [default y|n] -> 0 for yes. A preset answer (option) wins,
# then --yes / no terminal uses the default, otherwise ask.
ask() {
    local key="$1" prompt="$2" default="${3:-y}" reply
    if [[ -n "${ANSWERS[$key]:-}" ]]; then
        reply="${ANSWERS[$key]}"
    elif (( ! INTERACTIVE )); then
        reply="$default"
    else
        [[ "$default" == y ]] && prompt+=" [Y/n] " || prompt+=" [y/N] "
        read -rp "  $prompt" reply
        reply="${reply:-$default}"
    fi
    [[ "$reply" =~ ^[Yy] ]]
}

run() {
    if (( DRY_RUN )); then
        info "would run: $*"
        return 0
    fi
    "$@"
}

# sudo, through the graphical password helper when one is provided
SUDO=(sudo)
[[ -n "${SUDO_ASKPASS:-}" ]] && SUDO=(sudo -A)
priv() { run "${SUDO[@]}" "$@"; }

# backup_path <path>: move it to the backup. A link is stored as a real copy of
# what it points at: the link alone is useless once its target is gone.
backup_path() {
    local path="$1" to="$BACKUP/${1#"$HOME"/}"
    run mkdir -p "$(dirname "$to")"
    if [[ -L "$path" && -e "$path" ]]; then
        run cp -aL "$path" "$to"
        run rm "$path"
    else
        run mv "$path" "$to"
    fi
    info "backup  $path"
}

# link <repo path> <target>: back up whatever is at target, then symlink
link() {
    local src="$REPO/$1" dst="$2"
    if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
        info "ok      $dst"
        return
    fi
    if [[ -e "$dst" || -L "$dst" ]]; then
        backup_path "$dst"
    fi
    run mkdir -p "$(dirname "$dst")"
    run ln -s "$src" "$dst"
    info "linked  $dst"
}

# seed <repo path> <target file>: for files an app keeps editing (settings),
# copied rather than linked so those edits never land in this repo. Existing
# settings win. If the folder is a whole-folder link from an older setup, it's
# replaced by a real folder with the same contents (logins, caches, per-monitor
# settings and so on all live there), and the link's target is left alone.
seed() {
    local src="$REPO/$1" dst="$2" dir old_dir
    dir="$(dirname "$dst")"
    if [[ -L "$dir" ]]; then
        old_dir="$(readlink -f "$dir")"
        backup_path "$dir"
        run mkdir -p "$dir"
        if [[ -d "$old_dir" && "$old_dir" != "$REPO/"* ]]; then
            run cp -a "$old_dir/." "$dir/"
            info "kept    $dir (contents moved out of the old link)"
        fi
    fi
    if [[ -L "$dst" ]]; then
        run rm "$dst"
    fi
    run mkdir -p "$dir"
    if [[ -f "$dst" ]]; then
        info "kept    $dst"
    elif (( ! DRY_RUN )) || [[ ! -f "${old_dir:-}/$(basename "$dst")" ]]; then
        run cp "$src" "$dst"
        info "copied  $dst"
    fi
}

aur_helper() {
    command -v paru >/dev/null && { echo paru; return; }
    command -v yay >/dev/null && { echo yay; return; }
    return 1
}

# aur PKG...: install with the AUR helper. Without a terminal, skip its review
# questions (nobody could answer them) and route its sudo through the helper.
aur() {
    local flags=(-S --needed)
    if (( ! INTERACTIVE )); then
        flags+=(--noconfirm)
        [[ "$AUR" == paru ]] && flags+=(--skipreview)
        [[ "$AUR" == yay ]] && flags+=(--answerdiff None --answerclean None --answeredit None)
    fi
    [[ -n "${SUDO_ASKPASS:-}" ]] && flags+=(--sudoflags=-A)
    run "$AUR" "${flags[@]}" "$@"
}

# --- step 1: preflight ---------------------------------------------------------

step "Preflight"
[[ -f /etc/arch-release ]] || { warn "This setup targets Arch Linux."; exit 1; }
[[ $EUID -ne 0 ]] || { warn "Run as your normal user; sudo is asked for when needed."; exit 1; }
AUR="$(aur_helper)" || { warn "Needs an AUR helper (paru or yay)."; exit 1; }
info "repo: $REPO"
info "AUR helper: $AUR"
(( DRY_RUN )) && info "dry run: nothing will be changed"
(( INTERACTIVE )) || info "non-interactive: using the given answers and defaults"

# --- step 2: packages ----------------------------------------------------------

step "Packages"
# Installed in layers, most essential first, so a failed AUR build late in the
# list can't take the essentials down with it. Caelestia's own meta package isn't
# in the AUR, so its dependencies are listed here (minus qt5ct-kde: unused here,
# and it compiles a chain of old KDE 5 libraries).
FOUNDATION=(git curl jq)
SESSION=(hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk uwsm hyprpolkitagent gnome-keyring
         pipewire pipewire-pulse pipewire-alsa pipewire-jack wireplumber)
RESCUE=(kitty fish foot starship fuzzel fastfetch eza)
SHELL_PKGS=(quickshell-git caelestia-cli caelestia-shell app2unit qtengine-git
            ttf-rubik-vf ttf-cascadia-code-nerd ttf-jetbrains-mono-nerd ttf-material-symbols-variable-git)
DESKTOP=(bluez bluez-utils blueman udisks2 udiskie wl-clipboard cliphist hyprpicker inotify-tools trash-cli
         xdg-user-dirs nemo obsidian cava btop capitaine-cursors mpv lazygit adw-gtk-theme papirus-icon-theme qt6ct-kde)
EXTRAS=(mpvpaper ytmdesktop zen-browser-bin)
OPTIONAL_APPS=(yazi discord)
FAILED=()

# layer required|optional NAME PKG...: a required layer failing stops the install;
# an optional one is noted and reported at the end
layer() {
    local need="$1" name="$2"
    shift 2
    info "$name: $*"
    aur "$@" && return 0
    if [[ "$need" == required ]]; then
        warn "Couldn't install the $name packages, which everything else needs. Fix that and run this again."
        exit 1
    fi
    warn "Couldn't install some $name packages; carrying on."
    FAILED+=("$name")
}

if ask packages "Install the packages (a list follows, essentials first)?"; then
    layer required foundation "${FOUNDATION[@]}"
    layer required session "${SESSION[@]}"
    layer required rescue-tools "${RESCUE[@]}"
    layer optional shell "${SHELL_PKGS[@]}"
    layer optional desktop "${DESKTOP[@]}"
    layer optional extras "${EXTRAS[@]}"
fi
for pkg in "${OPTIONAL_APPS[@]}"; do
    if ask "optional-$pkg" "Optional: install $pkg?" n; then
        layer optional "$pkg" "$pkg"
    fi
done
# ~/Pictures etc. -- the wallpaper folder and mpvpaper.service expect ~/Pictures/Wallpapers
command -v xdg-user-dirs-update >/dev/null && run xdg-user-dirs-update
run mkdir -p "$HOME/Pictures/Wallpapers"
# Default video wallpaper (the starfield also used on the login screen)
[[ -e "$HOME/Pictures/Wallpapers/cosmic_long.mp4" ]] ||
    run cp "$REPO/assets/cosmic_long.mp4" "$HOME/Pictures/Wallpapers/cosmic_long.mp4"

# --- step 3: configs ----------------------------------------------------------

step "Configs -> ~/.config (symlinks; existing files backed up)"
# carry <config path>: a gitignored runtime file that lives in a folder about to
# be linked (the folder moves to the backup, so it would be left behind): copy
# it into the repo's copy of that folder, where the app will find it again
carry() {
    local src="$HOME/.config/$1" dst="$REPO/config/$1"
    [[ -f "$src" && ! -e "$dst" ]] || return 0
    run cp -p "$src" "$dst"
    info "carried $src"
}
carry fish/fish_variables  # universal variables: fish_user_paths (PATH), colours
carry yazi/vfs.toml

# Folders the repo owns outright. (Runtime files some apps drop in them, like
# fish_variables, are gitignored.)
for name in hypr quickshell uwsm kitty fish fastfetch fuzzel cava pipewire; do
    link "config/$name" "$HOME/.config/$name"
done
link config/starship.toml "$HOME/.config/starship.toml"

# caelestia: Nexus saves your settings (weather location, panels, ...) into
# shell.json, so that one is copied; the rest of the folder is ours and linked
seed config/caelestia/shell.json "$HOME/.config/caelestia/shell.json"
for f in hypr-user.conf hypr-user.lua hypr-vars.conf hypr-vars.lua user-config.fish; do
    link "config/caelestia/$f" "$HOME/.config/caelestia/$f"
done

# Optional apps: only if installed (herdr's config is linked in step 8, after
# it may have been installed)
command -v yazi >/dev/null && link config/yazi "$HOME/.config/yazi"

# YouTube Music: copied once, not linked -- it keeps a browser cache in this
# folder and saves settings by replacing the file, which would break a symlink
seed "config/YouTube Music Desktop App/config.json" "$HOME/.config/YouTube Music Desktop App/config.json"

# udiskie: written, not linked, so your automount choice stays on this machine
UDISKIE="$HOME/.config/udiskie/config.yml"
if ask automount "Automount USB drives when plugged in? (No = mount from the tray/notification yourself)"; then
    automount=true
else
    automount=false
fi
if [[ -e "$UDISKIE" || -L "$UDISKIE" ]]; then
    backup_path "$UDISKIE"
fi
run mkdir -p "$(dirname "$UDISKIE")"
if (( DRY_RUN )); then
    info "would write $UDISKIE (automount: $automount)"
else
    sed "s/^  automount: .*/  automount: $automount/" "$REPO/config/udiskie/config.yml" > "$UDISKIE"
    info "wrote   $UDISKIE (automount: $automount)"
fi

# --- step 4: scripts and user services -----------------------------------------

step "Scripts and user services"
for f in "$REPO"/home/.local/bin/*; do
    link "home/.local/bin/$(basename "$f")" "$HOME/.local/bin/$(basename "$f")"
done
for f in "$REPO"/home/.config/systemd/user/*; do
    link "home/.config/systemd/user/$(basename "$f")" "$HOME/.config/systemd/user/$(basename "$f")"
done
run systemctl --user daemon-reload

# --- step 5: personalise ---------------------------------------------------------

# valid_coords LAT LON -> 0 if both are decimals within range
valid_coords() {
    [[ "$1" =~ ^-?[0-9]+(\.[0-9]+)?$ && "$2" =~ ^-?[0-9]+(\.[0-9]+)?$ ]] &&
        awk -v a="$1" -v o="$2" 'BEGIN { exit !(a >= -90 && a <= 90 && o >= -180 && o <= 180) }'
}

# lookup_city NAME -> prints up to 5 "lat lon label" lines from Open-Meteo
# (place-name search, no API key); coordinates rounded to 2 decimals (~1 km),
# plenty for sunrise/sunset and vaguer than a street
lookup_city() {
    local query results
    query="$(jq -rn --arg c "$1" '$c | @uri')"
    results="$(curl -fsS --max-time 10 \
        "https://geocoding-api.open-meteo.com/v1/search?name=${query}&count=5&language=en&format=json")" || return 1
    jq -r '.results // [] | .[] |
        "\(.latitude * 100 | round / 100) \(.longitude * 100 | round / 100) \(.name)\(if .admin1 then ", " + .admin1 else "" end), \(.country // "?")"' \
        <<<"$results"
}

# pick_city -> sets lat/lon interactively from a city search
pick_city() {
    local city matches count choice
    read -rp "  City or town: " city
    [[ -n "$city" ]] || return 1
    matches="$(lookup_city "$city")" || { info "Couldn't reach the lookup service."; return 1; }
    [[ -n "$matches" ]] || { info "No matches for \"$city\"."; return 1; }
    count="$(wc -l <<<"$matches")"
    cut -d' ' -f3- <<<"$matches" | nl -w5 -s') '
    read -rp "  Pick 1-$count: " choice
    [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= count )) || return 1
    read -r lat lon _ <<<"$(sed -n "${choice}p" <<<"$matches")"
}

save_location() {
    run mkdir -p "$(dirname "$LOC_FILE")"
    if (( DRY_RUN )); then
        info "would write $LOC_FILE ($lat, $lon)"
    else
        printf 'LAT="%s"\nLON="%s"\n' "$lat" "$lon" > "$LOC_FILE"
        info "saved   $lat, $lon"
    fi
}

step "Your location (day/night colour scheme)"
info "Used only to look up sunrise/sunset, so the colours switch around dawn and dusk."
info "The times are estimates from your city's approximate position -- good to a few"
info "minutes, which is all a colour switch needs. Skip to use fixed 08:00 / 19:00."
LOC_FILE="$HOME/.config/caelestia-sundown/location"
lat="" lon=""
if [[ -n "$CITY" ]]; then
    match="$(lookup_city "$CITY" | head -n1)" || match=""
    if [[ -n "$match" ]]; then
        read -r lat lon label <<<"$match"
        info "found   $label"
        save_location
    else
        warn "No location found for \"$CITY\"; using fixed 08:00 / 19:00."
    fi
elif [[ -n "${ANSWERS[location]:-}" ]]; then
    case "${ANSWERS[location]}" in
        keep) info "Keeping the current location, if any." ;;
        skip) info "Skipped." ;;
        *)
            IFS=, read -r lat lon <<<"${ANSWERS[location]}"
            if valid_coords "$lat" "$lon"; then save_location; else warn "Invalid --location, skipped."; fi
            ;;
    esac
else
    keep=0
    if [[ -f "$LOC_FILE" ]]; then
        info "Current: $(tr '\n' ' ' < "$LOC_FILE")"
        ask location-keep "Keep it?" && keep=1
    fi
    if (( ! keep )) && ask location-set "Set your location now?" "$( (( INTERACTIVE )) && echo y || echo n)"; then
        if ! pick_city; then
            info "Enter coordinates instead (decimal degrees), or leave blank to skip."
            read -rp "  Latitude  (-90 to 90, e.g. 51.51):    " lat
            read -rp "  Longitude (-180 to 180, e.g. -0.13): " lon
        fi
        if [[ -n "$lat" ]] && valid_coords "$lat" "$lon"; then
            save_location
        else
            info "No valid location, skipped. Re-run the installer or edit $LOC_FILE later."
        fi
    fi
fi

# --- step 6: services ------------------------------------------------------------

step "Services"
if ask timers "Enable the day/night scheme timers?"; then
    run systemctl --user enable --now caelestia-sundown-fetch.timer caelestia-sundown-reconcile.timer
fi
info "Video wallpaper: on by default (the starfield). Switch it off, pick another file or"
info "set its memory limit in Nexus > Wallpaper & style."

# --- step 7: login screen (sudo) ---------------------------------------------------

step "Login screen: SDDM + Sugar Candy (needs sudo)"
info "Adds a video background and a restyled login box to the Sugar Candy theme."
if ask sddm "Set up SDDM?" n; then
    aur sddm sddm-theme-sugar-candy-git qt5-multimedia qt5-quickcontrols2 qt5-graphicaleffects \
        gst-libav gst-plugins-good gst-plugins-bad  # MP4 reading, H.264 parsing and decoding
    # Our own copy of the theme: the package owns Sugar-Candy/Main.qml, so its
    # next update would silently replace the video version with the stock one
    STOCK=/usr/share/sddm/themes/Sugar-Candy
    THEME=/usr/share/sddm/themes/sugar-candy-video
    priv rm -rf "$THEME"
    priv cp -r "$STOCK" "$THEME"
    priv cp "$REPO/system/sddm/Sugar-Candy/Main.qml" "$REPO/system/sddm/Sugar-Candy/theme.conf" "$THEME/"
    priv cp "$REPO/assets/cosmic_long.mp4" "$THEME/Backgrounds/"
    priv sed -i 's/^Name=.*/Name=Sugar Candy (video)/' "$THEME/metadata.desktop"
    priv mkdir -p /etc/sddm.conf.d
    priv cp "$REPO/system/sddm/zz-dotfiles-theme.conf" /etc/sddm.conf.d/

    # Only one login manager can be enabled; ask before replacing another
    current="$(basename "$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null)" .service)"
    if [[ -z "$current" || "$current" == "display-manager" || "$current" == sddm ]]; then
        priv systemctl enable sddm
    elif ask switch-dm "$current is your login manager now. Switch to SDDM?" n; then
        priv systemctl disable "$current"
        priv systemctl enable sddm
    else
        info "Kept $current; the theme is installed for whenever you switch."
    fi
fi

# --- step 8: optional extras ---------------------------------------------------------

step "Optional extras"
# An existing fail2ban setup is someone's own security config: never touch it
if pacman -Qq fail2ban >/dev/null 2>&1 || [[ -e /etc/fail2ban/jail.local ]]; then
    info "fail2ban is already set up here; leaving it alone."
elif ask fail2ban "fail2ban (bans repeated failed SSH logins; only useful if you run SSH)?" n; then
    aur fail2ban
    priv cp "$REPO/system/optional/jail.local" /etc/fail2ban/jail.local
    priv systemctl enable --now fail2ban
fi

HERDR="$HOME/.local/bin/herdr"
if ! command -v herdr >/dev/null && [[ ! -x "$HERDR" ]] &&
    ask herdr "herdr (background terminal server for AI coding agents, https://herdr.dev)?" n; then
    # Official installer, piped from herdr.dev: puts the binary in ~/.local/bin.
    # Whatever checks it does happen inside their script; this one trusts the
    # download as-is (HTTPS only). Opt-in, default no.
    if (( DRY_RUN )); then
        info "would run: curl -fsSL https://herdr.dev/install.sh | sh"
    else
        curl -fsSL https://herdr.dev/install.sh | sh
    fi
fi
if command -v herdr >/dev/null || [[ -x "$HERDR" ]]; then
    # herdr keeps logs, sockets and session state next to its config, so link
    # only the config file rather than the whole folder
    link config/herdr/config.toml "$HOME/.config/herdr/config.toml"
fi

(( PROGRESS )) || printf '\n\e[1mDone\e[0m\n'
if (( ${#FAILED[@]} )); then
    warn "Not everything installed: ${FAILED[*]}. Run ./install.sh again to retry (it's safe to repeat)."
    [[ " ${FAILED[*]} " == *" shell "* ]] &&
        warn "Without the shell you still get Hyprland: Super + Return opens a terminal."
fi
info "Log out and pick the Hyprland (uwsm) session."
[[ -d "$BACKUP" ]] && info "Your previous files are in $BACKUP"
info "Super + Return opens a terminal; Nexus > Shell > Shortcuts lists every keybind."
(( PROGRESS )) && printf '@@done\n'
exit 0
