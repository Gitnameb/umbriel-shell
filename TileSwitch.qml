import QtQuick

// Icon of a tile. As a switch it has its own background and can be pressed.
Rectangle {
    id: root
    property alias glyph: symbol.name
    // An image instead of the glyph, which keeps its colors and is dimmed when it is off.
    property string icon: ""
    property color ink: Theme.mix(Theme.text, Theme.background, fill)
    property bool active: false
    // It is on its way to be on or off: it goes from one look to the other until it gets there.
    property bool isBusy: false
    // How much it looks turned on, from 0 to 1.
    property real glow: isPulsing ? (isBright ? 1 : 0.1) : active ? 1 : 0
    // Without a background of its own only the icon blinks, or the text of its tile could not be read.
    readonly property real fill: isSwitch || !isPulsing ? glow : active ? 1 : 0
    Behavior on glow { NumberAnimation { duration: root.isPulsing ? 550 : 150; easing.type: Easing.InOutSine } }
    property bool isPulsing: false
    property bool isBright: false
    onIsBusyChanged: {
        isPulsing = false;
        if (isBusy) {
            patience.restart();
        } else {
            patience.stop();
        }
    }
    // What takes no time does not blink.
    Timer {
        id: patience
        interval: 200
        onTriggered: {
            root.isBright = root.glow < 0.5;
            root.isPulsing = true;
        }
    }
    Timer { interval: 600; repeat: true; running: root.isPulsing; onTriggered: root.isBright = !root.isBright }
    property bool isSwitch: true
    signal toggled()

    width: 42
    height: 42
    radius: 12
    color: !isSwitch ? "transparent"
        : Theme.mix(Theme.raise(Theme.highlight, mouse.containsMouse ? 1.6 : 1.2),
            mouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent, icon === "" ? glow : 0)
    border { width: activeFocus && isSwitch ? 2 : 0; color: active && icon === "" ? Theme.text : Theme.accent }
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.toggled())

    Glyph {
        id: symbol
        visible: root.icon === ""
        anchors.centerIn: parent
        size: 20
        color: root.ink
        opacity: root.isSwitch || !root.isPulsing ? 1 : 0.2 + 0.8 * root.glow
    }
    Image {
        visible: root.icon !== ""
        anchors.centerIn: parent
        width: 24
        height: 24
        sourceSize: Qt.size(48, 48)
        source: root.icon
        opacity: root.active ? 1 : 0.35
    }
    MouseArea {
        id: mouse
        enabled: root.isSwitch
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.toggled()
    }
}
