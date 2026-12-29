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
    // On its way to be on or off.
    property alias isBusy: iconSwitch.isBusy
    readonly property bool filled: active && !hasDetails
    readonly property real fill: hasDetails ? 0 : iconSwitch.fill
    readonly property color ink: Theme.mix(Theme.text, Theme.background, fill)
    signal toggled()
    signal expanded(bool byKeyboard)

    function focusDetails() {
        details.forceActiveFocus();
    }

    implicitWidth: 156
    implicitHeight: 56
    radius: 14
    color: Theme.mix(body.containsMouse ? Theme.highlight : Theme.surface, body.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent, fill)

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
    TileSwitch {
        id: iconSwitch
        x: 7
        anchors.verticalCenter: parent.verticalCenter
        activeFocusOnTab: true
        glyph: root.glyph
        isSwitch: root.hasDetails
        active: root.active
        onToggled: root.toggled()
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
