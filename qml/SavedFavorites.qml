/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.ki18n

pragma ComponentBehavior: Bound

// The web browser's favorites, in Recent apps' room under their heading: two
// rows of pills, each a site's picture and its name, opened in the browser
// by a tap. A folder's pill opens the folder in the rows, with a pill back
// out first. More than two rows hold go on a next page, slid to.
Item {
    id: favorites
    objectName: "saved-favorites"
    required property Item launcher
    required property SearchColors tone
    required property KI18nContext words
    // The favorites, as the browser's saved sites give them.
    property var items: []
    // The folders opened, outermost first.
    property var path: []
    readonly property var shown: path.length > 0 ? (path[path.length - 1].items || []) : items
    // Its pages, for the dots in the heading above.
    readonly property int pages: pills.pages.length
    readonly property int rowsUsed: pills.rowsUsed
    readonly property int page: pills.page
    function toPage(at) {
        pills.toPage(at)
    }
    function back() {
        path = path.slice(0, path.length - 1)
        pills.restart()
    }
    function choose(node) {
        if (node.folder) {
            path = path.concat([node])
            pills.restart()
            return
        }
        launcher.runSaved(node.url)
    }
    // Every time Search opens, the rows start from the favorites themselves.
    function reset() {
        path = []
        pills.restart()
    }
    onItemsChanged: reset()

    SavedPills {
        id: pills
        anchors.fill: parent
        launcher: favorites.launcher
        tone: favorites.tone
        rows: 2
        items: favorites.shown
        backTitle: favorites.path.length > 0 ? favorites.path[favorites.path.length - 1].title : ""
        backName: "saved-favorites-back"
        namePrefix: "saved-favorite-"
        onChosen: node => favorites.choose(node)
        onBackChosen: favorites.back()
    }
}
