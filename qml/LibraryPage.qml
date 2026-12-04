import QtQuick 2.12

import Audiobook 1.0
import "."
import "components"

Item {
    id: page
    signal openBook(string bookId)
    signal openSettings()
    signal openHelp()
    signal addBooks()
    signal message(string text)

    property var continueBook: null
    property bool searching: false
    // Lets callers (e.g. the screenshot tour) type into the search field.
    signal searchTextRequested(string text)

    function startSearch() {
        searching = true
        list.positionViewAtBeginning()
    }
    function stopSearch() {
        searching = false
        filter.query = ""
        Qt.inputMethod.hide()
    }

    function refresh() {
        Library.rescan()
        page.message(i18n.tr("Library updated."))
    }

    BookFilter {
        id: filter
        sourceModel: Library
    }

    function refreshContinueBook() {
        continueBook = Library.continueBookId ? Library.get(Library.continueBookId) : null
    }

    Component.onCompleted: refreshContinueBook()

    Connections {
        target: Library
        // Refresh the hero card when progress or metadata changes.
        function onDataChanged() { page.refreshContinueBook() }
        function onModelReset() { page.refreshContinueBook() }
        function onContinueBookIdChanged() { page.refreshContinueBook() }
    }

    ListView {
        id: list
        anchors.fill: parent
        model: filter
        visible: Library.count > 0
        bottomMargin: Theme.s2
        // No current item. Otherwise, when a search goes from no results to
        // some, ListView makes row 0 current and gives it focus, which takes
        // focus from the search field in the header and closes the keyboard.
        currentIndex: -1

        // Pull to refresh: drag past the threshold and let go.
        readonly property real pullDistance: Math.max(0, -verticalOvershoot)
        readonly property real pullThreshold: units.gu(10)
        readonly property bool pullArmed: pullDistance >= pullThreshold
        onDragEnded: if (pullArmed) page.refresh()

        header: Column {
            width: list.width
            spacing: 0

            LibraryHeader {
                width: parent.width
                onSettings: page.openSettings()
                onAdd: page.addBooks()
                onSearch: page.searching ? page.stopSearch() : page.startSearch()
            }

            Row {
                visible: page.searching
                width: parent.width - 2 * Theme.s2
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.s1

                SearchField {
                    id: searchField
                    width: parent.width - cancel.width - parent.spacing
                    placeholder: i18n.tr("Title or author")
                    onTextChanged: filter.query = text
                    Connections {
                        target: page
                        function onSearchingChanged() {
                            if (page.searching) searchField.focusInput()
                            else searchField.clear()
                        }
                        function onSearchTextRequested(text) { searchField.text = text }
                    }
                }
                Text {
                    id: cancel
                    anchors.verticalCenter: parent.verticalCenter
                    text: i18n.tr("Cancel")
                    color: Theme.accent
                    font.pixelSize: Theme.fontBody
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -Theme.s1
                        onClicked: page.stopSearch()
                    }
                }
            }

            ContinueCard {
                visible: page.continueBook !== null && !page.searching
                width: parent.width - 2 * Theme.s2
                anchors.horizontalCenter: parent.horizontalCenter
                book: page.continueBook
                onOpen: page.openBook(book.bookId)
            }

            Text {
                leftPadding: Theme.s2
                topPadding: Theme.s3
                bottomPadding: Theme.s1
                text: filter.query.trim() !== ""
                      ? i18n.tr("%1 result", "%1 results", filter.count).arg(filter.count)
                      : i18n.tr("All titles") + " (" + Library.count + ")"
                color: Theme.textSecondary
                font.pixelSize: Theme.fontCaption
                font.weight: Font.DemiBold
                font.letterSpacing: units.dp(0.5)
            }
        }

        footer: Text {
            width: list.width
            visible: filter.count === 0 && filter.query.trim() !== ""
            height: visible ? implicitHeight : 0
            topPadding: Theme.s4
            leftPadding: Theme.s4; rightPadding: Theme.s4
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: i18n.tr("No titles match “%1”.").arg(filter.query.trim())
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBody
        }

        delegate: BookRow {
            width: list.width
            onClicked: page.openBook(model.bookId)
            onPressAndHold: bookSheet.openFor(model.bookId)
        }
    }

    // Pull-to-refresh indicator, sliding in from the top while pulling.
    Rectangle {
        id: pullIndicator
        visible: list.visible && list.pullDistance > 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.min(list.pullDistance, list.pullThreshold) - height
        width: units.gu(5); height: width; radius: width / 2
        color: list.pullArmed ? Theme.accent : Theme.surfaceHigh
        opacity: Math.min(1, list.pullDistance / (list.pullThreshold * 0.6))
        Behavior on color { ColorAnimation { duration: Theme.fast } }

        Glyph {
            anchors.centerIn: parent
            width: units.gu(2.6); height: width
            name: "refresh"
            color: list.pullArmed ? Theme.textOnAccent : Theme.text
            rotation: list.pullDistance / list.pullThreshold * 270
        }
    }

    // Empty state: explains where books go, right where the user needs it.
    Item {
        anchors.fill: parent
        visible: Library.count === 0

        LibraryHeader {
            id: emptyHeader
            width: parent.width
            showSearch: false
            onSettings: page.openSettings()
            onAdd: page.addBooks()
        }

        Column {
            anchors {
                left: parent.left; right: parent.right
                verticalCenter: parent.verticalCenter
                verticalCenterOffset: units.gu(2)
                margins: Theme.s4
            }
            spacing: Theme.s2

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: units.gu(14); height: width; radius: width / 2
                color: Theme.surface
                Glyph {
                    anchors.centerIn: parent
                    width: units.gu(6); height: width
                    name: "headphones"
                    color: Theme.accent
                }
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: i18n.tr("No audiobooks yet")
                color: Theme.text
                font.pixelSize: Theme.fontTitle
                font.weight: Font.Bold
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: i18n.tr("Add a book as one file (for example M4B or MP3) or as a <b>ZIP</b> with all its files. Pick it in the File Manager.")
                textFormat: Text.StyledText
                color: Theme.textSecondary
                font.pixelSize: Theme.fontBody
                lineHeight: 1.2
            }

            Item { width: 1; height: Theme.s1 }

            PillButton {
                anchors.horizontalCenter: parent.horizontalCenter
                primary: true
                icon: "plus"
                text: i18n.tr("Add audiobooks")
                enabled: !Library.importing
                onClicked: page.addBooks()
            }
            PillButton {
                anchors.horizontalCenter: parent.horizontalCenter
                icon: "book"
                text: i18n.tr("How it works")
                fontSize: Theme.fontCaption
                onClicked: page.openHelp()
            }
        }
    }

    BookSheet {
        id: bookSheet
        onRemoved: page.message(i18n.tr("Removed “%1”.").arg(title))
    }
}
