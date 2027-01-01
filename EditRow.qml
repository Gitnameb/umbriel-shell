import QtQuick

// Row of a page with a text that is edited in place: Enter saves it, and leaving without it keeps the old one.
Rectangle {
    id: root
    property string label: ""
    property string value: ""
    // Shown when it is empty.
    property string placeholder: ""
    property int minimumLength: 0
    property int maximumLength: 60
    property var pattern: null
    // Dots instead of the letters. What is saved is never in "value", so it is emptied once given.
    property bool isSecret: false
    readonly property bool valid: field.length >= minimumLength && (!pattern || pattern.test(field.text.trim()))
    property bool first: true
    property bool last: true
    signal edited(string text)

    onValueChanged: field.reset()
    implicitHeight: 60
    topLeftRadius: first ? 14 : 4
    topRightRadius: topLeftRadius
    bottomLeftRadius: last ? 14 : 4
    bottomRightRadius: bottomLeftRadius
    color: Theme.surface
    border { width: field.activeFocus ? 2 : 0; color: valid ? Theme.accent : Theme.warning }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: field.forceActiveFocus() }
    Text {
        x: 16
        y: 11
        text: root.label
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: 11 }
    }
    TextInput {
        id: field
        function reset() {
            text = root.value;
        }
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 16; rightMargin: 16; bottomMargin: 11 }
        activeFocusOnTab: true
        clip: true
        selectByMouse: true
        echoMode: root.isSecret ? TextInput.Password : TextInput.Normal
        inputMethodHints: root.isSecret ? Qt.ImhSensitiveData : Qt.ImhNone
        maximumLength: root.maximumLength
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        Component.onCompleted: reset()
        onAccepted: {
            if (root.valid) {
                const text = root.isSecret ? field.text : field.text.trim();
                if (text !== root.value) {
                    root.edited(text);
                }
                // To the next row, so that it is clear that it was saved.
                nextItemInFocusChain(true).forceActiveFocus();
            }
        }
        onActiveFocusChanged: {
            if (!activeFocus) {
                reset();
            }
        }
        Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus()
        Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
        Text {
            visible: field.text === ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.placeholder
            color: Theme.mutedText
            font: field.font
        }
    }
}
