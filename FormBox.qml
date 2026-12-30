import QtQuick

// Piece of a form. Those that follow each other make a group: only the first and the last have round corners. With opens or a switch it is a
// button; what else it has goes inside.
Rectangle {
    id: root
    property bool first: false
    property bool last: false
    property string glyph: ""
    property string title: ""
    // At the end, dimmed.
    property string value: ""
    // Nothing is written yet: the title says what goes there.
    property bool isEmpty: false
    property bool opens: false
    property bool hasSwitch: false
    property bool checked: false
    // Round mark of the options of which only one can be chosen.
    property bool hasMark: false
    // The one that the days of the month change.
    property bool isChosen: false
    property bool isValid: true
    // Pressed without any mark that tells.
    property bool isPressable: false
    readonly property bool isButton: opens || hasSwitch || hasMark || isPressable
    signal clicked()

    width: parent?.width ?? 0
    height: 42
    color: isButton && mouse.containsMouse ? Theme.highlight : Theme.surface
    topLeftRadius: first ? 14 : 4
    topRightRadius: topLeftRadius
    bottomLeftRadius: last ? 14 : 4
    bottomRightRadius: bottomLeftRadius
    border { width: isChosen || activeFocus || !isValid ? 2 : 0; color: isValid ? Theme.accent : Theme.warning }
    activeFocusOnTab: isButton && enabled
    opacity: enabled ? 1 : 0.5
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked())

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.isButton
        hoverEnabled: true
        onClicked: root.clicked()
    }
    Glyph { visible: root.glyph !== ""; x: 14; anchors.verticalCenter: parent.verticalCenter; name: root.glyph; color: Theme.mutedText }
    Rectangle {
        visible: root.hasMark
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        radius: 8
        color: "transparent"
        border { width: 2; color: root.checked ? Theme.accent : Theme.mutedText }
        Rectangle { visible: root.checked; anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: Theme.accent }
    }
    Text {
        id: name
        anchors { left: parent.left; leftMargin: root.glyph !== "" || root.hasMark ? 44 : 16; verticalCenter: parent.verticalCenter }
        // What is at the end is shortened first.
        width: Math.min(implicitWidth, parent.width - anchors.leftMargin - (root.opens ? 40 : root.hasSwitch ? 62 : 16))
        text: root.title
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.isEmpty ? Theme.mutedText : Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    Text {
        visible: text !== ""
        anchors { left: name.right; leftMargin: 12; right: parent.right; rightMargin: root.opens ? 34 : 14; verticalCenter: parent.verticalCenter }
        text: root.value
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    Glyph { visible: root.opens; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } size: 16; name: "chevron-right"; color: Theme.mutedText }
    ToggleSwitch { visible: root.hasSwitch; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } enabled: false; checked: root.checked }
}
