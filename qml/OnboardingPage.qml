import QtQuick 2.12
import QtQuick.Controls 2.12 as QQC2

import Audiobook 1.0
import "."
import "components"

// First-run introduction. Also reachable later as "How it works".
Item {
    id: page
    property bool standalone: false
    signal addBooks()
    signal finished()

    function next() { swipe.incrementCurrentIndex() }

    readonly property bool lastPage: swipe.currentIndex === swipe.count - 1

    Rectangle { anchors.fill: parent; color: Theme.background }

    Text {
        anchors { right: parent.right; top: parent.top; margins: Theme.s2 }
        z: 2
        text: page.standalone ? i18n.tr("Close") : i18n.tr("Skip")
        visible: page.standalone || !page.lastPage
        color: Theme.textSecondary
        font.pixelSize: Theme.fontCaption
        font.weight: Font.DemiBold
        padding: Theme.s1
        MouseArea { anchors.fill: parent; onClicked: page.finished() }
    }

    QQC2.SwipeView {
        id: swipe
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: footer.top }
        clip: true

        // 1: where books come from
        Item {
            OnboardingSlide {
                anchors.fill: parent
                title: i18n.tr("Bring your own audiobooks")
                body: i18n.tr("flux plays audiobooks you have as files: one file per book, or a ZIP with all the files of a book.")

                Item {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - Theme.s4 * 2, units.gu(36))
                    height: formats.y + formats.height

                    Rectangle {
                        id: badge
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: units.gu(13); height: width; radius: width / 2
                        color: Theme.surface
                        Glyph {
                            anchors.centerIn: parent
                            width: units.gu(6); height: width
                            name: "headphones"
                            color: Theme.accent
                        }
                    }

                    Grid {
                        id: formats
                        anchors { top: badge.bottom; topMargin: Theme.s3; horizontalCenter: parent.horizontalCenter }
                        columns: 4
                        spacing: Theme.s1

                        Repeater {
                            model: ["M4B", "MP3", "M4A", "AAC", "OGG", "OPUS", "FLAC", "ZIP"]
                            Rectangle {
                                readonly property bool archive: modelData === "ZIP"
                                width: units.gu(8)
                                height: units.gu(3.6)
                                radius: height / 2
                                color: Theme.surface
                                border.width: units.dp(1)
                                border.color: archive ? Theme.accent : Theme.divider
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData
                                    color: parent.archive ? Theme.accent : Theme.textSecondary
                                    font.pixelSize: Theme.fontTiny
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                    }
                }
            }
        }

        // 2: how to add them
        Item {
            OnboardingSlide {
                anchors.fill: parent
                title: i18n.tr("Add a book")
                body: i18n.tr("Tap <b>+</b> in the library and pick the book in the File Manager. A book that is one file is added as it is. A book made of many files should be a <b>ZIP</b>, so you only pick one file.")

                ImportIllustration {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - Theme.s4 * 2, units.gu(40))
                }
            }
        }

        // 3: getting files onto the phone
        Item {
            OnboardingSlide {
                anchors.fill: parent
                title: i18n.tr("Get books onto your phone")
                body: i18n.tr("Copy them from a computer over USB, for example into <b>Downloads</b>, or download them on the phone. flux keeps its own copy, so you can delete the original afterwards. Apps on Ubuntu Touch can't look through your files: you decide what flux gets.")

                Column {
                    anchors.centerIn: parent
                    spacing: Theme.s3

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: units.gu(13); height: width; radius: width / 2
                        color: Theme.surface
                        Glyph {
                            anchors.centerIn: parent
                            width: units.gu(6); height: width
                            name: "usb"
                            color: Theme.accent
                        }
                    }

                    PillButton {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: !page.standalone
                        icon: "plus"
                        text: i18n.tr("Add audiobooks now")
                        fontSize: Theme.fontCaption
                        onClicked: page.addBooks()
                    }
                }
            }
        }
    }

    Item {
        id: footer
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: units.gu(16)

        Row {
            id: dots
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
            spacing: Theme.s1
            Repeater {
                model: swipe.count
                Rectangle {
                    width: index === swipe.currentIndex ? units.gu(3) : units.gu(1)
                    height: units.gu(1)
                    radius: height / 2
                    color: index === swipe.currentIndex ? Theme.accent : Theme.divider
                    Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Theme.normal } }
                }
            }
        }

        PillButton {
            anchors {
                left: parent.left; right: parent.right
                bottom: parent.bottom
                margins: Theme.s3
            }
            primary: true
            text: !page.lastPage ? i18n.tr("Next")
                  : page.standalone ? i18n.tr("Done")
                  : i18n.tr("Start listening")
            onClicked: {
                if (page.lastPage)
                    page.finished()
                else
                    swipe.incrementCurrentIndex()
            }
        }
    }
}
