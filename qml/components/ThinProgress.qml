import QtQuick 2.12
import ".."

Rectangle {
    property real value: 0
    property color fill: Theme.accent

    implicitHeight: units.dp(3)
    radius: height / 2
    color: Theme.divider

    Rectangle {
        width: parent.width * Math.max(0, Math.min(1, parent.value))
        height: parent.height
        radius: parent.radius
        color: parent.fill
    }
}
