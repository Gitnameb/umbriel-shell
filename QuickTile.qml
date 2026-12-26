import QtQuick

// Quick setting, as on Android: the icon is the switch and the rest of the tile opens more options. Tiles without more
// options are a single switch.
Rectangle {
    id: root
    property string glyph: ""
    property string title: ""
    property string status: ""
    property bool active: false
    property bool hasDetails: false
    readonly property bool filled: active && !hasDetails
    readonly property color ink: filled ? Theme.background : Theme.text
    signal toggled()
    signal expanded(bool byKeyboard)

    function focusDetails() {
        details.forceActiveFocus();
    }

    implicitWidth: 156
    implicitHeight: 56
    radius: 14
    color: filled ? (body.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
        : body.containsMouse ? Theme.highlight : Theme.surface

    MouseArea {
        id: body
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.hasDetails ? root.expanded(false) : root.toggled()
    }
    Column {
        anchors { left: iconSwitch.right; leftMargin: 8; right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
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
    // Focus ring of a tile that is a single switch.
    Rectangle {
        visible: iconSwitch.activeFocus && !root.hasDetails
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border { width: 2; color: root.filled ? Theme.text : Theme.accent }
    }
    Rectangle {
        id: iconSwitch
        x: 7
        anchors.verticalCenter: parent.verticalCenter
        width: 42
        height: 42
        radius: 12
        color: !root.hasDetails ? "transparent"
            : root.active ? (iconArea.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
            : Qt.lighter(Theme.highlight, iconArea.containsMouse ? 1.6 : 1.2)
        border { width: activeFocus && root.hasDetails ? 2 : 0; color: root.active ? Theme.text : Theme.accent }
        activeFocusOnTab: true
        Keys.onPressed: event => KeyNav.handle(iconSwitch, event, () => root.toggled())
        Glyph {
            anchors.centerIn: parent
            size: 20
            name: root.glyph
            color: root.active ? Theme.background : Theme.text
        }
        MouseArea {
            id: iconArea
            enabled: root.hasDetails
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.toggled()
        }
    }
    Rectangle {
        id: details
        visible: root.hasDetails
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border { width: activeFocus ? 2 : 0; color: Theme.accent }
        activeFocusOnTab: true
        Keys.onPressed: event => KeyNav.handle(details, event, () => root.expanded(true))
    }
}
