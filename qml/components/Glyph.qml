import QtQuick 2.12
import QtGraphicalEffects 1.0
import ".."

// Monochrome SVG icon from qml/icons, tinted with any color.
Item {
    id: glyph
    property string name
    property color color: Theme.text

    implicitWidth: units.gu(3)
    implicitHeight: units.gu(3)

    Image {
        id: image
        anchors.fill: parent
        source: glyph.name ? Qt.resolvedUrl("../icons/" + glyph.name + ".svg") : ""
        sourceSize.width: width * 2
        sourceSize.height: height * 2
        smooth: true
        visible: false
    }

    ColorOverlay {
        anchors.fill: parent
        source: image
        color: glyph.color
        cached: true
    }
}
