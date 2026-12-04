import QtQuick 2.12
import ".."

// Bottom sheet: dims the screen, slides up a rounded panel, and closes on
// tapping outside or flicking the panel down.
Item {
    id: sheet
    property string title: ""
    default property alias content: body.data
    property real maxHeightRatio: 0.85
    readonly property bool isOpen: state === "open"

    function open() { state = "open" }
    function close() { state = "" }

    anchors.fill: parent
    visible: dim.opacity > 0
    z: 50

    Rectangle {
        id: dim
        anchors.fill: parent
        color: "black"
        opacity: 0

        MouseArea {
            anchors.fill: parent
            onClicked: sheet.close()
        }
    }

    Rectangle {
        id: panel
        width: parent.width
        height: Math.min(parent.height * sheet.maxHeightRatio, column.implicitHeight + Theme.s4)
        y: parent.height
        color: Theme.surface
        radius: Theme.radiusLarge

        // Square off the bottom corners.
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: parent.radius
            color: parent.color
        }

        MouseArea {
            // Swallow taps so they don't reach the dim layer; drag to dismiss.
            anchors.fill: parent
            drag.target: panel
            drag.axis: Drag.YAxis
            drag.minimumY: sheet.height - panel.height
            drag.maximumY: sheet.height
            onReleased: {
                if (panel.y > sheet.height - panel.height * 0.7)
                    sheet.close()
                else
                    snapBack.start()
            }
        }

        NumberAnimation {
            id: snapBack
            target: panel
            property: "y"
            to: sheet.height - panel.height
            duration: Theme.fast
            easing.type: Easing.OutCubic
        }

        Column {
            id: column
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                topMargin: Theme.s1
            }
            spacing: Theme.s2

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: units.gu(5)
                height: units.dp(4)
                radius: height / 2
                color: Theme.divider
            }

            Text {
                visible: sheet.title !== ""
                anchors.horizontalCenter: parent.horizontalCenter
                text: sheet.title
                color: Theme.text
                font.pixelSize: Theme.fontHeadline
                font.weight: Font.DemiBold
            }

            Item {
                id: body
                width: parent.width
                height: childrenRect.height
            }
        }
    }

    states: State {
        name: "open"
        PropertyChanges { target: dim; opacity: 0.6 }
        PropertyChanges { target: panel; y: sheet.height - panel.height }
    }

    transitions: Transition {
        NumberAnimation { properties: "opacity,y"; duration: Theme.normal; easing.type: Easing.OutCubic }
    }
}
