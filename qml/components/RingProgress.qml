import QtQuick 2.12
import ".."

// Small circular progress indicator: a faint track with an accent arc
// that starts at 12 o'clock and runs clockwise.
Canvas {
    id: ring
    property real value: 0
    property color fill: Theme.accent
    property color track: Theme.divider
    property real lineWidth: units.dp(2.5)

    implicitWidth: units.gu(2)
    implicitHeight: implicitWidth
    antialiasing: true

    onValueChanged: requestPaint()
    onFillChanged: requestPaint()
    onTrackChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var r = (Math.min(width, height) - lineWidth) / 2
        var cx = width / 2, cy = height / 2
        ctx.lineWidth = lineWidth
        ctx.lineCap = "round"

        ctx.strokeStyle = track
        ctx.beginPath()
        ctx.arc(cx, cy, r, 0, 2 * Math.PI)
        ctx.stroke()

        var v = Math.max(0, Math.min(1, value))
        if (v <= 0)
            return
        ctx.strokeStyle = fill
        ctx.beginPath()
        ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + v * 2 * Math.PI)
        ctx.stroke()
    }
}
