pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var abbreviations: []
    property var functions: []

    Process {
        id: getCommands
        running: true
        command: ["sh", `${Quickshell.shellDir}/assets/list_fish_commands.sh`]

        stdout: StdioCollector {
            onStreamFinished: {
                const abbrs = [];
                const fns = [];
                for (const line of text.split("\n")) {
                    if (!line)
                        continue;
                    const [kind, name, value] = line.split("\t");
                    if (kind === "abbr")
                        abbrs.push({
                            name,
                            expansion: value
                        });
                    else if (kind === "function")
                        fns.push({
                            name,
                            description: value
                        });
                }
                root.abbreviations = abbrs;
                root.functions = fns;
            }
        }
    }
}
