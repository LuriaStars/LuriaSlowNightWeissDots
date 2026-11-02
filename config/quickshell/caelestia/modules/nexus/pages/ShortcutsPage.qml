import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.pages.shortcuts

PageBase {
    id: root

    title: Tr.tr("Shortcuts")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.large

        Repeater {
            model: HyprlandKeybinds.keybindCategories

            delegate: ShortcutsCategory {
                required property string modelData
                required property int index

                Layout.fillWidth: true
                categoryName: modelData
                first: index === 0
            }
        }
    }
}
