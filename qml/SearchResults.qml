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
    id: resultsArea
    // The launcher whose state this draws, and the parts of its sheet it
    // lines up with.
    required property Item launcher
    required property SearchColors tone
    required property KI18nContext words
    required property TextInput query
    required property Item searchField

    // Where the pointer last was. A row chooses itself only when the pointer
    // moves onto it, never when results move under a pointer resting still,
    // as they do while the words are typed.
    property point pointerAt: Qt.point(NaN, NaN)
    function pointerOver(row, at, child) {
        const key = child || ""
        const moved = !isNaN(pointerAt.x) && (at.x !== pointerAt.x || at.y !== pointerAt.y)
        pointerAt = at
        if (!moved || row < 0 || launcher.guestDragged)
            return
        if (resultList.currentIndex === row && launcher.selectedChildKey === key) {
            pointerDwell.stop()
            return
        }
        // Heading for the actions under the highlighted result can cross
        // the result below them: another result takes the highlight, and
        // their actions with it, only once the pointer stays on it a moment.
        const current = resultList.currentItem
        if (row !== resultList.currentIndex && current && current.hasChildren) {
            pointerDwellRow = row
            pointerDwell.restart()
            return
        }
        pointerDwell.stop()
        resultList.currentIndex = row
        launcher.searchResults.pinSelection(row)
        launcher.selectedChildKey = key
        launcher.childLaunchFailed = false
    }
    property int pointerDwellRow: -1
    // A result chosen by a tap or a hold: the highlight, and what opens.
    function choose(row) {
        pointerDwell.stop()
        launcher.selectedChildKey = ""
        resultList.currentIndex = row
        launcher.searchResults.pinSelection(row)
    }
    Timer {
        id: pointerDwell
        interval: 180
        onTriggered: {
            const row = resultsArea.pointerDwellRow
            if (row < 0 || row >= resultList.count || launcher.guestDragged) return
            resultList.currentIndex = row
            launcher.searchResults.pinSelection(row)
            launcher.selectedChildKey = ""
            launcher.childLaunchFailed = false
        }
    }
    readonly property alias resultList: resultList
    // The scope line, 8 above the first row; rows 56 tall, the 32 icon with
    // 12 above and below, and 4 apart.
    readonly property int scopeHeight: 32
    readonly property int listTop: 16 + scopeHeight + 8
    readonly property int rowHeight: 56
    readonly property int rowGap: 4

    y: searchField.y + searchField.height + 16
    width: parent.width
    height: parent.height - y
    opacity: launcher.applicationLaunchPending ? 0 : 1
    visible: query.text.length > 0 && !launcher.drawerOpen && !launcher.peopleShown

    // The files' scope, which the Helpers have no use for.
    Row {
        visible: !launcher.helpersShown
        spacing: 20
        Text {
            objectName: "file-scope-toggle"
            Accessible.role: Accessible.Button
            Accessible.name: text
            // What a tap does: everyday search leaves out what a person
            // seldom means to find; all files lists every indexed file.
            text: launcher.searchResults.allFiles ? words.i18n("Search everyday files only") : words.i18n("Search all files")
            color: launcher.primaryText
            font.pixelSize: 12
            height: resultsArea.scopeHeight
            verticalAlignment: Text.AlignVCenter
            TapHandler {
                onTapped: {
                    launcher.searchResults.allFiles = !launcher.searchResults.allFiles
                    launcher.selectedChildKey = ""
                    launcher.childLaunchFailed = false
                    resultList.currentIndex = resultList.count > 0 ? 0 : -1
                    resultList.settleAtBeginning()
                }
            }
        }
        Text {
            objectName: "quiet-folders-button"
            Accessible.role: Accessible.Button
            Accessible.name: text
            Accessible.onPressAction: { quietPaths.text = launcher.searchResults.quietFolders || ""; quietPopup.open() }
            text: words.i18n("Folders to skip…")
            color: launcher.secondaryText
            font.pixelSize: 12
            height: resultsArea.scopeHeight
            verticalAlignment: Text.AlignVCenter
            TapHandler { onTapped: { quietPaths.text = launcher.searchResults.quietFolders || ""; quietPopup.open() } }
        }
    }

    QQC2.Popup {
        id: quietPopup
        width: Math.min(480, resultsArea.width)
        height: 250
        x: (resultsArea.width - width) / 2
        y: 38
        padding: 16
        bottomMargin: launcher.keysReach
        modal: true
        background: Rectangle { color: launcher.surfaceColor; radius: launcher.paperRadius; border.color: launcher.surfaceOutline }
        contentItem: Column {
            spacing: 10
            Text { text: words.i18n("Folders to skip"); color: launcher.primaryText; font.pixelSize: 16 }
            Text {
                text: words.i18n("One full folder path per line. All files includes these again.")
                color: launcher.secondaryText
                width: parent.width
                wrapMode: Text.WordWrap
                font.pixelSize: 12
            }
            QQC2.ScrollView {
                width: parent.width
                height: 110
                QQC2.TextArea { id: quietPaths; color: launcher.primaryText; wrapMode: TextEdit.NoWrap }
            }
            Row {
                spacing: 16
                QQC2.Button { text: words.i18n("Save"); onClicked: { launcher.searchResults.quietFolders = quietPaths.text; quietPopup.close() } }
                QQC2.Button { text: words.i18n("Cancel"); onClicked: quietPopup.close() }
            }
        }
    }

    Behavior on opacity {
        NumberAnimation { duration: launcher.ms(120); easing.type: Easing.OutCubic }
    }

    // Ask's answer, above the Helpers it names.
    AskAnswer {
        id: askAnswer
        width: parent.width
        askClient: launcher.askClient
        tone: resultsArea.tone
        words: resultsArea.words
        visible: launcher.askShown && shown
        // Install an app opens at llama.cpp, and Search closes, as from a
        // Helper's row; Ask Codex the same.
        onInstallEngine: if (launcher.searchResults.openHelper("install", "llama.cpp")) launcher.launcherController.finishLaunch()
        onAskCodex: if (launcher.askClient.askCodex()) launcher.launcherController.finishLaunch()
        onNoteOpened: launcher.launcherController.finishLaunch()
    }

    ListView {
        id: resultList
        objectName: "search-result-list"
        anchors.fill: parent
        anchors.topMargin: askAnswer.visible ? askAnswer.height + 8 : resultsArea.scopeHeight + 8
        clip: true
        // A wheel notch scrolls 80 pixels at Plasma's usual three lines per notch.
        Kirigami.WheelHandler { target: resultList; verticalStepSize: Qt.styleHints.wheelScrollLines * 80 / 3 }
        spacing: resultsArea.rowGap
        // Rows are made only as they come into view, never ahead of it in
        // the background: a row still being made when a new letter replaces
        // the results lands later where nothing lays it out, and stays drawn
        // over the new ones.
        cacheBuffer: 0
        currentIndex: count > 0 ? 0 : -1
        model: launcher.searchResults
        // The rows under it are laid out again once a row grows or shrinks,
        // as when the highlighted result opens its actions.
        function relayoutSoon() { Qt.callLater(resultList.forceLayout) }
        // Model insertions and changing child heights can preserve
        // an old scroll offset even when the first row is selected.
        // Let layout settle before aligning a fresh search to its
        // actual origin; never reset a user's lower selection.
        function settleAtBeginning() {
            Qt.callLater(function() {
                if (resultList.currentIndex <= 0 && !launcher.searchResults.selectionPinned()) {
                    resultList.forceLayout()
                    resultList.positionViewAtBeginning()
                }
            })
        }
        onCountChanged: settleAtBeginning()
        onHeightChanged: if (!launcher.sheetResizing) settleAtBeginning()
        Connections {
            target: launcher
            function onSheetResizingChanged() {
                if (!launcher.sheetResizing) resultList.settleAtBeginning()
            }
        }

        Connections {
            target: launcher.searchResults
            function onQueryingChanged() {
                if (!launcher.searchResults.querying) resultList.settleAtBeginning()
            }
            function onSelectionChanged() {
                if (launcher.searchResults.selectionPinned())
                    resultList.currentIndex = launcher.searchResults.selectedRow()
            }
        }

        // The quick action the typed words name leads the results.
        header: QuickActionRow {
            width: resultList.width
            launcher: resultsArea.launcher
            tone: resultsArea.tone
            words: resultsArea.words
            resultsListed: resultList.count > 0
        }

        // Ask Codex, after the Helpers an answer names: a bigger fix goes on
        // to Codex's own window only on this tap, and Search closes, as from
        // a Helper's row.
        footer: Item {
            width: resultList.width
            readonly property real codexHeight: askAnswer.visible && askAnswer.codexOffered ? resultsArea.rowGap + resultsArea.rowHeight : 0
            height: codexHeight + webLine.height
            Rectangle {
                id: codexRow
                visible: parent.codexHeight > 0
                objectName: "ask-codex"
                y: resultsArea.rowGap
                width: parent.width
                height: resultsArea.rowHeight
                radius: launcher.paperRadius
                color: codexHover.hovered ? tone.hover : "transparent"
                Accessible.role: Accessible.Button
                Accessible.name: codexTitle.text
                Accessible.description: codexSub.text
                Accessible.onPressAction: codexRow.activate()
                function activate() {
                    if (launcher.askClient.askCodex()) launcher.launcherController.finishLaunch()
                }
                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 12
                    Kirigami.Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32
                        height: 32
                        source: "dialog-messages"
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 44
                        spacing: 3
                        Text {
                            id: codexTitle
                            width: parent.width
                            text: words.i18n("Ask Codex")
                            color: launcher.primaryText
                            font.pixelSize: 16
                            elide: Text.ElideRight
                        }
                        Text {
                            id: codexSub
                            width: parent.width
                            text: words.i18n("For a bigger fix, with your ChatGPT plan")
                            color: launcher.secondaryText
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                }
                HoverHandler { id: codexHover }
                TapHandler { onTapped: codexRow.activate() }
            }
            // After what was found, the same words on the web: a quiet line,
            // never a result, so Enter keeps to the highlighted row.
            Text {
                id: webLine
                objectName: "web-after-results"
                y: parent.codexHeight
                width: resultList.width
                readonly property bool shown: resultList.count > 0 && query.text.trim().length > 0
                    && !askAnswer.visible && !launcher.askShown && !launcher.helpersShown
                height: shown ? 44 + resultsArea.rowGap : 0
                visible: shown
                topPadding: resultsArea.rowGap
                text: words.i18n("Search the web for “%1”", query.text.trim())
                color: webHover.hovered ? launcher.primaryText : launcher.secondaryText
                font.pixelSize: 15
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                Accessible.role: Accessible.Button
                Accessible.name: text
                Accessible.onPressAction: launcher.searchTheWeb(true)
                HoverHandler { id: webHover }
                TapHandler {
                    enabled: !launcher.guestDragged && !launcher.applicationLaunchPending
                    onTapped: launcher.searchTheWeb(true)
                }
            }
        }

        delegate: Rectangle {
            id: resultDelegate
            objectName: "result-" + index
            Accessible.role: Accessible.ListItem
            Accessible.name: model.display || ""
            Accessible.description: model.subtext || ""
            Accessible.selected: current
            Accessible.onPressAction: launcher.runResult(index)
            required property int index
            required property var model
            // The highlighted row, unless a quick action above the results
            // holds the highlight.
            readonly property bool current: ListView.isCurrentItem && !launcher.quickActionLeads
            readonly property var connectedDevices: {
                const revision = launcher.launcherController.relatedRevision
                return launcher.launcherController.relatedItems(index)
            }
            // An application's or a file's own actions, only while its row
            // is the highlighted one, so other rows stay one line.
            readonly property var resultActions: current
                ? launcher.launcherController.resultActions(index) : []
            readonly property var childRows: connectedDevices.concat(resultActions)
            readonly property bool alreadyOpen:
                launcher.launcherController.contextAvailable
                && launcher.launcherController.resultIsOpen(index)
            // A pill the row carries at its end, such as Open on a saved
            // layout's; it does what a tap on the row does.
            readonly property string pill: launcher.searchResults.resultPill
                ? launcher.searchResults.resultPill(index) : ""

            readonly property bool hasChildren: childRows.length > 0
            // Gone in among its rows with Right: the result keeps a lighter
            // fill and the row the keys are on takes the full one.
            readonly property bool childrenEntered: current && launcher.selectedChildKey !== ""

            width: resultList.width
            height: resultsArea.rowHeight + deviceChildren.height + (hasChildren ? 6 : 0)
            onHeightChanged: resultList.relayoutSoon()
            // A row whose result is gone is never drawn, wherever it was
            // left.
            visible: index >= 0
            radius: launcher.paperRadius
            color: "transparent"
            // A result with rows under it is one panel while it is the
            // highlighted one: a faint fill runs down around its rows, so
            // they read as its own and not as more results. The raised key
            // holds the result's own row; a row under it takes a pill of its
            // own once chosen. The pointer moving onto a row chooses it, so
            // only one row is ever lit.
            Rectangle {
                objectName: "result-panel-" + resultDelegate.index
                width: parent.width; height: parent.height; radius: launcher.paperRadius
                visible: resultDelegate.current && resultDelegate.hasChildren
                color: tone.subtle
            }
            Rectangle {
                objectName: "parent-highlight-" + resultDelegate.index
                width: parent.width; height: resultsArea.rowHeight; radius: launcher.paperRadius
                color: "transparent"
                RaisedKey {
                    objectName: "result-key-" + resultDelegate.index
                    anchors.fill: parent
                    tone: resultsArea.tone
                    fadeDuration: launcher.ms(120)
                    radius: launcher.paperRadius
                    shown: resultDelegate.current && !resultDelegate.childrenEntered
                }
            }

            Row {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: resultsArea.rowHeight
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 12

                Kirigami.Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    source: resultDelegate.model.decoration
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 44 - (rowPill.visible ? rowPill.width + parent.spacing : 0)
                        - (enterMark.visible ? enterMark.width + parent.spacing : 0)
                    spacing: 3

                    Row {
                        width: parent.width
                        spacing: 9

                        Text {
                            width: Math.min(implicitWidth,
                                parent.width - openLabel.width
                                - parent.spacing)
                            text: resultDelegate.model.display
                            color: launcher.primaryText
                            font.pixelSize: 16
                            elide: Text.ElideRight
                        }

                        Text {
                            id: openLabel
                            anchors.verticalCenter: parent.verticalCenter
                            text: words.i18n("OPEN")
                            visible: resultDelegate.alreadyOpen
                            color: tone.openTag
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                    }

                    Text {
                        width: parent.width
                        text: resultDelegate.model.subtext
                            || resultDelegate.model.category || words.i18n("Result")
                        color: launcher.secondaryText
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }

                // A quiet capsule with a fine edge, 32 tall, as a quick
                // action's button.
                Rectangle {
                    id: rowPill
                    objectName: "result-pill-" + resultDelegate.index
                    anchors.verticalCenter: parent.verticalCenter
                    visible: resultDelegate.pill.length > 0
                    width: rowPillLabel.implicitWidth + 32
                    height: 32
                    radius: 16
                    color: rowPillTap.pressed ? tone.actionPressed
                        : rowPillTap.containsMouse ? tone.actionHover : tone.actionFill
                    border.width: 1
                    border.color: tone.actionEdge
                    scale: rowPillTap.pressed ? 0.96 : 1
                    Behavior on scale { NumberAnimation { duration: launcher.ms(140); easing.type: Easing.OutCubic } }
                    Accessible.role: Accessible.Button
                    Accessible.name: resultDelegate.pill.length > 0
                        ? words.i18nc("a pill, then the result it acts on", "%1: %2", resultDelegate.pill, resultDelegate.model.display || "") : ""
                    Accessible.onPressAction: launcher.runResult(resultDelegate.index)
                    Text {
                        id: rowPillLabel
                        anchors.centerIn: parent
                        text: resultDelegate.pill
                        color: launcher.primaryText
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    // Taken here, so the row's own tap does not open it again.
                    MouseArea {
                        id: rowPillTap
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !launcher.guestDragged && !launcher.applicationLaunchPending
                        onClicked: launcher.runResult(resultDelegate.index)
                    }
                }
                // Right goes in among the rows under the highlighted result;
                // once in, the mark turns back toward it, as Left does.
                SuiteIcon {
                    id: enterMark
                    objectName: "children-mark-" + resultDelegate.index
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    visible: resultDelegate.current && resultDelegate.hasChildren
                    glyph: resultDelegate.childrenEntered ? "chevron-left" : "chevron-right"
                    opacity: resultDelegate.childrenEntered ? 0.66 : 1
                }
            }

            // Set in from the result's name, so the rows read as apart from
            // the result itself, and close together under it. Open With is
            // the label over a file's actions: quiet, never lit, and a tap
            // still opens the applications for the file.
            Column {
                id: deviceChildren
                x: 12 + 44 + 24 - 12
                y: resultsArea.rowHeight
                width: parent.width - x - 12
                spacing: 2
                Repeater {
                    model: resultDelegate.childRows
                    delegate: Item {
                        id: childRow
                        required property var modelData
                        required property int index
                        objectName: "child-" + resultDelegate.index + "-" + index
                        Accessible.role: Accessible.Button
                        readonly property bool action: !!modelData.action
                        readonly property bool label: launcher.childIsLabel(modelData)
                        Accessible.name: modelData.status ? words.i18nc("a setting, then its state", "%1 · %2", modelData.label, modelData.status) : modelData.label
                        width: deviceChildren.width
                        height: 32
                        readonly property bool chosen: resultDelegate.current && !label
                            && launcher.selectedChildKey === launcher.childKey(modelData)
                        // The pill hugs its words.
                        Item {
                            objectName: "child-pill-" + resultDelegate.index + "-" + childRow.index
                            width: Math.min(parent.width, childText.implicitWidth + 24)
                            height: parent.height
                            RaisedKey {
                                anchors.fill: parent
                                tone: resultsArea.tone
                                fadeDuration: launcher.ms(120)
                                shown: childRow.chosen
                            }
                        }
                        Text {
                            id: childText
                            x: 12; width: parent.width - x - 12; height: parent.height
                            text: launcher.childLaunchFailed && launcher.selectedChildKey === launcher.childKey(childRow.modelData)
                                ? (childRow.action ? words.i18nc("an action, then why it did not happen", "%1 · Couldn't do that—try again", childRow.modelData.label)
                                    : words.i18nc("a setting, then why it did not open", "%1 · Couldn't open settings—try again", childRow.modelData.label))
                                : childRow.modelData.status ? words.i18nc("a setting, then its state", "%1 · %2", childRow.modelData.label, childRow.modelData.status)
                                : childRow.modelData.label
                            font.pixelSize: childRow.action ? 15 : 12
                            color: childRow.action && !childRow.label ? launcher.primaryText : launcher.secondaryText
                            verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                        }
                        HoverHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
                            // Only while over it: letting go, its point resets.
                            onPointChanged: if (hovered && !childRow.label)
                                resultsArea.pointerOver(resultDelegate.index, point.scenePosition, launcher.childKey(childRow.modelData))
                        }
                        TapHandler {
                            enabled: !launcher.guestDragged && !launcher.applicationLaunchPending
                            onPressedChanged: if (pressed) {
                                resultList.currentIndex = resultDelegate.index
                                launcher.searchResults.pinSelection(resultDelegate.index)
                                launcher.selectedChildKey = launcher.childKey(childRow.modelData)
                            }
                            onTapped: launcher.openChildSettings()
                        }
                    }
                }
            }
            Item {
            id: resultTarget
            width: parent.width
            height: resultsArea.rowHeight
            HoverHandler {
                id: hover
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
                onPointChanged: if (hovered) resultsArea.pointerOver(resultDelegate.index, point.scenePosition)
            }
            TapHandler {
                enabled: !launcher.guestDragged && !launcher.applicationLaunchPending
                longPressThreshold: 0.5
                // Nothing moves under a press: choosing this row on press would
                // fold the highlighted row's actions away and scroll a row cut
                // off at the foot into view, so the rows slid under the pointer
                // and the release, landing on another row, was no tap. The row
                // is chosen as the tap ends, and it is the one that opens.
                onPressedChanged: if (pressed) pointerDwell.stop()
                onTapped: {
                    resultsArea.choose(resultDelegate.index)
                    launcher.runResult(launcher.searchResults.selectedRow())
                }
                onLongPressed: {
                    resultsArea.choose(resultDelegate.index)
                    launcher.showResultSheet(resultDelegate.index, resultTarget, point.position)
                }
            }
            TapHandler {
                enabled: !launcher.guestDragged && !launcher.applicationLaunchPending
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                acceptedButtons: Qt.RightButton
                onTapped: eventPoint => launcher.showResultSheet(resultDelegate.index, resultTarget, eventPoint.position)
            }
            }
        }
    }
    // More below: the list's last row in view fades into the sheet, as when
    // the keys cut the sheet short.
    Rectangle {
        objectName: "search-result-more"
        anchors.left: resultList.left
        anchors.right: resultList.right
        anchors.bottom: resultList.bottom
        height: 24
        visible: resultList.contentHeight > resultList.height + 1 && !resultList.atYEnd
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(launcher.surfaceColor.r, launcher.surfaceColor.g, launcher.surfaceColor.b, 0) }
            GradientStop { position: 1; color: launcher.surfaceColor }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: query.text.length > 0
            && !launcher.searchResults.querying
            && resultList.count === 0
            && !askAnswer.visible
        objectName: "web-fallback"
        Accessible.role: Accessible.Button
        Accessible.name: text
        Accessible.onPressAction: launcher.submit()
        text: words.i18n("Search the web for “%1”", query.text)
        color: launcher.secondaryText
        font.pixelSize: 15
        width: parent.width - 28
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        TapHandler { onTapped: launcher.submit() }
    }
}
