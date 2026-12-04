import QtQuick 2.12
import ".."

Rectangle {
    id: bar
    function show(message) {
        label.text = message
        opacity = 1
        hideTimer.restart()
    }

    // Hugs the text and stays centered; long messages wrap at maxWidth.
    property real maxWidth: parent ? parent.width - 2 * Theme.s2 : units.gu(40)
    width: Math.min(maxWidth, metrics.advanceWidth + 2 * Theme.s2 + units.dp(2))
    height: label.implicitHeight + Theme.s2 * 1.5
    radius: Theme.radius
    color: Theme.surfaceHigh
    opacity: 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.normal } }

    TextMetrics {
        id: metrics
        font: label.font
        text: label.text
    }

    Text {
        id: label
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            margins: Theme.s2
        }
        color: Theme.text
        font.pixelSize: Theme.fontCaption
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
    }

    Timer {
        id: hideTimer
        interval: 4000
        onTriggered: bar.opacity = 0
    }

    MouseArea {
        anchors.fill: parent
        onClicked: bar.opacity = 0
    }
}
