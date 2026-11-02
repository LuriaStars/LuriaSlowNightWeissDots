import QtQuick
import Caelestia.Config
import qs.services
import qs.components

StyledRect {
    id: root

    required property string key

    implicitWidth: Math.max(label.implicitWidth + Tokens.padding.medium * 2, implicitHeight)
    implicitHeight: label.implicitHeight + Tokens.padding.small * 2

    radius: Tokens.rounding.small
    color: Colours.tPalette.m3surfaceContainerHigh
    border.width: 1
    border.color: Colours.palette.m3outlineVariant

    StyledText {
        id: label

        anchors.centerIn: parent
        text: root.key
        font: Tokens.font.body.small
        color: Colours.palette.m3onSurfaceVariant
    }
}
