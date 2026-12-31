import QtQuick

// Big round button, for what is done in a hurry.
Rectangle {
    id: root
    property string text: ""
    property string glyph: ""
    property bool isMain: false
    property color accent: Theme.accent
    readonly property real implicitTextWidth: content.width
    readonly property alias isUnder: mouse.containsMouse
    readonly property color ink: isMain ? Theme.background : Theme.text
    signal clicked()

    width: Math.max(90, content.width + 36)
    height: 40
    radius: 20
    color: isMain ? (mouse.containsMouse ? Theme.raise(accent, 1.1) : accent) : mouse.containsMouse ? Theme.highlight : Theme.surface
    border { width: activeFocus ? 2 : 0; color: isMain ? Theme.text : Theme.accent }
    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: enabled
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked())
    Row {
        id: content
        anchors.centerIn: parent
        spacing: 8
        Glyph { visible: root.glyph !== ""; anchors.verticalCenter: parent.verticalCenter; name: root.glyph; size: 16; color: root.ink }
        Text { anchors.verticalCenter: parent.verticalCenter; text: root.text; color: root.ink; font { family: Theme.fontFamily; pixelSize: Theme.fontSize } }
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
