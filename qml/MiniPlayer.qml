import QtQuick 2.12

import Audiobook 1.0
import "."
import "components"

// Compact player docked at the bottom of the library.
Rectangle {
    id: mini
    signal expand()

    height: units.gu(8)
    color: Theme.surface

    ThinProgress {
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: units.dp(2)
        radius: 0
        color: "transparent"
        value: Player.durationMs > 0 ? Player.positionMs / Player.durationMs : 0
    }

    MouseArea {
        anchors.fill: parent
        onClicked: mini.expand()
        property real startY: 0
        onPressed: startY = mouse.y
        onReleased: if (startY - mouse.y > units.gu(3)) mini.expand()
    }

    CoverImage {
        id: thumb
        anchors { left: parent.left; leftMargin: Theme.s2; verticalCenter: parent.verticalCenter }
        width: units.gu(5.5)
        height: width
        radius: units.gu(0.6)
        source: Player.cover
        title: Player.title
    }

    Column {
        anchors {
            left: thumb.right; leftMargin: Theme.s2
            right: controls.left; rightMargin: Theme.s1
            verticalCenter: parent.verticalCenter
        }
        spacing: units.dp(2)
        Text {
            width: parent.width
            text: Player.title
            color: Theme.text
            font.pixelSize: Theme.fontCaption + units.dp(1)
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: (Player.chapterTitle || Player.author)
                  + (Math.abs(Player.rate - 1) > 0.001 ? "  ·  " + Theme.formatRate(Player.rate) : "")
            color: Theme.textSecondary
            font.pixelSize: Theme.fontTiny
            elide: Text.ElideRight
        }
    }

    Row {
        id: controls
        anchors { right: parent.right; rightMargin: Theme.s1; verticalCenter: parent.verticalCenter }

        IconButton {
            name: "replay30"
            iconSize: units.gu(3.2)
            onClicked: Player.skip(-30000)
        }
        IconButton {
            name: Player.playing ? "pause" : "play"
            iconSize: units.gu(3)
            onClicked: Player.toggle()
        }
    }
}
