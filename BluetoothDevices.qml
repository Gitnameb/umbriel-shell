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

    // Without anything connected, but it cannot be turned off: a keyboard or a mouse that went to sleep could not come back.
    readonly property bool hasInput: paired.some(d => ["keyboard", "mouse"].includes(glyph(d)))
    readonly property bool isNeeded: hasInput || pairingDevice !== null || receiving !== null
        || (adapter?.discovering ?? false) || (adapter?.discoverable ?? false)

    // The device being paired from here.
    property var pairingDevice: null
    // Address of the last one that could not be paired.
    property string failedAddress: ""
    property bool wasPairable: false
    // Address and fraction of the file being received.
    property var receiving: null
    signal pairingFinished(bool success)
    // A code is about to be shown or asked for: whatever is open should close.
    signal aboutToAsk()

    function pair(device) {
        if (pairingWatch.running) {
            return;
        }
        failedAddress = "";
        pairingWatch.address = device.address;
        pairingDevice = device;
        // Otherwise low energy devices, such as many keyboards, are forgotten on disconnecting.
        wasPairable = adapter.pairable;
        adapter.pairable = true;
        device.pair();
        pairingWatch.start();
    }
    function cancelPairing() {
        const device = pairingDevice;
        endPairing();
        device?.cancelPair();
    }
    function endPairing() {
        pairingWatch.stop();
        pairingDevice = null;
        if (adapter && !wasPairable && !adapter.discoverable) {
            adapter.pairable = false;
        }
    }
    function checkPairing() {
        const device = pairingDevice;
        if (device?.paired) {
            device.trusted = true;
            device.connect();
        } else if (device?.pairing) {
            return;
        } else {
            failedAddress = pairingWatch.address;
        }
        endPairing();
        pairingFinished(device?.paired ?? false);
    }

    Connections {
        target: root.pairingDevice
        function onPairedChanged() { root.checkPairing(); }
    }
    // Failures: the device itself may also disappear.
    Timer {
        id: pairingWatch
        property string address: ""
        interval: 1000
        repeat: true
        onTriggered: root.checkPairing()
    }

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
        if (receiving?.address === device.address) {
            return Translations.t.receiving.arg(Math.round(receiving.fraction * 100));
        }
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
