import QtQuick

// Round button with only an icon.
Rectangle {
    id: root
    property alias glyph: icon.name
    // Muted until it is pointed at, not to compete with what is next to it.
    property bool quiet: false
    signal clicked()

    implicitWidth: 34
    implicitHeight: 34
    radius: 17
    color: mouse.containsMouse ? Qt.lighter(Theme.highlight, 1.3) : "transparent"
    border { width: activeFocus ? 2 : 0; color: Theme.accent }
    activeFocusOnTab: true
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked())
    Glyph { id: icon; anchors.centerIn: parent; size: 18; color: root.quiet && !mouse.containsMouse && !root.activeFocus ? Theme.mutedText : Theme.text }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
