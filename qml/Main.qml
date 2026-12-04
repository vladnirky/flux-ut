/*
 * Copyright (C) 2026  wthskll
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; version 3.
 *
 * flux is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */

import QtQuick 2.12
import QtQuick.Controls 2.12 as QQC2
import Lomiri.Components 1.3

import Audiobook 1.0
import "."
import "components"

MainView {
    id: root
    objectName: "mainView"
    applicationName: "flux.wthskll"
    backgroundColor: Theme.background
    anchorToKeyboard: true

    width: units.gu(45)
    height: units.gu(80)

    // Light/dark follows the system setting (System Settings → Background &
    // Appearance → "Enable dark mode for apps"). Keep Lomiri's own theme in
    // sync so its components (keyboard popups, dialogs) match.
    Binding {
        target: Theme
        property: "dark"
        value: SystemTheme.dark
    }
    Connections {
        target: SystemTheme
        function onDarkChanged() { root.applyLomiriTheme() }
    }
    function applyLomiriTheme() {
        theme.name = SystemTheme.dark ? "Lomiri.Components.Themes.SuruDark"
                                      : "Lomiri.Components.Themes.Ambiance"
    }

    Component.onCompleted: {
        applyLomiriTheme()
        if (Library.continueBookId)
            Player.open(Library.continueBookId, false)
    }

    // Persist the position whenever the app leaves the foreground.
    Connections {
        target: Qt.application
        function onStateChanged() { Player.save() }
    }

    function openPlayer() { playerPage.open() }

    // Navigation hooks, used by DebugTour.qml
    function showIntro() { stack.push(helpComponent) }
    function introPage() { return stack.currentItem }
    function addBooks() { importPicker.open() }
    function showSettings() { stack.push(settingsComponent) }
    function closeTop() { stack.pop() }
    function player() { return playerPage }
    function library() { return stack.get(0) }

    Loader {
        active: typeof debugShots !== "undefined" && debugShots !== null
        source: "DebugTour.qml"
        onLoaded: item.app = root
    }

    function finishOnboarding() {
        Library.onboardingDone = true
        stack.replace(null, libraryComponent)
    }

    QQC2.StackView {
        id: stack
        anchors {
            fill: parent
            bottomMargin: miniPlayer.visible ? miniPlayer.height : 0
        }
        initialItem: Library.onboardingDone ? libraryComponent : onboardingComponent

        // Calm cross-fade + slight slide, closer to native mobile apps.
        pushEnter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.normal }
                NumberAnimation { property: "x"; from: units.gu(4); to: 0; duration: Theme.normal; easing.type: Easing.OutCubic }
            }
        }
        pushExit: Transition {
            NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.normal }
        }
        popEnter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.normal }
        }
        popExit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.normal }
                NumberAnimation { property: "x"; from: 0; to: units.gu(4); duration: Theme.normal; easing.type: Easing.OutCubic }
            }
        }
        replaceEnter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.normal * 2 }
        }
        replaceExit: Transition {
            NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.normal }
        }
    }

    Component {
        id: onboardingComponent
        OnboardingPage {
            onAddBooks: {
                root.finishOnboarding()
                root.addBooks()
            }
            onFinished: root.finishOnboarding()
        }
    }

    Component {
        id: libraryComponent
        LibraryPage {
            onOpenBook: {
                Player.open(bookId, true)
                root.openPlayer()
            }
            onOpenSettings: stack.push(settingsComponent)
            onOpenHelp: stack.push(helpComponent)
            onAddBooks: root.addBooks()
            onMessage: snackbar.show(text)
        }
    }

    Component {
        id: settingsComponent
        SettingsPage {
            onBack: stack.pop()
            onAddBooks: root.addBooks()
            onShowIntro: stack.push(helpComponent)
        }
    }

    Component {
        id: helpComponent
        OnboardingPage {
            standalone: true
            onFinished: stack.pop()
        }
    }

    MiniPlayer {
        id: miniPlayer
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        visible: Player.hasBook && Library.onboardingDone
        onExpand: root.openPlayer()
    }

    PlayerPage {
        id: playerPage
        width: parent.width
        height: parent.height
        onShowBackgroundHelp: backgroundGuide.active = true
        // First time the player opens, explain background playback once.
        onIsOpenChanged: {
            if (isOpen && !Library.backgroundGuideSeen) {
                Library.backgroundGuideSeen = true
                backgroundGuide.active = true
            }
        }
    }

    Loader {
        id: backgroundGuide
        anchors.fill: parent
        z: 30  // above the player page
        active: false
        sourceComponent: BackgroundGuidePage {
            onFinished: backgroundGuide.active = false
        }
    }

    ImportPicker {
        id: importPicker
        anchors.fill: parent
        z: 40  // above the player page and the background guide
    }

    ImportProgress {
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: (miniPlayer.visible && !playerPage.isOpen ? miniPlayer.height : 0) + Theme.s2
        }
        z: 99
    }

    Connections {
        target: Library
        function onImportFinished(titles, errors) {
            var text = titles.length === 1 ? i18n.tr("Added “%1”.").arg(titles[0])
                     : titles.length > 1 ? i18n.tr("Added %1 audiobooks.").arg(titles.length)
                     : ""
            if (errors.length > 0)
                text = (text ? text + " " : "") + errors.join(" ")
            if (text)
                snackbar.show(text)
        }
    }

    Snackbar {
        id: snackbar
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: (miniPlayer.visible && !playerPage.isOpen ? miniPlayer.height : 0) + Theme.s2
        }
        z: 100
    }

    Connections {
        target: Player
        function onErrorStringChanged() { if (Player.errorString) snackbar.show(Player.errorString) }
        function onBookFinished() { snackbar.show(i18n.tr("You finished “%1”").arg(Player.title)) }
    }
}
