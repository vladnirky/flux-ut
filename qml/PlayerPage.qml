import QtQuick 2.12
import QtGraphicalEffects 1.0
import Lomiri.Components 1.3 as Lomiri

import Audiobook 1.0
import "."
import "components"

// Full-screen player that slides up over the library.
Item {
    id: page
    readonly property bool isOpen: state === "open"
    readonly property bool hasChapters: Player.chapters.length > 0

    // Chapter-scoped scrubbing like big audiobook apps; whole book otherwise.
    readonly property real scrubFrom: hasChapters ? Player.chapterStartMs : 0
    readonly property real scrubTo: hasChapters ? Player.chapterStartMs + Player.chapterDurationMs : Player.durationMs
    readonly property real bookLeftMs: Math.max(0, Player.durationMs - Player.positionMs)

    signal showBackgroundHelp()

    function open() { state = "open" }
    function close() { closeSheets(); state = "" }

    function openSheet(name) {
        ({ speed: speedSheet, sleep: sleepSheet, chapters: chaptersSheet })[name].open()
    }
    function closeSheets() {
        speedSheet.close()
        sleepSheet.close()
        chaptersSheet.close()
    }

    y: height
    visible: y < height
    z: 20

    states: State {
        name: "open"
        PropertyChanges { target: page; y: 0 }
    }
    transitions: Transition {
        NumberAnimation { property: "y"; duration: Theme.normal + 60; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.background
    }

    // Ambient background: the cover, heavily blurred, fading into black.
    Item {
        id: ambient
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: parent.height * 0.75
        visible: Player.cover !== ""

        Image {
            id: ambientSource
            anchors.fill: parent
            source: Player.cover
            sourceSize.width: 96
            fillMode: Image.PreserveAspectCrop
            visible: false
        }
        FastBlur {
            anchors.fill: parent
            source: ambientSource
            radius: 64
            opacity: 0.55
        }
        LinearGradient {
            anchors.fill: parent
            start: Qt.point(0, 0)
            end: Qt.point(0, height)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b, 0.4) }
                GradientStop { position: 1.0; color: Theme.background }
            }
        }
    }

    // Swallow input so nothing below the page reacts.
    MouseArea { anchors.fill: parent }

    Item {
        id: topBar
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: Theme.s1 }
        height: units.gu(7)

        IconButton {
            anchors { left: parent.left; leftMargin: Theme.s1; verticalCenter: parent.verticalCenter }
            name: "chevron-down"
            onClicked: page.close()
        }

        Column {
            anchors.centerIn: parent
            width: parent.width - units.gu(16)
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: i18n.tr("NOW PLAYING")
                color: Theme.textSecondary
                font.pixelSize: Theme.fontTiny
                font.weight: Font.DemiBold
                font.letterSpacing: units.dp(1.5)
            }
        }

        IconButton {
            anchors { right: parent.right; rightMargin: Theme.s1; verticalCenter: parent.verticalCenter }
            name: "chapters"
            visible: page.hasChapters
            onClicked: chaptersSheet.open()
        }
    }

    // Swipe the artwork down to collapse, like most music players.
    MouseArea {
        anchors { left: parent.left; right: parent.right; top: topBar.bottom; bottom: info.top }
        property real startY: 0
        onPressed: startY = mouse.y
        onReleased: if (mouse.y - startY > units.gu(10)) page.close()
    }

    CoverImage {
        id: cover
        anchors { horizontalCenter: parent.horizontalCenter; top: topBar.bottom; topMargin: Theme.s2 }
        // Leave room for the controls below on short screens.
        width: Math.max(units.gu(16), Math.min(parent.width - units.gu(8), parent.height - units.gu(65)))
        height: width
        radius: Theme.radiusLarge
        source: Player.cover
        title: Player.title
        shadow: true
    }

    Column {
        id: info
        anchors {
            left: parent.left; right: parent.right
            top: cover.bottom; topMargin: Theme.s3
            leftMargin: Theme.s3; rightMargin: Theme.s3
        }
        spacing: units.gu(0.5)

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Player.title
            color: Theme.text
            font.pixelSize: Theme.fontHeadline
            font.weight: Font.Bold
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Player.author
            visible: text !== ""
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBody
            elide: Text.ElideRight
        }
        Item { width: 1; height: Theme.s1 }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Player.chapterTitle
            visible: text !== ""
            color: Theme.accent
            font.pixelSize: Theme.fontCaption
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            MouseArea { anchors.fill: parent; onClicked: chaptersSheet.open() }
        }
    }

    Column {
        id: scrubArea
        anchors {
            left: parent.left; right: parent.right
            top: info.bottom; topMargin: Theme.s2
            leftMargin: Theme.s3; rightMargin: Theme.s3
        }

        ScrubBar {
            id: scrub
            width: parent.width
            from: page.scrubFrom
            to: page.scrubTo
            value: Player.positionMs
            onMoved: Player.seek(value)
        }

        Item {
            width: parent.width
            height: elapsed.height

            Text {
                id: elapsed
                text: Theme.formatTime(scrub.displayValue - page.scrubFrom)
                color: Theme.textSecondary
                font.pixelSize: Theme.fontTiny
                font.family: "Ubuntu Mono"
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: i18n.tr("%1 left").arg(Theme.formatDuration(page.bookLeftMs / Player.rate))
                color: Theme.textSecondary
                font.pixelSize: Theme.fontTiny
                font.weight: Font.DemiBold
            }
            Text {
                anchors.right: parent.right
                text: "-" + Theme.formatTime(page.scrubTo - scrub.displayValue)
                color: Theme.textSecondary
                font.pixelSize: Theme.fontTiny
                font.family: "Ubuntu Mono"
            }
        }
    }

    // Skip and play on top, chapter jumps one line below, each under its skip button.
    Column {
        id: transport
        readonly property real gap: units.gu(4)
        anchors { horizontalCenter: parent.horizontalCenter; top: scrubArea.bottom; topMargin: Theme.s2 }
        spacing: units.gu(0.5)

        Row {
            spacing: transport.gap

            IconButton {
                id: replayButton
                anchors.verticalCenter: parent.verticalCenter
                name: "replay30"
                width: units.gu(7); height: width
                iconSize: units.gu(4.2)
                onClicked: Player.skip(-30000)
            }

            Rectangle {
                id: playButton
                anchors.verticalCenter: parent.verticalCenter
                width: units.gu(9)
                height: width
                radius: width / 2
                color: playArea.pressed ? Theme.accentPressed : Theme.accent
                scale: playArea.pressed ? 0.94 : 1
                Behavior on scale { NumberAnimation { duration: Theme.fast } }

                Glyph {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: Player.playing ? 0 : units.dp(2)
                    width: units.gu(4)
                    height: width
                    name: Player.playing ? "pause" : "play"
                    color: Theme.textOnAccent
                }

                MouseArea {
                    id: playArea
                    anchors.fill: parent
                    onClicked: Player.toggle()
                }
            }

            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                name: "forward30"
                width: units.gu(7); height: width
                iconSize: units.gu(4.2)
                onClicked: Player.skip(30000)
            }
        }

        Row {
            spacing: transport.gap

            Item {
                width: replayButton.width; height: units.gu(5)
                IconButton {
                    anchors.centerIn: parent
                    width: units.gu(5); height: width
                    name: "prev"
                    iconSize: units.gu(2.4)
                    onClicked: Player.previousChapter()
                }
            }
            Item { width: playButton.width; height: 1 }
            Item {
                width: replayButton.width; height: units.gu(5)
                IconButton {
                    anchors.centerIn: parent
                    width: units.gu(5); height: width
                    name: "next"
                    iconSize: units.gu(2.4)
                    enabled_: Player.chapterIndex + 1 < Player.chapters.length
                    onClicked: Player.nextChapter()
                }
            }
        }
    }

    Row {
        id: actions
        readonly property int buttons: page.hasChapters ? 3 : 2
        readonly property real buttonWidth: (width - (buttons - 1) * spacing) / buttons
        anchors {
            left: parent.left; right: parent.right
            bottom: parent.bottom
            margins: Theme.s2
            bottomMargin: Theme.s3
        }
        spacing: Theme.s1

        PillButton {
            width: actions.buttonWidth
            implicitHeight: units.gu(5)
            icon: "speed"
            text: Theme.formatRate(Player.rate)
            highlighted: Math.abs(Player.rate - 1.0) > 0.001
            onClicked: speedSheet.open()
        }
        PillButton {
            width: actions.buttonWidth
            implicitHeight: units.gu(5)
            icon: "moon"
            text: Player.sleepMode === Player.SleepOff
                  ? i18n.tr("Sleep")
                  : Theme.formatTime(Player.sleepRemainingMs)
            fontSize: Theme.fontCaption
            highlighted: Player.sleepMode !== Player.SleepOff
            onClicked: sleepSheet.open()
        }
        PillButton {
            width: actions.buttonWidth
            implicitHeight: units.gu(5)
            icon: "chapters"
            text: i18n.tr("Chapters")
            fontSize: Theme.fontCaption
            visible: page.hasChapters
            onClicked: chaptersSheet.open()
        }
    }

    Text {
        id: backgroundHelp
        anchors { horizontalCenter: parent.horizontalCenter; bottom: actions.top; bottomMargin: Theme.s2 }
        text: i18n.tr("How to play books in background")
        color: helpArea.pressed ? Theme.accentPressed : Theme.accent
        font.pixelSize: Theme.fontCaption
        font.weight: Font.DemiBold
        padding: Theme.s1
        MouseArea {
            id: helpArea
            anchors.fill: parent
            onClicked: page.showBackgroundHelp()
        }
    }

    SpeedSheet { id: speedSheet }
    SleepSheet { id: sleepSheet }
    ChaptersSheet { id: chaptersSheet }
}
