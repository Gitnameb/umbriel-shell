import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

// How this computer appears to other Bluetooth devices: name, and whether and for how long they can see it.
Column {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property string hostName: hostFile.text().trim()
    // In seconds; 0 is until it is turned off.
    readonly property var timeouts: [60, 180, 300, 600, 0]

    function nextTimeout() {
        adapter.discoverableTimeout = timeouts[(timeouts.indexOf(adapter.discoverableTimeout) + 1) % timeouts.length];
    }
    function rename() {
        const name = nameField.text.trim();
        // Without a name of its own, Bluetooth goes back to the one of the computer.
        if (name !== adapter.name) {
            // Quickshell can only read it.
            Quickshell.execDetached(["busctl", "set-property", "--", "org.bluez", adapter.dbusPath, "org.bluez.Adapter1", "Alias", "s", name]);
        }
        nameField.reset();
    }

    spacing: 2

    FileView { id: hostFile; path: "/etc/hostname"; blockLoading: true }
    Text {
        x: 8
        height: 26
        verticalAlignment: Text.AlignVCenter
        text: Translations.t.thisComputer
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: 11 }
    }
    Rectangle {
        x: 4
        width: root.width - 8
        height: 30
        radius: Theme.radius
        color: Theme.surface
        border { width: nameField.activeFocus ? 2 : 1; color: nameField.activeFocus ? Theme.accent : Theme.highlight }
        TextInput {
            id: nameField
            function reset() {
                text = Qt.binding(() => root.adapter?.name || root.hostName);
            }
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            verticalAlignment: TextInput.AlignVCenter
            activeFocusOnTab: true
            clip: true
            selectByMouse: true
            maximumLength: 60
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            Component.onCompleted: reset()
            onAccepted: root.rename()
            // Leaving without Enter keeps the old name.
            onActiveFocusChanged: {
                if (!activeFocus) {
                    reset();
                }
            }
            Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus()
            Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
            Text {
                visible: nameField.text === ""
                anchors.verticalCenter: parent.verticalCenter
                text: root.hostName
                color: Theme.mutedText
                font: nameField.font
            }
        }
    }
    SwitchRow {
        width: root.width
        text: Translations.t.visibleToOthers
        checked: root.adapter?.discoverable ?? false
        onToggled: {
            const visibleNow = !checked;
            // Being seen is of no use if nothing can pair.
            root.adapter.pairable = visibleNow;
            root.adapter.discoverable = visibleNow;
        }
    }
    ShellButton {
        width: root.width
        maxWidth: root.width - 100
        focusable: true
        text: Translations.t.visibleFor
        onClicked: root.nextTimeout()
        Text {
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            readonly property int seconds: root.adapter?.discoverableTimeout ?? 0
            text: seconds === 0 ? Translations.t.always : `${Math.round(seconds / 60)} min`
            color: Theme.accent
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
    }
}
