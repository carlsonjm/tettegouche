/* SPDX-License-Identifier: GPL-2.0-or-later */
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import org.kde.ki18n
import org.kde.kirigami as Kirigami
import "IslandRoom.js" as IslandRoom

// Ambient's band: what is going on now, one island for each kind of it,
// centred in the width the panel hands it or gathered against one end. The islands share the band by
// turns (IslandRoom.js), and what cannot keep even its first piece folds into
// a round bubble that counts what it holds. Music alone keeps its controls in
// the middle; beside a neighbour, each island reads what it is, then its
// words, then its buttons. The band shows through the islands, and where the
// band is black they take the same black, the suite's, so they melt into it.
// Opening an island is the applet's job; this surface only asks.
Item {
    id: surface
    // Its words come from the panel widget's catalog, the one Plasma gives
    // the widget, so they translate in the panel and in tests alike.
    KI18nContext {
        id: words
        translationDomain: "plasma_applet_co.goodinput.tettegouche"
    }

    AmbientColors {
        id: tone
        theme: surface.Kirigami.Theme
    }

    property var activities: []
    property var monotonicClock: () => 0
    property double clockNowUs: 0
    // The band is black: a card is up, or Plasma's panel is opaque.
    property bool opaque: false
    // An island is open in its own surface, so the closed ones step aside.
    property bool opened: false
    // A player picked inside the open island, kept while it lasts.
    property string chosenPlayer: ""
    // Where the group gathers in the width: centred, or against the start or
    // the end, nearest whatever the host sets beside it.
    property string align: "center"
    // Each island a faint pill, or its words and glyphs on the panel alone.
    // Where the panel is black the islands take its black either way.
    property bool outlined: true
    // The order of the Layouts and Show desktop doors, as a person set it in
    // Settings: their names joined by a comma. The quick note's own pieces,
    // its + and its notes' dots, always come after them.
    property string doorOrder: "layouts,desktop"
    readonly property bool desktopFirst: {
        const order = String(doorOrder).split(",").map(each => each.trim());
        const desktop = order.indexOf("desktop"), layouts = order.indexOf("layouts");
        return desktop >= 0 && (layouts < 0 || desktop < layouts);
    }
    // The room between islands a host sets, held to 4 to 32 px; 0 leaves
    // each look its own.
    property int spacing: 0

    // Plasma's animation speed, read through Kirigami's durations: 1 at the
    // default, smaller when faster, 0 for instant. The band's travel, pieces
    // shedding and returning and the open island, passes through ms(). An
    // island arriving or leaving keeps its own pace through own(), as a moment
    // meant to be seen; with animations set to instant it only fades.
    readonly property real motionFactor: Math.max(0, Kirigami.Units.longDuration / 200)
    readonly property bool reducedMotion: Kirigami.Units.longDuration <= 1
    function ms(base) { return motionFactor > 0 ? Math.max(1, Math.round(base * motionFactor)) : 1; }
    function own(base) { return reducedMotion ? 1 : base; }
    // An island pops up out of the panel's screen edge and sinks back into
    // it: from below on a panel at the bottom, from above at the top.
    property bool rises: true
    function sunk(pop) {
        return reducedMotion ? 0 : (rises ? 1 : -1) * (1 - pop) * pillHeight * 0.6;
    }

    signal invokeRequested(string activityId, int generation, string action, var value)
    signal openRequested(string kind)
    // The quick note's island asks Search's Notes for a page: "note", the
    // quick note's, or "note:" and a note's id, that note's.
    signal drawerRequested(string drawer)
    // The quick note opens as a card from the +, where the notes application
    // offers its quick note; elsewhere the + opens Search's Notes.
    property bool noteCard: false

    // A 44 px island in Shuffle's 64 px band; a shorter panel gets a shorter
    // one. Each control reaches the island's full height and, where the panel
    // allows, 44 px across.
    readonly property real pillHeight: Math.max(24, Math.min(44, height - 8))
    readonly property real reach: Math.max(pillHeight, Math.min(44, height))
    // Outlined, a pill's edge parts one island from the next. Without one,
    // only room does: three of Kirigami's large steps, the suite's 24 px
    // between sections, more than any room inside an island. The group keeps
    // the same room from whatever the host sets at the end it is gathered
    // against, such as the dock. A host's spacing replaces both.
    readonly property real gap: spacing !== 0 ? Math.max(4, Math.min(32, spacing))
        : outlined ? 8 : 3 * Kirigami.Units.largeSpacing
    readonly property real inset: outlined ? 6 : 0
    // Between two door islands, the quick note's and Layouts': one small step.
    readonly property real doorGap: outlined ? 4 : Kirigami.Units.smallSpacing
    // An action's disc keeps an island's size. Buttons standing together,
    // the note's +, its window notes' dot and Layouts' panels, each take the
    // disc and the dock's own step between icons, 8 px, so they read as one
    // row of actions; each still answers the band's full height.
    readonly property real actionDisc: Math.max(16, artSize - 4)
    readonly property real actionSlot: Math.min(reach, actionDisc + 8)
    readonly property real margin: outlined || align === "center" ? 0 : gap
    // Art, a ring or a mark sits as far from the pill's edge as its top.
    readonly property real lead: pillHeight - 12
    readonly property real artSize: Math.round(pillHeight * 0.68)
    // A picture: album art, or the icon of a waiting application or a drive.
    // In a pill it keeps to the pill. Without one it takes an application's
    // place in Shuffle's dock: the dock's icon square is five sevenths of the
    // band, and an application's artwork fills 42 of its 48. Art is a square
    // with softened corners, 0.15 of its side, so a cover reads as a cover
    // beside the icons' own shapes. Its words follow one large step away, the suite's room from an
    // icon to its label; a column of words brings 6 px of its own.
    readonly property int appSquare: Math.max(24, Math.round(height * 5 / 7))
    readonly property int pictureSize: outlined ? artSize
        : Math.min(pillHeight, Math.round(appSquare * 42 / 48))
    readonly property real pictureCorner: outlined ? (artSize > 26 ? 10 : 8) : Math.round(pictureSize * 0.15)
    readonly property real pictureLead: outlined ? lead : pictureSize + Kirigami.Units.largeSpacing - 6
    // Tall enough for a second line of words.
    readonly property bool tall: pillHeight >= 40
    readonly property int labelSize: tall ? 13 : 12

    readonly property var transfers: activities.filter(activity => activity.kind === "transfer")
    readonly property var players: activities.filter(activity => activity.kind === "media")
    readonly property var running: transfers.filter(activity => !ended(activity))
    readonly property var endings: transfers.filter(activity => ended(activity))
    readonly property var drives: activities.filter(activity => activity.kind === "drive")
    readonly property var firstTransfer: transfers.length > 0 ? transfers[0] : null

    // Arrival and playing order, kept across updates.
    property var arrivals: ({})
    property var startedPlaying: ({})
    property var lastStates: ({})
    property var bandArrivals: ({})
    // Where each island sits, remembered while one that left fades from it.
    property var places: ({})
    property int serial: 0
    // What the band shows, worked out from those orders: its islands, and the
    // kinds the open island moves between, music and transfers.
    property var bandKinds: []
    property var kinds: []
    property var player: null
    property var otherPlayers: []
    // The newest island has the room until urgency settles it.
    property string room: ""

    readonly property bool alone: bandKinds.length === 1 && bandKinds[0] === "media"
    readonly property var plan: IslandRoom.layout(bandKinds, room, Math.max(0, width - margin), measure, available, gap, pillHeight)
    readonly property var folded: plan.folded
    readonly property string bubbleKind: folded.length > 0 ? folded[0] : ""
    readonly property int bubbleCount: folded.reduce((count, kind) => count
        + (kind === "transfer" ? running.length : kind === "arrived" ? endings.length
            : kind === "drive" ? drives.length : kind === "screen" ? screens.length
            : kind === "waiting" ? waitings.length : kind === "core" ? cores.length : 1), 0)
    // The least the band needs: each island's first piece.
    readonly property int minimumUsefulWidth: {
        const least = IslandRoom.minimumWidth(bandKinds, measure, available, gap);
        return least > 0 ? least + margin : 0;
    }
    // The most the band uses: every island whole, as with room to spare.
    readonly property int naturalWidth: {
        const whole = IslandRoom.layout(bandKinds, room, 1000000, measure, available, gap, pillHeight).used;
        return whole > 0 ? Math.ceil(whole + margin) : 0;
    }
    // What the islands take as they stand, one coming or going by its share,
    // so a widget sized to its islands closes their room only once they leave.
    readonly property real occupiedWidth: {
        const total = lineUp("").total;
        return total > 0 ? total + margin : 0;
    }
    readonly property bool peeling: mediaIsland.peeling || transferIsland.peeling || arrivedIsland.peeling
        || driveIsland.peeling || screenIsland.peeling || waitingIsland.peeling || coreIsland.peeling
        || noteIsland.peeling || layoutsIsland.peeling || desktopIsland.peeling
    // Carried or flicked, an island leaves through the band's own edges and
    // never passes over what sits beside Ambient, the launcher's dot among them.
    clip: peeling

    onActivitiesChanged: track()
    onDesktopFirstChanged: track()
    onChosenPlayerChanged: choose()

    // A kind with no island of its own here, such as a shared screen, takes
    // no room: the layout finds no pieces for it.
    function bandKind(activity) {
        if (activity.kind !== "transfer") return activity.kind;
        return ended(activity) ? "arrived" : "transfer";
    }

    function track() {
        const arrivalsNext = {}, startedNext = {}, statesNext = {}, bandNext = {};
        let newest = "";
        for (const activity of activities) {
            const key = String(activity.id);
            arrivalsNext[key] = key in arrivals ? arrivals[key] : ++serial;
            const playing = activity.state === "playing";
            startedNext[key] = playing && lastStates[key] !== "playing" ? ++serial
                : key in startedPlaying ? startedPlaying[key] : 0;
            statesNext[key] = activity.state;
            const band = bandKind(activity);
            if (band in bandNext) continue;
            // The quick note's island stands first, before what comes and
            // goes, and never takes the room as the newest.
            if (band === "note") {
                bandNext[band] = 0;
                continue;
            }
            // Layouts' and Show desktop's islands stand next, doors as the
            // quick note's is, in the order set for them.
            if (band === "layouts") {
                bandNext[band] = desktopFirst ? 0.75 : 0.5;
                continue;
            }
            if (band === "desktop") {
                bandNext[band] = desktopFirst ? 0.5 : 0.75;
                continue;
            }
            if (band in bandArrivals) {
                bandNext[band] = bandArrivals[band];
                continue;
            }
            // What ended keeps its place beside the transfers it came from.
            bandNext[band] = band === "arrived" && "transfer" in bandArrivals
                ? bandArrivals.transfer + 0.5 : ++serial;
            if (!newest || bandNext[band] > bandNext[newest]) newest = band;
        }
        arrivals = arrivalsNext;
        startedPlaying = startedNext;
        lastStates = statesNext;
        bandArrivals = bandNext;
        const placesNext = Object.assign({}, places);
        for (const band in bandNext) placesNext[band] = bandNext[band];
        places = placesNext;
        const bandOrder = Object.keys(bandNext).sort((a, b) => bandNext[a] - bandNext[b]);
        if (JSON.stringify(bandOrder) !== JSON.stringify(bandKinds)) bandKinds = bandOrder;
        const openOrder = [];
        for (const band of bandOrder) {
            if (band !== "media" && band !== "transfer" && band !== "arrived") continue;
            const kind = band === "media" ? "media" : "transfer";
            if (openOrder.indexOf(kind) < 0) openOrder.push(kind);
        }
        if (JSON.stringify(openOrder) !== JSON.stringify(kinds)) kinds = openOrder;
        if (newest) {
            room = newest;
            roomSettles.restart();
        } else if (room && !(room in bandNext)) {
            room = "";
        }
        // An island set aside stays gone once its activity has left; one
        // whose activity is still here comes back.
        for (const island of [mediaIsland, transferIsland, arrivedIsland, driveIsland, screenIsland, waitingIsland, coreIsland,
                noteIsland, layoutsIsland, desktopIsland])
            if (island.kind in bandNext) island.leaving = false;
        choose();
    }

    Timer {
        id: roomSettles
        interval: 2400
        onTriggered: surface.room = ""
    }

    // The player that started playing last keeps its island, unless the
    // person picked another inside it.
    function choose() {
        // Read the activities themselves: a binding derived from them may not
        // have caught up yet while their change is still being handled.
        const current = activities.filter(activity => activity.kind === "media");
        let best = null;
        for (const candidate of current) {
            if (String(candidate.id) === chosenPlayer) { best = candidate; break; }
            if (!best) { best = candidate; continue; }
            const a = startedPlaying[String(candidate.id)] || 0;
            const b = startedPlaying[String(best.id)] || 0;
            if (a > b || (a === b && arrivals[String(candidate.id)] > arrivals[String(best.id)]))
                best = candidate;
        }
        player = best;
        otherPlayers = current.filter(candidate => !best || candidate.id !== best.id);
    }

    function capability(activity, name) {
        return Boolean(activity && activity.capabilities && activity.capabilities[name]);
    }
    // Core's facts carry the display they were answered on, so what they
    // open, such as the notifications, opens on this display alone.
    function invoke(activity, action, value) {
        if (activity)
            invokeRequested(String(activity.id), Number(activity.generation), action,
                value !== undefined ? value : activity.kind === "core" ? Screen.name : null);
    }
    function known(value) {
        return value !== undefined && value !== null;
    }
    function percentage(activity) {
        if (!activity || !known(activity.progress)) return "—";
        return Math.round(Math.max(0, Math.min(1, Number(activity.progress))) * 100) + "%";
    }
    function formatBytes(bytes) {
        if (!known(bytes)) return "";
        const value = Number(bytes);
        const amount = scale => Qt.locale().toString(value / scale, "f", 1);
        if (value >= 1000000000) return words.i18nc("gigabytes", "%1 GB", amount(1000000000));
        if (value >= 1000000) return words.i18nc("megabytes", "%1 MB", amount(1000000));
        if (value >= 1000) return words.i18nc("kilobytes", "%1 KB", amount(1000));
        return words.i18nc("bytes", "%1 B", Qt.locale().toString(value, "f", 0));
    }
    function transferBytes(activity) {
        if (!activity) return "";
        if (known(activity.processedBytes) && known(activity.totalBytes))
            return words.i18nc("bytes done of all", "%1 of %2", formatBytes(activity.processedBytes), formatBytes(activity.totalBytes));
        // A file still arriving with no total says what is there so far.
        if (known(activity.observedSizeBytes) && activity.evidence === "filesystem" && !ended(activity))
            return words.i18nc("bytes written so far", "%1 so far", formatBytes(activity.observedSizeBytes));
        if (known(activity.observedSizeBytes))
            return words.i18n("File size %1", formatBytes(activity.observedSizeBytes));
        return "";
    }
    // A transfer that has ended and waits out its minute says how it ended.
    function ended(activity) {
        return !!activity && (activity.state === "finished" || activity.state === "failed");
    }
    function transferTitle(activity) {
        return activity ? activity.title || activity.source || words.i18n("Transfer") : "";
    }
    function mediaPositionUs(activity) {
        if (!activity) return 0;
        let position = Number(activity.positionUs || 0);
        if (activity.state === "playing" && activity.sampledAtMonotonicUs !== undefined) {
            const elapsed = Math.max(0, clockNowUs - Number(activity.sampledAtMonotonicUs));
            position += elapsed * Number(activity.rate === undefined ? 1 : activity.rate);
        }
        if (activity.durationUs !== undefined)
            position = Math.min(position, Number(activity.durationUs));
        return Math.max(0, position);
    }
    function formatTime(us) {
        const seconds = Math.floor(Number(us) / 1000000);
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
    }

    readonly property bool hasPlayingClock: players.some(activity =>
        activity.state === "playing" && activity.positionUs !== undefined)
    Timer {
        interval: 1000
        repeat: true
        running: surface.visible && surface.hasPlayingClock
        triggeredOnStart: true
        onTriggered: surface.clockNowUs = Number(surface.monotonicClock())
    }

    // ---------------------------------------------------------------- words

    readonly property bool canToggle: capability(player, player && player.state === "playing" ? "pause" : "play")
    readonly property string mediaTitle: player ? player.title || player.source || words.i18n("Media") : ""
    readonly property string mediaArtist: player && player.artist ? player.artist : ""
    readonly property string mediaTime: player && player.positionUs !== undefined
        ? formatTime(mediaPositionUs(player)) : ""
    readonly property string mediaDuration: player && player.durationUs !== undefined
        ? formatTime(player.durationUs) : ""
    // The clock's width follows its digits' count, not each second.
    readonly property string mediaTimeShape: mediaTime.replace(/[0-9]/g, "0")

    readonly property var transferShown: running.length === 1 ? running[0] : null
    readonly property string transferName: running.length > 1
        ? words.i18np("1 transfer", "%1 transfers", running.length) : transferTitle(transferShown)
    readonly property string transferBytesText: transferBytes(transferShown)
    readonly property string transferSource: transferShown && transferShown.source
        && transferShown.source !== transferName ? transferShown.source : ""
    function transferLine(bytes, source) {
        return [bytes ? transferBytesText : "", source ? transferSource : ""]
            .filter(text => text.length > 0).join(" · ");
    }

    readonly property var endingShown: endings.length === 1 ? endings[0] : null
    readonly property bool endingFailed: endings.some(activity => activity.state === "failed")
    readonly property string endingName: endings.length > 1
        ? (endingFailed ? words.i18np("1 transfer ended", "%1 transfers ended", endings.length) : words.i18np("1 file arrived", "%1 files arrived", endings.length))
        : transferTitle(endingShown)
    readonly property string endingWords: endingShown ? endingShown.description || "" : ""

    // Drives open one at a time, the newest first.
    readonly property var driveShown: drives.length > 0 ? drives[drives.length - 1] : null
    readonly property string driveName: driveShown ? driveShown.title || words.i18n("Drive") : ""
    readonly property string driveSize: driveShown && known(driveShown.sizeBytes) && driveShown.sizeBytes > 0
        ? formatBytes(driveShown.sizeBytes) : ""
    // A drive with nothing on it offers Format, which opens where it can be.
    readonly property bool driveBlank: !!(driveShown && driveShown.unformatted)
    readonly property string openLabel: driveBlank ? words.i18n("Format") : words.i18n("Open")

    // The screen being shared or recorded: who receives it, and Stop.
    readonly property var screens: activities.filter(activity => activity.kind === "screen")
    readonly property var screenShown: screens.length > 0 ? screens[screens.length - 1] : null
    readonly property string screenWho: screenShown ? screenShown.title || words.i18n("Sharing your screen") : ""
    readonly property string stopLabel: words.i18n("Stop")
    // Notifications are quiet while it lasts, as Plasma keeps them during a
    // share when its setting for that is on.
    readonly property bool screenQuiet: screenShown !== null && screenShown.quiet === true
    readonly property string quietLabel: words.i18n("Notifications quiet")
    readonly property real dotWidth: 28

    // An application waiting on the person: its icon, its name, and its
    // dialog's question where that can be read. The newest shows.
    readonly property var waitings: activities.filter(activity => activity.kind === "waiting")
    readonly property var waitingShown: waitings.length > 0 ? waitings[waitings.length - 1] : null
    readonly property string waitingName: waitingShown ? waitingShown.title || words.i18n("An application") : ""
    readonly property string waitingQuestion: waitingShown && waitingShown.question ? waitingShown.question : ""
    // The line under its name: its dialog's question, or with none to read,
    // that it waits, so the island never reads as a second copy of the
    // application's icon.
    readonly property string waitingLine: waitingQuestion || (waitingShown ? words.i18n("Waiting for you") : "")
    readonly property string waitingIcon: waitingShown && waitingShown.icon ? waitingShown.icon : "application-x-executable"

    // A fact from Split Rock's Core that wants attention, such as the drive
    // filling up: its icon, what it is and how it stands, and what can be
    // done. The newest shows; a tap opens the card that does it.
    readonly property var cores: activities.filter(activity => activity.kind === "core")
    readonly property var coreShown: cores.length > 0 ? cores[cores.length - 1] : null
    // After a saved layout opened without some of its apps, the island says
    // once which didn't open; a tap opens Layouts.
    readonly property var coreMissed: coreShown && coreShown.missed ? coreShown.missed : []
    readonly property string coreName: coreMissed.length > 0 ? didntOpen(coreMissed)
        : coreShown ? (coreShown.line ? words.i18n("%1 · %2", coreShown.title, coreShown.line) : coreShown.title || "") : ""
    readonly property string coreDetail: coreMissed.length > 0
        ? (coreShown.layout ? words.i18nc("@info the rest of a saved layout's apps", "The rest of %1 is in place", coreShown.layout)
            : words.i18nc("@info the rest of a saved layout's apps", "The rest is in place"))
        : coreShown ? [coreShown.detail, coreShown.actionText].filter(part => part).join(" · ") : ""
    readonly property string coreIcon: coreShown && coreShown.icon ? coreShown.icon : "dialog-information"
    // A Windows program's fact can be told never to come back.
    readonly property string neverLabel: words.i18n("Don't tell me again")
    // A fact that asks a question, such as bringing back the last sign-in's
    // apps, opens as a card with its answers rather than acting on a tap:
    // its tap's words, the choices Core lists, and Not now in Core's own
    // words where it gives them.
    readonly property bool coreAsks: coreShown !== null && Boolean(coreShown.asks)
    function didntOpen(names) {
        if (names.length === 1)
            return words.i18nc("@info an app a saved layout opens", "%1 didn't open", names[0]);
        if (names.length === 2)
            return words.i18nc("@info two apps a saved layout opens", "%1 and %2 didn't open", names[0], names[1]);
        return words.i18ncp("@info apps a saved layout opens", "%2 and %1 more didn't open",
            "%2 and %1 more didn't open", names.length - 1, names[0]);
    }
    readonly property var coreChoices: coreShown && coreShown.choices ? coreShown.choices : []
    readonly property string coreNotNow: coreShown && coreShown.dismissText ? coreShown.dismissText
        : words.i18n("Not now")

    // The quick note's island, there while Gooseberry is installed: a dot
    // with a plus that starts a quick note or resumes it, and beside it the
    // note pinned in Gooseberry, a bead of its colour and its first words.
    readonly property var notes: activities.filter(activity => activity.kind === "note")
    readonly property var noteShown: notes.length > 0 ? notes[0] : null
    readonly property var pinnedNote: noteShown && noteShown.noteId ? noteShown : null
    readonly property string pinnedTitle: pinnedNote ? pinnedNote.title || words.i18n("Pinned note") : ""
    readonly property color pinnedColour: pinnedNote && pinnedNote.colourHex ? pinnedNote.colourHex : tone.wash(0.5)
    readonly property real beadSize: 10
    // The notes stuck to the window in use, while it has any: Gooseberry's
    // dot in the top note's colour with their count, ringed while they are
    // up over the window. A tap brings them up, or puts them away.
    readonly property int windowNotes: noteShown && noteShown.windowCount ? noteShown.windowCount : 0
    readonly property color windowNotesColour: windowNotes > 0 && noteShown.windowColourHex
        ? noteShown.windowColourHex : "#F2D98A"
    readonly property bool windowNotesUp: windowNotes > 0 && noteShown.windowShown === true
    function toggleWindowNotes() {
        if (windowNotes > 0) invoke(noteShown, "windowNotes");
    }

    // The Layouts island, there while a saved layout can be opened on the
    // displays connected now: a disc with the layouts' mark that opens
    // Layouts in place, where each saved layout is one tap.
    readonly property var layoutsDoors: activities.filter(activity => activity.kind === "layouts")
    readonly property var layoutsDoor: layoutsDoors.length > 0 ? layoutsDoors[0] : null

    // The Show desktop island, there while KWin answers: a disc that sets
    // every window aside so the desktop shows, lit while it does, and a
    // second tap brings the windows back. It stands with the doors, after
    // them, so what comes and goes never moves it.
    readonly property var desktopRows: activities.filter(activity => activity.kind === "desktop")
    readonly property var desktopDoor: desktopRows.length > 0 ? desktopRows[0] : null
    readonly property bool desktopShowing: desktopDoor !== null && desktopDoor.state === "showing"
    // Beside the quick note's island its disc is one of that island's
    // buttons, after the +; alone, it is an island of its own.
    function toggleDesktop() {
        if (desktopDoor) invoke(desktopDoor, "toggle");
    }

    FontMetrics { id: strongMetrics; font.pixelSize: surface.labelSize; font.weight: Font.DemiBold }
    FontMetrics { id: plainMetrics; font.pixelSize: surface.labelSize }
    FontMetrics { id: smallMetrics; font.pixelSize: 11 }
    FontMetrics { id: neverMetrics; font.pixelSize: 13; font.weight: Font.Medium }

    // ---------------------------------------------------------------- sizes

    function textWidth(metrics, text) {
        return text ? Math.ceil(metrics.advanceWidth(text)) : 0;
    }
    // One or two lines of words, as wide as the wider, with room either side.
    function column(top, bottom, most) {
        const widest = Math.max(top, bottom);
        return widest > 0 ? 12 + Math.min(most, widest) : 0;
    }
    function mediaWords(title) {
        return title ? column(textWidth(strongMetrics, mediaTitle),
            available("media", "artist") ? textWidth(smallMetrics, mediaArtist) : 0, 80) : 0;
    }
    function mediaClock(time, duration) {
        return column(time ? textWidth(plainMetrics, mediaTimeShape) + 2 : 0,
            duration ? textWidth(smallMetrics, mediaDuration.replace(/[0-9]/g, "0")) + 2 : 0, 60);
    }
    function transferWords(name, bytes, source) {
        return column(name ? textWidth(strongMetrics, transferName) : 0,
            textWidth(smallMetrics, transferLine(bytes, source)), 150);
    }
    function endingWordsWidth(name, words) {
        return column(name ? textWidth(strongMetrics, endingName) : 0,
            words ? textWidth(smallMetrics, endingWords) : 0, 150);
    }
    function driveWords(name, size) {
        return column(name ? textWidth(strongMetrics, driveName) : 0,
            size ? textWidth(smallMetrics, driveSize) : 0, 150);
    }
    // A pill as wide as its word, within a finger's reach.
    function pillWidth(label) {
        return Math.max(reach, textWidth(strongMetrics, label) + 36);
    }
    function openWidth() {
        return pillWidth(openLabel);
    }
    function waitingWords(name, question) {
        return column(name ? textWidth(strongMetrics, waitingName) : 0,
            question ? textWidth(smallMetrics, waitingLine) : 0, 180);
    }
    function coreWords(name, detail) {
        // Room for "Focus · While you were sharing" whole.
        return column(name ? textWidth(strongMetrics, coreName) : 0,
            detail ? textWidth(smallMetrics, coreDetail) : 0, 220);
    }
    // "Don't tell me again": 12 after the words, then the pill, its words with
    // 14 either side.
    function neverWidth() {
        return 12 + textWidth(neverMetrics, neverLabel) + 28;
    }
    // The pinned note: its bead, then its first words, one line within a
    // finger's reach.
    function pinnedWidth() {
        return Math.max(reach, 6 + beadSize + 6 + Math.min(150, textWidth(plainMetrics, pinnedTitle)) + 6);
    }
    // Who receives the screen, on one line.
    function screenWords(who) {
        return who ? 12 + Math.min(240, textWidth(plainMetrics, screenWho)) : 0;
    }
    // The struck-through bell and its words.
    function quietWidth() {
        return 12 + quietGlyph + 5 + textWidth(plainMetrics, quietLabel);
    }
    readonly property int quietGlyph: 15
    function skipWidth() {
        return reach * ((capability(player, "previous") ? 1 : 0) + (capability(player, "next") ? 1 : 0));
    }
    // Music alone: its controls in the middle, art and title on one side and
    // time and player on the other, the sides alike so the controls stay put.
    // With nothing yet on one side, it keeps no empty half.
    function mediaStart(items) {
        return (items.indexOf("art") >= 0 ? pictureLead : 0) + mediaWords(items.indexOf("title") >= 0);
    }
    function mediaEnd(items) {
        return mediaClock(items.indexOf("time") >= 0, items.indexOf("duration") >= 0)
            + (items.indexOf("player") >= 0 ? lead : 0);
    }
    function balanced(items) {
        return alone && mediaStart(items) > 0 && mediaEnd(items) > 0;
    }
    function mediaSides(items) {
        const start = mediaStart(items), end = mediaEnd(items);
        return balanced(items) ? 2 * Math.max(start, end) : start + end;
    }

    // An island's whole width showing `items`.
    function measure(kind, items) {
        const has = piece => items.indexOf(piece) >= 0;
        if (kind === "media") {
            const middle = (has("toggle") ? reach : 0) + (has("skip") ? skipWidth() : 0);
            return 2 * inset + middle + mediaSides(items);
        }
        if (kind === "transfer")
            return 2 * inset + (has("ring") ? lead : 0) + (has("cancel") ? reach : 0)
                + transferWords(has("name"), has("bytes"), has("source"));
        if (kind === "arrived")
            return 2 * inset + (has("mark") ? lead : 0) + (has("show") ? reach : 0)
                + endingWordsWidth(has("name"), has("words"));
        if (kind === "drive")
            return 2 * inset + (has("icon") ? pictureLead : 0) + (has("open") ? openWidth() : 0)
                + driveWords(has("name"), has("size"));
        if (kind === "screen")
            return 2 * inset + (has("dot") ? dotWidth : 0) + screenWords(has("who"))
                + (has("quiet") ? quietWidth() : 0) + (has("stop") ? pillWidth(stopLabel) : 0);
        if (kind === "waiting")
            return 2 * inset + (has("icon") ? pictureLead : 0) + waitingWords(has("name"), has("question"));
        if (kind === "core")
            return 2 * inset + (has("icon") ? lead : 0) + coreWords(has("name"), has("detail"))
                + (has("never") ? neverWidth() : 0);
        if (kind === "note")
            return 2 * inset + (has("dot") ? (has("door") || has("desktop") || has("window") ? actionSlot : reach) : 0)
                + (has("door") ? actionSlot : 0) + (has("desktop") ? actionSlot : 0) + (has("window") ? actionSlot : 0)
                + (has("pinned") ? pinnedWidth() : 0);
        if (kind === "layouts")
            return 2 * inset + (has("disc") ? reach : 0);
        if (kind === "desktop")
            return 2 * inset + (has("disc") ? reach : 0);
        return 0;
    }

    // What each island could show now.
    function available(kind, piece) {
        switch (kind + "." + piece) {
        case "media.toggle": return canToggle;
        case "media.title": case "media.art": case "media.player": return player !== null;
        case "media.skip": return capability(player, "previous") || capability(player, "next");
        case "media.artist": return tall && mediaArtist !== "";
        case "media.time": return player !== null && player.positionUs !== undefined;
        case "media.duration": return tall && player !== null && player.durationUs !== undefined;
        case "transfer.ring": case "transfer.name": return running.length > 0;
        case "transfer.percent": return transferShown !== null && known(transferShown.progress);
        case "transfer.bytes": return tall && transferBytesText !== "";
        case "transfer.source": return tall && transferSource !== "";
        case "transfer.cancel": return capability(transferShown, "cancel");
        case "arrived.mark": case "arrived.name": return endings.length > 0;
        case "arrived.show": return endingShown !== null && endingShown.state === "finished"
            && capability(endingShown, "showInFiles");
        case "arrived.words": return tall && endingWords !== "";
        case "drive.icon": case "drive.name": return driveShown !== null;
        case "drive.size": return tall && driveSize !== "";
        case "drive.open": return capability(driveShown, "open");
        case "screen.dot": return screenShown !== null;
        case "screen.who": return screenWho !== "";
        case "screen.stop": return capability(screenShown, "stop");
        case "screen.quiet": return screenQuiet;
        case "waiting.icon": case "waiting.name": return waitingShown !== null;
        case "waiting.question": return tall && waitingLine !== "";
        case "core.icon": case "core.name": return coreShown !== null;
        case "core.detail": return tall && coreDetail !== "";
        case "core.never": return capability(coreShown, "never");
        case "note.dot": return noteShown !== null;
        case "note.door": return noteShown !== null && layoutsDoor !== null;
        case "note.pinned": return pinnedNote !== null;
        case "note.window": return windowNotes > 0;
        case "layouts.disc": return layoutsDoor !== null && noteShown === null;
        case "note.desktop": return noteShown !== null && desktopDoor !== null;
        case "desktop.disc": return desktopDoor !== null && noteShown === null;
        }
        return false;
    }

    // ---------------------------------------------------------------- places

    readonly property real islandY: Math.round((height - pillHeight) / 2)

    function islandOf(kind) {
        return kind === "media" ? mediaIsland : kind === "transfer" ? transferIsland
            : kind === "arrived" ? arrivedIsland : kind === "drive" ? driveIsland
            : kind === "screen" ? screenIsland : kind === "waiting" ? waitingIsland
            : kind === "core" ? coreIsland : kind === "note" ? noteIsland
            : kind === "layouts" ? layoutsIsland : kind === "desktop" ? desktopIsland : null;
    }
    // Islands sit in the order they arrived, the fold last; each takes its
    // share as it comes and goes, so its neighbours move over as it does.
    // Where `kind` starts in the group, and the group's whole length.
    function lineUp(kind) {
        const order = Object.keys(places).sort((a, b) => places[a] - places[b])
            .map(islandOf).filter(island => island !== null);
        let total = 0, at = 0, before = 0, last = "";
        for (const island of order) {
            const share = Math.min(1, island.presence);
            // Doors stand together, as one row of actions: the names after
            // their buttons follow each other a small step apart.
            const door = k => k === "note" || k === "layouts" || k === "desktop";
            const doors = door(last) && door(island.kind);
            const space = (doors ? doorGap : gap) * Math.min(before, share);
            if (island.kind === kind) at = total + space;
            total += space + island.width;
            before = Math.max(before, share);
            if (share > 0) last = island.kind;
        }
        const space = gap * Math.min(before, bubble.presence);
        if (kind === "fold") at = total + space;
        total += space + bubble.slotWidth;
        return { at: at, total: total };
    }
    // The group centred, or against the end the host asks for.
    function slotX(kind) {
        const line = lineUp(kind);
        const start = align === "start" ? margin : align === "end" ? width - margin - line.total
            : (width - line.total) / 2;
        return Math.round(start) + line.at;
    }

    // The open island shows music, or every transfer, the ended ones included.
    function openKind(kind) {
        return kind === "media" ? "media" : "transfer";
    }
    // A drive's island is one tap: Files opens the drive, mounting it first.
    // A shared screen's island only tells, and stops: a tap opens nothing.
    // A waiting application's island brings the application forward, and its
    // dialog with it. Core's island opens the card that does what it suggests,
    // or, for a fact that asks, opens in place with its answers; what a saved
    // layout left out, told once, opens Layouts in place.
    // The quick note's + opens the notes application's own quick note, the
    // large card ready to type that stays up beside the work, or Search's
    // Notes where the application cannot take it; Layouts' island opens
    // Layouts in place. Show desktop's island opens nothing: it shows the
    // desktop, or brings the windows back.
    function open(kind) {
        if (kind === "desktop") toggleDesktop();
        else if (kind === "note") drawerRequested("note");
        else if (kind === "layouts") openRequested("layouts");
        else if (kind === "drive") invoke(driveShown, "open");
        else if (kind === "waiting") invoke(waitingShown, "raise");
        else if (kind === "core" && coreAsks) openRequested("core");
        else if (kind === "core" && coreMissed.length > 0) { invoke(coreShown, "open"); openRequested("layouts"); }
        else if (kind === "core") invoke(coreShown, "open");
        else if (kind !== "screen") openRequested(openKind(kind));
    }
    // The pinned note, on its own page in Search's Notes.
    function openPinned() {
        if (pinnedNote) drawerRequested("note:" + pinnedNote.noteId);
    }
    // Where the open island grows from.
    function islandFor(kind) {
        // Layouts grows from its own island where the band shows it; it and
        // Quick actions, asked for from Search, otherwise grow from the
        // band's end.
        if (kind === "note" && noteIsland.present) return notePlus;
        const candidates = kind === "media" ? [mediaIsland] : kind === "core" ? [coreIsland]
            : kind === "layouts" ? [layoutsIsland] : kind === "quickActions" ? []
            : [transferIsland, arrivedIsland];
        // Beside the quick note's, Layouts' disc is a button of that island.
        if (kind === "layouts" && noteIsland.present && noteIsland.has("door")) return layoutsDoorButton;
        for (const island of candidates)
            if (island.present) return island.shape;
        return bubble;
    }
    function spoken(kind) {
        if (kind === "media") return words.i18n("Media %1, open", mediaTitle);
        if (kind === "transfer") return words.i18np("1 transfer, open", "%1 transfers, open", running.length);
        if (kind === "screen") return screenQuiet ? words.i18n("%1, notifications quiet", screenWho) : screenWho;
        if (kind === "waiting") return waitingQuestion
            ? words.i18n("%1 is waiting: %2, show it", waitingName, waitingQuestion)
            : words.i18n("%1 is waiting, show it", waitingName);
        if (kind === "drive") return driveBlank ? words.i18n("%1, not formatted, format", driveName)
            : words.i18n("%1, open in Files", driveName);
        if (kind === "note") return words.i18n("New quick note");
        if (kind === "layouts") return words.i18n("Layouts, open");
        if (kind === "desktop") return desktopShowing ? words.i18n("Bring the windows back") : words.i18n("Show desktop");
        if (kind === "core") return coreShown && coreShown.actionText
            ? words.i18n("%1, %2", coreName, coreShown.actionText) : coreName;
        return words.i18n("%1, open", endingName);
    }
    // What an island shows goes aside: the player it shows, or all it holds.
    // The quick note's island stays.
    function setAside(kind) {
        if (kind === "note" || kind === "layouts" || kind === "desktop") return;
        if (kind === "media") invoke(player, "setAside");
        else for (const activity of kind === "transfer" ? running : kind === "drive" ? drives
                : kind === "screen" ? screens : kind === "waiting" ? waitings
                : kind === "core" ? cores : endings)
            invoke(activity, "setAside");
    }

    // ---------------------------------------------------------------- pieces

    // The settled feel: no overshoot, as the mock-up showed it.
    component SettledAnimation: NumberAnimation {
        duration: surface.ms(340)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.22, 0.08, 0.26, 0.92, 1, 1]
    }

    // How an island or the fold comes and goes. Arriving, its room opens and
    // it pops up into it out of the panel's edge, a touch past its place and
    // back; leaving, it sinks back where it stands and its room then closes, so its
    // neighbours move over only once it has gone. Swiped away, it has already
    // faded, and only its room closes.
    component Presence: Item {
        id: presence
        property bool wanted: false
        // Its share of the band, which moves its neighbours.
        property real slot: 0
        // The island itself, 0 to 1, past 1 for a moment as it pops up.
        property real pop: 0
        // Already faded, swiped away: it leaves without popping down.
        property bool faded: false
        signal coming()
        signal gone()
        visible: false
        onWantedChanged: wanted ? arrive() : depart()
        Component.onCompleted: if (wanted) arrive()
        function arrive() {
            leaving.stop();
            faded = false;
            coming();
            arriving.start();
        }
        function depart() {
            arriving.stop();
            leaving.start();
        }
        ParallelAnimation {
            id: arriving
            SettledAnimation { target: presence; property: "slot"; to: 1; duration: surface.own(300) }
            SequentialAnimation {
                PauseAnimation { duration: surface.own(70) }
                NumberAnimation {
                    target: presence
                    property: "pop"
                    to: 1
                    duration: surface.reducedMotion ? 120 : 320
                    easing.type: surface.reducedMotion ? Easing.Linear : Easing.OutBack
                    easing.overshoot: 1.6
                }
            }
        }
        SequentialAnimation {
            id: leaving
            NumberAnimation {
                target: presence
                property: "pop"
                to: 0
                duration: presence.faded ? 1 : surface.reducedMotion ? 90 : 160
                easing.type: surface.reducedMotion ? Easing.Linear : Easing.InBack
                easing.overshoot: 1.2
            }
            SettledAnimation { target: presence; property: "slot"; to: 0; duration: surface.own(240) }
            ScriptAction { script: { presence.faded = false; presence.gone(); } }
        }
    }

    // One island. A sideways drag, by finger or mouse, anywhere on it, its
    // controls included, carries it: it sheds its details as a narrower band
    // would, down to its least, then slides on with the finger and fades. Its
    // neighbours hold their places until it has gone aside.
    component BandIsland: Item {
        id: island
        required property string kind
        // A tap opens it; one that only tells takes no tap.
        property bool opens: true
        // A steady island stays where it is: a drag does not carry it, and
        // it is never set aside.
        property bool steady: false
        default property alias pieces: row.data
        readonly property var planned: surface.plan.shown[kind] || []
        readonly property bool present: surface.plan.shown[kind] !== undefined
        // Set aside, it stays gone while its activity leaves.
        property bool leaving: false
        readonly property real presence: comes.slot
        readonly property real pop: comes.pop
        // Swiped away, it fades where the finger left it.
        property real fade: 1
        Presence {
            id: comes
            wanted: island.present && !island.leaving
            onComing: island.fade = 1
            onGone: {
                island.leaving = false;
                island.fade = 1;
            }
        }

        property real peel: 0
        // Its width at rest, held while it is carried.
        property real restWidth: 0
        onPeelingChanged: if (!peeling) restWidth = pill.width
        property real peelVelocity: 0
        property real peelSampleX: 0
        property double peelSampleAt: 0
        readonly property bool peeling: carry.active || peelBack.running || peelAway.running
        readonly property real least: planned.length > 0 ? surface.measure(kind, planned.slice(0, 1)) : 0
        readonly property real peelAll: Math.max(48, restWidth - least)
        readonly property var items: peeling && peel !== 0
            ? IslandRoom.trim(kind, planned, restWidth - Math.abs(peel), surface.measure) : planned
        readonly property Item shape: pill
        function has(piece) { return items.indexOf(piece) >= 0; }

        x: surface.slotX(kind)
        y: surface.islandY
        width: peeling ? restWidth : pill.width * presence
        height: surface.pillHeight

        // Let go: peeled to its least, or flicked the way it was carried, it
        // goes aside; otherwise it comes back whole.
        function release() {
            const flicked = Math.abs(peelVelocity) > 0.6 && Math.sign(peelVelocity) === Math.sign(peel);
            if (peel !== 0 && (Math.abs(peel) >= peelAll || flicked)) {
                peelAway.start();
            } else {
                peelBack.start();
            }
        }
        SettledAnimation { id: peelBack; target: island; property: "peel"; to: 0; duration: surface.ms(240) }
        // Let go to go aside, it simply fades, then its room closes.
        NumberAnimation {
            id: peelAway
            target: island
            property: "fade"
            to: 0
            duration: surface.own(200)
            easing.type: Easing.OutCubic
            onFinished: {
                comes.faded = true;
                island.leaving = true;
                surface.setAside(island.kind);
                island.peel = 0;
            }
        }

        Rectangle {
            id: pill
            objectName: "ambient-band-" + island.kind
            property real lift: pillArea.pressed ? 1.03 : 1
            Behavior on lift { NumberAnimation { duration: surface.ms(120) } }
            x: (island.width - width) / 2 + island.peel
            width: row.width + 2 * surface.inset
            onWidthChanged: if (!island.peeling) island.restWidth = width
            height: surface.pillHeight
            radius: height / 2
            color: surface.opaque ? tone.surface : surface.outlined ? tone.wash(0.07) : "transparent"
            border.width: surface.outlined ? 1 : 0
            border.color: tone.wash(0.10)
            opacity: Math.min(1, Math.max(0, island.pop) * 2) * island.fade
                * (1 - Math.max(0, Math.min(1, (Math.abs(island.peel) - island.peelAll) / 80)))
            visible: opacity > 0 && !surface.opened
            scale: (surface.reducedMotion ? 1 : 0.8 + 0.2 * Math.max(0, island.pop)) * lift
            transform: Translate { y: surface.sunk(island.pop) }
            activeFocusOnTab: visible
            Accessible.role: island.opens ? Accessible.Button : Accessible.StaticText
            Accessible.name: surface.spoken(island.kind)
            Accessible.onPressAction: surface.open(island.kind)
            Keys.onReturnPressed: surface.open(island.kind)
            Keys.onEnterPressed: surface.open(island.kind)
            Keys.onSpacePressed: surface.open(island.kind)
            Keys.onDeletePressed: if (!island.steady) surface.setAside(island.kind)
            Behavior on color { ColorAnimation { duration: surface.ms(200) } }

            // A tap away from the controls opens the island.
            MouseArea {
                id: pillArea
                anchors.fill: parent
                enabled: island.opens
                onClicked: surface.open(island.kind)
            }
            // Once it moves, the drag is the island's, not a press.
            DragHandler {
                id: carry
                target: null
                yAxis.enabled: false
                enabled: !island.steady && !surface.opened && !peelAway.running
                onActiveChanged: {
                    if (active) {
                        peelBack.stop();
                        island.peelVelocity = 0;
                        island.peelSampleX = 0;
                        island.peelSampleAt = Date.now();
                    } else {
                        island.release();
                    }
                }
                onActiveTranslationChanged: {
                    if (!active) return;
                    const now = Date.now();
                    const dt = Math.max(1, now - island.peelSampleAt);
                    const dx = activeTranslation.x - island.peelSampleX;
                    // Smoothed, so the last few moves decide a flick.
                    island.peelVelocity = 0.6 * (dx / dt) + 0.4 * island.peelVelocity;
                    island.peelSampleX = activeTranslation.x;
                    island.peelSampleAt = now;
                    island.peel = activeTranslation.x;
                }
            }
            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                radius: height / 2
                color: "transparent"
                border.width: 1
                border.color: tone.text
                opacity: 0.5
                visible: pill.activeFocus
            }
            Row {
                id: row
                x: surface.inset
                height: surface.pillHeight
            }
        }
    }

    // A piece of an island: it takes its share of the band as it comes and
    // goes, and while its island is carried it goes at once.
    component Piece: Item {
        id: piece
        required property BandIsland island
        property string name: ""
        property bool shows: name === "" || island.has(name)
        property bool when: true
        property real size: 0
        readonly property bool showing: when && shows && size > 0
        // Room for words, less the space either side.
        readonly property real inner: Math.max(0, size - 12)
        width: showing ? size : 0
        height: surface.pillHeight
        visible: width > 0.5
        clip: width < size - 0.5
        opacity: showing ? 1 : 0
        Behavior on width { enabled: !piece.island.peeling; SettledAnimation {} }
        Behavior on opacity { enabled: !piece.island.peeling; NumberAnimation { duration: surface.ms(200) } }
    }

    // A control: the glyph rises under a finger or a press.
    component IslandButton: Item {
        id: button
        property string glyph
        property real size: 20
        property string label
        signal activated()
        anchors.centerIn: parent
        width: surface.reach
        height: surface.reach
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: activated()
        Keys.onReturnPressed: activated()
        Keys.onEnterPressed: activated()
        Keys.onSpacePressed: activated()
        SuiteIcon {
            anchors.centerIn: parent
            width: button.size
            height: button.size
            glyph: button.glyph
            scale: buttonArea.pressed ? 1.2 : 1
            Behavior on scale { NumberAnimation { duration: surface.ms(90) } }
        }
        Rectangle {
            anchors.centerIn: parent
            width: button.size + 12
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: tone.text
            opacity: 0.6
            visible: button.activeFocus
        }
        MouseArea {
            id: buttonArea
            anchors.fill: parent
            onClicked: button.activated()
        }
    }

    component Label: Text {
        color: tone.text
        font.pixelSize: surface.labelSize
        elide: Text.ElideRight
        maximumLineCount: 1
    }
    component Detail: Label {
        opacity: 0.66
        font.pixelSize: 11
    }

    // Album art, or the player's own icon when there is none.
    component Art: Item {
        id: art
        property var activity: null
        property real corner: 10
        Rectangle {
            anchors.fill: parent
            radius: art.corner
            color: tone.art
            Kirigami.Icon {
                anchors.centerIn: parent
                width: Math.round(parent.width * 0.7)
                height: width
                source: art.activity && art.activity.icon ? art.activity.icon : "audio-x-generic-symbolic"
            }
        }
        Kirigami.ShadowedImage {
            anchors.fill: parent
            radius: art.corner
            color: "transparent"
            source: art.activity && art.activity.artUrl ? art.activity.artUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    // A transfer's reported progress as a ring; the download mark alone when
    // the source reports none.
    component Progress: Item {
        id: progressMark
        property var activity: null
        readonly property bool known: activity !== null && surface.known(activity.progress)
        Canvas {
            id: ring
            anchors.fill: parent
            visible: progressMark.known
            readonly property real value: progressMark.known ? Number(progressMark.activity.progress) : 0
            readonly property color ink: tone.text
            onValueChanged: requestPaint()
            onInkChanged: requestPaint()
            onPaint: {
                const context = getContext("2d");
                context.reset();
                const thickness = width < 26 ? 2.5 : 3;
                const radius = Math.min(width, height) / 2 - thickness / 2 - 0.5;
                context.lineWidth = thickness;
                context.lineCap = "round";
                context.strokeStyle = tone.wash(0.22);
                context.beginPath();
                context.arc(width / 2, height / 2, radius, 0, 2 * Math.PI, false);
                context.stroke();
                context.strokeStyle = ring.ink;
                context.beginPath();
                context.arc(width / 2, height / 2, radius, -Math.PI / 2,
                    -Math.PI / 2 + 2 * Math.PI * Math.max(0, Math.min(1, value)), false);
                context.stroke();
            }
        }
        SuiteIcon {
            anchors.centerIn: parent
            visible: !progressMark.known
            width: Math.round(parent.width * 0.6)
            height: width
            glyph: "download"
        }
    }

    // How a transfer ended: a closed ring with a check, or with a cross.
    component Mark: Item {
        id: mark
        property bool failed: false
        Rectangle {
            anchors.fill: parent
            anchors.margins: 0.5
            radius: width / 2
            color: "transparent"
            border.width: mark.width < 26 ? 2.5 : 3
            border.color: tone.text
        }
        SuiteIcon {
            anchors.centerIn: parent
            width: Math.round(mark.width * 0.55)
            height: width
            glyph: mark.failed ? "x" : "check"
        }
    }

    // ---------------------------------------------------------------- islands

    // Music. Alone, its controls sit in the middle; beside a neighbour, its
    // time and player move before them.
    BandIsland {
        id: mediaIsland
        kind: "media"
        Piece {
            island: mediaIsland
            name: "art"
            size: surface.pictureLead
            // Centred in a pill; on the panel alone, at the island's edge
            // with its words a step away.
            Art {
                objectName: "ambient-media-art"
                x: surface.outlined ? (parent.width - width) / 2 : 0
                anchors.verticalCenter: parent.verticalCenter
                width: surface.pictureSize
                height: surface.pictureSize
                activity: surface.player
                corner: surface.pictureCorner
            }
        }
        Piece {
            id: mediaWordsPiece
            island: mediaIsland
            name: "title"
            size: surface.mediaWords(true)
            Column {
                x: 6
                width: mediaWordsPiece.inner
                anchors.verticalCenter: parent.verticalCenter
                Label {
                    objectName: "ambient-media-title"
                    width: parent.width
                    text: surface.mediaTitle
                    font.weight: Font.DemiBold
                }
                Detail {
                    objectName: "ambient-media-artist"
                    width: parent.width
                    visible: mediaIsland.has("artist")
                    text: surface.mediaArtist
                }
            }
        }
        Piece {
            island: mediaIsland
            when: surface.balanced(mediaIsland.items)
            size: Math.max(0, surface.mediaEnd(mediaIsland.items) - surface.mediaStart(mediaIsland.items))
        }
        MediaClock { when: !surface.alone; tag: "-beside" }
        MediaPlayerIcon { when: !surface.alone; tag: "-beside" }
        Row {
            objectName: "ambient-media-transport"
            anchors.verticalCenter: parent.verticalCenter
            Piece {
                island: mediaIsland
                shows: mediaIsland.has("skip") && surface.capability(surface.player, "previous")
                size: surface.reach
                IslandButton {
                    objectName: "ambient-media-previous"
                    glyph: "skip-back"
                    label: words.i18n("Previous")
                    onActivated: surface.invoke(surface.player, "previous")
                }
            }
            Piece {
                island: mediaIsland
                name: "toggle"
                size: surface.reach
                IslandButton {
                    objectName: "ambient-media-toggle"
                    glyph: surface.player && surface.player.state === "playing" ? "pause" : "play"
                    size: 22
                    label: surface.player && surface.player.state === "playing" ? words.i18n("Pause") : words.i18n("Play")
                    onActivated: surface.invoke(surface.player,
                        surface.player && surface.player.state === "playing" ? "pause" : "play")
                }
            }
            Piece {
                island: mediaIsland
                shows: mediaIsland.has("skip") && surface.capability(surface.player, "next")
                size: surface.reach
                IslandButton {
                    objectName: "ambient-media-next"
                    glyph: "skip-forward"
                    label: words.i18n("Next")
                    onActivated: surface.invoke(surface.player, "next")
                }
            }
        }
        Piece {
            island: mediaIsland
            when: surface.balanced(mediaIsland.items)
            size: Math.max(0, surface.mediaStart(mediaIsland.items) - surface.mediaEnd(mediaIsland.items))
        }
        MediaClock { when: surface.alone }
        MediaPlayerIcon { when: surface.alone }
    }

    component MediaClock: Piece {
        id: clock
        property string tag: ""
        island: mediaIsland
        shows: mediaIsland.has("time") || mediaIsland.has("duration")
        size: surface.mediaClock(mediaIsland.has("time"), mediaIsland.has("duration"))
        Column {
            x: 6
            width: clock.inner
            anchors.verticalCenter: parent.verticalCenter
            Label {
                objectName: "ambient-media-time" + clock.tag
                anchors.right: parent.right
                visible: mediaIsland.has("time")
                text: surface.mediaTime
                font.features: ({ "tnum": 1 })
            }
            Detail {
                objectName: "ambient-media-duration" + clock.tag
                anchors.right: parent.right
                visible: mediaIsland.has("duration")
                text: surface.mediaDuration
                font.features: ({ "tnum": 1 })
            }
        }
    }
    component MediaPlayerIcon: Piece {
        id: playerIcon
        property string tag: ""
        island: mediaIsland
        name: "player"
        size: surface.lead
        Kirigami.Icon {
            objectName: "ambient-media-player" + playerIcon.tag
            anchors.centerIn: parent
            width: surface.artSize > 26 ? 24 : 18
            height: width
            source: surface.player && surface.player.icon ? surface.player.icon : "audio-x-generic-symbolic"
        }
    }

    // What is on its way: progress with its percentage inside, what and
    // from where, and Cancel when the source allows it.
    BandIsland {
        id: transferIsland
        kind: "transfer"
        Piece {
            island: transferIsland
            name: "ring"
            size: surface.lead
            Progress {
                anchors.centerIn: parent
                width: surface.artSize
                height: surface.artSize
                activity: surface.running.length > 0 ? surface.running[0] : null
            }
            Text {
                objectName: "ambient-transfer-progress"
                anchors.centerIn: parent
                visible: transferIsland.has("percent")
                text: surface.transferShown && surface.known(surface.transferShown.progress)
                    ? Math.round(Math.max(0, Math.min(1, Number(surface.transferShown.progress))) * 100) : ""
                color: tone.text
                font.pixelSize: surface.tall ? 10 : 9
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
            }
        }
        Piece {
            id: transferWordsPiece
            island: transferIsland
            shows: transferIsland.has("name") || transferIsland.has("bytes") || transferIsland.has("source")
            size: surface.transferWords(transferIsland.has("name"), transferIsland.has("bytes"),
                transferIsland.has("source"))
            Column {
                x: 6
                width: transferWordsPiece.inner
                anchors.verticalCenter: parent.verticalCenter
                Label {
                    objectName: "ambient-transfer-title"
                    width: parent.width
                    visible: transferIsland.has("name")
                    text: surface.transferName
                    font.weight: Font.DemiBold
                }
                Detail {
                    objectName: "ambient-transfer-detail"
                    width: parent.width
                    visible: text.length > 0
                    text: surface.transferLine(transferIsland.has("bytes"), transferIsland.has("source"))
                }
            }
        }
        Piece {
            island: transferIsland
            name: "cancel"
            size: surface.reach
            IslandButton {
                objectName: "ambient-transfer-cancel"
                glyph: "x"
                label: words.i18n("Cancel %1", surface.transferTitle(surface.transferShown))
                onActivated: surface.invoke(surface.transferShown, "cancel")
            }
        }
    }

    // What arrived, or failed to, waiting out its minute: how it ended, what
    // it was, and Show in Files.
    BandIsland {
        id: arrivedIsland
        kind: "arrived"
        Piece {
            island: arrivedIsland
            name: "mark"
            size: surface.lead
            Mark {
                objectName: "ambient-arrived-mark"
                anchors.centerIn: parent
                width: surface.artSize
                height: surface.artSize
                failed: surface.endingFailed
            }
        }
        Piece {
            id: endingWordsPiece
            island: arrivedIsland
            shows: arrivedIsland.has("name") || arrivedIsland.has("words")
            size: surface.endingWordsWidth(arrivedIsland.has("name"), arrivedIsland.has("words"))
            Column {
                x: 6
                width: endingWordsPiece.inner
                anchors.verticalCenter: parent.verticalCenter
                Label {
                    objectName: "ambient-arrived-name"
                    width: parent.width
                    visible: arrivedIsland.has("name")
                    text: surface.endingName
                    font.weight: Font.DemiBold
                }
                Detail {
                    objectName: "ambient-arrived-words"
                    width: parent.width
                    visible: arrivedIsland.has("words")
                    text: surface.endingWords
                }
            }
        }
        Piece {
            island: arrivedIsland
            name: "show"
            size: surface.reach
            IslandButton {
                objectName: "ambient-arrived-show"
                glyph: "folder-open"
                label: words.i18n("Show %1 in Files", surface.endingName)
                onActivated: surface.invoke(surface.endingShown, "showInFiles")
            }
        }
    }

    // A drive plugged in that nothing has mounted: what it is, how big, and
    // Open. The whole island is one tap: Files opens the drive. A drive with
    // nothing on it says Format instead, and the tap opens where it can be
    // formatted.
    BandIsland {
        id: driveIsland
        kind: "drive"
        Piece {
            island: driveIsland
            name: "icon"
            size: surface.pictureLead
            // On the panel alone, the drive's picture as large as a
            // waiting application's.
            Kirigami.Icon {
                objectName: "ambient-drive-icon"
                x: surface.outlined ? (parent.width - width) / 2 : (surface.pictureSize - width) / 2
                anchors.verticalCenter: parent.verticalCenter
                width: surface.outlined ? (surface.artSize > 26 ? 24 : 18) : surface.appSquare
                height: width
                roundToIconSize: surface.outlined
                source: surface.driveShown && surface.driveShown.icon ? surface.driveShown.icon : "drive-removable-media"
            }
        }
        Piece {
            id: driveWordsPiece
            island: driveIsland
            shows: driveIsland.has("name") || driveIsland.has("size")
            size: surface.driveWords(driveIsland.has("name"), driveIsland.has("size"))
            Column {
                x: 6
                width: driveWordsPiece.inner
                anchors.verticalCenter: parent.verticalCenter
                Label {
                    objectName: "ambient-drive-name"
                    width: parent.width
                    visible: driveIsland.has("name")
                    text: surface.driveName
                    font.weight: Font.DemiBold
                }
                Detail {
                    objectName: "ambient-drive-size"
                    width: parent.width
                    visible: driveIsland.has("size")
                    text: surface.driveSize
                }
            }
        }
        Piece {
            id: openPiece
            island: driveIsland
            name: "open"
            size: surface.openWidth()
            Rectangle {
                id: openPill
                objectName: "ambient-drive-open"
                anchors.centerIn: parent
                width: openPiece.size - 8
                height: Math.min(30, surface.pillHeight - 12)
                radius: height / 2
                color: "transparent"
                KeyFace { anchors.fill: parent; z: -1; colors: tone; pressed: openArea.pressed }
                scale: openArea.pressed ? 1.06 : 1
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: surface.driveBlank ? words.i18n("Format %1", surface.driveName)
                    : words.i18n("Open %1 in Files", surface.driveName)
                Accessible.onPressAction: surface.open("drive")
                Keys.onReturnPressed: surface.open("drive")
                Keys.onEnterPressed: surface.open("drive")
                Keys.onSpacePressed: surface.open("drive")
                border.width: activeFocus ? 1 : 0
                border.color: tone.text
                Behavior on scale { NumberAnimation { duration: surface.ms(90) } }
                Label {
                    anchors.centerIn: parent
                    text: surface.openLabel
                    font.weight: Font.DemiBold
                }
            }
            // The pill takes a finger across the island's full height.
            MouseArea {
                id: openArea
                anchors.fill: parent
                onClicked: surface.open("drive")
            }
        }
    }

    // The screen being shared or recorded: a red dot, who receives it, the
    // notifications kept quiet meanwhile, and Stop, which ends the share as
    // the portal's own End does.
    BandIsland {
        id: screenIsland
        kind: "screen"
        opens: false
        Piece {
            island: screenIsland
            name: "dot"
            size: surface.dotWidth
            Rectangle {
                objectName: "ambient-screen-dot"
                anchors.centerIn: parent
                width: 10
                height: 10
                radius: 5
                // A recording light: the suite's red.
                color: tone.recording
            }
        }
        Piece {
            id: screenWhoPiece
            island: screenIsland
            name: "who"
            size: surface.screenWords(true)
            Label {
                objectName: "ambient-screen-who"
                x: 6
                width: screenWhoPiece.inner
                anchors.verticalCenter: parent.verticalCenter
                text: surface.screenWho
            }
        }
        Piece {
            id: quietPiece
            island: screenIsland
            name: "quiet"
            size: surface.quietWidth()
            Row {
                objectName: "ambient-screen-quiet"
                x: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                Accessible.role: Accessible.StaticText
                Accessible.name: surface.quietLabel
                SuiteIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    width: surface.quietGlyph
                    height: surface.quietGlyph
                    glyph: "bell-off"
                    opacity: 0.66
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: surface.quietLabel
                    opacity: 0.66
                }
            }
        }
        Piece {
            id: stopPiece
            island: screenIsland
            name: "stop"
            size: surface.pillWidth(surface.stopLabel)
            Rectangle {
                objectName: "ambient-screen-stop"
                anchors.centerIn: parent
                width: stopPiece.size - 8
                height: Math.min(30, surface.pillHeight - 12)
                radius: height / 2
                color: "transparent"
                KeyFace { anchors.fill: parent; z: -1; colors: tone; pressed: stopArea.pressed }
                scale: stopArea.pressed ? 1.06 : 1
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: words.i18n("Stop: %1", surface.screenWho)
                Accessible.onPressAction: surface.invoke(surface.screenShown, "stop")
                Keys.onReturnPressed: surface.invoke(surface.screenShown, "stop")
                Keys.onEnterPressed: surface.invoke(surface.screenShown, "stop")
                Keys.onSpacePressed: surface.invoke(surface.screenShown, "stop")
                border.width: activeFocus ? 1 : 0
                border.color: tone.text
                Behavior on scale { NumberAnimation { duration: surface.ms(90) } }
                Label {
                    anchors.centerIn: parent
                    text: surface.stopLabel
                    font.weight: Font.DemiBold
                }
            }
            MouseArea {
                id: stopArea
                anchors.fill: parent
                onClicked: surface.invoke(surface.screenShown, "stop")
            }
        }
    }

    // An application waiting on the person: its icon, its name, and its
    // dialog's question below. The whole island is one tap, which brings the
    // application and its dialog forward.
    BandIsland {
        id: waitingIsland
        kind: "waiting"
        opens: surface.capability(surface.waitingShown, "raise")
        Piece {
            island: waitingIsland
            name: "icon"
            size: surface.pictureLead
            // On the panel alone, drawn as the dock draws an application:
            // the whole icon square, its artwork filling a picture's place.
            Kirigami.Icon {
                objectName: "ambient-waiting-icon"
                x: surface.outlined ? (parent.width - width) / 2 : (surface.pictureSize - width) / 2
                anchors.verticalCenter: parent.verticalCenter
                width: surface.outlined ? (surface.artSize > 26 ? 24 : 18) : surface.appSquare
                height: width
                roundToIconSize: surface.outlined
                source: surface.waitingIcon
            }
        }
        Piece {
            id: waitingWordsPiece
            island: waitingIsland
            shows: waitingIsland.has("name") || waitingIsland.has("question")
            size: surface.waitingWords(waitingIsland.has("name"), waitingIsland.has("question"))
            Column {
                x: 6
                width: waitingWordsPiece.inner
                anchors.verticalCenter: parent.verticalCenter
                Label {
                    objectName: "ambient-waiting-name"
                    width: parent.width
                    visible: waitingIsland.has("name")
                    text: surface.waitingName
                    font.weight: Font.DemiBold
                }
                Detail {
                    objectName: "ambient-waiting-question"
                    width: parent.width
                    visible: waitingIsland.has("question")
                    text: surface.waitingLine
                    // Waiting with no question, it says so in the
                    // waiting colour.
                    color: surface.waitingQuestion ? tone.text : tone.waitingText
                    opacity: surface.waitingQuestion ? 0.66 : 1
                }
            }
        }
    }

    // A fact from Split Rock's Core: its icon, what it is and how it stands,
    // and below, the detail and what can be done. The whole island is one
    // tap, which opens the card that does it. A Windows program's fact adds
    // "Don't tell me again", which Core keeps for good.
    BandIsland {
        id: coreIsland
        kind: "core"
        opens: surface.capability(surface.coreShown, "open")
        Piece {
            island: coreIsland
            name: "icon"
            size: surface.lead
            Kirigami.Icon {
                objectName: "ambient-core-icon"
                anchors.centerIn: parent
                width: surface.artSize > 26 ? 24 : 18
                height: width
                source: surface.coreIcon
            }
        }
        Piece {
            id: coreWordsPiece
            island: coreIsland
            shows: coreIsland.has("name") || coreIsland.has("detail")
            size: surface.coreWords(coreIsland.has("name"), coreIsland.has("detail"))
            Column {
                x: 6
                width: coreWordsPiece.inner
                anchors.verticalCenter: parent.verticalCenter
                Label {
                    objectName: "ambient-core-name"
                    width: parent.width
                    visible: coreIsland.has("name")
                    text: surface.coreName
                    font.weight: Font.DemiBold
                }
                Detail {
                    objectName: "ambient-core-detail"
                    width: parent.width
                    visible: coreIsland.has("detail")
                    text: surface.coreDetail
                }
            }
        }
        Piece {
            id: neverPiece
            island: coreIsland
            name: "never"
            size: surface.neverWidth()
            Rectangle {
                objectName: "ambient-core-never"
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: neverPiece.size - 12
                height: Math.min(32, surface.pillHeight - 8)
                radius: height / 2
                color: "transparent"
                KeyFace { anchors.fill: parent; z: -1; colors: tone; pressed: neverArea.pressed }
                scale: neverArea.pressed ? 1.06 : 1
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: words.i18n("%1: %2", surface.neverLabel, surface.coreName)
                Accessible.onPressAction: surface.invoke(surface.coreShown, "never")
                Keys.onReturnPressed: surface.invoke(surface.coreShown, "never")
                Keys.onEnterPressed: surface.invoke(surface.coreShown, "never")
                Keys.onSpacePressed: surface.invoke(surface.coreShown, "never")
                border.width: activeFocus ? 1 : 0
                border.color: tone.text
                Behavior on scale { NumberAnimation { duration: surface.ms(90) } }
                Label {
                    anchors.centerIn: parent
                    text: surface.neverLabel
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }
            }
            // The pill's own reach, the island's height: the rest of the
            // island still opens.
            MouseArea {
                id: neverArea
                anchors.fill: parent
                onClicked: surface.invoke(surface.coreShown, "never")
            }
        }
    }

    // The quick note's island: the dot with a plus, and the pinned note
    // beside it. A tap on the dot, or anywhere off the pinned note, opens the
    // quick note; a tap on the pinned note opens that note. It stays: a drag
    // does not carry it away.
    BandIsland {
        id: noteIsland
        kind: "note"
        steady: true
        // Layouts' and Show desktop's discs are the same size side by side,
        // so the order set for them swaps the two in place: each shifts by
        // the other's width, and the + after them never moves.
        readonly property bool doorsSwapped: surface.desktopFirst
            && layoutsDoorPiece.showing && desktopPiece.showing
        // Layouts' disc and Show desktop's, in the order set for them, then the
        // note's + and the window's notes last, so their dot coming and going
        // never moves the doors.
        Piece {
            id: layoutsDoorPiece
            island: noteIsland
            name: "door"
            size: surface.actionSlot
            transform: Translate { x: noteIsland.doorsSwapped ? desktopPiece.width : 0 }
            Item {
                id: layoutsDoorButton
                objectName: "ambient-note-layouts"
                anchors.fill: parent
                activeFocusOnTab: layoutsDoorPiece.showing
                Accessible.role: Accessible.Button
                Accessible.name: words.i18n("Layouts")
                Accessible.onPressAction: surface.open("layouts")
                Keys.onReturnPressed: surface.open("layouts")
                Keys.onEnterPressed: surface.open("layouts")
                Keys.onSpacePressed: surface.open("layouts")
                Rectangle {
                    anchors.centerIn: parent
                    width: surface.actionDisc
                    height: width
                    radius: width / 2
                    color: "transparent"
                    KeyFace { anchors.fill: parent; z: -1; colors: tone; pressed: layoutsDoorArea.pressed }
                    Behavior on color { ColorAnimation { duration: surface.ms(200) } }
                    SuiteIcon {
                        anchors.centerIn: parent
                        width: Math.round(parent.width * 0.6)
                        height: width
                        glyph: "panels-top-left"
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 6
                    radius: height / 2
                    color: "transparent"
                    border.width: 1
                    border.color: tone.text
                    opacity: 0.6
                    visible: layoutsDoorButton.activeFocus
                }
                MouseArea {
                    id: layoutsDoorArea
                    anchors.fill: parent
                    onClicked: surface.open("layouts")
                }
            }
        }
        // Show desktop's disc, beside Layouts' in the order set for them and
        // before the note's +, so the note's own pieces close the row.
        Piece {
            id: desktopPiece
            island: noteIsland
            name: "desktop"
            size: surface.actionSlot
            transform: Translate { x: noteIsland.doorsSwapped ? -layoutsDoorPiece.width : 0 }
            Item {
                id: desktopButton
                objectName: "ambient-note-desktop"
                anchors.fill: parent
                activeFocusOnTab: desktopPiece.showing
                Accessible.role: Accessible.Button
                Accessible.name: surface.spoken("desktop")
                Accessible.onPressAction: surface.toggleDesktop()
                Keys.onReturnPressed: surface.toggleDesktop()
                Keys.onEnterPressed: surface.toggleDesktop()
                Keys.onSpacePressed: surface.toggleDesktop()
                Rectangle {
                    objectName: "ambient-note-desktop-disc"
                    anchors.centerIn: parent
                    width: surface.actionDisc
                    height: width
                    radius: width / 2
                    color: "transparent"
                    KeyFace { anchors.fill: parent; z: -1; colors: tone; kind: surface.desktopShowing ? "main" : "raised"; pressed: desktopArea.pressed }
                    Behavior on color { ColorAnimation { duration: surface.ms(200) } }
                    SuiteIcon {
                        anchors.centerIn: parent
                        width: Math.round(parent.width * 0.6)
                        height: width
                        glyph: "show-desktop"
                        ink: surface.desktopShowing ? tone.textOnInk : tone.text
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 6
                    radius: height / 2
                    color: "transparent"
                    border.width: 1
                    border.color: tone.text
                    opacity: 0.6
                    visible: desktopButton.activeFocus
                }
                MouseArea {
                    id: desktopArea
                    anchors.fill: parent
                    onClicked: surface.toggleDesktop()
                }
            }
        }
        Piece {
            island: noteIsland
            name: "dot"
            size: noteIsland.has("door") || noteIsland.has("desktop") || noteIsland.has("window")
                ? surface.actionSlot : surface.reach
            Rectangle {
                id: notePlus
                objectName: "ambient-note-dot"
                anchors.centerIn: parent
                width: surface.actionDisc
                height: width
                radius: width / 2
                color: "transparent"
                KeyFace { objectName: "ambient-note-dot-face"; anchors.fill: parent; z: -1; colors: tone }
                Behavior on color { ColorAnimation { duration: surface.ms(200) } }
                SuiteIcon {
                    anchors.centerIn: parent
                    width: Math.round(parent.width * 0.6)
                    height: width
                    glyph: "plus"
                }
            }
        }
        Piece {
            id: windowPiece
            island: noteIsland
            name: "window"
            size: surface.actionSlot
            Item {
                id: windowButton
                objectName: "ambient-note-window"
                anchors.fill: parent
                activeFocusOnTab: windowPiece.showing
                readonly property bool light: 0.2126 * surface.windowNotesColour.r
                    + 0.7152 * surface.windowNotesColour.g + 0.0722 * surface.windowNotesColour.b > 0.55
                Accessible.role: Accessible.Button
                Accessible.name: surface.windowNotesUp
                    ? words.i18np("Put away the note", "Put away the %1 notes", surface.windowNotes)
                    : words.i18np("Show the note", "Show the %1 notes", surface.windowNotes)
                Accessible.onPressAction: surface.toggleWindowNotes()
                Keys.onReturnPressed: surface.toggleWindowNotes()
                Keys.onEnterPressed: surface.toggleWindowNotes()
                Keys.onSpacePressed: surface.toggleWindowNotes()
                Rectangle {
                    objectName: "ambient-note-window-dot"
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    radius: 9
                    color: surface.windowNotesColour
                    border.width: 1
                    border.color: Qt.rgba(0, 0, 0, 0.27)
                    scale: windowArea.pressed ? 1.2 : 1
                    Behavior on scale { NumberAnimation { duration: surface.ms(90) } }
                    Text {
                        anchors.centerIn: parent
                        visible: surface.windowNotes > 1
                        text: surface.windowNotes > 9 ? words.i18nc("more than nine notes", "9+") : surface.windowNotes
                        color: windowButton.light ? "#1A1A1A" : "#FFFFFF"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }
                // Up over the window: ringed, as a pressed toggle.
                Rectangle {
                    objectName: "ambient-note-window-ring"
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    radius: 12
                    color: "transparent"
                    border.width: 1.5
                    border.color: tone.text
                    opacity: surface.windowNotesUp ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: surface.ms(120) } }
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 6
                    radius: height / 2
                    color: "transparent"
                    border.width: 1
                    border.color: tone.text
                    opacity: 0.6
                    visible: windowButton.activeFocus
                }
                MouseArea {
                    id: windowArea
                    anchors.fill: parent
                    onClicked: surface.toggleWindowNotes()
                }
            }
        }
        Piece {
            id: pinnedPiece
            island: noteIsland
            name: "pinned"
            size: surface.pinnedWidth()
            Item {
                id: pinnedButton
                objectName: "ambient-note-pinned"
                anchors.fill: parent
                activeFocusOnTab: pinnedPiece.showing
                Accessible.role: Accessible.Button
                Accessible.name: words.i18n("Pinned note: %1", surface.pinnedTitle)
                Accessible.onPressAction: surface.openPinned()
                Keys.onReturnPressed: surface.openPinned()
                Keys.onEnterPressed: surface.openPinned()
                Keys.onSpacePressed: surface.openPinned()
                Rectangle {
                    objectName: "ambient-note-bead"
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: surface.beadSize
                    height: width
                    radius: width / 2
                    color: surface.pinnedColour
                    scale: pinnedArea.pressed ? 1.2 : 1
                    Behavior on scale { NumberAnimation { duration: surface.ms(90) } }
                }
                Label {
                    objectName: "ambient-note-title"
                    x: 6 + surface.beadSize + 6
                    width: Math.max(0, parent.width - x - 6)
                    anchors.verticalCenter: parent.verticalCenter
                    text: surface.pinnedTitle
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 6
                    anchors.bottomMargin: 6
                    radius: height / 2
                    color: "transparent"
                    border.width: 1
                    border.color: tone.text
                    opacity: 0.6
                    visible: pinnedButton.activeFocus
                }
                MouseArea {
                    id: pinnedArea
                    anchors.fill: parent
                    onClicked: surface.openPinned()
                }
            }
        }
    }

    // Layouts' island: the disc with the layouts' mark. A tap opens Layouts
    // in place. It stays: a drag does not carry it away.
    BandIsland {
        id: layoutsIsland
        kind: "layouts"
        steady: true
        Piece {
            island: layoutsIsland
            name: "disc"
            size: surface.reach
            Rectangle {
                objectName: "ambient-layouts-disc"
                anchors.centerIn: parent
                width: surface.actionDisc
                height: width
                radius: width / 2
                color: "transparent"
                KeyFace { anchors.fill: parent; z: -1; colors: tone }
                Behavior on color { ColorAnimation { duration: surface.ms(200) } }
                SuiteIcon {
                    anchors.centerIn: parent
                    width: Math.round(parent.width * 0.6)
                    height: width
                    glyph: "panels-top-left"
                }
            }
        }
    }

    // Show desktop's island: the disc with the framed horizon, lit while the
    // desktop shows. A tap shows the desktop, or brings the windows back. It
    // stays: a drag does not carry it away.
    BandIsland {
        id: desktopIsland
        kind: "desktop"
        steady: true
        Piece {
            island: desktopIsland
            name: "disc"
            size: surface.reach
            Rectangle {
                objectName: "ambient-desktop-disc"
                anchors.centerIn: parent
                width: surface.actionDisc
                height: width
                radius: width / 2
                color: "transparent"
                KeyFace { objectName: "ambient-desktop-face"; anchors.fill: parent; z: -1; colors: tone; kind: surface.desktopShowing ? "main" : "raised" }
                Behavior on color { ColorAnimation { duration: surface.ms(200) } }
                SuiteIcon {
                    anchors.centerIn: parent
                    width: Math.round(parent.width * 0.6)
                    height: width
                    glyph: "show-desktop"
                    ink: surface.desktopShowing ? tone.textOnInk : tone.text
                }
            }
        }
    }

    // What has no room of its own folds in here, counted.
    Rectangle {
        id: bubble
        objectName: "ambient-bubble"
        readonly property bool shown: surface.folded.length > 0
        readonly property real presence: bubbleComes.slot
        Presence { id: bubbleComes; wanted: bubble.shown }
        readonly property real slotWidth: surface.pillHeight * presence
        x: surface.slotX("fold") - (width - slotWidth) / 2
        y: surface.islandY
        width: surface.pillHeight
        height: surface.pillHeight
        radius: width / 2
        // The fold keeps a faint ground without an outline, so its count
        // still reads as one thing.
        color: surface.opaque ? tone.surface : tone.wash(surface.outlined ? 0.07 : 0.12)
        border.width: surface.outlined ? 1 : 0
        border.color: tone.wash(0.10)
        opacity: Math.min(1, Math.max(0, bubbleComes.pop) * 2)
        visible: opacity > 0 && !surface.opened
        scale: (surface.reducedMotion ? 1 : 0.8 + 0.2 * Math.max(0, bubbleComes.pop)) * (bubbleArea.pressed ? 1.1 : 1)
        transform: Translate { y: surface.sunk(bubbleComes.pop) }
        activeFocusOnTab: shown
        Accessible.role: Accessible.Button
        Accessible.name: surface.bubbleKind ? surface.spoken(surface.bubbleKind) : ""
        Accessible.onPressAction: surface.open(surface.bubbleKind)
        Keys.onReturnPressed: surface.open(surface.bubbleKind)
        Keys.onEnterPressed: surface.open(surface.bubbleKind)
        Keys.onSpacePressed: surface.open(surface.bubbleKind)
        Behavior on color { ColorAnimation { duration: surface.ms(200) } }

        Art {
            anchors.centerIn: parent
            width: surface.artSize
            height: width
            visible: surface.bubbleKind === "media"
            activity: surface.player
            corner: width / 2
        }
        Progress {
            anchors.centerIn: parent
            width: surface.artSize
            height: width
            visible: surface.bubbleKind === "transfer"
            activity: surface.running.length > 0 ? surface.running[0] : null
        }
        Mark {
            anchors.centerIn: parent
            width: surface.artSize
            height: width
            visible: surface.bubbleKind === "arrived"
            failed: surface.endingFailed
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: surface.artSize > 26 ? 24 : 18
            height: width
            visible: surface.bubbleKind === "drive"
            source: surface.driveShown && surface.driveShown.icon ? surface.driveShown.icon : "drive-removable-media"
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: surface.artSize > 26 ? 24 : 18
            height: width
            visible: surface.bubbleKind === "waiting"
            source: surface.waitingIcon
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: surface.artSize > 26 ? 24 : 18
            height: width
            visible: surface.bubbleKind === "core"
            source: surface.coreIcon
        }
        SuiteIcon {
            anchors.centerIn: parent
            width: surface.artSize > 26 ? 20 : 16
            height: width
            visible: surface.bubbleKind === "note"
            glyph: "plus"
        }
        SuiteIcon {
            anchors.centerIn: parent
            width: surface.artSize > 26 ? 20 : 16
            height: width
            visible: surface.bubbleKind === "layouts"
            glyph: "panels-top-left"
        }
        SuiteIcon {
            anchors.centerIn: parent
            width: surface.artSize > 26 ? 20 : 16
            height: width
            visible: surface.bubbleKind === "desktop"
            glyph: "show-desktop"
        }
        Rectangle {
            objectName: "ambient-bubble-count"
            visible: surface.bubbleCount > 1
            x: parent.width - width * 0.8
            y: -4
            width: surface.tall ? 18 : 15
            height: width
            radius: width / 2
            color: tone.text
            Text {
                anchors.centerIn: parent
                text: surface.bubbleCount
                color: tone.textOnInk
                font.pixelSize: parent.width > 16 ? 11 : 10
                font.weight: Font.Bold
            }
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: height / 2
            color: "transparent"
            border.width: 1
            border.color: tone.text
            opacity: 0.5
            visible: bubble.activeFocus
        }
        // A small bubble still takes a finger across the band.
        MouseArea {
            id: bubbleArea
            anchors.centerIn: parent
            width: Math.max(parent.width, surface.reach)
            height: Math.max(parent.height, surface.reach)
            enabled: bubble.shown
            onClicked: surface.open(surface.bubbleKind)
        }
    }
}
