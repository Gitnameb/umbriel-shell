import QtQuick

// Icon of a tile. As a switch it has its own background and can be pressed.
Rectangle {
    id: root
    property alias glyph: icon.name
    property color ink: active ? Theme.background : Theme.text
    property bool active: false
    property bool isSwitch: true
    signal toggled()

    width: 42
    height: 42
    radius: 12
    color: !isSwitch ? "transparent"
        : active ? (mouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
        : Theme.raise(Theme.highlight, mouse.containsMouse ? 1.6 : 1.2)
    border { width: activeFocus && isSwitch ? 2 : 0; color: active ? Theme.text : Theme.accent }
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.toggled())

    Glyph {
        id: icon
        anchors.centerIn: parent
        size: 20
        color: root.ink
    }
    MouseArea {
        id: mouse
        enabled: root.isSwitch
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.toggled()
    }
}
