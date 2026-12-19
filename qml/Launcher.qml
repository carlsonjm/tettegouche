/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.ki18n
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

pragma ComponentBehavior: Bound

Item {
    id: root
    // Its words come from the launcher's catalog.
    KI18nContext {
        id: words
        translationDomain: "tettegouche"
    }

    required property var launcherController
    required property var searchResults
    required property var applicationCatalog
    property var fileBrowser: null
    // What was used lately, offered before anything is typed.
    property var recentUse: null
    // Gooseberry's quick note, offered while it is installed; null when the
    // setting is off.
    property var notesDoor: null
    property bool notesPillShown: true
    // What the panel's dot shows of Search while it is up: the mode shown,
    // and whether an application is on its way.
    readonly property var dotState: [modeRow.current, applicationLaunchPending]
    onDotStateChanged: {
        if (typeof launcherController.reportShowing === "function")
            launcherController.reportShowing(dotState[0], dotState[1])
    }
    // The quick note Search writes in its own window; null when the setting is
    // off. Notes is one of Search's modes while the notes application speaks
    // its interface, and opens that application's own card otherwise.
    property var quickNote: null
    // Search's mode, Notes: it opens in this window with the drawer's motion
    // and grows into its application's own window. The shown mode stays while
    // it closes, until its motion ends.
    property string modeShown: ""
    property bool modeOpen: false
    property real modeProgress: 0
    property bool modeGrowing: false
    property bool modeHandoff: false
    property string modeToken: ""
    // Whether Search filled the screen before a mode grew into its
    // application's window, to come back to if that window never shows.
    property bool modeExpandedBefore: false
    // Files' own window, which Pop out opens: offered where the launcher
    // can open it, and awaited in Spread as a launch is.
    readonly property bool filesWindowOffered: !!root.fileBrowser && !!root.launcherController.filesWindowOffered
    property bool filesHandoff: false
    readonly property bool notesOpen: modeOpen && modeShown === "notes"
    readonly property real notesProgress: modeShown === "notes" ? modeProgress : 0
    readonly property bool notesGrowing: modeGrowing && modeShown === "notes"
    readonly property bool notesHandoff: modeHandoff && modeShown === "notes"
    property bool filesMode: false
    // A drawer's page as it shows: leaving for a mode, gone by the mode's
    // halfway, so the two pages never show over each other.
    readonly property real drawerLeaving: drawerOpen ? drawerProgress
        : drawerProgress * Math.max(0, 1 - 2 * modeProgress)
    // An application's Open or Save that Files answers: Search shows only
    // Files, with what the application wants on its top line in place of
    // the modes.
    readonly property var pick: root.launcherController.pick
    readonly property bool picking: !!root.pick && !!root.pick.handle
    // Search's Helpers chip: its first screen shows every Helper Split Rock's
    // Core lists, and what is typed there finds only Helpers. Offered only
    // while Core lists some.
    property bool helpersShown: false
    // Search's People chip, offered once its pill is turned on and while a
    // people provider is installed: its first screen lists the people the
    // provider knows, what is typed there finds only people, and a person
    // opens on a page.
    property var peopleClient: null
    property bool peoplePillShown: false
    readonly property bool peopleOffered: root.peoplePillShown && !!root.peopleClient && root.peopleClient.available
    property bool peopleShown: false
    readonly property string peopleTyped: root.peopleShown ? query.text : ""
    onPeopleTypedChanged: if (root.peopleShown) root.peopleClient.find(root.peopleTyped)
    onPeopleOfferedChanged: if (!root.peopleOffered) root.showPeople(false)
    function showPeople(shown) {
        if (shown && !root.peopleOffered) return
        if (shown) {
            if (root.drawerOpen) root.setDrawerOpen(false)
            if (root.modeOpen) root.closeMode()
            root.showHelpers(false)
        }
        if (root.peopleClient) root.peopleClient.close()
        root.peopleShown = shown
        root.selectedChildKey = ""
        if (shown) root.peopleClient.find(query.text)
    }
    // What Search shows in place of its first screen: "apps", "files",
    // "notes", "helpers", "people", or "" for the first screen itself.
    readonly property string destination: helpersShown ? "helpers"
        : peopleShown ? "people"
        : drawerOpen ? (filesMode ? "files" : "apps")
        : modeOpen ? modeShown : ""
    // The destination a key, the dot's slide or an island opened straight,
    // with no first screen before it; Esc there closes Search, as the key
    // pressed again does. Anywhere else it is "".
    property string openedStraight: ""
    onDestinationChanged: {
        if (destination !== openedStraight) openedStraight = ""
        // Back on the first screen, an expanded Ask or People comes back to
        // Search's own size; moving between screens keeps the size chosen.
        Qt.callLater(() => {
            if (root.destination === "" && root.launcherController.drawerExpanded)
                root.launcherController.setDrawerExpanded(false)
        })
    }
    // Quick actions is a Helper only while quick actions are offered.
    readonly property var helpers: (root.searchResults.helpers || [])
        .filter(helper => helper.id !== "quickActions" || root.quickActionsOffered)
    onHelpersShownChanged: root.searchResults.helpersOnly = root.helpersShown
    onHelpersChanged: {
        if (root.helpersShown && root.helpers.length === 0) root.helpersShown = false
        if (root.helpersAwaited && root.helpers.length > 0) {
            helpersWait.stop()
            root.helpersAwaited = false
            root.showHelpers(true)
        }
    }
    // Its pill can be left off the first screen; Helpers still answer what
    // is typed.
    property bool helpersPillShown: true
    property bool filesPillShown: true
    // The order of the modes along Search's top, as Settings gives it:
    // "apps", "files", "notes", "people" and "helpers".
    property var modeOrder: []
    // Asked for by the dot's slide before Core has listed its Helpers: they
    // show once it does, or Search stays on its first screen.
    property bool helpersAwaited: false
    Timer {
        id: helpersWait
        interval: 1500
        onTriggered: root.helpersAwaited = false
    }
    // Split Rock's Ask, where installed: the Helpers chip is named Ask, and
    // a question typed there gets a short answer above the Helpers it names.
    property var askClient: null
    readonly property bool askOffered: !!root.askClient && root.askClient.available
    readonly property bool askShown: root.askOffered && root.helpersShown && !root.drawerOpen
    readonly property string askTyped: root.askShown ? query.text : ""
    onAskTypedChanged: if (root.askClient) root.askClient.type(root.askTyped)
    Binding {
        target: root.searchResults
        property: "askedHelpers"
        value: root.askShown ? root.askClient.helpers : []
    }
    // Ask without an answer still points somewhere: the settings page the
    // words name stands with the Helpers, not only the web.
    Binding {
        target: root.searchResults
        property: "settingsWithHelpers"
        value: root.askShown
    }
    Binding {
        target: root.searchResults
        property: "askedQuery"
        value: root.askShown ? root.askClient.query : ""
    }
    function showHelpers(shown) {
        if (shown && root.helpers.length === 0) return
        if (shown) root.showPeople(false)
        root.helpersShown = shown
        root.selectedChildKey = ""
    }
    // Core opens the Helper on its own; Search closes, as from its row.
    function openHelper(id) {
        if (!root.searchResults.openHelper(id)) return false
        root.launcherController.finishLaunch()
        return true
    }
    // Plasma's animation speed, read through Kirigami's durations: 1 at the
    // default, smaller when faster, 0 for instant. Search's travel, the sheet,
    // its drawers, modes and presses, passes through ms(), so it keeps step
    // with the rest of the desktop. The first screen's arrival keeps its own
    // pace through own(), as a moment meant to be seen; with animations set
    // to instant it only fades, and the progress sweep keeps its rate.
    readonly property real motionFactor: Math.max(0, Kirigami.Units.longDuration / 200)
    readonly property bool reducedMotion: Kirigami.Units.longDuration <= 1
    function ms(base) { return root.motionFactor > 0 ? Math.max(1, Math.round(base * root.motionFactor)) : 1 }
    function own(base) { return root.reducedMotion ? 1 : base }
    focus: true
    // Search follows the window's colour scheme: the suite's dark look on a
    // dark one, the scheme's own ground and ink on a light one.
    SearchColors {
        id: tone
        theme: root.Kirigami.Theme
    }
    readonly property color primaryText: tone.primaryText
    readonly property color secondaryText: tone.secondaryText
    readonly property color edgeText: tone.edgeText
    readonly property color surfaceColor: tone.surface
    readonly property color surfaceOutline: tone.outline
    readonly property color controlColor: tone.control
    // Shuffle's corner tiers: paper for the sheet and all laid in it, notes for
    // what floats above and closes; anything pressed is a pill.
    readonly property int paperRadius: 10
    readonly property int noteRadius: 12
    readonly property int contentInset: 24
    // The room the row of modes takes above the rest: its 40 pills and 16
    // below them (Comfortable), within the 24 the sheet keeps all round. It
    // stays with the on-screen keys up, so the field never moves as you type.
    readonly property int modeRowReach: 56
    // Search's field, the same on every screen: 44, the height it first had
    // in use, and the touch target's.
    readonly property int fieldHeight: 44
    // The field's words and what was found for them, read across the sheet.
    readonly property TextInput query: searchField.query
    readonly property ListView resultList: resultsArea.resultList
    // Which sections of what was used lately the first screen shows, each by
    // its setting: the applications, the files, or both.
    property bool recentApps: true
    property bool recentFiles: true
    // The web browser's saved sites, where it is installed, and whether its
    // favorites and its shelves each show on the first screen.
    property QtObject savedSites: null
    property bool savedFavorites: true
    property bool savedShelves: true
    // The order of the sections under the field, as Settings gives it:
    // "apps", "favorites", "shelves" and "files".
    property var sectionOrder: []
    // How tall Search rests when its sections need more than its largest
    // size: "compact", Medium, or "tall", its largest.
    property string whenFull: "tall"
    // When something was used, as a recent file says it: minutes or hours
    // ago, yesterday, a day this week, or its date.
    function usedWhen(when) {
        if (!when || isNaN(when.getTime())) return ""
        const minutes = Math.max(0, Math.floor((Date.now() - when.getTime()) / 60000))
        if (minutes < 1) return words.i18n("just now")
        if (minutes < 60) return words.i18np("%1 min ago", "%1 min ago", minutes)
        const midnight = new Date()
        midnight.setHours(0, 0, 0, 0)
        if (when >= midnight) return words.i18np("%1 h ago", "%1 h ago", Math.floor(minutes / 60))
        const day = 24 * 60 * 60 * 1000
        if (when.getTime() >= midnight.getTime() - day) return words.i18n("yesterday")
        if (when.getTime() >= midnight.getTime() - 6 * day) return Qt.locale().dayName(when.getDay(), Locale.LongFormat)
        return when.toLocaleDateString(Qt.locale(), Locale.ShortFormat)
    }
    function usedWhere(where, when) {
        const said = root.usedWhen(when)
        return where && said ? words.i18nc("a recent file's folder and when it was used", "%1 · %2", where, said)
            : where || said
    }
    property bool pendingLaunch: false
    property string selectedChildKey: ""
    property bool childLaunchFailed: false

    // The switches a quick action sets, Do not disturb, Bluetooth and Keep
    // awake; null
    // where there are none to set.
    property var quickSwitches: null
    // The quick action the typed words name, or null, drawn above the
    // results: a reminder or a note where Notes can take it, or a switch,
    // set right here. It holds the highlight, and Enter, until Down moves
    // into the results. A switch just set stays as the row until the words
    // change, so it can be taken back.
    property bool quickActionsOffered: true
    // The settings beside that one: the row among the results, where the
    // best match keeps the highlight and Enter until Up reaches the row; a
    // switch's row opening the switch's page instead of setting it; and the
    // actions left out, by kind.
    property bool quickActionsAmong: false
    property bool quickSwitchesOpenPage: false
    property var quickActionsLeftOut: []
    readonly property var quickAction: {
        if (root.quickActionDone !== null) return root.quickActionDone
        if (!root.quickActionsOffered || root.drawerOpen || root.helpersShown || root.peopleShown || root.modeOpen
                || typeof root.launcherController.quickAction !== "function") return null
        const action = root.launcherController.quickAction(query.text)
        if (!action || !action.kind || root.quickActionsLeftOut.indexOf(action.kind) >= 0) return null
        if (action.kind === "note" || action.kind === "reminder")
            return root.quickNote && root.quickNote.available ? action : null
        // The name alone turns the switch the other way from where it stands:
        // "dnd" with Do not disturb on offers to turn it off.
        if (action.flips && root.quickSwitches
                && (action.kind === "keepAwake" ? root.quickSwitches.keepAwakeOn
                    : action.kind === "doNotDisturb" && root.quickSwitches.doNotDisturbOn))
            action.on = false
        if (action.kind === "doNotDisturb") return root.quickSwitches ? action : null
        if (action.kind === "bluetooth")
            return root.quickSwitches && root.quickSwitches.bluetoothThere ? action : null
        if (action.kind === "keepAwake")
            return root.quickSwitches && root.quickSwitches.keepAwakeThere ? action : null
        return null
    }
    readonly property bool quickActionSwitch: root.quickAction !== null
        && (root.quickAction.kind === "doNotDisturb" || root.quickAction.kind === "bluetooth"
            || root.quickAction.kind === "keepAwake")
    // The switch's row opens its page: nothing is set here.
    readonly property bool quickActionOpens: root.quickActionSwitch && root.quickSwitchesOpenPage
        && root.quickActionDone === null
    // The switch as it was set, while it can be taken back.
    property var quickActionDone: null
    // The switch already stands as the words ask: there is nothing to do.
    readonly property bool quickActionMoot: root.quickActionSwitch && root.quickActionDone === null
        && !root.quickActionOpens && !root.quickAction.until && root.quickSwitches !== null
        && (root.quickAction.kind === "bluetooth" ? root.quickSwitches.bluetoothOn
            : root.quickAction.kind === "keepAwake" ? root.quickSwitches.keepAwakeOn
            : root.quickSwitches.doNotDisturbOn) === root.quickAction.on
    // A change of the words leaves what was set as it stands.
    Connections {
        target: query
        function onTextChanged() {
            if (root.quickActionDone === null) return
            root.quickActionDone = null
            if (root.quickSwitches) root.quickSwitches.forget()
        }
    }
    function undoQuickAction() {
        if (root.quickActionDone === null) return
        root.quickSwitches.undo()
        root.quickActionDone = null
    }
    property bool quickActionChosen: true
    // Tab opens the times a reminder may be due instead; the phrase's own
    // is the first.
    property bool quickActionEditing: false
    property int quickActionChoice: 0
    property bool quickActionFailed: false
    // The words typed, while the note they made is on the card: its way
    // back puts them in the field again.
    property string quickActionWords: ""
    property bool quickActionHanding: false
    // Among the results it still leads while there is no result to lead.
    readonly property bool quickActionLeads: root.quickAction !== null
        && (root.quickActionChosen || (root.quickActionsAmong && resultList.count === 0))
    // Notes' own way back is Notes' again once Notes has been shown.
    onModeShownChanged: if (root.modeShown === "notes") root.quickActionWords = ""
    onQuickActionChanged: {
        root.quickActionChosen = !root.quickActionsAmong || root.quickActionDone !== null
        root.quickActionEditing = false
        root.quickActionChoice = 0
        root.quickActionFailed = false
    }
    // When a switch goes back by itself, after "until".
    function quickUntilLabel(when) {
        return when.day === "today" || when.day === "evening" ? when.time
            : when.day === "tomorrow" ? words.i18nc("a time the next day", "tomorrow %1", when.time)
            : words.i18nc("a date, then a time", "%1 %2", when.date, when.time)
    }
    function quickWhenLabel(when) {
        return when.day === "today" ? words.i18n("Today %1", when.time)
            : when.day === "evening" ? words.i18n("This evening %1", when.time)
            : when.day === "tomorrow" ? words.i18n("Tomorrow %1", when.time)
            : words.i18nc("a date, then a time", "%1 %2", when.date, when.time)
    }
    function editQuickAction(on) {
        if (root.quickAction === null) return
        root.quickActionChosen = true
        root.quickActionEditing = on
    }
    // The keys the quick action takes while it holds the highlight: Tab
    // opens its times and moves through them as Right does, Shift+Tab and
    // Left move back, and Esc closes them with the phrase's own time.
    function quickActionKey(event) {
        if (!root.quickActionLeads) return false
        // Ctrl+Z takes back the switch just set.
        if (root.quickActionDone !== null && event.key === Qt.Key_Z && (event.modifiers & Qt.ControlModifier)) {
            root.undoQuickAction()
            return true
        }
        const count = (root.quickAction.choices || []).length
        if (count < 2) return false
        if (!root.quickActionEditing) {
            if (event.key !== Qt.Key_Tab) return false
            root.quickActionEditing = true
            return true
        }
        if (event.key === Qt.Key_Tab || (event.key === Qt.Key_Right && !root.arrowModified(event))) {
            root.quickActionChoice = (root.quickActionChoice + 1) % count
            return true
        }
        if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Left && !root.arrowModified(event))) {
            root.quickActionChoice = (root.quickActionChoice + count - 1) % count
            return true
        }
        if (event.key === Qt.Key_Escape) {
            root.quickActionEditing = false
            root.quickActionChoice = 0
            return true
        }
        return false
    }
    // Hands the note to the notes application's card, which leads back
    // here; Search closes once the card has it.
    function runQuickAction() {
        const action = root.quickAction
        if (action === null || root.quickActionHanding) return
        if (root.quickActionOpens) {
            root.quickActionFailed = !root.quickSwitches.openPage(action.kind)
            if (!root.quickActionFailed) root.launcherController.finishLaunch()
            return
        }
        if (root.quickActionSwitch) {
            // Set here, with Search left open on what was done.
            if (root.quickActionDone !== null || root.quickActionMoot) return
            root.quickActionFailed = false
            if (root.quickSwitches.set(action.kind, action.on, action.until ? action.until.when : ""))
                root.quickActionDone = action
            else
                root.quickActionFailed = true
            return
        }
        if (!root.quickNote) return
        root.quickActionHanding = true
        root.quickActionFailed = false
        root.quickActionWords = query.text
        const back = words.i18n("Search")
        if (action.kind === "reminder") {
            const choices = action.choices || []
            const time = choices[Math.min(root.quickActionChoice, choices.length - 1)]
            root.quickNote.remindOnCard(action.text, time.when, action.typed, back)
        } else {
            root.quickNote.startOnCard(action.text, back)
        }
    }
    Connections {
        target: root.quickActionHanding ? root.quickNote : null
        ignoreUnknownSignals: true
        function onCardAnswered(opened) {
            root.quickActionHanding = false
            if (opened) {
                root.launcherController.finishLaunch()
            } else {
                root.quickActionWords = ""
                root.quickActionFailed = true
            }
        }
    }
    function childKey(child) { return JSON.stringify([child.label, child.status || "", child.action || ""]) }
    // Open With is the label over a file's actions, not one of them: the
    // keys pass it by, and only a tap opens it.
    function childIsLabel(child) { return child.action === "open-with" }
    function choosableChildren() { return currentChildren().filter(function(item) { return !root.childIsLabel(item) }) }
    function currentChildren() {
        const row = root.searchResults.selectionPinned()
            ? root.searchResults.selectedRow() : resultList.currentIndex
        return row < 0 ? [] : root.launcherController.relatedItems(row)
            .concat(root.launcherController.resultActions(row))
    }
    // A result and what sits under it, its setting's detail rows and its
    // actions, are one stop for Down and Up. Right goes in among them, where
    // Down and Up move one at a time; Left, or Up from the first, comes back
    // to the result, and Down from the last goes on to the next result.
    function moveResultSelection(direction) {
        if (root.quickAction !== null) {
            if (root.quickActionChosen) {
                // Down leaves the quick action for the first result.
                if (direction > 0 && resultList.count > 0) {
                    root.quickActionChosen = false
                    root.quickActionEditing = false
                    resultList.currentIndex = 0
                    root.selectedChildKey = ""
                    resultList.positionViewAtIndex(0, ListView.Contain)
                }
                return
            }
            if (direction < 0 && root.selectedChildKey === "" && resultList.currentIndex <= 0) {
                root.quickActionChosen = true
                resultList.positionViewAtBeginning()
                return
            }
        }
        if (root.selectedChildKey !== "") {
            const children = choosableChildren()
            const child = children.findIndex(function(item) { return root.childKey(item) === root.selectedChildKey })
            if (direction > 0 && child >= 0 && child + 1 < children.length) {
                root.selectedChildKey = root.childKey(children[child + 1])
                return
            }
            if (direction < 0) {
                root.selectedChildKey = child > 0 ? root.childKey(children[child - 1]) : ""
                return
            }
        }
        if ((direction < 0 && resultList.currentIndex <= 0)
            || (direction > 0 && resultList.currentIndex >= resultList.count - 1)) return
        resultList.currentIndex = Math.max(0, Math.min(resultList.count - 1, resultList.currentIndex + direction))
        root.selectedChildKey = ""
        root.childLaunchFailed = false
        root.searchResults.pinSelection(resultList.currentIndex)
        resultList.positionViewAtIndex(resultList.currentIndex, ListView.Contain)
    }
    function enterResultChildren() {
        if (root.selectedChildKey !== "" || resultList.currentIndex < 0) return false
        const children = choosableChildren()
        if (!children.length) return false
        root.searchResults.pinSelection(resultList.currentIndex)
        root.selectedChildKey = root.childKey(children[0])
        root.childLaunchFailed = false
        resultList.positionViewAtIndex(resultList.currentIndex, ListView.Contain)
        return true
    }
    // Shift, Ctrl, Alt or Meta with an arrow keeps it for the typed words.
    function arrowModified(event) {
        return (event.modifiers & (Qt.ShiftModifier | Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) !== 0
    }
    function leaveResultChildren() {
        if (root.selectedChildKey === "") return false
        root.selectedChildKey = ""
        root.childLaunchFailed = false
        return true
    }
    function openChildSettings() {
        const child = currentChildren().find(function(item) { return root.childKey(item) === root.selectedChildKey })
        if (!child) return
        const row = root.searchResults.selectedRow()
        if (!child.action) {
            root.childLaunchFailed = !root.runResult(row)
            return
        }
        // Copy Path and an application's action finish here; Show in Folder,
        // Open With and Move to Trash go on in Files, with the file chosen.
        const done = root.launcherController.runResultAction(row, child.action)
        root.childLaunchFailed = done < 0
        if (done > 0) root.launcherController.finishLaunch()
        else if (done === 0) root.selectedChildKey = ""
    }
    property bool applicationLaunchPending: false
    property string launchingApplication: ""
    property real guestDrag: 0
    property bool guestExiting: false
    property bool guestDragged: false
    property bool searchEngaged: false
    property bool drawerOpen: false
    property real drawerProgress: 0
    property bool sortMenuOpen: false
    property real openingText: 0
    property real openingControls: 0
    property real openingIcon: 0
    property real openingShine: 0
    // Where the on-screen keys lie over this window, as the compositor reports
    // them; empty while they are down. The keys hold no room of their own, so
    // the sheet keeps above them itself.
    property rect keysRect: Qt.inputMethod.visible ? Qt.inputMethod.keyboardRectangle : Qt.rect(0, 0, 0, 0)
    readonly property bool keysUp: keysRect.width > 0 && keysRect.height > 0 && keysRect.y < height
    // Opened to type, the field takes the keys again once the window is
    // active: started cold, the cursor can show before the window has the
    // keys, so nothing typed would reach it.
    property bool typingAwaitsWindow: false
    Connections {
        target: root.Window.window
        ignoreUnknownSignals: true
        function onActiveChanged() {
            if (!root.Window.window.active || !root.typingAwaitsWindow) return
            if (root.searchEngaged) {
                query.forceActiveFocus()
                Qt.inputMethod.update(Qt.ImQueryInput)
            }
            root.typingAwaitsWindow = false
        }
    }
    // Whether Notes filled the screen when its note went to the notes
    // application's card, so Back returns to that size.
    property bool notesLeftExpanded: false
    // False while Search opens, so the sheet takes its place at once.
    property bool sheetSettled: true
    // While the sheet grows or shrinks, what it holds waits to settle until
    // it has its size, rather than laying itself out again on every frame.
    readonly property bool sheetResizing: sheetResize.running || sheetWiden.running
    // How wide the inside of the sheet shows at this frame of its motion.
    readonly property real sheetInnerWidth: Math.max(0, sheet.width - 2 * contentInset)
    // How far up from the window's bottom the sheet must keep clear, eased as
    // the keys come and go.
    property real keysReach: keysUp ? height - keysRect.y + 10 : 0
    Behavior on keysReach {
        NumberAnimation { id: keysMotion; duration: root.ms(220); easing.type: Easing.OutCubic }
    }

    // Floating, the least Search rests below the top of the room: a
    // maximized window stands one 10 gutter below it, and its title bar,
    // toolbar and tab row end 79 further down, so Search lands 6 under them
    // rather than over its tabs. Where its centred place is lower, it rests
    // there.
    property real restingClear: 95

    // How far below its place the sheet still is as it opens.
    property real openingRise: 0
    // True from Search being asked to open until the sheet is in its place.
    readonly property bool opening: openingFrame.enabled || openingWait.running
        || (openingSequence.running && sheet.opacity < 1)
    // Search opens in one motion: the whole sheet, already as it will rest,
    // fades in as it rises the last few pixels into place. Only its opacity
    // and position move, so no frame is spent laying anything out, and a
    // display that draws fewer frames shows the same motion in fewer steps.
    // The placeholder's light passes once it is there. The motion starts from
    // the window's first frame on screen, so time spent showing the window is
    // not taken out of it.
    function beginOpening() {
        openingSequence.stop()
        root.openingText = 1
        root.openingControls = 1
        root.openingIcon = 1
        root.openingShine = 0
        sheet.opacity = 0
        root.openingRise = root.launcherController.guestMode || root.reducedMotion ? 0 : 12
        openingFrame.enabled = true
        openingWait.restart()
    }
    function startOpening() {
        openingFrame.enabled = false
        openingWait.stop()
        if (!openingSequence.running) openingSequence.start()
    }
    Connections {
        id: openingFrame
        target: root.Window.window
        enabled: false
        ignoreUnknownSignals: true
        function onFrameSwapped() { root.startOpening() }
    }
    // A window that draws no frame of its own still opens.
    Timer {
        id: openingWait
        interval: 120
        onTriggered: root.startOpening()
    }
    SequentialAnimation {
        id: openingSequence
        ParallelAnimation {
            NumberAnimation { target: sheet; property: "opacity"; to: 1; duration: root.own(120); easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "openingRise"; to: 0; duration: root.own(120); easing.type: Easing.OutCubic }
        }
        PauseAnimation { duration: root.own(120) }
        NumberAnimation { target: root; property: "openingShine"; to: 1; duration: root.own(460); easing.type: Easing.InOutSine }
    }

    // Set once the first screen is laid out for an open still to come.
    property bool openingPrepared: false
    function prepareOpening() {
        // Search opens where it rests, at its resting size: nothing slides
        // or shrinks in from where it last closed.
        root.sheetSettled = false
        Qt.callLater(() => { root.sheetSettled = true })
        launchTimeout.stop()
        query.text = ""
        root.pendingLaunch = false
        root.applicationLaunchPending = false
        root.launchingApplication = ""
        root.drawerOpen = false
        root.drawerProgress = 0
        root.sortMenuOpen = false
        // Folders left open close, so Apps opens as it was arranged.
        root.closeFolders("")
        root.openedStraight = ""
        modeSettle.stop()
        modeTimeout.stop()
        modeExit.stop()
        modeWait.stop()
        root.modeAwaited = ""
        root.modeOpen = false
        root.helpersShown = false
        root.peopleShown = false
        if (root.peopleClient) {
            root.peopleClient.close()
            root.peopleClient.refresh()
        }
        helpersWait.stop()
        root.helpersAwaited = false
        root.modeShown = ""
        root.modeProgress = 0
        root.modeGrowing = false
        root.modeHandoff = false
        root.modeToken = ""
        filesHandoffTimeout.stop()
        root.filesHandoff = false
        if (root.quickNote) root.quickNote.refresh()
        // Opened by its key, Search is ready to type: the cursor waits in
        // the field, and keys on screen stay up. Its button leaves the
        // field alone, so a tap raises no keys. The field takes the keys
        // once the window is shown; its ring is up from the first frame.
        root.searchEngaged = root.launcherController.openedToType()
        root.typingAwaitsWindow = root.searchEngaged
        // Typed in Spread before Search showed: the field starts with it,
        // the cursor after it.
        const typed = root.launcherController.takeTypedAhead()
        if (typed.length > 0) query.text = typed
        root.guestDrag = 0
        root.guestExiting = false
        root.guestDragged = false
        sheet.scale = 1
        firstRow.settle()
        root.beginOpening()
        root.openingPrepared = true
    }
    function setDrawerOpen(open, mode, keepSize) {
        // Files windows of their own stay as they are; Files opens here too.
        if (open) root.filesMode = mode === "files"
        if (open) root.showHelpers(false)
        if (open) root.showPeople(false)
        root.guestDrag = 0
        // Every drawer opens at Search's own size, a card in Spread; Expand
        // fills the screen. Moving between drawers and Notes keeps the size
        // chosen.
        const wasOpen = root.drawerOpen
        root.drawerOpen = open
        if (!keepSize && (!open || !wasOpen)) root.launcherController.setDrawerExpanded(false)
        if (!open) {
            root.sortMenuOpen = false
            root.renamingFolder = ""
        }
        root.applicationCatalog.filterText = open && !root.filesMode ? query.text : ""
        if (root.fileBrowser) root.fileBrowser.filter = root.filesMode ? query.text : ""
        root.searchResults.queryString = open ? "" : query.text
        drawerSettle.to = open ? 1 : 0
        drawerSettle.restart()
        if (open) {
            // On-screen keys already up stay up: the field keeps them.
            root.searchEngaged = root.keysUp
            if (root.keysUp) query.forceActiveFocus()
            else root.forceActiveFocus()
            if (!root.filesMode) {
                root.applicationCatalog.refreshUse()
                // An application installed a moment ago shows as Apps opens.
                root.applicationCatalog.checkInstalled()
            }
            // Request the shared presentation first; listing must not precede
            // the drawer handshake or run at launcher construction time.
            if (root.filesMode && root.fileBrowser) Qt.callLater(function() {
                if (root.drawerOpen && root.filesMode) root.fileBrowser.open()
            })
        }
    }

    onGuestDragChanged: {
        if (root.launcherController.guestMode && !root.guestExiting) {
            root.launcherController.updateGuestDrag(root.guestDrag)
        }
    }

    function runResult(index) {
        if (index < 0 || index >= resultList.count) {
            return false
        }
        const activation = root.launcherController.activateIfOpen(index)
        if (activation < 0) return false
        if (activation > 0) {
            root.closeFolders("")
            root.launcherController.finishLaunch()
            return true
        }
        const applicationName = String(
            root.searchResults.data(
                root.searchResults.index(index, 0), Qt.DisplayRole))
        const waitsForWindow =
            root.launcherController.beginGuestApplicationLaunch(index, false)
        if (waitsForWindow) {
            root.applicationLaunchPending = true
            root.launchingApplication = applicationName
            launchTimeout.restart()
        }
        if (root.searchResults.run(root.searchResults.index(index, 0))) {
            if (!waitsForWindow) {
                root.launcherController.finishLaunch()
            }
            return true
        }
        if (waitsForWindow) {
            launchTimeout.stop()
            root.launcherController.cancelGuestApplicationLaunch()
            root.applicationLaunchPending = false
            root.launchingApplication = ""
        }
        return false
    }

    // One of an application's own actions, such as a new private window: a
    // fresh start, never its open window brought forward.
    function runCatalogAction(index, action) {
        if (!root.applicationCatalog.runAction(index, action)) return false
        root.launcherController.finishLaunch()
        return true
    }

    // An application carried from its tile leaves Search as a drag, which
    // Shuffle's dock takes as a pin, or any other launcher as its own.
    function carryApplication(index) {
        applicationSheet.close()
        const at = sheet.mapToItem(null, 0, 0)
        root.launcherController.carryApplication(index, Qt.rect(at.x, at.y, sheet.width, sheet.height))
    }

    // A folder carried from its tile leaves Search as a drag of its
    // applications, which Shuffle's dock takes as a folder.
    function carryFolder(index) {
        folderSheet.close()
        const at = sheet.mapToItem(null, 0, 0)
        root.launcherController.carryFolder(index, Qt.rect(at.x, at.y, sheet.width, sheet.height))
    }

    // Apps' folders open and close in place, and the choice stays on the
    // folder's row. One is open at a time: opening another closes the
    // last, as does starting an application or opening Search again.
    function toggleFolder(index) {
        const folder = root.applicationCatalog.folderId(index)
        if (!folder) return
        const opening = !root.applicationCatalog.isOpen(index)
        if (opening) root.closeFolders(folder)
        root.applicationCatalog.setFolderOpen(folder, opening)
        root.openedFolders = opening ? [folder] : []
        const row = root.applicationCatalog.folderRow(folder)
        if (row >= 0) applicationGrid.currentIndex = row
    }
    // The folders opened since Search last opened.
    property var openedFolders: []
    // Closes every open folder but the one named, including any left open
    // before.
    function closeFolders(except) {
        const ids = root.openedFolders.slice()
        if (root.applicationCatalog && typeof root.applicationCatalog.folderList === "function") {
            for (const folder of root.applicationCatalog.folderList()) ids.push(folder.id)
        }
        for (const id of ids) {
            if (id !== except) root.applicationCatalog.setFolderOpen(id, false)
        }
        root.openedFolders = except ? [except] : []
    }
    // The folder whose name is being changed, on its own row.
    property string renamingFolder: ""
    function renameFolder(folder) {
        query.text = ""
        root.renamingFolder = folder
        const row = root.applicationCatalog.folderRow(folder)
        if (row >= 0) Qt.callLater(() => {
            if (applicationGrid.lineOf[row] !== undefined)
                applicationGrid.applicationLines.positionViewAtIndex(applicationGrid.lineOf[row], ListView.Contain)
        })
    }
    function goBack() {
        // Choosing for an application, there is nothing to go back to.
        if (root.picking) root.launcherController.cancelPick()
        else if (root.choosingFolder) root.cancelFolder()
        else {
            root.setDrawerOpen(false)
            if (root.modeOpen) root.closeMode()
            root.showHelpers(false)
            root.showPeople(false)
        }
    }

    // New folder in Apps: the applications tapped are chosen, and Make
    // folder gathers them, two or more, into a folder of their own, which
    // opens in place with its name ready to change.
    property bool choosingFolder: false
    property var folderPicks: []
    onDrawerOpenChanged: if (!root.drawerOpen) root.cancelFolder()
    onFilesModeChanged: if (root.filesMode) root.cancelFolder()
    function startFolder() {
        root.renamingFolder = ""
        root.sortMenuOpen = false
        root.folderPicks = []
        root.choosingFolder = true
    }
    function cancelFolder() {
        root.choosingFolder = false
        root.folderPicks = []
    }
    function pickForFolder(applicationId) {
        if (!applicationId) return
        const picks = root.folderPicks.slice()
        const at = picks.indexOf(applicationId)
        if (at >= 0) picks.splice(at, 1)
        else picks.push(applicationId)
        root.folderPicks = picks
    }
    function makeFolder() {
        const folder = root.applicationCatalog.makeFolder(root.folderPicks)
        root.cancelFolder()
        if (!folder) return
        root.renameFolder(folder)
    }

    // A folder's sheet: its look, Rename and Remove folder.
    function showFolderSheet(index, tile, point) {
        folderSheet.row = index
        folderSheet.folder = root.applicationCatalog.folderId(index)
        folderSheet.kind = root.applicationCatalog.item(index).folderKind || "plain"
        const at = tile.mapToItem(sheet, point.x, point.y)
        folderSheet.openNear(at.x, at.y)
    }

    // An application's sheet, opened from its tile at a point on it.
    function showApplicationSheet(index, tile, point) {
        root.applicationCatalog.prepareSoftware()
        applicationSheet.row = index
        applicationSheet.applicationId = root.applicationCatalog.applicationId(index)
        applicationSheet.actions = root.applicationCatalog.actions(index)
        applicationSheet.hidden = root.applicationCatalog.isHidden(index)
        applicationSheet.pinned = root.launcherController.dockPresent
            && root.launcherController.catalogPinned(index)
        applicationSheet.inFolder = root.applicationCatalog.folderOf(index)
        applicationSheet.folders = root.applicationCatalog.folderList()
            .filter(folder => folder.id !== applicationSheet.inFolder)
        const at = tile.mapToItem(sheet, point.x, point.y)
        applicationSheet.openNear(at.x, at.y)
    }

    // A found application's sheet, where it can be uninstalled; other
    // results have none.
    function showResultSheet(index, target, point) {
        root.applicationCatalog.prepareSoftware()
        const id = root.launcherController.resultApplicationId(index)
        if (id === "" || !root.applicationCatalog.canUninstallApplication(id)) return
        resultSheet.applicationId = id
        const at = target.mapToItem(sheet, point.x, point.y)
        resultSheet.openNear(at.x, at.y)
    }

    function runCatalogApplication(index, applicationName) {
        // Choosing for a new folder, a tap or Enter chooses instead.
        if (root.choosingFolder) {
            if (!root.applicationCatalog.isFolder(index))
                root.pickForFolder(root.applicationCatalog.applicationId(index))
            return true
        }
        if (root.applicationCatalog.isFolder(index)) {
            root.toggleFolder(index)
            return true
        }
        const activation = root.launcherController.activateCatalogIfOpen(index)
        if (activation < 0) return false
        if (activation > 0) {
            root.closeFolders("")
            root.launcherController.finishLaunch()
            return true
        }
        const waitsForWindow =
            root.launcherController.beginGuestApplicationLaunch(index, true)
        if (waitsForWindow) {
            root.applicationLaunchPending = true
            root.launchingApplication = applicationName
            launchTimeout.restart()
        }
        if (root.applicationCatalog.launch(index)) {
            root.closeFolders("")
            if (!waitsForWindow) {
                root.launcherController.finishLaunch()
            }
            return true
        }
        if (waitsForWindow) {
            launchTimeout.stop()
            root.launcherController.cancelGuestApplicationLaunch()
            root.applicationLaunchPending = false
            root.launchingApplication = ""
        }
        return false
    }

    // Expand, in the corner of each drawer and mode: Search fills the screen,
    // and again comes back to its size.
    function toggleExpanded() {
        root.launcherController.setDrawerExpanded(!root.launcherController.drawerExpanded, true)
    }
    // Pop out, in Files: Files moves into a window of its own with its tabs
    // and folder as they are, and Search closes. In Spread the window takes
    // Search's card, as an application started from Search does.
    function popOutFiles() {
        if (!root.drawerOpen || !root.filesMode || root.filesHandoff || !root.filesWindowOffered) return
        root.filesHandoff = root.launcherController.guestMode
            && root.launcherController.beginGuestFilesLaunch()
        if (!root.launcherController.popOutFilesWindow()) {
            if (root.filesHandoff) root.launcherController.cancelGuestApplicationLaunch()
            root.filesHandoff = false
            return
        }
        if (root.filesHandoff) filesHandoffTimeout.restart()
        else root.launcherController.close()
    }

    // Pop out, in Apps, Ask and People: that mode in a window of its own,
    // with what was typed, and Search closes. In Spread the window takes
    // Search's card, as Files' does.
    readonly property string popOutMode: root.drawerOpen && !root.filesMode && !root.picking ? "apps"
        : root.helpersShown && !root.drawerOpen ? "helpers"
        : root.peopleShown && !root.drawerOpen ? "people" : ""
    function popOutApps() { root.popOutWindow("apps") }
    function popOutWindow(mode) {
        if (mode === "" || mode !== root.popOutMode || root.filesHandoff) return
        const typed = query.text
        if (mode === "apps") root.applicationCatalog.filterText = typed
        root.launcherController.typedForWindow = typed
        root.filesHandoff = root.launcherController.guestMode
            && root.launcherController.beginGuestWindowLaunch(mode)
        if (!root.launcherController.popOutModeWindow(mode)) {
            if (root.filesHandoff) root.launcherController.cancelGuestApplicationLaunch()
            root.filesHandoff = false
            return
        }
        if (root.filesHandoff) filesHandoffTimeout.restart()
        else root.launcherController.close()
    }

    // A mode opens in Search's window with the drawer's motion and the
    // window keeps its size: Notes turns the field into the board's find
    // field, or into the page of the note Start begins or resumes.
    function openMode(name, view) {
        const client = name === "notes" ? root.quickNote : null
        if (!client || !client.available || root.modeGrowing) return false
        root.showHelpers(false)
        root.showPeople(false)
        if (view === "page") client.start()
        root.modeShown = name
        root.keysHandOver = root.keysUp && query.activeFocus
        root.modeOpen = true
        root.sortMenuOpen = false
        modeSettle.to = 1
        modeSettle.restart()
        root.showNotesView(view)
        return true
    }
    // The board; "page", the quick note Start resumes; "new", a new quick
    // note; "note:" and an id, that note. The last two open alone, as the
    // panel's dot and pinned note ask, with no Back to the board.
    function showNotesView(view) {
        if (view === "new") notesPane.startNote("", true)
        else if (view && view.startsWith("note:")) notesPane.openNote(view.slice(5), true)
        else notesPane.enter(view === "page" ? "page" : "board")
    }
    // Notes opens on the board, or on the view showNotesView names. An older
    // notes application without the interface gets its own card, and Search
    // closes.
    function openNotes(view) {
        if (root.openMode("notes", view)) return true
        if (!root.notesDoor || !root.notesDoor.open()) return false
        root.launcherController.finishLaunch()
        return true
    }
    // Notes asked for from outside Search, as the dot's slide asks: it opens,
    // or Search closes when it is the mode already open. Search may have only
    // just opened, before Notes has answered whether it is there; the mode
    // then waits for the answer, and falls back to its own sheet if
    // Gooseberry's interface never answers.
    function openModeDirectly(name, view) {
        modeWait.stop()
        root.modeAwaited = ""
        if (root.modeOpen && root.modeShown === name) {
            // A note asked for while Notes is open is shown there.
            if (view) root.showNotesView(view)
            else root.launcherController.close()
            return
        }
        if (root.drawerOpen) root.setDrawerOpen(false)
        if (root.modeOpen) return
        if (name !== "notes" || !root.notesDoor) return
        const client = root.quickNote
        if (client && client.available) {
            root.openNotes(view)
            return
        }
        root.modeAwaitedView = view || ""
        root.modeAwaited = name
        modeWait.restart()
    }
    function settleAwaitedMode(late) {
        const name = root.modeAwaited
        if (!name) return
        const client = root.quickNote
        if (!late && !(client && client.available)) return
        modeWait.stop()
        root.modeAwaited = ""
        root.openNotes(root.modeAwaitedView)
    }
    property string modeAwaited: ""
    property string modeAwaitedView: ""
    Timer {
        id: modeWait
        interval: 1500
        onTriggered: root.settleAwaitedMode(true)
    }
    Connections {
        target: root.modeAwaited === "notes" ? root.quickNote : null
        ignoreUnknownSignals: true
        function onAvailableChanged() { root.settleAwaitedMode(false) }
    }
    // Notes opened with the on-screen keys up: the search field keeps the
    // cursor, and so the keys, until Find a note can take it from it, rather
    // than letting it fall to the window on the way.
    property bool keysHandOver: false
    function closeMode(keepSize) {
        if (!root.modeOpen || root.modeGrowing) return
        root.keysHandOver = false
        if (root.modeShown === "notes") root.quickNote.flush()
        root.modeOpen = false
        // Search goes back to the size it had before Expand, unless a drawer
        // takes the mode's place.
        if (!keepSize && root.launcherController.drawerExpanded) root.launcherController.setDrawerExpanded(false)
        modeSettle.to = 0
        modeSettle.restart()
        // Keys up stay up, the field taking them back from Find a note.
        if (root.keysUp) query.forceActiveFocus()
        else root.forceActiveFocus()
    }
    function closeNotes() { root.closeMode() }
    // Pop out grows the window as Apps does, and the application's own window
    // takes its place: in Spread through Kadunce's launch, over an Active card
    // once it has drawn, since Kadunce puts it in the card's place.
    function growMode() {
        if (!root.modeOpen || root.modeGrowing) return
        root.modeExpandedBefore = root.launcherController.drawerExpanded
        root.modeGrowing = true
        root.modeToken = Math.random().toString(36).slice(2) + Date.now().toString(36)
        root.launcherController.setDrawerExpanded(true)
        root.modeHandoff = root.launcherController.guestMode
            && root.launcherController.beginGuestNotesLaunch()
        const opened = root.quickNote.openBoard(root.modeToken)
        if (!opened) {
            root.stopGrowingMode()
            return
        }
        modeTimeout.restart()
    }
    function growNotes() { root.growMode() }
    function stopGrowingMode() {
        modeTimeout.stop()
        if (root.modeHandoff) root.launcherController.cancelGuestApplicationLaunch()
        root.modeHandoff = false
        root.modeGrowing = false
        root.modeToken = ""
        root.launcherController.setDrawerExpanded(root.modeExpandedBefore, true)
    }
    function modeWindowShown(requestToken) {
        if (!root.modeGrowing || root.modeHandoff || requestToken !== root.modeToken) return
        modeTimeout.stop()
        modeExit.restart()
    }

    // Something used lately opens: an application, or a file in its usual one,
    // awaited as a card as any launch from Search is.
    function runRecent(index, name) {
        if (!root.recentUse || index < 0 || index >= root.recentUse.count) return false
        // An application already open comes forward rather than starting again.
        const activation = root.launcherController.activateRecentIfOpen(index)
        if (activation < 0) return false
        if (activation > 0) {
            root.launcherController.finishLaunch()
            return true
        }
        const waitsForWindow = root.launcherController.beginGuestRecentLaunch(index)
        if (waitsForWindow) {
            root.applicationLaunchPending = true
            root.launchingApplication = name
            launchTimeout.restart()
        }
        if (root.recentUse.open(index)) {
            if (!waitsForWindow) root.launcherController.finishLaunch()
            return true
        }
        if (waitsForWindow) {
            launchTimeout.stop()
            root.launcherController.cancelGuestApplicationLaunch()
            root.applicationLaunchPending = false
            root.launchingApplication = ""
        }
        return false
    }

    // A saved site opened in the web browser, its sites together as a
    // group, or the browser's page of every saved site; Search then goes.
    function savedOpened(opened) {
        if (opened && root.launcherController) root.launcherController.finishLaunch()
        return opened
    }
    function runSaved(url) {
        return savedOpened(!!root.savedSites && root.savedSites.open(url))
    }
    function runSavedGroup(title, urls) {
        return savedOpened(!!root.savedSites && root.savedSites.openGroup(title, urls))
    }
    function runAllSaved() {
        return savedOpened(!!root.savedSites && root.savedSites.openAllSites())
    }

    function movePerson(direction) { peoplePane.move(direction) }
    function submit() {
        if (root.peopleShown) {
            peoplePane.submit()
            return
        }
        if (root.helpersShown && !root.drawerOpen && query.text.trim().length === 0) {
            if (root.helpers.length > 0) root.openHelper(root.helpers[0].id)
            return
        }
        if (root.quickActionLeads) {
            // Enter on a switch already set, or with nothing to change,
            // is done with Search.
            if (root.quickActionDone !== null || root.quickActionMoot) root.launcherController.close()
            else root.runQuickAction()
            return
        }
        if (root.drawerOpen && root.filesMode) {
            // With nothing chosen, Enter searches inside the folder as its
            // pill does; otherwise it opens what is chosen.
            if (!root.fileBrowser) return
            if (root.fileBrowser.searchOffered && root.fileBrowser.selectedPaths.length === 0)
                root.fileBrowser.searchInside(root.fileBrowser.filter)
            else
                root.fileBrowser.openSelected()
            return
        }
        // Codex only: Enter sends the question on the card to Codex, and
        // asks a question not yet sent first, so the card shows it.
        if (!root.drawerOpen && root.askShown && root.askClient.codexOnly && query.text.trim().length > 0
                && root.askClient.state !== "needsModel") {
            if (root.askClient.state === "codexOnly" && root.askClient.question === query.text.trim().replace(/\s+/g, " ")) {
                if (root.askClient.askCodex()) root.launcherController.finishLaunch()
            } else {
                root.askClient.askNow()
            }
            return
        }
        if (!root.drawerOpen && root.selectedChildKey !== "") {
            root.openChildSettings()
        } else if (!root.drawerOpen && root.searchResults.querying) {
            pendingLaunch = true
        } else if (root.drawerOpen && applicationGrid.choices.length > 0) {
            const row = applicationGrid.currentIndex >= 0 ? applicationGrid.currentIndex : applicationGrid.choices[0]
            runCatalogApplication(row,
                root.applicationCatalog.applicationName(row))
        } else if (root.searchResults.selectionPinned()) {
            // A vanished destination must not silently turn Enter into a
            // different app launch (or a web search).
            runResult(root.searchResults.selectedRow())
        } else if (resultList.count > 0 && !root.drawerOpen && !root.helpersShown
                   && resultList.currentIndex <= 0 && query.text.trim().length > 0
                   && typeof root.searchResults.onlyFoundInside === "function"
                   && root.searchResults.onlyFoundInside()) {
            // Only documents with the words somewhere inside: what was typed
            // names nothing here, so Enter is the web line's.
            root.searchTheWeb(true)
        } else if (resultList.count > 0) {
            runResult(Math.max(0, resultList.currentIndex))
        } else if (root.searchResults.querying) {
            pendingLaunch = true
        } else if (root.askShown && query.text.trim().length > 0) {
            // Nothing listed yet: the question goes to Ask without waiting.
            root.askClient.askNow()
        } else if (!root.drawerOpen && !root.helpersShown && query.text.trim().length > 0) {
            root.searchTheWeb(false)
        }
    }

    // The typed words on the web: on Enter only with nothing found here, or
    // only documents found by the words inside them; chosen from the line
    // after the results, whatever was found.
    function searchTheWeb(chosen) {
        const waiting = root.launcherController.beginGuestWebLaunch()
        if (waiting) {
            root.applicationLaunchPending = true
            root.launchingApplication = words.i18n("Web search")
            launchTimeout.restart()
        }
        if (!root.launcherController.searchWeb(query.text, chosen) && waiting) {
            root.launcherController.cancelGuestApplicationLaunch()
            launchTimeout.stop()
            root.applicationLaunchPending = false
        }
    }

    Connections {
        target: root.fileBrowser
        ignoreUnknownSignals: true
        function onFolderCreated() { query.text="" }
        function onFilterCleared() { query.text="" }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            if (root.sortMenuOpen) {
                root.sortMenuOpen = false
                event.accepted = true
                return
            }
            if (root.choosingFolder) {
                root.cancelFolder()
                event.accepted = true
                return
            }
            // Opened straight by its key, there is no first screen to step
            // back to: Search closes, and the next Meta opens it again.
            if (root.openedStraight !== "" && root.destination === root.openedStraight) {
                root.launcherController.close()
                event.accepted = true
                return
            }
            if (root.modeOpen) {
                root.closeMode()
                event.accepted = true
                return
            }
            if (root.drawerProgress > 0.01) {
                root.setDrawerOpen(false)
                event.accepted = true
                return
            }
            if (root.helpersShown) {
                query.text = ""
                root.showHelpers(false)
                event.accepted = true
                return
            }
            // A person's page steps back to the people, and they to the
            // first screen.
            if (root.peopleShown) {
                if (!peoplePane.back()) {
                    query.text = ""
                    root.showPeople(false)
                }
                event.accepted = true
                return
            }
            root.launcherController.close()
            event.accepted = true
            return
        }
        // Apps with nothing typed: the arrow keys choose an
        // application, as they do once something is typed, and Enter opens it.
        if (root.drawerOpen && !root.filesMode && !query.activeFocus && applicationGrid.choices.length > 0) {
            const steps = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }
            const move = steps[event.key]
            if (move && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                applicationGrid.step(move[0], move[1])
                event.accepted = true
                return
            }
            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && applicationGrid.keyChosen) {
                root.submit()
                event.accepted = true
                return
            }
        }
        // Tab moves between the controls; anything else typed goes into
        // search.
        if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter
                && event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backtab
                && !query.activeFocus && !root.modeOpen && event.text.length > 0
                && event.text.charCodeAt(0) >= 32 && event.text !== "\x7f"
                && !(event.modifiers & (Qt.ControlModifier
                    | Qt.AltModifier | Qt.MetaModifier))) {
            root.searchEngaged = true
            query.forceActiveFocus()
            query.insert(query.cursorPosition, event.text)
            event.accepted = true
        }
    }

    Connections {
        target: root.launcherController
        function onGuestBridgeLost() {
            launchTimeout.stop()
            launchReadyExit.stop()
            guestExit.stop()
            root.applicationLaunchPending = false
            root.launchingApplication = ""
            root.guestExiting = false
            root.guestDrag = 0
            sheet.opacity = 1
            sheet.scale = 1
            query.forceActiveFocus()
        }
        // Before the window shows: the first screen is set out, so the
        // window's first frame is already it.
        function onAboutToOpen() { root.prepareOpening() }
        // Once the window is shown, it takes the keys.
        function onOpened() {
            if (!root.openingPrepared) root.prepareOpening()
            root.openingPrepared = false
            root.forceActiveFocus()
            if (root.searchEngaged) query.forceActiveFocus()
            root.typingAwaitsWindow = root.searchEngaged && !(root.Window.window && root.Window.window.active)
        }
        function onFilesRequested() { root.setDrawerOpen(true, "files") }
        // Typed in Spread while Search was already shown, before it had the
        // keys: it goes in where the cursor is, in the order typed.
        function onTypedAhead(text) {
            if (query.selectedText.length > 0) query.remove(query.selectionStart, query.selectionEnd)
            query.insert(query.cursorPosition, text)
            root.searchEngaged = true
            query.forceActiveFocus()
        }
        // Meta+G, Meta+E or the dot's slide: that drawer opens filling the
        // screen, a single step to the whole view, or the launcher closes when
        // it is the one already open. Pills inside Search open at its size.
        // Another drawer or mode already open gives way, so the slide moves
        // straight from one to the next and Back leads to search.
        function onDrawerRequested(mode) {
            // The panel's dot asks for "note", a new quick note, and its
            // pinned note for "note:" and the note's id. Each opens at
            // Search's size.
            if (mode === "note" || mode.startsWith("note:")) {
                if (root.modeOpen && root.modeShown !== "notes") root.closeMode()
                root.openModeDirectly("notes", mode === "note" ? "new" : mode)
                root.openedStraight = "notes"
                return
            }
            // Back from a note handed to the notes application's card: Notes
            // again, at the size it had when the note left.
            if (mode === "notes-back") {
                // From a note a quick action made: the first screen, with
                // the words that made it.
                if (root.quickActionWords !== "") {
                    const typed = root.quickActionWords
                    root.quickActionWords = ""
                    if (root.modeOpen) root.closeMode()
                    root.searchEngaged = true
                    query.forceActiveFocus()
                    query.text = typed
                    return
                }
                if (root.modeOpen && root.modeShown !== "notes") root.closeMode()
                root.openModeDirectly("notes")
                if (root.notesLeftExpanded) root.launcherController.setDrawerExpanded(true, true)
                return
            }
            // The Helpers, from the dot's slide: Search's first screen with
            // only the Helpers on it, at Search's size.
            if (mode === "helpers") {
                if (root.helpersShown) {
                    root.launcherController.close()
                    return
                }
                if (root.drawerOpen) root.setDrawerOpen(false)
                if (root.modeOpen) root.closeMode()
                if (root.helpers.length > 0) {
                    root.showHelpers(true)
                } else {
                    root.helpersAwaited = true
                    helpersWait.restart()
                }
                root.openedStraight = "helpers"
                return
            }
            if (root.modeOpen && root.modeShown !== mode) root.closeMode()
            if (mode === "notes") {
                const shown = root.modeOpen && root.modeShown === mode
                root.openModeDirectly(mode)
                const coming = (root.modeOpen && root.modeShown === mode) || root.modeAwaited === mode
                if (!shown && coming) root.launcherController.setDrawerExpanded(true, true)
                if (coming) root.openedStraight = "notes"
                return
            }
            const files = mode === "files"
            if (files && !root.fileBrowser) return
            // An application asks for a file: Files at Search's own size,
            // whatever was open.
            if (files && root.picking) {
                if (root.modeOpen) root.closeMode()
                if (!root.drawerOpen || !root.filesMode) root.setDrawerOpen(true, "files")
                root.launcherController.setDrawerExpanded(false)
                root.openedStraight = "files"
                return
            }
            if (root.drawerOpen && root.filesMode === files) root.launcherController.close()
            else {
                root.setDrawerOpen(true, files ? "files" : "apps")
                root.launcherController.setDrawerExpanded(true, true)
                root.openedStraight = files ? "files" : "apps"
            }
        }
        function onGuestLaunchReady() {
            if (root.filesHandoff) {
                filesHandoffTimeout.stop()
                root.filesHandoff = false
                root.guestExiting = true
                launchReadyExit.restart()
                return
            }
            if (root.modeHandoff) {
                modeTimeout.stop()
                root.modeHandoff = false
                root.guestExiting = true
                launchReadyExit.restart()
                return
            }
            if (!root.applicationLaunchPending) {
                return
            }
            launchTimeout.stop()
            root.guestExiting = true
            launchReadyExit.restart()
        }
        function onGuestLaunchElsewhere() {
            if (!root.applicationLaunchPending) return
            launchTimeout.stop()
            root.applicationLaunchPending = false
            root.launchingApplication = ""
            root.launcherController.close()
        }
        function onGuestNavigationReady(slot) {
            if (root.guestExiting) {
                return
            }
            root.guestExiting = true
            root.guestDragged = true
            guestExit.to = slot < 0
                ? sheet.width * 1.25 : -sheet.width * 1.25
            guestExit.restart()
        }
    }

    Connections {
        target: root.searchResults
        function onQueryingChanged() {
            if (!root.searchResults.querying && root.pendingLaunch) {
                root.pendingLaunch = false
                root.submit()
            }
        }
    }

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: "transparent"
        visible: !root.launcherController.guestMode

        TapHandler {
            onTapped: event => {
                const point = sheet.mapFromItem(backdrop, event.position.x, event.position.y)
                if (!sheet.contains(point)) root.launcherController.close()
            }
        }
    }

    Rectangle {
        id: sheet
        objectName: "launcher-sheet"
        // Resting, the sheet is as tall as what its first screen shows: the
        // field alone, one section of what was used lately, or both, as far
        // as the screen allows. Typing, Apps, Files and Notes give it its
        // working height, its largest size, whatever the first screen shows;
        // Ask and People keep the height of what they hold, up to it. It
        // always rests where its working height is centred, so the field
        // stays where it is as the sheet grows downward.
        readonly property real restingHeight: Math.min(root.launcherController.availableArea.height - 40,
            2 * root.contentInset + root.modeRowReach + root.fieldHeight
                + (root.helpersShown ? helpersRow.gap + helpersRow.naturalHeight
                    : firstRow.sections > 0 ? firstRow.gap + firstRow.naturalHeight : 0))
        // Working: typing, Apps, Files and Notes, one size whatever the
        // first screen shows, Search's largest, so its tabs never borrow the
        // resting size. Ask keeps the height of what it holds, up to it.
        readonly property real fullHeight: Math.max(restingHeight,
            Math.min(root.launcherController.availableArea.height - 40, universalHeight))
        readonly property real sectionsMedium: Math.min(universalHeight,
            Math.max(416, mediumChrome + firstRow.wholeReach(416 - mediumChrome)))
        readonly property bool resting: query.text.length === 0 && !root.drawerOpen && root.modeShown === ""
            && !root.peopleShown
        // Floating, Search rests as tall as the sections under the field
        // need, up to its largest size: the field alone 148, Recent apps 328,
        // Recent files 524, both 704, its largest. Sections that need more
        // than that rest at Medium or at the largest size, as Settings says,
        // and scroll inside.
        readonly property real sectionsHeight: 2 * root.contentInset + root.modeRowReach + root.fieldHeight
            + (firstRow.sections > 0 ? firstRow.gap + firstRow.naturalHeight : 0)
        readonly property bool sectionsOver: sectionsHeight > universalHeight + 0.5
        // Medium: in Spread the middle card's own height, which Search meets
        // top and bottom, with the sections scrolling inside; floating, 416,
        // where the sections need more than the largest size and Settings
        // keeps Search compact. The Helpers rest at Medium too, all of them
        // shown where it has room, and end under the last row of them; the
        // field alone keeps the height of what it holds. Only a screen too
        // small for it trims it.
        readonly property bool medium: resting && !small
            && !(root.helpersShown && helpersRow.expanded && !helpersRow.allShown)
            && (root.helpersShown || root.launcherController.guestSizesItself
                || (sectionsOver && root.whenFull !== "tall"))
        readonly property real mediumHeight: root.launcherController.guestSizesItself
            && root.launcherController.guestCardHeight > 0
            ? root.launcherController.guestCardHeight
            : Math.min(root.helpersShown ? helpersMedium : sectionsMedium,
                root.launcherController.availableArea.height - 40)
        // People keeps the height of what it shows, up to the working size.
        readonly property real peopleHeight: Math.min(fullHeight, Math.max(fieldOnlyHeight,
            2 * root.contentInset + root.modeRowReach + root.fieldHeight + 16 + peoplePane.naturalHeight))
        readonly property real helpersMedium: Math.min(universalHeight, 2 * root.contentInset + root.modeRowReach
            + root.fieldHeight + helpersRow.gap + helpersRow.naturalHeight)
        // Floating, what stands above the sections; Medium grows past 416 to
        // end under the last section it starts, never cutting one through.
        readonly property real mediumChrome: 2 * root.contentInset + root.modeRowReach + root.fieldHeight + firstRow.gap
        // Working, it is its full height, and in Spread never shorter than the
        // card it meets at Medium: on a large display that card is taller.
        readonly property real ownHeight: medium ? mediumHeight
            : resting ? (sectionsOver ? Math.min(restingHeight, universalHeight) : restingHeight)
            : root.peopleShown && !root.launcherController.guestSizesItself ? peopleHeight
            : root.launcherController.guestSizesItself ? Math.max(fullHeight, mediumHeight) : fullHeight
        readonly property real restHeight: root.launcherController.guestSizesItself
            ? ownHeight
            : root.launcherController.guestMode
            ? root.launcherController.guestHeight
            : root.launcherController.drawerExpanded
                ? Math.max(1, root.launcherController.availableArea.height - 20)
                : ownHeight
        // Floating, Search is one size on every display, as tall as both
        // sections and as wide as eight applications want, never scaled up
        // with a large display; only a smaller screen trims it.
        readonly property real universalWidth: 840
        readonly property real universalHeight: 2 * root.contentInset + 56 + root.fieldHeight
            + firstRow.gap + firstRow.headHeight + firstRow.appHeight
            + firstRow.gap + firstRow.headHeight + 2 * firstRow.cardHeight + firstRow.cardGap
        readonly property bool small: resting && firstRow.sections === 0 && !root.helpersShown
        // The line the sheet keeps above while the keys are up: as far from
        // them as its own content is from its edges, 24, eased in with them.
        readonly property real keysLine: root.height - root.keysReach
            - Math.min(root.contentInset - 10, root.keysReach)
        // The same line where the keys are going, not where they are in their
        // motion: whole sections are chosen once, for where the keys settle.
        readonly property real keysReachTo: root.keysUp ? root.height - root.keysRect.y + 10 : 0
        readonly property real keysLineTo: root.height - keysReachTo
            - Math.min(root.contentInset - 10, keysReachTo)
        readonly property real yTo: root.launcherController.guestMode ? highest
            : Math.max(highest, Math.min(home, keysLineTo - holdHeight))
        readonly property real highest: root.launcherController.guestMode
            ? root.launcherController.guestY
            : root.launcherController.availableArea.y
                + Math.min(10, Math.round((root.launcherController.availableArea.height - restHeight) / 2))
        // Floating, Search has one place, worked out as if the keys were
        // down: they never move it. Its height then, and the height it is
        // placed by, its working height unless the field rests alone, so
        // typing moves no edge but the lower one.
        readonly property real freeHeight: Math.max(Math.min(restHeight, 160),
            Math.min(restHeight, root.height - highest))
        readonly property real placeHeight: Math.max(freeHeight, Math.max(Math.min(fullHeight, 160), Math.min(fullHeight, root.height - highest)))
        // Where its place height is centred in the room, never so low that
        // its height then would come within 10 of the room's bottom.
        readonly property real centredTop: Math.max(0,
            Math.min(Math.round((root.launcherController.availableArea.height - placeHeight) / 2),
                     root.launcherController.availableArea.height - freeHeight - 10))
        readonly property real home: overParent ? parentTop
            : root.launcherController.availableArea.y
            + (root.launcherController.drawerExpanded ? 10 : Math.max(centredTop, clearTop))
        // Over the window that asked, its place height is centred on that
        // window, never so low that its height would come within 10 of the
        // room's bottom.
        readonly property real parentTop: Math.max(root.launcherController.availableArea.y + 10,
            Math.min(Math.round(pickParent.y + (pickParent.height - placeHeight) / 2),
                     root.launcherController.availableArea.y + root.launcherController.availableArea.height - freeHeight - 10))
        // The resting clearance, never so low that less than the modes, the
        // field and a little under them would show above the bottom of the room.
        readonly property real clearTop: Math.min(root.restingClear,
            root.launcherController.availableArea.height - 10 - Math.min(freeHeight, 160))
        // Floating, what is below its place down to its lowest line: as far
        // above the screen's bottom as its top is below the screen's top, so
        // the space above and below it match, and never within 10 of the
        // bottom of the room. Resting, a mode or typing all end there, and
        // what does not fit scrolls inside. Expand fills the room.
        readonly property real roomBelow: (root.launcherController.drawerExpanded
                ? root.launcherController.availableArea.y + root.launcherController.availableArea.height - 10
                : Math.min(root.launcherController.availableArea.y
                               + root.launcherController.availableArea.height - 10,
                           root.height - y))
            - y
        // With the keys up, what is under the field shows in whole sections
        // only: the room above the keys ends under the last section it holds
        // whole, or under the field where it holds none, so a heading never
        // shows without what it heads. Typing, a mode or a drawer keep their
        // own scrolling.
        readonly property bool wholeSections: root.keysUp && resting && firstRow.sections > 0
            && !root.helpersShown && !root.peopleShown
        readonly property real fieldOnlyHeight: 2 * root.contentInset + root.modeRowReach + root.fieldHeight
        readonly property real sectionsChrome: fieldOnlyHeight + firstRow.gap
        function whole(h, room) {
            const above = room
            if (!wholeSections || above >= ownHeight - 0.5) return h
            const reach = firstRow.fitReach(above - sectionsChrome)
            return reach > 0 ? sectionsChrome + reach : Math.min(h, fieldOnlyHeight)
        }
        // With the keys up, it keeps its place and its lower edge stops
        // above them. Only keys that would leave less than the modes, the
        // field and a little under it lift it, by no more than that, as they
        // rise; with sections under the field, by as much as the first of
        // them needs to show whole.
        readonly property real holdHeight: Math.min(freeHeight,
            wholeSections ? Math.max(160, sectionsChrome + firstRow.firstReach)
                : root.drawerOpen || root.modeShown !== "" ? modeHoldHeight : 160)
        // With a mode open, enough for its own row under the field and a row
        // of what it holds: Files, its folder row and one whole row of tiles
        // at the size chosen.
        readonly property real modeHoldHeight: root.drawerOpen && root.filesMode
            ? Math.max(340, 2 * root.contentInset + root.modeRowReach + root.fieldHeight
                + drawerHandle.sectionGap + 54 + (filesLoader.item ? filesLoader.item.tile.height : 132))
            : 340
        // Choosing a file for an application, it stands centred over the
        // window that asked, as far as the room allows.
        readonly property rect pickParent: root.picking && root.launcherController.pickParent
            ? root.launcherController.pickParent : Qt.rect(0, 0, 0, 0)
        readonly property bool overParent: !root.launcherController.guestMode
            && !root.launcherController.drawerExpanded && pickParent.width > 0 && pickParent.height > 0
        x: root.launcherController.guestMode
            ? root.launcherController.guestX
            : overParent
            ? Math.max(root.launcherController.availableArea.x + 20,
                       Math.min(root.launcherController.availableArea.x + root.launcherController.availableArea.width - 20 - width,
                                pickParent.x + (pickParent.width - width) / 2))
            : root.launcherController.availableArea.x
                + (root.launcherController.availableArea.width - width) / 2
        // A guest stays in the room Kadunce gave it and shortens to fit. Sizing
        // itself, it is centred where it stands and never lifts for the keys.
        y: root.launcherController.guestSizesItself
            ? root.launcherController.guestY
            : root.launcherController.guestMode
            ? Math.max(highest, Math.min(keysLine - height, root.launcherController.guestY))
            : Math.max(highest, Math.min(home, keysLine - holdHeight))
        // The size it is going to, which what it holds is laid out at.
        readonly property real ownWidth: Math.min(universalWidth,
            root.launcherController.availableArea.width - 40)
        readonly property real targetWidth: root.launcherController.guestSizesItself
            ? ownWidth
            : root.launcherController.guestMode
            ? root.launcherController.guestWidth
            : root.launcherController.drawerExpanded
                ? Math.max(1, root.launcherController.availableArea.width - 20)
                : Math.min(universalWidth, root.launcherController.availableArea.width - 40)
        readonly property real targetHeight: root.launcherController.guestSizesItself
            ? whole(Math.max(Math.min(restHeight, 120), Math.min(restHeight, keysLine - y)), keysLineTo - y)
            : root.launcherController.guestMode
            ? whole(Math.max(Math.min(restHeight, 160), Math.min(restHeight, keysLine - highest)), keysLineTo - highest)
            : whole(Math.min(freeHeight, roomBelow, Math.max(holdHeight, keysLine - y)), keysLineTo - yTo)
        width: targetWidth
        height: targetHeight
        // Sizing itself in Spread, Search says its size: Kadunce stands the
        // cards beside it one gutter beyond its edges.
        readonly property size ownSize: Qt.size(Math.round(ownWidth), Math.round(restHeight))
        // Said once the size has settled, never inside working it out, so
        // what Search is told back cannot loop into the size it is working out.
        function sayOwnSize() {
            if (root.launcherController.guestSizesItself)
                root.launcherController.sizeGuest(sheet.ownSize.width, sheet.ownSize.height)
        }
        onOwnSizeChanged: Qt.callLater(sheet.sayOwnSize)
        Connections {
            target: root.launcherController
            function onGuestChanged() { Qt.callLater(sheet.sayOwnSize) }
        }
        Behavior on x { enabled: root.launcherController.guestMode; NumberAnimation { duration: root.ms(220); easing.type: Easing.OutCubic } }
        // Placed by its working height, so it grows downward with no motion
        // of its own; the keys never move it.
        Behavior on y { enabled: root.launcherController.guestMode; NumberAnimation { duration: root.ms(220); easing.type: Easing.OutCubic } }
        Behavior on width { enabled: root.sheetSettled; NumberAnimation { id: sheetWiden; duration: root.ms(220); easing.type: Easing.OutCubic } }
        // The keys' own easing already moves the sheet; chasing it would lag.
        // With the keys moving, the edge follows them frame by frame; showing
        // whole sections, it goes to its one size in a single motion timed
        // with theirs.
        Behavior on height { enabled: root.sheetSettled && (!keysMotion.running || sheet.wholeSections); NumberAnimation { id: sheetResize; duration: root.ms(220); easing.type: Easing.OutCubic } }
        // Floating, it is a note that closes; in Spread, a card's paper.
        radius: root.launcherController.guestMode ? root.paperRadius : root.noteRadius
        color: root.surfaceColor
        border.width: 1
        border.color: root.surfaceOutline
        clip: true
        transform: Translate { x: root.guestDrag; y: root.openingRise }

        DragHandler {
            id: guestDragHandler
            enabled: root.launcherController.guestMode
                && !root.drawerOpen
                && !root.guestExiting
                && !root.applicationLaunchPending
            target: null
            xAxis.enabled: true
            yAxis.enabled: false
            acceptedDevices: PointerDevice.Mouse
                | PointerDevice.TouchPad
                | PointerDevice.TouchScreen

            onTranslationChanged: {
                if (active) {
                    root.guestDrag = translation.x
                    if (Math.abs(translation.x) > 8) {
                        root.guestDragged = true
                    }
                }
            }
            onActiveChanged: {
                if (active || !root.launcherController.guestMode) {
                    return
                }
                const projected = translation.x + Math.max(-140,
                    Math.min(140, centroid.velocity.x * 0.09))
                if (root.launcherController.finishGuestDrag(projected)) {
                    root.guestExiting = true
                    guestExit.to = projected < 0
                        ? -sheet.width * 1.25 : sheet.width * 1.25
                    guestExit.restart()
                } else {
                    guestReturn.restart()
                }
            }
        }

        TapHandler {
            onTapped: event => event.accepted = true
        }

        // What the sheet holds is laid out once, at the size the sheet is
        // going to, and the sheet's edge moves over it: growing uncovers it,
        // shrinking closes in on it. Nothing inside lays itself out again on
        // each frame of the motion, so Expand moves as evenly as opening.
        Item {
            id: content
            objectName: "launcher-content"
            x: root.contentInset
            y: root.contentInset + root.modeRowReach
            width: Math.max(0, sheet.targetWidth - 2 * root.contentInset)
            height: Math.max(0, sheet.targetHeight - 2 * root.contentInset - root.modeRowReach)

            SearchField {
                id: searchField
                launcher: root
                tone: tone
                words: words
                applicationGrid: applicationGrid
                filesLoader: filesLoader
                firstRow: firstRow
                resultList: root.resultList
            }

            ModeRow {
                id: modeRow
                launcher: root
                tone: tone
                words: words
                drawerSettle: drawerSettle
            }

            RecentRow {
                id: firstRow
                launcher: root
                tone: tone
                words: words
                modeRow: modeRow
                searchField: searchField
                sheet: sheet
            }

            HelpersRow {
                id: helpersRow
                launcher: root
                // Expanded, the same rows as floating, centred in the room.
                maxRowWidth: sheet.universalWidth - 2 * root.contentInset
                // Under the field: what is left of Search's largest size, or
                // of the card's height in Spread.
                roomHeight: (root.launcherController.guestSizesItself && root.launcherController.guestCardHeight > 0
                        ? root.launcherController.guestCardHeight
                        : Math.min(sheet.universalHeight, root.launcherController.availableArea.height - 40))
                    - 2 * root.contentInset - root.modeRowReach - root.fieldHeight - gap
                tone: tone
                words: words
                searchField: searchField
            }

            PeoplePane {
                id: peoplePane
                launcher: root
                tone: tone
                words: words
                searchField: searchField
                z: 7
            }

            SearchResults {
                id: resultsArea
                launcher: root
                tone: tone
                words: words
                query: root.query
                searchField: searchField
                firstScreenShown: firstRow.visible ? firstRow.opacity : 0
            }

            Item {
                id: drawerHandle
                objectName: "drawer-header"
                readonly property real sectionGap: 16
                readonly property real openHeight: root.fieldHeight
                // Open, the header is search's own row: the field stays where
                // it is on every screen, with the eye inside it beside Clear.
                readonly property real controlsOpacity: Math.max(0, (root.drawerProgress - 0.72) / 0.28)
                readonly property real restingY: parent.height + root.contentInset - 48
                readonly property real revealDistance: Math.max(1,
                    restingY)
                property real dragStartProgress: 0
                property real dragReferenceDistance: 1
                x: 0
                y: root.filesMode && root.drawerProgress > 0
                    ? 0
                    : Math.round(restingY
                        - root.drawerProgress * revealDistance)
                width: parent.width
                height: 48 - (48 - openHeight) * root.drawerProgress
                opacity: (query.text.length === 0 || root.drawerOpen)
                    && !root.applicationLaunchPending
                    ? root.openingControls * (1 - root.modeProgress) : 0
                transform: Translate { y: (1 - root.openingControls) * 10 }
                enabled: opacity > 0.5
                z: 4

                // The drawer's actions, in the eye's old spot inside search
                // so the field looks the same in every mode: New folder, the
                // order, the size and Show hidden, on a sheet from its corner.
                // A fine ring says hidden things are showing.
                Item {
                    id: actionsButton
                    objectName: "drawer-actions"
                    readonly property bool showing: root.filesMode
                        ? !!root.fileBrowser && root.fileBrowser.hidden
                        : root.applicationCatalog.showHidden
                    readonly property bool sheetOpen: (!!appsActionsLoader.item && appsActionsLoader.item.visible)
                        || root.sortMenuOpen
                        || (!!filesLoader.item && filesLoader.item.actionsOpen)
                    function openSheet() {
                        root.sortMenuOpen = false
                        if (root.filesMode) {
                            if (filesLoader.item) filesLoader.item.openActions(actionsButton)
                        } else {
                            appsActionsLoader.active = true
                            appsActionsLoader.item.openUnder(actionsButton)
                        }
                    }
                    x: searchField.x + searchField.width - 12 - (searchField.trailingAction.visible ? 36 : 0) - width
                    // Held on the field itself, not on the header, which
                    // rises from the foot of Search as Apps opens: the
                    // button fades in and out where it sits, never riding up.
                    y: searchField.y - drawerHandle.y + (searchField.height - height) / 2
                    width: 42
                    height: 42
                    opacity: drawerHandle.controlsOpacity
                    enabled: root.drawerOpen && opacity > 0.9
                    Accessible.role: Accessible.ButtonMenu
                    Accessible.name: root.filesMode ? words.i18n("Files actions")
                        : words.i18n("Apps actions")
                    Accessible.onPressAction: openSheet()
                    Rectangle {
                        objectName: "drawer-actions-face"
                        anchors.centerIn: parent
                        width: 30
                        height: 30
                        radius: height / 2
                        color: actionsPress.pressed || actionsButton.sheetOpen ? tone.controlPressed
                            : actionsHover.hovered ? root.controlColor : "transparent"
                        border.width: actionsButton.showing ? 1.5 : 0
                        border.color: tone.focusRing
                        Behavior on color { ColorAnimation { duration: root.ms(90) } }
                    }
                    SuiteIcon {
                        anchors.centerIn: parent
                        glyph: "list-filter"
                        width: 18
                        height: 18
                    }
                    HoverHandler {
                        id: actionsHover
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
                    }
                    MouseArea {
                        id: actionsPress
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: actionsButton.openSheet()
                    }
                    QQC2.ToolTip.visible: actionsHover.hovered && actionsButton.enabled && !actionsButton.sheetOpen
                    QQC2.ToolTip.text: words.i18n("Actions")
                    QQC2.ToolTip.delay: 600
                }

                // The open drawer's header pulled down closes it.
                DragHandler {
                    id: drawerDrag
                    property string gestureMode: "apps"
                    enabled: root.drawerOpen && !root.picking
                    margin: 4
                    target: null
                    xAxis.enabled: false
                    yAxis.enabled: true
                    acceptedDevices: PointerDevice.Mouse
                        | PointerDevice.TouchPad
                        | PointerDevice.TouchScreen
                    onActiveChanged: {
                        if (active) {
                            // The compact bottom pull always opens Apps, even
                            // when the last drawer closed was Files. Keep mode
                            // stable for this gesture, not inherited from history.
                            gestureMode=root.drawerOpen && root.filesMode ? "files" : "apps"
                            if(!root.drawerOpen)root.filesMode=false
                            root.sortMenuOpen = false
                            drawerHandle.dragStartProgress =
                                root.drawerProgress
                            drawerHandle.dragReferenceDistance = drawerHandle.revealDistance
                            drawerSettle.stop()
                        } else {
                            root.setDrawerOpen(root.drawerProgress > 0.34, gestureMode)
                        }
                    }
                    onTranslationChanged: {
                        if (active) {
                            root.drawerProgress = Math.max(0, Math.min(1,
                                drawerHandle.dragStartProgress
                                - translation.y
                                    / drawerHandle.dragReferenceDistance))
                        }
                    }
                }
            }

            NotesPane {
                id: notesPane
                objectName: "notes-pane"
                anchors.fill: parent
                z: 5
                quickNote: root.quickNote
                keysUp: root.keysUp
                progress: root.notesProgress
                // Leaving for a drawer, it is out of sight by the drawer's
                // halfway, so the two pages never show over each other; it
                // still holds the cursor until Search's field takes it.
                opacity: root.modeOpen ? 1 : Math.max(0, 1 - 2 * root.drawerProgress)
                resizing: sheetResize.running
                fieldRest: Qt.rect(searchField.x, searchField.y, searchField.width, searchField.height)
                growing: root.modeGrowing
                expanded: root.launcherController.drawerExpanded
                surfaceColor: root.surfaceColor
                surfaceOutline: root.surfaceOutline
                controlColor: root.controlColor
                primaryText: root.primaryText
                onExpand: root.toggleExpanded()
                onDismiss: root.launcherController.close()
                onGrow: root.growNotes()
                onFinished: {
                    root.notesLeftExpanded = root.launcherController.drawerExpanded
                    root.launcherController.close()
                }
            }

            Loader {
                id: filesLoader
                active: false
                asynchronous: true
                sourceComponent: FilesPane {
                    objectName: "files-pane"
                    browser: root.fileBrowser
                    compact: root.keysUp
                    card: !root.launcherController.drawerExpanded
                    keysReach: root.keysReach
                    carryArea: sheet
                    pick: root.picking ? root.pick : null
                    taken: path => root.launcherController.pickTaken(path)
                    onPicked: (paths, filter) => root.launcherController.finishPick(paths, filter)
                    onPickCancelled: root.launcherController.cancelPick()
                    onPickFilterChosen: filter => root.launcherController.choosePickFilter(filter)
                    onCarryOut: paths => {
                        const at = sheet.mapToItem(null, 0, 0)
                        root.launcherController.carryOut(paths, Qt.rect(at.x, at.y, sheet.width, sheet.height))
                    }
                }
                Connections {
                    target: root
                    function onFilesModeChanged() { if (root.filesMode) filesLoader.active = true }
                }
                x: 0; y: searchField.y + searchField.height + drawerHandle.sectionGap
                width: parent.width; height: Math.max(0,parent.height-y)
                visible: root.filesMode && root.drawerProgress>0.01
                opacity: root.drawerLeaving
            }
            // Choosing for a new folder: what to do, Cancel, and Make folder
            // once two are chosen.
            Item {
                id: folderChoosing
                objectName: "apps-folder-choosing"
                x: 0
                y: searchField.y + searchField.height + drawerHandle.sectionGap
                width: parent.width
                height: 42
                visible: root.choosingFolder && !root.filesMode
                z: 6
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 6
                    anchors.right: cancelFolderPill.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.folderPicks.length === 0
                        ? words.i18n("Choose applications for the new folder")
                        : words.i18np("%1 chosen", "%1 chosen", root.folderPicks.length)
                    color: root.secondaryText
                    font.pixelSize: 14
                    elide: Text.ElideRight
                }
                ModePill {
                    id: cancelFolderPill
                    objectName: "apps-folder-cancel"
                    label: words.i18n("Cancel")
                    primaryText: root.primaryText
                    controlColor: root.controlColor
                    anchors.right: makeFolderPill.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    onActivated: root.cancelFolder()
                }
                ModePill {
                    id: makeFolderPill
                    objectName: "apps-folder-make"
                    label: words.i18n("Make folder")
                    light: true
                    dimmed: root.folderPicks.length < 2
                    enabled: root.folderPicks.length >= 2
                    primaryText: root.primaryText
                    controlColor: root.controlColor
                    surfaceColor: root.surfaceColor
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    onActivated: root.makeFolder()
                }
            }

            AppsGrid {
                id: applicationGrid
                launcher: root
                tone: tone
                words: words
                applicationSheet: applicationSheet
                drawerHandle: drawerHandle
                folderSheet: folderSheet
                searchField: searchField
                sheet: sheet
                choosingRow: folderChoosing
            }

            // Apps' actions, from the button in search: New folder, the
            // order, the size and Show hidden. New folder and the order end
            // here; the size and Show hidden change in place. Made the first
            // time it is asked for, so Search opens no slower for it.
            Loader {
                id: appsActionsLoader
                active: false
                sourceComponent: appsActionsComponent
            }
            Component {
                id: appsActionsComponent
                SheetMenu {
                    id: appsActions
                    objectName: "apps-actions"
                    bounds: sheet
                    bottomMargin: root.keysReach
                    keysReach: root.keysReach
                    readonly property var orderNames: [words.i18n("A to Z"), words.i18n("A to Z"),
                        words.i18n("Most used"), words.i18n("Newest installed")]
                    SheetMenuItem {
                        objectName: "apps-new-folder"
                        glyph: "folder"
                        text: words.i18n("New folder")
                        enabled: !root.choosingFolder
                        onTriggered: root.startFolder()
                    }
                    SheetMenuItem {
                        objectName: "sort-button"
                        glyph: "arrow-up-down"
                        text: words.i18n("Order")
                        value: appsActions.orderNames[Math.max(0, Math.min(3, root.applicationCatalog.sortOrder))]
                        Accessible.name: words.i18n("Sort: %1", value)
                        onTriggered: root.sortMenuOpen = true
                    }
                    Item {
                        objectName: "apps-size-line"
                        readonly property bool isSheetMenuRow: true
                        width: parent ? parent.width : implicitWidth
                        implicitWidth: 14 + 30 + appsSizeLabel.implicitWidth + 24 + appsSize.width + 6
                        height: 42
                        SuiteIcon {
                            glyph: "layout-grid"
                            width: 18; height: 18
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            id: appsSizeLabel
                            x: 44
                            anchors.verticalCenter: parent.verticalCenter
                            text: words.i18n("Size")
                            color: root.primaryText
                            font.pixelSize: 15
                        }
                        SizePill {
                            id: appsSize
                            objectName: "apps-size"
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            width: 72; height: 42
                            level: root.applicationCatalog ? root.applicationCatalog.tileSize : 1
                            onResize: step => applicationGrid.resizeTiles(step)
                        }
                    }
                    Item {
                        width: parent ? parent.width : 0
                        height: 9
                        Rectangle { x: 8; y: 4; width: parent.width - 16; height: 1; color: tone.line }
                    }
                    SheetMenuItem {
                        objectName: "apps-show-hidden"
                        glyph: "eye"
                        text: words.i18n("Show hidden")
                        toggle: true
                        checked: root.applicationCatalog.showHidden
                        Accessible.name: words.i18n("Show hidden applications")
                        onTriggered: root.applicationCatalog.showHidden = !root.applicationCatalog.showHidden
                    }
                }
            }

            // An application's sheet: its own actions, then Pin to dock or
            // Unpin from dock where Shuffle's dock is there, Hide or Unhide,
            // Edit Application… where KDE's menu editor is installed, and
            // Uninstall where the software centre can show it.
            SheetMenu {
                id: applicationSheet
                objectName: "application-sheet"
                bounds: sheet
                bottomMargin: root.keysReach
                keysReach: root.keysReach
                property int row: -1
                // The application the sheet is for, which keeps its row
                // when Apps is read again.
                property string applicationId: ""
                property var actions: []
                property bool hidden: false
                property bool pinned: false
                property string inFolder: ""
                property var folders: []
                Repeater {
                    model: applicationSheet.actions
                    // Made after the menu, so each line is given its menu here.
                    delegate: SheetMenuItem {
                        required property var modelData
                        menu: applicationSheet
                        width: parent ? parent.width : implicitWidth
                        text: modelData.name
                        onTriggered: root.runCatalogAction(applicationSheet.row, modelData.index)
                    }
                }
                SheetMenuItem {
                    objectName: "application-sheet-pin"
                    text: applicationSheet.pinned ? words.i18n("Unpin from dock") : words.i18n("Pin to dock")
                    visible: root.launcherController.dockPresent
                    onTriggered: root.launcherController.pinCatalog(applicationSheet.row, !applicationSheet.pinned)
                }
                // Into another folder, or out of the one it is in.
                Repeater {
                    model: applicationSheet.folders
                    delegate: SheetMenuItem {
                        required property var modelData
                        menu: applicationSheet
                        width: parent ? parent.width : implicitWidth
                        text: words.i18n("Put in “%1”", modelData.name)
                        onTriggered: root.applicationCatalog.putInFolder(applicationSheet.row, modelData.id)
                    }
                }
                SheetMenuItem {
                    objectName: "application-sheet-take-out"
                    text: words.i18n("Take out of folder")
                    visible: applicationSheet.inFolder !== ""
                    onTriggered: root.applicationCatalog.takeOut(applicationSheet.row)
                }
                SheetMenuItem {
                    objectName: "application-sheet-hide"
                    text: applicationSheet.hidden ? words.i18n("Unhide") : words.i18n("Hide")
                    onTriggered: root.applicationCatalog.setHidden(applicationSheet.row, !applicationSheet.hidden)
                }
                SheetMenuItem {
                    objectName: "application-sheet-edit"
                    text: words.i18n("Edit Application…")
                    visible: root.applicationCatalog.canEdit(applicationSheet.row)
                    onTriggered: {
                        if (root.applicationCatalog.edit(applicationSheet.row))
                            root.launcherController.finishLaunch()
                    }
                }
                SheetMenuItem {
                    objectName: "application-sheet-uninstall"
                    text: words.i18n("Uninstall…")
                    visible: {
                        root.applicationCatalog.softwareReady
                        return root.applicationCatalog.canUninstall(applicationSheet.row)
                    }
                    onTriggered: {
                        if (root.applicationCatalog.uninstall(applicationSheet.row))
                            root.launcherController.finishLaunch()
                    }
                }
            }

            // A found application's sheet: Uninstall…, as from Apps.
            SheetMenu {
                id: resultSheet
                objectName: "result-sheet"
                bounds: sheet
                bottomMargin: root.keysReach
                keysReach: root.keysReach
                property string applicationId: ""
                SheetMenuItem {
                    objectName: "result-sheet-uninstall"
                    text: words.i18n("Uninstall…")
                    onTriggered: {
                        if (root.applicationCatalog.uninstallApplication(resultSheet.applicationId))
                            root.launcherController.finishLaunch()
                    }
                }
            }

            // A folder's sheet. Its looks, one paper folder for each kind, are
            // in a row on top: a tap, or Left and Right, draws the folder in
            // another, the one in use on a soft plate. Rename readies its
            // name to change on its row; Remove folder puts its applications
            // back in Apps.
            SheetMenu {
                id: folderSheet
                objectName: "apps-folder-sheet"
                bounds: sheet
                bottomMargin: root.keysReach
                keysReach: root.keysReach
                property int row: -1
                property string folder: ""
                property string kind: "plain"
                readonly property var kinds: root.applicationCatalog.folderKinds || []
                function chooseKind(next) {
                    if (!folder || kinds.indexOf(next) < 0) return
                    kind = next
                    root.applicationCatalog.setFolderKind(folder, next)
                }
                onSideways: by => {
                    const at = Math.max(0, kinds.indexOf(kind))
                    chooseKind(kinds[(at + by + kinds.length) % kinds.length])
                }
                Row {
                    id: folderLooks
                    objectName: "apps-folder-looks"
                    readonly property bool isSheetMenuRow: true
                    spacing: 2
                    bottomPadding: 4
                    Repeater {
                        model: folderSheet.kinds
                        delegate: Rectangle {
                            id: look
                            required property string modelData
                            readonly property bool current: folderSheet.kind === modelData
                            objectName: "apps-folder-look-" + modelData
                            width: 30
                            height: 30
                            radius: 8
                            color: current ? tone.controlPressed
                                : lookHover.hovered ? tone.controlHover : "transparent"
                            Accessible.role: Accessible.RadioButton
                            Accessible.checkable: true
                            Accessible.checked: current
                            Accessible.name: ({
                                "games": words.i18nc("@label an Apps folder of games", "Games"),
                                "media": words.i18nc("@label an Apps folder of media players", "Media"),
                                "code": words.i18nc("@label an Apps folder of programming tools", "Code"),
                                "office": words.i18nc("@label an Apps folder of office applications", "Office"),
                                "graphics": words.i18nc("@label an Apps folder of graphics applications", "Graphics"),
                                "internet": words.i18nc("@label an Apps folder of internet applications", "Internet"),
                                "system": words.i18nc("@label an Apps folder of system tools", "System"),
                                "tools": words.i18nc("@label an Apps folder of utilities", "Tools"),
                                "plain": words.i18nc("@label an Apps folder's look for applications of any kind", "Plain")
                            })[modelData] || ""
                            Accessible.onPressAction: folderSheet.chooseKind(modelData)
                            Image {
                                anchors.centerIn: parent
                                width: 24
                                height: 24
                                source: Qt.resolvedUrl("../assets/folders/paper-" + look.modelData + ".svg")
                                sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
                                sourceSize.height: Math.ceil(height * Screen.devicePixelRatio)
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                            }
                            HoverHandler { id: lookHover }
                            TapHandler { onTapped: folderSheet.chooseKind(look.modelData) }
                        }
                    }
                }
                SheetMenuItem {
                    objectName: "apps-folder-sheet-rename"
                    text: words.i18n("Rename")
                    // Once the sheet has closed and let the keys go.
                    onTriggered: Qt.callLater(() => root.renameFolder(folderSheet.folder))
                }
                SheetMenuItem {
                    objectName: "apps-folder-sheet-remove"
                    text: words.i18n("Remove folder")
                    onTriggered: root.applicationCatalog.removeFolder(folderSheet.folder)
                }
            }

            Text {
                anchors.centerIn: applicationGrid
                visible: root.drawerOpen && !root.filesMode && query.text.length > 0
                    && applicationGrid.choices.length === 0
                text: words.i18n("No applications found")
                color: root.secondaryText
                font.pixelSize: 16
                z: 4
            }

            Rectangle {
                id: sortMenu
                objectName: "sort-menu"
                // Under the actions button, where the actions sheet was, its
                // right edge level with the button's.
                x: drawerHandle.x + actionsButton.x + actionsButton.width - width
                y: drawerHandle.y + actionsButton.y + actionsButton.height + 4
                width: 160
                height: sortChoices.implicitHeight + 12
                radius: root.noteRadius
                color: root.surfaceColor
                border.width: 1
                border.color: root.surfaceOutline
                visible: opacity > 0
                enabled: root.sortMenuOpen && root.drawerOpen
                opacity: root.sortMenuOpen && root.drawerOpen ? 1 : 0
                z: 8

                Behavior on opacity {
                    NumberAnimation {
                        duration: root.ms(120)
                        easing.type: Easing.OutCubic
                    }
                }

                Column {
                    id: sortChoices
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4

                    // Each order's number is the catalog's own.
                    Repeater {
                        model: [
                            { "label": words.i18n("A to Z"), "order": 0 },
                            { "label": words.i18n("Most used"), "order": 2 },
                            { "label": words.i18n("Newest installed"), "order": 3 }
                        ]

                        delegate: Rectangle {
                            id: sortChoice
                            required property var modelData
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: modelData.label
                            Accessible.checked: selected
                            width: parent.width
                            height: 38
                            radius: height / 2
                            readonly property bool selected: root.applicationCatalog.sortOrder
                                === sortChoice.modelData.order
                            color: selected ? root.controlColor : "transparent"
                            border.width: !selected && choiceHover.hovered ? 1 : 0
                            border.color: root.surfaceOutline
                            Behavior on color { ColorAnimation { duration: root.ms(100) } }

                            Text {
                                anchors.centerIn: parent
                                text: sortChoice.modelData.label
                                color: root.primaryText
                                font.pixelSize: 14
                            }

                            HoverHandler { id: choiceHover }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.applicationCatalog.sortOrder =
                                        sortChoice.modelData.order
                                    applicationGrid.reset()
                                    root.sortMenuOpen = false
                                }
                            }
                        }
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: 14
                visible: root.applicationLaunchPending
                opacity: root.applicationLaunchPending ? 1 : 0
                z: 10

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: words.i18n("Opening")
                    color: root.secondaryText
                    font.pixelSize: 15
                    font.letterSpacing: 0.8
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(content.width * 0.72, 620)
                    horizontalAlignment: Text.AlignHCenter
                    text: root.launchingApplication
                    color: root.primaryText
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 84
                    height: 3
                    radius: height / 2
                    color: tone.track

                    Rectangle {
                        id: launchProgress
                        width: 28
                        height: parent.height
                        radius: height / 2
                        color: tone.progress

                        SequentialAnimation on x {
                            running: root.applicationLaunchPending
                            loops: Animation.Infinite
                            NumberAnimation {
                                from: 0
                                to: 56
                                duration: 560
                                easing.type: Easing.InOutCubic
                            }
                            NumberAnimation {
                                from: 56
                                to: 0
                                duration: 560
                                easing.type: Easing.InOutCubic
                            }
                        }
                    }
                }
            }
        }
    }

    NumberAnimation {
        id: modeSettle
        target: root
        property: "modeProgress"
        duration: root.ms(260)
        easing.type: Easing.OutCubic
        onFinished: if (!root.modeOpen && root.modeProgress <= 0) root.modeShown = ""
    }

    // The application's window never arrived: back to the mode.
    Timer {
        id: modeTimeout
        interval: 10000
        repeat: false
        onTriggered: root.stopGrowingMode()
    }

    // Files' window is already open; Search leaves if Kadunce does not take
    // it as Search's card.
    Timer {
        id: filesHandoffTimeout
        interval: 3000
        onTriggered: {
            root.filesHandoff = false
            root.launcherController.cancelGuestApplicationLaunch()
            root.launcherController.close()
        }
    }

    // Over an Active card the application's window has taken the card's
    // place under the grown window, which fades to show it.
    NumberAnimation {
        id: modeExit
        target: sheet
        property: "opacity"
        to: 0
        duration: root.ms(140)
        easing.type: Easing.OutCubic
        onFinished: root.launcherController.finishLaunch()
    }

    Connections {
        target: root.quickNote
        ignoreUnknownSignals: true
        function onBoardShown(requestToken) { root.modeWindowShown(requestToken) }
    }

    Timer {
        id: launchTimeout
        interval: 10000
        repeat: false
        onTriggered: {
            root.launcherController.cancelGuestApplicationLaunch()
            root.applicationLaunchPending = false
            root.launchingApplication = ""
            root.guestExiting = false
            query.forceActiveFocus()
        }
    }

    NumberAnimation {
        id: drawerSettle
        target: root
        property: "drawerProgress"
        duration: root.ms(260)
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: guestReturn
        target: root
        property: "guestDrag"
        to: 0
        duration: root.ms(210)
        easing.type: Easing.OutBack
        onFinished: root.guestDragged = false
    }

    ParallelAnimation {
        id: launchReadyExit
        NumberAnimation {
            target: sheet
            property: "scale"
            to: 0.96
            duration: root.ms(190)
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: sheet
            property: "opacity"
            to: 0
            duration: root.ms(190)
            easing.type: Easing.OutCubic
        }
        onFinished: root.launcherController.completeGuestHandoff()
    }

    ParallelAnimation {
        id: guestExit
        property real to: 0
        NumberAnimation {
            target: root
            property: "guestDrag"
            to: guestExit.to
            duration: root.ms(220)
            easing.type: Easing.InCubic
        }
        NumberAnimation {
            target: sheet
            property: "scale"
            to: 0.72
            duration: root.ms(220)
            easing.type: Easing.InCubic
        }
        NumberAnimation {
            target: sheet
            property: "opacity"
            to: 0
            duration: root.ms(220)
            easing.type: Easing.InCubic
        }
        onFinished: root.launcherController.completeGuestHandoff()
    }
}
