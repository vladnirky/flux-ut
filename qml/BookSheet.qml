import QtQuick 2.12

import Audiobook 1.0
import "."
import "components"

// Actions for one book, opened by holding a book in the library.
Sheet {
    id: sheet
    property string bookId: ""
    property var book: null
    property bool confirmRemove: false

    signal removed(string title)

    function openFor(id) {
        bookId = id
        book = Library.get(id)
        confirmRemove = false
        title = book.title || ""
        open()
    }

    Column {
        width: parent.width

        ListRow {
            width: parent.width
            icon: "replay30"
            text: i18n.tr("Start over")
            visible: sheet.book !== null && (sheet.book.positionMs > 0 || sheet.book.finished)
            onClicked: {
                if (Player.bookId === sheet.bookId)
                    Player.seek(0)
                Library.resetProgress(sheet.bookId)
                sheet.close()
            }
        }
        ListRow {
            id: removeRow
            width: parent.width
            icon: "trash"
            text: sheet.confirmRemove ? i18n.tr("Tap again to delete") : i18n.tr("Remove from phone")
            subtitle: sheet.confirmRemove
                      ? i18n.tr("The files are deleted. This can't be undone.")
                      : (sheet.book ? Theme.formatSize(sheet.book.sizeBytes) : "")
            onClicked: {
                if (!sheet.confirmRemove) {
                    sheet.confirmRemove = true
                    return
                }
                var title = sheet.book.title
                if (Player.bookId === sheet.bookId)
                    Player.close()
                Library.removeBook(sheet.bookId)
                sheet.close()
                sheet.removed(title)
            }
        }
        Item { width: 1; height: Theme.s1 }
    }
}
