import QtQuick 2.12

import Audiobook 1.0
import "."
import "components"

Item {
    id: header
    signal settings()
    signal search()
    signal add()
    property bool showSearch: true

    height: units.gu(10)

    Text {
        anchors { left: parent.left; leftMargin: Theme.s2; bottom: parent.bottom; bottomMargin: Theme.s2 }
        text: i18n.tr("Library")
        color: Theme.text
        font.pixelSize: Theme.fontDisplay
        font.weight: Font.Bold
    }

    Row {
        anchors { right: parent.right; rightMargin: Theme.s1; bottom: parent.bottom; bottomMargin: Theme.s1 + units.dp(2) }

        IconButton {
            name: "search"
            visible: header.showSearch
            iconSize: units.gu(2.6)
            onClicked: header.search()
        }
        IconButton {
            name: "plus"
            iconSize: units.gu(2.8)
            onClicked: header.add()
        }
        IconButton {
            name: "settings"
            iconSize: units.gu(2.6)
            onClicked: header.settings()
        }
    }
}
