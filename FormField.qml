import QtQuick

// A line to write in, in a form.
FormBox {
    id: root
    property alias text: input.text
    property string placeholder: ""
    property alias size: input.font.pixelSize
    signal edited(string text)
    signal accepted()
    function focusField() {
        input.forceActiveFocus();
    }
    border { width: input.activeFocus ? 2 : 0; color: Theme.accent }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: root.focusField() }
    TextInput {
        id: input
        anchors { left: parent.left; leftMargin: 44; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        activeFocusOnTab: true
        clip: true
        selectByMouse: true
        maximumLength: 500
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        onTextEdited: root.edited(text)
        onAccepted: root.accepted()
        Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus()
        Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
        Text {
            visible: input.text === ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.placeholder
            color: Theme.mutedText
            font: input.font
        }
    }
}
