import QtQuick

// Common clickable element of the bar and the menus.
Rectangle {
    id: root
    property string text: ""
    property string icon: ""
    // Dot on the icon.
    property bool dot: false
    // One of the icons in Glyph.qml, in the text color.
    property string glyph: ""
    // Several of them, each with its color: [{ name, color }].
    property var glyphs: []
    // Two short lines, one above the other, such as a number and its unit. They always take the same space.
    property var lines: []
    property bool active: false
    // Each icon is pressed on its own, and partClicked() says which: its name, or "lines".
    property bool isSplit: false
    // The one whose menu is open; empty for all of them.
    property string activePart: ""
    // In the bar: as tall as the workspace on screen while it is pointed at.
    property bool grows: false
    readonly property bool isGrown: grows && (active || mouse.containsMouse)
    // { name, start, end } of the one under the pointer. Between two of them, the nearest.
    readonly property var partUnder: isSplit && mouse.containsMouse ? parts.find(p => mouse.mouseX < p.end) ?? null : null
    readonly property var parts: {
        if (!isSplit) {
            return [];
        }
        const all = Array.from({ length: several.count }, (_, i) => several.itemAt(i)).filter(item => item).map(item => ({ name: item.modelData.name, item }));
        if (twoLines.visible) {
            all.push({ name: "lines", item: twoLines });
        }
        const ends = all.map((p, i) => i === all.length - 1 ? width : row.x + p.item.x + p.item.width + row.spacing / 2);
        return all.map((p, i) => ({ name: p.name, start: i === 0 ? 0 : ends[i - 1], end: ends[i] }));
    }
    signal partClicked(string name)
    // The keys that do the same: on the other side, only while it is pointed at. For the options of a menu.
    property string shortcut: ""
    // On the other side, quieter.
    property string endGlyph: ""
    property color textColor: Theme.text
    property int fontSize: Theme.fontSize
    property int maxWidth: 220
    property int padding: 8
    property int iconSize: 18
    // Smaller, in the same space.
    property real iconScale: 1
    property alias buttons: mouse.acceptedButtons
    // Whether it uses the wheel. Otherwise the wheel goes to the list the button is in.
    property bool scrollable: false
    // Whether Tab and the arrow keys can reach it.
    property bool focusable: false
    readonly property bool hovered: mouse.containsMouse
    // Of the icons, in the same space for nothing to move aside.
    property real growth: isGrown ? (isSplit && parts.length > 1 ? 1.08 : 1.15) : 1
    Behavior on growth { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    signal clicked(var event)
    signal scrolled(int steps)

    implicitHeight: isGrown ? 34 : 28
    Behavior on implicitHeight { enabled: root.grows; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    implicitWidth: Math.min(maxWidth, row.implicitWidth + 2 * padding)
    radius: Theme.radius
    color: (active && activePart === "") || mouse.containsMouse && !isSplit ? Theme.highlight : "transparent"
    border { width: activeFocus ? 2 : 0; color: Theme.accent }
    activeFocusOnTab: focusable && enabled
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked({ button: Qt.LeftButton }))

    Repeater {
        model: root.isSplit ? [root.partUnder, root.active ? root.parts.find(p => p.name === root.activePart) : null].filter((p, i, all) => p && all.indexOf(p) === i) : []
        Rectangle {
            required property var modelData
            x: modelData.start
            width: modelData.end - x
            height: root.height
            radius: root.radius
            color: Theme.raise(Theme.highlight, 1.4)
        }
    }
    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x: root.padding
        spacing: 7
        Image {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            source: root.icon
            scale: root.growth
            width: root.iconSize
            height: root.iconSize
            sourceSize: Qt.size(2 * root.iconSize, 2 * root.iconSize)
            NotificationDot {
                visible: root.dot
                anchors { top: parent.top; right: parent.right; margins: -3 }
            }
        }
        Glyph {
            visible: root.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            name: root.glyph
            size: root.iconSize
            color: root.textColor
            scale: root.iconScale * root.growth
        }
        Repeater {
            id: several
            model: root.glyphs
            Glyph {
                required property var modelData
                // The one that would be pressed, more than the rest.
                scale: root.growth * (root.partUnder?.name === modelData.name ? 1.15 : 1)
                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                anchors.verticalCenter: parent.verticalCenter
                name: modelData.name
                color: modelData.color
            }
        }
        Column {
            id: twoLines
            visible: root.lines.length > 0
            scale: root.growth
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            Repeater {
                model: root.lines
                Text {
                    required property string modelData
                    required property int index
                    width: parent.width
                    height: index === 0 ? 10 : 9
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    color: index === 0 ? root.textColor : Theme.mutedText
                    font { family: Theme.fontFamily; pixelSize: index === 0 ? 10 : 8; weight: index === 0 ? Font.DemiBold : Font.Normal }
                }
            }
        }
        Text {
            visible: root.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.maxWidth - (root.icon !== "" || root.glyph !== "" ? 41 : 16) - (keys.visible ? keys.width + 8 : 0) - (root.endGlyph !== "" ? 26 : 0))
            text: root.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.textColor
            font.family: Theme.fontFamily
            font.pixelSize: root.fontSize
        }
    }
    Glyph {
        visible: root.endGlyph !== ""
        anchors { right: parent.right; rightMargin: root.padding; verticalCenter: parent.verticalCenter }
        name: root.endGlyph
        color: Theme.mutedText
        scale: 0.85
    }
    Text {
        id: keys
        visible: root.shortcut !== "" && (mouse.containsMouse || root.activeFocus)
        anchors { right: parent.right; rightMargin: root.padding; verticalCenter: parent.verticalCenter }
        text: root.shortcut
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: event => {
            root.clicked(event);
            if (root.partUnder && event.button === Qt.LeftButton) {
                root.partClicked(root.partUnder.name);
            }
        }
        onWheel: event => {
            event.accepted = root.scrollable;
            if (root.scrollable) {
                root.scrolled(event.angleDelta.y > 0 ? 1 : -1);
            }
        }
    }
}
