import QtQuick 2.12
import "."
import "components"

// Minimal header: back button + title, matching the dark design.
Item {
    id: bar
    property string title
    signal back()

    height: units.gu(8)

    IconButton {
        id: backButton
        anchors { left: parent.left; leftMargin: Theme.s1; verticalCenter: parent.verticalCenter }
        name: "back"
        onClicked: bar.back()
    }

    Text {
        anchors {
            left: backButton.right; leftMargin: Theme.s1
            right: parent.right; rightMargin: Theme.s2
            verticalCenter: parent.verticalCenter
        }
        text: bar.title
        color: Theme.text
        font.pixelSize: Theme.fontHeadline
        font.weight: Font.Bold
        elide: Text.ElideRight
    }
}
