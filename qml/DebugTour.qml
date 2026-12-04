import QtQuick 2.12
import Audiobook 1.0

// Scripted walk through every screen, saving a screenshot of each.
// Only loaded when the AUDIOBOOK_SHOTS environment variable is set.
Item {
    id: tour
    property var app            // Main.qml root
    property int step: 0
    property var steps: [
        function () { app.showIntro() },
        function () { debugShots.grab("01-onboarding-sources") ; app.introPage().next() },
        function () { debugShots.grab("02-onboarding-add"); app.introPage().next() },
        function () { debugShots.grab("03-onboarding-transfer"); app.closeTop(); app.finishOnboarding() },
        function () { debugShots.grab("04-library"); app.library().startSearch() },
        function () { app.library().searchTextRequested("tone") },
        function () { console.log("tour: search 'tone'"); debugShots.grab("04a-search") ; app.library().searchTextRequested("xyz") },
        function () { debugShots.grab("04b-search-empty"); app.library().stopSearch() },
        function () {
            var id = Library.continueBookId || Library.bookIdAt(0)
            console.log("tour: opening", id)
            Player.open(id, true)
            app.openPlayer()
        },
        function () { console.log("tour: pos at 1x", Player.positionMs); Player.rate = 2.0 },
        function () { tour.mark = Player.positionMs },
        function () {
            console.log("tour: advanced", Player.positionMs - tour.mark, "ms in ~1.6 s at", Player.rate, "x")
            debugShots.grab("05-player")
            app.player().openSheet("speed")
        },
        function () { debugShots.grab("06-speed"); app.player().closeSheets(); app.player().openSheet("chapters") },
        function () { debugShots.grab("07-chapters"); app.player().closeSheets(); app.player().openSheet("sleep") },
        function () { debugShots.grab("08-sleep"); app.player().closeSheets(); Player.nextChapter() },
        function () { console.log("tour: chapter now", Player.chapterIndex, Player.chapterTitle, Player.positionMs); app.player().close() },
        function () { debugShots.grab("09-library-mini"); app.showSettings() },
        function () { debugShots.grab("10-settings"); app.closeTop(); Player.pause(); console.log("tour: done") }
    ]
    property real mark: 0

    Timer {
        interval: 3000
        repeat: true
        running: true
        onTriggered: {
            if (tour.step >= tour.steps.length) {
                stop()
                Qt.quit()
                return
            }
            tour.steps[tour.step]()
            tour.step++
        }
    }
}
