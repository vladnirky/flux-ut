import QtQuick 2.12

import Audiobook 1.0
import "."
import "components"

// "Continue listening" hero at the top of the library.
Rectangle {
    id: card
    property var book: null
    signal open()

    readonly property bool isCurrent: book !== null && Player.bookId === book.bookId
    readonly property real position: isCurrent ? Player.positionMs : (book ? book.positionMs : 0)
    readonly property real duration: book ? Math.max(book.durationMs, isCurrent ? Player.durationMs : 0) : 0

    height: visible ? units.gu(19) : 0
    radius: Theme.radiusLarge
    color: Theme.surface
    clip: true

    MouseArea {
        anchors.fill: parent
        onClicked: card.open()
    }

    CoverImage {
        id: cover
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: Theme.s2 }
        width: height
        source: card.book ? card.book.cover : ""
        title: card.book ? card.book.title : ""
        shadow: true
    }

    Column {
        anchors {
            left: cover.right; leftMargin: Theme.s2
            right: parent.right; rightMargin: Theme.s2
            top: cover.top
        }
        spacing: units.dp(3)

        Text {
            text: i18n.tr("CONTINUE LISTENING")
            color: Theme.accent
            font.pixelSize: Theme.fontTiny
            font.weight: Font.Bold
            font.letterSpacing: units.dp(1.2)
        }
        Text {
            width: parent.width
            text: card.book ? card.book.title : ""
            color: Theme.text
            font.pixelSize: Theme.fontBody + units.dp(1)
            font.weight: Font.Bold
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: card.book ? card.book.author : ""
            visible: text !== ""
            color: Theme.textSecondary
            font.pixelSize: Theme.fontCaption
            elide: Text.ElideRight
        }
    }

    // Progress like in the list: small ring, then the time left.
    Row {
        anchors {
            left: cover.right; leftMargin: Theme.s2
            bottom: cover.bottom
        }
        spacing: Theme.s1

        RingProgress {
            anchors.verticalCenter: parent.verticalCenter
            width: units.gu(2); height: width
            value: card.duration > 0 ? card.position / card.duration : 0
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: i18n.tr("%1 left").arg(Theme.formatDuration(
                      Math.max(0, card.duration - card.position) / (card.book ? card.book.rate : 1)))
            color: Theme.textSecondary
            font.pixelSize: Theme.fontTiny
        }
    }

    Rectangle {
        id: play
        anchors { right: parent.right; bottom: parent.bottom; margins: Theme.s2 }
        width: units.gu(6); height: width; radius: width / 2
        color: playArea.pressed ? Theme.accentPressed : Theme.accent

        Glyph {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: card.isCurrent && Player.playing ? 0 : units.dp(1.5)
            width: units.gu(2.8); height: width
            name: card.isCurrent && Player.playing ? "pause" : "play"
            color: Theme.textOnAccent
        }
        MouseArea {
            id: playArea
            anchors.fill: parent
            onClicked: {
                if (card.isCurrent)
                    Player.toggle()
                else
                    Player.open(card.book.bookId, true)
            }
        }
    }
}
