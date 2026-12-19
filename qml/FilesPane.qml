import QtQuick
import org.kde.ki18n
import QtQuick.Controls as C
import QtQuick.Dialogs as D
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: pane
    // A duration at Plasma's animation speed: 1 ms when it is instant.
    function ms(base) { return Math.max(1, Math.round(base * Math.max(0, Kirigami.Units.longDuration) / 200)) }
    // Its words come from the launcher's catalog.
    KI18nContext {
        id: words
        translationDomain: "tettegouche"
    }
    required property var browser
    SearchColors {
        id: tone
        theme: pane.Kirigami.Theme
    }
    // Shuffle's paper corner, for all Files lays in its sheet; anything pressed
    // is a pill.
    readonly property int paperRadius: 10
    property bool creatingFolder: false
    property string renamePath: ""
    property bool draggingFiles: false
    property var dragPaths: []
    property string dropFolder: ""
    // A place under carried files: its path, "add" over the places' empty
    // room, where carried folders become places, or nothing.
    property string dropPlace: ""
    property string dropPlaceLabel: ""
    property point dragPosition
    // Files carried past this item's edge are handed to carryOut, to leave as
    // a drag another application can take.
    property Item carryArea: null
    signal carryOut(var paths)
    // An application's Open or Save that Files answers, as Search's
    // controller gives it (FileChooserPortal::readRequest), or null. The
    // bottom row then offers the types it accepts, a name to save as, and
    // Cancel with Open or Save; opening a file picks it.
    property var pick: null
    readonly property bool picking: !!pick && !!pick.handle
    readonly property bool saving: picking && pick.kind === "save"
    readonly property bool choosingFolder: picking && !!pick.directory
    // Whether a path is taken, asked before Save replaces it.
    property var taken: null
    signal picked(var paths, int filter)
    signal pickCancelled()
    signal pickFilterChosen(int filter)
    function entryFor(path) { return pane.browser ? pane.browser.entries.find(e => e.path === path) : undefined }
    // The files chosen, never a folder, or the folder to choose.
    readonly property var pickedFiles: (pane.selectedPaths || []).filter(p => { const e = pane.entryFor(p); return !!e && !e.directory })
    readonly property string pickedFolder: {
        if (!pane.choosingFolder || !pane.browser) return ""
        const e = pane.entryFor(pane.selectedPath)
        return e && e.directory ? e.path : pane.browser.folder
    }
    readonly property bool canAcceptPick: !pane.picking ? false
        : pane.saving ? saveName.text.trim().length > 0 && !!pane.browser && pane.browser.inFolder
        : pane.choosingFolder ? pane.pickedFolder.length > 0
        : pane.pickedFiles.length > 0
    function acceptPick() {
        if (!pane.canAcceptPick) return
        const filter = pane.pick.filter === undefined ? -1 : pane.pick.filter
        if (pane.saving) {
            const name = saveName.text.trim()
            if (name.indexOf("/") >= 0) return
            const path = pane.browser.folder.replace(/\/$/, "") + "/" + name
            // A name already there is replaced only once the person says so.
            if (pane.taken && pane.taken(path)) { replaceConfirm.path = path; replaceConfirm.open(); return }
            pane.picked([path], filter)
        } else if (pane.choosingFolder) {
            pane.picked([pane.pickedFolder], -1)
        } else {
            pane.picked(pane.pick.multiple ? pane.pickedFiles : [pane.pickedFiles[0]], filter)
        }
    }
    // The name to save as, chosen up to its ending so typing replaces the
    // name and keeps the type.
    function startName(name) {
        saveName.text = name || ""
        const dot = saveName.text.lastIndexOf(".")
        saveName.select(0, dot > 0 ? dot : saveName.text.length)
    }
    onPickChanged: {
        const p = pane.pick
        if (!p || p.kind !== "save" || p.handle === startedFor) return
        startedFor = p.handle
        startName(p.name)
        Qt.callLater(saveName.forceActiveFocus)
    }
    property string startedFor: ""
    // A file chosen while saving lends its name.
    onSelectedPathChanged: {
        if (!pane.saving || !pane.selectedPath) return
        const e = pane.entryFor(pane.selectedPath)
        if (e && !e.directory) pane.startName(e.name)
    }
    // Files another application is carrying over Files, and where they
    // would be copied: a folder under them, else the folder shown.
    property bool incoming: false
    property int incomingCount: 0
    property string incomingTarget: ""
    property bool showOperationSuccess: false
    // While the on-screen keys are up the folder, its path and its actions keep
    // the room above them: the actions join the path's row, and the tabs and
    // the Open row step aside.
    property bool compact: false
    // At a card's size, as in Spread, the places fold to a rail of their
    // icons and the tiles come one size smaller, so the folder has the room.
    property bool card: false
    // The places' own button folds them to the rail or opens them as wide as
    // their longest name, up to 240, so no name is cut short. A card starts
    // folded and a full size open; once opened they stay open until their
    // button or their edge folds them.
    // Choosing a file for an application, the places open with their names,
    // whatever the size.
    property bool placesOpen: !card || picking
    onCardChanged: placesOpen = !card || picking
    onPickingChanged: if (picking) placesOpen = true
    readonly property bool placesFolded: !placesOpen
    // The places show their icons alone while folded, or while their edge is
    // held narrower than they open.
    readonly property bool iconsOnly: placesDragWidth >= 0 ? placesDragWidth < 120 : placesFolded
    // Trash shows what it holds: chosen files go back or are deleted for
    // good, and nothing else is done with them there.
    readonly property bool inTrash: !!browser && browser.placeKind === "trash"
    // Recent keeps the order of use; no other order is offered there.
    readonly property bool orderFixed: !!browser && browser.placeKind === "recent"
    readonly property string orderName: orderFixed ? words.i18n("Recent")
        : [words.i18n("Name A–Z"), words.i18n("Name Z–A"), words.i18n("Newest"), words.i18n("Largest")][browser ? browser.sortMode : 0]
    // The folder's actions, on a sheet from the button in search.
    readonly property bool actionsOpen: filesActions.visible || sortMenu.visible
    property Item actionsFrom: null
    function openActions(from) { actionsFrom = from; filesActions.openUnder(from) }
    // While the places' edge is held, the width it is dragged to.
    property real placesDragWidth: -1
    // The place being renamed, by its id.
    property string renamePlaceId: ""
    FontMetrics { id: placeFont }
    FontMetrics { id: noteFont; font.pixelSize: 13 }
    // False where Fold is its glyph alone, as Files' own window has it.
    property bool foldWorded: true
    // Dragged to a width, the places keep it; otherwise they fit their names.
    readonly property real placesOpenWidth: {
        if (browser && browser.placesWidth > 0) return browser.placesWidth
        const places = browser ? browser.places : []
        let widest = 0, eject = false
        for (let i = 0; i < places.length; ++i) {
            widest = Math.max(widest, placeFont.advanceWidth(places[i].label || ""), noteFont.advanceWidth(places[i].note || ""))
            if (places[i].canEject === true) eject = true
        }
        // In from the edge, the icon, the gap to the name, and the eject
        // button or the edge after it.
        return Math.min(240, Math.max(170, Math.ceil(widest) + 12 + 22 + 12 + (eject ? 50 : 12)))
    }
    // How far up from the window's bottom the keys reach, so menus open above.
    property real keysReach: 0
    readonly property string rawOperationStatus: browser ? browser.operationStatus : ""
    // The path's crumbs keep whole names. Where the row has too little room,
    // the first ones fold into "…", which goes to the folder above those
    // shown, and the status line gives up its room before any crumb does.
    readonly property var allCrumbs: browser ? browser.crumbs : []
    FontMetrics { id: crumbFont; font: crumbProbe.font }
    function crumbWidth(label) { return Math.min(170, Math.max(42, Math.ceil(crumbFont.advanceWidth(label)) + 20)) }
    function crumbsWidth(list) {
        let width = 0
        for (let i = 0; i < list.length; ++i)
            width += crumbWidth(list[i].label) + (i > 0 ? Math.ceil(crumbFont.advanceWidth("›")) + 8 : 0)
        return width
    }
    // How many of the first crumbs fold into "…" to fit the room.
    function foldedCrumbs(room) {
        const all = allCrumbs
        if (all.length < 2 || crumbsWidth(all) <= room + 0.5) return 0
        for (let first = 1; first < all.length - 1; ++first)
            if (crumbsWidth(crumbsFrom(first)) <= room + 0.5) return first
        return all.length - 1
    }
    function crumbsFrom(first) {
        const all = allCrumbs
        if (first <= 0 || all.length < 2) return all
        return [{label: "…", path: all[first - 1].path, folded: true}].concat(all.slice(first))
    }
    // While anything runs, its own row says so; the status line is for what
    // has just finished.
    readonly property string operationStatusText: {
        if (showOperationSuccess) return words.i18n("Done");
        if (browser && browser.working) return "";
        // Results keep arriving while a search runs.
        if (browser && browser.searching && browser.entries.length > 0) return words.i18n("Searching…");
        return rawOperationStatus === words.i18n("Done") ? "" : rawOperationStatus;
    }
    // Tiles in four sizes, from a pinch, Ctrl with + or −, or Ctrl and the wheel.
    // Every size keeps one rhythm: 12 above the icon, 4 to the name and to
    // its kind, 12 under them, so zooming changes size, never the air.
    readonly property var tileLevels: [
        {cell: 104, height: 100, icon: 36},
        {cell: 140, height: 116, icon: 52},
        {cell: 184, height: 148, icon: 84},
        {cell: 240, height: 192, icon: 128}
    ]
    readonly property var tile: tileLevels[Math.max(0,
        (browser ? Math.max(0, Math.min(3, browser.tileSize)) : 1) - (card ? 1 : 0))]
    function showOpenWith(path) {
        if (!browser || !path) return
        const choices = browser.openWithChoices(path)
        if (!choices.path) return
        openWithSheet.choices = choices
        openWithSheet.showingAll = !(choices.suggested && choices.suggested.length)
        openWithSheet.everything = openWithSheet.showingAll ? browser.allApplications() : []
        applicationFilter.text = ""
        alwaysUse.checked = false
        openWithSheet.open()
    }
    function showProperties(path) {
        if (!browser || !path) return
        browser.describe(path)
        propertiesSheet.open()
    }
    // The path typed in place of the crumbs, its text chosen to replace.
    function editPath() {
        if (!browser) return
        pathEditor.text = browser.folder
        pathEditor.visible = true
        pathEditor.forceActiveFocus()
        pathEditor.selectAll()
    }
    function resizeTiles(step) { if (browser) browser.tileSize = Math.max(0, Math.min(3, browser.tileSize + step)) }
    // Operations keep their rows while they run; only a start or an end
    // rebuilds the list, so a press on Pause is never lost to a progress tick.
    property var operationIds: []
    function syncOperations() {
        const ids = browser ? browser.operations.map(operation => operation.id) : [];
        if (JSON.stringify(ids) !== JSON.stringify(operationIds)) operationIds = ids;
    }
    function operationFor(id) {
        if (!browser) return null;
        const list = browser.operations;
        for (let i = 0; i < list.length; ++i) if (list[i].id === id) return list[i];
        return null;
    }
    onBrowserChanged: syncOperations()
    Component.onCompleted: syncOperations()
    // A tap that lands just after a file or folder opened belongs to the tap
    // that opened it: a double tap opens a file once, and after a folder it
    // leaves whatever now sits under the finger alone.
    property double openedAt: 0
    Timer {
        id: successHold
        interval: 800
        onTriggered: pane.showOperationSuccess = false
    }
    onRawOperationStatusChanged: {
        if (rawOperationStatus === words.i18n("Done")) {
            showOperationSuccess = true;
            successHold.restart();
        } else {
            showOperationSuccess = false;
            successHold.stop();
        }
    }
    function beginFileDrag(path, position) {
        if(browser.busy || browser.opening || inTrash)return
        if(selectedPaths.indexOf(path)<0)browser.selectedPath=path
        dragPaths=selectedPaths.slice(); draggingFiles=true
        actions.close(); files.forceActiveFocus(); updateFileDrag(position)
    }
    function overListing(position) {
        const local=files.mapFromItem(pane,position.x,position.y)
        return local.x>=0 && local.y>=0 && local.x<files.width && local.y<files.height
    }
    function folderAt(position) {
        const local=files.mapFromItem(pane,position.x,position.y)
        const index=overListing(position) ? files.indexAt(local.x+files.contentX,local.y+files.contentY) : -1
        const entry=index>=0 ? browser.entries[index] : null
        return entry && entry.directory ? entry.path : ""
    }
    function updateFileDrag(position) {
        if(!draggingFiles)return
        const area=carryArea || pane, edge=area.mapFromItem(pane,position.x,position.y)
        if(edge.x<0 || edge.y<0 || edge.x>area.width || edge.y>area.height) {
            const paths=dragPaths.slice()
            cancelFileDrag(); carryOut(paths); return
        }
        dragPosition=position
        const spot=placeAt(position)
        if(spot) { dropFolder=""; aimAtPlace(spot); return }
        dropPlace=""; dropPlaceLabel=""
        const folder=folderAt(position)
        dropFolder=dragPaths.indexOf(folder)<0 ? folder : ""
    }
    // The places' row under a point, or null away from the places.
    function placeAt(position) {
        const local=placesList.mapFromItem(pane,position.x,position.y)
        if(local.x<0 || local.y<0 || local.x>=placesList.width || local.y>=placesList.height)return null
        const index=placesList.indexAt(local.x+placesList.contentX,local.y+placesList.contentY)
        return {index: index, place: index>=0 ? placesList.model[index] : null}
    }
    // A place the person keeps moves by its row: the rows KDE keeps are the
    // ones with an id, and a carried one goes before the row it is over.
    property int placeMoving: -1
    property int placeTarget: -1
    function keptRows() {
        const places = placesList.model, rows = []
        for (let i = 0; i < places.length; ++i) if (places[i].id) rows.push(i)
        return rows
    }
    function aimPlaceMove(position) {
        const rows = keptRows()
        if (!rows.length) return
        const local = placesList.contentItem.mapFromItem(pane, position.x, position.y)
        const index = placesList.indexAt(local.x, local.y)
        let target = rows[rows.length - 1] + 1
        if (index >= 0) {
            const item = placesList.itemAtIndex(index)
            target = item && local.y > item.y + item.height / 2 ? index + 1 : index
        } else if (local.y < 0) target = rows[0]
        placeTarget = Math.max(rows[0], Math.min(rows[rows.length - 1] + 1, target))
    }
    function finishPlaceMove() {
        const from = placeMoving, to = placeTarget, rows = keptRows()
        placeMoving = -1; placeTarget = -1
        if (from < 0 || to < 0 || to === from || to === from + 1 || !rows.length) return
        const places = placesList.model
        pane.browser.movePlace(places[from].id, to <= rows[rows.length - 1] ? places[to].id : "")
    }
    // Files carried onto a folder place or a mounted drive are copied there;
    // onto Trash they go to Trash. Folders carried onto the places' empty
    // room are added as places.
    function aimAtPlace(spot) {
        const place=spot.place
        dropPlace=""; dropPlaceLabel=""
        if(place) {
            const local=place.path.length>0 && place.path.charAt(0)==="/"
            if(!(local || place.path==="trash:/") || place.mounted===false || place.path===browser.path || dragPaths.indexOf(place.path)>=0)return
            dropPlace=place.path; dropPlaceLabel=place.label
            return
        }
        if(spot.index>=0)return
        for(const p of dragPaths) {
            const entry=browser.entries.find(e=>e.path===p)
            if(!entry || !entry.directory || browser.isPlace(p))return
        }
        dropPlace="add"
    }
    function cancelFileDrag() { draggingFiles=false; dropFolder=""; dropPlace=""; dropPlaceLabel=""; dragPaths=[] }
    function trackIncoming(position) {
        dragPosition=position
        dropFolder=folderAt(position)
        incomingTarget=dropFolder.length ? dropFolder : overListing(position) && browser.inFolder ? browser.path : ""
    }
    function endIncoming() { incoming=false; incomingTarget=""; if(!draggingFiles)dropFolder="" }
    function finishFileDrag() {
        if(!draggingFiles)return
        const paths=dragPaths.slice(), destination=dropFolder, place=dropPlace
        cancelFileDrag()
        if(place==="add") { for(const p of paths)browser.addPlace(p) }
        else if(place.length)browser.copyToPlace(paths,place)
        else if(destination.length)browser.copyDropped(paths,destination)
    }
    onVisibleChanged: if(!visible) { cancelFileDrag(); endIncoming() }
    DropArea {
        objectName: "files-drop"
        anchors.fill: parent
        onEntered: drag => {
            if(!drag.hasUrls || !pane.browser || pane.browser.busy || pane.browser.opening) { drag.accepted=false; return }
            pane.incoming=true; pane.incomingCount=drag.urls.length
            pane.trackIncoming(Qt.point(drag.x,drag.y))
            drag.accept(Qt.CopyAction)
        }
        onPositionChanged: drag => pane.trackIncoming(Qt.point(drag.x,drag.y))
        onExited: pane.endIncoming()
        onDropped: drop => {
            pane.trackIncoming(Qt.point(drop.x,drop.y))
            const destination=pane.incomingTarget
            pane.endIncoming()
            if(!destination.length) { drop.accepted=false; return }
            pane.browser.copyIncoming(drop.urls,destination)
            drop.accept(Qt.CopyAction)
        }
    }
    readonly property string selectedPath: browser ? browser.selectedPath : ""
    readonly property var selectedPaths: browser ? browser.selectedPaths : []
    function clearSelection() { browser.selecting=false; browser.selectedPath="" }
    // The keys come into the files from the filter: the first file is the
    // one they are on, unless they were already on one.
    function focusFiles() {
        if (!browser || !browser.entries.length) return
        if (!browser.focusedPath.length) browser.focusedPath = browser.entries[0].path
        files.forceActiveFocus()
    }
    function newFolderForm() { renamePath=""; renamePlaceId=""; folderName.text=""; creatingFolder=true; folderName.forceActiveFocus() }
    function renameForm() {
        if(selectedPaths.length!==1 || inTrash)return
        renamePlaceId=""
        renamePath=selectedPaths[0]
        const name=renamePath.split("/").pop()
        const entry=browser.entries.find(e=>e.path===renamePath)
        const dot=name.lastIndexOf(".")
        folderName.text=name
        creatingFolder=true; folderName.forceActiveFocus()
        // Select the name and leave its extension, as Dolphin does.
        folderName.select(0, entry && !entry.directory && dot>0 ? dot : name.length)
    }
    function renamePlaceForm(place) {
        renamePath=""; renamePlaceId=place.id
        folderName.text=place.label
        creatingFolder=true; folderName.forceActiveFocus(); folderName.selectAll()
    }
    function submitName() {
        if(renamePlaceId.length) { browser.renamePlace(renamePlaceId,folderName.text); creatingFolder=false; renamePlaceId=""; return }
        if(renamePath.length) { if(selectedPaths.length===1 && selectedPaths[0]===renamePath)browser.renameSelected(folderName.text) }
        else browser.newFolder(folderName.text)
        creatingFolder=false; renamePath=""
    }
    // The menu for path (a file or folder, or "" for the folder shown). A
    // click opens it at the pointer; a hold on empty space opens it beside the
    // finger, so no line starts under it; the actions button opens it under
    // itself. A hold on a file chooses it, with no menu.
    function prepareActions(path, directory) {
        if (path.length && selectedPaths.indexOf(path)<0) browser.selectedPath=path
        if (!path.length) clearSelection()
        actions.targetPath=path
        actions.targetDirectory=directory
    }
    function showActions(path, directory, point) { prepareActions(path, directory); actions.openAt(point.x, point.y) }
    function showActionsNear(path, directory, point) { prepareActions(path, directory); actions.openNear(point.x, point.y) }
    function showActionsUnder(path, directory, item) { prepareActions(path, directory); actions.openUnder(item) }
    SheetMenu {
        id: actions
        objectName: "file-context-menu"
        bounds: pane
        bottomMargin: pane.keysReach
        keysReach: pane.keysReach
        onAboutToShow: if (pane.browser && !targetPath.length) pane.browser.checkTrash()
        property string targetPath: ""
        property bool targetDirectory: false
        SheetMenuItem { text: words.i18n("Open"); visible: actions.targetPath.length>0; enabled: pane.selectedPaths.length===1; onTriggered: pane.browser.openSelected() }
        SheetMenuItem { objectName: "context-restore"; text: words.i18n("Restore"); visible: actions.targetPath.length>0 && pane.inTrash; enabled: pane.selectedPaths.length>0; onTriggered: pane.browser.restoreSelected() }
        SheetMenuItem { objectName: "context-delete"; text: words.i18n("Delete for good…"); destructive: true; visible: actions.targetPath.length>0 && pane.inTrash; enabled: pane.selectedPaths.length>0; onTriggered: deleteConfirm.open() }
        SheetMenuItem { objectName: "context-new-tab"; text: words.i18n("Open in new tab"); visible: actions.targetPath.length>0 && actions.targetDirectory && !pane.inTrash; onTriggered: pane.browser.openTab(actions.targetPath) }
        SheetMenuItem {
            objectName: "context-show-in-folder"
            text: words.i18n("Show in folder")
            visible: actions.targetPath.length>0 && !!pane.browser && (pane.browser.placeKind === "recent" || pane.browser.placeKind === "search")
            onTriggered: pane.browser.showInFolder(actions.targetPath)
        }
        SheetMenuItem { text: words.i18n("Copy"); visible: actions.targetPath.length>0 && !pane.inTrash; enabled: pane.selectedPaths.length>0; onTriggered: pane.browser.copySelected() }
        SheetMenuItem { text: words.i18n("Cut"); visible: actions.targetPath.length>0 && !pane.inTrash; enabled: pane.selectedPaths.length>0; onTriggered: pane.browser.cutSelected() }
        SheetMenuItem { text: words.i18n("Rename"); visible: actions.targetPath.length>0 && !pane.inTrash; enabled: pane.selectedPaths.length===1; onTriggered: pane.renameForm() }
        SheetMenuItem { objectName: "context-open-with"; text: words.i18n("Open with…"); visible: actions.targetPath.length>0 && !actions.targetDirectory && !pane.inTrash; enabled: pane.selectedPaths.length===1; onTriggered: pane.showOpenWith(pane.selectedPaths[0]) }
        SheetMenuItem { text: words.i18n("Move to Trash"); visible: actions.targetPath.length>0 && !pane.inTrash; enabled: pane.selectedPaths.length>0; onTriggered: trashConfirm.open() }
        SheetMenuItem { objectName: "context-compress"; text: words.i18n("Compress"); visible: actions.targetPath.length>0 && !pane.inTrash; enabled: pane.browser && pane.browser.canCompress; onTriggered: pane.browser.compressSelected() }
        SheetMenuItem { objectName: "context-extract"; text: words.i18n("Extract here"); visible: actions.targetPath.length>0 && !pane.inTrash && pane.browser && pane.browser.canExtract; onTriggered: pane.browser.extractSelected() }
        SheetMenuItem { text: words.i18n("Restore last trashed item"); visible: !pane.inTrash; enabled: pane.browser && pane.browser.canRestoreTrash; onTriggered: pane.browser.restoreTrash() }
        SheetMenuItem { objectName: "context-empty-trash"; text: words.i18n("Empty Trash…"); visible: !actions.targetPath.length; enabled: pane.browser && pane.browser.trashItems>0; onTriggered: emptyTrashConfirm.open() }
        SheetMenuItem {
            objectName: "context-paste"
            text: actions.targetDirectory ? words.i18n("Paste into “%1”", actions.targetPath.split("/").pop()) : words.i18n("Paste here")
            visible: (!actions.targetPath.length && pane.browser && pane.browser.canWrite) || actions.targetDirectory
            enabled: pane.browser && pane.browser.canPaste && !pane.browser.busy
            onTriggered: { if(actions.targetDirectory) pane.browser.pasteInto(actions.targetPath); else pane.browser.paste() }
        }
        SheetMenuItem { text: words.i18n("Select all"); onTriggered: pane.browser.selectAll() }
        // With one tab the tab row steps aside; a second opens from here.
        SheetMenuItem { objectName: "context-add-tab"; text: words.i18n("New tab"); visible: !actions.targetPath.length; onTriggered: pane.browser.addTab() }
        SheetMenuItem { objectName: "context-refresh"; text: words.i18n("Refresh"); visible: !actions.targetPath.length; onTriggered: pane.browser.refresh() }
        SheetMenuItem { text: words.i18n("New folder"); visible: !actions.targetPath.length && pane.browser && pane.browser.canWrite; onTriggered: pane.newFolderForm() }
        SheetMenuItem {
            objectName: "context-hide"
            text: pane.browser && pane.browser.canUnhide ? words.i18n("Unhide") : words.i18n("Hide")
            visible: actions.targetPath.length>0 && !!pane.browser && (pane.browser.canHide || pane.browser.canUnhide)
            onTriggered: { if (pane.browser.canUnhide) pane.browser.unhideSelected(); else pane.browser.hideSelected() }
        }
        SheetMenuItem { objectName: "context-properties"; text: words.i18n("Properties"); visible: actions.targetPath.length>0; enabled: pane.selectedPaths.length===1; onTriggered: pane.showProperties(pane.selectedPaths[0]) }
    }
    // The folder's actions, from the button in search: New folder, the
    // order, the size and Show hidden. New folder and the order end here;
    // the size and Show hidden change in place.
    SheetMenu {
        id: filesActions
        objectName: "files-actions-sheet"
        bounds: pane
        bottomMargin: pane.keysReach
        keysReach: pane.keysReach
        SheetMenuItem {
            objectName: "new-folder"
            glyph: "folder"
            text: words.i18n("New folder")
            visible: !!pane.browser && pane.browser.canWrite
            enabled: !!pane.browser && !pane.browser.busy
            onTriggered: pane.newFolderForm()
        }
        SheetMenuItem {
            id: orderLine
            objectName: "files-sort"
            readonly property bool fixed: pane.orderFixed
            glyph: "arrow-up-down"
            text: words.i18n("Order")
            value: pane.orderName
            Accessible.name: words.i18n("Sort: %1", value)
            onTriggered: sortMenu.openUnder(pane.actionsFrom || orderLine)
        }
        Item {
            objectName: "files-size-line"
            readonly property bool isSheetMenuRow: true
            width: parent ? parent.width : implicitWidth
            implicitWidth: 14 + 30 + filesSizeLabel.implicitWidth + 24 + filesSize.width + 6
            height: 42
            SuiteIcon {
                glyph: "layout-grid"
                width: 18; height: 18
                x: 14
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                id: filesSizeLabel
                x: 44
                anchors.verticalCenter: parent.verticalCenter
                text: words.i18n("Size")
                color: tone.text
                font.pixelSize: 15
            }
            SizePill {
                id: filesSize
                objectName: "files-size"
                anchors.right: parent.right
                anchors.rightMargin: 6
                width: 72; height: 42
                level: pane.browser ? pane.browser.tileSize : 1
                onResize: step => pane.resizeTiles(step)
            }
        }
        Item {
            width: parent ? parent.width : 0
            height: 9
            Rectangle { x: 8; y: 4; width: parent.width - 16; height: 1; color: tone.line }
        }
        SheetMenuItem {
            objectName: "files-show-hidden"
            glyph: "eye"
            text: words.i18n("Show hidden")
            toggle: true
            checked: !!pane.browser && pane.browser.hidden
            Accessible.name: words.i18n("Show hidden files")
            onTriggered: pane.browser.hidden = !pane.browser.hidden
        }
    }
    // The bottom row's buttons while choosing for an application: a pill
    // 40 high, Ghost White for Open or Save, the mode key's wash otherwise.
    component PickButton: Item {
        id: pickButton
        property string label
        property bool main: false
        property bool chevron: false
        signal activated()
        implicitWidth: pickLabel.implicitWidth + (chevron ? 42 : 32)
        implicitHeight: 40
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: 40
        opacity: enabled ? 1 : 0.45
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: if (enabled) activated()
        Keys.onReturnPressed: if (enabled) activated()
        Keys.onEnterPressed: if (enabled) activated()
        Keys.onSpacePressed: if (enabled) activated()
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: pickButton.main
                ? (pickTap.pressed ? tone.lightPressed : tone.mainFill)
                : (pickTap.pressed ? tone.controlPressed : pickHover.hovered ? Qt.tint(tone.modeKeyFill, tone.modeHover) : tone.modeKeyFill)
            border.width: pickButton.activeFocus ? 1.5 : 0
            border.color: tone.focusRing
        }
        Text {
            id: pickLabel
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            text: pickButton.label
            color: pickButton.main ? tone.mainText : tone.text
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
        SuiteIcon {
            visible: pickButton.chevron
            glyph: "chevron-down"
            width: 14
            height: 14
            x: parent.width - 16 - width / 2 - 2
            anchors.verticalCenter: parent.verticalCenter
        }
        HoverHandler {
            id: pickHover
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            id: pickTap
            enabled: pickButton.enabled
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: pickButton.activated()
        }
    }
    // The types an application takes, chosen from the type pill.
    SheetMenu {
        id: typeMenu
        objectName: "files-pick-types"
        bounds: pane
        bottomMargin: pane.keysReach
        keysReach: pane.keysReach
        Repeater {
            model: pane.picking && pane.pick.filters ? pane.pick.filters : []
            SheetMenuItem {
                required property var modelData
                required property int index
                menu: typeMenu
                width: parent ? parent.width : implicitWidth
                text: modelData.name
                checkable: true
                checked: !!pane.pick && pane.pick.filter === index
                onTriggered: pane.pickFilterChosen(index)
            }
        }
    }
    // Saving over a file already there is said plainly first.
    SheetConfirm {
        id: replaceConfirm
        objectName: "files-pick-replace"
        property string path: ""
        readonly property string name: path.split("/").pop()
        title: words.i18n("Replace “%1”?", name)
        body: words.i18n("A file with this name is already in this folder. Saving replaces it.")
        action: words.i18n("Replace")
        onAccepted: pane.picked([path], pane.pick && pane.pick.filter !== undefined ? pane.pick.filter : -1)
    }
    // The folder's order, opened from the actions sheet where it was.
    SheetMenu {
        id: sortMenu
        objectName: "files-sort-menu"
        bounds: pane
        bottomMargin: pane.keysReach
        keysReach: pane.keysReach
        readonly property int mode: pane.browser ? pane.browser.sortMode : 0
        SheetMenuItem { text: words.i18n("Name A–Z"); checkable: true; checked: sortMenu.mode === 0; enabled: !pane.orderFixed; onTriggered: pane.browser.sortMode = 0 }
        SheetMenuItem { text: words.i18n("Name Z–A"); checkable: true; checked: sortMenu.mode === 1; enabled: !pane.orderFixed; onTriggered: pane.browser.sortMode = 1 }
        SheetMenuItem { text: words.i18n("Newest first"); checkable: true; checked: sortMenu.mode === 2; enabled: !pane.orderFixed; onTriggered: pane.browser.sortMode = 2 }
        SheetMenuItem { text: words.i18n("Largest first"); checkable: true; checked: sortMenu.mode === 3; enabled: !pane.orderFixed; onTriggered: pane.browser.sortMode = 3 }
    }
    // The one permanent delete Files offers, said plainly before it happens.
    SheetConfirm {
        id: emptyTrashConfirm
        objectName: "empty-trash-confirm"
        title: words.i18n("Empty Trash?")
        action: words.i18n("Empty Trash")
        readonly property int items: pane.browser ? pane.browser.trashItems : 0
        readonly property string size: pane.browser ? pane.browser.trashSize : ""
        body: size.length
            ? words.i18np("1 item, %2, will be deleted for good. This can't be undone.", "%1 items, %2, will be deleted for good. This can't be undone.", items, size)
            : words.i18np("1 item will be deleted for good. This can't be undone.", "%1 items will be deleted for good. This can't be undone.", items)
        onAccepted: pane.browser.emptyTrash()
    }
    // A name already taken where files arrive: nothing is replaced unless the
    // person says so. A folder can be merged, never replaced.
    C.Popup {
        id: nameTakenSheet
        objectName: "name-taken-sheet"
        readonly property var question: pane.browser && pane.browser.question ? pane.browser.question : ({})
        property bool answered: false
        function reply(choice) {
            answered = true
            pane.browser.answer(choice, !!question.several && sameForRest.checked)
        }
        modal: true
        focus: true
        closePolicy: C.Popup.CloseOnEscape
        width: Math.min(520, pane.width - 48)
        x: Math.round((pane.width - width) / 2)
        y: Math.max(8, Math.round((pane.height - pane.keysReach - height) / 2))
        padding: 22
        onClosed: if (!answered && question.name) pane.browser.answer("stop", false)
        background: Rectangle { radius: pane.paperRadius; color: tone.sheet; border.color: tone.line }
        contentItem: ColumnLayout {
            spacing: 14
            Text {
                objectName: "name-taken-title"
                Layout.fillWidth: true
                text: words.i18nc("a name, then the folder it is in", "“%1” is already in %2", nameTakenSheet.question.name || "", nameTakenSheet.question.folder || "")
                color: tone.text; font.pixelSize: 18; font.weight: Font.DemiBold; wrapMode: Text.WrapAnywhere
            }
            Text {
                Layout.fillWidth: true
                visible: !!nameTakenSheet.question.isFolder
                text: words.i18n("Merge puts what arrives into the folder that is there. A file already in it asks again.")
                color: tone.secondaryText; font.pixelSize: 14; wrapMode: Text.Wrap
            }
            GridLayout {
                visible: !nameTakenSheet.question.isFolder
                columns: 2; columnSpacing: 16; rowSpacing: 6
                Text { text: words.i18n("Already there"); color: tone.secondaryText; font.pixelSize: 14 }
                Text { objectName: "name-taken-existing"; Layout.fillWidth: true; text: nameTakenSheet.question.existing || ""; color: tone.text; font.pixelSize: 14; wrapMode: Text.Wrap }
                Text { text: words.i18n("Arriving"); color: tone.secondaryText; font.pixelSize: 14 }
                Text { objectName: "name-taken-arriving"; Layout.fillWidth: true; text: nameTakenSheet.question.arriving || ""; color: tone.text; font.pixelSize: 14; wrapMode: Text.Wrap }
            }
            RowLayout {
                visible: !!nameTakenSheet.question.several
                spacing: 10
                C.Switch { id: sameForRest; objectName: "name-taken-rest" }
                Text { text: words.i18n("Do the same for the rest"); color: tone.text; font.pixelSize: 14 }
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8
                PillAction { objectName: "name-taken-stop"; text: words.i18n("Stop"); onClicked: nameTakenSheet.reply("stop") }
                PillAction { objectName: "name-taken-skip"; text: words.i18n("Skip"); visible: !!nameTakenSheet.question.canSkip; onClicked: nameTakenSheet.reply("skip") }
                PillAction { objectName: "name-taken-keep"; text: words.i18n("Keep both"); visible: !!nameTakenSheet.question.canKeepBoth; onClicked: nameTakenSheet.reply("keep") }
                PillAction { objectName: "name-taken-replace"; text: nameTakenSheet.question.isFolder ? words.i18n("Merge") : words.i18n("Replace"); visible: !!nameTakenSheet.question.canReplace; onClicked: nameTakenSheet.reply("replace") }
            }
        }
    }
    // Open With: the applications for the file's kind, or all of them, and
    // the choice to make the pick KDE's default for that kind.
    C.Popup {
        id: openWithSheet
        objectName: "open-with-sheet"
        property var choices: ({})
        property bool showingAll: false
        property var everything: []
        modal: true
        focus: true
        width: Math.min(480, pane.width - 48)
        x: Math.round((pane.width - width) / 2)
        y: Math.max(8, Math.round((pane.height - pane.keysReach - height) / 2))
        padding: 22
        background: Rectangle { radius: pane.paperRadius; color: tone.sheet; border.color: tone.line }
        contentItem: ColumnLayout {
            spacing: 14
            Text {
                objectName: "open-with-title"
                Layout.fillWidth: true
                text: openWithSheet.choices.hasDefault === false ? words.i18n("Choose an application for “%1”", openWithSheet.choices.name || "")
                    : words.i18nc("a file name; the applications follow", "Open “%1” with", openWithSheet.choices.name || "")
                color: tone.text; font.pixelSize: 18; font.weight: Font.DemiBold; wrapMode: Text.WrapAnywhere
            }
            C.TextField {
                id: applicationFilter
                objectName: "open-with-filter"
                Layout.fillWidth: true
                visible: openWithSheet.showingAll
                placeholderText: words.i18n("Filter applications")
            }
            ListView {
                id: openWithList
                objectName: "open-with-list"
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, Math.max(144, pane.height - pane.keysReach - 320))
                clip: true
                // A wheel notch scrolls 80 pixels at Plasma's usual three lines per notch.
                Kirigami.WheelHandler { target: openWithList; verticalStepSize: Qt.styleHints.wheelScrollLines * 80 / 3 }
                model: openWithSheet.showingAll
                    ? openWithSheet.everything.filter(a => a.name.toLowerCase().indexOf(applicationFilter.text.toLowerCase()) >= 0)
                    : (openWithSheet.choices.suggested || [])
                delegate: Rectangle {
                    required property var modelData
                    objectName: "open-with-" + modelData.id
                    width: ListView.view.width; height: 48; radius: pane.paperRadius
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.name
                    Accessible.description: modelData.isDefault ? words.i18n("Default") : ""
                    Accessible.onPressAction: { pane.browser.openWith(openWithSheet.choices.path, modelData.id, alwaysUse.checked); openWithSheet.close() }
                    color: pick.pressed ? tone.wash(0.16) : pickHover.hovered ? tone.wash(0.08) : "transparent"
                    Row {
                        x: 12; spacing: 12; anchors.verticalCenter: parent.verticalCenter
                        Kirigami.Icon { source: modelData.icon; width: 28; height: 28; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: modelData.name; color: tone.text; font.pixelSize: 15; anchors.verticalCenter: parent.verticalCenter }
                        Text { visible: modelData.isDefault; text: words.i18n("Default"); color: tone.secondaryText; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                    }
                    HoverHandler { id: pickHover }
                    TapHandler {
                        id: pick
                        onTapped: {
                            pane.browser.openWith(openWithSheet.choices.path, modelData.id, alwaysUse.checked)
                            openWithSheet.close()
                        }
                    }
                }
            }
            PillAction {
                objectName: "open-with-all"
                visible: !openWithSheet.showingAll
                text: words.i18n("Show all applications")
                onClicked: { openWithSheet.everything = pane.browser.allApplications(); openWithSheet.showingAll = true; applicationFilter.forceActiveFocus() }
            }
            RowLayout {
                spacing: 10
                C.Switch { id: alwaysUse; objectName: "open-with-always" }
                Text { Layout.fillWidth: true; text: openWithSheet.choices.kind ? words.i18nc("a kind of file, as “PNG image”", "Always use it for %1", openWithSheet.choices.kind) : words.i18n("Always use it for this kind of file"); color: tone.text; font.pixelSize: 14; wrapMode: Text.Wrap }
            }
            PillAction { objectName: "open-with-cancel"; Layout.alignment: Qt.AlignRight; text: words.i18n("Cancel"); onClicked: openWithSheet.close() }
        }
    }
    // A file's or folder's details: what is known at once, then a folder's
    // total size or a photo's, song's or video's own details as they arrive.
    C.Popup {
        id: propertiesSheet
        objectName: "properties-sheet"
        readonly property var details: pane.browser && pane.browser.details ? pane.browser.details : ({})
        modal: true
        focus: true
        width: Math.min(460, pane.width - 48)
        x: Math.round((pane.width - width) / 2)
        y: Math.max(8, Math.round((pane.height - pane.keysReach - height) / 2))
        padding: 22
        onClosed: if (pane.browser) pane.browser.stopDescribing()
        background: Rectangle { radius: pane.paperRadius; color: tone.sheet; border.color: tone.line }
        contentItem: ColumnLayout {
            spacing: 18
            RowLayout {
                spacing: 14
                Item {
                    Layout.preferredWidth: 56; Layout.preferredHeight: 56
                    Kirigami.Icon { anchors.fill: parent; source: propertiesSheet.details.icon || ""; visible: sheetThumbnail.status !== Image.Ready }
                    Image {
                        id: sheetThumbnail
                        objectName: "properties-thumbnail"
                        anchors.fill: parent
                        source: propertiesSheet.details.thumbnail || ""
                        sourceSize: Qt.size(56, 56)
                        asynchronous: true
                        fillMode: Image.PreserveAspectFit
                        visible: status === Image.Ready
                    }
                }
                Text {
                    objectName: "properties-name"
                    Layout.fillWidth: true
                    text: propertiesSheet.details.name || ""
                    color: tone.text; font.pixelSize: 18; font.weight: Font.DemiBold
                    wrapMode: Text.WrapAnywhere; maximumLineCount: 3; elide: Text.ElideRight
                }
            }
            ColumnLayout {
                spacing: 8
                Repeater {
                    objectName: "properties-rows"
                    model: propertiesSheet.details.rows || []
                    delegate: RowLayout {
                        required property var modelData
                        objectName: "properties-row-" + modelData.label
                        Layout.fillWidth: true
                        spacing: 16
                        Text { Layout.preferredWidth: 96; Layout.alignment: Qt.AlignTop; text: modelData.label; color: tone.secondaryText; font.pixelSize: 14 }
                        Text { Layout.fillWidth: true; text: modelData.value; color: tone.text; font.pixelSize: 14; wrapMode: Text.WrapAnywhere }
                    }
                }
            }
            PillAction { objectName: "properties-close"; Layout.alignment: Qt.AlignRight; text: words.i18n("Close"); onClicked: propertiesSheet.close() }
        }
    }
    SheetConfirm {
        id: trashConfirm
        objectName: "trash-confirm"
        readonly property int items: pane.selectedPaths.length
        readonly property string firstName: items ? pane.selectedPaths[0].split("/").pop() : ""
        // A long name keeps its start and end, so the question stays short.
        title: items === 1 ? words.i18n("Move “%1” to the Trash?", firstName.length > 40 ? firstName.slice(0, 20) + "…" + firstName.slice(-16) : firstName)
            : words.i18np("Move 1 item to the Trash?", "Move %1 items to the Trash?", items)
        action: words.i18n("Move to Trash")
        body: words.i18n("Restore last trashed item, in Files' menu, brings them back one at a time.")
        onAccepted: pane.browser.trashSelected()
    }
    // A program that may not run yet, as every download arrives: asked
    // once; Run lets it run from then on and starts it.
    SheetConfirm {
        id: runConfirm
        objectName: "run-confirm"
        property string path: ""
        readonly property string name: path.split("/").pop()
        title: words.i18n("Run “%1”?", name.length > 40 ? name.slice(0, 20) + "…" + name.slice(-16) : name)
        action: words.i18n("Run")
        body: words.i18n("It was downloaded from the internet. Run only programs from people you trust. Files lets it run from now on.")
        onAccepted: pane.browser.runProgram(path)
    }
    // In Trash, the chosen files deleted for good, said plainly first.
    SheetConfirm {
        id: deleteConfirm
        objectName: "delete-confirm"
        readonly property int items: pane.selectedPaths.length
        title: words.i18np("Delete 1 item for good?", "Delete %1 items for good?", items)
        action: words.i18n("Delete for good")
        body: words.i18n("This can't be undone.")
        onAccepted: pane.browser.deleteSelected()
    }
    // A place's own sheet, from a touch and hold or a right-click on it.
    SheetMenu {
        id: placeSheet
        objectName: "place-sheet"
        bounds: pane
        bottomMargin: pane.keysReach
        keysReach: pane.keysReach
        property var place: ({})
        readonly property bool kept: !!place.id
        readonly property bool openable: !!place.path && place.mounted !== false
        onAboutToShow: if (pane.browser && place.path === "trash:/") pane.browser.checkTrash()
        SheetMenuItem { objectName: "place-new-tab"; text: words.i18n("Open in new tab"); visible: placeSheet.openable; onTriggered: pane.browser.openTab(placeSheet.place.path) }
        SheetMenuItem { objectName: "place-rename"; text: words.i18n("Rename"); visible: placeSheet.kept; onTriggered: pane.renamePlaceForm(placeSheet.place) }
        SheetMenuItem { objectName: "place-hide"; text: words.i18n("Hide"); visible: placeSheet.kept; onTriggered: pane.browser.setPlaceHidden(placeSheet.place.id, true) }
        SheetMenuItem { objectName: "place-empty-trash"; text: words.i18n("Empty Trash…"); visible: placeSheet.place.path === "trash:/"; enabled: pane.browser && pane.browser.trashItems>0; onTriggered: emptyTrashConfirm.open() }
        // Only a place the person added goes; KDE's own are hidden instead.
        SheetMenuItem { objectName: "place-remove"; text: words.i18n("Remove from places"); destructive: true; visible: placeSheet.kept && !placeSheet.place.system; onTriggered: pane.browser.removePlace(placeSheet.place.id) }
    }
    function showPlaceSheet(place, item, point) {
        placeSheet.place = place
        if (point) placeSheet.openNear(point.x, point.y); else placeSheet.openBeside(item)
    }
    // The places' + : this folder, another, or which places show.
    SheetMenu {
        id: addPlaceSheet
        objectName: "places-add-sheet"
        bounds: pane
        bottomMargin: pane.keysReach
        keysReach: pane.keysReach
        readonly property string folder: pane.browser ? pane.browser.folder : ""
        SheetMenuItem {
            objectName: "places-add-this"
            text: words.i18n("Add this folder")
            detail: pane.browser && pane.browser.inFolder ? pane.browser.crumbs.map(c => c.label).join(" › ") : ""
            enabled: !!pane.browser && pane.browser.inFolder && !pane.browser.everyPlace.some(place => place.path === addPlaceSheet.folder)
            onTriggered: pane.browser.addPlace(addPlaceSheet.folder)
        }
        SheetMenuItem { objectName: "places-add-other"; text: words.i18n("Add a folder…"); onTriggered: placeFolderDialog.open() }
        SheetMenuItem { objectName: "places-show-hide"; text: words.i18n("Show or hide places"); onTriggered: placesShown.open() }
    }
    D.FolderDialog {
        id: placeFolderDialog
        title: words.i18n("Add a folder to the places")
        currentFolder: pane.browser && pane.browser.inFolder ? "file://" + pane.browser.folder : "file://" + (pane.browser ? pane.browser.homePath : "")
        onAccepted: pane.browser.addPlace(selectedFolder.toString())
    }
    // Every place, with an eye to show or hide it and a handle to move it.
    C.Popup {
        id: placesShown
        objectName: "places-shown-sheet"
        modal: true
        focus: true
        width: Math.min(420, pane.width - 48)
        x: Math.round((pane.width - width) / 2)
        y: Math.max(8, Math.round((pane.height - pane.keysReach - height) / 2))
        padding: 20
        // The row carried by its handle, and the row it would go before.
        property int moving: -1
        property int target: -1
        readonly property var rows: pane.browser ? pane.browser.everyPlace : []
        function finishMove() {
            const from = moving, to = target
            moving = -1; target = -1
            if (from < 0 || to < 0 || to === from || to === from + 1) return
            pane.browser.movePlace(rows[from].id, to < rows.length ? rows[to].id : "")
        }
        background: Rectangle { radius: 12; color: tone.surface; border.color: tone.outline }
        contentItem: ColumnLayout {
            spacing: 12
            Text { text: words.i18n("Show or hide places"); color: tone.text; font.pixelSize: 18; font.weight: Font.DemiBold }
            ListView {
                id: shownList
                objectName: "places-shown-list"
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, Math.max(132, pane.height - pane.keysReach - 200))
                clip: true
                interactive: placesShown.moving < 0
                model: placesShown.rows
                delegate: Item {
                    id: shownRow
                    required property var modelData
                    required property int index
                    objectName: "places-shown-" + modelData.label
                    width: ListView.view.width; height: 44
                    opacity: placesShown.moving === index ? 0.5 : 1
                    Rectangle {
                        visible: placesShown.moving >= 0 && placesShown.target === shownRow.index
                        width: parent.width; height: 2; radius: 1; color: tone.text
                    }
                    Rectangle {
                        visible: placesShown.moving >= 0 && placesShown.target === placesShown.rows.length && shownRow.index === placesShown.rows.length - 1
                        y: parent.height - 2; width: parent.width; height: 2; radius: 1; color: tone.text
                    }
                    // The handle: a hold and a drag, by finger or pointer.
                    Item {
                        id: grip
                        objectName: "places-shown-grip-" + shownRow.modelData.label
                        width: 36; height: parent.height
                        SuiteIcon { anchors.centerIn: parent; glyph: "grip-vertical"; width: 16; height: 16; opacity: 0.66 }
                        HoverHandler { cursorShape: Qt.OpenHandCursor }
                        DragHandler {
                            target: null
                            onActiveChanged: {
                                if (active) { placesShown.moving = shownRow.index; placesShown.target = shownRow.index }
                                else placesShown.finishMove()
                            }
                            onCentroidChanged: {
                                if (!active) return
                                const at = grip.mapToItem(shownList.contentItem, centroid.position.x, centroid.position.y)
                                placesShown.target = Math.max(0, Math.min(placesShown.rows.length, Math.round(at.y / 44)))
                            }
                        }
                    }
                    Text {
                        x: 40; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 40 - 46
                        text: shownRow.modelData.label
                        color: shownRow.modelData.hidden ? tone.secondaryText : tone.text
                        elide: Text.ElideRight
                    }
                    Action {
                        objectName: "places-shown-eye-" + shownRow.modelData.label
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        width: 42
                        glyph: shownRow.modelData.hidden ? "eye-off" : "eye"
                        text: shownRow.modelData.hidden ? words.i18n("Show %1", shownRow.modelData.label) : words.i18n("Hide %1", shownRow.modelData.label)
                        opacity: shownRow.modelData.hidden ? 0.6 : 1
                        onClicked: pane.browser.setPlaceHidden(shownRow.modelData.id, !shownRow.modelData.hidden)
                    }
                }
            }
            PillAction { objectName: "places-shown-done"; Layout.alignment: Qt.AlignRight; text: words.i18n("Done"); onClicked: placesShown.close() }
        }
    }
    // While Files asks a question, only Files darkens behind it.
    Rectangle {
        anchors.fill: parent
        z: 40
        // A shade that darkens what is behind the question on any ground.
        color: "#99000000"
        radius: pane.paperRadius
        visible: opacity > 0
        opacity: trashConfirm.visible || emptyTrashConfirm.visible || deleteConfirm.visible || runConfirm.visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: pane.ms(120) } }
    }
    component Action: C.Button {
        id: action
        property string glyph: ""
        implicitHeight: 42
        hoverEnabled: true
        // A glyph alone says what it does under a resting pointer.
        C.ToolTip.visible: glyph.length > 0 && hovered && text.length > 0
        C.ToolTip.text: text
        C.ToolTip.delay: 600
        background: Rectangle {
            // Pressed, so a pill, or a circle for a glyph alone.
            radius: height / 2
            color: parent.down ? tone.wash(0.16)
                : parent.hovered || parent.visualFocus ? tone.wash(0.12) : "transparent"
            Behavior on color {
                enabled: Kirigami.Units.shortDuration > 0
                ColorAnimation { duration: Kirigami.Units.shortDuration }
            }
        }
        contentItem: Item {
            // A pill as wide as its label, so no label is cut short.
            implicitWidth: parent && parent.glyph.length === 0 ? actionLabel.implicitWidth : 20
            implicitHeight: 20
            SuiteIcon {
                visible: parent.parent.glyph.length > 0
                glyph: parent.parent.glyph || "shuffle-close"
                width: 20; height: 20
                anchors.centerIn: parent
                opacity: parent.parent.enabled ? 1 : 0.42
            }
            Text {
                id: actionLabel
                visible: parent.parent.glyph.length === 0
                anchors.fill: parent
                text: parent.parent.text
                color: parent.parent.enabled ? tone.text : tone.disabledText
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
    }
    // The suite's grey pill, 30 high inside its 42 touch, with no outline:
    // lighter under the pointer, lighter again pressed. A glyph alone makes
    // it a circle.
    component PillAction: Action {
        leftPadding: glyph.length ? 11 : 16; rightPadding: glyph.length ? 11 : 16
        background: Rectangle {
            y: 6; height: parent.height - 12
            x: parent.glyph.length ? (parent.width - height) / 2 : 0
            width: parent.glyph.length ? height : parent.width
            radius: height / 2
            color: parent.down ? tone.controlPressed : parent.hovered ? tone.controlHover : tone.control
            border.width: parent.visualFocus ? 1 : 0
            border.color: tone.text
            Behavior on color {
                enabled: Kirigami.Units.shortDuration > 0
                ColorAnimation { duration: Kirigami.Units.shortDuration }
            }
        }
    }
    RowLayout {
        anchors.fill: parent
        spacing: 20
        ListView {
            id: placesList
            objectName: "files-places"
            Layout.preferredWidth: pane.placesDragWidth >= 0 ? pane.placesDragWidth : pane.placesFolded ? 54 : pane.placesOpenWidth
            Layout.fillHeight: true
            clip: true
            interactive: pane.placeMoving < 0
            // A wheel notch scrolls 80 pixels at Plasma's usual three lines per notch.
            Kirigami.WheelHandler { target: placesList; verticalStepSize: Qt.styleHints.wheelScrollLines * 80 / 3 }
            model: pane.browser ? pane.browser.places : []
            // Folders carried onto the places' empty room become places.
            Rectangle {
                objectName: "files-places-add-drop"
                parent: placesList
                anchors.fill: parent; anchors.margins: 3
                radius: pane.paperRadius
                color: "#30444444"; border.color: tone.text; border.width: 2
                visible: pane.draggingFiles && pane.dropPlace === "add"
            }
            header: Item {
                width: ListView.view.width
                height: 48
                // Open, a pill that says Fold beside its glyph, like the names
                // under it; folded, a circle among the place icons, named under
                // a resting pointer.
                // Fold keeps its word while there is room for it and the +
                // beside it; narrower, it is a circle too.
                readonly property real labelled: 12 + 18 + 8 + foldLabel.implicitWidth + 16
                readonly property bool worded: pane.foldWorded && !pane.iconsOnly && width >= 7 + labelled + 4 + 40 + 7
                C.Button {
                    id: fold
                    objectName: "files-places-fold"
                    x: 7
                    anchors.verticalCenter: parent.verticalCenter
                    height: 40
                    width: parent.worded ? parent.labelled : 40
                    padding: 0
                    hoverEnabled: true
                    text: pane.placesFolded ? words.i18n("Show the places") : words.i18n("Fold")
                    Accessible.name: pane.placesFolded ? text : words.i18n("Fold the places")
                    // Under a resting pointer it says what it does, open or
                    // folded, worded or not.
                    C.ToolTip.visible: hovered
                    C.ToolTip.text: pane.placesFolded ? text : words.i18n("Fold the places to a row of icons")
                    C.ToolTip.delay: 600
                    onClicked: pane.placesOpen = !pane.placesOpen
                    background: Rectangle {
                        radius: 20
                        color: fold.down ? tone.wash(0.16)
                            : fold.hovered || fold.visualFocus ? tone.wash(0.12)
                            : pane.placesFolded ? "transparent" : tone.wash(0.08)
                        Behavior on color {
                            enabled: Kirigami.Units.shortDuration > 0
                            ColorAnimation { duration: Kirigami.Units.shortDuration }
                        }
                    }
                    contentItem: Item {
                        SuiteIcon {
                            glyph: pane.placesFolded ? "panel-left-open" : "panel-left-close"
                            width: 18; height: 18
                            x: fold.width === 40 ? 11 : 12
                            anchors.verticalCenter: parent.verticalCenter
                            opacity: 0.66
                        }
                        Text {
                            id: foldLabel
                            objectName: "files-places-fold-label"
                            visible: fold.parent.worded
                            x: 12 + 18 + 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: words.i18n("Fold")
                            font: placeFont.font
                            color: tone.text
                        }
                    }
                }
                // Beside Fold while the places are open: add a place, or
                // choose which show.
                Action {
                    id: addPlace
                    objectName: "files-places-add"
                    visible: !pane.iconsOnly
                    x: fold.x + fold.width + 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40; implicitHeight: 40
                    glyph: "shuffle-add"
                    text: words.i18n("Add a place")
                    onClicked: {
                        const at = addPlace.mapToItem(pane, 0, addPlace.height + 4)
                        addPlaceSheet.openAt(at.x, at.y)
                    }
                }
            }
            // The places, then the drives under a rule. A drive opens on a tap,
            // mounted first if it is not; one that is plugged in has an eject
            // button, and says on its row what it is doing.
            delegate: Item {
                id: place
                required property var modelData
                required property int index
                readonly property bool firstDrive: modelData.section === "drives"
                    && (index === 0 || ListView.view.model[index - 1].section !== "drives")
                readonly property bool busy: modelData.busy === true
                readonly property bool ejectable: modelData.canEject === true && !busy && !pane.iconsOnly
                objectName: "files-place-" + modelData.label
                width: ListView.view.width; height: 54 + (firstDrive ? 13 : 0)
                Rectangle { visible: place.firstDrive; x: 12; y: 6; width: parent.width - 24; height: 1; color: tone.line }
                Item {
                    id: placeRow
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 54
                    opacity: pane.placeMoving === place.index ? 0.5 : 1
                    PointHandler { id: placeFinger; acceptedDevices: PointerDevice.TouchScreen }
                    scale: placeFinger.active ? 1.04 : 1
                    Behavior on scale { NumberAnimation { duration: pane.ms(placeFinger.active ? 160 : 120); easing.type: Easing.OutCubic } }
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 3; radius: pane.paperRadius
                        color: place.modelData.path.length > 0 && pane.browser.path === place.modelData.path ? tone.placeChosen : "transparent"
                    }
                    // Files carried over it: a grey tint and the ink's edge, as a folder has.
                    Rectangle {
                        objectName: "files-place-drop-" + place.modelData.label
                        anchors.fill: parent; anchors.margins: 3; radius: pane.paperRadius
                        color: "#30444444"; border.color: tone.text; border.width: 2
                        visible: pane.draggingFiles && pane.dropPlace.length > 0 && pane.dropPlace === place.modelData.path
                    }
                    // Where a moved place would go.
                    Rectangle {
                        visible: pane.placeMoving >= 0 && pane.placeTarget === place.index
                        x: 12; width: parent.width - 24; height: 2; radius: 1; color: tone.text
                    }
                    Rectangle {
                        visible: pane.placeMoving >= 0 && pane.placeTarget === place.index + 1 && (place.index + 1 >= place.ListView.view.count || !place.ListView.view.model[place.index + 1].id)
                        x: 12; y: parent.height - 2; width: parent.width - 24; height: 2; radius: 1; color: tone.text
                    }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter; x: pane.iconsOnly ? 16 : 12; spacing: 12
                        opacity: place.busy ? 0.6 : 1
                        // A drive takes the theme's one-colour drawing in the
                        // text's ink, so it reads as strongly as the folders
                        // beside it on Light as on Dark; a theme without one
                        // keeps its own.
                        Kirigami.Icon {
                            readonly property string named: String(place.modelData.icon || "")
                            readonly property bool drive: place.modelData.section === "drives" && !named.endsWith("-symbolic")
                            source: drive ? named + "-symbolic" : named
                            fallback: named
                            color: drive ? tone.text : "transparent"
                            width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter
                        }
                        Column {
                            visible: !pane.iconsOnly
                            anchors.verticalCenter: parent.verticalCenter
                            Text { text: place.modelData.label; color: tone.text; width: place.width - 46 - (place.ejectable ? 50 : 12); elide: Text.ElideRight }
                            Text {
                                objectName: "files-place-note-" + place.modelData.label
                                visible: text.length > 0
                                text: place.modelData.note || ""
                                color: tone.secondaryText; font.pixelSize: 13; width: place.width - 46 - (place.ejectable ? 50 : 12); elide: Text.ElideRight
                            }
                        }
                    }
                    Item {
                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: place.ejectable ? eject.left : parent.right }
                        Accessible.role: Accessible.Button
                        Accessible.name: place.modelData.label
                        Accessible.description: place.modelData.note || ""
                        Accessible.selected: place.modelData.path.length > 0 && pane.browser.path === place.modelData.path
                        Accessible.onPressAction: if (!place.busy) open()
                        // On the rail a pointer resting on a place names it.
                        HoverHandler { id: placeHover }
                        C.ToolTip.visible: pane.iconsOnly && placeHover.hovered
                        C.ToolTip.text: place.modelData.label
                        C.ToolTip.delay: 600
                        function open() { place.modelData.drive ? pane.browser.openDrive(place.modelData.drive) : pane.browser.navigate(place.modelData.path) }
                        TapHandler {
                            enabled: !place.busy
                            longPressThreshold: 0.5
                            onTapped: parent.open()
                            // A touch and hold opens the place's own sheet.
                            onLongPressed: pane.showPlaceSheet(place.modelData, null, placeRow.mapToItem(pane, point.position.x, point.position.y))
                        }
                        TapHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            acceptedButtons: Qt.RightButton
                            onTapped: point => pane.showPlaceSheet(place.modelData, null, placeRow.mapToItem(pane, point.position.x, point.position.y))
                        }
                        // A place the person keeps moves by dragging it.
                        DragHandler {
                            objectName: "files-place-move-" + place.modelData.label
                            target: null
                            enabled: !!place.modelData.id
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onActiveChanged: {
                                if (active) { pane.placeMoving = place.index; pane.placeTarget = place.index }
                                else pane.finishPlaceMove()
                            }
                            onCentroidChanged: if (active) pane.aimPlaceMove(placeRow.mapToItem(pane, centroid.position.x, centroid.position.y))
                            onCanceled: { pane.placeMoving = -1; pane.placeTarget = -1 }
                        }
                    }
                    Action {
                        id: eject
                        objectName: "files-eject-" + place.modelData.label
                        visible: place.ejectable
                        anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter
                        width: 42
                        text: words.i18n("Eject %1", place.modelData.label)
                        glyph: "eject"
                        onClicked: pane.browser.ejectDrive(place.modelData.drive)
                    }
                }
            }
        }
        // The places' edge: the gap on either side of the rule takes a drag,
        // from the rail of icons up to 240. Let go under 120 and they fold.
        Item {
            id: placesEdge
            objectName: "files-places-edge"
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            z: 11
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                height: parent.height
                width: edgeDrag.active ? 4 : 1
                radius: width / 2
                color: edgeDrag.active ? tone.mark : edgeHover.hovered ? tone.outline : tone.line
            }
            Item {
                x: -20; width: 41; height: parent.height
                Accessible.role: Accessible.Separator
                Accessible.name: words.i18n("Places width")
                HoverHandler { id: edgeHover; cursorShape: Qt.SplitHCursor }
                DragHandler {
                    id: edgeDrag
                    target: null
                    xAxis.enabled: true; yAxis.enabled: false
                    property real startWidth: 0
                    onActiveChanged: {
                        if (active) { startWidth = placesList.width; pane.placesDragWidth = startWidth; return }
                        const width = pane.placesDragWidth
                        pane.placesDragWidth = -1
                        if (width < 120) { pane.placesOpen = false; return }
                        pane.browser.placesWidth = Math.round(width)
                        pane.placesOpen = true
                    }
                    onActiveTranslationChanged: if (active) pane.placesDragWidth = Math.max(54, Math.min(240, startWidth + activeTranslation.x))
                }
            }
        }
        ColumnLayout {
            // Never wider than the room it has, whatever its rows hold.
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumWidth: 0; spacing: 12
            RowLayout {
                objectName: "files-tabs"
                Layout.fillWidth: true
                // Only once a second tab is open; with one, the folder has
                // the row.
                visible: !pane.compact && !!pane.browser && pane.browser.tabs.length > 1
                ListView {
                    Layout.fillWidth: true; Layout.preferredHeight: 44
                    orientation: ListView.Horizontal; spacing: 6; clip: true
                    model: pane.browser ? pane.browser.tabs : []
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: 180; height: 42; radius: 12
                        color: "transparent"
                        Accessible.role: Accessible.PageTab
                        Accessible.name: modelData.label
                        Accessible.selected: pane.browser.currentTab===index
                        Accessible.onPressAction: pane.browser.selectTab(index)
                        Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: parent.width-24; height: 2; radius: 1; color: pane.browser.currentTab===index ? tone.mark : "transparent" }
                        Text { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 118; text: modelData.label; color: tone.text; elide: Text.ElideRight }
                        TapHandler { onTapped: pane.browser.selectTab(index) }
                        Action { anchors.right: parent.right; width: 42; text: words.i18n("Close tab"); glyph: "shuffle-close"; enabled: pane.browser.tabs.length>1; onClicked: pane.browser.closeTab(index) }
                    }
                }
                Action { text: words.i18n("New tab"); glyph: "shuffle-add"; Layout.preferredWidth: 42; onClicked: pane.browser.addTab() }
            }
            // One row under search, as every drawer has: the way around on
            // the left, and on the right what can be done with the files
            // chosen. New folder, the order and the size are on the actions
            // sheet, from the button in search.
            RowLayout {
                id: filesRow
                objectName: "files-row"
                Layout.fillWidth: true
                spacing: 8
                // What the row needs beside the crumbs and the status line:
                // Back, Forward, the rule, the path's empty end, the gaps, and
                // every other action showing.
                readonly property real besideCrumbs: {
                    let width = 42 + 42 + 1 + 4 * 4 + pathEnd.Layout.minimumWidth + spacing
                    const actions = filesActionRow.children
                    for (let i = 0; i < actions.length; ++i)
                        if (actions[i] !== statusItem && actions[i].visible) width += actions[i].width + filesActionRow.spacing
                    return width
                }
                readonly property real statusRoom: width - besideCrumbs - pane.crumbsWidth(pane.allCrumbs)
                Action { id: crumbProbe; visible: false; text: "" }
                RowLayout {
                    objectName: "files-navigation"
                    Layout.fillWidth: true
                    spacing: 4
                    Action { text: words.i18n("Back"); glyph: "arrow-left"; Layout.preferredWidth: 42; enabled: pane.browser && pane.browser.canBack; onClicked: pane.browser.back() }
                    Action { text: words.i18n("Forward"); glyph: "arrow-right"; Layout.preferredWidth: 42; enabled: pane.browser && pane.browser.canForward; onClicked: pane.browser.forward() }
                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 20; color: tone.line }
                    ListView {
                        id: crumbsList
                        objectName: "files-crumbs"
                        visible: !pathEditor.visible
                        readonly property real fullWidth: pane.crumbsWidth(pane.allCrumbs)
                        Layout.fillWidth: true; Layout.preferredHeight: 42
                        Layout.preferredWidth: fullWidth; Layout.maximumWidth: fullWidth; Layout.minimumWidth: 0
                        orientation: ListView.Horizontal; spacing: 4; clip: true
                        interactive: false
                        // Only a change in how many fold remakes the crumbs.
                        readonly property int folded: pane.foldedCrumbs(width)
                        model: pane.crumbsFrom(folded)
                        onCountChanged: positionViewAtEnd()
                        onWidthChanged: positionViewAtEnd()
                        delegate: Row {
                            required property var modelData
                            required property int index
                            height: 42; spacing: 4
                            Text { visible: index>0; text: "›"; color: tone.crumb; height: 42; verticalAlignment: Text.AlignVCenter }
                            Action { text: modelData.label; width: pane.crumbWidth(modelData.label); onClicked: pane.browser.navigate(modelData.path)
                                Accessible.name: modelData.folded ? words.i18n("Folders above") : text
                            }
                        }
                    }
                    // The empty end of the path: a tap or Ctrl+L types a
                    // path there; a hold or a right-click opens the folder's
                    // menu.
                    Item {
                        id: pathEnd
                        objectName: "path-open-area"
                        visible: !pathEditor.visible
                        Layout.fillWidth: true; Layout.minimumWidth: 40; Layout.preferredWidth: 40
                        Layout.preferredHeight: 42
                        Accessible.role: Accessible.Button
                        Accessible.name: words.i18n("Type a path")
                        Accessible.onPressAction: pane.editPath()
                        HoverHandler { cursorShape: Qt.IBeamCursor }
                        TapHandler {
                            longPressThreshold: 0.5
                            onTapped: pane.editPath()
                            onLongPressed: pane.showActionsNear("", false, pathEnd.mapToItem(pane, point.position.x, point.position.y))
                        }
                        TapHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            acceptedButtons: Qt.RightButton
                            onTapped: point => pane.showActions("", false, pathEnd.mapToItem(pane, point.position.x, point.position.y))
                        }
                    }
                    C.TextField {
                        id: pathEditor
                        objectName: "path-editor"
                        Layout.fillWidth: true
                        visible: false
                        placeholderText: words.i18n("Absolute folder path")
                        Keys.onEscapePressed: visible=false
                        onActiveFocusChanged: if (!activeFocus) visible=false
                        onAccepted: { pane.browser.navigate(text); visible=false }
                    }
                }
                RowLayout {
                    id: filesActionRow
                    objectName: "files-actions"
                    spacing: 8
                    // With text typed and nothing chosen, the folder and
                    // everything inside it can be searched for that text.
                    PillAction { objectName: "stop-search"; text: words.i18n("Stop searching"); visible: !!pane.browser && pane.browser.searching; onClicked: pane.browser.stopSearch() }
                    PillAction { objectName: "search-inside"; text: words.i18n("Search inside folders"); visible: pane.browser && pane.browser.searchOffered && !(pane.selectedPaths && pane.selectedPaths.length>0); onClicked: pane.browser.searchInside(pane.browser.filter) }
                    // While files are chosen, what can be done with them.
                    PillAction { objectName: "done-selecting"; text: words.i18nc("stop choosing several files", "Done"); Accessible.name: words.i18n("Done selecting"); visible: pane.browser && pane.browser.selecting; onClicked: pane.clearSelection() }
                    PillAction { objectName: "selection-restore"; text: words.i18n("Restore"); visible: !pane.picking && pane.inTrash && pane.selectedPaths.length>0; onClicked: pane.browser.restoreSelected() }
                    PillAction { objectName: "selection-delete"; text: words.i18n("Delete for good"); visible: !pane.picking && pane.inTrash && pane.selectedPaths.length>0; onClicked: deleteConfirm.open() }
                    PillAction { objectName: "selection-copy"; text: words.i18n("Copy"); visible: !pane.picking && !pane.inTrash && pane.selectedPaths && pane.selectedPaths.length>0; onClicked: pane.browser.copySelected() }
                    PillAction { objectName: "selection-cut"; text: words.i18n("Cut"); visible: !pane.picking && !pane.inTrash && pane.selectedPaths && pane.selectedPaths.length>0; onClicked: pane.browser.cutSelected() }
                    PillAction { objectName: "selection-rename"; text: words.i18n("Rename"); visible: !pane.picking && !pane.inTrash && pane.selectedPaths && pane.selectedPaths.length===1; onClicked: pane.renameForm() }
                    PillAction { objectName: "selection-trash"; text: words.i18n("Move to Trash"); visible: !pane.picking && !pane.inTrash && pane.selectedPaths && pane.selectedPaths.length>0; onClicked: trashConfirm.open() }
                    Item {
                        id: statusItem
                        objectName: "file-operation-status"
                        // Shown where it has room for a few words beside the
                        // whole path, and cut short past that.
                        readonly property real need: (pane.showOperationSuccess ? 22 : 0) + Math.min(statusText.implicitWidth, 240)
                        readonly property real room: Math.min(need, filesRow.statusRoom - filesActionRow.spacing)
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: visible ? room : 0
                        Layout.maximumWidth: visible ? room : 0
                        visible: pane.operationStatusText.length > 0 && filesRow.statusRoom - filesActionRow.spacing >= 72
                        implicitHeight: 20
                        Row {
                            id: statusRow
                            anchors.centerIn: parent
                            spacing: 4
                            SuiteIcon {
                                visible: pane.showOperationSuccess
                                glyph: "check"
                                width: 18; height: 18
                                opacity: visible ? 1 : 0
                                Behavior on opacity {
                                    enabled: Kirigami.Units.shortDuration > 0
                                    NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic }
                                }
                            }
                            Text {
                                id: statusText
                                text: pane.operationStatusText
                                color: tone.secondaryText
                                width: Math.min(implicitWidth, 240, statusItem.room - (pane.showOperationSuccess ? 22 : 0))
                                elide: Text.ElideRight
                            }
                        }
                    }
                    // Paste only while something waits on the clipboard.
                    PillAction { objectName: "paste-here"; text: words.i18n("Paste"); visible: !pane.picking && pane.browser && pane.browser.canPaste && pane.browser.canWrite && !(pane.selectedPaths && pane.selectedPaths.length>0); enabled: pane.browser && !pane.browser.busy; onClicked: pane.browser.paste() }
                    // With files chosen, their own menu.
                    PillAction {
                        id: moreActions
                        objectName: "more-actions"
                        visible: !pane.picking && pane.selectedPaths && pane.selectedPaths.length > 0
                        text: words.i18n("More actions")
                        glyph: "shuffle-more"; Accessible.name: text
                        Layout.preferredWidth: 42
                        onClicked: {
                            const first = pane.selectedPaths[0]
                            const entry = pane.browser.entries.find(e => e.path === first)
                            pane.showActionsUnder(first, entry ? entry.directory : false, moreActions)
                        }
                    }
                }
            }
            Repeater {
                model: pane.operationIds
                delegate: RowLayout {
                    id: operationRow
                    required property string modelData
                    readonly property var operation: pane.operationFor(modelData)
                    readonly property bool known: operation !== null && operation.progress !== undefined
                    objectName: "file-operation-"+modelData
                    Layout.fillWidth: true
                    visible: operation !== null
                    spacing: 10
                    Text {
                        Layout.preferredWidth: 220
                        text: !operationRow.operation ? "" : operationRow.operation.suspended ? words.i18n("Paused · %1", operationRow.operation.title || operationRow.operation.label)
                            : operationRow.operation.title ? words.i18nc("what is being done, as “Copying…”, then to what", "%1 %2", operationRow.operation.label, operationRow.operation.title) : operationRow.operation.label
                        color: operationRow.operation && operationRow.operation.suspended ? tone.waitingText : tone.text
                        elide: Text.ElideMiddle
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 4; radius: 2
                        color: tone.line
                        Accessible.role: Accessible.ProgressBar
                        Accessible.name: operationRow.operation ? (operationRow.operation.title || operationRow.operation.label) : ""
                        Rectangle {
                            height: parent.height; radius: 2; color: tone.text
                            visible: operationRow.known
                            width: operationRow.known ? parent.width*Math.max(0,Math.min(1,operationRow.operation.progress)) : 0
                        }
                    }
                    Text {
                        Layout.preferredWidth: 44
                        horizontalAlignment: Text.AlignRight
                        text: operationRow.known ? Math.round(operationRow.operation.progress*100)+"%" : "—"
                        color: tone.secondaryText
                        font.features: ({ "tnum": 1 })
                    }
                    Action {
                        objectName: "operation-pause-"+operationRow.modelData
                        Layout.preferredWidth: 42
                        visible: operationRow.operation !== null && operationRow.operation.canSuspend
                        text: operationRow.operation && operationRow.operation.suspended ? words.i18n("Resume") : words.i18n("Pause")
                        glyph: operationRow.operation && operationRow.operation.suspended ? "play" : "pause"
                        onClicked: operationRow.operation.suspended ? pane.browser.resumeOperation(operationRow.modelData)
                            : pane.browser.suspendOperation(operationRow.modelData)
                    }
                    Action {
                        objectName: "operation-cancel-"+operationRow.modelData
                        Layout.preferredWidth: 42
                        visible: operationRow.operation !== null && operationRow.operation.canCancel
                        text: words.i18n("Cancel")
                        glyph: "shuffle-close"
                        onClicked: pane.browser.cancelOperation(operationRow.modelData)
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true; visible: pane.creatingFolder
                C.TextField { id: folderName; objectName: "folder-name"; Layout.fillWidth: true; placeholderText: pane.renamePlaceId.length ? words.i18n("Place name") : pane.renamePath.length ? words.i18n("New name") : words.i18n("Folder name"); Keys.onEscapePressed: { pane.creatingFolder=false; pane.renamePlaceId="" }
                    onAccepted: pane.submitName()
                }
                PillAction { objectName: "submit-folder"; text: pane.renamePath.length || pane.renamePlaceId.length ? words.i18n("Rename") : words.i18n("Create"); onClicked: pane.submitName() }
                PillAction { objectName: "cancel-folder"; text: words.i18n("Cancel"); onClicked: { pane.creatingFolder=false; pane.renamePlaceId="" } }
            }
            Text { Layout.fillWidth: true; visible: text.length>0 && !(pane.browser && pane.browser.listingFailed); text: pane.browser ? pane.browser.error : ""; color: tone.errorText; wrapMode: Text.Wrap }
            GridView {
                id: files
                objectName: "files-grid"
                Accessible.role: Accessible.List
                Accessible.name: pane.browser ? pane.browser.path.split("/").pop() || "/" : ""
                interactive: !pane.draggingFiles
                // A wheel notch scrolls 80 pixels at Plasma's usual three lines per notch.
                Kirigami.WheelHandler {
                    target: files; verticalStepSize: Qt.styleHints.wheelScrollLines * 80 / 3
                    // Ctrl and the wheel sizes the tiles. This handler sees the wheel
                    // before anything else on the list does, so it sizes them itself
                    // rather than scroll.
                    property real pending: 0
                    onWheel: wheel => {
                        if (!(wheel.modifiers & Qt.ControlModifier)) return
                        wheel.accepted = true
                        pending += wheel.angleDelta.y
                        while (pending >= 120) { pane.resizeTiles(1); pending -= 120 }
                        while (pending <= -120) { pane.resizeTiles(-1); pending += 120 }
                    }
                }
                // A handle on the right edge for a long folder: slim at rest,
                // wide enough for a finger to take, broader while held.
                C.ScrollBar.vertical: C.ScrollBar {
                    id: filesScroll
                    objectName: "files-scroll"
                    z: 30
                    policy: files.contentHeight > files.height + 1 ? C.ScrollBar.AlwaysOn : C.ScrollBar.AlwaysOff
                    minimumSize: 0.08
                    hoverEnabled: true
                    width: 22
                    padding: 4
                    contentItem: Item {
                        implicitWidth: 14
                        Rectangle {
                            anchors.right: parent.right
                            width: filesScroll.pressed ? 10 : filesScroll.hovered ? 8 : 6
                            height: parent.height
                            radius: width / 2
                            color: filesScroll.pressed ? tone.handlePressed : filesScroll.hovered ? tone.handleHover : tone.handle
                            Behavior on width { NumberAnimation { duration: pane.ms(90) } }
                            Behavior on color { ColorAnimation { duration: pane.ms(90) } }
                        }
                    }
                    background: Item {}
                }
                Timer {
                    interval: 16
                    running: pane.draggingFiles || pane.incoming || box.boxing
                    repeat: true
                    onTriggered: {
                        const p=pane.draggingFiles || pane.incoming ? files.mapFromItem(pane,pane.dragPosition.x,pane.dragPosition.y) : box.pointer
                        if(p.x<0 || p.x>files.width)return
                        const band=40
                        const speed=p.y<band ? -Math.min(1,(band-p.y)/band)*10 : p.y>files.height-band ? Math.min(1,(p.y-files.height+band)/band)*10 : 0
                        if(!speed)return
                        files.contentY=Math.max(0,Math.min(Math.max(0,files.contentHeight-files.height),files.contentY+speed))
                        if(pane.draggingFiles)pane.updateFileDrag(pane.dragPosition)
                        else if(pane.incoming)pane.trackIncoming(pane.dragPosition)
                        else { box.end=Qt.point(box.pointer.x+files.contentX,box.pointer.y+files.contentY); box.updateSelection() }
                    }
                }
                Keys.onReturnPressed: pane.browser.openSelected()
                Keys.onEnterPressed: pane.browser.openSelected()
                Keys.onPressed: event => {
                    event.accepted=false
                    if(pane.draggingFiles) {
                        if(event.key===Qt.Key_Escape)pane.cancelFileDrag()
                        event.accepted=true; return
                    }
                    if (event.key===Qt.Key_Escape && (pane.selectedPaths.length || pane.browser.selecting)) { pane.clearSelection(); event.accepted=true; return }
                    if(event.key===Qt.Key_F2) { pane.renameForm(); event.accepted=true; return }
                    if(event.key===Qt.Key_Delete) { if(pane.selectedPaths.length)(pane.inTrash ? deleteConfirm : trashConfirm).open(); event.accepted=true; return }
                    if (event.modifiers & Qt.ControlModifier) {
                        if (event.key===Qt.Key_C) { pane.browser.copySelected(); event.accepted=true }
                        else if(event.key===Qt.Key_X) { pane.browser.cutSelected(); event.accepted=true }
                        else if (event.key===Qt.Key_V) { pane.browser.paste(); event.accepted=true }
                        else if (event.key===Qt.Key_A) { pane.browser.selectAll(); event.accepted=true }
                        if(event.accepted) return
                    }
                    const columns=Math.max(1,Math.floor(width/cellWidth))
                    let delta=0
                    if(event.key===Qt.Key_Left)delta=-1
                    if(event.key===Qt.Key_Right)delta=1
                    if(event.key===Qt.Key_Up)delta=-columns
                    if(event.key===Qt.Key_Down)delta=columns
                    if((delta || event.key===Qt.Key_Home || event.key===Qt.Key_End) && count) {
                        let index=pane.browser.entries.findIndex(e=>e.path===pane.browser.focusedPath)
                        index=event.key===Qt.Key_Home ? 0 : event.key===Qt.Key_End ? count-1 : index<0 ? 0 : Math.max(0,Math.min(count-1,index+delta))
                        const path=pane.browser.entries[index].path
                        if(event.modifiers & Qt.ShiftModifier)pane.browser.selectRange(path,!!(event.modifiers & Qt.ControlModifier))
                        else if(event.modifiers & Qt.ControlModifier)pane.browser.focusedPath=path
                        else pane.browser.selectedPath=path
                        positionViewAtIndex(index,GridView.Contain)
                        event.accepted=true
                    }
                }
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; boundsBehavior: Flickable.StopAtBounds
                cellWidth: width/Math.max(1,Math.floor(width/pane.tile.cell)); cellHeight: pane.tile.height
                bottomMargin: openRow.visible ? openRow.height + 12 : 0
                // What has scrolled up fades under the path row.
                Rectangle {
                    objectName: "files-top-fade"
                    parent: files
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: 24
                    z: 1
                    visible: files.contentY > files.originY + 1
                    gradient: Gradient {
                        GradientStop { position: 0; color: tone.surface }
                        GradientStop { position: 1; color: Qt.rgba(tone.surface.r, tone.surface.g, tone.surface.b, 0) }
                    }
                }
                // What goes on below fades at its foot, as on the first
                // screen; with something chosen, the Open row stands on it.
                Rectangle {
                    objectName: "files-fade"
                    parent: files
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: openRow.chosen && openRow.visible ? openRow.height + 32 : 32
                    z: 1
                    visible: files.contentY + files.height < files.contentHeight + files.bottomMargin - 1
                        || (openRow.chosen && openRow.visible)
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.rgba(tone.surface.r, tone.surface.g, tone.surface.b, 0) }
                        GradientStop { position: openRow.chosen && openRow.visible ? 0.45 : 1; color: tone.surface }
                        GradientStop { position: 1; color: tone.surface }
                    }
                }
                PinchHandler {
                    id: tilePinch
                    objectName: "files-pinch"
                    target: null
                    property int startSize: 1
                    onActiveChanged: if (active) startSize = pane.browser.tileSize
                    // One size for each 30% the fingers spread or close.
                    onActiveScaleChanged: {
                        const steps = activeScale >= 1 ? Math.floor(Math.log(activeScale)/Math.log(1.3))
                            : -Math.floor(Math.log(1/activeScale)/Math.log(1.3))
                        pane.browser.tileSize = Math.max(0, Math.min(3, startSize + steps))
                    }
                }
                WheelHandler {
                    target: null
                    acceptedModifiers: Qt.ControlModifier
                    property real pending: 0
                    onWheel: event => {
                        pending += event.angleDelta.y
                        while (pending >= 120) { pane.resizeTiles(1); pending -= 120 }
                        while (pending <= -120) { pane.resizeTiles(-1); pending += 120 }
                    }
                }
                model: pane.browser ? pane.browser.entries : []
                MouseArea {
                    id: box
                    objectName: "file-selection-box"
                    // Over the grid's window, not inside its scrolling content:
                    // its points are the window's, and the scroll is added to
                    // find the tile under them. Inside the content the scroll
                    // was counted twice, so once a folder scrolled far enough a
                    // press on a file read as a press on empty space, was kept
                    // here, and chose nothing.
                    parent: files
                    anchors.fill: parent
                    z: 10
                    acceptedButtons: Qt.LeftButton
                    preventStealing: true
                    scrollGestureEnabled: false
                    property point origin
                    property point end
                    property point pointer
                    property bool boxing: false
                    property var original: []
                    property int modifiers: 0
                    function updateSelection() {
                        const left=Math.min(origin.x,end.x), right=Math.max(origin.x,end.x)
                        const top=Math.min(origin.y,end.y), bottom=Math.max(origin.y,end.y)
                        const columns=Math.max(1,Math.round(files.width/files.cellWidth))
                        let hits=[]
                        for(let i=0;i<files.count;i++) {
                            const x=(i%columns)*files.cellWidth+4, y=Math.floor(i/columns)*files.cellHeight+4
                            if(x<right && x+files.cellWidth-8>left && y<bottom && y+files.cellHeight-8>top)
                                hits.push(pane.browser.entries[i].path)
                        }
                        let result=hits
                        if(modifiers & Qt.ControlModifier)
                            result=original.filter(p=>hits.indexOf(p)<0).concat(hits.filter(p=>original.indexOf(p)<0))
                        else if(modifiers & Qt.ShiftModifier)
                            result=original.concat(hits.filter(p=>original.indexOf(p)<0))
                        pane.browser.selectPaths(result)
                    }
                    onPressed: mouse => {
                        const x=mouse.x+files.contentX, y=mouse.y+files.contentY
                        const insideTile=files.indexAt(x,y)>=0 && x%files.cellWidth>=4 && x%files.cellWidth<files.cellWidth-4 && y%files.cellHeight>=4 && y%files.cellHeight<files.cellHeight-4
                        if(mouse.source!==Qt.MouseEventNotSynthesized || pane.browser.busy || insideTile) {
                            mouse.accepted=false; return
                        }
                        original=pane.selectedPaths.slice(); modifiers=mouse.modifiers
                        origin=Qt.point(mouse.x+files.contentX,mouse.y+files.contentY); end=origin
                        pointer=Qt.point(mouse.x,mouse.y)
                        boxing=false; files.forceActiveFocus()
                    }
                    onPositionChanged: mouse => {
                        if(!pressed)return
                        pointer=Qt.point(mouse.x,mouse.y)
                        end=Qt.point(mouse.x+files.contentX,mouse.y+files.contentY)
                        if(Math.abs(end.x-origin.x)+Math.abs(end.y-origin.y)>Qt.styleHints.startDragDistance)boxing=true
                        if(boxing)updateSelection()
                    }
                    onReleased: {
                        if(boxing)updateSelection()
                        else if(!(modifiers & (Qt.ControlModifier|Qt.ShiftModifier)))pane.clearSelection()
                        boxing=false
                    }
                    onCanceled: { if(boxing)pane.browser.selectPaths(original); boxing=false }
                    Rectangle {
                        visible: box.boxing
                        x: Math.min(box.origin.x,box.end.x)-files.contentX
                        y: Math.min(box.origin.y,box.end.y)-files.contentY
                        width: Math.abs(box.end.x-box.origin.x); height: Math.abs(box.end.y-box.origin.y)
                        // A see-through grey band and a mid grey edge, which read on any ground.
                        radius: 6; color: "#28777777"; border.color: "#aaaaaa"
                    }
                }
                onMovementEnded: pane.browser.scroll=contentY
                // Whether a point, given in the scene, is on no file. Handlers
                // declared on the grid sit on its scrolling content, so their
                // own positions already count the scroll; read through the
                // scene, the scroll is counted once. Counting it twice, a tap
                // on a file far down a long folder read as a tap on empty
                // space and took the file's choice away again.
                function emptyAt(scenePoint) {
                    const local=files.mapFromItem(null,scenePoint.x,scenePoint.y)
                    return files.indexAt(local.x+files.contentX,local.y+files.contentY)<0
                }
                TapHandler {
                    longPressThreshold: 0.5
                    onTapped: point => {
                        if (files.emptyAt(point.scenePosition)) {
                            pane.clearSelection(); pane.browser.focusedPath=""; files.forceActiveFocus()
                        }
                    }
                    onLongPressed: {
                        if (files.emptyAt(point.scenePosition))
                            pane.showActionsNear("",false,files.mapToItem(pane,point.position.x,point.position.y))
                    }
                }
                TapHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    acceptedButtons: Qt.RightButton
                    onTapped: point => {
                        if (files.emptyAt(point.scenePosition))
                            pane.showActions("",false,files.mapToItem(pane,point.position.x,point.position.y))
                    }
                }
                delegate: Item {
                    id: tile
                    required property var modelData
                    objectName: "file-entry-"+modelData.name
                    Accessible.role: Accessible.ListItem
                    Accessible.name: modelData.name
                    Accessible.description: modelData.detail || ""
                    Accessible.selectable: true
                    Accessible.selected: selected
                    Accessible.focused: files.activeFocus && pane.browser.focusedPath===modelData.path
                    Accessible.onPressAction: { pane.browser.selectedPath=modelData.path; pane.browser.openSelected() }
                    readonly property bool selected: pane.selectedPaths ? pane.selectedPaths.indexOf(modelData.path)>=0 : false
                    // A finger on a file lifts it, as a touched piece lifts
                    // across the suite.
                    PointHandler { id: tileFinger; acceptedDevices: PointerDevice.TouchScreen }
                    scale: tileFinger.active ? 1.05 : 1
                    z: tileFinger.active ? 1 : 0
                    Behavior on scale { NumberAnimation { duration: pane.ms(tileFinger.active ? 160 : 120); easing.type: Easing.OutCubic } }
                    width: files.cellWidth; height: files.cellHeight
                    Rectangle { anchors.fill: parent; anchors.margins: 4; radius: pane.paperRadius; color: parent.selected ? tone.chosen : "transparent" }
                    // The drop target's grey tint marks it on any ground; its edge is the ink.
                    Rectangle { anchors.fill: parent; anchors.margins: 4; radius: pane.paperRadius; color: "#30444444"; border.color: tone.text; border.width: 2; visible: (pane.draggingFiles || pane.incoming) && pane.dropFolder===modelData.path }
                    Rectangle { anchors.fill: parent; anchors.margins: 2; radius: pane.paperRadius + 2; color: "transparent"; border.color: tone.text; visible: files.activeFocus && pane.browser.focusedPath===modelData.path }
                    SuiteIcon {
                        anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10
                        glyph: parent.selected ? "check" : "circle"
                        width: 18; height: 18
                        visible: pane.browser && pane.browser.selecting
                    }
                    Column {
                        anchors.top: parent.top; anchors.topMargin: 12
                        width: parent.width-16; anchors.horizontalCenter: parent.horizontalCenter; spacing: 4
                        // A hidden file, shown by the eye, is dimmed.
                        opacity: modelData.hidden ? 0.45 : 1
                        Item {
                            width: pane.tile.icon; height: pane.tile.icon; anchors.horizontalCenter: parent.horizontalCenter
                            Kirigami.Icon { anchors.fill: parent; source: modelData.icon; visible: thumbnail.status !== Image.Ready }
                            // A photo, video, PDF or document shows itself once
                            // KDE has made its thumbnail.
                            Image {
                                id: thumbnail
                                objectName: "file-thumbnail-" + modelData.name
                                anchors.fill: parent
                                source: modelData.thumbnail || ""
                                sourceSize: Qt.size(pane.tile.icon, pane.tile.icon)
                                asynchronous: true
                                fillMode: Image.PreserveAspectFit
                                visible: status === Image.Ready
                            }
                        }
                        Text { text: modelData.name; color: tone.text; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle }
                        Text { text: modelData.detail; color: tone.secondaryText; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle; font.pixelSize: 11 }
                    }
                    TapHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        acceptedModifiers: Qt.NoModifier
                        onTapped: {
                            if(pane.browser.selecting) pane.browser.toggleSelected(modelData.path)
                            else pane.browser.selectedPath=modelData.path
                            files.forceActiveFocus()
                        }
                        onDoubleTapped: { if(!pane.browser.selecting) { pane.browser.selectedPath=modelData.path; pane.browser.openSelected() } }
                    }
                    // Touch grammar: a tap opens, and a touch and hold starts
                    // choosing several; choosing, a tap adds or removes. A hold
                    // that then moves carries the files instead.
                    TapHandler {
                        id: touchTap
                        acceptedDevices: PointerDevice.TouchScreen
                        longPressThreshold: 0.5
                        property bool held: false
                        property bool dragged: false
                        onPressedChanged: if(pressed) { held=false; dragged=false }
                        onTapped: {
                            if(held)return
                            if(pane.browser.selecting) { pane.browser.toggleSelected(modelData.path); return }
                            // Choosing for an application, a tap picks a file out
                            // and a second tap on it opens it, as a double-click
                            // does; a folder still opens at once.
                            if(pane.picking && !modelData.directory) {
                                const again=pane.selectedPath===modelData.path && Date.now()-pane.openedAt<Qt.styleHints.mouseDoubleClickInterval
                                pane.browser.selectedPath=modelData.path
                                pane.openedAt=Date.now()
                                if(again)pane.browser.openSelected()
                                return
                            }
                            if(Date.now()-pane.openedAt<Qt.styleHints.mouseDoubleClickInterval)return
                            pane.browser.selectedPath=modelData.path
                            pane.openedAt=Date.now()
                            pane.browser.openSelected()
                        }
                        onLongPressed: {
                            held=true
                            if(pane.selectedPaths.indexOf(modelData.path)<0) {
                                if(pane.browser.selecting)pane.browser.toggleSelected(modelData.path)
                                else pane.browser.selectedPath=modelData.path
                            }
                            pane.browser.selecting=true
                        }
                    }
                    DragHandler {
                        target: null
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onActiveChanged: {
                            if(active)pane.beginFileDrag(modelData.path,tile.mapToItem(pane,centroid.position.x,centroid.position.y))
                            else Qt.callLater(pane.finishFileDrag)
                        }
                        onCentroidChanged: if(active)pane.updateFileDrag(tile.mapToItem(pane,centroid.position.x,centroid.position.y))
                        onCanceled: pane.cancelFileDrag()
                    }
                    DragHandler {
                        target: null
                        acceptedDevices: PointerDevice.TouchScreen
                        dragThreshold: touchTap.held ? Qt.styleHints.startDragDistance : 32767
                        onActiveChanged: {
                            if(active) { touchTap.dragged=true; pane.beginFileDrag(modelData.path,tile.mapToItem(pane,centroid.position.x,centroid.position.y)) }
                            else Qt.callLater(pane.finishFileDrag)
                        }
                        onCentroidChanged: if(active)pane.updateFileDrag(tile.mapToItem(pane,centroid.position.x,centroid.position.y))
                        onCanceled: { touchTap.dragged=true; pane.cancelFileDrag() }
                    }
                    TapHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        acceptedButtons: Qt.RightButton
                        onTapped: point => pane.showActions(modelData.path,modelData.directory,tile.mapToItem(pane,point.position.x,point.position.y))
                    }
                    TapHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        acceptedModifiers: Qt.ControlModifier
                        onTapped: { pane.browser.toggleSelected(modelData.path); files.forceActiveFocus() }
                    }
                    TapHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        acceptedModifiers: Qt.ShiftModifier
                        onTapped: { pane.browser.selectRange(modelData.path,false); files.forceActiveFocus() }
                    }
                    TapHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        acceptedModifiers: Qt.ControlModifier | Qt.ShiftModifier
                        onTapped: { pane.browser.selectRange(modelData.path,true); files.forceActiveFocus() }
                    }
                }
                // Nothing to show says why; a place that could not be opened
                // says so plainly and offers the way back.
                Column {
                    // Over the grid, not in its scrolling content, so it
                    // stays centred and its pill takes its own taps.
                    parent: files
                    z: 20
                    anchors.centerIn: parent
                    width: Math.min(files.width - 48, 420)
                    visible: files.count===0
                    spacing: 14
                    Text {
                        objectName: "files-empty"
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        color: tone.secondaryText
                        readonly property string typed: pane.browser ? pane.browser.filter.trim() : ""
                        text: !pane.browser ? "" : pane.browser.listingFailed ? pane.browser.error
                            : pane.browser.searching ? words.i18n("Searching…") : pane.browser.busy ? words.i18n("Loading…") : pane.browser.error ? ""
                            : typed.length && pane.browser.placeKind === "folder" ? words.i18n("Nothing here matches “%1”", typed)
                            : pane.browser.placeKind === "search" ? words.i18n("Nothing found") : pane.browser.placeKind === "recent" ? words.i18n("Nothing used recently") : words.i18n("No files here")
                    }
                    // Inside the grid a button's press is held by the grid, as
                    // a tile's tap is not, so the way back takes taps as a tile
                    // does.
                    Rectangle {
                        id: wayBack
                        objectName: "files-way-back"
                        readonly property string text: pane.browser && pane.browser.canBack ? words.i18n("Back") : words.i18n("Home")
                        function activate() { pane.browser.canBack ? pane.browser.back() : pane.browser.navigate(pane.browser.homePath) }
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: !!pane.browser && pane.browser.listingFailed
                        width: wayBackLabel.implicitWidth + 32; height: 30
                        radius: height / 2
                        color: wayBackTap.pressed ? tone.controlPressed : wayBackHover.hovered ? tone.controlHover : tone.control
                        Accessible.role: Accessible.Button
                        Accessible.name: text
                        Accessible.onPressAction: activate()
                        Text { id: wayBackLabel; anchors.centerIn: parent; text: wayBack.text; color: tone.text }
                        HoverHandler { id: wayBackHover; acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus }
                        TapHandler { id: wayBackTap; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: wayBack.activate() }
                    }
                }
            }
            // Over the grid's foot, not under it: it takes no room in the
            // column, so the grid keeps its whole height. Its words and Open
            // show only once something is chosen; with nothing chosen, a tap
            // or a double-click opens a file and the row would offer nothing.
            // The grid's size never changes as a file is chosen, so choosing
            // one in the bottom row never moves it from under the pointer or
            // takes the second click of a double-click, and the grid scrolls
            // far enough for its last row to clear the row.
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 0
                z: 2
                visible: !pane.compact && !pane.picking
                RowLayout {
                id: openRow
                objectName: "files-open-row"
                width: parent.width
                height: 42
                // On the grid's foot, the column's spacing above.
                y: -height - 12
                readonly property bool chosen: pane.selectedPath.length > 0 || (!!pane.selectedPaths && pane.selectedPaths.length > 0)
                Text { Layout.fillWidth: true; opacity: parent.chosen ? 1 : 0; Accessible.ignored: !parent.chosen; text: pane.selectedPaths && pane.selectedPaths.length>1 ? words.i18np("1 selected", "%1 selected", pane.selectedPaths.length) : pane.selectedPath.split("/").pop(); elide: Text.ElideMiddle; color: tone.secondaryText; font.pixelSize: 13 }
                PillAction {
                    objectName: "open-file"
                    opacity: parent.chosen ? 1 : 0
                    Accessible.ignored: !parent.chosen
                    text: pane.browser && pane.browser.opening ? words.i18n("Opening…") : words.i18n("Open")
                    enabled: parent.chosen && pane.selectedPath.length>0 && !pane.browser.busy && !pane.browser.opening
                    onClicked: pane.browser.openSelected()
                }
            }
            }
            // Choosing for an application: the types it takes and the file
            // picked, or the name to save as, then Cancel and Open or Save.
            RowLayout {
                id: pickRow
                objectName: "files-pick-row"
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                Layout.topMargin: 4
                visible: pane.picking
                spacing: 8
                readonly property var filters: pane.picking && pane.pick.filters ? pane.pick.filters : []
                readonly property int filter: pane.picking && pane.pick.filter !== undefined ? pane.pick.filter : -1
                PickButton {
                    id: typePill
                    objectName: "files-pick-type"
                    visible: !pane.saving && !pane.choosingFolder && pickRow.filters.length > 0
                    label: pickRow.filter >= 0 && pickRow.filter < pickRow.filters.length ? pickRow.filters[pickRow.filter].name : words.i18n("All files")
                    chevron: pickRow.filters.length > 1
                    enabled: pickRow.filters.length > 1
                    Accessible.role: Accessible.ButtonMenu
                    onActivated: typeMenu.openUnder(typePill)
                }
                Text {
                    objectName: "files-pick-name"
                    visible: !pane.saving
                    Layout.fillWidth: true
                    Layout.leftMargin: typePill.visible ? 6 : 0
                    text: pane.choosingFolder ? (pane.pickedFolder.length ? pane.pickedFolder.split("/").pop() || "/" : "")
                        : pane.pickedFiles.length > 1 ? words.i18np("1 chosen", "%1 chosen", pane.pickedFiles.length)
                        : pane.pickedFiles.length ? pane.pickedFiles[0].split("/").pop() : ""
                    elide: Text.ElideMiddle
                    color: tone.secondaryText
                    font.pixelSize: 14
                }
                Rectangle {
                    objectName: "files-pick-field"
                    visible: pane.saving
                    Layout.fillWidth: true
                    Layout.rightMargin: 2
                    Layout.preferredHeight: 40
                    radius: height / 2
                    color: tone.fieldFill
                    TextInput {
                        id: saveName
                        objectName: "files-pick-save-name"
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        // As the name is chosen up to its ending, the name is
                        // bright and the ending it keeps dim; no wash behind.
                        color: selectedText.length > 0 ? tone.secondaryText : tone.text
                        selectionColor: "transparent"
                        selectedTextColor: tone.text
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        selectByMouse: true
                        Accessible.role: Accessible.EditableText
                        Accessible.name: words.i18n("Name")
                        Keys.onReturnPressed: pane.acceptPick()
                        Keys.onEnterPressed: pane.acceptPick()
                    }
                }
                PickButton {
                    objectName: "files-pick-cancel"
                    label: words.i18n("Cancel")
                    onActivated: pane.pickCancelled()
                }
                PickButton {
                    objectName: "files-pick-accept"
                    label: pane.picking && pane.pick.accept ? pane.pick.accept
                        : pane.saving || (pane.picking && pane.pick.kind === "saveFiles") ? words.i18n("Save")
                        : pane.choosingFolder ? words.i18n("Choose") : words.i18n("Open")
                    main: true
                    enabled: pane.canAcceptPick
                    onActivated: pane.acceptPick()
                }
            }
        }
    }
    Connections {
        target: pane.browser
        ignoreUnknownSignals: true
        function onChanged() {
            pane.cancelFileDrag()
            if(pane.browser.busy)return
            Qt.callLater(function() {
                const reveal=pane.browser.revealPath
                const index=reveal.length ? pane.browser.entries.findIndex(e=>e.path===reveal) : -1
                if(index>=0) {
                    files.positionViewAtIndex(index,GridView.Contain); pane.browser.revealPath=""
                    if(pane.browser.revealProperties) { pane.browser.revealProperties=false; pane.showProperties(reveal) }
                    const then=pane.browser.revealAction || ""
                    if(then.length) {
                        pane.browser.revealAction=""
                        if(then==="open-with") pane.showOpenWith(reveal)
                        else if(then==="trash") trashConfirm.open()
                    }
                }
                else files.contentY=Math.min(pane.browser.scroll,Math.max(0,files.contentHeight-files.height))
            })
        }
        function onOperationChanged() { pane.syncOperations() }
        function onQuestionChanged() {
            if (pane.browser.question && pane.browser.question.name) {
                nameTakenSheet.answered = false
                sameForRest.checked = false
                if (!nameTakenSheet.opened) nameTakenSheet.open()
            } else if (nameTakenSheet.opened) {
                nameTakenSheet.answered = true
                nameTakenSheet.close()
            }
        }
        function onApplicationChoiceNeeded(path) { pane.showOpenWith(path) }
        function onRunQuestionNeeded(path) { runConfirm.path = path; runConfirm.open() }
        // A file opened while choosing for an application is the one
        // chosen; saving, its name is the name to save as.
        function onPickRequested(paths) {
            if (!pane.picking || pane.choosingFolder) return
            if (pane.saving) { pane.startName(paths[0].split("/").pop()); pane.acceptPick(); return }
            pane.picked(pane.pick.multiple ? paths : [paths[0]], pane.pick.filter === undefined ? -1 : pane.pick.filter)
        }
    }
    Rectangle {
        objectName: "files-drag-label"
        z: 100; visible: pane.draggingFiles || pane.incoming
        x: Math.max(0,Math.min(pane.width-width,pane.dragPosition.x+18))
        y: Math.max(0,Math.min(pane.height-height,pane.dragPosition.y-58))
        width: dragLabel.implicitWidth+28; height: 42; radius: pane.paperRadius
        color: tone.control; border.color: tone.outline
        readonly property int count: pane.incoming ? pane.incomingCount : pane.dragPaths.length
        readonly property string target: pane.incoming ? pane.incomingTarget : pane.dropFolder
        Text {
            id: dragLabel
            anchors.centerIn: parent; color: tone.text
            readonly property string place: pane.incoming ? "" : pane.dropPlace
            text: place === "add" ? words.i18n("Add to places")
                : place === "trash:/" ? words.i18np("Move 1 to Trash", "Move %1 to Trash", parent.count)
                : place.length ? words.i18np("Copy 1 to “%2”", "Copy %1 to “%2”", parent.count, pane.dropPlaceLabel)
                : parent.target.length ? words.i18np("Copy 1 to “%2”", "Copy %1 to “%2”", parent.count, parent.target.split("/").pop()) : words.i18np("Copy 1 · choose a folder", "Copy %1 · choose a folder", parent.count)
        }
    }
    Shortcut { sequence: "Ctrl+T"; enabled: pane.visible; onActivated: pane.browser.addTab() }
    Shortcut { sequences: ["Alt+Return", "Alt+Enter"]; enabled: pane.visible && pane.selectedPaths.length===1; onActivated: pane.showProperties(pane.selectedPaths[0]) }
    Shortcut { sequences: ["Ctrl++", "Ctrl+="]; enabled: pane.visible; onActivated: pane.resizeTiles(1) }
    Shortcut { sequence: "Ctrl+-"; enabled: pane.visible; onActivated: pane.resizeTiles(-1) }
    Shortcut { sequence: "Ctrl+0"; enabled: pane.visible; onActivated: pane.browser.tileSize=1 }
    Shortcut { sequence: "Ctrl+W"; enabled: pane.visible; onActivated: pane.browser.closeTab(pane.browser.currentTab) }
    Shortcut { sequence: "Ctrl+Tab"; enabled: pane.visible; onActivated: pane.browser.selectTab((pane.browser.currentTab+1)%pane.browser.tabs.length) }
    Shortcut { sequence: "Ctrl+L"; enabled: pane.visible; onActivated: pane.editPath() }
    Shortcut { sequence: "F5"; enabled: pane.visible; onActivated: pane.browser.refresh() }
    Shortcut { sequence: "Alt+Left"; enabled: pane.visible; onActivated: pane.browser.back() }
    Shortcut { sequence: "Alt+Right"; enabled: pane.visible; onActivated: pane.browser.forward() }
    Shortcut { sequence: "Alt+Up"; enabled: pane.visible; onActivated: { const crumbs=pane.browser.crumbs; if(crumbs.length>1)pane.browser.navigate(crumbs[crumbs.length-2].path) } }
}
