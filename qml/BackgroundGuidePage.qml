import QtQuick 2.12
import QtQuick.Controls 2.12 as QQC2

import Audiobook 1.0
import "."
import "components"

// Step-by-step guide: keep playing in the background / with the screen off
// by exempting the app from suspension in UT Tweak Tool.
Item {
    id: page
    signal finished()

    readonly property bool lastPage: swipe.currentIndex === swipe.count - 1
    readonly property string tweakToolStore: "openstore://ut-tweak-tool.sverzegnassi"

    function reset() { swipe.currentIndex = 0 }

    Rectangle { anchors.fill: parent; color: Theme.background }

    // Swallow input so nothing below reacts.
    MouseArea { anchors.fill: parent }

    Text {
        anchors { right: parent.right; top: parent.top; margins: Theme.s2 }
        z: 2
        text: i18n.tr("Close")
        color: Theme.textSecondary
        font.pixelSize: Theme.fontCaption
        font.weight: Font.DemiBold
        padding: Theme.s1
        MouseArea { anchors.fill: parent; onClicked: page.finished() }
    }

    // A rounded card that mimics a screen of UT Tweak Tool.
    component MockCard: Rectangle {
        default property alias content: mockColumn.data
        width: Math.min(parent.width - Theme.s4 * 2, units.gu(40))
        height: mockColumn.implicitHeight + Theme.s2 * 2
        radius: Theme.radiusLarge
        color: Theme.surface
        Column {
            id: mockColumn
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.s2 }
            spacing: units.dp(2)
        }
    }

    component MockRow: Rectangle {
        id: mockRow
        property string label
        property bool highlighted: false
        property bool showSwitch: false
        property bool showChevron: false
        width: parent.width
        height: units.gu(6)
        radius: Theme.radius
        color: mockRow.highlighted ? Theme.accentSoft : "transparent"
        border.width: mockRow.highlighted ? units.dp(1) : 0
        border.color: Theme.accent

        Text {
            anchors { left: parent.left; leftMargin: Theme.s2; right: trailing.left; rightMargin: Theme.s1; verticalCenter: parent.verticalCenter }
            text: mockRow.label
            color: mockRow.highlighted ? Theme.text : Theme.textSecondary
            font.pixelSize: Theme.fontBody
            font.weight: mockRow.highlighted ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
        }
        Item {
            id: trailing
            anchors { right: parent.right; rightMargin: Theme.s2; verticalCenter: parent.verticalCenter }
            width: mockRow.showSwitch ? units.gu(6) : (mockRow.showChevron ? units.gu(2) : 0)
            height: units.gu(3.2)

            Rectangle {
                visible: mockRow.showSwitch
                anchors.fill: parent
                radius: height / 2
                color: Theme.accent
                Rectangle {
                    anchors { right: parent.right; rightMargin: units.dp(3); verticalCenter: parent.verticalCenter }
                    width: parent.height - units.dp(6); height: width; radius: width / 2
                    color: Theme.textOnAccent
                }
            }
            Glyph {
                visible: mockRow.showChevron
                anchors.centerIn: parent
                width: units.gu(2); height: width
                name: "chevron-right"
                color: Theme.textTertiary
            }
        }
    }

    QQC2.SwipeView {
        id: swipe
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: footer.top }
        clip: true

        // 1: why playback stops
        Item {
            OnboardingSlide {
                anchors.fill: parent
                title: i18n.tr("Keep listening with the screen off")
                body: i18n.tr("To save battery, Ubuntu Touch pauses apps that are in the background or when the screen turns off. That can stop your book. You can allow flux to keep running, once, with the free app <b>UT Tweak Tool</b>.")

                Rectangle {
                    anchors.centerIn: parent
                    width: units.gu(16); height: width; radius: width / 2
                    color: Theme.surface
                    Glyph {
                        anchors.centerIn: parent
                        width: units.gu(7); height: width
                        name: "moon"
                        color: Theme.accent
                    }
                    Rectangle {
                        anchors { right: parent.right; bottom: parent.bottom; margins: units.gu(1) }
                        width: units.gu(5.5); height: width; radius: width / 2
                        color: Theme.accent
                        Glyph {
                            anchors.centerIn: parent
                            width: units.gu(3); height: width
                            name: "headphones"
                            color: Theme.textOnAccent
                        }
                    }
                }
            }
        }

        // 2: install the tool
        Item {
            OnboardingSlide {
                anchors.fill: parent
                title: i18n.tr("1. Install UT Tweak Tool")
                body: i18n.tr("Get <b>UT Tweak Tool</b> from the OpenStore. Skip this step if you already have it.")

                PillButton {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - Theme.s4 * 2, units.gu(34))
                    primary: true
                    icon: "settings"
                    text: i18n.tr("Open in OpenStore")
                    onClicked: Qt.openUrlExternally(page.tweakToolStore)
                }
            }
        }

        // 3: find the app
        Item {
            OnboardingSlide {
                anchors.fill: parent
                title: i18n.tr("2. Find flux")
                body: i18n.tr("Open UT Tweak Tool, tap the menu at the top left and choose <b>Apps + Scopes</b>. Then tap <b>flux</b> in the list.")

                MockCard {
                    anchors.centerIn: parent
                    MockRow { label: i18n.tr("Behavior") }
                    MockRow { label: i18n.tr("Apps + Scopes"); highlighted: true; showChevron: true }
                    MockRow { label: i18n.tr("System") }
                }
            }
        }

        // 4: flip the switch
        Item {
            OnboardingSlide {
                anchors.fill: parent
                title: i18n.tr("3. Prevent app suspension")
                body: i18n.tr("Turn on <b>Prevent app suspension</b>. If flux is open, close it and start it again. Your books now keep playing with the screen off.")

                MockCard {
                    anchors.centerIn: parent
                    MockRow { label: "flux" }
                    MockRow { label: i18n.tr("Prevent app suspension"); highlighted: true; showSwitch: true }
                }
            }
        }
    }

    Item {
        id: footer
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: units.gu(16)

        Row {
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
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.s3 }
            primary: true
            text: page.lastPage ? i18n.tr("Done") : i18n.tr("Next")
            onClicked: page.lastPage ? page.finished() : swipe.incrementCurrentIndex()
        }
    }
}
