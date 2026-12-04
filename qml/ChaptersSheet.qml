import QtQuick 2.12

import Audiobook 1.0
import "."
import "components"

Sheet {
    id: sheet
    title: i18n.tr("Chapters")
    maxHeightRatio: 0.9

    onIsOpenChanged: if (isOpen) list.positionViewAtIndex(Math.max(0, Player.chapterIndex - 2), ListView.Beginning)

    ListView {
        id: list
        width: parent.width
        height: Math.min(contentHeight, sheet.height * sheet.maxHeightRatio - units.gu(10))
        clip: true
        model: Player.chapters
        boundsBehavior: Flickable.StopAtBounds

        delegate: Item {
            id: row
            readonly property bool current: index === Player.chapterIndex
            readonly property bool done: index < Player.chapterIndex
            width: list.width
            height: units.gu(7)

            Rectangle {
                anchors.fill: parent
                color: area.pressed ? Theme.surfaceHigh : (row.current ? Theme.accentSoft : "transparent")
            }

            Text {
                id: number
                anchors { left: parent.left; leftMargin: Theme.s3; verticalCenter: parent.verticalCenter }
                width: units.gu(4)
                text: index + 1
                color: row.current ? Theme.accent : Theme.textTertiary
                font.pixelSize: Theme.fontCaption
                font.weight: Font.DemiBold
            }

            Column {
                anchors {
                    left: number.right; right: duration.left; rightMargin: Theme.s2
                    verticalCenter: parent.verticalCenter
                }
                Text {
                    width: parent.width
                    text: modelData.title
                    color: row.current ? Theme.accent : (row.done ? Theme.textSecondary : Theme.text)
                    font.pixelSize: Theme.fontBody
                    font.weight: row.current ? Font.DemiBold : Font.Normal
                    elide: Text.ElideRight
                }
                Text {
                    visible: row.current
                    text: Player.playing ? i18n.tr("Now playing") : i18n.tr("Paused here")
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontTiny
                }
            }

            Text {
                id: duration
                anchors { right: parent.right; rightMargin: Theme.s3; verticalCenter: parent.verticalCenter }
                text: Theme.formatTime(modelData.durationMs)
                color: Theme.textTertiary
                font.pixelSize: Theme.fontCaption
            }

            MouseArea {
                id: area
                anchors.fill: parent
                onClicked: {
                    Player.jumpToChapter(index)
                    if (!Player.playing)
                        Player.play()
                    sheet.close()
                }
            }
        }
    }
}
