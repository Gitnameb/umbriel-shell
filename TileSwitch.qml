import QtQuick

// Icon of a tile. As a switch it has its own background and can be pressed.
Rectangle {
    id: root
    property alias glyph: symbol.name
    // An image instead of the glyph, which keeps its colors and is dimmed when it is off.
    property string icon: ""
    property color ink: active ? Theme.background : Theme.text
    property bool active: false
    property bool isSwitch: true
    signal toggled()

    width: 42
    height: 42
    radius: 12
    color: !isSwitch ? "transparent"
        : active && icon === "" ? (mouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
        : Theme.raise(Theme.highlight, mouse.containsMouse ? 1.6 : 1.2)
    border { width: activeFocus && isSwitch ? 2 : 0; color: active && icon === "" ? Theme.text : Theme.accent }
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.toggled())

    Glyph {
        id: symbol
        visible: root.icon === ""
        anchors.centerIn: parent
        size: 20
        color: root.ink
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
