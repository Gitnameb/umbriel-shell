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
    // The first row of the group: the name, which can be edited in place.
    Rectangle {
        width: root.width
        height: 60
        topLeftRadius: 14
        topRightRadius: 14
        bottomLeftRadius: 4
        bottomRightRadius: 4
        color: Theme.surface
        border { width: nameField.activeFocus ? 2 : 0; color: Theme.accent }
        Text {
            x: 16
            y: 11
            text: Translations.t.name
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: 11 }
        }
        TextInput {
            id: nameField
            function reset() {
                text = Qt.binding(() => root.adapter?.name || root.hostName);
            }
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 16; rightMargin: 16; bottomMargin: 11 }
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
    ListRow {
        width: root.width
        first: false
        last: false
        title: Translations.t.visibleToOthers
        hasSwitch: true
        checked: root.adapter?.discoverable ?? false
        onClicked: {
            const visibleNow = !checked;
            // Being seen is of no use if nothing can pair.
            root.adapter.pairable = visibleNow;
            root.adapter.discoverable = visibleNow;
        }
    }
    ListRow {
        readonly property int seconds: root.adapter?.discoverableTimeout ?? 0
        width: root.width
        first: false
        title: Translations.t.visibleFor
        endText: seconds === 0 ? Translations.t.always : `${Math.round(seconds / 60)} min`
        onClicked: root.nextTimeout()
    }
}
