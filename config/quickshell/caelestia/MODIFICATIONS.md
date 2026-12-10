# Modifications

This directory is a modified copy of [caelestia-shell](https://github.com/caelestia-dots/shell),
licensed under the GNU General Public License v3.0 (see `LICENSE`). It is based on upstream commit
`d999d4878ee4cec134168e60d913714566a8cfa6` (see `REVISION`, caelestia-shell v2.5.0) and is
distributed under the same licence.

Changes made relative to upstream, 2026-07 to 2026-11:

## Added

- **Nexus › Shell › Shortcuts** — read-only Hyprland keybind cheatsheet, grouped by the
  `"Category: text"` convention in each bind's `description`
  (`modules/nexus/pages/ShortcutsPage.qml`, `services/HyprlandKeybinds.qml`).
- **Command Center drawer** — fish abbreviations and documented functions, opened together with
  the session menu (`modules/commandcenter/`, `services/FishCommands.qml`,
  `assets/list_fish_commands.sh`, wiring in `modules/drawers/Panels.qml`).
- **Nexus › Connectivity › Lights** — optional smart-bulb page: power, hue/saturation picker,
  temperature and brightness. Dormant unless a `bulbd` bridge is listening on
  `$XDG_RUNTIME_DIR/bulbd.sock` (`modules/nexus/pages/LightsPage.qml`, `services/Lights.qml`).
- **Desktop visualiser toggle** in Nexus › Wallpaper & style (`background.visualiser.enabled`).
- **Video wallpaper controls** in Nexus › Wallpaper & style: on/off (also flips
  `background.wallpaperEnabled`), video file, and a live mpvpaper memory readout with an adjustable
  restart ceiling (`services/VideoWallpaper.qml`).
- `bongoskelly.gif` and `kurukurucat.gif` in `assets/`.

## Changed / fixed

- Notifications: interactive prompts flagged `resident` no longer auto-close after 5s; null-safety
  in `NotifData.qml`.
- Session menu and Command Center toggle in one handler, fixing a race where the two drawers could
  desync and alternate.
- Lock + DPMS-off as one atomic action instead of two racing timers.
- Bar: status icons split into separate Battery / Bluetooth / Lock components; workspace-focus
  shape pool trimmed to shapes that read at bar-icon size.
- Page and service registrations in `modules/nexus/PageRegistry.qml` and
  `modules/nexus/PageCompRegistry.qml` for the pages above.
