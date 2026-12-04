import QtQuick 2.12
import ".."

// Rounded dark search input with a magnifier and a clear button.
Rectangle {
    id: field
    property alias text: input.text
    property string placeholder: i18n.tr("Search")
    signal accepted()

    function focusInput() { input.forceActiveFocus(); Qt.inputMethod.show() }
    function clear() { input.text = "" }

    height: units.gu(5.5)
    radius: height / 2
    color: Theme.surface
    border.width: input.activeFocus ? units.dp(1) : 0
    border.color: Theme.accent

    Glyph {
        id: magnifier
        anchors { left: parent.left; leftMargin: Theme.s2; verticalCenter: parent.verticalCenter }
        width: units.gu(2.4); height: width
        name: "search"
        color: Theme.textSecondary
    }

    TextInput {
        id: input
        anchors {
            left: magnifier.right; leftMargin: Theme.s1
            right: clearButton.left
            verticalCenter: parent.verticalCenter
        }
        color: Theme.text
        selectionColor: Theme.accent
        selectedTextColor: Theme.textOnAccent
        font.pixelSize: Theme.fontBody
        clip: true
        // Without this the UT keyboard holds back text until a word is
        // committed, and the list would not filter while typing.
        inputMethodHints: Qt.ImhNoPredictiveText
        onAccepted: { Qt.inputMethod.hide(); field.accepted() }

        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: input.text === ""
            text: field.placeholder
            color: Theme.textTertiary
            font.pixelSize: Theme.fontBody
            elide: Text.ElideRight
        }
    }

    IconButton {
        id: clearButton
        anchors { right: parent.right; rightMargin: units.gu(0.5); verticalCenter: parent.verticalCenter }
        width: units.gu(4.5); height: width
        iconSize: units.gu(2)
        name: "close"
        color: Theme.textSecondary
        visible: input.text !== ""
        onClicked: { input.text = ""; field.focusInput() }
    }
}
