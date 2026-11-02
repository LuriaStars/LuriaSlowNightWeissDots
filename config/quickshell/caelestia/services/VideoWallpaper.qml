pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.utils

// Video wallpaper through mpvpaper.service. Its settings live in
// ~/.config/mpvpaper/env (read by the unit on every start), outside the dotfiles
// repo. Turning it on also hides caelestia's own wallpaper, which sits on the
// same layer and would otherwise cover the video.
Singleton {
    id: root

    readonly property string envPath: `${Quickshell.env("XDG_CONFIG_HOME") || `${Paths.home}/.config`}/mpvpaper/env`
    readonly property string defaultSource: `${Paths.pictures}/Wallpapers/cosmic_long.mp4`

    property bool enabled: true // matches the unit default when there is no env file yet
    property string source: defaultSource
    property string device: "/dev/dri/renderD128"
    property bool sourceExists: true

    // Memory ceiling (MiB) at which systemd kills and restarts mpvpaper, which
    // leaks over time. 0 = no limit. memoryCurrent is live usage while running.
    property real memoryMax
    property real memoryCurrent
    property bool monitoring // set while the settings page is open

    function setEnabled(value: bool): void {
        enabled = value;
        GlobalConfig.background.wallpaperEnabled = !value;
        save();
    }

    function setSource(path: string): void {
        source = path ? Paths.absolutePath(path) : defaultSource;
        save();
    }

    // Writes the env file, then starts/restarts or stops the unit to match.
    // Values go in as arguments, never spliced into the script.
    function save(): void {
        const esc = s => s.replace(/(["\\])/g, "\\$1");
        saveProc.command = ["sh", "-c", `
            mkdir -p "$(dirname "$1")" &&
            printf 'ENABLED=%s\\nWALLPAPER="%s"\\nVAAPI_DEVICE="%s"\\n' "$2" "$3" "$4" > "$1" &&
            if [ "$2" = 1 ]; then systemctl --user restart mpvpaper.service; else systemctl --user stop mpvpaper.service; fi
        `, "sh", envPath, enabled ? "1" : "0", esc(source), esc(device)];
        saveProc.running = true;
        checkSource();
    }

    function setMemoryMax(mib: real): void {
        console.info(`VideoWallpaper: memory limit -> ${Math.round(mib)} MiB`);
        memoryMax = mib;
        limitProc.command = ["systemctl", "--user", "set-property", "mpvpaper.service", `MemoryMax=${Math.round(mib)}M`];
        limitProc.running = true;
    }

    function refreshMemory(): void {
        memProc.running = true;
    }

    function checkSource(): void {
        existsProc.command = ["test", "-f", source];
        existsProc.running = true;
    }

    Component.onCompleted: refreshMemory()

    Process {
        id: saveProc
    }

    Process {
        id: limitProc

        onExited: code => {
            if (code !== 0)
                console.warn(`VideoWallpaper: set-property failed (exit ${code})`);
            root.refreshMemory();
        }
    }

    Process {
        id: memProc

        command: ["systemctl", "--user", "show", "mpvpaper.service", "-p", "MemoryMax", "-p", "MemoryCurrent"]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.trim().split("\n")) {
                    const [key, value] = line.split("=");
                    // "infinity" / "[not set]" read as 0 (no limit / not running)
                    const mib = /^\d+$/.test(value) ? Number(value) / 1048576 : 0;
                    if (key === "MemoryMax")
                        root.memoryMax = mib;
                    else if (key === "MemoryCurrent")
                        root.memoryCurrent = mib;
                }
            }
        }
    }

    Timer {
        interval: 3000
        repeat: true
        triggeredOnStart: true
        running: root.monitoring
        onTriggered: root.refreshMemory()
    }

    Process {
        id: existsProc

        onExited: code => root.sourceExists = code === 0
    }

    FileView {
        printErrors: false
        path: root.envPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            for (const line of text().split("\n")) {
                const m = line.match(/^(\w+)="?(.*?)"?$/);
                if (!m)
                    continue;
                const value = m[2].replace(/\\(["\\])/g, "$1");
                if (m[1] === "ENABLED")
                    root.enabled = value === "1";
                else if (m[1] === "WALLPAPER")
                    root.source = value;
                else if (m[1] === "VAAPI_DEVICE")
                    root.device = value;
            }
            root.checkSource();
        }
    }
}
