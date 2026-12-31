import QtQuick

// Round button with only an icon.
Rectangle {
    id: root
    property alias glyph: icon.name
    // Muted until it is pointed at, not to compete with what is next to it.
    property bool quiet: false
    // The one in use among several: filled, as the tiles that are on.
    property bool isChosen: false
    readonly property bool hovered: mouse.containsMouse
    property color tint: Theme.text
    // Its name, on hover, and something else about it.
    property string hint: ""
    property string hintDetail: ""
    signal clicked()

    implicitWidth: 34
    implicitHeight: 34
    radius: 17
    color: isChosen ? Theme.accent : mouse.containsMouse ? Theme.raise(Theme.highlight, 1.3) : "transparent"
    border { width: activeFocus ? 2 : 0; color: isChosen ? Theme.text : Theme.accent }
    activeFocusOnTab: true
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked())
    Glyph { id: icon; anchors.centerIn: parent; size: 18; color: root.quiet && !mouse.containsMouse && !root.activeFocus ? Theme.mutedText : root.tint }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
    Loader {
        active: root.hint !== "" && root.hovered
        sourceComponent: Tooltip { anchorItem: root; visible: true; text: root.hint; detail: root.hintDetail }
    }
}
