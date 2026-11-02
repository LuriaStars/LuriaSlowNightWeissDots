pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.components
import qs.components.controls
import qs.modules.nexus.common

ColumnLayout {
    id: root

    required property string categoryName
    property bool first

    readonly property var binds: HyprlandKeybinds.keybinds.filter(b => (b.description ?? "").startsWith(root.categoryName + ":"))
    readonly property var modBlacklist: ["SUPER_L", "SUPER_R"]

    spacing: 0
    visible: binds.length > 0

    function modMaskToStringList(modmask: int): list<string> {
        const list = [];
        if (modmask & (1 << 2))
            list.push("Ctrl");
        if (modmask & (1 << 6))
            list.push("Super");
        if (modmask & (1 << 0))
            list.push("Shift");
        if (modmask & (1 << 3))
            list.push("Alt");
        return list;
    }

    SectionHeader {
        text: root.categoryName
        first: root.first
    }

    Repeater {
        model: root.binds

        delegate: ConnectedRect {
            id: bindRow

            required property var modelData
            required property int index

            first: index === 0
            last: index === root.binds.length - 1

            Layout.fillWidth: true
            implicitHeight: rowLayout.implicitHeight + Tokens.padding.medium * 2

            RowLayout {
                id: rowLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.medium

                Row {
                    spacing: Tokens.spacing.extraSmall

                    Repeater {
                        model: root.modMaskToStringList(bindRow.modelData.modmask ?? 0)

                        delegate: KeyChip {
                            required property string modelData
                            key: modelData
                        }
                    }

                    KeyChip {
                        visible: bindRow.modelData.key.length > 0 && !root.modBlacklist.includes(bindRow.modelData.key)
                        key: bindRow.modelData.key
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    text: bindRow.modelData.description.substring(bindRow.modelData.description.indexOf(":") + 1).trim()
                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                }
            }
        }
    }
}
