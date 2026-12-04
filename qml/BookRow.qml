import QtQuick 2.12

import Audiobook 1.0
import "."
import "components"

// One book in the library list. Uses the Library model roles.
Item {
    id: row
    signal clicked()
    signal pressAndHold()

    readonly property bool isCurrent: Player.bookId === model.bookId
    readonly property real position: isCurrent ? Player.positionMs : model.positionMs
    readonly property real duration: isCurrent ? Math.max(Player.durationMs, model.durationMs) : model.durationMs
    readonly property real progress: model.finished ? 1 : (duration > 0 ? position / duration : 0)

    height: units.gu(11)

    Rectangle {
        anchors.fill: parent
        color: Theme.surface
        opacity: area.pressed ? 1 : 0
    }

    CoverImage {
        id: cover
        anchors { left: parent.left; leftMargin: Theme.s2; verticalCenter: parent.verticalCenter }
        width: units.gu(8.5)
        height: width
        radius: units.gu(0.8)
        source: model.cover
        title: model.title
    }

    Column {
        anchors {
            left: cover.right; leftMargin: Theme.s2
            right: parent.right; rightMargin: Theme.s2
            verticalCenter: parent.verticalCenter
        }
        spacing: units.dp(3)

        Text {
            width: parent.width
            text: model.title
            color: row.isCurrent ? Theme.accent : Theme.text
            font.pixelSize: Theme.fontBody
            font.weight: Font.DemiBold
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: model.author
            visible: text !== ""
            color: Theme.textSecondary
            font.pixelSize: Theme.fontCaption
            elide: Text.ElideRight
        }
        Item { width: 1; height: units.dp(4) }
        Row {
            width: parent.width
            spacing: Theme.s1

            RingProgress {
                visible: row.progress > 0 && !model.finished
                width: units.gu(2); height: width
                anchors.verticalCenter: parent.verticalCenter
                value: row.progress
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: model.finished ? Theme.accent : Theme.textTertiary
                font.pixelSize: Theme.fontTiny
                text: {
                    if (!model.ready && row.duration <= 0)
                        return i18n.tr("Reading…")
                    if (model.finished)
                        return i18n.tr("Finished")
                    if (row.progress <= 0)
                        return Theme.formatDuration(row.duration)
                                + (model.chapterCount > 0 ? "  ·  " + i18n.tr("%1 chapters").arg(model.chapterCount) : "")
                    return i18n.tr("%1 left").arg(Theme.formatDuration(Math.max(0, row.duration - row.position) / model.rate))
                }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        onClicked: row.clicked()
        onPressAndHold: row.pressAndHold()
    }
}
