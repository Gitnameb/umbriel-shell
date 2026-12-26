import QtQuick

// Quick setting: a click toggles it and the arrow, if any, opens more options.
Rectangle {
    id: root
    property string glyph: ""
    property string title: ""
    property string status: ""
    property bool active: false
    property bool hasArrow: false
    readonly property color ink: active ? Theme.background : Theme.text
    signal clicked()
    signal expanded(bool byKeyboard)

    function focusArrow() {
        arrow.forceActiveFocus();
    }

    implicitWidth: 156
    implicitHeight: 56
    radius: 14
    color: active ? (mouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
        : mouse.containsMouse ? Theme.highlight : Theme.surface
    border { width: activeFocus ? 2 : 0; color: active ? Theme.text : Theme.accent }
    activeFocusOnTab: true
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked())

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
    Glyph {
        id: icon
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        size: 20
        name: root.glyph
        color: root.ink
    }
    Column {
        anchors { left: icon.right; leftMargin: 10; right: parent.right; rightMargin: root.hasArrow ? 30 : 8; verticalCenter: parent.verticalCenter }
        spacing: 1
        component Line: Text {
            width: parent.width
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.ink
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
        Line { text: root.title; font.weight: Font.DemiBold }
        Line { text: root.status; font.pixelSize: 11; opacity: 0.75 }
    }
    Rectangle {
        id: arrow
        visible: root.hasArrow
        anchors { right: parent.right; rightMargin: 3; verticalCenter: parent.verticalCenter }
        width: 26
        height: parent.height - 10
        radius: 10
        color: area.containsMouse ? Qt.alpha(root.ink, 0.15) : "transparent"
        border { width: activeFocus ? 2 : 0; color: root.active ? Theme.text : Theme.accent }
        activeFocusOnTab: true
        Keys.onPressed: event => KeyNav.handle(arrow, event, () => root.expanded(true))
        Glyph { anchors.centerIn: parent; size: 16; name: "chevron-right"; color: root.ink }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.expanded(false) }
    }
}
