import QtQuick
import Quickshell
import Quickshell.Wayland

// The on-screen keyboard, at the bottom of the screen. It never takes the focus from the window that is being written in.
PanelWindow {
    id: root
    readonly property var rows: ScreenKeyboard.rows
    readonly property bool shown: ScreenKeyboard.isOpen && rows.length > 0
    // Width in keys of the widest row of letters, with the keys at its ends. The rest adapts to it, not to change the size.
    readonly property real columns: Math.max(10, ...(ScreenKeyboard.keys?.letters ?? []).map((row, i) => row.length + (i === 2 ? 3 : 0)))
    readonly property int available: screen?.width ?? 1280
    readonly property int padding: 8
    readonly property int panelWidth: Math.min(available - 16, Math.round(620 + (available - 636) * ScreenKeyboard.size))
    readonly property real unit: (panelWidth - 2 * padding) / columns
    // Never more than half of the screen.
    readonly property int rowHeight: Math.round(Math.max(36, Math.min(unit * 0.72, ((screen?.height ?? 720) * 0.5 - 2 * padding) / 5.8)))
    readonly property int toolHeight: Math.round(rowHeight * 0.8)

    screen: Quickshell.screens.find(s => s.name === ScreenKeyboard.output) ?? Quickshell.screens[0]
    // It leaves after sliding out.
    visible: shown || leaving.running
    onShownChanged: {
        if (!shown) {
            leaving.restart();
        }
    }
    Timer { id: leaving; interval: 200 }
    anchors { bottom: true }
    // The bar is not there with a window in fullscreen, such as a game.
    readonly property bool hasBar: !Settings.autoHideBar && !Umbriel.windows.some(w => w.fullscreen
        && Umbriel.workspaces.some(e => e.id === w.workspace && e.active && e.output === ScreenKeyboard.output))
    margins.bottom: 8 + (hasBar ? Theme.barHeight : 0)
    implicitWidth: panelWidth
    implicitHeight: 2 * padding + toolHeight + 5 * rowHeight
    // The bar makes room for it.
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "shell-keyboard"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    Region { id: blurred; item: panel; radius: panel.radius }
    Binding {
        target: ScreenKeyboard
        property: "reservedHeight"
        value: root.shown ? root.implicitHeight + 8 : 0
    }
    Binding {
        target: ScreenKeyboard
        property: "coveredHeight"
        value: root.shown ? root.implicitHeight + root.margins.bottom : 0
    }

    Rectangle {
        id: panel
        width: parent.width
        height: parent.height
        y: root.shown ? 0 : height + 60
        opacity: root.shown ? 1 : 0
        radius: 18
        color: Theme.panel
        border { width: 1; color: Theme.panelBorder }
        Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 120 } }

        Column {
            id: grid
            x: root.padding
            y: root.padding
            width: parent.width - 2 * root.padding
            Repeater {
                model: root.rows.length
                Row {
                    id: row
                    required property int index
                    readonly property var rowKeys: root.rows[index] ?? []
                    readonly property real total: rowKeys.reduce((sum, key) => sum + (key.width ?? 1), 0)
                    // The tools and the functions fill the width; the letters keep theirs, whatever the row.
                    readonly property real keyWidth: index < 2 || total > root.columns ? grid.width / total : root.unit
                    // In the last rows, what is left goes to the keys at the ends or to the space bar.
                    readonly property real rest: index >= 4 ? grid.width - total * keyWidth : 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: index === 0 ? root.toolHeight : root.rowHeight
                    Repeater {
                        id: rowRepeater
                        model: row.rowKeys.length
                        ScreenKeyboardKey {
                            id: keyItem
                            required property int index
                            readonly property bool isEnd: index === 0 || index === row.rowKeys.length - 1
                            key: row.rowKeys[index] ?? ({})
                            width: row.keyWidth * (key.width ?? 1) + (row.index === 4 ? (isEnd ? row.rest / 2 : 0) : key.role === "space" ? row.rest : 0)
                            height: row.height
                            isSmall: row.index === 0
                            isDown: fingers.pressed.includes(keyItem)
                            isHovered: pointer.hovered && !isDown && fingers.keyAt(pointer.point.position.x, pointer.point.position.y) === keyItem
                        }
                    }
                }
            }
        }
        // The keys only draw themselves: this handles several fingers at once, as when typing fast.
        MultiPointTouchArea {
            id: fingers
            // What each finger or the mouse is on, by its number: { item, isRepeating }.
            property var touches: ({})
            property var pressed: []

            anchors.fill: parent
            mouseEnabled: true
            maximumTouchPoints: 10
            function keyAt(x, y) {
                const line = grid.childAt(Math.max(0, Math.min(grid.width - 1, x - grid.x)), Math.max(0, Math.min(grid.height - 1, y - grid.y)));
                return line?.childAt?.(x - grid.x - line.x, 1) ?? null;
            }
            function refresh() {
                pressed = Object.values(touches).map(t => t.item);
            }
            function finish(id) {
                const touch = touches[id];
                if (!touch) {
                    return;
                }
                delete touches[id];
                if (choices.finger === id) {
                    ScreenKeyboard.press(touch.item.key, choices.options[choices.index]);
                    choices.finger = -1;
                } else if (!touch.isDone) {
                    ScreenKeyboard.press(touch.item.key);
                }
                refresh();
            }
            onPressed: points => {
                for (const point of points) {
                    const item = keyAt(point.x, point.y);
                    if (!item) {
                        continue;
                    }
                    // The one before is typed first, although its finger is still down.
                    Object.keys(touches).forEach(id => finish(Number(id)));
                    touches[point.pointId] = { item, isDone: false };
                    hold.finger = point.pointId;
                    hold.interval = 380;
                    hold.restart();
                }
                refresh();
            }
            onUpdated: points => {
                for (const point of points) {
                    if (choices.finger === point.pointId) {
                        choices.moveTo(point.x);
                    }
                }
            }
            onReleased: points => {
                for (const point of points) {
                    finish(point.pointId);
                }
            }
            onCanceled: {
                touches = {};
                choices.finger = -1;
                refresh();
            }
            // Holding a key repeats it or shows its other characters.
            Timer {
                id: hold
                property int finger: -1
                onTriggered: {
                    const touch = fingers.touches[finger];
                    const key = touch?.item.key;
                    if (key?.repeats) {
                        touch.isDone = true;
                        ScreenKeyboard.press(key);
                        interval = 45;
                        restart();
                    } else if (key?.others?.length > 0) {
                        choices.open(finger, touch.item);
                    }
                }
            }
        }
        HoverHandler { id: pointer; acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad }

        // The other characters of a key, above it: slide to one and let go.
        Rectangle {
            id: choices
            property int finger: -1
            property int index: 0
            property var options: []
            readonly property real cell: Math.min(Math.max(40, root.unit * 0.8), (panel.width - 16) / Math.max(1, options.length))
            function open(id, item) {
                const position = item.mapToItem(panel, 0, 0);
                options = item.key.others;
                x = Math.max(4, Math.min(panel.width - width - 4, position.x + item.width / 2 - cell / 2 - 4));
                y = Math.max(4, position.y - height);
                index = 0;
                finger = id;
            }
            function moveTo(position) {
                index = Math.max(0, Math.min(options.length - 1, Math.floor((position - x - 4) / cell)));
            }
            visible: finger !== -1
            width: options.length * cell + 8
            height: root.rowHeight + 8
            radius: 14
            color: Theme.solidSurface
            border { width: 1; color: Qt.lighter(Theme.solidSurface, 1.8) }
            Row {
                x: 4
                y: 4
                Repeater {
                    model: choices.options
                    Rectangle {
                        required property int index
                        required property string modelData
                        width: choices.cell
                        height: root.rowHeight
                        radius: 10
                        color: index === choices.index ? Theme.accent : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData
                            textFormat: Text.PlainText
                            color: parent.index === choices.index ? Theme.background : Theme.text
                            font { family: Theme.fontFamily; pixelSize: Math.round(root.rowHeight * 0.4) }
                        }
                    }
                }
            }
        }
    }
}
