import QtQuick 2.12
import ".."

// Simple tappable row with optional subtitle, icon and check mark.
Item {
    id: row
    property alias text: label.text
    property alias subtitle: sub.text
    property string icon: ""
    property bool selected: false
    property bool chevron: false
    signal clicked()

    implicitHeight: units.gu(7)

    Rectangle {
        anchors.fill: parent
        color: Theme.surfaceHigh
        opacity: area.pressed ? 1 : 0
    }

    Glyph {
        id: leading
        visible: row.icon !== ""
        name: row.icon
        width: units.gu(2.6); height: width
        color: Theme.textSecondary
        anchors { left: parent.left; leftMargin: Theme.s3; verticalCenter: parent.verticalCenter }
    }

    Column {
        anchors {
            left: leading.visible ? leading.right : parent.left
            leftMargin: Theme.s3 - (leading.visible ? Theme.s1 : 0)
            right: trailing.left; rightMargin: Theme.s2
            verticalCenter: parent.verticalCenter
        }
        Text {
            id: label
            width: parent.width
            color: row.selected ? Theme.accent : Theme.text
            font.pixelSize: Theme.fontBody
            font.weight: row.selected ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
        }
        Text {
            id: sub
            width: parent.width
            visible: text !== ""
            color: Theme.textSecondary
            font.pixelSize: Theme.fontCaption
            elide: Text.ElideMiddle
        }
    }

    Glyph {
        id: trailing
        name: row.selected ? "check" : (row.chevron ? "chevron-right" : "")
        visible: name !== ""
        width: units.gu(2.4); height: width
        color: row.selected ? Theme.accent : Theme.textTertiary
        anchors { right: parent.right; rightMargin: Theme.s3; verticalCenter: parent.verticalCenter }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        onClicked: row.clicked()
    }
}
