import QtQuick
import Quickshell
import Quickshell.Bluetooth

// How this computer appears to other Bluetooth devices: name, and whether and for how long they can see it.
Column {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    // In seconds; 0 is until it is turned off.
    readonly property var timeouts: [60, 180, 300, 600, 0]

    function nextTimeout() {
        adapter.discoverableTimeout = timeouts[(timeouts.indexOf(adapter.discoverableTimeout) + 1) % timeouts.length];
    }
    function rename(name) {
        // Without a name of its own, Bluetooth goes back to the one of the computer. Quickshell can only read it.
        Quickshell.execDetached(["busctl", "set-property", "--", "org.bluez", adapter.dbusPath, "org.bluez.Adapter1", "Alias", "s", name]);
    }

    spacing: 2

    EditRow {
        width: root.width
        last: false
        label: Translations.t.name
        value: root.adapter?.name || Distro.hostName
        placeholder: Distro.hostName
        onEdited: text => root.rename(text)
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
        last: false
        title: Translations.t.visibleFor
        endText: seconds === 0 ? Translations.t.always : `${Math.round(seconds / 60)} min`
        onClicked: root.nextTimeout()
    }
    ListRow {
        width: root.width
        first: false
        last: false
        title: Translations.t.reconnect
        status: Translations.t.reconnectAbout
        hasSwitch: true
        checked: Settings.bluetoothReconnect
        onClicked: Settings.bluetoothReconnect = !checked
    }
    AutoOffRow {
        width: root.width
        first: false
        key: "bluetoothAutoOff"
        status: BluetoothDevices.hasInput ? Translations.t.staysOnForInput : ""
    }
}
