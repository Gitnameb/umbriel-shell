import QtQuick

// Large button of a page: icon above its text. With `dangerous` it asks for a second click.
Rectangle {
    id: root
    property string glyph: ""
    property string label: ""
    property bool dangerous: false
    property bool armed: false
    readonly property color ink: dangerous ? Theme.warning : Theme.text
    signal clicked()

    function press() {
        if (dangerous && !armed) {
            armed = true;
            return;
        }
        armed = false;
        clicked();
    }

    implicitHeight: 64
    radius: 14
    color: mouse.containsMouse ? Theme.highlight : Theme.surface
    border { width: activeFocus ? 2 : armed ? 1 : 0; color: activeFocus ? Theme.accent : Theme.warning }
    activeFocusOnTab: true
    onVisibleChanged: armed = false
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.press())
    Column {
        anchors.centerIn: parent
        spacing: 5
        Glyph { anchors.horizontalCenter: parent.horizontalCenter; size: 20; name: root.glyph; color: root.ink }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.armed ? Translations.t.clickAgain : root.label
            color: root.ink
            font { family: Theme.fontFamily; pixelSize: 12 }
        }
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.press() }
}
