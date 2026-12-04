import QtQuick 2.12
import "."
import "components"

// Illustration for the onboarding: what you pick and what it becomes.
Rectangle {
    id: art
    height: column.implicitHeight + Theme.s2 * 2
    radius: Theme.radiusLarge
    color: Theme.surface

    readonly property var examples: [
        { icon: "headphones", name: "Moby Dick.m4b", files: [] },
        { icon: "zip", name: "Pride and Prejudice.zip",
          files: ["01 – Chapter 1.mp3", "02 – Chapter 2.mp3", "cover.jpg"] }
    ]

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.s2 }
        spacing: Theme.s2

        Repeater {
            model: art.examples

            Item {
                width: column.width
                height: Math.max(fileColumn.implicitHeight, result.height)

                Column {
                    id: fileColumn
                    anchors { left: parent.left; right: arrow.left; rightMargin: Theme.s1 }
                    spacing: units.gu(0.4)

                    Row {
                        spacing: Theme.s1
                        height: units.gu(2.8)
                        Glyph {
                            anchors.verticalCenter: parent.verticalCenter
                            width: units.gu(2.2); height: width
                            name: modelData.icon
                            color: Theme.accent
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: fileColumn.width - units.gu(3.2)
                            text: modelData.name
                            elide: Text.ElideMiddle
                            color: Theme.text
                            font.pixelSize: Theme.fontCaption
                            font.weight: Font.DemiBold
                        }
                    }
                    Repeater {
                        model: modelData.files
                        Text {
                            leftPadding: units.gu(3.2)
                            width: fileColumn.width
                            text: modelData
                            elide: Text.ElideRight
                            color: Theme.textTertiary
                            font.pixelSize: Theme.fontTiny
                        }
                    }
                }

                Glyph {
                    id: arrow
                    anchors { right: result.left; rightMargin: Theme.s1; top: parent.top; topMargin: units.gu(0.3) }
                    width: units.gu(2.2); height: width
                    name: "chevron-right"
                    color: Theme.textTertiary
                }

                Rectangle {
                    id: result
                    anchors { right: parent.right; top: parent.top }
                    width: resultText.implicitWidth + Theme.s2
                    height: units.gu(2.8)
                    radius: height / 2
                    color: Theme.accentSoft
                    Text {
                        id: resultText
                        anchors.centerIn: parent
                        text: i18n.tr("1 book")
                        color: Theme.accent
                        font.pixelSize: Theme.fontTiny
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
