import QtQuick 2.12

import Audiobook 1.0
import "."
import "components"

// Small card shown while imported files are moved or unpacked.
Rectangle {
    id: card
    width: Math.min(parent ? parent.width - 2 * Theme.s2 : units.gu(40), units.gu(44))
    height: column.implicitHeight + 2 * Theme.s2
    radius: Theme.radius
    color: Theme.surfaceHigh
    opacity: Library.importing ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.normal } }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.s2 }
        spacing: Theme.s1

        Text {
            width: parent.width
            text: i18n.tr("Adding audiobooks… %1%").arg(Math.round(Library.importProgress * 100))
            color: Theme.text
            font.pixelSize: Theme.fontCaption
            font.weight: Font.DemiBold
        }
        ThinProgress {
            width: parent.width
            value: Library.importProgress
        }
    }

    MouseArea { anchors.fill: parent }  // don't let taps fall through
}
