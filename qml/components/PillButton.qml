import QtQuick 2.12
import ".."

// Rounded text button. "primary" is filled with the accent color.
Rectangle {
    id: pill
    property alias text: label.text
    property string icon: ""
    property bool primary: false
    property bool highlighted: false
    property real fontSize: Theme.fontBody
    signal clicked()

    implicitHeight: units.gu(6)
    implicitWidth: row.implicitWidth + units.gu(5)
    radius: height / 2
    color: primary ? (area.pressed ? Theme.accentPressed : Theme.accent)
                   : (area.pressed ? Theme.divider : Theme.surfaceHigh)
    border.width: highlighted && !primary ? units.dp(1.5) : 0
    border.color: Theme.accent
    scale: area.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: Theme.fast } }
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: units.gu(1)

        Glyph {
            visible: pill.icon !== ""
            name: pill.icon
            width: units.gu(2.4)
            height: width
            anchors.verticalCenter: parent.verticalCenter
            color: label.color
        }

        Text {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: pill.fontSize
            font.weight: Font.DemiBold
            color: pill.primary ? Theme.textOnAccent : (pill.highlighted ? Theme.accent : Theme.text)
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        onClicked: pill.clicked()
    }
}
