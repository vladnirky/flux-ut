import QtQuick 2.12
import ".."

// Seek bar with a large touch target. While dragging it shows the preview
// position and only seeks on release, so audio never stutters mid-drag.
Item {
    id: bar
    property real from: 0
    property real to: 1
    property real value: 0
    readonly property bool dragging: area.pressed
    readonly property real displayValue: dragging ? dragValue : value
    property real dragValue: 0
    signal moved(real value)

    implicitHeight: units.gu(4)

    readonly property real fraction: to > from ? Math.max(0, Math.min(1, (displayValue - from) / (to - from))) : 0

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: bar.dragging ? units.dp(6) : units.dp(4)
        radius: height / 2
        color: Theme.track
        Behavior on height { NumberAnimation { duration: Theme.fast } }

        Rectangle {
            width: parent.width * bar.fraction
            height: parent.height
            radius: parent.radius
            color: Theme.accent
        }
    }

    Rectangle {
        id: knob
        width: bar.dragging ? units.gu(2.6) : units.gu(1.8)
        height: width
        radius: width / 2
        color: Theme.text
        x: bar.fraction * bar.width - width / 2
        anchors.verticalCenter: parent.verticalCenter
        Behavior on width { NumberAnimation { duration: Theme.fast } }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -units.gu(1)
        preventStealing: true

        function valueAt(mx) {
            var f = Math.max(0, Math.min(1, (mx - units.gu(1)) / bar.width))
            return bar.from + f * (bar.to - bar.from)
        }

        onPressed: bar.dragValue = valueAt(mouse.x)
        onPositionChanged: bar.dragValue = valueAt(mouse.x)
        onReleased: bar.moved(bar.dragValue)
    }
}
