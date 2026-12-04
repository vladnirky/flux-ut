import QtQuick 2.12

import Audiobook 1.0
import "."
import "components"

Sheet {
    id: sheet
    title: i18n.tr("Sleep timer")

    readonly property var options: [
        { label: i18n.tr("Off"), minutes: 0 },
        { label: i18n.tr("5 minutes"), minutes: 5 },
        { label: i18n.tr("10 minutes"), minutes: 10 },
        { label: i18n.tr("15 minutes"), minutes: 15 },
        { label: i18n.tr("30 minutes"), minutes: 30 },
        { label: i18n.tr("45 minutes"), minutes: 45 },
        { label: i18n.tr("1 hour"), minutes: 60 },
        { label: i18n.tr("End of chapter"), minutes: -1 }
    ]

    Column {
        width: parent.width

        Repeater {
            model: sheet.options
            delegate: ListRow {
                width: parent.width
                visible: modelData.minutes >= 0 || Player.chapters.length > 0
                text: modelData.label
                selected: modelData.minutes === 0 ? Player.sleepMode === Player.SleepOff
                          : modelData.minutes === -1 ? Player.sleepMode === Player.SleepEndOfChapter
                          : false
                onClicked: {
                    if (modelData.minutes === 0)
                        Player.cancelSleepTimer()
                    else if (modelData.minutes === -1)
                        Player.sleepAtEndOfChapter()
                    else
                        Player.setSleepTimer(modelData.minutes)
                    sheet.close()
                }
            }
        }
        Item { width: 1; height: Theme.s1 }
    }
}
