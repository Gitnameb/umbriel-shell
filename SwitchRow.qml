import QtQuick

// Text with a switch at the end; the whole row presses it.
ShellButton {
    id: root
    property bool checked: false
    signal toggled()

    focusable: true
    maxWidth: (parent?.width ?? 0) - 44
    onClicked: toggled()
    ToggleSwitch {
        // Only shows the state: the row takes the mouse and the keyboard.
        enabled: false
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        checked: root.checked
    }
}
