import QtQuick
import QtQuick.Controls as QQC2
import QtTest
import "../qml" as App

TestCase {
    id: test
    name: "LauncherControls"
    width: 1000
    height: 800
    visible: true
    when: windowShown
    function init() {
        launcher.filesMode = false
        results.helpers = []
        results.helpersOnly = false
        results.helpersOpened = []
        launcher.helpersPillShown = true
        catalog.tileSize = 1
        launcher.fileBrowser = null
        launcher.keysRect = Qt.rect(0, 0, 0, 0)
        recentStub.clear()
        recentStub.applicationCount = 0
        launcher.recentUse = recentStub
        launcher.recentApps = true
        launcher.recentFiles = true
        launcher.savedSites = null
        launcher.savedFavorites = true
        launcher.savedShelves = true
        savedStub.reset()
        recentStub.opened = []
        launcher.notesDoor = null
        launcher.askClient = null
        askStub.reset()
        launcher.peopleClient = null
        launcher.peoplePillShown = true
        peopleStub.reset()
        notesStub.available = true
        notesStub.opened = 0
        launcher.quickNote = null
        quickStub.reset()
        controller.notesLaunches = 0
        controller.guestLaunches = 0
        controller.availableArea = Qt.rect(0, 0, 1000, 740)
        launcher.restingClear = 0
        controller.drawerExpanded = false
        controller.expansionChosen = false
        controller.guestMode = false
        controller.filesWindowOpen = false
        controller.filesWindowShows = true
        controller.filesWindows = 0
        controller.filesLaunches = 0
        controller.opened()
        wait(300)
    }
    QtObject {
        id: controller
        property bool guestMode: false
        property bool drawerExpanded: false
        // An application's Open or Save, and what Files answered.
        property var pick: ({})
        property var picks: []
        function finishPick(paths, filter) { picks = picks.concat([[paths, filter]]) }
        property int pickCancels: 0
        function cancelPick() { pickCancels++ }
        property var pickFilters: []
        function choosePickFilter(filter) { pickFilters = pickFilters.concat([filter]) }
        property var takenPaths: []
        function pickTaken(path) { return takenPaths.indexOf(path) >= 0 }
        property bool expansionChosen: false
        function setDrawerExpanded(expanded, chosen) { drawerExpanded = expanded; expansionChosen = !!chosen }
        readonly property bool filesWindowOffered: true
        property bool filesWindowOpen: false
        property bool filesWindowShows: true
        property int filesWindows: 0
        function popOutFilesWindow() { filesWindows++; if (filesWindowShows) filesWindowOpen = true; return filesWindowShows }
        property int appsWindows: 0
        property var modeWindows: []
        property string typedForWindow: ""
        function popOutModeWindow(mode) { modeWindows = modeWindows.concat([mode]); if (mode === "apps") appsWindows++; return true }
        function beginGuestWindowLaunch(mode) { return false }
        property int filesLaunches: 0
        function beginGuestFilesLaunch() { filesLaunches++; return guestMode }
        property rect availableArea: Qt.rect(0, 0, 1000, 740)
        property rect pickParent: Qt.rect(0, 0, 0, 0)
        property bool contextAvailable: false
        property real guestX: 140
        property real guestY: 160
        property real guestWidth: 720
        property real guestHeight: 480
        property int closes: 0
        property int activatedRow: -1
        property int activationResult: 1
        function activateIfOpen(row) { activatedRow = row; return activationResult }
        property int guestLaunches: 0
        function beginGuestApplicationLaunch(row, catalog) { guestLaunches++; return false }
        function beginGuestRecentLaunch(row) { guestLaunches++; return false }
        property int recentActivation: 0
        property int recentActivated: -1
        function activateRecentIfOpen(row) { recentActivated = row; return recentActivation }
        property int catalogActivated: -1
        function activateCatalogIfOpen(row) { catalogActivated = row; return 1 }
        function finishLaunch() { closes++ }
        property var showing: []
        function reportShowing(mode, loading) { showing = [mode, loading] }
        property bool dockPresent: false
        property var pinnedRows: []
        function catalogPinned(row) { return pinnedRows.indexOf(row) >= 0 }
        property var pinAsks: []
        function pinCatalog(row, pin) {
            pinAsks = pinAsks.concat([[row, pin]])
            pinnedRows = pin ? pinnedRows.concat([row]) : pinnedRows.filter(r => r !== row)
        }
        property int webSearches: 0
        property bool bluetoothResult: false
        property int relatedRevision: 0
        property QtObject bluetoothContext: QtObject {
            property var connectedDevices: []
        }
        signal aboutToOpen()
        signal opened()
        signal filesRequested()
        signal guestLaunchReady()
        signal guestNavigationReady(int slot)
        signal guestBridgeLost()
        signal drawerRequested(string drawer)
        function close() { closes++ }
        property int keyRequests: 0
        function showInputMethod() { keyRequests++ }
        property bool toType: false
        function openedToType() { return toType }
        property string typed: ""
        function takeTypedAhead() { const text = typed; typed = ""; return text }
        signal typedAhead(string text)
        function relatedOptionLabel(row) { return "Open Bluetooth settings" }
        function updateGuestDrag(value) {}
        function relatedItems(row) {
            return bluetoothResult ? bluetoothContext.connectedDevices.map(function(name) {
                return { label: name, status: "Connected" }
            }) : []
        }
        property var carried: []
        property rect carriedSheet
        function carryOut(paths, sheet) { carried = paths; carriedSheet = sheet }
        property int carriedApplication: -1
        function carryApplication(row, sheet) { carriedApplication = row; carriedSheet = sheet }
        property int carriedFolder: -1
        function carryFolder(row, sheet) { carriedFolder = row; carriedSheet = sheet }
        function beginGuestWebLaunch() { return false }
        property int notesLaunches: 0
        property bool notesLaunchAccepted: true
        function beginGuestNotesLaunch() { notesLaunches++; return guestMode && notesLaunchAccepted }
        property int launchCancels: 0
        function cancelGuestApplicationLaunch() { launchCancels++ }
        property int handoffs: 0
        function completeGuestHandoff() { handoffs++ }
        property var webChosen: []
        function searchWeb(text, chosen) { webSearches++; webChosen = webChosen.concat([!!chosen]); return true }
        property var actionsByRow: ({})
        // The quick action the typed words name, as the phrases read them.
        readonly property var quickTimes: [
            { when: "2026-11-19T09:00:00-06:00", day: "tomorrow", time: "9:00 AM", date: "Thu 19 Nov" },
            { when: "2026-11-18T19:00:00-06:00", day: "evening", time: "7:00 PM", date: "Wed 18 Nov" }]
        function quickAction(typed) {
            if (typed === "remind me to check the build tomorrow")
                return { kind: "reminder", text: "Check the build", typed: "Check the build tomorrow", choices: quickTimes }
            if (typed === "note: milk") return { kind: "note", text: "Milk" }
            if (typed === "do not disturb until 3")
                return { kind: "doNotDisturb", on: true,
                         until: { when: "2026-11-18T15:00:00-06:00", day: "today", time: "3:00 PM", date: "Wed 18 Nov" } }
            if (typed === "dnd") return { kind: "doNotDisturb", on: true, flips: true }
            if (typed === "bluetooth off") return { kind: "bluetooth", on: false }
            if (typed === "keep awake") return { kind: "keepAwake", on: true, flips: true }
            if (typed === "keep awake 1h")
                return { kind: "keepAwake", on: true,
                         until: { when: "2026-11-18T11:00:00-06:00", day: "today", time: "11:00 AM", date: "Wed 18 Nov" } }
            return {}
        }
        function resultActions(row) { return actionsByRow[row] || [] }
        property var actionRuns: []
        property int actionResult: 1
        function runResultAction(row, action) { actionRuns = actionRuns.concat([row + ":" + action]); return actionResult }
        function resultApplicationId(row) { return row >= 0 && row < results.count ? (results.get(row).applicationId || "") : "" }
    }
    ListModel {
        id: results
        property string queryString: ""
        property bool allFiles: false
        property string quietFolders: ""
        property bool querying: false
        property int launches: 0
        property bool launchSucceeds: true
        function run(index) { launches++; return launchSucceeds }
        property int pinnedRow: -1
        property bool hasPinnedSelection: false
        function pinSelection(row) { pinnedRow = row; hasPinnedSelection = true; selectionChanged() }
        function selectionPinned() { return hasPinnedSelection }
        function selectedRow() { return pinnedRow }
        property bool insideOnly: false
        function onlyFoundInside() { return insideOnly && count > 0 }
        signal selectionChanged()
        onQueryStringChanged: { pinnedRow = -1; hasPinnedSelection = false }
        // Split Rock's Core's upkeep cards, as the Helpers chip shows them.
        property var helpers: []
        property bool helpersOnly: false
        property var helpersOpened: []
        function openHelper(id) { helpersOpened = helpersOpened.concat([id]); return true }
        // What Ask's answer names, first among the Helpers.
        property var askedHelpers: []
        property string askedQuery: ""
    }
    ListModel {
        id: catalog
        property string filterText: ""
        property int sortOrder: 0
        property int tileSize: 1
        property int useReads: 0
        function refreshUse() { useReads++ }
        property int installChecks: 0
        function checkInstalled() { installChecks++ }
        property bool showHidden: false
        property bool softwareReady: false
        property bool softwareAsked: false
        property var hiddenSet: ({})
        property var ran: []
        property int uninstalled: -1
        function applicationName(row) { return row >= 0 && row < count ? get(row).name : "" }
        function actions(row) { return row === 1 ? [{index: 0, name: "New Window", icon: ""}, {index: 2, name: "New Private Window", icon: ""}] : [] }
        function runAction(row, action) { ran = [row, action]; return true }
        function isHidden(row) { return !!hiddenSet[row] }
        function setHidden(row, hidden) { const next = Object.assign({}, hiddenSet); next[row] = hidden; hiddenSet = next }
        function prepareSoftware() { softwareAsked = true }
        function canUninstall(row) { return softwareReady && row === 1 }
        function uninstall(row) { uninstalled = row; return true }
        property var removable: []
        property string uninstalledApplication: ""
        function canUninstallApplication(id) { return removable.indexOf(id) >= 0 }
        function uninstallApplication(id) { uninstalledApplication = id; return true }
        property int edited: -1
        function canEdit(row) { return row === 1 }
        function edit(row) { edited = row; return true }
        // Folders: a row whose isFolder is true is one, by its folderId; a
        // row's kind says what it is, an application where none is given.
        property var openSet: ({})
        property var renamed: []
        property string removed: ""
        property var putIn: []
        property int takenOut: -1
        readonly property int folderCount: 0
        readonly property var folderKinds: ["games", "media", "code", "office", "graphics", "internet",
                                            "system", "tools", "plain"]
        property var kindSet: []
        function setFolderKind(id, kind) { kindSet = [id, kind] }
        function isFolder(row) { return row >= 0 && row < count && get(row).isFolder === true }
        function folderId(row) { return isFolder(row) ? get(row).folderId : "" }
        function folderName(row) { return isFolder(row) ? get(row).name : "" }
        function folderOf(row) { return row >= 0 && row < count && !isFolder(row) ? (get(row).inFolder || "") : "" }
        function folderList() {
            const list = []
            for (let i = 0; i < count; ++i) if (isFolder(i)) list.push({id: get(i).folderId, name: get(i).name})
            return list
        }
        function kind(row) {
            if (row < 0 || row >= count) return ""
            const at = get(row)
            return at.kind ? at.kind : at.isFolder === true ? "folder" : "application"
        }
        function item(row) { return row >= 0 && row < count ? get(row) : ({}) }
        function isOpen(row) { return isFolder(row) && !!openSet[get(row).folderId] }
        function folderRow(id) {
            for (let i = 0; i < count; ++i) if (isFolder(i) && get(i).folderId === id) return i
            return -1
        }
        // Opening a folder draws the applications in it as its own.
        function setFolderOpen(id, open) {
            const next = Object.assign({}, openSet)
            next[id] = open
            openSet = next
            for (let i = 0; i < count; ++i)
                if (get(i).inFolder === id) setProperty(i, "kind", open ? "member" : "application")
        }
        // An application is known by its appId where it has one, else by
        // its row.
        function applicationId(row) {
            if (row < 0 || row >= count || (kind(row) !== "application" && kind(row) !== "member")) return ""
            return get(row).appId ? get(row).appId : "app" + row
        }
        function applicationRow(id) {
            for (let i = 0; i < count; ++i) if (applicationId(i) === id) return i
            return -1
        }
        property var made: []
        function makeFolder(ids) { made = ids; return ids.length >= 2 ? "made" : "" }
        function gather(row, id) { return "" }
        function putInFolder(row, id) { putIn = [row, id] }
        function takeOut(row) { takenOut = row }
        function renameFolder(id, name) { renamed = [id, name] }
        function removeFolder(id) { removed = id }
    }
    // What was used lately, as the launcher's model offers it.
    ListModel {
        id: recentStub
        property var opened: []
        // The rows before the files, as the launcher's model counts them.
        property int applicationCount: 0
        function open(row) { opened = opened.concat([row]); return true }
    }
    // A people provider, as Search's client of it shows it, with made-up
    // people.
    QtObject {
        id: peopleStub
        property bool available: true
        property var people: []
        property int count: 0
        property var person: ({})
        property bool personOpen: false
        property bool canText: true
        property bool canCall: true
        property bool canEmail: true
        property var asked: []
        property var reached: []
        property string copied: ""
        readonly property var everyone: [
            {id: "1", name: "Ana Reyes", initials: "AR", summary: "2 numbers"},
            {id: "4", name: "Ben Okafor", initials: "BO", summary: "1 number"},
            {id: "5", name: "Joanna Lind", initials: "JL", summary: "1 number"}
        ]
        function page(joined) {
            return {id: "1", name: "Ana Reyes", initials: "AR", summary: "2 numbers", cards: joined ? 2 : 1,
                joined: joined ? "hand" : "",
                handles: [{kind: "tel", value: "+16125550100", shown: "(612) 555-0100", label: "Mobile"}],
                match: joined ? null : {id: "3", name: "Ana R.", initials: "AR", summary: "1 number", why: "name"}}
        }
        function refresh() {}
        function find(words) {
            asked = asked.concat(["find " + words])
            people = everyone.filter(p => p.name.toLowerCase().startsWith(words.toLowerCase()))
            count = everyone.length
        }
        function open(id) {
            asked = asked.concat(["open " + id])
            person = page(false)
            personOpen = true
        }
        function close() {
            personOpen = false
            person = ({})
        }
        function join(other) {
            asked = asked.concat(["join " + other])
            person = page(true)
        }
        function notSame(other) { asked = asked.concat(["not-same " + other]) }
        function separate() {
            asked = asked.concat(["separate"])
            person = page(false)
        }
        function reach(kind, value) {
            reached = reached.concat([kind + " " + value])
            return true
        }
        function copy(value) { copied = value }
        function reset() {
            available = true
            people = []
            count = 0
            person = ({})
            personOpen = false
            asked = []
            reached = []
            copied = ""
        }
    }
    // Split Rock's Ask, as Search's client of it shows it.
    QtObject {
        id: askStub
        property bool available: true
        property string state: "idle"
        property string question: ""
        property string text: ""
        property string who: ""
        property var helpers: []
        property string query: ""
        property real progress: 0
        property string size: ""
        property var typed: []
        property int asksNow: 0
        property int downloads: 0
        property int declines: 0
        property bool codexReady: false
        property bool handedToCodex: false
        property bool needsEngine: false
        property bool codexInstalled: false
        property bool codexOnly: false
        property string modelName: ""
        property string modelCredit: ""
        property int codexAsks: 0
        property int codexOnlyChoices: 0
        property var read: []
        property var notes: []
        property var opened: []
        function openNote(id) { if (!notes.some(n => n.id === id)) return false; opened = opened.concat([id]); return true }
        property var doIt: ({})
        property string doItState: ""
        property string doItProblem: ""
        property int runs: 0
        function runDoIt() { if (doItState !== "") return false; runs++; doItState = "running"; return true }
        function type(words) { typed = typed.concat([words]) }
        function askCodex() { if (!codexReady && !(codexOnly && codexInstalled)) return false; codexAsks++; return true }
        function chooseCodexOnly() { codexOnlyChoices++; codexOnly = true; state = "codexOnly" }
        function askNow() { asksNow++ }
        function clear() {}
        function download() { downloads++; state = "downloading" }
        function notNow() { declines++; state = "idle"; text = "" }
        function reset() {
            available = true; state = "idle"; question = ""; text = ""; who = ""
            helpers = []; query = ""; progress = 0; size = ""
            typed = []; asksNow = 0; downloads = 0; declines = 0
            codexReady = false; handedToCodex = false; codexAsks = 0
            needsEngine = false; codexInstalled = false; codexOnly = false
            modelName = ""; modelCredit = ""; codexOnlyChoices = 0
            read = []; doIt = ({}); doItState = ""; doItProblem = ""; runs = 0
            notes = []; opened = []
        }
    }
    // Gooseberry's quick note, as the launcher's door offers it.
    QtObject {
        id: notesStub
        property bool available: true
        property int opened: 0
        function open() { if (!available) return false; opened++; return true }
    }
    // The switches a quick action sets.
    QtObject {
        id: switchStub
        property bool bluetoothThere: true
        property bool bluetoothOn: true
        property bool doNotDisturbOn: false
        property bool keepAwakeThere: true
        property bool keepAwakeOn: false
        property bool takes: true
        property var sets: []
        property int undos: 0
        property int forgets: 0
        property var before: null
        function set(kind, on, until) {
            if (!takes) return false
            sets = sets.concat([[kind, on, until]])
            if (kind === "bluetooth") { before = bluetoothOn; bluetoothOn = on }
            else if (kind === "keepAwake") { before = keepAwakeOn; keepAwakeOn = on }
            else { before = doNotDisturbOn; doNotDisturbOn = on }
            return true
        }
        function undo() {
            undos++
            const last = sets[sets.length - 1]
            if (last[0] === "bluetooth") bluetoothOn = before
            else if (last[0] === "keepAwake") keepAwakeOn = before
            else doNotDisturbOn = before
        }
        function forget() { forgets++ }
        property var pages: []
        property bool opens: true
        function openPage(kind) { if (opens) pages = pages.concat([kind]); return opens }
        function reset() {
            pages = []; opens = true
            bluetoothThere = true; bluetoothOn = true; doNotDisturbOn = false; takes = true
            keepAwakeThere = true; keepAwakeOn = false
            sets = []; undos = 0; forgets = 0
        }
    }
    // Gooseberry's quick-note interface, as Search speaks it.
    QtObject {
        id: quickStub
        property bool available: true
        property bool open: false
        property string text: ""
        property string colour: "yellow"
        property var colours: ["yellow", "rose", "teal", "green", "stone"]
        property var colourHexes: ["#F2D98A", "#E8B4A8", "#9ED6CB", "#C9D89A", "#D9D4CC"]
        readonly property string colourHex: colourHexes[colours.indexOf(colour)] || ""
        property var choices: [{ kind: "window", label: "This window · Kate", project: "", chosen: false },
                               { kind: "loose", label: "Loose", project: "", chosen: true }]
        // Folder and Stuck to, from a Gooseberry that offers them.
        property bool offersFolders: true
        property string folder: ""
        property string folderLabel: ""
        property var folders: []
        property bool stuck: false
        property string stuckWindow: ""
        property var windows: []
        property var folderSets: []
        property var stucks: []
        property string noteId: "note-1"
        property bool kept: false
        property bool readOnly: false
        property string problem: ""
        property int starts: 0
        property var texts: []
        property int flushes: 0
        property string belongs: ""
        property int dones: 0
        property int tucks: 0
        property var boards: []
        property bool boardOpens: true
        property bool offersReminders: true
        property string remindLabel: ""
        property var remindChoices: [{ kind: "later", label: "Later today", time: "2026-10-17T18:00:00+00:00" },
                                     { kind: "pick", label: "Pick a time", time: "" }]
        property var reminders: []
        property bool checklist: false
        property var lines: []
        property var ticks: []
        // Every note, as Find gives them, and the words last asked for.
        property var notes: []
        property string notesWords: ""
        property var finds: []
        property var edits: []
        property var startsWith: []
        property bool offersPin: true
        property bool pinned: false
        property var pins: []
        // Gooseberry's own card: taking a note handed to it, or, as an older
        // Gooseberry, not, so the note opens on the page here.
        property bool cardTakes: false
        property var cards: []
        // The way back each hand-over asked the card for.
        property var backs: []
        signal cardAnswered(bool opened)
        function openOnCard(noteId, back) { cards = cards.concat(["id:" + noteId]); backs = backs.concat([back]); cardAnswered(cardTakes) }
        function startOnCard(words, back) { cards = cards.concat(["text:" + words]); backs = backs.concat([back]); cardAnswered(cardTakes) }
        property var reminds: []
        function remindOnCard(words, when, typed, back) {
            reminds = reminds.concat([[words, when, typed, back]])
            cardAnswered(cardTakes)
        }
        readonly property var store: [
            { id: "note-1", title: "Plan the kitchen", excerpt: "", colour: "yellow", colourHex: "#F2D98A",
              folder: "Kitchen", folderLabel: "Kitchen", stuck: true, window: "plan.txt", app: "org.kde.kate",
              tucked: false, changed: new Date().toISOString(), remind: "", done: false },
            { id: "note-2", title: "Receipts for the taxes", excerpt: "", colour: "teal", colourHex: "#9ED6CB",
              folder: "Taxes", folderLabel: "Taxes", stuck: false, window: "", app: "",
              tucked: false, changed: "2026-01-02T10:00:00+00:00", remind: "", done: false },
            { id: "note-3", title: "Old list", excerpt: "", colour: "stone", colourHex: "#D9D4CC",
              folder: "", folderLabel: "Inbox", stuck: false, window: "", app: "",
              tucked: true, changed: "2025-12-01T10:00:00+00:00", remind: "", done: false }]
        signal noteChanged()
        signal boardShown(string requestToken)
        function reset() {
            available = true; open = false; text = ""; colour = "yellow"; starts = 0; texts = []
            flushes = 0; belongs = ""; dones = 0; tucks = 0; boards = []; boardOpens = true
            offersFolders = true; folderSets = []; stucks = []
            kept = false; offersReminders = true; remindLabel = ""; reminders = []; checklist = false; lines = []; ticks = []
            notes = []; notesWords = ""; finds = []; edits = []; startsWith = []
            offersPin = true; pinned = false; pins = []; cardTakes = false; cards = []; backs = []; reminds = []
            folder = "Kitchen"; folderLabel = "Kitchen"
            folders = [{ name: "Kitchen", label: "Kitchen", chosen: true, workspace: true },
                       { name: "", label: "Inbox", chosen: false, workspace: false },
                       { name: "Taxes", label: "Taxes", chosen: false, workspace: false }]
            stuck = true; stuckWindow = "plan.txt"
            windows = [{ window: "plan.txt", app: "org.kde.kate", label: "Kate · plan.txt", chosen: true },
                       { window: "Inbox", app: "org.kde.kmail2", label: "KMail · Inbox", chosen: false }]
        }
        function refresh() {}
        function start() { starts++; open = true; noteChanged() }
        function setText(value) { texts = texts.concat([value]); text = value }
        function flush() { flushes++ }
        function setColour(name) { colour = name; noteChanged() }
        function setBelongs(kind, project) { belongs = kind; noteChanged() }
        function setFolder(name) {
            folderSets = folderSets.concat([name])
            folder = name
            folderLabel = name === "" ? "Inbox" : name
            noteChanged()
        }
        function setStuck(window, app) {
            stucks = stucks.concat([[window, app]])
            stuck = window !== ""
            stuckWindow = window
            windows = windows.map(w => ({ window: w.window, app: w.app, label: w.label,
                                          chosen: w.window === window && w.app === app }))
            noteChanged()
        }
        function done() { dones++; open = false }
        function tuckAway() { tucks++; open = false }
        function setPinned(on) { pins = pins.concat([on]); pinned = on; noteChanged() }
        function remove() {}
        function openBoard(token) { if (!boardOpens) return false; boards = boards.concat([token]); return true }
        function setReminder(when) { reminders = reminders.concat([when]); remindLabel = when === "" ? "" : "6:00 PM"; noteChanged() }
        function setChecklist(on) {
            checklist = on
            lines = on ? [{ text: "oats", item: true, checked: false }, { text: "milk", item: true, checked: false }] : []
            text = on ? "- [ ] oats\n- [ ] milk" : "oats\nmilk"
            noteChanged()
        }
        function setLineChecked(line, checked) { ticks = ticks.concat([[line, checked]]) }
        function findNotes(words) {
            finds = finds.concat([words])
            const needle = words.toLowerCase()
            notes = store.filter(note => needle === "" || note.title.toLowerCase().indexOf(needle) >= 0)
            notesWords = words
        }
        function edit(id) {
            edits = edits.concat([id])
            const note = store.filter(n => n.id === id)[0]
            noteId = id; open = true; text = note.title; kept = true
            noteChanged()
        }
        function startWith(words) {
            startsWith = startsWith.concat([words])
            noteId = "note-new"; open = true; text = words
            noteChanged()
        }
    }
    // Half applications, then the files, as the launcher's model lists them.
    // The drawer's actions button in search opens its sheet, Apps' or Files'.
    function openDrawerActions(sheetName) {
        const button = findChild(launcher, "drawer-actions")
        tryVerify(() => button.enabled)
        mouseClick(button, button.width / 2, button.height / 2)
        const actions = findChild(launcher, sheetName)
        tryCompare(actions, "opened", true)
        return actions
    }
    function chooseAction(sheetName, line) {
        openDrawerActions(sheetName)
        const item = findChild(launcher, line)
        verify(item.visible && item.enabled)
        mouseClick(item, item.width / 2, item.height / 2)
        return item
    }

    function fillRecent(n) {
        recentStub.clear()
        const applications = Math.ceil(n / 2)
        for (let i = 0; i < n; ++i)
            recentStub.append({name: "Used " + i, icon: "application-x-executable", thumbnail: "",
                               kind: i < applications ? "application" : "file",
                               where: i < applications ? "" : "Documents", when: new Date(Date.now() - i * 60000)})
        recentStub.applicationCount = applications
    }
    // The web browser's saved sites, as Output Browser writes them: a few
    // favorites, one a folder, and five shelves, the first with twelve.
    QtObject {
        id: savedStub
        property bool available: true
        property bool allSitesOffered: true
        property var favorites: []
        property var shelves: []
        property var opened: []
        property var groups: []
        property int allOpened: 0
        function site(name) { return {title: name, url: "https://" + name.toLowerCase() + ".example/", icon: "", folder: false} }
        function reset() {
            available = true
            allSitesOffered = true
            opened = []
            groups = []
            allOpened = 0
            favorites = [site("YouTube"), site("Wikipedia"),
                         {title: "News", folder: true, items: [site("Herald"), site("Gazette")]}]
            const tools = []
            for (let i = 0; i < 12; ++i) tools.push(site("Tool" + i))
            tools.push({title: "More", folder: true, items: [site("Deep")]})
            shelves = [{title: "Code Tools", folder: true, items: tools},
                       {title: "Articles", folder: true, items: [site("Read1"), site("Read2"), site("Read3")]},
                       {title: "Fonts", folder: true, items: [site("Font1")]},
                       {title: "Google", folder: true, items: [site("Maps")]},
                       {title: "Fifth", folder: true, items: [site("Last")]}]
        }
        function open(url) { opened = opened.concat([url]); return true }
        function openGroup(title, urls) { groups = groups.concat([{title: title, urls: urls}]); return true }
        function openAllSites() { allOpened++; return true }
    }
    // Stand-ins for a dark and a light colour scheme, so the colours do not
    // depend on the scheme the test happens to run under.
    QtObject {
        id: darkScheme
        property color backgroundColor: "#141414"
        property color textColor: "#E0E0E0"
    }
    QtObject {
        id: tintedDarkScheme
        property color backgroundColor: "#10151A"
        property color textColor: "#F6F9FC"
    }
    QtObject {
        id: lightScheme
        property color backgroundColor: "#F2F2F2"
        property color textColor: "#102729"
        property color negativeTextColor: "#C0392B"
        property color positiveTextColor: "#1E7A4C"
        property color neutralTextColor: "#B65C00"
        property color highlightColor: "#2A6FB0"
        property color highlightedTextColor: "#FFFFFF"
    }
    Component {
        id: colorsComponent
        App.SearchColors {}
    }
    App.Launcher {
        id: launcher
        anchors.fill: parent
        launcherController: controller
        searchResults: results
        applicationCatalog: catalog
        recentUse: recentStub
    }
    // On a dark scheme Search keeps the suite's values; on a light one its
    // ground and ink are the scheme's, and every wash and grey is that ink.
    function test_coloursFollowTheScheme() {
        const dark = createTemporaryObject(colorsComponent, test, {theme: darkScheme})
        verify(dark.dark)
        const kept = {
            text: "#F8F8FF", primaryText: "#f2ffffff", secondaryText: "#A8FFFFFF",
            bodyText: "#A8F8F8FF", edgeText: "#88ffffff", placeholderText: "#86ffffff",
            disabledText: "#6BF8F8FF", surface: "#141414", sheet: "#1B1B1B",
            outline: "#5a5a5a", line: "#333333", control: "#242424",
            controlHover: "#333333", controlPressed: "#4A4A4A", hover: "#22ffffff",
            current: "#3dffffff", focusRing: "#b0ffffff", openTag: "#3DDC84",
            errorText: "#FF6B6B", troubleText: "#FF6B6B",
            selection: "#6da9ddff", textOnInk: "#141414"
        }
        for (const role in kept)
            verify(Qt.colorEqual(dark[role], kept[role]), role + " is " + dark[role])

        // A tinted dark scheme leans every suite grey toward its tint, by as
        // much as its ground leans from grey; text and washes stay the suite's.
        const tinted = createTemporaryObject(colorsComponent, test, {theme: tintedDarkScheme})
        verify(tinted.dark)
        verify(Qt.colorEqual(tinted.surface, "#0F1419"), "surface is " + tinted.surface)
        for (const role of ["surface", "sheet", "outline", "line", "control", "controlHover"]) {
            const grey = tinted[role]
            verify(grey.b > grey.r, role + " leans blue: " + grey)
            verify(Math.abs(grey.hslLightness - Qt.color(kept[role]).hslLightness) < 0.02, role)
        }
        for (const role of ["text", "primaryText", "secondaryText", "hover", "errorText"])
            verify(Qt.colorEqual(tinted[role], kept[role]), role + " is " + tinted[role])

        const light = createTemporaryObject(colorsComponent, test, {theme: lightScheme})
        verify(!light.dark)
        verify(Qt.colorEqual(light.text, "#102729"))
        verify(Qt.colorEqual(light.primaryText, "#102729"))
        verify(Qt.colorEqual(light.surface, "#F2F2F2"))
        verify(Qt.colorEqual(light.textOnInk, "#F2F2F2"))
        verify(Qt.colorEqual(light.troubleText, "#C21F1F"))
        verify(Qt.colorEqual(light.openTag, "#137A3E"))
        verify(Qt.colorEqual(light.selection, "#2A6FB0"))
        // Washes are the ink, see-through; greys are the ink laid on the
        // ground, darker than it and lighter than the ink.
        for (const role of ["secondaryText", "edgeText", "hover", "current", "focusRing"]) {
            const wash = light[role]
            verify(Qt.colorEqual(Qt.rgba(wash.r, wash.g, wash.b, 1), "#102729"), role)
            verify(wash.a > 0 && wash.a < 1, role)
        }
        let previous = light.surface.hslLightness
        for (const role of ["control", "controlHover", "controlPressed", "outline"]) {
            const grey = light[role]
            compare(grey.a, 1, role)
            verify(grey.hslLightness < previous && grey.hslLightness > 0.4, role)
            previous = grey.hslLightness
        }

        // Search's sheet follows the colours it is given.
        const tone = findChild(launcher, "searchColors")
        verify(tone)
        const ambient = tone.theme
        tone.theme = lightScheme
        verify(Qt.colorEqual(launcher.surfaceColor, "#F2F2F2"))
        verify(Qt.colorEqual(launcher.primaryText, "#102729"))
        tone.theme = darkScheme
        verify(Qt.colorEqual(launcher.surfaceColor, "#141414"))
        verify(Qt.colorEqual(launcher.surfaceOutline, "#5a5a5a"))
        verify(Qt.colorEqual(launcher.controlColor, "#242424"))
        verify(Qt.colorEqual(launcher.primaryText, "#f2ffffff"))
        tone.theme = ambient
    }

    // The arrow keys choose an application in Apps, which Enter
    // opens: the chosen one rises and stays in view as the choice moves on.
    // The arrow keys choose an application in Apps, typed into
    // or not: the first press shows the one Enter would open, Left and Right
    // step by one, Up and Down by a row, and the choice stays in view.
    function test_browseShowsTheKeyChoice() {
        controller.opened()
        for (let i = 0; i < 40; ++i) catalog.append({name: "App " + i, icon: "application-x-executable"})
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        const grid = findChild(launcher, "application-grid")
        const query = findChild(launcher, "search-query")
        const columns = Math.max(1, Math.floor(grid.width / grid.cellWidth))
        query.forceActiveFocus()
        verify(!findChild(grid, "application-tile-0").chosen)
        keyClick(Qt.Key_Down)
        compare(grid.currentIndex, 0)
        verify(findChild(grid, "application-tile-0").chosen)
        const rows = Math.min(4, Math.floor(39 / columns))
        for (let i = 0; i < rows; ++i) keyClick(Qt.Key_Down)
        compare(grid.currentIndex, rows * columns)
        const tile = findChild(grid, "application-tile-" + rows * columns)
        verify(tile && tile.chosen)
        const top = tile.mapToItem(grid, 0, 0).y
        verify(top >= -0.5 && top + tile.height <= grid.height + 0.5)
        keyClick(Qt.Key_Up)
        verify(findChild(grid, "application-tile-" + (rows - 1) * columns).chosen)
        verify(!tile.chosen)
        // Typing starts the choice over, unshown.
        query.text = "App"
        verify(!findChild(grid, "application-tile-0").chosen)
        query.text = ""
        // With nothing typed and the keys not in the box, as when the drawer
        // has just opened, the arrows still choose, and Enter opens.
        launcher.forceActiveFocus()
        verify(!query.activeFocus)
        keyClick(Qt.Key_Right)
        verify(findChild(grid, "application-tile-0").chosen)
        keyClick(Qt.Key_Right)
        compare(grid.currentIndex, 1)
        controller.catalogActivated = -1
        keyClick(Qt.Key_Return)
        compare(controller.catalogActivated, 1)
        catalog.clear()
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // A word too long for its tile is never split across lines: the name
    // gets a little smaller until the word fits, and still breaks between
    // words.
    Component { id: appName; App.AppName {} }
    function test_applicationNameKeepsWordsWhole() {
        const one = createTemporaryObject(appName, test, {width: 60, text: "Authenticator"})
        compare(one.lineCount, 1)
        verify(one.font.pixelSize < 12 && one.font.pixelSize >= one.smallestSize)
        verify(one.contentWidth <= one.width + 0.5)
        tryVerify(() => !one.truncated)
        // However the type is set, a name the first guess leaves cut keeps
        // shrinking until it is whole.
        const narrow = createTemporaryObject(appName, test, {width: 40, text: "Authenticator", smallestSize: 4})
        tryVerify(() => !narrow.truncated && narrow.contentWidth <= narrow.width + 0.5)
        const two = createTemporaryObject(appName, test, {width: 60, text: "Output Browser"})
        compare(two.font.pixelSize, 12)
        compare(two.lineCount, 2)
        const short = createTemporaryObject(appName, test, {width: 60, text: "Kate"})
        compare(short.font.pixelSize, 12)
    }

    // A long name takes a second line before it is cut, and every name
    // starts on the same line under its icon.
    function test_applicationNamesWrap() {
        controller.opened()
        catalog.append({name: "Hardware Locality Topology Viewer Extended Edition", icon: "application-x-executable"})
        catalog.append({name: "CachyOS Package Installer", icon: "application-x-executable"})
        catalog.append({name: "Kate", icon: "application-x-executable"})
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        const grid = findChild(launcher, "application-grid")
        const name = index => findChild(findChild(grid, "application-tile-" + index), "application-name")
        tryVerify(() => name(0) && name(1) && name(2))
        compare(name(0).lineCount, 2)
        verify(name(0).truncated)
        compare(name(1).lineCount, 2)
        verify(!name(1).truncated)
        compare(name(2).lineCount, 1)
        compare(name(0).y, name(2).y)
        const tile = findChild(grid, "application-tile-0")
        verify(name(0).y + name(0).height <= tile.height)
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        catalog.clear()
    }
    // Holding an application, or right-clicking it, opens its sheet: its own
    // actions, which start afresh, Hide, Edit Application… where KDE's menu
    // editor can open it, and Uninstall once the software catalog can show it.
    function test_applicationSheet() {
        controller.opened()
        for (let i = 0; i < 6; ++i) catalog.append({name: "App " + i, icon: "application-x-executable"})
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        wait(600)
        const grid = findChild(launcher, "application-grid")
        const sheet = findChild(launcher, "application-sheet")
        const tile = findChild(grid, "application-tile-1")
        verify(!sheet.opened)
        const touch = touchEvent(launcher)
        touch.press(0, tile, tile.width / 2, tile.height / 2).commit()
        wait(700)
        touch.release(0, tile, tile.width / 2, tile.height / 2).commit()
        tryCompare(sheet, "opened", true)
        verify(catalog.softwareAsked)
        compare(controller.catalogActivated, -1)
        const hide = findChild(launcher, "application-sheet-hide")
        const uninstall = findChild(launcher, "application-sheet-uninstall")
        compare(hide.text, "Hide")
        verify(!uninstall.visible)
        catalog.softwareReady = true
        verify(uninstall.visible)
        // Its own actions come first, each by its own index.
        const lines = []
        for (const line of sheet.contentItem.children) if (line.isSheetMenuItem && line.visible) lines.push(line.text)
        compare(lines, ["New Window", "New Private Window", "Hide", "Edit Application…", "Uninstall…"])
        verify(!findChild(launcher, "application-sheet-pin").visible)
        let privateWindow = null
        for (const line of sheet.contentItem.children) if (line.text === "New Private Window") privateWindow = line
        const closes = controller.closes
        mouseClick(privateWindow, privateWindow.width / 2, privateWindow.height / 2)
        compare(catalog.ran, [1, 2])
        compare(controller.closes, closes + 1)
        tryCompare(sheet, "opened", false)

        // A right-click opens it too; Hide hides, and the sheet then offers Unhide.
        mouseClick(tile, tile.width / 2, tile.height / 2, Qt.RightButton)
        tryCompare(sheet, "opened", true)
        mouseClick(hide, hide.width / 2, hide.height / 2)
        verify(catalog.isHidden(1))
        tryCompare(sheet, "opened", false)
        mouseClick(tile, tile.width / 2, tile.height / 2, Qt.RightButton)
        tryCompare(sheet, "opened", true)
        compare(hide.text, "Unhide")
        mouseClick(uninstall, uninstall.width / 2, uninstall.height / 2)
        compare(catalog.uninstalled, 1)
        tryCompare(sheet, "opened", false)

        // Edit Application… opens the menu editor on it, and Search steps aside.
        const edit = findChild(launcher, "application-sheet-edit")
        mouseClick(tile, tile.width / 2, tile.height / 2, Qt.RightButton)
        tryCompare(sheet, "opened", true)
        verify(edit.visible)
        const closesBeforeEdit = controller.closes
        mouseClick(edit, edit.width / 2, edit.height / 2)
        compare(catalog.edited, 1)
        compare(controller.closes, closesBeforeEdit + 1)
        tryCompare(sheet, "opened", false)

        // With Shuffle's dock there, the sheet pins to it and then unpins.
        controller.dockPresent = true
        const pin = findChild(launcher, "application-sheet-pin")
        mouseClick(tile, tile.width / 2, tile.height / 2, Qt.RightButton)
        tryCompare(sheet, "opened", true)
        verify(pin.visible)
        compare(pin.text, "Pin to dock")
        mouseClick(pin, pin.width / 2, pin.height / 2)
        compare(controller.pinAsks, [[1, true]])
        tryCompare(sheet, "opened", false)
        mouseClick(tile, tile.width / 2, tile.height / 2, Qt.RightButton)
        tryCompare(sheet, "opened", true)
        compare(pin.text, "Unpin from dock")
        mouseClick(pin, pin.width / 2, pin.height / 2)
        compare(controller.pinAsks, [[1, true], [1, false]])
        tryCompare(sheet, "opened", false)
        controller.dockPresent = false
        controller.pinAsks = []
        controller.pinnedRows = []

        catalog.clear()
        catalog.hiddenSet = ({})
        catalog.softwareReady = false
        catalog.softwareAsked = false
        catalog.ran = []
        catalog.uninstalled = -1
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // Apps read again while it is open, as when an application is installed
    // or removed meanwhile, keeps the person's place: where Apps is scrolled
    // to, the application the keys chose, and an open sheet on its own
    // application. A sheet whose application has gone closes.
    function test_appsReadAgainKeepsThePlace() {
        controller.opened()
        for (let i = 0; i < 40; ++i)
            catalog.append({name: "App " + i, icon: "application-x-executable", appId: "app-" + i + ".desktop"})
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        wait(600)
        const grid = findChild(launcher, "application-grid")
        const lines = findChild(launcher, "application-lines")
        const query = findChild(launcher, "search-query")
        const sheet = findChild(launcher, "application-sheet")
        // Right in the search box moves its cursor, so the keys choose from
        // Search itself, as when the drawer has just opened.
        launcher.forceActiveFocus()
        verify(!query.activeFocus)
        keyClick(Qt.Key_Right)
        keyClick(Qt.Key_Right)
        keyClick(Qt.Key_Right)
        compare(grid.currentIndex, 2)
        lines.contentY = lines.originY + 120
        const top = lines.contentY
        // Installed meanwhile, ahead of the rest.
        catalog.insert(0, {name: "Aardvark", icon: "application-x-executable", appId: "aardvark.desktop"})
        verify(Math.abs(lines.contentY - top) < 0.5)
        compare(catalog.applicationId(grid.currentIndex), "app-2.desktop")
        lines.contentY = lines.originY
        tryVerify(function() { const chosen = findChild(grid, "application-tile-3"); return chosen && chosen.chosen })

        // The sheet keeps to its application as rows move.
        const tile = findChild(grid, "application-tile-5")
        mouseClick(tile, tile.width / 2, tile.height / 2, Qt.RightButton)
        tryCompare(sheet, "opened", true)
        compare(sheet.applicationId, "app-4.desktop")
        catalog.remove(0)
        compare(sheet.row, 4)
        verify(sheet.opened)
        // Removed meanwhile, it closes rather than act on another.
        catalog.remove(4)
        tryCompare(sheet, "opened", false)

        catalog.clear()
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // New folder is on Apps' actions sheet. It asks for applications; a
    // tap chooses one, and Make folder, from two, gathers them into a
    // folder that opens with its name ready. Esc or Cancel lets it go.
    function test_appsNewFolder() {
        controller.opened()
        for (let i = 0; i < 4; ++i) catalog.append({name: "App " + i, icon: "application-x-executable"})
        catalog.made = []
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        // No row of pills over the applications: they start under search.
        const grid = findChild(launcher, "application-grid")
        const field = findChild(launcher, "search-field")
        const gridTop = grid.mapToItem(launcher, 0, 0).y
        compare(gridTop, field.mapToItem(launcher, 0, field.height).y + 16)
        chooseAction("apps-actions", "apps-new-folder")
        verify(launcher.choosingFolder)
        tryCompare(findChild(launcher, "apps-actions"), "opened", false)
        // The choosing row takes the place over them meanwhile.
        verify(grid.mapToItem(launcher, 0, 0).y > gridTop)
        const make = findChild(launcher, "apps-folder-make")
        verify(make.visible && !make.enabled)
        const launchesBefore = controller.catalogActivated
        const tile = i => findChild(launcher, "application-tile-" + i)
        mouseClick(tile(0), tile(0).width / 2, tile(0).height / 2)
        verify(!make.enabled)
        mouseClick(tile(2), tile(2).width / 2, tile(2).height / 2)
        compare(launcher.folderPicks, ["app0", "app2"])
        verify(tile(0).picked && !tile(1).picked && tile(2).picked)
        compare(controller.catalogActivated, launchesBefore)
        verify(make.enabled)
        mouseClick(make, make.width / 2, make.height / 2)
        compare(catalog.made, ["app0", "app2"])
        verify(!launcher.choosingFolder)
        compare(launcher.renamingFolder, "made")
        launcher.renamingFolder = ""

        chooseAction("apps-actions", "apps-new-folder")
        verify(launcher.choosingFolder)
        launcher.forceActiveFocus()
        keyClick(Qt.Key_Escape)
        verify(!launcher.choosingFolder)
        verify(launcher.drawerOpen)
        chooseAction("apps-actions", "apps-new-folder")
        const cancel = findChild(launcher, "apps-folder-cancel")
        mouseClick(cancel, cancel.width / 2, cancel.height / 2)
        verify(!launcher.choosingFolder)

        catalog.clear()
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // An application dragged from Apps leaves as a carry, which the dock
    // takes as a pin; a tap still opens it.
    function test_applicationCarry() {
        controller.opened()
        for (let i = 0; i < 4; ++i) catalog.append({name: "App " + i, icon: "application-x-executable"})
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        wait(600)
        const grid = findChild(launcher, "application-grid")
        const tile = findChild(grid, "application-tile-2")
        controller.carriedApplication = -1
        mouseDrag(tile, tile.width / 2, tile.height / 2, 0, 120)
        tryCompare(controller, "carriedApplication", 2)
        const sheet = findChild(launcher, "launcher-sheet")
        compare(controller.carriedSheet.width, sheet.width)
        controller.carriedApplication = -1
        catalog.clear()
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // A folder is a single tile among Apps' applications that a tap or Enter
    // opens and closes in place, its applications on a line under its own;
    // its sheet renames it under its tile or removes it. An application's sheet puts it in a folder, or takes it out
    // of the one it is in. A folder carried leaves as one.
    // Folders close once done with: opening another closes the last,
    // starting an application closes them, and so does Search opening again.
    function test_foldersCloseAfterUse() {
        controller.opened()
        controller.catalogActivated = -1
        catalog.openSet = ({})
        catalog.append({name: "Games", icon: "", kind: "folder", isFolder: true, folderId: "f1", inFolder: ""})
        catalog.append({name: "Tools", icon: "", kind: "folder", isFolder: true, folderId: "f2", inFolder: ""})
        catalog.append({name: "App 0", icon: "application-x-executable", kind: "application", isFolder: false, folderId: "", inFolder: "f1"})
        catalog.append({name: "App 1", icon: "application-x-executable", kind: "application", isFolder: false, folderId: "", inFolder: "f2"})
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        launcher.toggleFolder(0)
        verify(catalog.openSet.f1)
        launcher.toggleFolder(1)
        verify(!catalog.openSet.f1)
        verify(catalog.openSet.f2)
        // Search opening again closes what was left open.
        controller.opened()
        wait(100)
        verify(!catalog.openSet.f2)
        // Starting an application from an open folder closes it.
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        launcher.toggleFolder(0)
        verify(catalog.openSet.f1)
        launcher.runCatalogApplication(2, "App 0")
        verify(!catalog.openSet.f1)
        catalog.clear()
        catalog.openSet = ({})
    }
    function test_folders() {
        controller.opened()
        controller.catalogActivated = -1
        catalog.openSet = ({})
        catalog.append({name: "Games", icon: "", kind: "folder", isFolder: true, folderId: "f1", inFolder: ""})
        for (let i = 0; i < 3; ++i) catalog.append({name: "App " + i, icon: "application-x-executable", kind: "application", isFolder: false, folderId: "", inFolder: i === 2 ? "f1" : ""})
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        wait(600)
        const grid = findChild(launcher, "application-grid")
        const header = () => findChild(grid, "apps-folder-0")
        verify(header().visible)
        verify(findChild(header(), "apps-folder-tile").visible)
        compare(grid.lines[0].rows[0], 0)
        verify(grid.lines.every(line => !line.member))
        mouseClick(header(), header().width / 2, header().height / 2)
        verify(catalog.openSet.f1)
        compare(controller.catalogActivated, -1)
        verify(launcher.drawerOpen)
        verify(grid.lines[0].rows.indexOf(3) < 0)
        verify(grid.lines[1].member)
        compare(JSON.stringify(grid.lines[1].rows), JSON.stringify([3]))
        mouseClick(header(), header().width / 2, header().height / 2)
        verify(!catalog.openSet.f1)
        // Enter on a chosen folder opens it too.
        launcher.forceActiveFocus()
        keyClick(Qt.Key_Down)
        compare(grid.currentIndex, 0)
        keyClick(Qt.Key_Return)
        verify(catalog.openSet.f1)
        compare(controller.catalogActivated, -1)
        compare(grid.currentIndex, 0)
        catalog.setFolderOpen("f1", false)

        // The folder's sheet.
        const folderSheet = findChild(launcher, "apps-folder-sheet")
        mouseClick(header(), header().width / 2, header().height / 2, Qt.RightButton)
        tryCompare(folderSheet, "opened", true)
        // Its looks, a paper folder for each kind, the one in use on a
        // plate; a tap or Right draws it in another, and the sheet stays.
        const looks = findChild(launcher, "apps-folder-looks")
        verify(looks.visible)
        compare(findChild(header(), "apps-folder-tile").source.toString().indexOf("paper-plain.svg") > 0, true)
        compare(folderSheet.kind, "plain")
        // A Repeater's looks are the row's children, not its objects'.
        const office = Array.from(looks.children).find(look => look.objectName === "apps-folder-look-office")
        compare(Array.from(looks.children).filter(look => look.objectName.startsWith("apps-folder-look-")).length, 9)
        mouseClick(office, office.width / 2, office.height / 2)
        compare(JSON.stringify(catalog.kindSet), JSON.stringify(["f1", "office"]))
        compare(folderSheet.kind, "office")
        verify(folderSheet.opened)
        keyClick(Qt.Key_Right)
        compare(JSON.stringify(catalog.kindSet), JSON.stringify(["f1", "graphics"]))
        const rename = findChild(launcher, "apps-folder-sheet-rename")
        mouseClick(rename, rename.width / 2, rename.height / 2)
        tryCompare(launcher, "renamingFolder", "f1")
        const name = findChild(header(), "apps-folder-name")
        tryCompare(name, "activeFocus", true)
        for (const letter of "play") keyClick(letter)
        keyClick(Qt.Key_Return)
        compare(catalog.renamed, ["f1", "play"])
        compare(launcher.renamingFolder, "")
        tryCompare(folderSheet, "opened", false)
        mouseClick(header(), header().width / 2, header().height / 2, Qt.RightButton)
        tryCompare(folderSheet, "opened", true)
        const remove = findChild(launcher, "apps-folder-sheet-remove")
        mouseClick(remove, remove.width / 2, remove.height / 2)
        compare(catalog.removed, "f1")
        tryCompare(folderSheet, "opened", false)

        // An application's sheet: Put in the folder, or Take out of it.
        const sheet = findChild(launcher, "application-sheet")
        const loose = findChild(grid, "application-tile-1")
        mouseClick(loose, loose.width / 2, loose.height / 2, Qt.RightButton)
        tryCompare(sheet, "opened", true)
        let putIn = null
        for (const line of sheet.contentItem.children) if (line.text === "Put in “Games”") putIn = line
        verify(putIn && putIn.visible)
        verify(!findChild(launcher, "application-sheet-take-out").visible)
        mouseClick(putIn, putIn.width / 2, putIn.height / 2)
        compare(catalog.putIn, [1, "f1"])
        tryCompare(sheet, "opened", false)
        const inside = findChild(grid, "application-tile-3")
        mouseClick(inside, inside.width / 2, inside.height / 2, Qt.RightButton)
        tryCompare(sheet, "opened", true)
        const takeOut = findChild(launcher, "application-sheet-take-out")
        verify(takeOut.visible)
        for (const line of sheet.contentItem.children) verify(line.text !== "Put in “Games”" || !line.visible)
        mouseClick(takeOut, takeOut.width / 2, takeOut.height / 2)
        compare(catalog.takenOut, 3)
        tryCompare(sheet, "opened", false)

        // Carried, the folder leaves as one.
        controller.carriedFolder = -1
        controller.carriedApplication = -1
        mouseDrag(header(), header().width / 2, header().height / 2, 0, 120)
        tryCompare(controller, "carriedFolder", 0)
        compare(controller.carriedApplication, -1)

        controller.carriedFolder = -1
        catalog.renamed = []
        catalog.removed = ""
        catalog.putIn = []
        catalog.takenOut = -1
        catalog.openSet = ({})
        catalog.clear()
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // A to Z is one run with no rows of its own, applications of different
    // letters sharing a line, and no letters down the edge: the arrow keys
    // start on its first application.
    // Apps' tiles come in four sizes, kept apart from Files': Ctrl with + or
    // −, Ctrl and the wheel, or a pinch; as many fit across as the width holds.
    function test_appsZoom() {
        controller.opened()
        for (let i = 0; i < 24; ++i) catalog.append({name: "App " + i, icon: "application-x-executable", kind: "application"})
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        const grid = findChild(launcher, "application-grid")
        catalog.tileSize = 1
        compare(grid.columns, Math.max(3, Math.floor(grid.width / 126)))
        const standard = grid.cellHeight
        const across = grid.columns
        launcher.forceActiveFocus()
        keyClick(Qt.Key_Minus, Qt.ControlModifier)
        compare(catalog.tileSize, 0)
        verify(grid.columns > across)
        verify(grid.cellHeight < standard)
        keyClick(Qt.Key_Equal, Qt.ControlModifier)
        keyClick(Qt.Key_Equal, Qt.ControlModifier)
        keyClick(Qt.Key_Equal, Qt.ControlModifier)
        keyClick(Qt.Key_Equal, Qt.ControlModifier)
        compare(catalog.tileSize, 3)
        verify(grid.columns < across)
        verify(grid.cellHeight > standard)
        keyClick(Qt.Key_0, Qt.ControlModifier)
        compare(catalog.tileSize, 1)
        // Ctrl and the wheel, a notch a size.
        const lines = findChild(launcher, "application-lines")
        mouseWheel(lines, lines.width / 2, lines.height / 2, 0, 120, Qt.NoButton, Qt.ControlModifier)
        compare(catalog.tileSize, 2)
        mouseWheel(lines, lines.width / 2, lines.height / 2, 0, -120, Qt.NoButton, Qt.ControlModifier)
        compare(catalog.tileSize, 1)
        // The − / + pill on the actions sheet, after the order; the sheet
        // stays open while it changes.
        const actions = openDrawerActions("apps-actions")
        const larger = findChild(launcher, "apps-size-larger")
        const smaller = findChild(launcher, "apps-size-smaller")
        mouseClick(larger, larger.width / 2, larger.height / 2)
        compare(catalog.tileSize, 2)
        mouseClick(smaller, smaller.width / 2, smaller.height / 2)
        mouseClick(smaller, smaller.width / 2, smaller.height / 2)
        compare(catalog.tileSize, 0)
        verify(!smaller.enabled)
        mouseClick(smaller, smaller.width / 2, smaller.height / 2)
        compare(catalog.tileSize, 0)
        verify(actions.opened)
        actions.close()
        catalog.tileSize = 1
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        catalog.clear()
    }
    function test_oneRun() {
        controller.opened()
        for (let i = 0; i < 4; ++i) catalog.append({name: "Apple " + i, icon: "application-x-executable", kind: "application"})
        for (let i = 0; i < 4; ++i) catalog.append({name: "Banana " + i, icon: "application-x-executable", kind: "application"})
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        const grid = findChild(launcher, "application-grid")
        verify(grid.lines.every(line => line.kind === "tiles"))
        verify(!findChild(launcher, "apps-jump-strip"))
        compare(grid.lines.length, Math.ceil(8 / grid.columns))
        launcher.forceActiveFocus()
        keyClick(Qt.Key_Down)
        compare(grid.currentIndex, 0)
        catalog.clear()
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // Most used and Newest installed have sections, each with a row of its
    // own, which the arrow keys pass over.
    function test_sections() {
        controller.opened()
        catalog.sortOrder = 2
        catalog.append({name: "Used today", icon: "", kind: "section"})
        for (let i = 0; i < 3; ++i) catalog.append({name: "Apple " + i, icon: "application-x-executable", kind: "application"})
        catalog.append({name: "Earlier", icon: "", kind: "section"})
        for (let i = 0; i < 3; ++i) catalog.append({name: "Banana " + i, icon: "application-x-executable", kind: "application"})
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        const grid = findChild(launcher, "application-grid")
        compare(grid.lines.filter(line => line.kind === "section").length, 2)
        verify(findChild(launcher, "apps-section-label"))
        verify(!findChild(grid, "application-tile-0"))
        launcher.forceActiveFocus()
        keyClick(Qt.Key_Down)
        compare(grid.currentIndex, 1)
        keyClick(Qt.Key_Down)
        compare(grid.currentIndex, 5)
        catalog.sortOrder = 0
        catalog.clear()
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    function test_browseAndSort_data() {
        return [{ tag: "standalone", guest: false }, { tag: "card-line", guest: true }]
    }
    function test_fileScopeToggle() {
        controller.opened()
        launcher.setDrawerOpen(false)
        const query = findChild(launcher, "search-query")
        query.text = "wi"
        const toggle = findChild(launcher, "file-scope-toggle")
        verify(toggle)
        results.allFiles = false
        mouseClick(toggle, toggle.width / 2, toggle.height / 2)
        compare(results.allFiles, true)
        mouseClick(toggle, toggle.width / 2, toggle.height / 2)
        compare(results.allFiles, false)
        query.text = ""
    }
    function test_cardFootprint() {
        const sheet = findChild(launcher, "launcher-sheet")
        verify(sheet)
        controller.guestMode = false
        // One size on every display: 840 wide, centred.
        tryCompare(sheet, "width", 840)
        compare(sheet.height, sheet.ownHeight)
        compare(sheet.x, 80)
        controller.guestMode = true
        tryCompare(sheet, "width", controller.guestWidth)
        compare(sheet.height, controller.guestHeight)
        tryCompare(sheet, "x", controller.guestX)
        controller.guestMode = false
    }
    function test_missingSelectionDoesNotSearchWeb() {
        controller.opened()
        launcher.setDrawerOpen(false)
        const query = findChild(launcher, "search-query")
        query.text = "missing destination"
        results.querying = false
        results.hasPinnedSelection = true
        results.pinnedRow = -1
        controller.webSearches = 0
        launcher.submit()
        compare(controller.webSearches, 0)
        query.text = ""
    }
    function test_freshSearchStartsAtTop() {
        controller.opened()
        launcher.setDrawerOpen(false)
        const query = findChild(launcher, "search-query")
        const list = findChild(launcher, "search-result-list")
        query.text = "window"
        for (let i = 0; i < 10; ++i)
            results.append({display: "Window " + i, decoration: "preferences-system-windows", subtext: "Settings"})
        list.forceLayout()
        list.currentIndex = 5
        list.positionViewAtIndex(5, ListView.Beginning)
        query.text = "wi"
        tryVerify(function() { return Math.abs(list.contentY - list.originY) < 0.5 })
        results.clear()
        query.text = ""
    }
    // An application's or a file's actions show under its row only while it
    // is highlighted, follow the highlight, and run from the keys or a tap.
    function test_actionsFollowHighlight() {
        controller.opened()
        launcher.setDrawerOpen(false)
        const query = findChild(launcher, "search-query")
        query.text = "fire"
        controller.actionsByRow = {
            0: [{label: "New Window", action: "app:0"}, {label: "New Private Window", action: "app:1"}],
            1: [{label: "Open With…", action: "open-with"}, {label: "Show in Folder", action: "show-in-folder"},
                {label: "Copy Path", action: "copy-path"}, {label: "Move to Trash", action: "trash"}]
        }
        results.append({display: "Firefox", decoration: "firefox", subtext: "Web browser"})
        results.append({display: "fireplace-plan.pdf", decoration: "application-pdf", subtext: "Documents"})
        const list = findChild(launcher, "search-result-list")
        list.currentIndex = 0
        launcher.selectedChildKey = ""
        tryCompare(findChild(launcher, "result-0"), "height", 56 + 2 * 32 + 2 + 6)
        compare(findChild(launcher, "result-1").height, 56)
        // Right goes in among the highlighted row's actions; Down goes
        // through them, then on to the next row, whose actions take their
        // place.
        verify(launcher.enterResultChildren())
        compare(launcher.selectedChildKey, launcher.childKey(controller.actionsByRow[0][0]))
        controller.actionRuns = []
        controller.closes = 0
        launcher.submit()
        compare(controller.actionRuns, ["0:app:0"])
        compare(controller.closes, 1)
        launcher.moveResultSelection(1)
        launcher.moveResultSelection(1)
        compare(list.currentIndex, 1)
        compare(launcher.selectedChildKey, "")
        tryCompare(findChild(launcher, "result-0"), "height", 56)
        tryCompare(findChild(launcher, "result-1"), "height", 56 + 4 * 32 + 3 * 2 + 6)
        // Show in Folder goes on in Files: Search stays and nothing failed.
        controller.actionResult = 0
        list.positionViewAtIndex(1, ListView.End)
        const show = findChild(launcher, "child-1-1")
        mouseClick(show, show.width / 2, show.height / 2)
        compare(controller.actionRuns, ["0:app:0", "1:show-in-folder"])
        compare(controller.closes, 1)
        compare(launcher.childLaunchFailed, false)
        // An action no longer there says so on its row.
        controller.actionResult = -1
        launcher.selectedChildKey = launcher.childKey(controller.actionsByRow[1][2])
        launcher.submit()
        compare(launcher.childLaunchFailed, true)
        controller.actionResult = 1
        controller.actionsByRow = ({})
        results.clear()
        query.text = ""
    }
    // A result and its actions are one stop for Down and Up; Right at the
    // end of the typed words goes in among the actions, and Left, or Up
    // from the first, comes back.
    function test_rightEntersResultActions() {
        controller.opened()
        launcher.setDrawerOpen(false)
        const query = findChild(launcher, "search-query")
        query.text = "fire"
        controller.actionsByRow = {
            0: [{label: "New Window", action: "app:0"}, {label: "New Private Window", action: "app:1"}]
        }
        results.append({display: "Firefox", decoration: "firefox", subtext: "Web browser"})
        results.append({display: "Firewall", decoration: "preferences-system", subtext: "Settings"})
        results.append({display: "fireworks.png", decoration: "image-png", subtext: "Pictures"})
        const list = findChild(launcher, "search-result-list")
        list.currentIndex = 0
        launcher.selectedChildKey = ""
        query.forceActiveFocus()
        query.cursorPosition = query.text.length
        tryVerify(() => findChild(launcher, "children-mark-0") !== null)
        const mark = findChild(launcher, "children-mark-0")
        verify(mark.visible)
        compare(mark.glyph, "chevron-right")
        // Down passes Firefox's actions by, and Up comes back to Firefox.
        keyClick(Qt.Key_Down)
        compare(list.currentIndex, 1)
        compare(launcher.selectedChildKey, "")
        keyClick(Qt.Key_Up)
        compare(list.currentIndex, 0)
        compare(launcher.selectedChildKey, "")
        // Right in the middle of the words moves the cursor, not the highlight.
        query.cursorPosition = 2
        keyClick(Qt.Key_Right)
        compare(query.cursorPosition, 3)
        compare(launcher.selectedChildKey, "")
        // Shift with Right keeps choosing words.
        query.cursorPosition = query.text.length
        keyClick(Qt.Key_Right, Qt.ShiftModifier)
        compare(launcher.selectedChildKey, "")
        keyClick(Qt.Key_Right)
        compare(launcher.selectedChildKey, launcher.childKey(controller.actionsByRow[0][0]))
        compare(mark.glyph, "chevron-left")
        keyClick(Qt.Key_Down)
        compare(launcher.selectedChildKey, launcher.childKey(controller.actionsByRow[0][1]))
        keyClick(Qt.Key_Left)
        compare(launcher.selectedChildKey, "")
        compare(list.currentIndex, 0)
        compare(query.cursorPosition, query.text.length)
        keyClick(Qt.Key_Right)
        keyClick(Qt.Key_Up)
        compare(launcher.selectedChildKey, "")
        compare(list.currentIndex, 0)
        // Down from the last action goes on to the next result.
        keyClick(Qt.Key_Right)
        keyClick(Qt.Key_Down)
        keyClick(Qt.Key_Down)
        compare(list.currentIndex, 1)
        compare(launcher.selectedChildKey, "")
        // A result with nothing under it has no mark, and Right moves nothing.
        verify(!findChild(launcher, "children-mark-1").visible)
        keyClick(Qt.Key_Right)
        compare(launcher.selectedChildKey, "")
        compare(list.currentIndex, 1)
        // Enter on an action does it.
        list.currentIndex = 0
        launcher.searchResults.pinSelection(0)
        keyClick(Qt.Key_Right)
        keyClick(Qt.Key_Down)
        controller.actionRuns = []
        keyClick(Qt.Key_Return)
        compare(controller.actionRuns, ["0:app:1"])
        controller.actionsByRow = ({})
        results.clear()
        query.text = ""
    }
    // After what was found, the web line searches the web on a tap; Enter
    // still opens the highlighted row.
    function test_webLineAfterResults() {
        controller.opened()
        launcher.setDrawerOpen(false)
        const query = findChild(launcher, "search-query")
        query.text = "shovel"
        results.append({display: "Shovel Point.jpg", decoration: "image-jpeg", subtext: "Pictures"})
        const line = findChild(launcher, "web-after-results")
        tryCompare(line, "visible", true)
        controller.webSearches = 0
        controller.webChosen = []
        mouseClick(line, line.width / 2, line.height / 2)
        compare(controller.webSearches, 1)
        compare(controller.webChosen, [true])
        results.launches = 0
        controller.activationResult = 0
        launcher.submit()
        compare(controller.webSearches, 1)
        compare(results.launches, 1)
        controller.activationResult = 1
        results.clear()
        tryCompare(line, "visible", false)
        query.text = ""
    }
    // Only documents with the words somewhere inside them: Enter searches
    // the web, unless a row was chosen first.
    function test_enterGoesToWebPastInsideMatches() {
        controller.opened()
        launcher.setDrawerOpen(false)
        const query = findChild(launcher, "search-query")
        query.text = "timberwolves schedule"
        results.append({display: "season-notes.pdf", decoration: "application-pdf", subtext: "Documents"})
        results.insideOnly = true
        controller.webSearches = 0
        controller.webChosen = []
        results.launches = 0
        launcher.submit()
        compare(controller.webSearches, 1)
        compare(controller.webChosen, [true])
        compare(results.launches, 0)
        results.insideOnly = false
        controller.activationResult = 0
        launcher.submit()
        compare(controller.webSearches, 1)
        compare(results.launches, 1)
        controller.activationResult = 1
        results.clear()
        query.text = ""
    }
    function test_webFallbackWaitsForLocalSearch() {
        controller.opened()
        controller.webSearches = 0
        const query = findChild(launcher, "search-query")
        query.text = "unmatched example"
        results.querying = true
        launcher.submit()
        compare(controller.webSearches, 0)
        results.querying = false
        compare(controller.webSearches, 1)
        query.text = ""
        launcher.submit()
        compare(controller.webSearches, 1)
    }
    // A found application's sheet uninstalls it; other results have none.
    function test_resultSheetUninstalls() {
        controller.opened()
        const query = findChild(launcher, "search-query")
        query.text = "vlc"
        results.launches = 0
        results.append({display: "VLC media player", decoration: "vlc", subtext: "Application", applicationId: "vlc.desktop"})
        results.append({display: "vlc-notes.txt", decoration: "text-plain", subtext: "Document"})
        catalog.removable = ["vlc.desktop"]
        tryVerify(function() { return findChild(launcher, "result-1") !== null })
        const sheet = findChild(launcher, "result-sheet")
        const app = findChild(launcher, "result-0")
        const file = findChild(launcher, "result-1")
        verify(!sheet.opened)
        mouseClick(file, file.width / 2, 31, Qt.RightButton)
        wait(100)
        verify(!sheet.opened)
        mouseClick(app, app.width / 2, 31, Qt.RightButton)
        tryCompare(sheet, "opened", true)
        verify(catalog.softwareAsked)
        compare(results.launches, 0)
        const uninstall = findChild(launcher, "result-sheet-uninstall")
        const closes = controller.closes
        mouseClick(uninstall, uninstall.width / 2, uninstall.height / 2)
        compare(catalog.uninstalledApplication, "vlc.desktop")
        compare(controller.closes, closes + 1)
        tryCompare(sheet, "opened", false)
        // A hold opens it too, and opens nothing else.
        const touch = touchEvent(launcher)
        touch.press(0, app, app.width / 2, 31).commit()
        wait(700)
        touch.release(0, app, app.width / 2, 31).commit()
        tryCompare(sheet, "opened", true)
        compare(results.launches, 0)
        sheet.close()
        tryCompare(sheet, "opened", false)
        // An application nothing can uninstall has no sheet.
        catalog.removable = []
        mouseClick(app, app.width / 2, 31, Qt.RightButton)
        wait(100)
        verify(!sheet.opened)
        catalog.uninstalledApplication = ""
        catalog.softwareAsked = false
        results.clear()
        query.text = ""
    }
    // Opened by its key, Search is ready to type with the cursor in the
    // field; by its button, nothing takes the cursor, so no keys rise.
    function test_openedToType() {
        const query = findChild(launcher, "search-query")
        controller.toType = true
        controller.opened()
        verify(query.activeFocus)
        keyClick("k")
        compare(query.text, "k")
        controller.toType = false
        controller.opened()
        verify(!query.activeFocus)
        compare(query.text, "")
    }
    // Typed in Kadunce's Spread: Search opens with what was typed in the
    // field, and what arrives once it shows goes after it, in order.
    function test_typedInSpread() {
        const query = findChild(launcher, "search-query")
        controller.toType = true
        controller.typed = "f"
        controller.aboutToOpen()
        controller.opened()
        compare(query.text, "f")
        compare(controller.typed, "")
        verify(query.activeFocus)
        controller.typedAhead("i")
        compare(query.text, "fi")
        keyClick("l")
        compare(query.text, "fil")
        controller.toType = false
        controller.opened()
        compare(query.text, "")
    }
    // The pointer moving onto a result chooses it, so one row is lit; a
    // pointer resting still chooses nothing as results come in under it.
    function test_pointerChoosesItsRow() {
        controller.opened()
        findChild(launcher, "search-query").text = "kden"
        results.append({display: "Kdenlive", decoration: "kdenlive", subtext: "Video Editor"})
        results.append({display: "kdenlive-slide.svg", decoration: "image-svg+xml", subtext: "~/icons"})
        tryVerify(() => findChild(launcher, "result-1") !== null)
        const list = findChild(launcher, "search-result-list")
        list.currentIndex = 0
        const second = findChild(launcher, "result-1")
        mouseMove(second, 40, 20)
        mouseMove(second, 60, 24)
        tryCompare(list, "currentIndex", 1)
        verify(Qt.colorEqual(findChild(list, "parent-highlight-0").color, "transparent"))
        results.clear()
    }
    // Open With is the label over a file's actions: the keys pass it by and
    // it never lights; the pointer moving onto an action chooses it, and its
    // pill hugs its words.
    function test_fileActionsUnderTheirLabel() {
        controller.opened()
        launcher.setDrawerOpen(false)
        const query = findChild(launcher, "search-query")
        query.text = "kdec"
        controller.actionsByRow = {
            0: [{label: "Open With…", action: "open-with"}, {label: "Show in Folder", action: "show-in-folder"},
                {label: "Copy Path", action: "copy-path"}, {label: "Move to Trash", action: "trash"}]
        }
        results.append({display: "kdeconnect.svg", decoration: "image-svg+xml", subtext: "~/icons"})
        const list = findChild(launcher, "search-result-list")
        list.currentIndex = 0
        launcher.selectedChildKey = ""
        tryVerify(() => findChild(launcher, "child-0-3") !== null)
        verify(launcher.enterResultChildren())
        compare(launcher.selectedChildKey, launcher.childKey(controller.actionsByRow[0][1]))
        verify(!findChild(launcher, "child-0-0").chosen)
        launcher.moveResultSelection(-1)
        compare(launcher.selectedChildKey, "")
        // Set in from the result's name.
        list.positionViewAtIndex(0, ListView.End)
        wait(50)
        const copy = findChild(launcher, "child-0-2")
        verify(copy.mapToItem(list, 0, 0).x > 56)
        mouseMove(copy, 30, copy.height / 2)
        mouseMove(copy, 40, copy.height / 2)
        tryCompare(launcher, "selectedChildKey", launcher.childKey(controller.actionsByRow[0][2]))
        verify(copy.chosen)
        verify(!findChild(launcher, "result-key-0").shown)
        const pill = findChild(launcher, "child-pill-0-2")
        verify(pill.width < copy.width / 2)
        // A tap on the label still opens the applications for the file.
        controller.actionResult = 0
        controller.actionRuns = []
        const label = findChild(launcher, "child-0-0")
        mouseClick(label, 20, label.height / 2)
        compare(controller.actionRuns, ["0:open-with"])
        // Crossing the result below on the way to the actions leaves them;
        // resting on it a moment gives it the highlight.
        results.append({display: "kdeconnect.png", decoration: "image-png", subtext: "~/icons"})
        tryVerify(() => findChild(launcher, "result-1") !== null)
        list.positionViewAtIndex(1, ListView.End)
        wait(50)
        const below = findChild(launcher, "result-1")
        mouseMove(below, 30, 20)
        mouseMove(below, 40, 22)
        compare(list.currentIndex, 0)
        tryCompare(list, "currentIndex", 1)
        controller.actionResult = 1
        controller.actionsByRow = ({})
        results.clear()
        query.text = ""
    }
    // A press on a result below one whose actions show moves nothing: the
    // actions stay until the tap ends, so the release lands on the row that
    // was pressed, and that row opens.
    function test_pressBelowActionsOpensThatRow() {
        controller.opened()
        launcher.setDrawerOpen(false)
        const query = findChild(launcher, "search-query")
        query.text = "kdec"
        controller.actionsByRow = {
            0: [{label: "Open With…", action: "open-with"}, {label: "Show in Folder", action: "show-in-folder"},
                {label: "Copy Path", action: "copy-path"}, {label: "Move to Trash", action: "trash"}]
        }
        results.append({display: "kdeconnect.svg", decoration: "image-svg+xml", subtext: "~/icons"})
        results.append({display: "kdeconnect.png", decoration: "image-png", subtext: "~/icons"})
        const list = findChild(launcher, "search-result-list")
        list.currentIndex = 0
        launcher.selectedChildKey = ""
        tryVerify(() => findChild(launcher, "child-0-3") !== null)
        tryVerify(() => findChild(launcher, "result-1") !== null)
        const below = findChild(launcher, "result-1")
        const before = below.mapToItem(launcher, 0, 0).y
        controller.activatedRow = -1
        mousePress(below, 40, 20)
        compare(list.currentIndex, 0)
        compare(below.mapToItem(launcher, 0, 0).y, before)
        mouseRelease(below, 40, 20)
        compare(list.currentIndex, 1)
        compare(controller.activatedRow, 1)
        controller.actionsByRow = ({})
        results.clear()
        query.text = ""
    }
    function test_bluetoothChildrenCollapse() {
        controller.opened()
        controller.bluetoothResult = true
        const query = findChild(launcher, "search-query")
        query.text = "bluetooth"
        results.append({display: "Bluetooth", decoration: "preferences-system-bluetooth", subtext: "Settings"})
        controller.bluetoothContext.connectedDevices = ["Headphones", "Keyboard"]
        controller.relatedRevision++
        tryVerify(function() { return findChild(launcher, "result-0") !== null })
        const result = findChild(launcher, "result-0")
        tryCompare(result, "height", 56 + 2 * 32 + 2 + 6)
        // The raised key holds the setting's own row, not its detail rows.
        const highlight = findChild(launcher, "parent-highlight-0")
        compare(highlight.height, 56)
        const list = findChild(launcher, "search-result-list")
        list.currentIndex = 0
        launcher.selectedChildKey = ""
        const panel = findChild(launcher, "result-panel-0")
        const key = findChild(launcher, "result-key-0")
        verify(panel.visible)
        compare(panel.height, result.height)
        verify(key.shown)
        verify(launcher.enterResultChildren())
        compare(launcher.selectedChildKey, launcher.childKey(controller.relatedItems(0)[0]))
        // Gone in, the setting's row gives up its key; the panel stays.
        verify(!key.shown)
        verify(panel.visible)
        launcher.moveResultSelection(1)
        compare(launcher.selectedChildKey, launcher.childKey(controller.relatedItems(0)[1]))
        launcher.moveResultSelection(-1)
        compare(launcher.selectedChildKey, launcher.childKey(controller.relatedItems(0)[0]))
        controller.activationResult = 0
        results.launches = 0
        launcher.submit()
        compare(results.launches, 1)
        compare(launcher.childLaunchFailed, false)
        compare(findChild(launcher, "child-options"), null)
        launcher.moveResultSelection(-1)
        compare(launcher.selectedChildKey, "")
        // The modes take room above, so a short sheet may scroll to show
        // the whole of the result.
        list.positionViewAtIndex(0, ListView.End)
        const child = findChild(launcher, "child-0-1")
        mouseClick(child, child.width / 2, child.height / 2)
        compare(results.launches, 2)
        compare(controller.activatedRow, 0)
        results.launchSucceeds = false
        launcher.submit()
        compare(launcher.childLaunchFailed, true)
        results.launchSucceeds = true
        controller.activationResult = 1
        controller.bluetoothContext.connectedDevices = []
        controller.relatedRevision++
        tryCompare(result, "height", 56)
        results.clear()
        controller.bluetoothResult = false
        query.text = ""
    }
    function test_bridgeLossRecoversSearch() {
        controller.closes = 0
        controller.guestMode = true
        controller.opened()
        launcher.applicationLaunchPending = true
        launcher.launchingApplication = "Example"
        controller.guestMode = false
        controller.guestBridgeLost()
        compare(launcher.applicationLaunchPending, false)
        compare(launcher.launchingApplication, "")
        compare(launcher.guestExiting, false)
        compare(controller.closes, 0)
    }
    function test_expandedDrawerReturnsCompact() {
        const sheet = findChild(launcher, "launcher-sheet")
        launcher.setDrawerOpen(true)
        // A drawer opens at Search's size; Expand fills the screen.
        compare(controller.drawerExpanded, false)
        controller.setDrawerExpanded(true, true)
        tryCompare(sheet, "width", 980)
        // Above a dock, as above any edge, it keeps the cards' 10 px gutter.
        tryCompare(sheet, "height", 720)
        compare(sheet.y + sheet.height, 730)
        compare(controller.drawerExpanded, true)
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        const back = findChild(launcher, "home-dot")
        verify(back && back.visible && back.enabled)
        const header = findChild(launcher, "drawer-header")
        const search = findChild(launcher, "search-field")
        const grid = findChild(launcher, "application-grid")
        compare(header.y,0)
        // Search keeps its place over the drawer, and the applications start
        // under it: their actions are on the sheet from search.
        compare(search.y,0)
        compare(grid.y-search.y-search.height,16)
        compare(grid.y, 44+16)
        const closesBefore = controller.closes
        mouseClick(back, back.width / 2, back.height / 2)
        tryCompare(launcher, "drawerOpen", false)
        compare(controller.closes, closesBefore)
        tryCompare(sheet, "width", 840)
        tryCompare(sheet, "height", sheet.ownHeight)
        compare(controller.drawerExpanded, false)
    }
    function test_expandedDrawerWithoutLocalDock() {
        const original=controller.availableArea
        controller.availableArea=Qt.rect(0,0,launcher.width,launcher.height)
        launcher.setDrawerOpen(true,"files")
        controller.setDrawerExpanded(true,true)
        const sheet=findChild(launcher,"launcher-sheet")
        tryCompare(sheet,"height",launcher.height-20)
        compare(sheet.y,10)
        compare(launcher.height-sheet.y-sheet.height,10)
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
        controller.availableArea=original
    }
    // Expand moves only the sheet's edge: what it holds is laid out at the
    // size it is going to from the first frame, so the applications are
    // laid out once each way rather than on every frame of the motion.
    SignalSpy { id: gridColumns; signalName: "columnsChanged" }
    function test_expandLaysOutOnce() {
        const sheet = findChild(launcher, "launcher-sheet")
        const content = findChild(launcher, "launcher-content")
        const grid = findChild(launcher, "application-grid")
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        waitForOpen()
        compare(content.width, 840 - 48)
        gridColumns.target = grid
        gridColumns.clear()
        controller.setDrawerExpanded(true, true)
        tryVerify(function() { return launcher.sheetResizing }, 1000)
        verify(sheet.width < 980)
        compare(content.width, 980 - 48)
        compare(content.height, 720 - 48 - launcher.modeRowReach)
        compare(gridColumns.count, 1)
        // The field alone spans what shows of the sheet, so its ends stay
        // in view.
        const field = findChild(launcher, "search-field")
        verify(field.width <= sheet.width - 48 + 0.5)
        compare(field.x, 0)
        tryCompare(sheet, "width", 980)
        compare(field.width, 980 - 48)
        tryCompare(sheet, "height", 720)
        waitForOpen()
        compare(gridColumns.count, 1)
        controller.setDrawerExpanded(false, true)
        tryVerify(function() { return launcher.sheetResizing }, 1000)
        verify(sheet.width > 840)
        compare(content.width, 840 - 48)
        tryCompare(sheet, "width", 840)
        waitForOpen()
        compare(gridColumns.count, 2)
        gridColumns.target = null
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }
    // Before anything is typed, the applications and the files used lately
    // sit under search in two labelled sections, eight of each: the
    // applications in a row, the files as cards in two rows of four. Search
    // keeps the size it first had, centred under the modes.
    function test_firstRow() {
        launcher.fileBrowser = filesMock
        fillRecent(20)
        controller.opened()
        waitForOpen()
        const modes = findChild(launcher, "mode-row")
        const dot = findChild(launcher, "home-dot")
        const row = findChild(launcher, "first-row")
        const field = findChild(launcher, "search-field")
        const apps = findChild(launcher, "apps-pill")
        const files = findChild(launcher, "files-pill")
        const close = findChild(launcher, "window-close")
        const sheet = findChild(launcher, "launcher-sheet")
        verify(modes.visible && dot.visible && apps.visible && files.visible)
        verify(dot.selected && !apps.selected && !files.selected)
        // The modes lead, above the field, in one row from the left; the
        // window's Close ends it alone, and Expand waits for a drawer.
        const top = item => item.mapToItem(launcher, 0, 0).y
        const left = item => item.mapToItem(launcher, 0, 0).x
        const right = item => item.mapToItem(launcher, item.width, 0).x
        verify(top(dot) + dot.height <= top(field))
        compare(top(apps), top(dot))
        compare(top(files), top(dot))
        verify(left(dot) < left(apps) && left(apps) < left(files))
        verify(close.visible && right(files) < left(close))
        verify(!findChild(launcher, "window-expand").visible)
        verify(!findChild(launcher, "window-pop-out").visible)
        compare(field.y, 0)
        compare(field.height, 44)
        // The field holds the row's edges: the dot's pill starts on its left
        // edge, and it runs to the right edge as Close does.
        compare(field.width, field.parent.width)
        compare(Math.round(left(dot) + (dot.width - 40) / 2), Math.round(left(field)))
        verify(right(close) <= right(field) + 1)
        // Both on, it rests at its largest size, 704, which a short screen
        // trims; Recent files scroll inside what is left.
        verify(!sheet.medium)
        compare(sheet.universalHeight, 704)
        compare(sheet.height, Math.min(704, controller.availableArea.height - 40))
        compare(sheet.height, sheet.fullHeight)
        verify(row.visible)
        compare(row.sections, 2)
        compare(row.y - field.y - field.height, 24)
        verify(findChild(launcher, "recent-apps").visible && findChild(launcher, "recent-files").visible)
        verify(findChild(launcher, "recent-apps-see-all").visible && findChild(launcher, "recent-files-see-all").visible)
        // Eight applications along one row, each its share of the width.
        compare(row.appColumns, 8)
        const first = findChild(launcher, "recent-0")
        for (let i = 0; i < 10; ++i)
            compare(findChild(launcher, "recent-" + i).visible, i < 8)
        compare(first.height, 116)
        compare(findChild(launcher, "recent-1").x - first.x, row.appWidth)
        compare(findChild(launcher, "recent-7").y, first.y)
        // Eight files as cards in two rows of four, under their heading.
        compare(row.fileColumns, 4)
        compare(row.fileRows, 2)
        for (let i = 10; i < 20; ++i)
            compare(findChild(launcher, "recent-" + i).visible, i < 18)
        const card = findChild(launcher, "recent-10")
        const nextCard = findChild(launcher, "recent-11")
        const below = findChild(launcher, "recent-14")
        compare(card.x, 0)
        compare(nextCard.x - card.x - card.width, 12)
        compare(below.x, card.x)
        compare(below.y - card.y - card.height, 12)
        verify(card.y > first.y + first.height)
        verify(below.y + below.height <= row.contentHeight + 0.5)
        // Typing hands the room to the results, and clearing brings it back;
        // the modes and search stay.
        const query = findChild(launcher, "search-query")
        query.text = "x"
        tryCompare(row, "opacity", 0)
        verify(modes.visible && apps.visible)
        compare(field.y, 0)
        query.text = ""
        tryCompare(row, "opacity", 1)
    }
    // What is on sets how tall Search rests, as Settings' map shows it: the
    // field alone 148, Recent apps 328, Recent files 524, both its largest.
    // Typing gives the sheet its full height, still centred.
    // Floating, Search rests no higher than a maximized window's top rows
    // reach, 95 below the top of the room, where its centred place is higher.
    // Typing grows it downward from there and the field stays where it is;
    // what does not fit above the bottom of the room scrolls inside. A lower
    // centred place, and Expand, are unchanged.
    function test_restsBelowTheTop() {
        launcher.fileBrowser = filesMock
        fillRecent(20)
        launcher.restingClear = 95
        controller.opened()
        waitForOpen()
        const sheet = findChild(launcher, "launcher-sheet")
        const field = findChild(launcher, "search-field")
        const query = findChild(launcher, "search-query")
        const area = controller.availableArea
        // Both sections: centred, it would stand 20 down; it rests at 95.
        verify(sheet.centredTop < 95)
        tryCompare(sheet, "y", area.y + 95)
        // It ends as far above the screen's bottom as it starts below its
        // top, and what does not fit scrolls.
        tryCompare(sheet, "height", Math.min(area.y + area.height - 10, launcher.height - sheet.y) - sheet.y)
        compare(launcher.height - sheet.y - sheet.height, sheet.y)
        const fieldY = field.mapToItem(null, 0, 0).y
        const rests = sheet.height
        // Typing and a mode end on the same line, the field where it was.
        query.text = "x"
        wait(300)
        compare(sheet.height, rests)
        compare(sheet.y, area.y + 95)
        compare(field.mapToItem(null, 0, 0).y, fieldY)
        query.text = ""
        launcher.setDrawerOpen(true)
        tryCompare(launcher, "drawerProgress", 1)
        compare(sheet.y + sheet.height, launcher.height - sheet.y)
        // Expand still fills the screen.
        controller.setDrawerExpanded(true, true)
        tryCompare(sheet, "y", area.y + 10)
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        controller.drawerExpanded = false
        // The field alone rests where the working size would stand, so
        // a tab only ever grows it downward.
        launcher.recentApps = false
        launcher.recentFiles = false
        tryCompare(sheet, "height", 2 * 24 + 56 + 44)
        compare(sheet.y, area.y + 95)
        launcher.recentApps = true
        launcher.recentFiles = true
        launcher.restingClear = 0
    }
    function test_tabsTakeWorkingSize() {
        launcher.fileBrowser = filesMock
        fillRecent(20)
        controller.opened()
        waitForOpen()
        const sheet = findChild(launcher, "launcher-sheet")
        const query = findChild(launcher, "search-query")
        const field = findChild(launcher, "search-field")
        const working = Math.min(controller.availableArea.height - 40, sheet.universalHeight)
        // Whatever the first screen shows, typing and the tabs take one
        // working size, and the field stays where it rests.
        for (const sections of [[false, false], [true, false], [false, true], [true, true]]) {
            launcher.recentApps = sections[0]
            launcher.recentFiles = sections[1]
            wait(300)
            const fieldY = field.mapToItem(null, 0, 0).y
            compare(sheet.fullHeight, working)
            query.text = "x"
            tryCompare(sheet, "height", working)
            compare(field.mapToItem(null, 0, 0).y, fieldY)
            query.text = ""
            launcher.setDrawerOpen(true, "files")
            tryCompare(launcher, "drawerProgress", 1)
            tryCompare(sheet, "height", working)
            compare(field.mapToItem(null, 0, 0).y, fieldY)
            launcher.setDrawerOpen(false)
            tryCompare(launcher, "drawerProgress", 0)
        }
        // Ask keeps the height of what it holds, up to the working size.
        compare(sheet.helpersMedium, Math.min(sheet.universalHeight, 2 * 24 + 56 + 44 + findChild(launcher, "helpers-row").gap
            + findChild(launcher, "helpers-row").naturalHeight))
        launcher.recentApps = true
        launcher.recentFiles = true
    }
    function test_firstRowSections() {
        launcher.fileBrowser = filesMock
        fillRecent(20)
        controller.opened()
        waitForOpen()
        const row = findChild(launcher, "first-row")
        const sheet = findChild(launcher, "launcher-sheet")
        const field = findChild(launcher, "search-field")
        const query = findChild(launcher, "search-query")
        const area = controller.availableArea
        const small = 2 * 24 + 56 + 44
        launcher.recentFiles = false
        tryCompare(sheet, "height", 328)
        verify(findChild(launcher, "recent-0").visible)
        verify(!findChild(launcher, "recent-files").visible)
        // With something under the field, it rests where its full height is
        // centred: typing grows it downward and the field stays where it is.
        const restingY = sheet.y
        const fieldY = field.mapToItem(null, 0, 0).y
        verify(restingY < area.y + Math.round((area.height - sheet.height) / 2))
        compare(restingY, area.y + Math.round((area.height - sheet.fullHeight) / 2))
        query.text = "x"
        tryCompare(sheet, "height", sheet.fullHeight)
        compare(sheet.y, restingY)
        compare(field.mapToItem(null, 0, 0).y, fieldY)
        query.text = ""
        tryCompare(sheet, "height", 328)
        compare(sheet.y, restingY)
        launcher.recentFiles = true
        launcher.recentApps = false
        tryCompare(sheet, "height", 524)
        verify(!findChild(launcher, "recent-apps").visible)
        verify(findChild(launcher, "recent-10").visible)
        compare(findChild(launcher, "recent-10").y, 40)
        launcher.recentFiles = false
        tryCompare(sheet, "height", small)
        compare(row.sections, 0)
        tryCompare(field, "y", 0)
        // The field alone rests where its working size is centred, and
        // typing grows it downward: the field never moves.
        const full = sheet.fullHeight
        const centred = height => area.y + Math.round((area.height - height) / 2)
        compare(sheet.y, centred(full))
        query.text = "x"
        tryCompare(sheet, "height", full)
        compare(sheet.y, centred(full))
        query.text = ""
        tryCompare(sheet, "height", small)
        compare(sheet.y, centred(full))
        // Opening again after typing, it is at once where and as tall as it
        // rests: nothing drops in from where it closed.
        query.text = "x"
        tryCompare(sheet, "height", full)
        controller.opened()
        compare(sheet.height, small)
        compare(sheet.y, centred(full))
        tryCompare(launcher, "sheetSettled", true)
        // A drawer gives it its full height too.
        launcher.setDrawerOpen(true)
        tryCompare(sheet, "height", full)
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        tryCompare(sheet, "height", small)
    }
    // What was used lately arrives as one group; typing sends it away, and
    // clearing the field brings it back.
    function test_firstRowArrivesInTurn() {
        launcher.fileBrowser = filesMock
        fillRecent(3)
        controller.opened()
        const row = findChild(launcher, "first-row")
        const recent = findChild(launcher, "recent-0")
        tryCompare(row, "arrival", 1)
        compare(recent.reveal, 1)
        const query = findChild(launcher, "search-query")
        query.text = "x"
        tryCompare(row, "rest", 0)
        query.text = ""
        tryVerify(function() { return recent.reveal < 1 }, 1000)
        tryCompare(row, "arrival", 1)
        compare(row.rest, 1)
    }
    // A narrower sheet shows fewer applications and fewer columns of files,
    // rather than smaller ones.
    function test_firstRowNarrow() {
        launcher.fileBrowser = filesMock
        fillRecent(20)
        controller.availableArea = Qt.rect(0, 0, 640, 740)
        controller.opened()
        waitForOpen()
        const row = findChild(launcher, "first-row")
        tryCompare(row, "appColumns", Math.floor(row.width / 72))
        verify(row.appColumns < 8)
        compare(row.fileColumns, Math.max(2, Math.min(4, Math.floor((row.width + 12) / 148))))
        compare(findChild(launcher, "recent-" + row.appColumns).visible, false)
        verify(row.appWidth >= 72)
        verify(row.fileWidth >= 136)
        verify(findChild(launcher, "apps-pill").visible && findChild(launcher, "files-pill").visible)
        controller.availableArea = Qt.rect(0, 0, 1000, 740)
    }
    // With both sections on and nothing used lately, each says so in one
    // row, and filling the record that far keeps Search's size.
    function test_firstRowWithNothingUsed() {
        launcher.fileBrowser = filesMock
        controller.opened()
        waitForOpen()
        const row = findChild(launcher, "first-row")
        const field = findChild(launcher, "search-field")
        const sheet = findChild(launcher, "launcher-sheet")
        compare(row.offered, 0)
        const rests = sheet.height
        // The field 148, Recent apps 24 + 156, one row of files 24 + 190.
        compare(rests, Math.min(542, controller.availableArea.height - 40))
        compare(field.y, 0)
        verify(findChild(launcher, "recent-apps-empty").visible)
        verify(findChild(launcher, "recent-files-empty").visible)
        fillRecent(4)
        verify(!findChild(launcher, "recent-apps-empty").visible)
        verify(!findChild(launcher, "recent-files-empty").visible)
        compare(sheet.height, rests)
    }
    // Output Browser's favorites and shelves rest under Recent apps, each
    // a section of its own, and leave with the browser.
    function test_savedSitesSections() {
        fillRecent(4)
        launcher.recentFiles = false
        launcher.savedSites = savedStub
        controller.opened()
        waitForOpen()
        const row = findChild(launcher, "first-row")
        tryCompare(row, "sections", 3)
        const favoritesHead = findChild(launcher, "saved-favorites-head")
        const shelves = findChild(launcher, "saved-shelves")
        verify(favoritesHead.visible && shelves.visible)
        // Recent apps, then Favorites, then Shelves, a section apart.
        compare(favoritesHead.y, 40 + 116 + 24)
        // Floating, the few favorites take one row of pills; five shelves
        // take two rows of cards.
        compare(findChild(launcher, "saved-favorites").rowsUsed, 1)
        compare(shelves.y, favoritesHead.y + 40 + 52 + 24)
        compare(shelves.height, 40 + 150 + 12 + 150)
        // Five shelves fit one page of eight: no dots.
        verify(!findChild(launcher, "saved-shelf-dots").visible)
        // Each off by its setting.
        launcher.savedFavorites = false
        tryCompare(row, "sections", 2)
        verify(!favoritesHead.visible)
        compare(shelves.y, 40 + 116 + 24)
        launcher.savedFavorites = true
        launcher.savedShelves = false
        tryCompare(row, "sections", 2)
        verify(!shelves.visible)
        launcher.savedShelves = true
        // Without the browser, or with nothing saved, neither shows.
        savedStub.available = false
        tryCompare(row, "sections", 1)
        savedStub.available = true
        savedStub.favorites = []
        savedStub.shelves = []
        tryCompare(row, "sections", 1)
        savedStub.reset()
        tryCompare(row, "sections", 3)
        // Settings may put them anywhere; one it does not name keeps its place.
        launcher.sectionOrder = ["shelves", "apps"]
        compare(row.order.join(","), "shelves,apps,favorites,files")
        compare(shelves.y, 0)
        launcher.sectionOrder = []
        compare(row.order.join(","), "apps,favorites,shelves,files")
    }

    // Floating, shelves a row holds take one row of cards, and an opened
    // shelf keeps that room; in Spread they keep two rows.
    function test_savedShelvesFitted() {
        fillRecent(4)
        savedStub.shelves = savedStub.shelves.slice(0, 2)
        launcher.savedSites = savedStub
        controller.opened()
        waitForOpen()
        const shelves = findChild(launcher, "saved-shelves")
        tryCompare(shelves, "cardRows", 1)
        compare(shelves.height, 40 + 150)
        controller.guestMode = true
        controller.opened()
        waitForOpen()
        tryCompare(shelves, "cardRows", 2)
        // One row of favorites takes just that row in Spread too.
        compare(findChild(launcher, "saved-favorites").rowsUsed, 1)
        compare(findChild(launcher, "first-row").favoritesHeight, 52)
        controller.guestMode = false
        savedStub.reset()
    }

    // Floating, the field, the headings, Favorites and the apps share the
    // field's left and right edges; Spread keeps its own inset.
    function test_sharedEdges() {
        fillRecent(16)
        launcher.savedSites = savedStub
        controller.opened()
        waitForOpen()
        const row = findChild(launcher, "first-row")
        tryCompare(row, "favoritesInset", row.appIconInset)
        const first = findChild(launcher, "recent-0")
        const last = findChild(launcher, "recent-" + (row.appColumns - 1))
        const favorites = findChild(launcher, "saved-favorites")
        const icon = 56
        fuzzyCompare(favorites.mapToItem(launcher, 0, 0).x,
                     first.mapToItem(launcher, (first.width - icon) / 2, 0).x, 0.5)
        fuzzyCompare(favorites.mapToItem(launcher, favorites.width, 0).x,
                     last.mapToItem(launcher, (last.width + icon) / 2, 0).x, 0.5)
        // Spread keeps its own geometry.
        controller.guestMode = true
        controller.opened()
        waitForOpen()
        tryCompare(row, "favoritesInset", 0)
        controller.guestMode = false
    }

    // Recent files keep their two rows under Favorites and Shelves, floating
    // and in Spread alike, when they have two rows of files.
    function test_savedSitesKeepFiles() {
        fillRecent(12)
        launcher.savedSites = savedStub
        for (const guest of [false, true]) {
            controller.guestMode = guest
            controller.opened()
            waitForOpen()
            const row = findChild(launcher, "first-row")
            tryCompare(row, "sections", 4)
            const files = findChild(launcher, "recent-files")
            verify(files.visible)
            compare(row.fileRows, 2)
        }
        // A row's worth of files takes one row floating, and keeps two in
        // Spread, where Search's place is the card's beside it.
        fillRecent(8)
        controller.guestMode = true
        controller.opened()
        waitForOpen()
        tryCompare(findChild(launcher, "first-row"), "fileRows", 2)
        controller.guestMode = false
        controller.opened()
        waitForOpen()
        tryCompare(findChild(launcher, "first-row"), "fileRows", 1)
    }

    // Every site's mark is the same size: a picture of any size fills the
    // place, and a site with none, or one that will not load, has a round
    // letter tile whose colour stays with the site.
    Component {
        id: faceMaker
        App.SavedSiteFace {
            width: 24
            height: 24
        }
    }
    function test_savedSiteFaceOneSize() {
        const small = faceMaker.createObject(launcher, {node: {title: "Small", url: "https://s.example/", folder: false,
            icon: "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAHUlEQVR4nGM8oaHxn4ECwESJ5lEDRg0YNWAwGQAAvWwCN0+Ngt8AAAAASUVORK5CYII="}})
        const large = faceMaker.createObject(launcher, {node: {title: "Large", url: "https://l.example/", folder: false,
            icon: "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAAmElEQVR4nO3QURUAEADAQKTRP4VWxLgPuwR7m2fvOz62dIDWAB2gNUAHaA3QAVoDdIDWAB2gNUAHaA3QAVoDdIDWAB2gNUAHaA3QAVoDdIDWAB2gNUAHaA3QAVoDdIDWAB2gNUAHaA3QAVoDdIDWAB2gNUAHaA3QAVoDdIDWAB2gNUAHaA3QAVoDdIDWAB2gNUAHaA3QAdoDmT4Cl/N/gvEAAAAASUVORK5CYII="}})
        const smallPicture = small.children[0]
        const largePicture = large.children[0]
        tryCompare(smallPicture, "status", Image.Ready)
        tryCompare(largePicture, "status", Image.Ready)
        compare(smallPicture.width, 24)
        compare(largePicture.width, 24)
        verify(smallPicture.visible)
        verify(!findChild(small, "saved-site-letter").visible)
        // No picture: a letter tile, the same colour each time for the site.
        const bare = faceMaker.createObject(launcher, {node: {title: "  herald", url: "https://www.herald.example/news", folder: false}})
        const again = faceMaker.createObject(launcher, {node: {title: "The Herald", url: "https://herald.example/", folder: false}})
        const tile = findChild(bare, "saved-site-letter")
        verify(tile.visible)
        compare(tile.width, 24)
        compare(bare.letter, "H")
        compare(bare.host, "herald.example")
        compare(String(bare.tileColour), String(again.tileColour))
        // A picture that will not load falls back to the tile.
        const broken = faceMaker.createObject(launcher, {node: {title: "Broken", url: "https://b.example/", folder: false,
            icon: "data:image/png;base64,AAAA"}})
        tryVerify(() => findChild(broken, "saved-site-letter").visible)
        // A folder shows a folder, not a tile.
        const folder = faceMaker.createObject(launcher, {node: {title: "News", folder: true, items: []}})
        verify(!findChild(folder, "saved-site-letter").visible)
        for (const made of [small, large, bare, again, broken, folder]) made.destroy()
    }

    // A favorite opens its site in the browser and Search goes; a folder
    // opens in the row, with a way back; All saved sites opens the browser's page.
    function test_savedFavoritesOpen() {
        fillRecent(2)
        launcher.savedSites = savedStub
        controller.opened()
        waitForOpen()
        const closes = controller.closes
        const youtube = findChild(launcher, "saved-favorite-0")
        tryVerify(() => youtube && youtube.visible && youtube.width > 0)
        mouseClick(youtube, youtube.width / 2, youtube.height / 2)
        compare(savedStub.opened, ["https://youtube.example/"])
        compare(controller.closes, closes + 1)
        // The folder opens in the row.
        const row = findChild(launcher, "saved-favorites")
        const folder = findChild(launcher, "saved-favorite-2")
        mouseClick(folder, folder.width / 2, folder.height / 2)
        compare(row.path.length, 1)
        tryVerify(() => findChild(launcher, "saved-favorites-back").visible)
        tryVerify(() => {
            const chip = findChild(launcher, "saved-favorite-0")
            return chip && chip.modelData.title === "Herald" && chip.width > 0
        })
        const herald = findChild(launcher, "saved-favorite-0")
        // Laid out after the way back.
        tryVerify(() => herald.x > findChild(launcher, "saved-favorites-back").x)
        mouseClick(herald, herald.width / 2, herald.height / 2)
        compare(savedStub.opened[1], "https://herald.example/")
        const back = findChild(launcher, "saved-favorites-back")
        mouseClick(back, back.width / 2, back.height / 2)
        compare(row.path.length, 0)
        // All saved sites.
        const all = findChild(launcher, "saved-favorites-see-all")
        verify(all.visible)
        mouseClick(all, all.width / 2, all.height / 2)
        compare(savedStub.allOpened, 1)
        savedStub.allSitesOffered = false
        verify(!all.visible)
    }

    // A site on a shelf's card opens from Search's first screen; the name
    // opens the shelf as pills, with a way back and Open all as a group.
    // A mark on a shelf card names its site on hover, and a hold names it
    // without opening it.
    function test_savedShelfSiteNamed() {
        fillRecent(2)
        launcher.savedSites = savedStub
        controller.opened()
        waitForOpen()
        const shelves = findChild(launcher, "saved-shelves")
        const firstRow = findChild(launcher, "first-row")
        tryVerify(() => firstRow.scrolls)
        firstRow.contentY = shelves.y
        const first = findChild(launcher, "saved-shelf-0-site-0")
        tryVerify(() => first && first.visible && first.width > 0)
        verify(!first.QQC2.ToolTip.visible)
        mouseMove(first, first.width / 2, first.height / 2)
        tryVerify(() => first.QQC2.ToolTip.visible)
        compare(first.QQC2.ToolTip.text, first.node.title)
        mouseMove(shelves, 2, 2)
        tryVerify(() => !first.QQC2.ToolTip.visible)
        const opened = savedStub.opened.length
        mousePress(first, first.width / 2, first.height / 2)
        tryVerify(() => first.held, 3000)
        tryVerify(() => first.QQC2.ToolTip.visible)
        mouseRelease(first, first.width / 2, first.height / 2)
        compare(savedStub.opened.length, opened)
        tryVerify(() => !first.held, 3000)
    }

    function test_savedShelvesOpen() {
        fillRecent(2)
        launcher.savedSites = savedStub
        controller.opened()
        waitForOpen()
        const shelves = findChild(launcher, "saved-shelves")
        // Under Recent apps and Favorites, the shelves are scrolled to.
        const firstRow = findChild(launcher, "first-row")
        tryVerify(() => firstRow.scrolls)
        firstRow.contentY = shelves.y
        const first = findChild(launcher, "saved-shelf-0-site-0")
        tryVerify(() => first && first.visible && first.width > 0)
        // Two rows of up to eight sites on a card.
        verify(findChild(launcher, "saved-shelf-0-site-7") !== null)
        compare(findChild(launcher, "saved-shelf-0-site-8"), null)
        mouseClick(first, first.width / 2, first.height / 2)
        compare(savedStub.opened, ["https://tool0.example/"])
        const name = findChild(launcher, "saved-shelf-0-name")
        mouseClick(name, name.width / 2, name.height / 2)
        verify(shelves.opened)
        compare(findChild(launcher, "saved-shelf-title").text, "Code Tools")
        // As tall open as closed.
        compare(shelves.height, 40 + 150 + 12 + 150)
        const sites = findChild(launcher, "saved-shelf-sites")
        tryVerify(() => sites.visible && findChild(launcher, "saved-shelf-site-12") !== null)
        // Its sites as pills, in rows under the heading.
        const mdn = findChild(launcher, "saved-shelf-site-0")
        compare(mdn.height, 40)
        compare(mdn.y, 12)
        const group = findChild(launcher, "saved-shelf-group")
        verify(group.visible)
        mouseClick(group, group.width / 2, group.height / 2)
        compare(savedStub.groups.length, 1)
        compare(savedStub.groups[0].title, "Code Tools")
        // Its folder's sites go into the group too, in order.
        compare(savedStub.groups[0].urls.length, 13)
        compare(savedStub.groups[0].urls[12], "https://deep.example/")
        // A folder in the shelf opens in its place; back leaves it, then the shelf.
        sites.positionViewAtEnd()
        const more = findChild(launcher, "saved-shelf-site-12")
        tryVerify(() => more && more.visible)
        mouseClick(more, more.width / 2, more.height / 2)
        compare(findChild(launcher, "saved-shelf-title").text, "More")
        const back = findChild(launcher, "saved-shelf-back")
        mouseClick(back, back.width / 2, back.height / 2)
        compare(findChild(launcher, "saved-shelf-title").text, "Code Tools")
        mouseClick(back, back.width / 2, back.height / 2)
        verify(!shelves.opened)
        // An opened shelf closes again each time Search opens.
        mouseClick(name, name.width / 2, name.height / 2)
        verify(shelves.opened)
        findChild(launcher, "first-row").settle()
        verify(!shelves.opened)
    }

    // More than eight shelves go on a next page: a dot shows it, and a short
    // mouse drag along the cards turns to it and back.
    // An opened shelf with more pills than six rows hold shows a dot for
    // each page, before Open all as a group, and a dot slides to its page;
    // Favorites' dots sit in their heading the same way.
    function test_savedPillPageDots() {
        fillRecent(2)
        const many = []
        for (let i = 0; i < 60; ++i) many.push(savedStub.site("Site number " + i))
        const shelves = savedStub.shelves.slice()
        shelves.unshift({title: "Big", folder: true, items: many})
        savedStub.shelves = shelves
        savedStub.favorites = many.slice(0, 30)
        launcher.savedSites = savedStub
        controller.opened()
        waitForOpen()
        const favDots = findChild(launcher, "saved-favorites-dots")
        tryVerify(() => favDots.visible && favDots.count > 1)
        verify(favDots.x + favDots.width <= findChild(launcher, "saved-favorites-see-all").x + 0.5)
        const favorites = findChild(launcher, "saved-favorites")
        compare(favorites.page, 0)
        const favSecond = favDots.children[1]
        mouseClick(favSecond, favSecond.width / 2, favSecond.height / 2)
        tryCompare(favorites, "page", 1)
        compare(favDots.current, 1)
        const box = findChild(launcher, "saved-shelves")
        const firstRow = findChild(launcher, "first-row")
        tryVerify(() => firstRow.scrolls)
        firstRow.contentY = box.y
        const name = findChild(launcher, "saved-shelf-0-name")
        tryVerify(() => name && name.visible && name.width > 0)
        mouseClick(name, name.width / 2, name.height / 2)
        verify(box.opened)
        const dots = findChild(launcher, "saved-shelf-dots")
        const sites = findChild(launcher, "saved-shelf-sites")
        tryVerify(() => dots.visible && dots.count === sites.pages.length && dots.count > 1)
        verify(dots.x + dots.width <= findChild(launcher, "saved-shelf-group").x + 0.5)
        compare(dots.current, 0)
        // Laid out apart, though made while hidden, and the second clicked
        // as a hand on a mouse would.
        compare(dots.children[1].x, dots.children[0].x + dots.slot)
        const second = dots.children[1]
        mouseClick(second, second.width / 2, second.height / 2)
        tryCompare(sites, "page", 1)
        compare(dots.current, 1)
        savedStub.reset()
    }

    function test_savedShelvesPages() {
        // All four sections on, so Search scrolls around the cards.
        fillRecent(4)
        const more = savedStub.shelves.slice()
        for (let i = 0; i < 5; ++i) more.push({title: "Extra" + i, folder: true, items: [savedStub.site("X" + i)]})
        savedStub.shelves = more
        launcher.savedSites = savedStub
        controller.opened()
        waitForOpen()
        const dots = findChild(launcher, "saved-shelf-dots")
        tryVerify(() => dots.visible)
        const firstRow = findChild(launcher, "first-row")
        tryVerify(() => firstRow.scrolls)
        firstRow.contentY = findChild(launcher, "saved-shelves").y
        const cards = findChild(launcher, "saved-shelf-cards")
        compare(cards.count, 2)
        compare(cards.page, 0)
        // Pressed on a site's tile, as a hand on a mouse would.
        const tile = findChild(launcher, "saved-shelf-2-site-0")
        const y = tile.mapToItem(cards, 0, tile.height / 2).y
        mousePress(cards, cards.width * 0.6, y)
        for (let step = 1; step <= 10; ++step) {
            mouseMove(cards, cards.width * 0.6 - step * cards.width * 0.025, y)
            wait(16)
        }
        // A mouse comes to rest before letting go.
        wait(300)
        mouseRelease(cards, cards.width * 0.35, y)
        tryCompare(cards, "page", 1)
        tryCompare(cards, "contentX", cards.width)
        verify(findChild(launcher, "saved-shelf-8") !== null)
        mousePress(cards, cards.width * 0.3, y)
        for (let step = 1; step <= 10; ++step) {
            mouseMove(cards, cards.width * 0.3 + step * cards.width * 0.025, y)
            wait(16)
        }
        wait(300)
        mouseRelease(cards, cards.width * 0.55, y)
        tryCompare(cards, "contentX", 0)
        savedStub.reset()
    }

    // Settings orders the modes along the top and the sections under the
    // field, and can leave the Files mode off.
    function test_modeAndSectionOrder() {
        launcher.fileBrowser = filesMock
        launcher.notesDoor = notesStub
        fillRecent(20)
        launcher.modeOrder = ["notes", "apps", "bogus", "notes"]
        launcher.sectionOrder = ["files", "apps"]
        controller.opened()
        waitForOpen()
        const left = item => item.mapToItem(launcher, 0, 0).x
        const notes = findChild(launcher, "notes-pill")
        const apps = findChild(launcher, "apps-pill")
        const files = findChild(launcher, "files-pill")
        tryVerify(() => notes.visible && left(notes) < left(apps) && left(apps) < left(files))
        // A chosen mode puts the highlight under it, wherever it stands.
        mouseClick(files, files.width / 2, files.height / 2)
        tryVerify(() => launcher.drawerOpen && launcher.filesMode)
        tryCompare(findChild(launcher, "mode-highlight"), "x", files.x)
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        // Recent files first, Recent apps under their two rows.
        const row = findChild(launcher, "first-row")
        compare(row.filesY, 0)
        compare(findChild(launcher, "recent-apps").y, 40 + 2 * 150 + 12 + 24)
        // The Files mode can be left off the row.
        launcher.filesPillShown = false
        verify(!files.visible)
        launcher.filesPillShown = true
        // Two sections reach the largest size and no further, so Compact
        // has nothing to do yet.
        const sheet = findChild(launcher, "launcher-sheet")
        verify(!sheet.sectionsOver)
        launcher.whenFull = "compact"
        tryCompare(sheet, "height", Math.min(704, controller.availableArea.height - 40))
        launcher.whenFull = "tall"
        launcher.modeOrder = []
        launcher.sectionOrder = []
        launcher.notesDoor = null
    }
    // With the setting off the launcher has no record at all: the modes
    // alone, and Tab goes from one to the next.
    function test_firstRowSettingOff() {
        launcher.fileBrowser = filesMock
        launcher.recentUse = null
        controller.opened()
        waitForOpen()
        const row = findChild(launcher, "first-row")
        const apps = findChild(launcher, "apps-pill")
        const files = findChild(launcher, "files-pill")
        verify(apps.visible && files.visible)
        compare(row.sections, 0)
        verify(!findChild(launcher, "recent-0"))
        // Search rests small, the field under the modes and nothing under it.
        const field = findChild(launcher, "search-field")
        const sheet = findChild(launcher, "launcher-sheet")
        tryCompare(sheet, "height", 2 * 24 + 56 + 44)
        tryCompare(field, "y", 0)
        // and as wide as in every other state.
        tryCompare(sheet, "width", Math.min(840, controller.availableArea.width - 40))
        compare(field.width, sheet.width - 2 * 24)
        launcher.forceActiveFocus()
        for (let i = 0; i < 6 && !apps.activeFocus; ++i) keyClick(Qt.Key_Tab)
        verify(apps.activeFocus)
        keyClick(Qt.Key_Tab)
        verify(files.activeFocus)
        launcher.recentUse = recentStub
    }
    // A tap on another mode moves straight there, the highlight gliding
    // under it, and the dot comes back to the first screen with what was
    // typed, the highlight fading where it was.
    function test_modesSwitch() {
        launcher.fileBrowser = filesMock
        launcher.notesDoor = notesStub
        launcher.quickNote = quickStub
        controller.closes = 0
        controller.opened()
        waitForOpen()
        const dot = findChild(launcher, "home-dot")
        const apps = findChild(launcher, "apps-pill")
        const files = findChild(launcher, "files-pill")
        const notes = findChild(launcher, "notes-pill")
        // The dot is a ring holding the mark of the mode shown, a small
        // dot on the first screen, and the panel's dot is told which mode shows.
        const mark = findChild(launcher, "home-dot-mark")
        tryCompare(mark, "openness", 1)
        mouseClick(apps, apps.width / 2, apps.height / 2)
        tryCompare(launcher, "drawerProgress", 1)
        verify(apps.selected && !files.selected && !dot.selected)
        verify(apps.visible && files.visible && notes.visible)
        compare(mark.openness, 1)
        verify(findChild(launcher, "home-dot-apps").visible)
        verify(!findChild(launcher, "home-dot-glyph").visible)
        verify(!mark.seed)
        compare(controller.showing, ["apps", false])
        mouseClick(files, files.width / 2, files.height / 2)
        tryVerify(() => launcher.drawerOpen && launcher.filesMode)
        verify(files.selected && !apps.selected)
        compare(controller.showing[0], "files")
        // One highlight, under the mode shown, as wide as it; it glides
        // there rather than jumping.
        const key = findChild(launcher, "mode-highlight")
        verify(key.glides)
        tryCompare(key, "x", files.x)
        compare(key.width, files.width)
        compare(key.opacity, 1)
        verify(findChild(launcher, "home-dot-glyph").visible)
        verify(!findChild(launcher, "home-dot-apps").visible)
        mouseClick(notes, notes.width / 2, notes.height / 2)
        tryCompare(launcher, "notesProgress", 1)
        verify(!launcher.drawerOpen && notes.selected && !files.selected)
        compare(controller.showing[0], "notes")
        verify(notes.visible && apps.visible)
        mouseClick(apps, apps.width / 2, apps.height / 2)
        tryCompare(launcher, "drawerProgress", 1)
        tryCompare(launcher, "notesProgress", 0)
        verify(!launcher.modeOpen && apps.selected)
        // A tap on the mode shown leaves it as it is.
        mouseClick(apps, apps.width / 2, apps.height / 2)
        wait(100)
        verify(launcher.drawerOpen && !launcher.filesMode)
        const touch = touchEvent(launcher)
        touch.press(0, dot, dot.width / 2, dot.height / 2).commit()
        wait(40)
        touch.release(0, dot, dot.width / 2, dot.height / 2).commit()
        tryCompare(launcher, "drawerOpen", false)
        tryCompare(launcher, "drawerProgress", 0)
        verify(dot.selected)
        tryCompare(key, "opacity", 0)
        compare(key.x, apps.x)
        tryCompare(mark, "openness", 1)
        verify(!findChild(launcher, "home-dot-apps").visible && !findChild(launcher, "home-dot-glyph").visible)
        verify(mark.seed)
        compare(controller.showing[0], "")
        compare(controller.closes, 0)
        launcher.quickNote = null
    }
    // Apps and Files each open their drawer, by mouse and by touch.
    function test_firstRowDoors() {
        launcher.fileBrowser = filesMock
        fillRecent(3)
        controller.opened()
        waitForOpen()
        const apps = findChild(launcher, "apps-pill")
        mouseClick(apps, apps.width / 2, apps.height / 2)
        tryCompare(launcher, "drawerProgress", 1)
        verify(!launcher.filesMode)
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        wait(300)
        const files = findChild(launcher, "files-pill")
        const touch = touchEvent(launcher)
        touch.press(0, files, files.width / 2, files.height / 2).commit()
        wait(40)
        touch.release(0, files, files.width / 2, files.height / 2).commit()
        tryCompare(launcher, "drawerProgress", 1)
        verify(launcher.filesMode)
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        wait(300)
    }
    // Something used lately opens by a click, a tap or the keys, and Search
    // closes after it.
    function test_recentOpens() {
        launcher.fileBrowser = filesMock
        fillRecent(3)
        controller.closes = 0
        controller.opened()
        waitForOpen()
        tryCompare(findChild(launcher, "first-row"), "arrival", 1)
        const second = findChild(launcher, "recent-1")
        mouseClick(second, second.width / 2, second.height / 2)
        compare(recentStub.opened, [1])
        compare(controller.closes, 1)
        // Below Medium's foot, the file is scrolled to.
        const row = findChild(launcher, "first-row")
        const third = findChild(launcher, "recent-2")
        if (row.scrolls)
            row.contentY = Math.min(row.contentHeight - row.height, third.y + third.height / 2 - row.height / 2)
        const touch = touchEvent(launcher)
        touch.press(0, third, third.width / 2, third.height / 2).commit()
        wait(40)
        touch.release(0, third, third.width / 2, third.height / 2).commit()
        tryCompare(recentStub, "opened", [1, 2])
        compare(controller.closes, 2)
        // Tab reaches the doors and then what was used; Enter opens.
        launcher.forceActiveFocus()
        const apps = findChild(launcher, "apps-pill")
        for (let i = 0; i < 6 && !apps.activeFocus; ++i) keyClick(Qt.Key_Tab)
        verify(apps.activeFocus)
        keyClick(Qt.Key_Tab)
        verify(findChild(launcher, "files-pill").activeFocus)
        // Then the window's Close, at the end of their row, and the
        // applications' See all before them.
        keyClick(Qt.Key_Tab)
        verify(findChild(launcher, "window-close").activeFocus)
        keyClick(Qt.Key_Tab)
        verify(findChild(launcher, "recent-apps-see-all").activeFocus)
        keyClick(Qt.Key_Tab)
        verify(findChild(launcher, "recent-0").activeFocus)
        keyClick(Qt.Key_Return)
        compare(recentStub.opened, [1, 2, 0])
    }
    // Without Gooseberry, or with Notes off, the modes are Apps and Files
    // alone, as before.
    function test_notesAbsent() {
        launcher.fileBrowser = filesMock
        controller.opened()
        waitForOpen()
        const modes = findChild(launcher, "mode-row")
        const files = findChild(launcher, "files-pill")
        const notes = findChild(launcher, "notes-pill")
        verify(!notes.visible)
        launcher.notesDoor = notesStub
        notesStub.available = false
        verify(!notes.visible)
        verify(files.visible)
    }
    // Where Gooseberry is installed, Notes follows Files in the row: the same
    // pill, the same height and gap, and its own word.
    function test_notesOffered() {
        launcher.fileBrowser = filesMock
        launcher.notesDoor = notesStub
        fillRecent(8)
        controller.opened()
        waitForOpen()
        const modes = findChild(launcher, "mode-row")
        const files = findChild(launcher, "files-pill")
        const notes = findChild(launcher, "notes-pill")
        verify(notes.visible)
        compare(notes.label, "Notes")
        compare(notes.height, files.height)
        compare(notes.mapToItem(modes, 0, 0).y, files.mapToItem(modes, 0, 0).y)
        compare(notes.mapToItem(modes, 0, 0).x - files.mapToItem(modes, files.width, 0).x, modes.pillGap)
    }
    // Notes brings the quick-note sheet by a click, a tap or Enter, and Search
    // closes straight away: nothing waits for a window, in Spread or out.
    function test_notesOpens() {
        launcher.fileBrowser = filesMock
        launcher.notesDoor = notesStub
        controller.closes = 0
        controller.guestMode = true
        controller.opened()
        waitForOpen()
        const notes = findChild(launcher, "notes-pill")
        mouseClick(notes, notes.width / 2, notes.height / 2)
        compare(notesStub.opened, 1)
        compare(controller.closes, 1)
        verify(!launcher.applicationLaunchPending)
        const touch = touchEvent(launcher)
        touch.press(0, notes, notes.width / 2, notes.height / 2).commit()
        wait(40)
        touch.release(0, notes, notes.width / 2, notes.height / 2).commit()
        tryCompare(notesStub, "opened", 2)
        compare(controller.closes, 2)
        launcher.forceActiveFocus()
        const apps = findChild(launcher, "apps-pill")
        for (let i = 0; i < 6 && !apps.activeFocus; ++i) keyClick(Qt.Key_Tab)
        verify(apps.activeFocus)
        keyClick(Qt.Key_Tab)
        verify(findChild(launcher, "files-pill").activeFocus)
        keyClick(Qt.Key_Tab)
        verify(notes.activeFocus)
        keyClick(Qt.Key_Return)
        compare(notesStub.opened, 3)
        compare(controller.closes, 3)
        compare(controller.guestLaunches, 0)
        controller.guestMode = false
    }
    // Gooseberry gone between opening Search and the tap: Search stays.
    function test_notesGoneStaysOpen() {
        launcher.fileBrowser = filesMock
        launcher.notesDoor = notesStub
        controller.closes = 0
        controller.opened()
        waitForOpen()
        notesStub.available = false
        verify(!launcher.openNotes())
        compare(controller.closes, 0)
    }
    // At rest a pull opens nothing: Apps and Files are their own pills. The
    // open drawer's header still pulls down to close (test_drawerTopEdgeCloses).
    function test_noPullAtRest() {
        launcher.fileBrowser = filesMock
        const touch = touchEvent(launcher)
        const sheet = findChild(launcher, "launcher-sheet")
        for (const edge of [sheet.height - 12, 12]) {
            const at = sheet.mapToItem(launcher, sheet.width / 2, edge)
            const toward = edge > sheet.height / 2 ? -1 : 1
            touch.press(0, launcher, at.x, at.y).commit()
            wait(30)
            touch.move(0, launcher, at.x, at.y + toward * 30).commit()
            wait(30)
            touch.move(0, launcher, at.x, at.y + toward * 220).commit()
            wait(30)
            touch.release(0, launcher, at.x, at.y + toward * 220).commit()
            wait(300)
            compare(launcher.drawerOpen, false)
            compare(launcher.drawerProgress, 0)
        }
    }
    QtObject {
        id: filesMock
        property var entries: [{name:"Projects",path:"/home/test/Projects",directory:true,icon:"folder",detail:"Folder"}, {name:"Notes.txt",path:"/home/test/Notes.txt",directory:false,icon:"text-plain",detail:"842 B"}]
        property var tabs: [{label:"Home",path:"/home/test"}]
        property var places: [{label:"Home",path:"/home/test",icon:"user-home"},{label:"Downloads",path:"/home/test/Downloads",icon:"folder-download"}]
        property var crumbs: [{label:"Home",path:"/home/test"}]
        property int currentTab: 0
        property string path: "/home/test"
        property string placeKind: "folder"
        readonly property bool inFolder: placeKind === "folder"
        property bool listingFailed: false
        readonly property bool canWrite: inFolder && !listingFailed && !readOnly
        property bool readOnly: false
        readonly property string homePath: "/home/test"
        property string folder: placeKind === "recent" ? "" : "/home/test"
        property string searchText: ""
        property bool searching: false
        readonly property bool searchOffered: filter.trim().length > 0 && placeKind !== "recent" && filter.trim() !== searchText
        property var question: ({})
        property var answers: []
        function answer(choice, forAll) { answers = answers.concat([choice + (forAll ? "+all" : "")]); question = ({}) }
        property var openedWith: []
        function openWithChoices(path) {
            return {path: path, name: "Notes.txt", kind: "Plain text document", hasDefault: true,
                suggested: [{id: "org.kde.kate.desktop", name: "Kate", icon: "kate", isDefault: true},
                            {id: "org.kde.kwrite.desktop", name: "KWrite", icon: "kwrite", isDefault: false}]}
        }
        function allApplications() {
            return [{id: "alpha.desktop", name: "Alpha", icon: "", isDefault: false},
                    {id: "org.kde.kate.desktop", name: "Kate", icon: "kate", isDefault: false},
                    {id: "zeta.desktop", name: "Zeta", icon: "", isDefault: false}]
        }
        function openWith(path, id, always) { openedWith = [path, id, always] }
        signal applicationChoiceNeeded(string path)
        property bool canCompress: false
        property bool canExtract: false
        property int compresses: 0
        property int extracts: 0
        function compressSelected() { compresses++ }
        function extractSelected() { extracts++ }
        property bool canHide: false
        property bool canUnhide: false
        property int hides: 0
        property int unhides: 0
        function hideSelected() { hides++ }
        function unhideSelected() { unhides++ }
        property int trashItems: 0
        property string trashSize: ""
        property int trashChecks: 0
        property int empties: 0
        function checkTrash() { trashChecks++ }
        function emptyTrash() { empties++ }
        property var details: ({})
        property string describedPath: ""
        property int stops: 0
        function describe(path) {
            describedPath = path
            details = {name: "Notes.txt", icon: "text-plain", thumbnail: "",
                rows: [{label: "Kind", value: "Plain text document"}, {label: "Size", value: "842 B"}]}
        }
        function stopDescribing() { stops++; details = ({}) }
        property var searchedFor: []
        function searchInside(text) { searchedFor = searchedFor.concat([text]) }
        signal filterCleared()
        signal pickRequested(var paths)
        property string selectedPath: ""
        property string focusedPath: ""
        property string pastedInto: ""
        function pasteInto(path) { pastedInto=path }
        property var droppedPaths: []
        function copyDropped(paths,destination) { droppedPaths=paths; pastedInto=destination }
        function paste() { pastedInto=path }
        function selectAll() {}
        property var boxedPaths: []
        function selectPaths(paths) { boxedPaths=paths }
        property string error: ""
        property string filter: ""
        property bool busy: false
        property bool opening: false
        property bool working: false
        property bool canRestoreTrash: false
        function renameSelected(name) { createdName=name }
        property int cutCalls: 0
        property int trashCalls: 0
        function cutSelected() { cutCalls++ }
        function trashSelected() { trashCalls++ }
        function restoreTrash() {}
        property bool selecting: false
        property bool canPaste: false
        property string operationStatus: ""
        property var selectedPaths: selectedPath.length ? [selectedPath] : []
        property int openCalls: 0
        property int toggles: 0
        property int ranges: 0
        property string createdName: ""
        function newFolder(name) { createdName=name }
        function toggleSelected(path) { toggles++ }
        function selectRange(path,additive) { ranges++ }
        property bool canBack: false
        property bool canForward: false
        property bool hidden: false
        property int sortMode: 0
        property real scroll: 0
        property int tileSize: 1
        property string revealPath: ""
        property bool revealProperties: false
        property var navigated: []
        function navigate(path) { navigated = navigated.concat([path]) }
        property var tabsOpened: []
        function openTab(path) { tabsOpened = tabsOpened.concat([path]) }
        property string shownInFolder: ""
        function showInFolder(path) { shownInFolder = path }
        property int searchStops: 0
        function stopSearch() { searching = false; searchStops++ }
        property var everyPlace: [{id:"/0",label:"Home",path:"/home/test",icon:"user-home",hidden:false,system:true},
            {id:"/1",label:"Downloads",path:"/home/test/Downloads",icon:"folder-download",hidden:false,system:true},
            {id:"/2",label:"Music",path:"/home/test/Music",icon:"folder-music",hidden:true,system:true}]
        property int placesWidth: 0
        property var placeCalls: []
        function isPlace(path) { return everyPlace.some(p => p.path === path) }
        function addPlace(path) { placeCalls = placeCalls.concat(["add " + path]) }
        function renamePlace(id, name) { placeCalls = placeCalls.concat(["rename " + id + " " + name]) }
        function setPlaceHidden(id, hidden) { placeCalls = placeCalls.concat(["hide " + id + " " + hidden]) }
        function removePlace(id) { placeCalls = placeCalls.concat(["remove " + id]) }
        function movePlace(id, before) { placeCalls = placeCalls.concat(["move " + id + " " + before]) }
        property var copiedToPlace: []
        function copyToPlace(paths, place) { copiedToPlace = [paths, place] }
        property int restores: 0
        property int deletes: 0
        function restoreSelected() { restores++ }
        function deleteSelected() { deletes++ }
        property int refreshes: 0
        function refresh() { refreshes++ }
        property int tabsAdded: 0
        function addTab() { tabsAdded++ }
        property var drivesOpened: []
        property var drivesEjected: []
        function openDrive(id) { drivesOpened = drivesOpened.concat([id]) }
        function ejectDrive(id) { drivesEjected = drivesEjected.concat([id]) }
        property var operations: []
        property int suspends: 0
        property int resumes: 0
        property int cancels: 0
        function suspendOperation(id) { suspends++ }
        function resumeOperation(id) { resumes++ }
        function cancelOperation(id) { cancels++ }
        signal operationChanged()
        signal changed()
        function open() {}
        function openSelected() { openCalls++ }
    }
    // Scrolled to the very end of a long folder, a click on a file still
    // chooses it: the box drawn across empty space reads the press where it
    // is, not where it would be with the scroll counted twice.
    // A recent application already open comes forward; it never starts again.
    function test_recentOpenAppComesForward() {
        fillRecent(4)
        controller.opened()
        waitForOpen()
        recentStub.opened = []
        controller.recentActivation = 1
        verify(launcher.runRecent(0, "Used 0"))
        compare(controller.recentActivated, 0)
        compare(recentStub.opened, [])
        controller.recentActivation = 0
        verify(launcher.runRecent(1, "Used 1"))
        compare(recentStub.opened, [1])
        recentStub.opened = []
    }

    function test_filesClickAfterScroll() {
        // The field alone, so Files opens at Search's largest size.
        launcher.recentApps = false
        launcher.recentFiles = false
        const before = filesMock.entries
        let many = []
        for (let i = 0; i < 60; ++i)
            many.push({name: "file-" + i + ".txt", path: "/home/test/file-" + i + ".txt", directory: false, icon: "text-plain", detail: "1 KB"})
        filesMock.entries = many
        launcher.fileBrowser = filesMock
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        const grid = findChild(launcher, "files-grid")
        tryVerify(() => grid.contentHeight > grid.height)
        grid.contentY = grid.contentHeight - grid.height
        waitForRendering(launcher)
        for (const at of [54, 57, 59, 45]) {
            filesMock.selectedPath = ""
            const tile = findChild(launcher, "file-entry-file-" + at + ".txt")
            verify(tile && tile.visible)
            const p = tile.mapToItem(grid, tile.width / 2, 40)
            verify(p.y > 0 && p.y < grid.height)
            mouseClick(tile, tile.width / 2, 40)
            compare(filesMock.selectedPath, "/home/test/file-" + at + ".txt")
        }
        filesMock.selectedPath = ""
        filesMock.entries = before
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        launcher.recentApps = true
        launcher.recentFiles = true
    }
    function test_filesDrawer() {
        launcher.fileBrowser=filesMock
        const entry=findChild(launcher,"files-pill")
        verify(entry.visible)
        // The pill takes its place in the row with the next frame.
        waitForRendering(launcher)
        mouseClick(entry,entry.width/2,entry.height/2)
        tryCompare(launcher,"drawerProgress",1)
        verify(launcher.filesMode)
        compare(controller.drawerExpanded,false)
        const pane=findChild(launcher,"files-pane")
        verify(pane.visible)
        verify(!findChild(launcher,"application-grid").visible)
        const opensBefore=filesMock.openCalls
        const entryFile=findChild(launcher,"file-entry-Notes.txt")
        verify(entryFile)
        const togglesBefore=filesMock.toggles
        const rangesBefore=filesMock.ranges
        mouseClick(entryFile,entryFile.width/2,40,Qt.LeftButton,Qt.ControlModifier)
        compare(filesMock.toggles,togglesBefore+1)
        mouseClick(entryFile,entryFile.width/2,40,Qt.LeftButton,Qt.ShiftModifier)
        compare(filesMock.ranges,rangesBefore+1)
        verify(!filesMock.selecting)
        const grid=findChild(launcher,"files-grid")
        // Empty room beside the tiles, clear of the scroll handle at the
        // right edge.
        const emptyX=grid.width-40
        filesMock.selectedPath="/home/test/Notes.txt"
        // Above the Open row, which stands on the grid's foot.
        mouseClick(grid,emptyX,grid.height-80)
        compare(filesMock.selectedPath,"")
        const folderTile=findChild(launcher,"file-entry-Projects")
        filesMock.boxedPaths=[]
        mousePress(grid,emptyX,grid.height-80)
        mouseMove(grid,2,2,30)
        mouseRelease(grid,2,2)
        compare(filesMock.boxedPaths.length,2)
        verify(filesMock.boxedPaths.indexOf("/home/test/Projects")>=0)
        filesMock.selectedPath="/home/test/Projects"
        mousePress(grid,emptyX,grid.height-80,Qt.LeftButton,Qt.ControlModifier)
        mouseMove(grid,2,2,30)
        mouseRelease(grid,2,2,Qt.LeftButton,Qt.ControlModifier)
        compare(filesMock.boxedPaths.length,1)
        compare(filesMock.boxedPaths[0],"/home/test/Notes.txt")
        mousePress(grid,emptyX,grid.height-80,Qt.LeftButton,Qt.ShiftModifier)
        mouseMove(grid,2,2,30)
        mouseRelease(grid,2,2,Qt.LeftButton,Qt.ShiftModifier)
        compare(filesMock.boxedPaths.length,2)
        mouseClick(folderTile,folderTile.width/2,40)
        compare(filesMock.selectedPath,"/home/test/Projects")
        compare(filesMock.path,"/home/test")
        filesMock.canPaste=true
        mouseClick(folderTile,folderTile.width/2,40,Qt.RightButton)
        const context=findChild(launcher,"file-context-menu")
        tryCompare(context,"opened",true)
        compare(context.targetPath,"/home/test/Projects")
        const pasteItem=findChild(launcher,"context-paste")
        mouseClick(pasteItem,pasteItem.width/2,pasteItem.height/2)
        compare(filesMock.pastedInto,"/home/test/Projects")
        context.close()
        filesMock.canPaste=false
        grid.forceActiveFocus()
        keyClick(Qt.Key_Escape)
        compare(filesMock.selectedPath,"")
        verify(launcher.drawerOpen)
        launcher.submit() // Files Enter routes only to the Files backend.
        compare(filesMock.openCalls,opensBefore+1)
        filesMock.selectedPath="/home/test/Notes.txt"
        const openFile=findChild(launcher,"open-file")
        verify(openFile.enabled)
        mouseClick(openFile,openFile.width/2,openFile.height/2)
        compare(filesMock.openCalls,opensBefore+2)
        grid.forceActiveFocus()
        const cuts=filesMock.cutCalls
        keyClick(Qt.Key_X,Qt.ControlModifier)
        compare(filesMock.cutCalls,cuts+1)
        keyClick(Qt.Key_F2)
        const renameInput=findChild(launcher,"folder-name")
        verify(renameInput.visible)
        compare(renameInput.text,"Notes.txt")
        renameInput.text="Renamed.txt"
        keyClick(Qt.Key_Return)
        compare(filesMock.createdName,"Renamed.txt")
        grid.forceActiveFocus()
        keyClick(Qt.Key_Delete)
        const confirm=findChild(launcher,"trash-confirm")
        tryCompare(confirm,"opened",true)
        const trashes=filesMock.trashCalls
        confirm.reject()
        compare(filesMock.trashCalls,trashes)
        filesMock.selectedPath=""
        chooseAction("files-actions-sheet","new-folder")
        tryCompare(findChild(launcher,"files-actions-sheet"),"opened",false)
        verify(findChild(launcher,"folder-name").visible)
        const folderInput=findChild(launcher,"folder-name")
        folderInput.text="Created folder"
        folderInput.forceActiveFocus()
        keyClick(Qt.Key_Return)
        compare(filesMock.createdName,"Created folder")
        compare(filesMock.filter,"")
        chooseAction("files-actions-sheet","new-folder")
        tryVerify(function(){ return findChild(launcher,"folder-name").visible })
        // The form's row is laid out with the next frame; Cancel is tapped
        // where it is drawn, not where it sat before.
        waitForRendering(launcher)
        const cancel=findChild(launcher,"cancel-folder")
        tryVerify(function(){ return cancel.width>0 && cancel.mapToItem(launcher,0,0).x>0 })
        mouseClick(cancel,cancel.width/2,cancel.height/2)
        tryVerify(function(){ return !findChild(launcher,"folder-name").visible })
        filesMock.operationStatus="Done"
        wait(20)
        verify(pane.showOperationSuccess)
        compare(pane.operationStatusText,"Done")
        wait(820)
        verify(!pane.showOperationSuccess)
        compare(pane.operationStatusText,"")
        filesMock.operationStatus="Copying"
        compare(pane.operationStatusText,"Copying")
        filesMock.operationStatus=""
        wait(300)
        grabImage(launcher).save("/tmp/tette-files-preview.png")
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
        compare(controller.drawerExpanded,false)
        launcher.setDrawerOpen(true)
        tryCompare(launcher,"drawerProgress",1)
        verify(!launcher.filesMode)
        verify(!pane.visible)
    }
    function test_filesTouchSelection() {
        launcher.fileBrowser=filesMock
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
        wait(600) // Let the previous test's gesture/tap sequence finish.
        const entry=findChild(launcher,"files-pill")
        mouseClick(entry,entry.width/2,entry.height/2)
        tryCompare(launcher,"drawerProgress",1)
        controller.setDrawerExpanded(true,true)
        wait(250)
        const folder=findChild(launcher,"file-entry-Projects")
        const file=findChild(launcher,"file-entry-Notes.txt")
        const menu=findChild(launcher,"file-context-menu")
        const grid=findChild(launcher,"files-grid")
        const touch=touchEvent(launcher)
        filesMock.selecting=false
        filesMock.selectedPath=""
        const before=filesMock.openCalls
        // A tap opens: a folder opens in place.
        touch.press(0,folder,folder.width/2,40).commit()
        wait(30)
        touch.release(0,folder,folder.width/2,40).commit()
        compare(filesMock.selectedPath,"/home/test/Projects")
        compare(filesMock.openCalls,before+1)
        verify(!menu.visible)
        // A second tap right after it belongs to the first, not to what is
        // now under the finger.
        wait(50)
        touch.press(0,folder,folder.width/2,40).commit()
        wait(30)
        touch.release(0,folder,folder.width/2,40).commit()
        compare(filesMock.openCalls,before+1)
        wait(600)
        touch.press(0,file,file.width/2,40).commit()
        wait(30)
        touch.release(0,file,file.width/2,40).commit()
        compare(filesMock.selectedPath,"/home/test/Notes.txt")
        compare(filesMock.openCalls,before+2)
        verify(!menu.visible)
        // A double tap on a file opens it once.
        wait(50)
        touch.press(0,file,file.width/2,40).commit()
        wait(30)
        touch.release(0,file,file.width/2,40).commit()
        compare(filesMock.openCalls,before+2)
        // A touch and hold starts choosing several, with no menu; the action
        // bar offers what to do.
        wait(600)
        filesMock.selectedPath=""
        touch.press(0,file,file.width/2,40).commit()
        wait(230)
        verify(!filesMock.selecting)
        wait(400)
        touch.release(0,file,file.width/2,40).commit()
        verify(filesMock.selecting)
        compare(filesMock.selectedPath,"/home/test/Notes.txt")
        compare(filesMock.openCalls,before+2)
        wait(100)
        verify(!menu.visible)
        verify(findChild(launcher,"done-selecting").visible)
        verify(findChild(launcher,"selection-copy").visible)
        verify(findChild(launcher,"selection-cut").visible)
        verify(findChild(launcher,"selection-rename").visible)
        verify(findChild(launcher,"selection-trash").visible)
        verify(!findChild(launcher,"new-folder").visible)
        // Choosing, a tap adds or removes rather than opening.
        const toggles=filesMock.toggles
        touch.press(0,folder,folder.width/2,40).commit()
        wait(30)
        touch.release(0,folder,folder.width/2,40).commit()
        compare(filesMock.toggles,toggles+1)
        compare(filesMock.openCalls,before+2)
        const cut=findChild(launcher,"selection-cut")
        const cuts=filesMock.cutCalls
        mouseClick(cut)
        compare(filesMock.cutCalls,cuts+1)
        // Empty room in the grid, above the Open row standing on its foot.
        touch.press(0,grid,grid.width-10,grid.height-80).commit()
        wait(30)
        touch.release(0,grid,grid.width-10,grid.height-80).commit()
        compare(filesMock.selectedPath,"")
        verify(!filesMock.selecting)
        verify(!menu.visible)
        const pane=findChild(launcher,"files-pane")
        filesMock.droppedPaths=[]; filesMock.pastedInto=""
        wait(600)
        touch.press(0,file,file.width/2,40).commit()
        wait(620)
        touch.move(0,file,file.width/2-30,40).commit()
        wait(30)
        touch.move(0,folder,folder.width/2,40).commit()
        wait(30)
        verify(pane.draggingFiles)
        compare(pane.dropFolder,"/home/test/Projects")
        verify(!menu.visible)
        touch.release(0,folder,folder.width/2,40).commit()
        tryCompare(pane,"draggingFiles",false)
        tryCompare(filesMock,"pastedInto","/home/test/Projects")
        const savedEntries=filesMock.entries
        let many=[]
        for(let i=0;i<100;i++)many.push({name:"Item"+i,path:"/home/test/Item"+i,directory:false,icon:"text-plain",detail:"file"})
        filesMock.entries=many
        wait(100)
        const first=findChild(launcher,"file-entry-Item0")
        verify(first)
        mousePress(first,first.width/2,40)
        mouseMove(first,first.width/2+30,40,30)
        mouseMove(grid,grid.width/2,grid.height-3,30)
        wait(160)
        verify(grid.contentY>0)
        keyClick(Qt.Key_Escape)
        verify(!pane.draggingFiles)
        mouseRelease(grid,grid.width/2,grid.height-3)
        grid.contentY=0
        mousePress(grid,1,20)
        mouseMove(grid,grid.width/2,grid.height-3,30)
        wait(160)
        verify(grid.contentY>0)
        mouseRelease(grid,grid.width/2,grid.height-3)
        filesMock.entries=savedEntries; grid.contentY=0
        compare(filesMock.droppedPaths[0],"/home/test/Notes.txt")
        verify(!menu.visible)
        filesMock.pastedInto=""
        wait(100)
        const fileAgain=findChild(launcher,"file-entry-Notes.txt")
        const folderAgain=findChild(launcher,"file-entry-Projects")
        mousePress(fileAgain,fileAgain.width/2,40)
        mouseMove(fileAgain,fileAgain.width/2-30,40,30)
        mouseMove(folderAgain,folderAgain.width/2,40,30)
        verify(pane.draggingFiles)
        mouseRelease(folderAgain,folderAgain.width/2,40)
        tryCompare(filesMock,"pastedInto","/home/test/Projects")
        // Past the sheet's edge the carried files leave for another
        // application, by mouse and by touch, and nothing is copied here.
        const sheet=findChild(launcher,"launcher-sheet")
        filesMock.pastedInto=""; controller.carried=[]
        wait(100)
        mousePress(fileAgain,fileAgain.width/2,40)
        mouseMove(fileAgain,fileAgain.width/2-30,40,30)
        verify(pane.draggingFiles)
        mouseMove(launcher,sheet.x-20,sheet.y+sheet.height/2,30)
        compare(controller.carried,["/home/test/Notes.txt"])
        compare(controller.carriedSheet,Qt.rect(sheet.x,sheet.y,sheet.width,sheet.height))
        verify(!pane.draggingFiles)
        mouseRelease(launcher,sheet.x-20,sheet.y+sheet.height/2)
        controller.carried=[]
        wait(600)
        touch.press(0,fileAgain,fileAgain.width/2,40).commit()
        wait(620)
        touch.move(0,fileAgain,fileAgain.width/2-30,40).commit()
        wait(30)
        verify(pane.draggingFiles)
        touch.move(0,launcher,sheet.x+sheet.width/2,sheet.y+sheet.height+20).commit()
        wait(30)
        compare(controller.carried,["/home/test/Notes.txt"])
        verify(!pane.draggingFiles)
        touch.release(0,launcher,sheet.x+sheet.width/2,sheet.y+sheet.height+20).commit()
        wait(100)
        compare(filesMock.pastedInto,"")
    }
    function test_filesTilesOperationsAndRename() {
        launcher.fileBrowser=filesMock
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
        wait(600)
        const entry=findChild(launcher,"files-pill")
        mouseClick(entry,entry.width/2,entry.height/2)
        tryCompare(launcher,"drawerProgress",1)
        controller.setDrawerExpanded(true,true)
        wait(250)
        const grid=findChild(launcher,"files-grid")
        const pane=findChild(launcher,"files-pane")
        filesMock.tileSize=1
        const standard=grid.cellHeight
        // Ctrl with + or − resizes the tiles; Ctrl+0 returns them.
        grid.forceActiveFocus()
        keyClick(Qt.Key_Equal,Qt.ControlModifier)
        compare(filesMock.tileSize,2)
        verify(grid.cellHeight>standard)
        keyClick(Qt.Key_Minus,Qt.ControlModifier)
        keyClick(Qt.Key_Minus,Qt.ControlModifier)
        compare(filesMock.tileSize,0)
        verify(grid.cellHeight<standard)
        keyClick(Qt.Key_0,Qt.ControlModifier)
        compare(filesMock.tileSize,1)
        // Fingers spreading apart make the tiles larger.
        const touch=touchEvent(launcher)
        const cx=grid.width/2, cy=grid.height/2
        touch.press(0,grid,cx-40,cy).press(1,grid,cx+40,cy).commit()
        for(let i=1;i<=8;i++) {
            wait(16)
            touch.move(0,grid,cx-40-12*i,cy).move(1,grid,cx+40+12*i,cy).commit()
        }
        touch.release(0,grid,cx-136,cy).release(1,grid,cx+136,cy).commit()
        verify(filesMock.tileSize>1)
        filesMock.tileSize=1
        // A running copy has its own row: Pause and Cancel act on it alone.
        filesMock.operations=[{id:"op-1",label:"Copying…",title:"big.iso",progress:0.4,suspended:false,canSuspend:true,canCancel:true,copying:true}]
        filesMock.operationChanged()
        const pause=findChild(launcher,"operation-pause-op-1")
        verify(pause && pause.visible)
        mouseClick(pause)
        compare(filesMock.suspends,1)
        const cancel=findChild(launcher,"operation-cancel-op-1")
        mouseClick(cancel)
        compare(filesMock.cancels,1)
        filesMock.operations=[]
        filesMock.operationChanged()
        tryVerify(()=>findChild(launcher,"operation-pause-op-1")===null)
        // Rename selects the name and leaves its extension.
        filesMock.selectedPath="/home/test/Notes.txt"
        pane.renameForm()
        const name=findChild(launcher,"folder-name")
        compare(name.selectedText,"Notes")
        pane.creatingFolder=false
        // Show in Files brings the file into view, once.
        filesMock.revealPath="/home/test/Notes.txt"
        filesMock.changed()
        tryCompare(filesMock,"revealPath","")
        filesMock.selectedPath=""
    }
    // At a card's size the places fold to a rail of icons and the tiles come
    // one size smaller; filling the screen brings both back.
    function test_filesCard() {
        launcher.fileBrowser=filesMock
        filesMock.tileSize=2
        launcher.setDrawerOpen(true,"files")
        tryCompare(launcher,"drawerProgress",1)
        filesMock.places=[{label:"Home",path:"/home/test",icon:"user-home",section:"places"}]
        const pane=findChild(launcher,"files-pane")
        const places=findChild(launcher,"files-places")
        // Files opens as a card, the places a rail.
        compare(controller.drawerExpanded,false)
        verify(pane.card)
        tryCompare(places,"width",54)
        compare(pane.tile.cell,140)
        controller.drawerExpanded=true
        verify(!pane.card)
        tryCompare(places,"width",170)
        compare(pane.tile.cell,184)
        compare(filesMock.tileSize,2)
        controller.drawerExpanded=false
        tryCompare(places,"width",54)
        compare(pane.tile.cell,140)
        // Their own button opens the places at a card's size, and a touch on
        // the folder leaves them open: moving files onto a place needs both.
        const fold=findChild(launcher,"files-places-fold")
        // Folded, the button is a circle among the icons; open, a pill that
        // says Fold beside its glyph.
        compare(fold.width,40)
        verify(!findChild(launcher,"files-places-fold-label").visible)
        mouseClick(fold)
        tryCompare(places,"width",170)
        compare(fold.height,40)
        verify(findChild(launcher,"files-places-fold-label").visible)
        verify(fold.width>40 && fold.width<places.width)
        mouseClick(pane,pane.width-40,pane.height/2)
        wait(300)
        compare(places.width,170)
        verify(pane.placesOpen)
        mouseClick(fold)
        tryCompare(places,"width",54)
        mouseClick(fold)
        tryCompare(places,"width",170)
        // Filling the screen they stay open until their button folds them;
        // a touch on the folder leaves them as they are.
        controller.drawerExpanded=true
        tryCompare(places,"width",170)
        mouseClick(pane,pane.width-40,pane.height/2)
        compare(places.width,170)
        mouseClick(fold)
        tryCompare(places,"width",54)
        mouseClick(fold)
        // Open, they are as wide as the longest name, never more than 240.
        filesMock.places=[{label:"Home",path:"/home/test",icon:"user-home",section:"places"},
            {label:"Pictures from the phone",path:"/home/test/Phone",icon:"folder",section:"places"}]
        tryVerify(() => places.width>170 && places.width<240)
        filesMock.places=[{label:"A very long folder name that would never fit here at all",path:"/home/test/Long",icon:"folder",section:"places"}]
        tryCompare(places,"width",240)
        controller.drawerExpanded=false
        tryCompare(places,"width",54)
        filesMock.tileSize=1
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
    }
    // Files' one row is the way around: the size and the order are on the
    // actions sheet from search, so the crumbs have the row; the path is
    // typed at the empty end of the crumbs, and Refresh is on F5.
    // An application's Open and Save answered by Files: the top line in
    // place of the modes, the types, the name to save as, Cancel, and Open
    // or Save, which ask before replacing.
    function test_filesPick() {
        launcher.fileBrowser=filesMock
        filesMock.selectedPath=""
        filesMock.selecting=false
        filesMock.placeKind="folder"
        controller.picks=[]
        controller.pickFilters=[]
        controller.pickCancels=0
        controller.takenPaths=[]
        controller.pick={handle:"/request/1",kind:"open",heading:"Open a picture",app:"Kate",multiple:false,directory:false,
            filters:[{name:"Images",patterns:["*.jpg"],mimeTypes:[]},{name:"All files",patterns:["*"],mimeTypes:[]}],
            filter:0,name:"",folder:"",accept:"",files:[]}
        verify(launcher.picking)
        launcher.setDrawerOpen(true,"files")
        tryCompare(launcher,"drawerProgress",1)
        wait(250)
        const title=findChild(launcher,"pick-title")
        verify(title.visible)
        // The places show their names while choosing, though Search floats.
        const pane=findChild(launcher,"files-pane")
        verify(pane.card)
        verify(pane.placesOpen && !pane.iconsOnly)
        // Centred over the window that asked, inside the room.
        const s=findChild(launcher,"launcher-sheet")
        const before=s.x
        compare(before,(controller.availableArea.width-s.width)/2)
        controller.pickParent=Qt.rect(600,100,400,500)
        tryCompare(s,"x",controller.availableArea.width-20-s.width)
        controller.pickParent=Qt.rect(100,100,600,500)
        tryCompare(s,"x",Math.max(20,100+(600-s.width)/2))
        controller.pickParent=Qt.rect(0,0,0,0)
        tryCompare(s,"x",before)
        compare(findChild(launcher,"pick-heading").text,"Open a picture")
        compare(findChild(launcher,"pick-app").text,"for Kate")
        verify(!findChild(launcher,"files-pill").visible)
        verify(!findChild(launcher,"home-dot").visible)
        verify(!findChild(launcher,"window-expand").visible)
        verify(!findChild(launcher,"window-pop-out").visible)
        verify(findChild(launcher,"window-close").visible)
        verify(!findChild(launcher,"files-open-row").visible)
        // What Files does with a chosen file waits; only choosing is offered.
        filesMock.selectedPath="/home/test/Notes.txt"
        verify(!findChild(launcher,"selection-copy").visible)
        verify(!findChild(launcher,"more-actions").visible)
        filesMock.selectedPath=""
        const row=findChild(launcher,"files-pick-row")
        verify(row.visible)
        const type=findChild(launcher,"files-pick-type")
        verify(type.visible)
        compare(type.label,"Images")
        verify(!findChild(launcher,"files-pick-field").visible)
        const accept=findChild(launcher,"files-pick-accept")
        compare(accept.label,"Open")
        verify(!accept.enabled)
        // A folder chosen is no file to open.
        filesMock.selectedPath="/home/test/Projects"
        verify(!accept.enabled)
        filesMock.selectedPath="/home/test/Notes.txt"
        verify(accept.enabled)
        compare(findChild(launcher,"files-pick-name").text,"Notes.txt")
        mouseClick(accept,accept.width/2,accept.height/2)
        compare(controller.picks.length,1)
        compare(controller.picks[0][0],["/home/test/Notes.txt"])
        compare(controller.picks[0][1],0)
        // A file opened is the one chosen.
        filesMock.pickRequested(["/home/test/Notes.txt"])
        compare(controller.picks.length,2)
        // The types, from the pill.
        mouseClick(type,type.width/2,type.height/2)
        const types=findChild(launcher,"files-pick-types")
        tryCompare(types,"opened",true)
        let allFiles=null
        for (const line of types.contentItem.children) if (line.text==="All files") allFiles=line
        verify(allFiles)
        mouseClick(allFiles,allFiles.width/2,allFiles.height/2)
        compare(controller.pickFilters,[1])
        tryCompare(types,"opened",false)
        const cancel=findChild(launcher,"files-pick-cancel")
        mouseClick(cancel,cancel.width/2,cancel.height/2)
        compare(controller.pickCancels,1)

        // Saving: the name chosen up to its ending, and a name already
        // there replaced only once the person says so.
        filesMock.selectedPath=""
        controller.pick={handle:"/request/2",kind:"save",heading:"Save a picture",app:"",multiple:false,directory:false,
            filters:[],filter:-1,name:"Lake view.jpg",folder:"",accept:"",files:[]}
        verify(findChild(launcher,"pick-title").visible)
        verify(!findChild(launcher,"pick-app").visible)
        verify(!type.visible)
        verify(findChild(launcher,"files-pick-field").visible)
        const name=findChild(launcher,"files-pick-save-name")
        compare(name.text,"Lake view.jpg")
        compare(name.selectedText,"Lake view")
        compare(accept.label,"Save")
        verify(accept.enabled)
        controller.takenPaths=["/home/test/Lake view.jpg"]
        mouseClick(accept,accept.width/2,accept.height/2)
        const replace=findChild(launcher,"files-pick-replace")
        tryCompare(replace,"opened",true)
        compare(controller.picks.length,2)
        replace.accept()
        tryCompare(replace,"opened",false)
        compare(controller.picks.length,3)
        compare(controller.picks[2][0],["/home/test/Lake view.jpg"])
        // A file chosen lends its name.
        filesMock.selectedPath="/home/test/Notes.txt"
        compare(name.text,"Notes.txt")
        compare(name.selectedText,"Notes")
        controller.takenPaths=[]
        name.text="Shore"
        name.forceActiveFocus()
        keyClick(Qt.Key_Return)
        compare(controller.picks[3][0],["/home/test/Shore"])

        // A folder: the one chosen, or the one shown.
        filesMock.selectedPath=""
        controller.pick={handle:"/request/3",kind:"open",heading:"Choose a folder",app:"",multiple:false,directory:true,
            filters:[],filter:-1,name:"",folder:"",accept:"",files:[]}
        compare(accept.label,"Choose")
        verify(accept.enabled)
        mouseClick(accept,accept.width/2,accept.height/2)
        compare(controller.picks[4][0],["/home/test"])
        filesMock.selectedPath="/home/test/Projects"
        mouseClick(accept,accept.width/2,accept.height/2)
        compare(controller.picks[5][0],["/home/test/Projects"])

        filesMock.selectedPath=""
        controller.pick=({})
        verify(!launcher.picking)
        verify(findChild(launcher,"files-pill").visible)
        verify(findChild(launcher,"window-expand").visible)
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
    }
    // Each window button names itself, and the name is what its tooltip
    // shows under a pointer: Expand or Make smaller, Pop out by what it
    // opens, and Close Search.
    // Apps pops out too: Pop out in Apps opens Apps' own window with what
    // was typed, and Search closes.
    function test_appsPopsOut() {
        launcher.setDrawerOpen(true,"apps")
        tryCompare(launcher,"drawerProgress",1)
        const popOut=findChild(launcher,"window-pop-out")
        tryVerify(() => popOut.visible)
        compare(popOut.name,"Open Apps in its own window")
        const before=controller.closes
        mouseClick(popOut,popOut.width/2,popOut.height/2)
        compare(controller.appsWindows,1)
        verify(controller.closes > before)
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
    }
    // Ask and People have Expand and Pop out as Apps does: Pop out opens
    // that mode's own window with what was typed, and Search closes; back on
    // the first screen, Expand gives way to Search's own size.
    function test_askAndPeoplePopOut() {
        results.helpers = [{id: "update", title: "Check for updates", more: false}]
        launcher.showHelpers(true)
        verify(launcher.helpersShown)
        const expand=findChild(launcher,"window-expand")
        const popOut=findChild(launcher,"window-pop-out")
        tryVerify(() => expand.visible && popOut.visible)
        compare(popOut.name,"Open Ask in its own window")
        mouseClick(expand,expand.width/2,expand.height/2)
        verify(controller.drawerExpanded)
        launcher.showHelpers(false)
        tryVerify(() => !controller.drawerExpanded)
        launcher.showHelpers(true)
        launcher.query.text = "space"
        const before=controller.closes
        mouseClick(popOut,popOut.width/2,popOut.height/2)
        compare(controller.modeWindows[controller.modeWindows.length - 1],"helpers")
        compare(controller.typedForWindow,"space")
        verify(controller.closes > before)
        launcher.query.text = ""
        launcher.showHelpers(false)
        launcher.peopleClient = peopleStub
        launcher.showPeople(true)
        verify(launcher.peopleShown)
        tryVerify(() => expand.visible && popOut.visible)
        compare(popOut.name,"Open People in its own window")
        mouseClick(popOut,popOut.width/2,popOut.height/2)
        compare(controller.modeWindows[controller.modeWindows.length - 1],"people")
        launcher.showPeople(false)
        launcher.peopleClient = null
        // Expanded, moving from Apps to Ask keeps the size, and Ask's tiles
        // keep the rows they have floating, centred.
        results.helpers = ["update","install","apps","space","tidy","health","layouts","changes","restore","settings"]
            .map((id, i) => ({id: id, title: id, more: i >= 5}))
        launcher.setDrawerOpen(true,"apps")
        tryCompare(launcher,"drawerProgress",1)
        controller.setDrawerExpanded(true, true)
        const helpersPill=findChild(launcher,"helpers-pill")
        tryVerify(() => helpersPill.visible)
        mouseClick(helpersPill,helpersPill.width/2,helpersPill.height/2)
        tryVerify(() => launcher.helpersShown)
        wait(50)
        verify(controller.drawerExpanded)
        const row=findChild(launcher,"helpers-row")
        verify(row.rowWidth <= 840)
        // And from Ask back to Apps.
        const appsPill=findChild(launcher,"apps-pill")
        mouseClick(appsPill,appsPill.width/2,appsPill.height/2)
        tryCompare(launcher,"drawerProgress",1)
        verify(controller.drawerExpanded)
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
        controller.setDrawerExpanded(true, true)
        launcher.showHelpers(true)
        launcher.showHelpers(false)
        tryVerify(() => !controller.drawerExpanded)
        results.helpers = []
    }
    function test_windowButtonsSayTheirNames() {
        launcher.fileBrowser=filesMock
        launcher.setDrawerOpen(true,"files")
        tryCompare(launcher,"drawerProgress",1)
        const expand=findChild(launcher,"window-expand")
        const popOut=findChild(launcher,"window-pop-out")
        const close=findChild(launcher,"window-close")
        tryVerify(() => expand.visible && popOut.visible && close.visible)
        compare(expand.name,"Expand")
        compare(popOut.name,"Open Files in its own window")
        compare(close.name,"Close Search")
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
    }
    function test_filesRow() {
        launcher.fileBrowser=filesMock
        filesMock.selectedPath=""
        filesMock.selecting=false
        filesMock.placeKind="folder"
        filesMock.tileSize=1
        launcher.setDrawerOpen(true,"files")
        tryCompare(launcher,"drawerProgress",1)
        wait(250)
        const row=findChild(launcher,"files-row")
        const navigation=findChild(launcher,"files-navigation")
        // The crumbs have the row; nothing waits at its end.
        verify(navigation.width >= row.width - 12)
        const actions=openDrawerActions("files-actions-sheet")
        const size=findChild(launcher,"files-size")
        const sort=findChild(launcher,"files-sort")
        verify(size.visible && sort.visible)
        verify(sort.mapToItem(null,0,sort.height).y <= size.mapToItem(null,0,0).y+1)
        const larger=findChild(launcher,"files-size-larger")
        mouseClick(larger,larger.width/2,larger.height/2)
        compare(filesMock.tileSize,2)
        verify(actions.opened)
        actions.close()
        tryCompare(actions,"opened",false)
        verify(!findChild(launcher,"path-toggle"))
        const end=findChild(launcher,"path-open-area")
        const editor=findChild(launcher,"path-editor")
        verify(!editor.visible)
        mouseClick(end,end.width/2,end.height/2)
        tryVerify(() => editor.visible && editor.activeFocus)
        compare(editor.text,"/home/test")
        keyClick(Qt.Key_Escape)
        verify(!editor.visible)
        const refreshes=filesMock.refreshes
        findChild(launcher,"files-grid").forceActiveFocus()
        keyClick(Qt.Key_F5)
        compare(filesMock.refreshes,refreshes+1)
        // A chosen file's actions take the right side.
        filesMock.selectedPath="/home/test/Notes.txt"
        verify(findChild(launcher,"selection-copy").visible)
        filesMock.selectedPath=""
        // A long path with a search typed and a status line: the crumbs keep
        // whole names, the first fold into "…", and the status line gives
        // way before any crumb is cut.
        const crumbs=findChild(launcher,"files-crumbs")
        const longCrumbs=[{label:"Home",path:"/home/test"}]
        for (const name of ["Projects","Good Input Clients","Spring Catalogue","Photography Selects","Final Exports"])
            longCrumbs.push({label:name,path:longCrumbs[longCrumbs.length-1].path+"/"+name})
        filesMock.crumbs=longCrumbs
        filesMock.filter="trip"
        filesMock.operationStatus="That item is no longer in Trash."
        wait(50)
        const whole=() => {
            const shown=crumbs.contentItem.children.filter(c => c.visible && c.width>0 && c.height>0)
            return shown.every(c => c.x>=crumbs.contentX-0.5 && c.x+c.width<=crumbs.contentX+crumbs.width+0.5)
        }
        tryVerify(whole)
        compare(crumbs.model[crumbs.model.length-1].label,"Final Exports")
        if (crumbs.model.length<longCrumbs.length) {
            compare(crumbs.model[0].label,"…")
            verify(!findChild(launcher,"file-operation-status").visible
                || findChild(launcher,"file-operation-status").width>=72)
        }
        filesMock.crumbs=[{label:"Home",path:"/home/test"}]
        filesMock.filter=""
        filesMock.operationStatus=""
        filesMock.tileSize=1
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
    }
    // The places: + beside Fold, each place's own sheet, which show, the
    // edge dragged to a width, and Trash's own actions.
    function test_filesPlaces() {
        launcher.fileBrowser=filesMock
        filesMock.selectedPath=""
        filesMock.selecting=false
        filesMock.placeKind="folder"
        filesMock.placeCalls=[]
        filesMock.placesWidth=0
        filesMock.places=[{label:"Recent",path:"recentlyused:/",icon:"document-open-recent",section:"places"},
            {id:"/0",label:"Home",path:"/home/test",icon:"user-home",section:"places",system:true},
            {id:"/1",label:"Projects",path:"/home/test/Projects",icon:"folder",section:"places",system:false},
            {id:"/2",label:"Trash",path:"trash:/",icon:"user-trash",section:"places",system:true}]
        controller.drawerExpanded=true
        launcher.setDrawerOpen(true,"files")
        tryCompare(launcher,"drawerProgress",1)
        wait(250)
        const places=findChild(launcher,"files-places")
        findChild(launcher,"files-pane").placesOpen=true
        tryCompare(places,"width",170)
        // + opens its sheet; this folder is already a place.
        const add=findChild(launcher,"files-places-add")
        verify(add.visible)
        const fold=findChild(launcher,"files-places-fold")
        verify(fold.x+fold.width < add.x)
        mouseClick(add,add.width/2,add.height/2)
        const addSheet=findChild(launcher,"places-add-sheet")
        tryCompare(addSheet,"opened",true)
        verify(!findChild(launcher,"places-add-this").enabled)
        findChild(launcher,"places-show-hide").choose()
        const shown=findChild(launcher,"places-shown-sheet")
        tryCompare(shown,"opened",true)
        const shownList=findChild(launcher,"places-shown-list")
        verify(shownList)
        tryCompare(shownList,"count",3)
        const eye=findChild(shownList.itemAtIndex(2),"places-shown-eye-Music")
        verify(eye)
        compare(eye.glyph,"eye-off")
        mouseClick(eye,eye.width/2,eye.height/2)
        compare(filesMock.placeCalls,["hide /2 false"])
        shown.close()
        tryCompare(shown,"opened",false)
        // A place's sheet: KDE's own hide, the person's own also go.
        const home=findChild(launcher,"files-place-Home")
        mouseClick(home,home.width/2,home.height-20,Qt.RightButton)
        const sheet=findChild(launcher,"place-sheet")
        tryCompare(sheet,"opened",true)
        verify(findChild(launcher,"place-hide").visible)
        verify(!findChild(launcher,"place-remove").visible)
        findChild(launcher,"place-hide").choose()
        compare(filesMock.placeCalls[1],"hide /0 true")
        const projects=findChild(launcher,"files-place-Projects")
        mouseClick(projects,projects.width/2,projects.height-20,Qt.RightButton)
        tryCompare(sheet,"opened",true)
        verify(findChild(launcher,"place-remove").visible)
        findChild(launcher,"place-remove").choose()
        compare(filesMock.placeCalls[2],"remove /1")
        const trash=findChild(launcher,"files-place-Trash")
        mouseClick(trash,trash.width/2,trash.height-20,Qt.RightButton)
        tryCompare(sheet,"opened",true)
        verify(findChild(launcher,"place-empty-trash").visible)
        verify(!findChild(launcher,"place-remove").visible)
        sheet.close()
        // The edge: dragged out to a width it keeps, dragged in it folds.
        const edge=findChild(launcher,"files-places-edge")
        const at=edge.mapToItem(launcher,0,edge.height/2)
        mousePress(launcher,at.x,at.y)
        mouseMove(launcher,at.x+20,at.y)
        mouseMove(launcher,at.x+40,at.y)
        mouseRelease(launcher,at.x+40,at.y)
        tryCompare(filesMock,"placesWidth",210)
        filesMock.placesWidth=210
        tryCompare(places,"width",210)
        const at2=edge.mapToItem(launcher,0,edge.height/2)
        mousePress(launcher,at2.x,at2.y)
        mouseMove(launcher,at2.x-60,at2.y)
        mouseMove(launcher,at2.x-120,at2.y)
        mouseRelease(launcher,at2.x-120,at2.y)
        tryCompare(places,"width",54)
        compare(filesMock.placesWidth,210)
        mouseClick(fold)
        tryCompare(places,"width",210)
        filesMock.placesWidth=0
        // In Trash, chosen files go back or are deleted for good.
        filesMock.placeKind="trash"
        filesMock.selectedPath="/home/test/Notes.txt"
        verify(findChild(launcher,"selection-restore").visible)
        verify(findChild(launcher,"selection-delete").visible)
        verify(!findChild(launcher,"selection-copy").visible)
        verify(!findChild(launcher,"selection-trash").visible)
        wait(50)
        const restore=findChild(launcher,"selection-restore")
        mouseClick(restore,restore.width/2,restore.height/2)
        compare(filesMock.restores,1)
        const del=findChild(launcher,"selection-delete")
        mouseClick(del,del.width/2,del.height/2)
        const confirm=findChild(launcher,"delete-confirm")
        tryCompare(confirm,"opened",true)
        confirm.accept()
        compare(filesMock.deletes,1)
        tryCompare(confirm,"opened",false)
        filesMock.selectedPath=""
        filesMock.placeKind="folder"
        filesMock.places=[{label:"Home",path:"/home/test",icon:"user-home"},{label:"Downloads",path:"/home/test/Downloads",icon:"folder-download"}]
        controller.drawerExpanded=false
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
    }
    // Drives follow the places under a rule: a tap opens one, and one plugged
    // in ejects from its own button, by mouse and by touch. Busy, a drive says
    // what it is doing and takes no tap.
    function test_filesDrives() {
        launcher.fileBrowser=filesMock
        launcher.setDrawerOpen(true,"files")
        controller.setDrawerExpanded(true,true) // names and eject buttons show at full size
        tryCompare(launcher,"drawerProgress",1)
        wait(250) // the sheet's own growth settles before the rows are tapped
        const home={label:"Home",path:"/home/test",icon:"user-home",section:"places"}
        const root={label:"ROOTFS",path:"/",icon:"drive-harddisk",section:"drives",drive:"root",mounted:true,canEject:false,busy:false,note:""}
        const stick={label:"STICK",path:"/run/media/test/STICK",icon:"drive-removable-media",section:"drives",drive:"stick",mounted:true,canEject:true,busy:false,note:""}
        filesMock.places=[home,root,stick]
        const rootRow=findChild(launcher,"files-place-ROOTFS"), stickRow=findChild(launcher,"files-place-STICK")
        verify(rootRow && stickRow)
        verify(rootRow.firstDrive && !stickRow.firstDrive && !findChild(launcher,"files-place-Home").firstDrive)
        verify(!findChild(launcher,"files-eject-ROOTFS").visible)
        const eject=findChild(launcher,"files-eject-STICK")
        verify(eject.visible)
        filesMock.navigated=[]; filesMock.drivesOpened=[]; filesMock.drivesEjected=[]
        mouseClick(stickRow,30,stickRow.height-27)
        compare(filesMock.drivesOpened,["stick"])
        mouseClick(eject)
        compare(filesMock.drivesEjected,["stick"])
        compare(filesMock.drivesOpened,["stick"]) // the button opens nothing
        const touch=touchEvent(launcher)
        touch.press(0,eject,eject.width/2,eject.height/2).commit(); wait(20)
        touch.release(0,eject,eject.width/2,eject.height/2).commit(); wait(20)
        compare(filesMock.drivesEjected,["stick","stick"])
        mouseClick(findChild(launcher,"files-place-Home"),30,27)
        compare(filesMock.navigated,["/home/test"])
        filesMock.places=[home,root,Object.assign({},stick,{busy:true,note:"Ejects when done"})]
        const busyRow=findChild(launcher,"files-place-STICK")
        verify(!findChild(launcher,"files-eject-STICK").visible)
        const note=findChild(launcher,"files-place-note-STICK")
        verify(note.visible)
        compare(note.text,"Ejects when done")
        verify(!findChild(launcher,"files-place-note-ROOTFS").visible)
        mouseClick(busyRow,30,busyRow.height-27)
        compare(filesMock.drivesOpened,["stick"])
        // Another application's request for Properties opens them once the file shows.
        filesMock.places=[home]
        filesMock.describedPath=""
        filesMock.revealPath="/home/test/Notes.txt"
        filesMock.revealProperties=true
        filesMock.changed()
        tryCompare(filesMock,"revealPath","")
        compare(filesMock.revealProperties,false)
        compare(filesMock.describedPath,"/home/test/Notes.txt")
        findChild(launcher,"properties-sheet").close()
        launcher.setDrawerOpen(false)
        tryCompare(launcher,"drawerProgress",0)
    }
    // The keys at their tallest (52%) and shortest (32%) in this 800-high window.
    readonly property rect tallKeys: Qt.rect(0, 384, 1000, 416)
    readonly property rect shortKeys: Qt.rect(0, 544, 1000, 256)
    function bottomOf(item) { return item.mapToItem(launcher, 0, item.height).y }
    function test_keysKeepSearchAbove() {
        const sheet = findChild(launcher, "launcher-sheet")
        const query = findChild(launcher, "search-query")
        const field = findChild(launcher, "search-field")
        const list = findChild(launcher, "search-result-list")
        results.clear()
        for (let i = 0; i < 12; ++i)
            results.append({display: "Window " + i, decoration: "preferences-system-windows", subtext: "Settings"})
        launcher.recentApps = false
        launcher.recentFiles = false
        query.text = "window"
        // With the field alone, the results take Search's largest size, as
        // far as the screen allows.
        tryCompare(sheet, "height", 700)
        tryCompare(sheet, "y", 20)
        const fieldAt = field.mapToItem(launcher, 0, 0).y
        const modes = findChild(launcher, "mode-row")
        // The tallest keys: Search keeps its place, and its lower edge stops
        // 24 above them; the field and the modes stay.
        launcher.keysRect = tallKeys
        tryCompare(sheet, "height", 340)
        compare(sheet.y, 20)
        compare(field.mapToItem(launcher, 0, 0).y, fieldAt)
        if (modes) verify(modes.opacity > 0)
        verify(bottomOf(sheet) <= 360.5)
        verify(bottomOf(field) < 360)
        verify(list.height >= 2 * 56)
        verify(bottomOf(list) <= 360.5)
        // The shortest keys: the same place, a longer list.
        launcher.keysRect = shortKeys
        tryCompare(sheet, "height", 500)
        compare(sheet.y, 20)
        verify(bottomOf(sheet) <= 520.5)
        // Keys that would leave less than the field and a little under it
        // lift Search only by what they lack.
        launcher.keysRect = Qt.rect(0, 200, 1000, 600)
        tryCompare(sheet, "height", 160)
        tryCompare(sheet, "y", 16)
        verify(bottomOf(field) < 176)
        // The keys go down and the sheet returns.
        launcher.keysRect = Qt.rect(0, 0, 0, 0)
        tryCompare(sheet, "height", 700)
        tryCompare(sheet, "y", 20)
        compare(field.mapToItem(launcher, 0, 0).y, fieldAt)
        query.text = ""
        results.clear()
        launcher.recentApps = true
        launcher.recentFiles = true
    }
    function test_keysKeepGuestInItsRoom() {
        const sheet = findChild(launcher, "launcher-sheet")
        controller.guestMode = true
        tryCompare(sheet, "y", controller.guestY)
        launcher.keysRect = tallKeys
        // A guest stays where Kadunce put it and shortens instead, to whole
        // sections: here no section fits whole, so only the field shows.
        tryCompare(sheet, "height", sheet.fieldOnlyHeight)
        verify(sheet.height <= 360 - controller.guestY)
        tryCompare(sheet, "y", controller.guestY)
        tryCompare(sheet, "x", controller.guestX)
        launcher.keysRect = Qt.rect(0, 0, 0, 0)
        tryCompare(sheet, "height", controller.guestHeight)
        controller.guestMode = false
    }
    // Resting with the keys up, what is under the field shows in whole
    // sections, never a heading without what it heads: Search lifts as far
    // as the first section needs, and where even that cannot fit above the
    // keys, only the field shows.
    function test_keysShowWholeSections() {
        launcher.fileBrowser = filesMock
        fillRecent(20)
        launcher.recentFiles = false
        controller.opened()
        waitForOpen()
        const sheet = findChild(launcher, "launcher-sheet")
        const row = findChild(launcher, "first-row")
        tryCompare(sheet, "height", 328)
        const restY = sheet.y
        // Recent apps and Shelves would fit only in part: Recent apps show whole.
        launcher.savedSites = savedStub
        tryCompare(row, "sections", 3)
        launcher.keysRect = tallKeys
        const chrome = sheet.sectionsChrome
        tryCompare(sheet, "height", chrome + row.firstReach)
        tryVerify(() => bottomOf(sheet) <= 360.5)
        // Keys that leave less than the first section lift Search for it.
        launcher.keysRect = Qt.rect(0, 366, 1000, 434)
        tryCompare(sheet, "height", chrome + row.firstReach)
        tryVerify(() => sheet.y < restY && bottomOf(sheet) <= 342.5)
        // Keys that leave no room for it even lifted: the field alone.
        launcher.keysRect = Qt.rect(0, 200, 1000, 600)
        tryCompare(sheet, "height", sheet.fieldOnlyHeight)
        launcher.keysRect = Qt.rect(0, 0, 0, 0)
        launcher.savedSites = null
        launcher.recentFiles = true
    }
    function test_keysKeepDrawersAbove() {
        const sheet = findChild(launcher, "launcher-sheet")
        launcher.setDrawerOpen(true)
        controller.setDrawerExpanded(true, true)
        tryCompare(sheet, "height", 720)
        launcher.keysRect = tallKeys
        tryCompare(sheet, "height", 350)
        compare(sheet.y, 10)
        const grid = findChild(launcher, "application-grid")
        // At least a row of applications.
        verify(grid.height > 112)
        verify(bottomOf(grid) <= 360.5)
        // Search, in the drawer's header, stays in view above the keys.
        tryCompare(launcher, "drawerProgress", 1)
        const field = findChild(launcher, "search-field")
        verify(field.mapToItem(launcher, 0, 0).y >= sheet.y)
        verify(bottomOf(field) < grid.mapToItem(launcher, 0, 0).y)
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        // Files keeps its folder, path and actions; tabs and Open step aside.
        // With the field alone, Files opens at Search's largest size.
        launcher.recentApps = false
        launcher.recentFiles = false
        launcher.fileBrowser = filesMock
        filesMock.selecting = false
        filesMock.selectedPath = ""
        launcher.keysRect = Qt.rect(0, 0, 0, 0)
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        const tabs = findChild(launcher, "files-tabs")
        const openRow = findChild(launcher, "files-open-row")
        // One tab gives its row back to the folder; Open shows only once a
        // file is chosen, its room kept so choosing never shrinks the grid
        // under the pointer.
        const openButton = findChild(launcher, "open-file")
        const filesGrid = findChild(launcher, "files-grid")
        verify(!tabs.visible && openRow.visible)
        compare(openButton.opacity, 0)
        verify(!openButton.enabled)
        const gridHeight = filesGrid.height
        filesMock.selectedPath = "/home/test/Notes.txt"
        compare(openButton.opacity, 1)
        compare(filesGrid.height, gridHeight)
        filesMock.selectedPath = ""
        const navigation = findChild(launcher, "files-navigation")
        const actionRow = findChild(launcher, "files-actions")
        // One row under search: the path, then the actions at its end.
        compare(actionRow.mapToItem(launcher, 0, 0).y, navigation.mapToItem(launcher, 0, 0).y)
        const filesY = sheet.y
        launcher.keysRect = tallKeys
        // Files, not expanded, keeps its place too: only its foot rises, to
        // 24 above the keys.
        tryCompare(sheet, "height", 360 - filesY)
        compare(sheet.y, filesY)
        const pane = findChild(launcher, "files-pane")
        verify(pane.compact)
        verify(!tabs.visible && !openRow.visible)
        const files = findChild(launcher, "files-grid")
        const actions = findChild(launcher, "files-navigation")
        tryVerify(() => files.height >= 100)
        verify(actions.visible)
        verify(bottomOf(files) <= 360.5)
        verify(bottomOf(actions) < bottomOf(files))
        verify(field.mapToItem(launcher, 0, 0).y >= sheet.y)
        verify(bottomOf(field) < navigation.mapToItem(launcher, 0, 0).y)
        // Keys up, the same row.
        compare(actionRow.mapToItem(launcher, 0, 0).y, navigation.mapToItem(launcher, 0, 0).y)
        verify(actionRow.mapToItem(launcher, 0, 0).x >= navigation.mapToItem(launcher, navigation.width, 0).x)
        verify(actionRow.mapToItem(launcher, actionRow.width, 0).x <= pane.mapToItem(launcher, pane.width, 0).x + 0.5)
        // Menus open above the keys.
        compare(findChild(launcher, "file-context-menu").bottomMargin, launcher.keysReach)
        compare(launcher.keysReach, 426)
        launcher.keysRect = Qt.rect(0, 0, 0, 0)
        tryVerify(() => !pane.compact)
        filesMock.selectedPath = "/home/test/Notes.txt"
        verify(openRow.visible)
        filesMock.selectedPath = ""
        // A second tab brings the tab row back.
        filesMock.tabs = [{label:"Home",path:"/home/test"}, {label:"Downloads",path:"/home/test/Downloads"}]
        verify(tabs.visible)
        filesMock.tabs = [{label:"Home",path:"/home/test"}]
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        launcher.recentApps = true
        launcher.recentFiles = true
        // Resting lower, under a maximized window's top rows, Files lifts
        // with the tallest keys so a row of files still shows.
        launcher.restingClear = 95
        launcher.keysRect = Qt.rect(0, 0, 0, 0)
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        wait(300)
        const placed = sheet.y
        verify(placed >= 95)
        launcher.keysRect = tallKeys
        tryVerify(() => sheet.y < placed && bottomOf(sheet) <= 360.5)
        tryVerify(() => findChild(launcher, "files-grid").height >= 100)
        launcher.keysRect = Qt.rect(0, 0, 0, 0)
        tryCompare(sheet, "y", placed)
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        launcher.restingClear = 0
    }
    function test_filesSearchInsideAndRecent() {
        launcher.fileBrowser = filesMock
        filesMock.placeKind = "folder"
        filesMock.searchText = ""
        filesMock.searchedFor = []
        filesMock.selectedPath = ""
        filesMock.selecting = false
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        const query = findChild(launcher, "search-query")
        const pill = findChild(launcher, "search-inside")
        // Nothing typed: no pill.
        verify(!pill.visible)
        // Typing narrows the folder and offers the deeper search.
        query.forceActiveFocus()
        query.text = "plan"
        compare(filesMock.filter, "plan")
        tryVerify(() => pill.visible)
        wait(50) // the row lays out the pill that came with the text
        mouseClick(pill, pill.width / 2, pill.height / 2)
        compare(filesMock.searchedFor, ["plan"])
        // Enter with nothing chosen searches too; with a file chosen it opens it.
        query.forceActiveFocus()
        keyClick(Qt.Key_Return)
        compare(filesMock.searchedFor, ["plan", "plan"])
        filesMock.selectedPath = "/home/test/Notes.txt"
        verify(!pill.visible)
        const opens = filesMock.openCalls
        keyClick(Qt.Key_Return)
        compare(filesMock.openCalls, opens + 1)
        compare(filesMock.searchedFor.length, 2)
        filesMock.selectedPath = ""
        // Showing that search: the pill waits for different text.
        filesMock.placeKind = "search"
        filesMock.searchText = "plan"
        verify(!pill.visible)
        verify(!findChild(launcher, "new-folder").visible)
        query.text = "plans"
        tryVerify(() => pill.visible)
        // Opening a folder from the results sets the text aside.
        filesMock.filterCleared()
        compare(query.text, "")
        compare(filesMock.filter, "")
        // Recent: no pill, nothing to create or paste into, order fixed.
        filesMock.placeKind = "recent"
        filesMock.searchText = ""
        filesMock.canPaste = true
        query.text = "notes"
        wait(20)
        verify(!pill.visible)
        verify(!findChild(launcher, "new-folder").visible)
        verify(!findChild(launcher, "paste-here").visible)
        compare(findChild(launcher, "files-sort").fixed, true)
        filesMock.searching = true
        filesMock.entries = []
        compare(findChild(launcher, "files-empty").text, "Searching…")
        filesMock.searching = false
        compare(findChild(launcher, "files-empty").text, "Nothing used recently")
        filesMock.placeKind = "search"
        compare(findChild(launcher, "files-empty").text, "Nothing found")
        // Back in a folder, everything returns.
        filesMock.placeKind = "folder"
        filesMock.entries = [{name:"Projects",path:"/home/test/Projects",directory:true,icon:"folder",detail:"Folder"}, {name:"Notes.txt",path:"/home/test/Notes.txt",directory:false,icon:"text-plain",detail:"842 B"}]
        verify(findChild(launcher, "paste-here").visible)
        compare(findChild(launcher, "files-sort").fixed, false)
        filesMock.canPaste = false
        query.text = ""
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }
    function test_filesProperties() {
        launcher.fileBrowser = filesMock
        filesMock.selectedPath = ""
        filesMock.selecting = false
        filesMock.placeKind = "folder"
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        const more = findChild(launcher, "more-actions")
        verify(!more.visible)
        // One file chosen: its properties are in its own menu.
        filesMock.selectedPath = "/home/test/Notes.txt"
        verify(more.visible)
        wait(50) // the row lays out the pills that came with the choice
        mouseClick(more, more.width / 2, more.height / 2)
        const properties = findChild(launcher, "context-properties")
        tryVerify(() => properties.visible && properties.enabled)
        properties.choose()
        compare(filesMock.describedPath, "/home/test/Notes.txt")
        const sheet = findChild(launcher, "properties-sheet")
        tryCompare(sheet, "opened", true)
        compare(findChild(launcher, "properties-name").text, "Notes.txt")
        const rows = findChild(launcher, "properties-rows")
        compare(rows.count, 2)
        compare(rows.itemAt(0).objectName, "properties-row-Kind")
        compare(rows.itemAt(1).objectName, "properties-row-Size")
        const stops = filesMock.stops
        const close = findChild(launcher, "properties-close")
        mouseClick(close, close.width / 2, close.height / 2)
        tryCompare(sheet, "opened", false)
        compare(filesMock.stops, stops + 1)
        // Alt+Enter does the same.
        filesMock.describedPath = ""
        findChild(launcher, "files-grid").forceActiveFocus()
        keyClick(Qt.Key_Return, Qt.AltModifier)
        compare(filesMock.describedPath, "/home/test/Notes.txt")
        tryCompare(sheet, "opened", true)
        sheet.close()
        tryCompare(sheet, "opened", false)
        verify(findChild(launcher, "context-properties"))
        filesMock.selectedPath = ""
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }
    function test_filesNameTaken() {
        launcher.fileBrowser = filesMock
        filesMock.answers = []
        filesMock.selectedPath = ""
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        const sheet = findChild(launcher, "name-taken-sheet")
        verify(!sheet.opened)
        filesMock.question = {name: "a.txt", folder: "dst", isFolder: false, several: true, canReplace: true,
            canSkip: true, canKeepBoth: true, existing: "5 bytes, modified Today", arriving: "5 bytes"}
        tryCompare(sheet, "opened", true)
        compare(findChild(launcher, "name-taken-title").text, "“a.txt” is already in dst")
        compare(findChild(launcher, "name-taken-existing").text, "5 bytes, modified Today")
        verify(findChild(launcher, "name-taken-skip").visible)
        compare(findChild(launcher, "name-taken-replace").text, "Replace")
        const keep = findChild(launcher, "name-taken-keep")
        // A sheet lays out its buttons before it is first drawn.
        const laidOut = () => keep.x !== findChild(launcher, "name-taken-replace").x
        tryVerify(laidOut)
        mouseClick(keep, keep.width / 2, keep.height / 2)
        compare(filesMock.answers, ["keep"])
        tryCompare(sheet, "opened", false)
        // For the rest.
        filesMock.question = {name: "b.txt", folder: "dst", isFolder: false, several: true, canReplace: true,
            canSkip: true, canKeepBoth: true, existing: "", arriving: ""}
        tryCompare(sheet, "opened", true)
        const rest = findChild(launcher, "name-taken-rest")
        compare(rest.checked, false)
        rest.checked = true
        tryVerify(laidOut)
        const replace = findChild(launcher, "name-taken-replace")
        mouseClick(replace, replace.width / 2, replace.height / 2)
        compare(filesMock.answers, ["keep", "replace+all"])
        tryCompare(sheet, "opened", false)
        // A folder is merged; Esc stops.
        filesMock.question = {name: "Photos", folder: "dst", isFolder: true, several: false, canReplace: true,
            canSkip: false, canKeepBoth: true, existing: "", arriving: ""}
        tryCompare(sheet, "opened", true)
        compare(findChild(launcher, "name-taken-replace").text, "Merge")
        verify(!findChild(launcher, "name-taken-skip").visible)
        keyClick(Qt.Key_Escape)
        tryCompare(sheet, "opened", false)
        compare(filesMock.answers, ["keep", "replace+all", "stop"])
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }
    function test_filesOpenWith() {
        launcher.fileBrowser = filesMock
        filesMock.openedWith = []
        filesMock.selectedPath = "/home/test/Notes.txt"
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        // A file nothing opens asks, as Open with… does.
        filesMock.applicationChoiceNeeded("/home/test/Notes.txt")
        const sheet = findChild(launcher, "open-with-sheet")
        tryCompare(sheet, "opened", true)
        compare(findChild(launcher, "open-with-title").text, "Open “Notes.txt” with")
        const list = findChild(launcher, "open-with-list")
        compare(list.count, 2)
        tryVerify(() => list.height > 0 && list.itemAtIndex(1) && list.itemAtIndex(1).y > 0)
        const all = findChild(launcher, "open-with-all")
        mouseClick(all, all.width / 2, all.height / 2)
        compare(list.count, 3)
        findChild(launcher, "open-with-filter").text = "ze"
        compare(list.count, 1)
        findChild(launcher, "open-with-always").checked = true
        tryVerify(() => list.itemAtIndex(0) && list.itemAtIndex(0).modelData.id === "zeta.desktop" && list.height > 0)
        const zeta = list.itemAtIndex(0)
        mouseClick(zeta, zeta.width / 2, zeta.height / 2)
        compare(filesMock.openedWith, ["/home/test/Notes.txt", "zeta.desktop", true])
        tryCompare(sheet, "opened", false)
        filesMock.selectedPath = ""
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }
    // A place that cannot be opened says why where its files would be and
    // offers the way back; it, and a folder that cannot be written, offer no
    // new folder; a filter that matches nothing says so.
    function test_filesCannotOpen() {
        launcher.fileBrowser = filesMock
        const savedEntries = filesMock.entries
        filesMock.placeKind = "folder"
        filesMock.selectedPath = ""
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        const actions = openDrawerActions("files-actions-sheet")
        const newFolder = findChild(launcher, "new-folder")
        verify(newFolder.visible)
        filesMock.readOnly = true
        verify(!newFolder.visible)
        verify(findChild(launcher, "files-sort").visible)
        filesMock.readOnly = false
        filesMock.entries = []
        filesMock.listingFailed = true
        filesMock.error = "You don't have permission to open “root”."
        const empty = findChild(launcher, "files-empty")
        compare(empty.text, "You don't have permission to open “root”.")
        verify(!newFolder.visible)
        const back = findChild(launcher, "files-way-back")
        verify(back.visible)
        compare(back.text, "Home")
        actions.close()
        filesMock.navigated = []
        // The test runner's synthetic click does not reach a tap handler over
        // the grid; the pill's own action does, and a pointer's real click
        // was checked in a sealed session.
        back.activate()
        compare(filesMock.navigated, ["/home/test"])
        filesMock.listingFailed = false
        filesMock.error = ""
        verify(!back.visible)
        filesMock.filter = "zebra"
        compare(empty.text, "Nothing here matches “zebra”")
        filesMock.filter = ""
        compare(empty.text, "No files here")
        filesMock.entries = savedEntries
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // A folder opens in a new tab from its menu; a file from Recent or a
    // search is shown in its folder; a search still looking can be stopped.
    function test_filesNewTabShowInFolderAndStop() {
        launcher.fileBrowser = filesMock
        filesMock.placeKind = "folder"
        filesMock.selectedPath = ""
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        const menu = findChild(launcher, "file-context-menu")
        const pane = findChild(launcher, "files-pane")
        pane.showActions("/home/test/Projects", true, Qt.point(40, 40))
        tryCompare(menu, "opened", true)
        const newTab = findChild(launcher, "context-new-tab")
        verify(newTab.visible)
        verify(!findChild(launcher, "context-show-in-folder").visible)
        filesMock.tabsOpened = []
        newTab.choose()
        compare(filesMock.tabsOpened, ["/home/test/Projects"])
        tryCompare(menu, "opened", false)
        filesMock.placeKind = "recent"
        pane.showActions("/home/test/Notes.txt", false, Qt.point(40, 40))
        tryCompare(menu, "opened", true)
        verify(!findChild(launcher, "context-new-tab").visible)
        const show = findChild(launcher, "context-show-in-folder")
        verify(show.visible)
        show.choose()
        compare(filesMock.shownInFolder, "/home/test/Notes.txt")
        filesMock.placeKind = "search"
        filesMock.searching = true
        const stop = findChild(launcher, "stop-search")
        verify(stop.visible)
        tryVerify(() => stop.width > 0 && stop.x >= 0)
        wait(50)
        mouseClick(stop, stop.width / 2, stop.height / 2)
        compare(filesMock.searchStops, 1)
        verify(!stop.visible)
        filesMock.placeKind = "folder"
        filesMock.selectedPath = ""
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // Files' order is on the actions sheet: its line names the order, and
    // opens the choices where the sheet was, under the button and inside
    // the pane; a line sets the order.
    function test_filesSortMenu() {
        launcher.fileBrowser = filesMock
        filesMock.placeKind = "folder"
        filesMock.sortMode = 0
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        const actions = openDrawerActions("files-actions-sheet")
        const sort = findChild(launcher, "files-sort")
        const menu = findChild(launcher, "files-sort-menu")
        compare(sort.value, "Name A–Z")
        const newFolder = findChild(launcher, "new-folder")
        // New folder first, then the order.
        verify(newFolder.mapToItem(null, 0, newFolder.height).y <= sort.mapToItem(null, 0, 0).y + 0.5)
        mouseClick(sort, sort.width / 2, sort.height / 2)
        tryCompare(menu, "opened", true)
        compare(actions.opened, false)
        const sheet = menu.parent
        verify(menu.x >= 0 && menu.x + menu.width <= sheet.width)
        const button = findChild(launcher, "drawer-actions")
        const buttonBottom = button.mapToItem(sheet, 0, button.height).y
        verify(menu.y > buttonBottom - 1)
        verify(menu.y + menu.height <= sheet.height + 0.5)
        menu.close()
        filesMock.placeKind = "recent"
        openDrawerActions("files-actions-sheet")
        compare(sort.value, "Recent")
        compare(sort.fixed, true)
        actions.close()
        filesMock.placeKind = "folder"
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // The actions button sits inside search, where the eye was, in either
    // drawer. Its sheet's Show hidden shows what is hidden, hidden files in
    // Files and hidden applications in Apps, and stays open as it changes;
    // the button wears a fine ring while hidden things show.
    function test_hiddenEye() {
        launcher.fileBrowser = filesMock
        filesMock.placeKind = "folder"
        filesMock.hidden = false
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        const button = findChild(launcher, "drawer-actions")
        const face = findChild(launcher, "drawer-actions-face")
        const field = findChild(launcher, "search-field")
        const query = findChild(launcher, "search-query")
        verify(button.visible && button.enabled)
        // Inside search, past what is typed.
        verify(button.mapToItem(null, 0, 0).x >= query.mapToItem(null, query.width, 0).x - 0.5)
        verify(button.mapToItem(null, button.width, 0).x <= field.mapToItem(null, field.width, 0).x - 10)
        verify(!button.showing)
        compare(face.border.width, 0)
        const filesActions = openDrawerActions("files-actions-sheet")
        const showFiles = findChild(launcher, "files-show-hidden")
        verify(showFiles.toggle && !showFiles.checked)
        mouseClick(showFiles, showFiles.width / 2, showFiles.height / 2)
        compare(filesMock.hidden, true)
        verify(showFiles.checked)
        verify(filesActions.opened)
        verify(button.showing)
        verify(face.border.width > 0)
        mouseClick(showFiles, showFiles.width / 2, showFiles.height / 2)
        compare(filesMock.hidden, false)
        filesActions.close()
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)

        // In Apps it stays on the field all the way in and out, never
        // riding up with the header from Search's foot.
        const fieldMiddle = () => field.mapToItem(null, 0, field.height / 2).y
        const buttonMiddle = () => button.mapToItem(null, 0, button.height / 2).y
        launcher.setDrawerOpen(true)
        let checked = 0
        tryVerify(() => {
            if (button.opacity > 0) {
                checked++
                if (Math.abs(buttonMiddle() - fieldMiddle()) > 0.5) return true
            }
            return launcher.drawerProgress === 1
        })
        compare(buttonMiddle(), fieldMiddle())
        verify(checked > 0)
        wait(250)
        verify(!catalog.showHidden)
        const appsActions = openDrawerActions("apps-actions")
        const showApps = findChild(launcher, "apps-show-hidden")
        mouseClick(showApps, showApps.width / 2, showApps.height / 2)
        verify(catalog.showHidden)
        verify(button.showing)
        verify(appsActions.opened)
        compare(filesMock.hidden, false)
        mouseClick(showApps, showApps.width / 2, showApps.height / 2)
        verify(!catalog.showHidden)
        appsActions.close()
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // The window's buttons end the row of modes, over search: Expand and
    // Close in both drawers, Pop out in Files only, Close last. A drawer
    // opens at Search's size; Expand fills the screen and brings it back.
    function test_drawerCorner_data() {
        return [{ tag: "apps", mode: "apps" }, { tag: "files", mode: "files" }]
    }
    function test_drawerCorner(data) {
        launcher.fileBrowser = filesMock
        filesMock.placeKind = "folder"
        launcher.setDrawerOpen(true, data.mode)
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        const expand = findChild(launcher, "window-expand")
        const popOut = findChild(launcher, "window-pop-out")
        const close = findChild(launcher, "window-close")
        const field = findChild(launcher, "search-field")
        const dot = findChild(launcher, "home-dot")
        const left = item => item.mapToItem(launcher, 0, 0).x
        const right = item => item.mapToItem(launcher, item.width, 0).x
        const top = item => item.mapToItem(launcher, 0, 0).y
        verify(expand.visible && close.visible)
        // Both drawers pop out into a window of their own.
        verify(popOut.visible)
        // In the row of modes, above search, at its other end.
        verify(top(expand) + expand.height <= top(field))
        verify(Math.abs(top(expand) + expand.height / 2 - top(dot) - dot.height / 2) < 1)
        verify(right(expand) <= left(popOut) + 0.5)
        verify(Math.abs(right(close) - right(field.parent)) < 1)
        compare(close.Accessible.name, "Close Search")
        compare(controller.drawerExpanded, false)
        compare(expand.Accessible.name, "Expand")
        mouseClick(expand, expand.width / 2, expand.height / 2)
        compare(controller.drawerExpanded, true)
        verify(controller.expansionChosen)
        compare(expand.Accessible.name, "Make smaller")
        // Moving to the other drawer keeps the size chosen.
        launcher.setDrawerOpen(true, data.mode === "files" ? "apps" : "files")
        compare(controller.drawerExpanded, true)
        launcher.setDrawerOpen(true, data.mode)
        compare(launcher.filesMode, data.mode === "files")
        // Make smaller is pressed once the sheet has grown over it: until
        // then the button is still under the sheet's moving edge, and a
        // press there lands beside Search.
        const sheet = findChild(launcher, "launcher-sheet")
        tryCompare(sheet, "width", sheet.targetWidth)
        mouseClick(expand, expand.width / 2, expand.height / 2)
        compare(controller.drawerExpanded, false)
        compare(expand.Accessible.name, "Expand")
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        compare(controller.drawerExpanded, false)
    }

    // Close puts Search away from any drawer or mode.
    function test_close_data() {
        return [{ tag: "apps" }, { tag: "files" }, { tag: "notes" }]
    }
    function test_close(data) {
        let close
        if (data.tag === "notes") {
            openNotesMode()
            close = findChild(launcher, "window-close")
        } else {
            launcher.fileBrowser = filesMock
            filesMock.placeKind = "folder"
            launcher.setDrawerOpen(true, data.tag)
            tryCompare(launcher, "drawerProgress", 1)
            wait(250)
            close = findChild(launcher, "window-close")
        }
        verify(close.visible && close.opacity > 0.99)
        const before = controller.closes
        mouseClick(close, close.width / 2, close.height / 2)
        compare(controller.closes, before + 1)
        if (data.tag === "notes") launcher.closeNotes()
        else launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        tryCompare(launcher, "modeProgress", 0)
    }

    // Notes has the drawers' corner. Expand fills the screen and the mode
    // stays in Search; Back brings Search back to its size.
    function test_modeExpand() {
        openNotesMode()
        const sheet = findChild(launcher, "launcher-sheet")
        const expand = findChild(launcher, "window-expand")
        const popOut = findChild(launcher, "window-pop-out")
        const close = findChild(launcher, "window-close")
        verify(expand.opacity > 0.99 && popOut.visible && close.visible)
        verify(expand.mapToItem(sheet, 0, 0).x < popOut.mapToItem(sheet, 0, 0).x)
        verify(popOut.mapToItem(sheet, 0, 0).x < close.mapToItem(sheet, 0, 0).x)
        // They are Search's own buttons on the modes row, not a band of
        // their own under it.
        const home = findChild(launcher, "home-dot")
        const rowMid = home.mapToItem(sheet, 0, home.height / 2).y
        fuzzyCompare(close.mapToItem(sheet, 0, close.height / 2).y, rowMid, 2)
        verify(!findChild(launcher, "notes-close"))
        mouseClick(expand, expand.width / 2, expand.height / 2)
        compare(controller.drawerExpanded, true)
        verify(controller.expansionChosen)
        tryCompare(sheet, "width", 980)
        verify(launcher.notesOpen)
        compare(quickStub.boards.length, 0)
        compare(controller.closes, 0)
        mouseClick(expand, expand.width / 2, expand.height / 2)
        compare(controller.drawerExpanded, false)
        tryCompare(sheet, "width", 840)
        mouseClick(expand, expand.width / 2, expand.height / 2)
        tryCompare(sheet, "width", 980)
        const back = findChild(launcher, "home-dot")
        mouseClick(back, back.width / 2, back.height / 2)
        tryCompare(launcher, "modeProgress", 0)
        compare(controller.drawerExpanded, false)
        tryCompare(sheet, "width", 840)
    }

    // Moving between Notes and the drawers keeps the size chosen, as moving
    // between Apps and Files does.
    function test_modeKeepsExpandedSize() {
        openNotesMode()
        const sheet = findChild(launcher, "launcher-sheet")
        const expand = findChild(launcher, "window-expand")
        mouseClick(expand, expand.width / 2, expand.height / 2)
        tryCompare(sheet, "width", 980)
        const files = findChild(launcher, "files-pill")
        mouseClick(files, files.width / 2, files.height / 2)
        // From Notes the drawer is there at once: no first screen between,
        // and the window's buttons never fade out and back.
        compare(launcher.drawerProgress, 1)
        const windowRow = findChild(launcher, "window-close").parent
        compare(windowRow.opacity, 1)
        wait(60)
        compare(windowRow.opacity, 1)
        verify(findChild(launcher, "window-close").visible)
        verify(!launcher.notesOpen)
        compare(controller.drawerExpanded, true)
        compare(sheet.width, 980)
        const notes = findChild(launcher, "notes-pill")
        mouseClick(notes, notes.width / 2, notes.height / 2)
        tryCompare(launcher, "notesProgress", 1)
        compare(controller.drawerExpanded, true)
        compare(sheet.width, 980)
        launcher.closeNotes()
        tryCompare(launcher, "modeProgress", 0)
        compare(controller.drawerExpanded, false)
    }

    // Pop out moves Files into a window of its own and Search closes; in
    // Spread the window is awaited as Search's card, as a launch is. With
    // the window open, Files in Search brings the window forward instead.
    function openFilesDrawer() {
        launcher.fileBrowser = filesMock
        filesMock.placeKind = "folder"
        controller.opened()
        waitForOpen()
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        return findChild(launcher, "window-pop-out")
    }
    function test_filesPopOut() {
        controller.closes = 0
        let popOut = openFilesDrawer()
        verify(popOut.visible)
        mouseClick(popOut, popOut.width / 2, popOut.height / 2)
        compare(controller.filesWindows, 1)
        compare(controller.filesLaunches, 0)
        compare(controller.closes, 1)
        verify(controller.filesWindowOpen)
        controller.opened()
        waitForOpen()
        // With a Files window open, the Files pill opens Files here, and
        // Search stays.
        const files = findChild(launcher, "files-pill")
        mouseClick(files, files.width / 2, files.height / 2)
        compare(controller.filesWindows, 1)
        compare(controller.closes, 1)
        tryVerify(() => launcher.drawerOpen && launcher.filesMode)
        // Pop out again opens another window.
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        popOut = findChild(launcher, "window-pop-out")
        verify(popOut.visible)
        mouseClick(popOut, popOut.width / 2, popOut.height / 2)
        compare(controller.filesWindows, 2)
        compare(controller.closes, 2)
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        controller.filesWindowOpen = false

        controller.guestMode = true
        controller.handoffs = 0
        popOut = openFilesDrawer()
        mouseClick(popOut, popOut.width / 2, popOut.height / 2)
        compare(controller.filesLaunches, 1)
        compare(controller.filesWindows, 3)
        verify(launcher.filesHandoff)
        compare(controller.closes, 2)
        controller.guestLaunchReady()
        tryCompare(controller, "handoffs", 1)
        verify(!launcher.filesHandoff)
        controller.guestMode = false
        controller.filesWindowOpen = false

        // A window that cannot open leaves Files where it is.
        controller.filesWindowShows = false
        popOut = openFilesDrawer()
        mouseClick(popOut, popOut.width / 2, popOut.height / 2)
        verify(launcher.drawerOpen)
        compare(controller.closes, 2)
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }

    // Files' own window has Files' header, less Back and the corner: the eye
    // on search's left, the order on its right, and Files under them. What
    // is typed narrows the folder.
    Component {
        id: filesWindowComponent
        App.FilesWindow {
            width: 900
            height: 640
            launcherController: controller
        }
    }
    function test_filesWindow() {
        filesMock.filter = ""
        filesMock.hidden = false
        filesMock.placeKind = "folder"
        const window = createTemporaryObject(filesWindowComponent, test, {fileBrowser: filesMock})
        verify(window)
        const eye = findChild(window, "files-window-actions")
        const field = findChild(window, "files-window-search")
        const pane = findChild(window, "files-window-pane")
        const header = findChild(window, "files-window-header")
        const left = item => item.mapToItem(window, 0, 0).x
        const right = item => item.mapToItem(window, item.width, 0).x
        // Across the window, the order button at the field's right end, as
        // in Search's Files.
        compare(field.width, header.width)
        verify(left(eye) >= left(field) && right(field) - right(eye) <= 8)
        // Fold is its glyph alone, named under a resting pointer.
        verify(!findChild(window, "files-places-fold-label").visible)
        // Search's own field: the words 46 in, and the same words.
        compare(findChild(window, "files-window-query").mapToItem(field, 0, 0).x, 46)
        verify(findChild(window, "files-sort"))
        verify(Math.abs(left(field) + field.width / 2 - window.width / 2) < 1)
        verify(pane.mapToItem(window, 0, 0).y >= header.mapToItem(window, 0, header.height).y)
        compare(findChild(window, "drawer-back"), null)
        compare(findChild(window, "window-pop-out"), null)
        // The actions button opens the pane's own sheet, as in Search.
        mouseClick(eye, eye.width / 2, eye.height / 2)
        const actions = findChild(window, "files-actions-sheet")
        tryCompare(actions, "opened", true)
        const show = findChild(window, "files-show-hidden")
        mouseClick(show, show.width / 2, show.height / 2)
        compare(filesMock.hidden, true)
        verify(eye.showing)
        mouseClick(show, show.width / 2, show.height / 2)
        compare(filesMock.hidden, false)
        actions.close()
        window.forceActiveFocus()
        keyClick("r")
        keyClick("e")
        compare(filesMock.filter, "re")
        let dismissals = 0
        window.dismissed.connect(() => dismissals++)
        keyClick(Qt.Key_Escape)
        compare(filesMock.filter, "")
        compare(dismissals, 0)
        // With nothing typed, Esc closes the window, and neither it nor
        // another key that writes no character goes into search.
        window.forceActiveFocus()
        keyClick(Qt.Key_Backspace)
        keyClick(Qt.Key_Delete)
        compare(filesMock.filter, "")
        compare(findChild(window, "files-window-query").text, "")
        keyClick(Qt.Key_Escape)
        compare(dismissals, 1)
        compare(findChild(window, "files-window-query").text, "")
    }

    function test_filesMenusAndEmptyTrash() {
        launcher.fileBrowser = filesMock
        filesMock.selectedPath = ""
        filesMock.trashItems = 3
        filesMock.trashSize = "12 MiB"
        filesMock.empties = 0
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        wait(250) // the sheet's own growth settles before the menu is measured
        const more = findChild(launcher, "more-actions")
        const menu = findChild(launcher, "file-context-menu")
        // Nothing chosen, no actions button: the folder's menu is a
        // right-click or a hold on the empty end of the path.
        verify(!more.visible)
        const pathEnd = findChild(launcher, "path-open-area")
        verify(pathEnd.visible && pathEnd.width >= 40)
        const checks = filesMock.trashChecks
        mouseClick(pathEnd, pathEnd.width / 2, pathEnd.height / 2, Qt.RightButton)
        tryCompare(menu, "opened", true)
        const filesPane = findChild(launcher, "files-pane")
        verify(menu.x >= 0 && menu.x + menu.width <= filesPane.width)
        verify(menu.y >= 0 && menu.y + menu.height <= filesPane.height)
        verify(filesMock.trashChecks > checks)
        // Refresh and New tab are in it too.
        verify(findChild(launcher, "context-refresh").visible)
        verify(findChild(launcher, "context-add-tab").visible)
        const empty = findChild(launcher, "context-empty-trash")
        verify(empty.visible && empty.enabled)
        verify(!findChild(launcher, "context-compress").visible)
        empty.triggered()
        menu.close()
        const confirm = findChild(launcher, "empty-trash-confirm")
        tryCompare(confirm, "opened", true)
        compare(findChild(launcher, "empty-trash-confirm-body").text, "3 items, 12 MiB, will be deleted for good. This can't be undone.")
        confirm.accept()
        compare(filesMock.empties, 1)
        tryCompare(confirm, "opened", false)
        // With files chosen, a pill opens their own menu.
        filesMock.selectedPath = "/home/test/Notes.txt"
        filesMock.canCompress = true
        compare(more.text, "More actions")
        wait(50)
        mouseClick(more, more.width / 2, more.height / 2)
        tryCompare(menu, "opened", true)
        verify(findChild(launcher, "context-open-with").visible)
        verify(findChild(launcher, "context-compress").enabled)
        verify(!findChild(launcher, "context-extract").visible)
        verify(!findChild(launcher, "context-empty-trash").visible)
        filesMock.canExtract = true
        verify(findChild(launcher, "context-extract").visible)
        // Hide waits in the same menu, and a file the list hides offers Unhide.
        const hide = findChild(launcher, "context-hide")
        verify(!hide.visible)
        filesMock.canHide = true
        verify(hide.visible)
        compare(hide.text, "Hide")
        hide.triggered()
        compare(filesMock.hides, 1)
        filesMock.canHide = false
        filesMock.canUnhide = true
        compare(hide.text, "Unhide")
        hide.triggered()
        compare(filesMock.unhides, 1)
        filesMock.canUnhide = false
        menu.close()
        tryCompare(menu, "opened", false)
        filesMock.selectedPath = ""
        filesMock.canCompress = false
        filesMock.canExtract = false
        filesMock.trashItems = 0
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
    }
    function test_drawerKeys() {
        // Meta+G opens Apps; again, it closes the launcher.
        controller.closes = 0
        controller.drawerRequested("apps")
        tryCompare(launcher, "drawerOpen", true)
        verify(!launcher.filesMode)
        // Asked for from outside Search, a drawer opens filling the screen.
        compare(controller.drawerExpanded, true)
        verify(controller.expansionChosen)
        controller.drawerRequested("apps")
        compare(controller.closes, 1)
        // Meta+E moves to Files, and again closes.
        launcher.fileBrowser = filesMock
        controller.drawerRequested("files")
        tryCompare(launcher, "filesMode", true)
        verify(launcher.drawerOpen)
        compare(controller.drawerExpanded, true)
        compare(controller.closes, 1)
        controller.drawerRequested("files")
        compare(controller.closes, 2)
        launcher.setDrawerOpen(false)
        tryCompare(launcher, "drawerProgress", 0)
        // Without Files, Meta+E leaves the launcher as it is.
        launcher.fileBrowser = null
        controller.drawerRequested("files")
        wait(50)
        verify(!launcher.drawerOpen)
        compare(controller.closes, 2)
    }
    // Esc in a drawer that Meta+G or Meta+E opened closes Search, as the
    // key pressed again does, so the next Meta opens Search rather than
    // closing a first screen nobody asked for. A drawer reached from the
    // first screen steps back to it.
    function test_escClosesWhatAKeyOpened() {
        launcher.fileBrowser = filesMock
        controller.opened()
        waitForOpen()
        controller.closes = 0
        controller.drawerRequested("files")
        tryCompare(launcher, "drawerOpen", true)
        compare(launcher.openedStraight, "files")
        launcher.forceActiveFocus()
        keyClick(Qt.Key_Escape)
        compare(controller.closes, 1)
        controller.opened()
        waitForOpen()
        compare(launcher.openedStraight, "")
        controller.drawerRequested("apps")
        tryCompare(launcher, "drawerOpen", true)
        // Moving to another drawer, it is one reached inside Search.
        launcher.setDrawerOpen(true, "files")
        compare(launcher.openedStraight, "")
        launcher.forceActiveFocus()
        keyClick(Qt.Key_Escape)
        tryCompare(launcher, "drawerOpen", false)
        compare(controller.closes, 1)
        // From the first screen's own pill, Esc steps back to it.
        launcher.setDrawerOpen(true, "files")
        tryCompare(launcher, "drawerProgress", 1)
        launcher.forceActiveFocus()
        keyClick(Qt.Key_Escape)
        tryCompare(launcher, "drawerOpen", false)
        compare(controller.closes, 1)
        tryCompare(launcher, "drawerProgress", 0)
        controller.drawerExpanded = false
    }
    // The dot's slide asks for Notes as Meta+G asks for Apps: Notes opens,
    // and asked again, Search closes.
    function test_modeRequests() {
        launcher.fileBrowser = filesMock
        launcher.notesDoor = notesStub
        launcher.quickNote = quickStub
        controller.opened()
        waitForOpen()
        controller.closes = 0
        controller.drawerRequested("apps")
        tryCompare(launcher, "drawerOpen", true)
        controller.drawerRequested("notes")
        verify(!launcher.drawerOpen)
        verify(launcher.notesOpen)
        compare(controller.drawerExpanded, true)
        compare(quickStub.starts, 0)
        compare(findChild(launcher, "notes-pane").view, "board")
        tryCompare(launcher, "notesProgress", 1)
        controller.drawerRequested("notes")
        compare(controller.closes, 1)
    }
    // Back from a note handed to the notes application's card opens Notes at
    // the size it had when the note left, not filling the screen.
    function test_notesBackKeepsSize() {
        launcher.notesDoor = notesStub
        launcher.quickNote = quickStub
        controller.opened()
        waitForOpen()
        const pane = findChild(launcher, "notes-pane")
        controller.drawerRequested("notes-back")
        verify(launcher.notesOpen)
        compare(controller.drawerExpanded, false)
        pane.finished()
        compare(launcher.notesLeftExpanded, false)
        controller.setDrawerExpanded(true, true)
        pane.finished()
        compare(launcher.notesLeftExpanded, true)
        launcher.closeNotes()
        tryCompare(launcher, "notesProgress", 0)
        controller.drawerExpanded = false
        controller.drawerRequested("notes-back")
        verify(launcher.notesOpen)
        compare(controller.drawerExpanded, true)
        launcher.notesLeftExpanded = false
    }
    // The panel's quick note island: its dot asks for a new quick note, and
    // its pinned note for that note, each alone at Search's size with no
    // Back to the board.
    function test_islandRequests() {
        launcher.notesDoor = notesStub
        launcher.quickNote = quickStub
        waitForOpen()
        controller.closes = 0
        controller.drawerRequested("note")
        verify(launcher.notesOpen)
        compare(controller.drawerExpanded, false)
        compare(quickStub.startsWith, [""])
        const pane = findChild(launcher, "notes-pane")
        compare(pane.view, "page")
        verify(!pane.fromBoard)
        tryCompare(pane, "pageShown", 1)
        verify(!findChild(launcher, "notes-back").visible)
        controller.drawerRequested("note:note-2")
        compare(quickStub.edits, ["note-2"])
        compare(pane.view, "page")
        verify(!pane.fromBoard)
        compare(controller.closes, 0)
    }
    // Both drawers share one header under the modes: search sits in the
    // middle and is typed into as before, and the sort button stays on the
    // right; the dot above returns to search. No Close drawer pill remains.
    function test_drawerHeader_data() {
        return [{ tag: "apps", mode: "apps" }, { tag: "files", mode: "files" }]
    }
    function test_drawerHeader(data) {
        launcher.fileBrowser = filesMock
        filesMock.filter = ""
        filesMock.selectedPath = ""
        controller.closes = 0
        launcher.setDrawerOpen(true, data.mode)
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        compare(findChild(launcher, "close-drawer-button"), null)
        const header = findChild(launcher, "drawer-header")
        const back = findChild(launcher, "home-dot")
        const field = findChild(launcher, "search-field")
        const query = findChild(launcher, "search-query")
        const left = item => item.mapToItem(launcher, 0, 0).x
        const right = item => item.mapToItem(launcher, item.width, 0).x
        const middle = item => item.mapToItem(launcher, item.width / 2, item.height / 2)
        // Every search reads alike: Find an app, Find a file, Find a note.
        compare(findChild(launcher, "just-type-placeholder").text, data.mode === "files" ? "Find a file" : "Find an app")
        compare(query.mapToItem(field, 0, 0).x, 46)
        // The modes, then search, where it is on every screen, holding the
        // header's row, with the actions button inside it in both drawers.
        verify(back.visible && back.enabled)
        verify(back.mapToItem(launcher, 0, back.height).y <= header.mapToItem(launcher, 0, 0).y)
        compare(middle(field).y, middle(header).y)
        verify(Math.abs(middle(field).x - middle(header).x) < 1)
        compare(field.width, header.width)
        const button = findChild(launcher, "drawer-actions")
        verify(button.visible && button.enabled)
        verify(left(button) >= left(field) && right(button) <= right(field))
        compare(middle(button).y, middle(field).y)
        // Its sheet: New folder, the order, the size, then Show hidden.
        const sheetName = data.mode === "files" ? "files-actions-sheet" : "apps-actions"
        const actions = openDrawerActions(sheetName)
        const top = name => findChild(launcher, name).mapToItem(launcher, 0, 0).y
        const lines = data.mode === "files"
            ? ["new-folder", "files-sort", "files-size-line", "files-show-hidden"]
            : ["apps-new-folder", "sort-button", "apps-size-line", "apps-show-hidden"]
        for (let i = 1; i < lines.length; ++i) verify(top(lines[i - 1]) < top(lines[i]))
        // From the button's corner, its right edge by the button's.
        verify(actions.y + actions.parent.mapToItem(launcher, 0, 0).y >= middle(button).y)
        verify(Math.abs(actions.x + actions.width + actions.parent.mapToItem(launcher, 0, 0).x - right(button)) < 9)
        actions.close()
        tryCompare(actions, "opened", false)
        // The drawer reaches up to the row search held above it.
        tryVerify(() => findChild(launcher, data.mode === "files" ? "files-pane" : "application-grid") !== null)
        const drawer = findChild(launcher, data.mode === "files" ? "files-pane" : "application-grid")
        verify(drawer.visible)
        compare(drawer.mapToItem(header, 0, 0).y, header.height + 16)
        // A tap or click on search takes the keys, and a tap by its edge
        // asks for the on-screen ones; what is typed narrows the drawer,
        // from the field or from anywhere in the launcher.
        const tap = touchEvent(launcher)
        launcher.forceActiveFocus()
        tap.press(0, field, field.width / 2, field.height / 2).commit()
        wait(30)
        tap.release(0, field, field.width / 2, field.height / 2).commit()
        verify(query.activeFocus)
        wait(600)
        const asks = controller.keyRequests
        launcher.forceActiveFocus()
        tap.press(0, field, 8, field.height / 2).commit()
        wait(30)
        tap.release(0, field, 8, field.height / 2).commit()
        verify(query.activeFocus)
        verify(controller.keyRequests > asks)
        wait(600)
        launcher.forceActiveFocus()
        mouseClick(field, field.width / 2, field.height / 2)
        verify(query.activeFocus)
        keyClick("k")
        launcher.forceActiveFocus()
        keyClick("a")
        compare(query.text, "ka")
        verify(query.activeFocus)
        if (data.mode === "files") compare(filesMock.filter, "ka")
        else compare(catalog.filterText, "ka")
        compare(results.queryString, "")
        // The dot returns to search with what was typed, by mouse and by touch.
        mouseClick(back, back.width / 2, back.height / 2)
        tryCompare(launcher, "drawerOpen", false)
        compare(results.queryString, "ka")
        compare(controller.closes, 0)
        tryCompare(launcher, "drawerProgress", 0)
        query.text = ""
        launcher.setDrawerOpen(true, data.mode)
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        const touch = touchEvent(launcher)
        touch.press(0, back, back.width / 2, back.height / 2).commit()
        wait(30)
        touch.release(0, back, back.width / 2, back.height / 2).commit()
        tryCompare(launcher, "drawerOpen", false)
        compare(controller.closes, 0)
        tryCompare(launcher, "drawerProgress", 0)
        // With nothing typed, search returns to the first screen: at the top
        // over what was used lately, else in the middle.
        tryCompare(field, "y", field.restY)
        compare(field.height, 44)
        wait(600)
    }
    // Esc closes the actions sheet or the order's choices if one is open,
    // otherwise the drawer, while search in the header holds the keys.
    function test_drawerHeaderEsc_data() {
        return [{ tag: "apps", mode: "apps" }, { tag: "files", mode: "files" }]
    }
    function test_drawerHeaderEsc(data) {
        launcher.fileBrowser = filesMock
        filesMock.selectedPath = ""
        controller.closes = 0
        launcher.setDrawerOpen(true, data.mode)
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        const query = findChild(launcher, "search-query")
        const sheetName = data.mode === "files" ? "files-actions-sheet" : "apps-actions"
        query.forceActiveFocus()
        const actions = openDrawerActions(sheetName)
        keyClick(Qt.Key_Escape)
        tryCompare(actions, "opened", false)
        verify(launcher.drawerOpen)
        query.forceActiveFocus()
        chooseAction(sheetName, data.mode === "files" ? "files-sort" : "sort-button")
        query.forceActiveFocus()
        const filesMenu = findChild(launcher, "files-sort-menu")
        if (data.mode === "files") tryCompare(filesMenu, "opened", true)
        else tryCompare(launcher, "sortMenuOpen", true)
        keyClick(Qt.Key_Escape)
        if (data.mode === "files") tryCompare(filesMenu, "opened", false)
        else compare(launcher.sortMenuOpen, false)
        verify(launcher.drawerOpen)
        query.forceActiveFocus()
        keyClick(Qt.Key_Escape)
        tryCompare(launcher, "drawerOpen", false)
        compare(controller.closes, 0)
        tryCompare(launcher, "drawerProgress", 0)
    }
    // A pull down on search, the drawer's top edge, still closes it, by
    // touch or with the mouse.
    function test_drawerTopEdgeCloses_data() {
        return [
            { tag: "apps, on search", mode: "apps", on: "search" },
            { tag: "files, on search", mode: "files", on: "search" }]
    }
    function test_drawerTopEdgeCloses(data) {
        launcher.fileBrowser = filesMock
        filesMock.selectedPath = ""
        controller.closes = 0
        for (const device of ["touch", "mouse"]) {
            launcher.setDrawerOpen(true, data.mode)
            tryCompare(launcher, "drawerProgress", 1)
            wait(250)
            const field = findChild(launcher, "search-field")
            const header = findChild(launcher, "drawer-header")
            const start = data.on === "search" ? field.mapToItem(launcher, field.width / 2, field.height / 2)
                : header.mapToItem(launcher, 30, header.height / 2)
            if (data.on === "beside") verify(start.x < field.mapToItem(launcher, 0, 0).x)
            const steps = [0, 30, 120, 260, 420, 540]
            if (device === "touch") {
                const touch = touchEvent(launcher)
                touch.press(0, launcher, start.x, start.y).commit()
                for (let i = 1; i < steps.length; ++i) {
                    wait(20)
                    touch.move(0, launcher, start.x, start.y + steps[i]).commit()
                }
                wait(20)
                touch.release(0, launcher, start.x, start.y + 540).commit()
            } else {
                mousePress(launcher, start.x, start.y)
                for (let i = 1; i < steps.length; ++i)
                    mouseMove(launcher, start.x, start.y + steps[i], 20)
                mouseRelease(launcher, start.x, start.y + 540)
            }
            tryCompare(launcher, "drawerOpen", false)
            tryCompare(launcher, "drawerProgress", 0)
            compare(controller.closes, 0)
            wait(600)
        }
    }
    function test_browseAndSort(data) {
        controller.guestMode = data.guest
        controller.closes = 0
        catalog.sortOrder = 0
        catalog.useReads = 0
        catalog.installChecks = 0
        controller.opened()
        waitForOpen()
        const label = findChild(launcher, "apps-pill")
        verify(label)
        mouseClick(label, label.width / 2, label.height / 2)
        tryCompare(launcher, "drawerOpen", true)
        tryCompare(launcher, "drawerProgress", 1)
        wait(250) // wait for animated geometry before clicking the moved sort button
        // The order, from the actions sheet, its choices where the sheet was.
        chooseAction("apps-actions", "sort-button")
        tryCompare(launcher, "sortMenuOpen", true)
        compare(controller.closes, 0)
        const menu = findChild(launcher, "sort-menu")
        tryCompare(menu, "opacity", 1)
        compare(menu.width, 160)
        // Three rows of 38 with 4 between, inside 6 on each side.
        compare(menu.height, 134)
        verify(catalog.useReads >= 1)
        // Opening Apps asks whether anything was installed meanwhile.
        verify(catalog.installChecks >= 1)
        // Each by its place in the menu and the catalog's number for it.
        const rows = [["Most used", 2, 1], ["Newest installed", 3, 2], ["A to Z", 0, 0]]
        for (let i = 0; i < rows.length; ++i) {
            if (i > 0) {
                chooseAction("apps-actions", "sort-button")
                tryCompare(launcher, "sortMenuOpen", true)
                tryCompare(menu, "opacity", 1)
            }
            const order = rows[i][1]
            mouseClick(menu, menu.width / 2, 6 + rows[i][2] * 42 + 19)
            tryCompare(catalog, "sortOrder", order)
            compare(launcher.sortMenuOpen, false)
        }
        compare(controller.closes, 0)
    }
    // From a mode the dot's slide opened, the next slide goes straight to
    // the drawer or mode chosen, and Back from it leads to search.
    function test_slideMovesOnFromAMode() {
        openNotesMode()
        controller.drawerRequested("apps")
        verify(!launcher.notesOpen)
        tryCompare(launcher, "drawerOpen", true)
        compare(controller.drawerExpanded, true)
        controller.drawerRequested("notes")
        verify(launcher.notesOpen && !launcher.drawerOpen)
        compare(controller.drawerExpanded, true)
        tryCompare(launcher, "notesProgress", 1)
        controller.drawerRequested("files")
        verify(!launcher.modeOpen)
        tryCompare(launcher, "drawerProgress", 1)
        wait(250)
        const back = findChild(launcher, "home-dot")
        mouseClick(back, back.width / 2, back.height / 2)
        tryCompare(launcher, "drawerProgress", 0)
        verify(!launcher.modeOpen && !launcher.drawerOpen)
        compare(controller.drawerExpanded, false)
    }
    // Search in its place at its size: the opening motion over and the sheet
    // done growing or shrinking.
    function waitForOpen() {
        tryVerify(function() { return !launcher.opening && !launcher.sheetResizing }, 3000)
    }
    function openNotesMode() {
        launcher.fileBrowser = filesMock
        launcher.notesDoor = notesStub
        launcher.quickNote = quickStub
        controller.closes = 0
        controller.opened()
        waitForOpen()
        const notes = findChild(launcher, "notes-pill")
        mouseClick(notes, notes.width / 2, notes.height / 2)
        tryCompare(launcher, "notesProgress", 1)
    }
    // Notes opens in Search's own window with the drawer's motion, on the
    // board: the field becomes Find a note, with every note under
    // it, and the window keeps its width. Nothing is handed to Gooseberry's
    // own card, no note is started, and Search stays open.
    function test_notesModeOpensInSearch() {
        const sheet = findChild(launcher, "launcher-sheet")
        launcher.fileBrowser = filesMock
        launcher.notesDoor = notesStub
        launcher.quickNote = quickStub
        controller.opened()
        waitForOpen()
        controller.closes = 0
        const rest = Qt.size(sheet.width, sheet.height)
        const field = findChild(launcher, "search-field")
        const fieldAt = field.mapToItem(sheet, 0, 0)
        const notes = findChild(launcher, "notes-pill")
        mouseClick(notes, notes.width / 2, notes.height / 2)
        verify(launcher.notesOpen)
        // Notes' field is Search's own pill, under the modes from the first
        // frame: it does not rise or grow as Notes comes.
        const frame = findChild(launcher, "notes-find-frame")
        compare(frame.y, 0)
        compare(frame.height, 44)
        compare(quickStub.starts, 0)
        compare(quickStub.finds, [""])
        compare(notesStub.opened, 0)
        compare(controller.closes, 0)
        compare(controller.drawerExpanded, false)
        tryCompare(launcher, "notesProgress", 1)
        // It keeps its width and opens to its working height.
        compare(sheet.width, rest.width)
        compare(sheet.height, sheet.fullHeight)
        verify(field.opacity < 0.01)
        compare(frame.y, 0)
        compare(frame.height, 44)
        compare(frame.x, field.x)
        compare(frame.width, field.width)
        // The words start where Search's do, 46 in from the pill's edge,
        // the same size, so moving into Notes shifts nothing.
        const find = findChild(launcher, "notes-find")
        compare(find.leftPadding, 0)
        compare(find.mapToItem(frame, 0, 0).x, 46)
        compare(findChild(launcher, "search-query").mapToItem(field, 0, 0).x, 46)
        compare(find.font.pixelSize, findChild(launcher, "just-type-placeholder").font.pixelSize)
        compare(find.placeholderText, "Find a note")
        // The board holds the keys, not its field, so no on-screen keys
        // rise on a tablet; typing goes into the field.
        const pane = findChild(launcher, "notes-pane")
        verify(!find.activeFocus)
        verify(pane.activeFocus)
        verify(!findChild(launcher, "notes-back").visible)
        const grow = findChild(launcher, "window-pop-out")
        verify(grow.opacity > 0.99)
        verify(grow.mapToItem(sheet, grow.width, 0).x > sheet.width / 2)
        // Today's note first, then the rest; tucked away notes wait under
        // their own filter.
        compare(pane.rows[0].kind, "heading")
        compare(pane.rows[1].note.id, "note-1")
        verify(!pane.rows.some(row => row.kind === "note" && row.note.id === "note-3"))
        const row = findChild(launcher, "notes-row-note-1")
        verify(row.visible)
        // A note opens on the page, with Back to the board.
        mouseClick(row, row.width / 2, row.height / 2)
        compare(quickStub.edits, ["note-1"])
        compare(pane.view, "page")
        const pad = findChild(launcher, "notes-pad")
        compare(pad.text, "Plan the kitchen")
        verify(pad.activeFocus)
        const back = findChild(launcher, "notes-back")
        verify(back.visible)
        mouseClick(back, back.width / 2, back.height / 2)
        compare(pane.view, "board")
        verify(!find.activeFocus)
        keyClick(Qt.Key_K)
        verify(find.activeFocus)
        compare(find.text, "k")
        find.text = ""
        // The dot returns to Search, and nothing was finished.
        const dot = findChild(launcher, "home-dot")
        mouseClick(dot, dot.width / 2, dot.height / 2)
        tryCompare(launcher, "notesProgress", 0)
        verify(!launcher.notesOpen)
        tryCompare(field, "opacity", 1)
        compare(quickStub.dones, 0)
        compare(controller.closes, 0)
        compare(field.mapToItem(sheet, 0, 0).y, fieldAt.y)
    }
    // With the on-screen keys up, Notes' field takes them as Notes opens, so
    // they stay up, as they do for Apps and Files.
    function test_notesKeepsTheKeysUp() {
        launcher.fileBrowser = filesMock
        launcher.notesDoor = notesStub
        launcher.quickNote = quickStub
        controller.opened()
        waitForOpen()
        const query = findChild(launcher, "search-query")
        const find = findChild(launcher, "notes-find")
        query.forceActiveFocus()
        launcher.keysRect = tallKeys
        // With the keys up, moving between the tabs never lets the cursor
        // leave a field, so the keys never go down on the way: Search's
        // field hands it to Find a note once Notes can hold it, and takes it
        // back for Apps and Files.
        const window = launcher.Window.window
        const seen = []
        const record = function() { seen.push(window.activeFocusItem) }
        window.activeFocusItemChanged.connect(record)
        const notes = findChild(launcher, "notes-pill")
        const apps = findChild(launcher, "apps-pill")
        const files = findChild(launcher, "files-pill")
        mouseClick(notes, notes.width / 2, notes.height / 2)
        tryCompare(launcher, "notesProgress", 1)
        tryVerify(function() { return find.activeFocus })
        mouseClick(apps, apps.width / 2, apps.height / 2)
        tryCompare(launcher, "drawerProgress", 1)
        verify(query.activeFocus)
        mouseClick(notes, notes.width / 2, notes.height / 2)
        tryCompare(launcher, "notesProgress", 1)
        tryVerify(function() { return find.activeFocus })
        mouseClick(files, files.width / 2, files.height / 2)
        tryCompare(launcher, "drawerProgress", 1)
        verify(query.activeFocus)
        mouseClick(notes, notes.width / 2, notes.height / 2)
        tryCompare(launcher, "notesProgress", 1)
        tryVerify(function() { return find.activeFocus })
        window.activeFocusItemChanged.disconnect(record)
        verify(seen.length > 0)
        for (let i = 0; i < seen.length; ++i)
            verify(seen[i] === query || seen[i] === find,
                "the cursor left the fields for " + seen[i])
        // Back to Search's first screen and the keys going down: Notes opens
        // with no keys again.
        const dot = findChild(launcher, "home-dot")
        mouseClick(dot, dot.width / 2, dot.height / 2)
        tryCompare(launcher, "notesProgress", 0)
        launcher.keysRect = Qt.rect(0, 0, 0, 0)
        launcher.forceActiveFocus()
        mouseClick(notes, notes.width / 2, notes.height / 2)
        tryCompare(launcher, "notesProgress", 1)
        tryVerify(function() { return findChild(launcher, "notes-pane").activeFocus })
        verify(!find.activeFocus)
        mouseClick(dot, dot.width / 2, dot.height / 2)
        tryCompare(launcher, "notesProgress", 0)
    }
    // A note tapped on the board, or a new one from New note or Enter with
    // the words typed, goes to Gooseberry's own card, and Search closes.
    function test_notesOnCard() {
        openNotesMode()
        quickStub.cardTakes = true
        const pane = findChild(launcher, "notes-pane")
        const row = findChild(launcher, "notes-row-note-1")
        mouseClick(row, row.width / 2, row.height / 2)
        compare(quickStub.cards, ["id:note-1"])
        compare(quickStub.backs, ["Notes"])
        compare(quickStub.edits, [])
        compare(pane.view, "board")
        compare(controller.closes, 1)
    }
    function test_notesNewOnCard() {
        openNotesMode()
        quickStub.cardTakes = true
        keyClick(Qt.Key_F)
        keyClick(Qt.Key_E)
        keyClick(Qt.Key_R)
        keyClick(Qt.Key_N)
        const newNote = findChild(launcher, "notes-new")
        tryCompare(newNote, "visible", true)
        compare(newNote.height, 44)
        compare(findChild(newNote, "notes-new-face").width, 36)
        // A round key with no words and no ring: under the pointer its face
        // dims a step.
        compare(newNote.width, newNote.height)
        verify(!findChild(newNote, "notes-new-ring"))
        const face = findChild(newNote, "notes-new-face")
        // A copy of the colour, not a live reference to the property.
        const resting = face.color.toString()
        mouseMove(newNote, newNote.width / 2, newNote.height / 2)
        tryVerify(() => !Qt.colorEqual(face.color, resting), 1000, "face stays " + resting)
        mouseClick(newNote, newNote.width / 2, newNote.height / 2)
        compare(quickStub.cards, ["text:fern"])
        compare(quickStub.backs, ["Notes"])
        compare(quickStub.startsWith, [])
        compare(controller.closes, 1)
    }
    // A Gooseberry whose card cannot take a note opens it on the page here.
    function test_notesNewHereWithoutCard() {
        openNotesMode()
        const pane = findChild(launcher, "notes-pane")
        keyClick(Qt.Key_Return)
        compare(quickStub.cards, ["text:"])
        compare(quickStub.startsWith, [""])
        compare(pane.view, "page")
        compare(controller.closes, 0)
    }
    // Words find notes; the filters narrow them; Tucked away shows only
    // what is tucked away.
    function test_notesBoardFinds() {
        openNotesMode()
        const pane = findChild(launcher, "notes-pane")
        keyClick(Qt.Key_T)
        keyClick(Qt.Key_A)
        keyClick(Qt.Key_X)
        compare(findChild(launcher, "search-query").text, "")
        tryCompare(quickStub, "notesWords", "tax")
        compare(pane.rows.filter(row => row.kind === "note").length, 1)
        verify(pane.rows.some(row => row.kind === "folder" && row.folder.name === "Taxes"))
        findChild(launcher, "notes-find").text = ""
        tryCompare(quickStub, "notesWords", "")
        const tucked = findChild(launcher, "notes-filter-tucked")
        // Smaller than the modes: a 32 tall pill touched across 40.
        compare(tucked.height, 40)
        compare(tucked.children[0].height, 32)
        mouseClick(tucked, tucked.width / 2, tucked.height / 2)
        compare(pane.rows.length, 1)
        compare(pane.rows[0].note.id, "note-3")
        const kitchen = findChild(launcher, "notes-filter-folder:Kitchen")
        mouseClick(kitchen, kitchen.width / 2, kitchen.height / 2)
        compare(pane.rows.filter(row => row.kind === "note").map(row => row.note.id), ["note-1"])
        // Down picks the first note and Enter opens it.
        keyClick(Qt.Key_Down)
        keyClick(Qt.Key_Return)
        compare(quickStub.edits, ["note-1"])
        compare(pane.view, "page")
        // Esc returns from the page to the board, then to Search.
        keyClick(Qt.Key_Escape)
        compare(pane.view, "board")
        keyClick(Qt.Key_Escape)
        tryCompare(launcher, "notesProgress", 0)
        compare(controller.closes, 0)
    }
    // Esc from the board steps back to Search, then closes Search.
    function test_notesModeEscape() {
        openNotesMode()
        keyClick(Qt.Key_Escape)
        tryCompare(launcher, "notesProgress", 0)
        compare(controller.closes, 0)
        keyClick(Qt.Key_Escape)
        compare(controller.closes, 1)
    }
    // A note, opened from the board, on its page.
    function openNotePage() {
        openNotesMode()
        const row = findChild(launcher, "notes-row-note-1")
        mouseClick(row, row.width / 2, row.height / 2)
        tryCompare(findChild(launcher, "notes-pane"), "pageShown", 1)
    }
    // Words typed with Enter start a new note with them; typing goes to the
    // note, not to search; the colour is the dot in the page's corner.
    function test_notesModeWrites() {
        openNotesMode()
        keyClick(Qt.Key_H)
        keyClick(Qt.Key_I)
        keyClick(Qt.Key_Return)
        compare(quickStub.startsWith, ["hi"])
        tryCompare(findChild(launcher, "notes-pane"), "pageShown", 1)
        const pad = findChild(launcher, "notes-pad")
        compare(pad.text, "hi")
        verify(pad.activeFocus)
        keyClick(Qt.Key_A)
        compare(findChild(launcher, "search-query").text, "")
        compare(quickStub.texts[quickStub.texts.length - 1], "hia")
        const dot = findChild(launcher, "notes-colour")
        mouseClick(dot, dot.width / 2, dot.height / 2)
        const teal = findChild(launcher, "notes-colour-teal")
        verify(teal.visible)
        mouseClick(teal, teal.width / 2, teal.height / 2)
        compare(quickStub.colour, "teal")
        verify(!findChild(launcher, "notes-colours").visible)
        compare(controller.closes, 0)
    }
    // Checklist turns the note into boxes, each ticked where it stands;
    // Remind offers Gooseberry's times and says the one set.
    function test_notesChecklistAndRemind() {
        openNotePage()
        const checklist = findChild(launcher, "notes-checklist-toggle")
        mouseClick(checklist, checklist.width / 2, checklist.height / 2)
        verify(quickStub.checklist)
        verify(findChild(launcher, "notes-checklist").visible)
        verify(!findChild(launcher, "notes-pad").visible)
        const box = findChild(launcher, "notes-box-1")
        mouseClick(box, box.width / 2, box.height / 2)
        compare(quickStub.ticks, [[1, true]])
        const remind = findChild(launcher, "notes-remind")
        tapChip(remind)
        const later = findChild(launcher, "notes-remind-later")
        verify(later.visible)
        mouseClick(later, later.width / 2, later.height / 2)
        compare(quickStub.reminders, ["2026-10-17T18:00:00+00:00"])
        compare(remind.text, "6:00 PM")
        verify(remind.showText)
        tapChip(remind)
        const none = findChild(launcher, "notes-no-reminder")
        mouseClick(none, none.width / 2, none.height / 2)
        compare(quickStub.reminders, ["2026-10-17T18:00:00+00:00", ""])
        verify(!remind.showText)
    }
    // More, on a kept note: Copy all, Tuck away and Remove. Tuck away from
    // the board returns to it.
    function test_notesMore() {
        openNotePage()
        const more = findChild(launcher, "notes-more")
        verify(more.visible)
        mouseClick(more, more.width / 2, more.height / 2)
        const menu = findChild(launcher, "notes-more-menu")
        verify(menu.visible)
        // Pin keeps the note in sight on the panel; on the pinned note it
        // is Unpin.
        const pin = findChild(launcher, "notes-pin")
        verify(pin.visible)
        compare(pin.label, "Pin")
        waitForItemPolished(pin.parent)
        waitForRendering(launcher)
        mouseClick(pin, pin.width / 2, pin.height / 2)
        compare(quickStub.pins, [true])
        verify(!menu.visible)
        mouseClick(more, more.width / 2, more.height / 2)
        compare(pin.label, "Unpin")
        const tuck = findChild(launcher, "notes-tuck-away")
        mouseClick(tuck, tuck.width / 2, tuck.height / 2)
        compare(quickStub.tucks, 1)
        compare(findChild(launcher, "notes-pane").view, "board")
        verify(!menu.visible)
        compare(controller.closes, 0)
    }
    // A choice's row takes or leaves its place under the page at the next
    // layout; a tap before then would be let go where the line no longer is.
    function tapChip(chip) {
        const lower = findChild(launcher, "notes-lower")
        waitForItemPolished(lower)
        mouseClick(chip, chip.width / 2, chip.height / 2)
        waitForItemPolished(lower)
        waitForRendering(launcher)
    }
    // Folder and Stuck to, quiet under the page, each saying what is chosen
    // and opening its choices above it.
    function test_notesFolderChip() {
        openNotePage()
        verify(!findChild(launcher, "notes-belongs").visible)
        const chip = findChild(launcher, "notes-folder")
        verify(chip.visible)
        compare(chip.text, "Kitchen")
        const choices = findChild(launcher, "notes-folder-choices")
        verify(!choices.visible)
        tapChip(chip)
        verify(choices.visible)
        compare(findChild(launcher, "notes-folder-Kitchen").label, "Kitchen · this workspace")
        verify(findChild(launcher, "notes-folder-Kitchen").chosen)
        const inbox = findChild(launcher, "notes-folder-inbox")
        verify(inbox.x > findChild(launcher, "notes-folder-Kitchen").x)
        verify(findChild(launcher, "notes-folder-Taxes").x > inbox.x)
        mouseClick(inbox, inbox.width / 2, inbox.height / 2)
        compare(quickStub.folderSets, [""])
        compare(chip.text, "Inbox")
        verify(!choices.visible)
        verify(findChild(launcher, "notes-pad").activeFocus)
        // A new folder, by name.
        tapChip(chip)
        const field = findChild(launcher, "notes-new-folder")
        verify(field.visible)
        field.forceActiveFocus()
        field.text = "  Garden "
        keyClick(Qt.Key_Return)
        compare(quickStub.folderSets, ["", "Garden"])
        compare(chip.text, "Garden")
        verify(!choices.visible)
        compare(controller.closes, 0)
    }
    function test_notesStuckChip() {
        openNotePage()
        const chip = findChild(launcher, "notes-stuck")
        compare(chip.text, "Kate · plan.txt")
        const choices = findChild(launcher, "notes-window-choices")
        tapChip(chip)
        verify(choices.visible)
        verify(!findChild(launcher, "notes-folder-choices").visible)
        compare(findChild(launcher, "notes-window-0").label, "Kate · plan.txt")
        const mail = findChild(launcher, "notes-window-1")
        compare(mail.label, "KMail · Inbox")
        mouseClick(mail, mail.width / 2, mail.height / 2)
        compare(quickStub.stucks, [["Inbox", "org.kde.kmail2"]])
        compare(chip.text, "KMail · Inbox")
        verify(!choices.visible)
        tapChip(chip)
        const loose = findChild(launcher, "notes-dont-stick")
        verify(!loose.chosen)
        mouseClick(loose, loose.width / 2, loose.height / 2)
        compare(quickStub.stucks, [["Inbox", "org.kde.kmail2"], ["", ""]])
        compare(chip.text, "Not stuck")
        // Esc closes open choices first, and leaves the note open.
        tapChip(chip)
        verify(choices.visible)
        keyClick(Qt.Key_Escape)
        verify(!choices.visible)
        compare(findChild(launcher, "notes-pane").view, "page")
        compare(launcher.notesProgress, 1)
        compare(controller.closes, 0)
    }
    // An older Gooseberry offers no folders: Belongs to stays as it was.
    function test_notesOlderGooseberryBelongsTo() {
        quickStub.offersFolders = false
        openNotePage()
        verify(!findChild(launcher, "notes-folder").visible)
        verify(findChild(launcher, "notes-belongs").visible)
        const belongs = findChild(launcher, "notes-belongs-0")
        mouseClick(belongs, belongs.width / 2, belongs.height / 2)
        compare(quickStub.belongs, "window")
        compare(quickStub.folderSets, [])
    }
    // Over an Active card, Pop out grows the window as Apps does, opens the
    // board, and fades once the board has drawn in the card's place.
    function test_notesGrowOverActive() {
        openNotesMode()
        const grow = findChild(launcher, "window-pop-out")
        mouseClick(grow, grow.width / 2, grow.height / 2)
        verify(launcher.notesGrowing)
        compare(controller.drawerExpanded, true)
        compare(controller.notesLaunches, 0)
        compare(quickStub.boards.length, 1)
        compare(controller.closes, 0)
        quickStub.boardShown("not-this-one")
        wait(200)
        compare(controller.closes, 0)
        quickStub.boardShown(quickStub.boards[0])
        tryCompare(controller, "closes", 1)
    }
    // In Spread, Pop out grows the guest, Kadunce awaits the board's window,
    // and Search leaves as it does for any launch.
    function test_notesGrowInSpread() {
        controller.guestMode = true
        controller.handoffs = 0
        openNotesMode()
        const grow = findChild(launcher, "window-pop-out")
        mouseClick(grow, grow.width / 2, grow.height / 2)
        compare(controller.drawerExpanded, true)
        compare(controller.notesLaunches, 1)
        verify(launcher.notesHandoff)
        quickStub.boardShown(quickStub.boards[0])
        wait(200)
        compare(controller.handoffs, 0)
        controller.guestLaunchReady()
        tryCompare(controller, "handoffs", 1)
        controller.guestMode = false
    }
    // A board that cannot open brings the note back as it was.
    function test_notesGrowRefused() {
        openNotesMode()
        quickStub.boardOpens = false
        const grow = findChild(launcher, "window-pop-out")
        mouseClick(grow, grow.width / 2, grow.height / 2)
        verify(!launcher.notesGrowing)
        compare(controller.drawerExpanded, false)
        verify(launcher.notesOpen)
    }
    // Turned off in the settings, Notes is absent however the launcher was
    // told so, as null or as nothing at all. Search has no Ask pill.
    function test_doorsOffWhenNotOffered() {
        launcher.fileBrowser = filesMock
        launcher.notesDoor = undefined
        controller.opened()
        waitForOpen()
        verify(!findChild(launcher, "notes-pill").visible)
        verify(findChild(launcher, "genie-pill") === null)
    }

    // The Helpers chip: offered only while Core lists Helpers, it shows them
    // all as tiles, what is typed finds only Helpers, a tile opens one on its
    // own, and Escape leads back to Search's first screen.
    function test_helpersChipShowsEveryHelper() {
        controller.opened()
        waitForOpen()
        const pill = findChild(launcher, "helpers-pill")
        verify(!pill.visible)
        results.helpers = [
            {id: "update", title: "Check for updates", sub: "Everything, with a restore point first", icon: "system-software-update"},
            {id: "space", title: "Free up space", sub: "Old copies, caches and the trash", icon: "drive-harddisk"},
            {id: "restore", title: "Restore points", sub: "Go back to an earlier state", icon: "document-revert"}
        ]
        tryCompare(pill, "visible", true)
        // Last in the row: Files and Notes are not offered here, so after Apps.
        const left = item => item.mapToItem(launcher, 0, 0).x
        // The row places it once it shows.
        tryVerify(() => left(findChild(launcher, "apps-pill")) < left(pill))
        // And makes room for it, or a tap on it lands outside the row.
        tryVerify(() => pill.x + pill.width <= pill.parent.width)
        mouseClick(pill, pill.width / 2, pill.height / 2)
        verify(launcher.helpersShown)
        verify(pill.selected)
        verify(!findChild(launcher, "home-dot").selected)
        verify(results.helpersOnly)
        // The dot's ring holds the Helpers' sparkles, and the panel's dot is
        // told so it shows them too.
        const glyph = findChild(launcher, "home-dot-glyph")
        verify(glyph.visible)
        compare(glyph.glyph, "sparkles")
        verify(!findChild(launcher, "home-dot-mark").seed)
        compare(controller.showing[0], "helpers")
        const row = findChild(launcher, "helpers-row")
        tryCompare(row, "opacity", 1)
        tryCompare(findChild(launcher, "first-row"), "visible", false)
        compare(findChild(launcher, "just-type-placeholder").text, "Look over the computer, free up space…")
        const update = findChild(launcher, "helper-update")
        const space = findChild(launcher, "helper-space")
        verify(update.visible && space.visible && findChild(launcher, "helper-restore").visible)
        compare(update.width, 96)
        compare(update.height, 88)
        compare(left(space) - left(update), 96 + 12)
        // At rest the sheet is Search's Medium, as the other first screens
        // are, at its full width.
        const sheet = findChild(launcher, "launcher-sheet")
        tryCompare(sheet, "height", sheet.mediumHeight)
        compare(sheet.width, sheet.universalWidth)
        // The field stays under the modes, so every tile and its name show
        // whole inside the sheet, however tall the room is.
        tryCompare(findChild(launcher, "search-field"), "y", 0)
        tryVerify(() => update.mapToItem(sheet, 0, update.height).y <= sheet.height - launcher.contentInset)
        const closes = controller.closes
        mouseClick(space, space.width / 2, space.height / 2)
        compare(results.helpersOpened, ["space"])
        compare(controller.closes, closes + 1)
        // Enter with nothing typed opens the first.
        launcher.submit()
        compare(results.helpersOpened, ["space", "update"])
        // What is typed is searched among the Helpers alone, and never on the web.
        const webSearches = controller.webSearches
        launcher.query.text = "zzz"
        launcher.submit()
        compare(controller.webSearches, webSearches)
        tryCompare(row, "visible", false)
        launcher.query.text = ""
        launcher.forceActiveFocus()
        keyClick(Qt.Key_Escape)
        verify(!launcher.helpersShown)
        verify(!results.helpersOnly)
        tryCompare(findChild(launcher, "first-row"), "visible", true)
        // Apps closes the Helpers, and Core's leaving takes the chip with it.
        mouseClick(pill, pill.width / 2, pill.height / 2)
        verify(launcher.helpersShown)
        const apps = findChild(launcher, "apps-pill")
        mouseClick(apps, apps.width / 2, apps.height / 2)
        verify(!launcher.helpersShown && launcher.drawerOpen)
        launcher.goBack()
        mouseClick(pill, pill.width / 2, pill.height / 2)
        verify(launcher.helpersShown)
        results.helpers = []
        verify(!launcher.helpersShown)
        tryCompare(pill, "visible", false)
    }
    // Six Helpers show at full size, then More, which adds rows of the same
    // tiles under the first for the rest; each tile wears Lucide's glyph for
    // its Helper, all drawn alike.
    function test_helpersMoreAddsRowsOfTiles() {
        controller.opened()
        waitForOpen()
        const tile = (id, title, more) => ({id: id, title: title, sub: "", icon: "preferences-system", more: more})
        results.helpers = [
            tile("install", "Install an app", false), tile("apps", "Your apps", false),
            tile("update", "Check for updates", false), tile("space", "Free up space", false),
            tile("health", "Health check", false), tile("changes", "What changed", false),
            tile("tidy", "Tidy up Downloads", true), tile("restore", "Restore points", true),
            tile("community", "Community apps", true), tile("layouts", "Layouts", true),
            tile("quickActions", "Quick actions", true)
        ]
        const pill = findChild(launcher, "helpers-pill")
        tryCompare(pill, "visible", true)
        const left = item => item.mapToItem(launcher, 0, 0).x
        // The row places the pill once it shows, and makes room for it.
        tryVerify(() => left(findChild(launcher, "apps-pill")) < left(pill))
        tryVerify(() => pill.x + pill.width <= pill.parent.width)
        mouseClick(pill, pill.width / 2, pill.height / 2)
        verify(launcher.helpersShown)
        const row = findChild(launcher, "helpers-row")
        tryCompare(row, "opacity", 1)
        const sheet = findChild(launcher, "launcher-sheet")
        // Search's Medium has room for every Helper: they rest at its height,
        // all shown in full rows, with no More.
        tryCompare(sheet, "height", sheet.mediumHeight)
        verify(row.allShown)
        // Eleven share two rows, six and five, widened edge to edge.
        verify(row.twoRows)
        compare(row.perRow, 6)
        verify(Math.abs(6 * row.tileWidth + 5 * 12 - row.width) < 6)
        verify(!findChild(launcher, "helper-more").visible)
        tryCompare(findChild(launcher, "helpers-more-rows"), "visible", true)
        verify(findChild(launcher, "helper-layouts").visible)
        // Where it has no room for them, the first row and More.
        row.roomHeight = 0
        tryVerify(() => !row.allShown)
        const install = findChild(launcher, "helper-install")
        const changes = findChild(launcher, "helper-changes")
        const more = findChild(launcher, "helper-more")
        verify(install.visible && changes.visible && more.visible)
        compare(install.width, 96)
        tryVerify(() => left(more) - left(changes) === 96 + 12)
        // The block of tiles stands centred under the field, and each glyph
        // and its name centred in their tile.
        const first = findChild(launcher, "helpers-first-row")
        const spare = row.width - (7 * 96 + 6 * 12)
        verify(Math.abs(first.x - spare / 2) <= 1)
        compare(findChild(launcher, "helpers-label").x, first.x)
        for (const id of ["install", "update", "more"]) {
            const face = findChild(launcher, "helper-" + id + "-face")
            const tileOf = findChild(launcher, "helper-" + id)
            verify(Math.abs(face.y + face.height / 2 - tileOf.height / 2) <= 0.5)
            const glyphOf = findChild(launcher, "helper-" + id + "-glyph")
            verify(Math.abs(glyphOf.mapToItem(tileOf, 0, 0).x + 12 - tileOf.width / 2) <= 0.5)
        }
        compare(findChild(launcher, "helper-install-glyph").glyph, "download")
        compare(findChild(launcher, "helper-more-glyph").glyph, "chevron-down")
        verify(!findChild(launcher, "helpers-more-rows").visible)
        const resting = 2 * launcher.contentInset + launcher.modeRowReach + launcher.fieldHeight + row.gap + row.labelHeight + 88
        tryCompare(sheet, "height", sheet.mediumHeight)
        mouseClick(more, more.width / 2, more.height / 2)
        verify(row.expanded)
        tryCompare(findChild(launcher, "helpers-more-rows"), "visible", true)
        compare(findChild(launcher, "helper-more-glyph").glyph, "chevron-up")
        const layouts = findChild(launcher, "helper-layouts")
        verify(layouts.visible)
        compare(findChild(launcher, "helper-layouts-glyph").glyph, "panels-top-left")
        // One more row, the same tiles 12 under the first.
        tryCompare(sheet, "height", resting + 12 + 88)
        compare(layouts.mapToItem(row, 0, 0).y, row.labelHeight + 88 + 12)
        compare(findChild(launcher, "helpers-more-rows").x, first.x)
        mouseClick(layouts, layouts.width / 2, layouts.height / 2)
        compare(results.helpersOpened[results.helpersOpened.length - 1], "layouts")
        // Quick actions is the last tile, after Layouts, with its own glyph,
        // and opens as Layouts does: its island in the band, Search closed.
        controller.opened()
        launcher.showHelpers(true)
        mouseClick(more, more.width / 2, more.height / 2)
        const quick = findChild(launcher, "helper-quickActions")
        tryVerify(() => quick.visible)
        compare(findChild(launcher, "helper-quickActions-glyph").glyph, "zap")
        verify(quick.mapToItem(row, 0, 0).y > layouts.mapToItem(row, 0, 0).y
               || quick.mapToItem(row, 0, 0).x > layouts.mapToItem(row, 0, 0).x)
        mouseClick(quick, quick.width / 2, quick.height / 2)
        compare(results.helpersOpened[results.helpersOpened.length - 1], "quickActions")
        // With quick actions off there is no such tile.
        controller.opened()
        launcher.quickActionsOffered = false
        launcher.showHelpers(true)
        mouseClick(more, more.width / 2, more.height / 2)
        tryCompare(findChild(launcher, "helpers-more-rows"), "visible", true)
        tryVerify(() => !findChild(launcher, "helper-quickActions"))
        verify(findChild(launcher, "helper-layouts").visible)
        launcher.quickActionsOffered = true
        tryVerify(() => findChild(launcher, "helper-quickActions") !== null)
        // Shown again, More starts closed.
        launcher.showHelpers(false)
        verify(!row.expanded)
        launcher.showHelpers(true)
        verify(launcher.helpersShown)
        // Nothing behind More, no More.
        results.helpers = [tile("install", "Install an app", false), tile("health", "Health check", false)]
        tryCompare(findChild(launcher, "helper-more"), "visible", false)
        row.roomHeight = Qt.binding(() => sheet.mediumHeight - 2 * launcher.contentInset
            - launcher.modeRowReach - launcher.fieldHeight - row.gap)
    }
    // With Split Rock's Ask installed the chip is named Ask: a question typed
    // there is handed to Ask, its answer shows above the Helpers it names,
    // and the first question without the model offers the download.
    function test_askChipAnswersAboveTheHelpers() {
        launcher.askClient = askStub
        controller.opened()
        waitForOpen()
        results.helpers = [
            {id: "health", title: "Health check", sub: "A look over the computer", icon: "checkmark"},
            {id: "changes", title: "What changed", sub: "Undo, or go back to before", icon: "document-revert"}
        ]
        const pill = findChild(launcher, "helpers-pill")
        tryCompare(pill, "visible", true)
        compare(pill.label, "Ask")
        const left = item => item.mapToItem(launcher, 0, 0).x
        // The row places it once it shows.
        tryVerify(() => left(findChild(launcher, "apps-pill")) < left(pill))
        // And makes room for it, or a tap on it lands outside the row.
        tryVerify(() => pill.x + pill.width <= pill.parent.width)
        mouseClick(pill, pill.width / 2, pill.height / 2)
        verify(launcher.helpersShown && launcher.askShown)
        compare(findChild(launcher, "just-type-placeholder").text, "Find a Helper or Ask a question")
        launcher.query.text = "my wifi keeps dropping"
        compare(askStub.typed[askStub.typed.length - 1], "my wifi keeps dropping")
        const answer = findChild(launcher, "ask-answer")
        const top = item => item.mapToItem(answer, 0, 0).y
        verify(!answer.visible)
        // While the model thinks, the box says so, and the web waits.
        askStub.state = "asking"
        tryCompare(answer, "visible", true)
        compare(findChild(launcher, "ask-answer-text").text, "Looking into it…")
        compare(findChild(launcher, "ask-answer-who").text, "On this computer · an answer can take up to a minute")
        verify(!findChild(launcher, "web-fallback").visible)
        // The answer, who gave it, and the Helpers it names first.
        askStub.text = "Wi-Fi that drops often comes from power saving."
        askStub.who = "computer"
        askStub.helpers = ["changes", "health"]
        askStub.query = "wifi"
        askStub.state = "answered"
        tryCompare(answer, "visible", true)
        compare(findChild(launcher, "ask-answer-text").text, "Wi-Fi that drops often comes from power saving.")
        compare(findChild(launcher, "ask-answer-who").text,
            "Answered on this computer · nothing changes until you open a Helper")
        compare(results.askedHelpers, ["changes", "health"])
        compare(results.askedQuery, "wifi")
        verify(!findChild(launcher, "web-fallback").visible)
        // The list starts under the answer.
        const list = findChild(launcher, "search-result-list")
        compare(list.anchors.topMargin, answer.height + 8)
        // An answer that would keep something in Notes ends with its Do it
        // card, and names the notes it read; only the tap runs it.
        const doIt = findChild(launcher, "ask-do-it")
        verify(!doIt.visible)
        askStub.read = ["Testing notes", "Tablet round 30 Oct"]
        askStub.doIt = {title: "Where I left off with testing", what: "Save a note", app: "Notes", tool: "notes.create"}
        tryCompare(doIt, "visible", true)
        compare(findChild(launcher, "ask-answer-who").text, "On this computer · Read: Testing notes, Tablet round 30 Oct")
        compare(findChild(launcher, "ask-do-it-what").text, "Save a note")
        compare(findChild(launcher, "ask-do-it-title").text, "“Where I left off with testing”")
        const run = findChild(launcher, "ask-do-it-run")
        verify(run.visible)
        compare(run.height, 32)
        compare(run.radius, 16)
        verify(top(run) > top(findChild(launcher, "ask-answer-who")))
        tryVerify(() => top(run) + run.height <= answer.height)
        compare(askStub.runs, 0)
        waitForRendering(answer)
        mouseClick(run, run.width / 2, run.height / 2)
        compare(askStub.runs, 1)
        mouseClick(run, run.width / 2, run.height / 2)
        compare(askStub.runs, 1)
        askStub.doItState = "done"
        tryCompare(findChild(launcher, "ask-do-it-done"), "text", "Done")
        verify(!run.visible)
        askStub.doItState = "failed"
        askStub.doItProblem = "The card has expired"
        tryCompare(findChild(launcher, "ask-do-it-done"), "text", "Didn't work")
        compare(findChild(launcher, "ask-do-it-problem").text, "It didn't work: The card has expired")
        askStub.read = []
        compare(findChild(launcher, "ask-answer-who").text,
            "Answered on this computer · nothing changes until you tap Do it")
        askStub.doIt = ({})
        askStub.doItState = ""
        askStub.doItProblem = ""
        tryCompare(doIt, "visible", false)
        // An answer naming where something was written down offers the note
        // by its title; the tap opens it in Notes and closes Search.
        const openNotes = findChild(launcher, "ask-open-notes")
        verify(!openNotes.visible)
        askStub.notes = [{id: "n3", title: "Accounts"}]
        tryCompare(openNotes, "visible", true)
        compare(findChild(launcher, "ask-answer-who").text,
            "Answered on this computer · the note opens in Notes")
        const notePill = findChild(launcher, "ask-open-note")
        compare(notePill.height, 40)
        tryVerify(() => top(notePill) + notePill.height <= answer.height)
        const closesBeforeNote = controller.closes
        waitForRendering(answer)
        mouseClick(notePill, notePill.width / 2, notePill.height / 2)
        compare(askStub.opened, ["n3"])
        compare(controller.closes, closesBeforeNote + 1)
        askStub.notes = []
        tryCompare(openNotes, "visible", false)
        // Codex is offered only once it is signed in, and only on a tap,
        // which hands the question on and closes Search.
        let codex = findChild(launcher, "ask-codex")
        verify(!codex || !codex.visible)
        askStub.codexReady = true
        tryVerify(() => (codex = findChild(launcher, "ask-codex")) !== null)
        tryVerify(() => codex.visible && codex.height === 56)
        // After the Helpers the answer names, as the list's last row.
        compare(list.footerItem, codex.parent)
        controller.closes = 0
        mouseClick(codex, codex.width / 2, codex.height / 2)
        compare(askStub.codexAsks, 1)
        compare(controller.closes, 1)
        // Handed on by the person's switch: the answer says Codex has it.
        askStub.handedToCodex = true
        askStub.text = "This is a bigger one, so Codex is taking it, in its own window."
        tryCompare(codex, "visible", false)
        compare(findChild(launcher, "ask-answer-who").text, "From this computer · Codex answers in its own window")
        askStub.handedToCodex = false
        askStub.codexReady = false
        // Without the model: what Ask needs, by name, with Download, Codex
        // only where Codex is installed, and Not now.
        askStub.state = "needsModel"
        askStub.modelName = "Qwen3 4B"
        askStub.modelCredit = "Qwen3 4B by the Qwen team, an open model under the Apache 2.0 licence"
        askStub.codexInstalled = true
        askStub.text = "Ask can answer with Qwen3 4B, an open AI model that runs on this computer."
        tryCompare(findChild(launcher, "ask-answer-heading"), "text", "Answer here on this computer, or with Codex")
        let download = findChild(launcher, "ask-download")
        tryCompare(download, "visible", true)
        verify(findChild(launcher, "ask-not-now").visible)
        verify(findChild(launcher, "ask-codex-only").visible)
        verify(findChild(launcher, "ask-answer-codex").visible)
        // The box places its pills under the words once they show.
        tryVerify(() => top(download) > top(findChild(launcher, "ask-answer-text"))
            && top(download) + download.height <= answer.height)
        // Without llama.cpp the card says so, and offers to install it.
        askStub.needsEngine = true
        tryCompare(findChild(launcher, "ask-answer-heading"), "text", "Ask needs llama.cpp before it can answer here")
        tryVerify(() => findChild(launcher, "ask-install-engine") !== null && findChild(launcher, "ask-install-engine").visible)
        askStub.needsEngine = false
        // The pills are made again; tap the new Download once the row has
        // placed it.
        tryVerify(() => (download = findChild(launcher, "ask-download")) !== null && download.parent !== null
            && download.visible && download.width > 36
            && top(download) > top(findChild(launcher, "ask-answer-text"))
            && top(download) + download.height <= answer.height)
        waitForRendering(answer)
        mouseClick(download, download.width / 2, download.height / 2)
        compare(askStub.downloads, 1)
        askStub.progress = 0.44
        askStub.size = "about 2.5 GB"
        tryCompare(findChild(launcher, "ask-answer-heading"), "text", "Downloading Qwen3 4B")
        tryCompare(findChild(launcher, "ask-answer-who"), "text", "44% of about 2.5 GB")
        // Codex only: the question waits for Ask Codex.
        askStub.state = "needsModel"
        let codexOnly = null
        tryVerify(() => (codexOnly = findChild(launcher, "ask-codex-only")) !== null && codexOnly.parent !== null
            && codexOnly.visible && codexOnly.width > 36
            && top(codexOnly) > top(findChild(launcher, "ask-answer-text"))
            && top(codexOnly) + codexOnly.height <= answer.height)
        waitForRendering(answer)
        mouseClick(codexOnly, codexOnly.width / 2, codexOnly.height / 2)
        compare(askStub.codexOnlyChoices, 1)
        tryVerify(() => findChild(launcher, "ask-codex-now") !== null && findChild(launcher, "ask-codex-now").visible)
        verify(findChild(launcher, "ask-answer-who").text.indexOf("Codex only") === 0)
        askStub.codexOnly = false
        askStub.codexInstalled = false
        // Enter with nothing listed sends the question at once.
        askStub.state = "idle"
        launcher.submit()
        compare(askStub.asksNow, 1)
        // Leaving the chip clears what Ask was asked, and the Helpers' order.
        const asked = askStub.typed.length
        launcher.query.text = ""
        launcher.forceActiveFocus()
        keyClick(Qt.Key_Escape)
        verify(!launcher.helpersShown)
        compare(askStub.typed[askStub.typed.length - 1], "")
        verify(askStub.typed.length > asked)
        compare(results.askedHelpers, [])
        // Without Ask the chip keeps its name.
        askStub.available = false
        compare(pill.label, "Helpers")
    }

    // The dot's slide asks for the Helpers: the first screen with only the
    // Helpers on it, once Core has listed them, and again closes Search.
    // Their pill can be left out, and the Helpers still show among results.
    function test_helpersFromTheSlide() {
        controller.opened()
        waitForOpen()
        controller.closes = 0
        controller.drawerRequested("helpers")
        verify(!launcher.helpersShown)
        verify(launcher.helpersAwaited)
        results.helpers = [{id: "update", title: "Check for updates", sub: "", icon: "system-software-update"}]
        verify(launcher.helpersShown)
        verify(!launcher.helpersAwaited)
        compare(findChild(launcher, "home-dot-glyph").glyph, "sparkles")
        controller.drawerRequested("helpers")
        compare(controller.closes, 1)
        controller.opened()
        verify(!launcher.helpersShown)
        launcher.setDrawerOpen(true, "apps")
        controller.drawerRequested("helpers")
        verify(launcher.helpersShown && !launcher.drawerOpen)
        launcher.helpersPillShown = false
        tryCompare(findChild(launcher, "helpers-pill"), "visible", false)
        launcher.helpersPillShown = true
        tryCompare(findChild(launcher, "helpers-pill"), "visible", true)
        results.helpers = []
    }
    // Notes comes as Apps and Files do: nothing in it rises, slides or
    // grows, and New note shows only once the sheet holds still, so nothing
    // rides its edge as it grows to fill the screen.
    function test_notesHoldsStill() {
        launcher.notesDoor = notesStub
        launcher.quickNote = quickStub
        fillRecent(6)
        controller.opened()
        waitForOpen()
        const sheet = findChild(launcher, "launcher-sheet")
        const parts = ["notes-find-frame", "notes-filters", "notes-list", "notes-paper"].map(name => findChild(launcher, name))
        const at = () => parts.map(part => part.mapToItem(sheet, 0, 0).y)
        const newNote = findChild(launcher, "notes-new")
        const notes = findChild(launcher, "notes-pill")
        mouseClick(notes, notes.width / 2, notes.height / 2)
        const first = at()
        while (launcher.notesProgress < 1) {
            compare(at(), first)
            wait(16)
        }
        compare(at(), first)
        tryCompare(newNote, "opacity", 1)
        launcher.goBack()
        tryCompare(launcher, "notesProgress", 0)
        // From the dot's slide it fills the screen: the sheet's edge grows
        // over Notes already laid out at that size, so New note keeps its
        // place, and shows only once the edge holds still.
        controller.drawerRequested("notes")
        tryVerify(() => launcher.notesOpen)
        const start = at()
        const newNoteAt = newNote.mapToItem(sheet, 0, 0).y
        let growing = 0
        while (launcher.notesProgress < 1 || sheet.height !== sheet.restHeight) {
            compare(at(), start)
            compare(newNote.mapToItem(sheet, 0, 0).y, newNoteAt)
            if (launcher.sheetResizing) {
                growing++
                compare(newNote.opacity, 0)
            }
            wait(16)
        }
        verify(growing > 0)
        tryCompare(newNote, "opacity", 1)
        controller.drawerExpanded = false
        launcher.quickNote = null
    }

    // The People chip: offered only while a people provider is installed, it
    // lists the provider's people, what is typed finds only people, Enter
    // opens a person's page, and Escape steps back a screen at a time.
    function test_peopleChipFindsAPersonAndOpensThePage() {
        controller.opened()
        waitForOpen()
        const pill = findChild(launcher, "people-pill")
        verify(!pill.visible)
        // Off until it is turned on, even with a provider.
        launcher.peoplePillShown = false
        launcher.peopleClient = peopleStub
        wait(50)
        verify(!pill.visible)
        launcher.peoplePillShown = true
        tryCompare(pill, "visible", true)
        // The row places it once it shows, after Apps, and makes room for
        // it, or a tap on it lands outside the row.
        const left = item => item.mapToItem(launcher, 0, 0).x
        tryVerify(() => left(findChild(launcher, "apps-pill")) < left(pill))
        tryVerify(() => pill.x + pill.width <= pill.parent.width)
        mouseClick(pill, pill.width / 2, pill.height / 2)
        tryVerify(() => launcher.peopleShown)
        verify(pill.selected)
        verify(!findChild(launcher, "home-dot").selected)
        const list = findChild(launcher, "people-list")
        tryCompare(list, "count", 3)
        // Typing asks the provider alone; Search's own results stay away.
        launcher.query.text = "an"
        tryCompare(list, "count", 1)
        compare(peopleStub.asked[peopleStub.asked.length - 1], "find an")
        launcher.submit()
        compare(peopleStub.asked[peopleStub.asked.length - 1], "open 1")
        const page = findChild(launcher, "person-page")
        tryCompare(page, "visible", true)
        compare(findChild(launcher, "person-name").text, "Ana Reyes")
        // The likely match is asked about once; Join goes to the provider.
        const join = findChild(launcher, "person-join")
        // Its row places it, beside the other answer and inside the page.
        waitForOpen()
        const match = findChild(launcher, "person-match")
        // The page's column places the question under the numbers a frame
        // after the person arrives.
        tryVerify(() => match.visible && match.y > 0)
        tryVerify(() => join.x > 0 && join.x + join.width <= join.parent.width)
        tryVerify(() => join.mapToItem(page, 0, 0).x + join.width <= page.width
                        && join.mapToItem(page, 0, 0).y + join.height <= page.height)
        mouseClick(join, join.width / 2, join.height / 2)
        compare(peopleStub.asked[peopleStub.asked.length - 1], "join 3")
        tryCompare(findChild(launcher, "person-match"), "visible", false)
        // Escape: the page, then the people, then Search stays on its first
        // screen.
        launcher.forceActiveFocus()
        keyClick(Qt.Key_Escape)
        verify(!peopleStub.personOpen)
        verify(launcher.peopleShown)
        keyClick(Qt.Key_Escape)
        verify(!launcher.peopleShown)
        compare(launcher.query.text, "")
        // Apps closes People, and the provider's leaving takes the chip.
        mouseClick(pill, pill.width / 2, pill.height / 2)
        verify(launcher.peopleShown)
        const apps = findChild(launcher, "apps-pill")
        mouseClick(apps, apps.width / 2, apps.height / 2)
        verify(!launcher.peopleShown && launcher.drawerOpen)
        launcher.goBack()
        // A number is handed on, never sent from here.
        mouseClick(pill, pill.width / 2, pill.height / 2)
        peopleStub.open("1")
        tryCompare(page, "visible", true)
        const text = findChild(launcher, "person-text")
        tryVerify(() => text.visible && text.parent.width > text.width)
        tryVerify(() => text.mapToItem(page, 0, 0).x + text.width <= page.width)
        mouseClick(text, text.width / 2, text.height / 2)
        compare(peopleStub.reached, ["text +16125550100"])
        peopleStub.available = false
        verify(!launcher.peopleShown)
        tryCompare(pill, "visible", false)
    }
    // A phrase that names a quick action puts it above the results, where
    // it holds the highlight: Enter hands the note to the card with its
    // reminder, and Search closes.
    function typeQuickAction(words) {
        launcher.quickNote = quickStub
        quickStub.cardTakes = true
        controller.closes = 0
        controller.opened()
        launcher.setDrawerOpen(false)
        results.clear()
        const query = findChild(launcher, "search-query")
        query.forceActiveFocus()
        query.text = words
        results.append({display: "Build checklist.pdf", decoration: "application-pdf", subtext: "Documents"})
        results.append({display: "Builder", decoration: "builder", subtext: "Application"})
        tryVerify(() => findChild(launcher, "quick-action") !== null && findChild(launcher, "quick-action").visible)
        return query
    }
    function typeSwitch(words) {
        switchStub.reset()
        launcher.quickSwitches = switchStub
        return typeQuickAction(words)
    }
    function test_quickSwitchSetsHere() {
        typeSwitch("do not disturb until 3")
        const title = findChild(launcher, "quick-action-title")
        const pill = findChild(launcher, "quick-action-pill")
        compare(title.text, "Turn on Do not disturb until 3:00 PM")
        keyClick(Qt.Key_Return)
        compare(switchStub.sets, [["doNotDisturb", true, "2026-11-18T15:00:00-06:00"]])
        // Search stays open on what was done.
        compare(controller.closes, 0)
        compare(title.text, "Do not disturb is on")
        compare(findChild(launcher, "quick-action-sub").text, "Until 3:00 PM")
        verify(findChild(launcher, "quick-action-undo-key").visible)
        // Enter again is done with Search and sets nothing twice.
        keyClick(Qt.Key_Return)
        compare(switchStub.sets.length, 1)
        compare(controller.closes, 1)
        compare(switchStub.undos, 0)
        endQuickAction()
    }
    function test_quickSwitchKeepAwake() {
        typeSwitch("keep awake 1h")
        const title = findChild(launcher, "quick-action-title")
        compare(title.text, "Turn on Keep awake until 11:00 AM")
        keyClick(Qt.Key_Return)
        compare(switchStub.sets, [["keepAwake", true, "2026-11-18T11:00:00-06:00"]])
        compare(controller.closes, 0)
        compare(title.text, "Keep awake is on")
        compare(findChild(launcher, "quick-action-sub").text, "Until 11:00 AM")
        keyClick(Qt.Key_Z, Qt.ControlModifier)
        compare(switchStub.keepAwakeOn, false)
        compare(title.text, "Turn on Keep awake until 11:00 AM")
        // With no time it lasts until sign-out.
        findChild(launcher, "search-query").text = "keep awake"
        compare(title.text, "Turn on Keep awake")
        keyClick(Qt.Key_Return)
        compare(findChild(launcher, "quick-action-sub").text, "Until you sign out")
        endQuickAction()
    }
    function test_quickSwitchUndo() {
        typeSwitch("bluetooth off")
        const title = findChild(launcher, "quick-action-title")
        compare(title.text, "Turn off Bluetooth")
        keyClick(Qt.Key_Return)
        compare(switchStub.bluetoothOn, false)
        compare(title.text, "Bluetooth is off")
        keyClick(Qt.Key_Z, Qt.ControlModifier)
        compare(switchStub.undos, 1)
        compare(switchStub.bluetoothOn, true)
        compare(title.text, "Turn off Bluetooth")
        compare(findChild(launcher, "search-query").text, "bluetooth off")
        // The pill takes it back as well.
        keyClick(Qt.Key_Return)
        compare(title.text, "Bluetooth is off")
        const pill = findChild(launcher, "quick-action-pill")
        tryVerify(() => pill.width > 0 && pill.mapToItem(launcher, 0, 0).x > 100)
        mouseClick(pill)
        compare(switchStub.undos, 2)
        compare(switchStub.bluetoothOn, true)
        compare(controller.closes, 0)
        endQuickAction()
    }
    function test_quickSwitchWordsChange() {
        const query = typeSwitch("dnd")
        keyClick(Qt.Key_Return)
        compare(findChild(launcher, "quick-action-title").text, "Do not disturb is on")
        compare(findChild(launcher, "quick-action-sub").text, "Until you turn it off")
        // New words leave it set, with nothing left to take back.
        query.text = "dn"
        compare(launcher.quickAction, null)
        compare(switchStub.forgets, 1)
        compare(switchStub.undos, 0)
        compare(switchStub.doNotDisturbOn, true)
        endQuickAction()
    }
    function test_quickSwitchNamedAloneTurnsItBack() {
        // With Do not disturb on, its name alone offers to turn it off.
        switchStub.reset()
        switchStub.doNotDisturbOn = true
        launcher.quickSwitches = switchStub
        typeQuickAction("dnd")
        compare(findChild(launcher, "quick-action-title").text, "Turn off Do not disturb")
        keyClick(Qt.Key_Return)
        compare(switchStub.sets.length, 1)
        compare(switchStub.sets[0][0], "doNotDisturb")
        compare(switchStub.sets[0][1], false)
        endQuickAction()
        // Off, the same word turns it on.
        switchStub.reset()
        launcher.quickSwitches = switchStub
        typeQuickAction("dnd")
        compare(findChild(launcher, "quick-action-title").text, "Turn on Do not disturb")
        endQuickAction()
    }
    function test_quickSwitchNothingToChange() {
        switchStub.reset()
        switchStub.bluetoothOn = false
        launcher.quickSwitches = switchStub
        typeQuickAction("bluetooth off")
        compare(findChild(launcher, "quick-action-title").text, "Bluetooth is already off")
        verify(!findChild(launcher, "quick-action-pill").visible)
        keyClick(Qt.Key_Return)
        compare(switchStub.sets, [])
        compare(controller.closes, 1)
        endQuickAction()
    }
    function test_quickActionsAsSet() {
        // Among the results, the best match keeps the highlight and Enter;
        // Up reaches the row.
        launcher.quickActionsAmong = true
        typeSwitch("bluetooth off")
        tryVerify(() => !launcher.quickActionLeads)
        keyClick(Qt.Key_Up)
        verify(launcher.quickActionLeads)
        keyClick(Qt.Key_Return)
        compare(switchStub.sets, [["bluetooth", false, ""]])
        // What was done keeps the highlight, so it can be taken back.
        verify(launcher.quickActionLeads)
        endQuickAction()
        // With nothing found, the row is all there is and Enter does it.
        switchStub.reset()
        launcher.quickSwitches = switchStub
        findChild(launcher, "search-query").text = "bluetooth off"
        verify(launcher.quickActionLeads)
        endQuickAction()
        launcher.quickActionsAmong = false

        // A switch's row opens its page instead, and Search closes.
        launcher.quickSwitchesOpenPage = true
        typeSwitch("dnd")
        compare(findChild(launcher, "quick-action-title").text, "Do not disturb")
        compare(findChild(launcher, "quick-action-sub").text, "Opens its settings page")
        compare(findChild(launcher, "quick-action-pill-label").text, "Open")
        keyClick(Qt.Key_Return)
        compare(switchStub.pages, ["doNotDisturb"])
        compare(switchStub.sets, [])
        compare(controller.closes, 1)
        // A page that does not open says so and Search stays.
        switchStub.opens = false
        controller.closes = 0
        findChild(launcher, "search-query").text = "keep awake 1h"
        keyClick(Qt.Key_Return)
        compare(findChild(launcher, "quick-action-sub").text, "Its settings page could not be opened this time")
        compare(controller.closes, 0)
        endQuickAction()
        launcher.quickSwitchesOpenPage = false

        // An action left out is no row; the others still are.
        launcher.quickActionsLeftOut = ["bluetooth", "note"]
        switchStub.reset()
        launcher.quickSwitches = switchStub
        launcher.quickNote = quickStub
        const query = findChild(launcher, "search-query")
        query.text = "bluetooth off"
        compare(launcher.quickAction, null)
        query.text = "note: milk"
        compare(launcher.quickAction, null)
        query.text = "keep awake"
        verify(launcher.quickAction !== null)
        launcher.quickActionsLeftOut = []
        // All of them off is no row at all.
        launcher.quickActionsOffered = false
        compare(launcher.quickAction, null)
        launcher.quickActionsOffered = true
        endQuickAction()
    }
    function test_quickSwitchAbsent() {
        // No Bluetooth on this computer, and no Status to keep it awake.
        switchStub.reset()
        switchStub.bluetoothThere = false
        launcher.quickSwitches = switchStub
        launcher.quickNote = quickStub
        const query = findChild(launcher, "search-query")
        query.text = "bluetooth off"
        compare(launcher.quickAction, null)
        switchStub.keepAwakeThere = false
        query.text = "keep awake"
        compare(launcher.quickAction, null)
        // Without the switches there is no row for one.
        launcher.quickSwitches = null
        query.text = "dnd"
        compare(launcher.quickAction, null)
        endQuickAction()
    }
    function test_quickSwitchRefused() {
        typeSwitch("dnd")
        switchStub.takes = false
        keyClick(Qt.Key_Return)
        compare(findChild(launcher, "quick-action-sub").text, "That could not be changed this time")
        compare(findChild(launcher, "quick-action-title").text, "Turn on Do not disturb")
        endQuickAction()
    }
    function endQuickAction() {
        launcher.quickNote = null
        launcher.quickSwitches = null
        results.clear()
        findChild(launcher, "search-query").text = ""
        launcher.quickActionWords = ""
        controller.closes = 0
    }
    function test_quickActionLeads() {
        typeQuickAction("remind me to check the build tomorrow")
        verify(launcher.quickActionLeads)
        compare(findChild(launcher, "quick-action-title").text, "Remind me: Check the build")
        verify(findChild(launcher, "quick-action-sub").text.indexOf("Tomorrow 9:00 AM") >= 0)
        // No result is highlighted while the action holds it.
        const list = findChild(launcher, "search-result-list")
        tryVerify(() => findChild(list, "parent-highlight-0") !== null)
        verify(Qt.colorEqual(findChild(list, "parent-highlight-0").color, "transparent"))
        const launches = results.launches
        keyClick(Qt.Key_Return)
        compare(quickStub.reminds, [["Check the build", "2026-11-19T09:00:00-06:00", "Check the build tomorrow", "Search"]])
        compare(controller.closes, 1)
        compare(results.launches, launches)
        endQuickAction()
    }
    // Tab opens the times; Tab and Right move on, Left and Shift+Tab back,
    // Esc closes them with the phrase's own time, and Enter takes the one
    // chosen.
    function test_quickActionTabChoosesTime() {
        typeQuickAction("remind me to check the build tomorrow")
        verify(findChild(launcher, "quick-action-change").visible)
        keyClick(Qt.Key_Tab)
        verify(launcher.quickActionEditing)
        compare(launcher.quickActionChoice, 0)
        tryVerify(() => findChild(launcher, "quick-action-time-1") !== null)
        keyClick(Qt.Key_Right)
        compare(launcher.quickActionChoice, 1)
        verify(findChild(launcher, "quick-action-sub").text.indexOf("This evening 7:00 PM") >= 0)
        keyClick(Qt.Key_Left)
        compare(launcher.quickActionChoice, 0)
        keyClick(Qt.Key_Tab)
        compare(launcher.quickActionChoice, 1)
        keyClick(Qt.Key_Escape)
        verify(!launcher.quickActionEditing)
        compare(launcher.quickActionChoice, 0)
        compare(controller.closes, 0)
        // A tap on a time chooses it.
        const change = findChild(launcher, "quick-action-change")
        // Shown again, it takes its place in the row, and the list settles
        // round the shorter row, before the tap.
        tryVerify(() => change.x > 100)
        const shown = findChild(launcher, "search-result-list")
        tryVerify(() => shown.headerItem.height < 150 && shown.contentY === -shown.headerItem.height)
        mouseClick(change, change.width / 2, change.height / 2)
        verify(launcher.quickActionEditing)
        compare(quickStub.reminds, [])
        compare(controller.closes, 0)
        tryVerify(() => findChild(launcher, "quick-action-time-1") !== null)
        const evening = findChild(launcher, "quick-action-time-1")
        tryVerify(() => evening.x > 0)
        mouseClick(evening, evening.width / 2, evening.height / 2)
        compare(launcher.quickActionChoice, 1)
        keyClick(Qt.Key_Return)
        compare(quickStub.reminds.length, 1)
        compare(quickStub.reminds[0][1], "2026-11-18T19:00:00-06:00")
        compare(controller.closes, 1)
        endQuickAction()
    }
    // Down leaves the action for the first result, whose Enter it then is;
    // Up from the first result comes back.
    function test_quickActionDownReachesResults() {
        typeQuickAction("remind me to check the build tomorrow")
        const list = findChild(launcher, "search-result-list")
        keyClick(Qt.Key_Down)
        verify(!launcher.quickActionLeads)
        compare(list.currentIndex, 0)
        keyClick(Qt.Key_Down)
        compare(list.currentIndex, 1)
        keyClick(Qt.Key_Up)
        compare(list.currentIndex, 0)
        verify(!launcher.quickActionLeads)
        const launches = results.launches
        controller.activationResult = 0
        keyClick(Qt.Key_Return)
        controller.activationResult = 1
        compare(quickStub.reminds, [])
        compare(results.launches, launches + 1)
        keyClick(Qt.Key_Up)
        verify(launcher.quickActionLeads)
        // Typing on gives the highlight back to the action it then names.
        keyClick(Qt.Key_Down)
        verify(!launcher.quickActionLeads)
        endQuickAction()
    }
    // A note has no times, and a card that cannot take it leaves Search
    // open and says so.
    function test_quickActionNote() {
        typeQuickAction("note: milk")
        compare(findChild(launcher, "quick-action-title").text, "New note: Milk")
        verify(!findChild(launcher, "quick-action-change").visible)
        quickStub.cardTakes = false
        keyClick(Qt.Key_Return)
        compare(quickStub.cards, ["text:Milk"])
        compare(quickStub.backs, ["Search"])
        compare(controller.closes, 0)
        verify(launcher.quickActionFailed)
        compare(findChild(launcher, "quick-action-sub").text, "Notes could not take it this time")
        quickStub.cardTakes = true
        keyClick(Qt.Key_Return)
        compare(controller.closes, 1)
        endQuickAction()
    }
    // Without Notes, or for words that name no action, there is no row and
    // Enter is the first result's.
    function test_quickActionAbsent() {
        const query = typeQuickAction("note: milk")
        query.text = "build"
        results.append({display: "Builder", decoration: "builder", subtext: "Application"})
        verify(launcher.quickAction === null)
        verify(!findChild(launcher, "quick-action").visible)
        launcher.quickNote = null
        query.text = "note: milk"
        verify(launcher.quickAction === null)
        endQuickAction()
    }
    // The card's way back opens Search on the words that made the note.
    function test_quickActionBack() {
        const query = typeQuickAction("remind me to check the build tomorrow")
        keyClick(Qt.Key_Return)
        compare(controller.closes, 1)
        controller.opened()
        controller.drawerRequested("notes-back")
        verify(!launcher.modeOpen)
        compare(query.text, "remind me to check the build tomorrow")
        verify(launcher.quickActionLeads)
        compare(launcher.quickActionWords, "")
        endQuickAction()
    }
}
