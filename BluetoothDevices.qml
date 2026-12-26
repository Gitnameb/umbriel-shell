pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

// What the bar and the pages share about Bluetooth devices.
Singleton {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool isOn: adapter?.enabled ?? false
    readonly property var all: [...(adapter?.devices.values ?? [])]
    // Connected ones first.
    readonly property var paired: all.filter(d => d.paired || d.connected)
        .sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name))
    readonly property var nearby: all.filter(d => !d.paired && !d.connected && d.deviceName !== "")
        .sort((a, b) => a.name.localeCompare(b.name))

    function toggle() {
        adapter.enabled = !isOn;
    }
    function toggleConnection(device) {
        if (device.connected) {
            device.disconnect();
        } else {
            device.connect();
        }
    }
    function status(device) {
        return device.pairing ? Translations.t.pairing
            : device.state === BluetoothDeviceState.Connecting ? Translations.t.connecting
            : device.connected ? Translations.t.connected : Translations.t.saved;
    }
    function battery(device) {
        return device.connected && device.batteryAvailable ? `${Math.round(device.battery * 100)}%` : "";
    }
    // From the standard icon name that each device announces.
    function glyph(device) {
        const kinds = {
            "audio-head": "headphones", "audio-card": "speaker", "input-gaming": "gamepad", "input-keyboard": "keyboard",
            "input-mouse": "mouse", "phone": "phone", "computer": "computer"
        };
        return kinds[Object.keys(kinds).find(k => (device.icon ?? "").startsWith(k))] ?? "bluetooth";
    }
}
