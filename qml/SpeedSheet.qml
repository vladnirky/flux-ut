import QtQuick 2.12

import Audiobook 1.0
import "."
import "components"

// The headline feature: precise, pitch-preserving speed control.
Sheet {
    id: sheet
    title: i18n.tr("Playback speed")

    readonly property var presets: [0.8, 1.0, 1.2, 1.5, 1.75, 2.0, 2.5, 3.0]
    readonly property real minRate: 0.5
    readonly property real maxRate: 3.0

    function nudge(delta) {
        Player.rate = Math.round((Player.rate + delta) * 20) / 20
    }

    Column {
        width: parent.width
        spacing: Theme.s3

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Theme.formatRate(Player.rate)
            color: Theme.accent
            font.pixelSize: units.gu(7)
            font.weight: Font.Bold
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - Theme.s4
            spacing: Theme.s1

            Rectangle {
                id: minus
                width: units.gu(5.5); height: width; radius: width / 2
                color: minusArea.pressed ? Theme.divider : Theme.surfaceHigh
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    anchors.centerIn: parent
                    text: "−"
                    color: Theme.text
                    font.pixelSize: Theme.fontTitle
                }
                MouseArea {
                    id: minusArea
                    anchors.fill: parent
                    onClicked: sheet.nudge(-0.05)
                    onPressAndHold: repeat.direction = -1
                    onReleased: repeat.direction = 0
                }
            }

            ScrubBar {
                id: slider
                width: parent.width - 2 * minus.width - 2 * parent.spacing
                anchors.verticalCenter: parent.verticalCenter
                from: sheet.minRate
                to: sheet.maxRate
                value: Player.rate
                // Rate changes are cheap, so follow the finger live.
                onDragValueChanged: if (dragging) Player.rate = Math.round(dragValue * 20) / 20
                onMoved: Player.rate = Math.round(value * 20) / 20
            }

            Rectangle {
                width: minus.width; height: width; radius: width / 2
                color: plusArea.pressed ? Theme.divider : Theme.surfaceHigh
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    anchors.centerIn: parent
                    text: "+"
                    color: Theme.text
                    font.pixelSize: Theme.fontTitle
                }
                MouseArea {
                    id: plusArea
                    anchors.fill: parent
                    onClicked: sheet.nudge(0.05)
                    onPressAndHold: repeat.direction = 1
                    onReleased: repeat.direction = 0
                }
            }
        }

        Timer {
            id: repeat
            property int direction: 0
            interval: 120
            repeat: true
            running: direction !== 0
            onTriggered: sheet.nudge(direction * 0.05)
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            columns: 4
            spacing: Theme.s1

            Repeater {
                model: sheet.presets
                delegate: PillButton {
                    width: (sheet.width - Theme.s4 - 3 * Theme.s1) / 4
                    implicitHeight: units.gu(5)
                    text: Theme.formatRate(modelData)
                    fontSize: Theme.fontCaption
                    primary: Math.abs(Player.rate - modelData) < 0.001
                    onClicked: Player.rate = modelData
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - Theme.s4
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            // Only shown when pitch correction is missing on this device.
            visible: Player.hasBook && !Player.pitchCorrection
            text: i18n.tr("Pitch correction is not available on this device.")
            color: Theme.textTertiary
            font.pixelSize: Theme.fontCaption
        }

        Item { width: 1; height: Theme.s1 }
    }
}
