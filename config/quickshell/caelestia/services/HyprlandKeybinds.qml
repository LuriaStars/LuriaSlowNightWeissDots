pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root

    property var keybinds: []
    property var keybindCategories: []

    Connections {
        target: Hyprland

        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "configreloaded")
                getKeybinds.running = true;
        }
    }

    Process {
        id: getKeybinds
        running: true
        command: ["hyprctl", "binds", "-j"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const binds = JSON.parse(text);
                    const categories = [];
                    for (const bind of binds) {
                        const desc = bind.description ?? "";
                        const sep = desc.indexOf(":");
                        if (sep === -1)
                            continue;
                        const category = desc.substring(0, sep);
                        if (!categories.includes(category))
                            categories.push(category);
                    }
                    root.keybinds = binds;
                    root.keybindCategories = categories;
                } catch (e) {
                    console.error("[HyprlandKeybinds] Failed to parse hyprctl binds -j:", e);
                }
            }
        }
    }
}
