import QtQuick 2.12
import QtGraphicalEffects 1.0
import ".."

// Rounded book cover. Without artwork it shows a generated gradient tile
// with the book's initials, so every book still looks intentional.
Item {
    id: cover
    property string source: ""
    property string title: ""
    property real radius: Theme.radius
    property bool shadow: false

    readonly property bool hasArt: image.status === Image.Ready

    function hue(text) {
        var h = 0
        for (var i = 0; i < text.length; ++i)
            h = (h * 31 + text.charCodeAt(i)) % 360
        return h / 360
    }

    function initials(text) {
        var words = text.replace(/[^\w\s]/g, " ").split(/\s+/).filter(function (w) { return w.length > 0 })
        if (words.length === 0)
            return "?"
        var result = words[0][0]
        if (words.length > 1)
            result += words[1][0]
        return result.toUpperCase()
    }

    RectangularGlow {
        visible: cover.shadow
        anchors.fill: parent
        anchors.topMargin: units.gu(1.5)
        glowRadius: units.gu(2.5)
        spread: 0.1
        cornerRadius: cover.radius + glowRadius
        color: Theme.shadow
    }

    // Fallback artwork
    Rectangle {
        anchors.fill: parent
        visible: !cover.hasArt
        radius: cover.radius
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.hsla(cover.hue(cover.title), 0.45, 0.38, 1) }
            GradientStop { position: 1; color: Qt.hsla((cover.hue(cover.title) + 0.08) % 1, 0.5, 0.18, 1) }
        }

        Text {
            anchors.centerIn: parent
            text: cover.initials(cover.title)
            color: "#E6FFFFFF"
            font.pixelSize: parent.height * 0.32
            font.weight: Font.Bold
        }
    }

    Image {
        id: image
        anchors.fill: parent
        source: cover.source
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Math.max(64, cover.width * 2)
        asynchronous: true
        cache: true
        visible: false
    }

    Rectangle {
        id: mask
        anchors.fill: parent
        radius: cover.radius
        visible: false
    }

    OpacityMask {
        anchors.fill: parent
        source: image
        maskSource: mask
        visible: cover.hasArt
        opacity: cover.hasArt ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.normal } }
    }
}
