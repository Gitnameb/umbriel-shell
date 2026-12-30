import QtQuick

// The keys of the on-screen keyboard. They fit in the width that it is given, and its height follows.
Item {
    id: root
    // Free space above them.
    property int topSpace: 0
    property real maximumHeight: 540
    // The first row, with keys such as Escape or the arrows.
    property bool hasTools: true
    readonly property var rows: ScreenKeyboard.rows
    readonly property int padding: 8
    // Width in keys of the widest row of letters, with the keys at its ends. The rest adapts to it, not to change the size.
    readonly property real columns: Math.max(10, ...(ScreenKeyboard.keys?.letters ?? []).map((row, i) => row.length + (i === 2 ? 3 : 0)))
    readonly property real unit: (width - 2 * padding) / columns
    readonly property int rowHeight: Math.round(Math.max(36, Math.min(unit * 0.72, (maximumHeight - 2 * padding) / 5.8)))
    readonly property int toolHeight: hasTools ? Math.round(rowHeight * 0.8) : 0
    implicitHeight: topSpace + 2 * padding + toolHeight + 5 * rowHeight

    Column {
        id: grid
        x: root.padding
        y: root.padding + root.topSpace
        width: parent.width - 2 * root.padding
        Repeater {
            model: root.rows.length
            Row {
                id: row
                required property int index
                visible: index > 0 || root.hasTools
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
        // From the space bar it moves the cursor, and from the backspace to the left it erases words.
        function slide(touch, distance) {
            const key = touch.item.key;
            const isSpace = key.role === "space";
            if (ScreenKeyboard.isOwn || !isSpace && key.key !== "BackSpace") {
                return;
            }
            const step = isSpace ? 12 : 34;
            const steps = Math.trunc(distance / step);
            if (steps === touch.steps || !isSpace && steps >= touch.steps) {
                return;
            }
            // What starts as a slide is not a press.
            touch.isDone = true;
            hold.stop();
            if (isSpace) {
                ScreenKeyboard.moveCursor(steps - touch.steps);
            } else {
                for (let i = steps; i < touch.steps; i++) {
                    ScreenKeyboard.eraseWord();
                }
            }
            touch.steps = steps;
        }
        onPressed: points => {
            for (const point of points) {
                const item = keyAt(point.x, point.y);
                if (!item) {
                    continue;
                }
                // The one before is typed first, although its finger is still down.
                Object.keys(touches).forEach(id => finish(Number(id)));
                touches[point.pointId] = { item, isDone: false, x: point.x, steps: 0 };
                if (item.key.role === "character" && !ScreenKeyboard.isOwn) {
                    bubble.show(item);
                }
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
                    continue;
                }
                const touch = touches[point.pointId];
                if (touch) {
                    slide(touch, point.x - touch.x);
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

    // The character being pressed, larger over its key, as the finger covers it. Not with a password.
    Rectangle {
        id: bubble
        property Item item: null
        readonly property bool isHeld: item !== null && fingers.pressed.includes(item) && choices.finger === -1
        function show(key) {
            const position = key.mapToItem(root, 0, 0);
            label.text = key.key.label;
            width = Math.max(key.width, root.rowHeight * 1.15);
            x = Math.max(2, Math.min(root.width - width - 2, position.x + (key.width - width) / 2));
            y = Math.max(2, position.y - height + 4);
            item = key;
            lingering.restart();
        }
        // A quick touch would not let it be seen.
        Timer { id: lingering; interval: 90 }
        visible: opacity > 0
        opacity: isHeld || lingering.running && choices.finger === -1 ? 1 : 0
        Behavior on opacity { enabled: !bubble.isHeld; NumberAnimation { duration: 90 } }
        height: root.rowHeight * 1.15
        radius: 14
        color: Theme.raise(Theme.solidSurface, 1.8)
        Text {
            id: label
            anchors.centerIn: parent
            textFormat: Text.PlainText
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Math.round(root.rowHeight * 0.6) }
        }
    }

    // The other characters of a key, above it: slide to one and let go.
    Rectangle {
        id: choices
        property int finger: -1
        property int index: 0
        property var options: []
        readonly property real cell: Math.min(Math.max(40, root.unit * 0.8), (root.width - 16) / Math.max(1, options.length))
        function open(id, item) {
            const position = item.mapToItem(root, 0, 0);
            options = item.key.others;
            x = Math.max(4, Math.min(root.width - width - 4, position.x + item.width / 2 - cell / 2 - 4));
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
        border { width: 1; color: Theme.raise(Theme.solidSurface, 1.8) }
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
