import QtQuick
import Quickshell

// What arrived at the left, by application, and what is chosen whole at the right: a group, or one of those inside it.
Item {
    id: root
    // Where the line of the launcher is.
    property real splitAt: 0
    signal opened()

    readonly property var groups: Notifications.byApp
    // Groups showing what is inside. They close with the tab, which goes back to the newest.
    property var expanded: []
    property string chosen: ""
    onVisibleChanged: {
        expanded = [];
        chosen = "";
        list.positionViewAtBeginning();
    }
    // A group is its key, and one inside it has its id too: [{ row, key, id }].
    readonly property var rows: Object.keys(groups).reduce((all, key) => [
        ...all,
        { row: key, key: key, id: 0 },
        ...(expanded.includes(key) && groups[key].length > 1 ? groups[key].map(n => ({ row: `${key}#${n.id}`, key: key, id: n.id })) : [])
    ], [])
    // With the chosen one gone, its group, or else the newest.
    readonly property var current: rows.find(r => r.row === chosen) ?? rows.find(r => r.row === chosen.replace(/#\d+$/, "")) ?? rows[0] ?? null
    readonly property var shown: !current ? [] : (groups[current.key] ?? []).filter(n => current.id === 0 || n.id === current.id)
    readonly property bool isEmpty: rows.length === 0 && Tasks.keys.length === 0

    function setExpanded(key, isOpen) {
        expanded = isOpen ? [...expanded.filter(k => k !== key), key] : expanded.filter(k => k !== key);
    }
    function press(row) {
        if (row.id === 0) {
            setExpanded(row.key, current?.row !== row.row || !expanded.includes(row.key));
        }
        chosen = row.row;
    }
    // The launcher keeps the keyboard and passes these on.
    function move(steps) {
        const index = rows.findIndex(r => r.row === current?.row);
        chosen = rows[Math.max(0, Math.min(rows.length - 1, index + steps))]?.row ?? "";
        list.positionViewAtIndex(rows.findIndex(r => r.row === chosen), ListView.Contain);
    }
    function expandCurrent(isOpen) {
        if (current) {
            const key = current.key;
            if (!isOpen) {
                chosen = key;
            }
            setExpanded(key, isOpen);
        }
    }
    function openCurrent() {
        if (shown.length === 1) {
            open(shown[0]);
        } else {
            expandCurrent(true);
        }
    }
    function removeCurrent() {
        remove(shown);
    }
    // The next one is chosen, for several to be removed in a row.
    function remove(notifications) {
        const index = rows.findIndex(r => r.row === current?.row);
        const next = current?.id ? rows[index + 1]?.key === current.key ? rows[index + 1].row : current.key
            : rows.slice(index + 1).find(r => r.key !== current?.key)?.row ?? "";
        if (notifications.length === shown.length && notifications.every(n => shown.includes(n))) {
            chosen = next;
        }
        Notifications.dismissAll(notifications);
    }
    function open(notification) {
        opened();
        Notifications.activate(notification);
    }

    component Label: Text {
        textFormat: Text.PlainText
        color: Theme.text
        elide: Text.ElideRight
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    component Title: Label { height: 28; verticalAlignment: Text.AlignVCenter; font.pixelSize: 17 }
    component HeaderButton: IconButton {
        y: -3
        tint: isChosen ? Theme.background : Theme.text
    }

    Label {
        visible: root.isEmpty
        anchors.centerIn: parent
        text: Translations.t.noNotifications
        color: Theme.mutedText
    }

    Item {
        id: listSide
        width: root.splitAt - 10
        height: parent.height
        Title { id: title; x: 8; width: parent.width - 90; text: Translations.t.notifications }
        HeaderButton {
            anchors { right: broom.left; rightMargin: 2 }
            glyph: "bell-off"
            isChosen: Notifications.doNotDisturb
            hint: Translations.t.doNotDisturb
            onClicked: Notifications.setQuiet(!Notifications.doNotDisturb)
        }
        HeaderButton {
            id: broom
            anchors.right: parent.right
            enabled: root.rows.length > 0
            opacity: enabled ? 1 : 0.4
            glyph: "broom"
            onClicked: Notifications.dismissAll(Notifications.recent.filter(n => !Notifications.ongoing.includes(n)))
        }
        // Only while it is on: for how long.
        Rectangle {
            id: quiet
            visible: Notifications.doNotDisturb
            y: 38
            width: parent.width
            height: visible ? 70 : 0
            radius: 14
            color: Theme.surface
            Label {
                x: 16
                y: 8
                width: parent.width - 32
                text: `${Translations.t.doNotDisturb} · ${Notifications.quietText}`
                font.pixelSize: 12
            }
            Row {
                x: 10
                y: 32
                spacing: 6
                Repeater {
                    model: Notifications.quietTimes
                    Rectangle {
                        id: time
                        required property string modelData
                        readonly property bool isChosen: Notifications.quietFor === modelData
                        width: (quiet.width - 38) / 4
                        height: 28
                        radius: 14
                        color: isChosen ? Theme.accent : timeArea.containsMouse ? Theme.raise(Theme.highlight, 1.3) : Theme.highlight
                        border { width: activeFocus ? 2 : 0; color: isChosen ? Theme.text : Theme.accent }
                        activeFocusOnTab: true
                        Keys.onPressed: event => KeyNav.handle(time, event, () => Notifications.setQuietFor(modelData))
                        Label {
                            anchors.centerIn: parent
                            text: Translations.t.quietTimes[time.modelData]
                            color: time.isChosen ? Theme.background : Theme.text
                            font.pixelSize: 12
                        }
                        MouseArea { id: timeArea; anchors.fill: parent; hoverEnabled: true; onClicked: Notifications.setQuietFor(time.modelData) }
                    }
                }
            }
        }
        ListView {
            id: list
            anchors { top: quiet.visible ? quiet.bottom : title.bottom; topMargin: quiet.visible ? 8 : 10; bottom: parent.bottom }
            width: parent.width
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            SmoothWheel { list: list }
            spacing: 2
            bottomMargin: 8
            header: Column {
                width: list.width
                spacing: 6
                bottomPadding: Tasks.keys.length > 0 ? 8 : 0
                Caption { visible: Tasks.keys.length > 0; text: Translations.t.tasks }
                Repeater {
                    model: ScriptModel { values: Tasks.keys }
                    TaskCard {
                        required property string modelData
                        task: modelData
                        width: list.width
                        onOpened: root.opened()
                    }
                }
                Caption { visible: Tasks.keys.length > 0 && root.rows.length > 0; text: Translations.t.tasksBefore; topPadding: 6 }
            }
            model: ScriptModel { values: root.rows; objectProp: "row" }
            delegate: Item {
                id: entry
                required property var modelData
                required property int index
                readonly property var group: root.groups[modelData.key] ?? []
                readonly property bool isInside: modelData.id !== 0
                // It can be gone while the row is still there.
                readonly property var notification: isInside ? group.find(n => n.id === modelData.id) ?? null : group[0] ?? null
                // Some pages send them without any text.
                readonly property string title: notification ? notification.summary || Notifications.nameOf(notification) : ""
                readonly property string body: notification ? Notifications.textOf(notification).replace(/\s+/g, " ") : ""
                readonly property bool isChosen: root.current?.row === modelData.row
                readonly property bool isOpen: root.expanded.includes(modelData.key)
                readonly property color ink: isChosen ? Theme.background : Theme.text
                readonly property color quietInk: isChosen ? Qt.alpha(Theme.background, 0.75) : Theme.mutedText
                // Each application is a card of its own, and only what is inside a group is joined to it.
                readonly property real gap: !isInside && index > 0 ? 6 : 0
                width: ListView.view.width
                height: gap + card.height
                Rectangle {
                    id: card
                    y: entry.gap
                    width: parent.width
                    height: entry.isInside ? 36 : 62
                    topLeftRadius: entry.isInside ? 4 : 14
                    topRightRadius: topLeftRadius
                    bottomLeftRadius: root.rows[entry.index + 1]?.key === entry.modelData.key ? 4 : 14
                    bottomRightRadius: bottomLeftRadius
                    color: entry.isChosen ? Theme.accent : area.containsMouse || toggle.containsMouse ? Theme.highlight : Theme.surface

                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: event => {
                            if (event.button === Qt.RightButton) {
                                root.remove(entry.isInside ? [entry.notification] : entry.group);
                            } else {
                                root.press(entry.modelData);
                            }
                        }
                        onDoubleClicked: event => {
                            if (event.button === Qt.LeftButton && (entry.isInside || entry.group.length === 1)) {
                                root.open(entry.notification);
                            }
                        }
                    }
                    NotificationPicture {
                        id: picture
                        // Smaller inside a group, and centered with that of the application.
                        x: entry.isInside ? 17 : 12
                        width: entry.isInside ? 22 : 32
                        height: width
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: entry.notification ? Notifications.glyph(entry.notification) : ""
                        source: !entry.notification ? "" : entry.isInside ? Notifications.pictureOf(entry.notification) : Notifications.groupPicture(entry.notification)
                    }
                    Column {
                        visible: !entry.isInside
                        x: picture.visible ? 56 : 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x - 14
                        spacing: 1
                        Label {
                            width: parent.width - (counter.visible ? 44 : 0)
                            text: entry.notification ? Notifications.groupHeader(entry.notification) : ""
                            color: entry.quietInk
                            font.pixelSize: 11
                        }
                        Label { width: parent.width; text: entry.title; color: entry.ink; font.weight: Font.Medium }
                        Label { visible: text !== ""; width: parent.width; text: entry.body; color: entry.quietInk; font.pixelSize: 11 }
                    }
                    // Inside a group, a single line.
                    Label {
                        id: summary
                        visible: entry.isInside
                        // Under the texts of its group.
                        x: 56
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, arrivedAt.x - x - 8)
                        text: entry.title
                        color: entry.ink
                        font.weight: Font.Medium
                    }
                    Label {
                        visible: entry.isInside
                        x: summary.x + summary.width + 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, arrivedAt.x - x - 8)
                        text: entry.body
                        color: entry.quietInk
                    }
                    Label {
                        id: arrivedAt
                        visible: entry.isInside
                        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        text: entry.notification ? Notifications.time(entry.notification) : ""
                        color: entry.quietInk
                        font.pixelSize: 11
                    }
                    // How many there are. Pressing it opens the group without choosing it.
                    Rectangle {
                        id: counter
                        visible: !entry.isInside && entry.group.length > 1
                        anchors { right: parent.right; top: parent.top; margins: 9 }
                        width: counterRow.implicitWidth + 12
                        height: 20
                        radius: 10
                        color: entry.isChosen ? Theme.background : Theme.highlight
                        Row {
                            id: counterRow
                            anchors.centerIn: parent
                            spacing: 2
                            Label { anchors.verticalCenter: parent.verticalCenter; text: entry.group.length; color: entry.isChosen ? Theme.accent : Theme.text; font { pixelSize: 11; weight: Font.DemiBold } }
                            Glyph { anchors.verticalCenter: parent.verticalCenter; size: 13; name: entry.isOpen ? "chevron-up" : "chevron-down"; color: entry.isChosen ? Theme.accent : Theme.text }
                        }
                        MouseArea {
                            id: toggle
                            anchors { fill: parent; margins: -6 }
                            hoverEnabled: true
                            onClicked: root.setExpanded(entry.modelData.key, !entry.isOpen)
                        }
                    }
                }
            }
        }
    }

    Item {
        id: detail
        // One page on its own, chosen inside the group of its browser, is told apart from the rest of them.
        readonly property bool isSite: Settings.groupsSites || (root.current?.id ?? 0) !== 0
        readonly property string app: !root.shown[0] ? "" : isSite && Notifications.siteOf(root.shown[0]) || Notifications.appKey(root.shown[0])
        readonly property string owner: root.shown[0] ? Notifications.appKey(root.shown[0]) : ""
        readonly property string mode: !root.shown[0] ? "" : app === owner ? Notifications.modeOf(app) : Notifications.modeFor(root.shown[0])
        visible: root.shown.length > 0
        x: root.splitAt + 10
        width: parent.width - x
        height: parent.height
        Title { x: 8; width: modes.x - 16; text: !root.shown[0] ? "" : (detail.isSite ? Notifications.nameOf(root.shown[0]) : root.shown[0].appName) || Translations.t.notifications }
        // How that application tells things from now on.
        Rectangle {
            id: modes
            visible: detail.app !== ""
            anchors { right: removeButton.left; rightMargin: 6 }
            width: modeRow.width
            height: modeRow.height
            radius: height / 2
            color: Theme.highlight
            Row {
                id: modeRow
                Repeater {
                    model: Notifications.modes
                    HeaderButton {
                        required property var modelData
                        glyph: modelData.glyph
                        isChosen: detail.mode === modelData.value
                        tint: isChosen ? Theme.background : Theme.mutedText
                        hint: modelData.name
                        hintDetail: modelData.about
                        onClicked: Notifications.setMode(detail.app, modelData.value, detail.app === detail.owner ? "" : Notifications.modeOf(detail.owner))
                    }
                }
            }
        }
        HeaderButton {
            id: removeButton
            anchors.right: parent.right
            glyph: "broom"
            onClicked: root.remove(root.shown)
        }
        ScrollColumn {
            y: 38
            width: parent.width
            maxHeight: parent.height - y
            bottomMargin: 8
            Repeater {
                model: ScriptModel { values: root.shown }
                NotificationDetail {
                    required property var modelData
                    notification: modelData
                    showsSite: !detail.isSite
                    width: detail.width
                    onOpened: root.open(modelData)
                    onLeaving: root.opened()
                    onRemoved: root.remove([modelData])
                }
            }
        }
    }
}
