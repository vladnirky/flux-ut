import QtQuick 2.12
import "."

Item {
    id: slide
    property string title
    property string body
    default property alias illustration: art.data

    Item {
        id: art
        anchors {
            left: parent.left; right: parent.right
            top: parent.top; topMargin: units.gu(7)
            bottom: texts.top; bottomMargin: Theme.s3
        }
    }

    Column {
        id: texts
        anchors {
            left: parent.left; right: parent.right
            bottom: parent.bottom; bottomMargin: Theme.s2
            leftMargin: Theme.s4; rightMargin: Theme.s4
        }
        spacing: Theme.s2

        Text {
            width: parent.width
            text: slide.title
            color: Theme.text
            font.pixelSize: Theme.fontTitle + units.dp(2)
            font.weight: Font.Bold
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }
        Text {
            width: parent.width
            text: slide.body
            textFormat: Text.StyledText
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBody
            lineHeight: 1.25
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
