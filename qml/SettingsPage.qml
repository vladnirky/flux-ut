import QtQuick 2.12

import Audiobook 1.0
import "."
import "components"

Item {
    id: page
    signal back()
    signal addBooks()
    signal showIntro()

    Rectangle { anchors.fill: parent; color: Theme.background }

    PageHeaderBar {
        id: header
        width: parent.width
        title: i18n.tr("Settings")
        onBack: page.back()
    }

    Flickable {
        anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom }
        contentHeight: column.height + Theme.s4
        clip: true

        Column {
            id: column
            width: parent.width

            SectionLabel { text: i18n.tr("LIBRARY") }
            ListRow {
                width: parent.width
                icon: "plus"
                text: i18n.tr("Add audiobooks")
                subtitle: i18n.tr("One file or a ZIP per book")
                chevron: true
                onClicked: page.addBooks()
            }
            ListRow {
                width: parent.width
                icon: "folder"
                text: i18n.tr("Storage used")
                subtitle: i18n.tr("%1 book", "%1 books", Library.count).arg(Library.count)
                          + "  ·  " + Theme.formatSize(Library.usedBytes)
                enabled: false
            }
            Text {
                width: parent.width
                leftPadding: Theme.s3
                rightPadding: Theme.s3
                bottomPadding: Theme.s1
                wrapMode: Text.WordWrap
                color: Theme.textTertiary
                font.pixelSize: Theme.fontTiny
                text: i18n.tr("flux keeps its own copy of each book. To remove a book from your phone, hold it in the library.")
            }

            SectionLabel { text: i18n.tr("HELP") }
            ListRow {
                width: parent.width
                icon: "book"
                text: i18n.tr("How flux works")
                chevron: true
                onClicked: page.showIntro()
            }
            Text {
                width: parent.width
                leftPadding: Theme.s3
                rightPadding: Theme.s3
                topPadding: Theme.s3
                color: Theme.textTertiary
                font.pixelSize: Theme.fontTiny
                text: "flux 1.0.3"
            }
        }
    }
}
