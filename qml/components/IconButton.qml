import QtQuick 2.12
import ".."

// Round, borderless icon button with a soft press highlight.
Item {
    id: button
    property alias name: glyph.name
    property color color: Theme.text
    property real iconSize: units.gu(3)
    property bool enabled_: true
    signal clicked()

    implicitWidth: units.gu(6)
    implicitHeight: units.gu(6)
    opacity: enabled_ ? 1 : 0.35

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height)
        height: width
        radius: width / 2
        color: Theme.text
        opacity: area.pressed ? 0.12 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    }

    Glyph {
        id: glyph
        anchors.centerIn: parent
        width: button.iconSize
        height: button.iconSize
        color: button.color
        scale: area.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutQuad } }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: button.enabled_
        onClicked: button.clicked()
    }
}
