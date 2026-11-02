pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.services
import qs.modules.nexus.common

Column {
    id: root

    padding: Tokens.padding.large
    spacing: Tokens.spacing.large

    StyledText {
        text: Tr.tr("Command Center")
        font: Tokens.font.title.small
    }

    StyledFlickable {
        id: flickable

        width: 420
        implicitHeight: 500
        clip: true
        contentWidth: width
        contentHeight: layout.implicitHeight

        ColumnLayout {
            id: layout

            width: flickable.width
            spacing: Tokens.spacing.large

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                visible: FishCommands.abbreviations.length > 0

                SectionHeader {
                    text: Tr.tr("Abbreviations")
                    first: true
                }

                Repeater {
                    model: FishCommands.abbreviations

                    delegate: ConnectedRect {
                        id: abbrRow

                        required property var modelData
                        required property int index

                        first: index === 0
                        last: index === FishCommands.abbreviations.length - 1

                        Layout.fillWidth: true
                        implicitHeight: abbrRowLayout.implicitHeight + Tokens.padding.medium * 2

                        RowLayout {
                            id: abbrRowLayout

                            anchors.fill: parent
                            anchors.margins: Tokens.padding.medium
                            anchors.leftMargin: Tokens.padding.largeIncreased
                            anchors.rightMargin: Tokens.padding.largeIncreased
                            spacing: Tokens.spacing.medium

                            StyledText {
                                text: abbrRow.modelData.name
                                font: Tokens.font.body.small
                            }

                            StyledText {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignRight
                                text: abbrRow.modelData.expansion
                                font: Tokens.font.label.small
                                color: Colours.palette.m3onSurfaceVariant
                                elide: Text.ElideLeft
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                visible: FishCommands.functions.length > 0

                SectionHeader {
                    text: Tr.tr("Functions")
                }

                Repeater {
                    model: FishCommands.functions

                    delegate: ConnectedRect {
                        id: fnRow

                        required property var modelData
                        required property int index

                        first: index === 0
                        last: index === FishCommands.functions.length - 1

                        Layout.fillWidth: true
                        implicitHeight: fnRowLayout.implicitHeight + Tokens.padding.medium * 2

                        ColumnLayout {
                            id: fnRowLayout

                            anchors.fill: parent
                            anchors.margins: Tokens.padding.medium
                            anchors.leftMargin: Tokens.padding.largeIncreased
                            anchors.rightMargin: Tokens.padding.largeIncreased
                            spacing: 0

                            StyledText {
                                text: fnRow.modelData.name
                                font: Tokens.font.body.small
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: fnRow.modelData.description
                                font: Tokens.font.label.small
                                color: Colours.palette.m3onSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }
    }
}
