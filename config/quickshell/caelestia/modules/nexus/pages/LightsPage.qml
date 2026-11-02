pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Lights")

    Component.onCompleted: Lights.refresh()
    onVisibleChanged: {
        if (visible)
            Lights.refresh();
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        ToggleRow {
            first: true
            text: Tr.tr("Habitación estudio")
            subtext: !Lights.available ? Tr.tr("Optional: needs the bulbd bridge running") : !Lights.reachable ? Tr.tr("Bulb not responding, power-cycle it once at the wall") : Lights.mode === "colour" ? Tr.tr("Colour") : Tr.tr("White")
            checked: Lights.on
            onToggled: {
                Lights.setOn(checked);
                // Clicking assigns checked directly, which drops the binding;
                // restore it so later state refreshes still move the switch
                checked = Qt.binding(() => Lights.on);
            }
        }

        // Colour picker: hue along x, saturation along y (full at the top)
        ConnectedRect {
            Layout.fillWidth: true
            implicitHeight: pickerLayout.implicitHeight + Tokens.padding.largeIncreased * 2
            enabled: Lights.on

            RowLayout {
                id: pickerLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.medium

                MaterialIcon {
                    Layout.alignment: Qt.AlignTop
                    text: "palette"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.medium
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.medium

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.small

                        StyledText {
                            Layout.fillWidth: true
                            text: Tr.tr("Colour")
                            font: Tokens.font.body.small
                        }

                        StyledRect {
                            implicitWidth: Tokens.padding.large * 2
                            implicitHeight: Tokens.padding.medium * 2
                            radius: Tokens.rounding.full
                            color: Qt.hsva(Lights.hue, Lights.saturation, 1, 1)
                            border.width: Lights.mode === "colour" ? 2 : 0
                            border.color: Colours.palette.m3onSurface
                        }
                    }

                    Item {
                        id: picker

                        function pick(x: real, y: real): void {
                            const h = Math.max(0, Math.min(1, x / width));
                            const s = 1 - Math.max(0, Math.min(1, y / height));
                            Lights.setColour(h, s);
                        }

                        Layout.fillWidth: true
                        implicitHeight: 140
                        opacity: enabled ? 1 : 0.38

                        Rectangle {
                            anchors.fill: parent
                            radius: Tokens.rounding.small

                            gradient: Gradient {
                                orientation: Gradient.Horizontal

                                GradientStop { position: 0 / 6; color: "#ff0000" }
                                GradientStop { position: 1 / 6; color: "#ffff00" }
                                GradientStop { position: 2 / 6; color: "#00ff00" }
                                GradientStop { position: 3 / 6; color: "#00ffff" }
                                GradientStop { position: 4 / 6; color: "#0000ff" }
                                GradientStop { position: 5 / 6; color: "#ff00ff" }
                                GradientStop { position: 6 / 6; color: "#ff0000" }
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: Tokens.rounding.small

                            gradient: Gradient {
                                GradientStop { position: 0; color: "transparent" }
                                GradientStop { position: 1; color: "white" }
                            }
                        }

                        Rectangle {
                            x: Lights.hue * picker.width - width / 2
                            y: (1 - Lights.saturation) * picker.height - height / 2
                            implicitWidth: 18
                            implicitHeight: 18
                            radius: width / 2
                            color: Qt.hsva(Lights.hue, Lights.saturation, 1, 1)
                            border.width: 3
                            border.color: "white"
                            visible: Lights.mode === "colour"
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.CrossCursor
                            onPressed: mouse => picker.pick(mouse.x, mouse.y)
                            onPositionChanged: mouse => {
                                if (pressed)
                                    picker.pick(mouse.x, mouse.y);
                            }
                        }
                    }
                }
            }
        }

        SliderRow {
            icon: "device_thermostat"
            label: Tr.tr("Temperature")
            valueLabel: Lights.mode === "white" ? Strings.percentOne(value) + (value < 0.5 ? Tr.tr(" · warm") : Tr.tr(" · cool")) : Tr.tr("Colour mode")
            value: Lights.colourtemp
            enabled: Lights.on
            onMoved: v => Lights.setColourtemp(v)
        }

        SliderRow {
            last: true
            icon: "brightness_6"
            label: Tr.tr("Brightness")
            valueLabel: Strings.percentOne(value)
            value: Lights.brightness
            enabled: Lights.on
            onMoved: v => Lights.setBrightness(v)
        }
    }
}
