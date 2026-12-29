import QtQuick
import Quickshell
import Quickshell.Bluetooth

// When Bluetooth turns on, looks for the saved devices, as most of them only connect by themselves when they are turned on.
// Nothing tells whether one is in use by a phone or another computer. Such a device usually does not answer, but some can be with two at once: so
// each one is tried a single time, only one of sound, starting with the last used, and none of those without "Connect automatically".
Scope {
    id: root
    readonly property bool isOn: Settings.isLoaded && BluetoothDevices.isOn
    readonly property var soundKinds: ["headphones", "speaker"]
    // Not phones nor other computers: they are not connected to be used here.
    readonly property var kinds: [...soundKinds, "keyboard", "mouse", "gamepad"]
    property var queue: []
    property var current: null

    function isSound(device) {
        return soundKinds.includes(BluetoothDevices.glyph(device));
    }
    function start() {
        const order = address => (Settings.bluetoothRecent.indexOf(address) + 1) || 1000;
        queue = BluetoothDevices.paired.filter(d => d.trusted && !d.connected && kinds.includes(BluetoothDevices.glyph(d)))
            .sort((a, b) => order(a.address) - order(b.address));
        next();
    }
    function next() {
        waiting.stop();
        const [device, ...rest] = queue;
        current = device ?? null;
        queue = rest;
        // Someone is pairing, and the radio can only do one thing at a time.
        if (!device || !isOn || BluetoothDevices.pairingDevice) {
            queue = [];
            current = null;
        } else if (device.connected || isSound(device) && BluetoothDevices.paired.some(d => d.connected && isSound(d))) {
            next();
        } else {
            device.connect();
            waiting.checks = 0;
            waiting.start();
        }
    }

    onIsOnChanged: {
        if (isOn) {
            settle.restart();
        } else {
            settle.stop();
            waiting.stop();
            queue = [];
            current = null;
            saved.isTried = false;
        }
    }
    // Some connect by themselves right away.
    Timer {
        id: settle
        interval: 3000
        onTriggered: {
            if (!saved.isTried) {
                saved.isTried = true;
                if (Settings.bluetoothReconnect) {
                    root.start();
                }
            }
        }
    }
    Timer {
        id: waiting
        property int checks: 0
        interval: 500
        repeat: true
        onTriggered: {
            checks += 1;
            const device = root.current;
            const isConnecting = device?.state === BluetoothDeviceState.Connecting;
            if (isConnecting && checks >= 30) {
                device.disconnect();
            }
            if (device?.connected || checks >= 30 || !isConnecting && checks >= 2) {
                root.next();
            }
        }
    }
    // A reload of the shell is not Bluetooth turning on.
    PersistentProperties { id: saved; reloadableId: "bluetoothReconnect"; property bool isTried: false }

    // The last ones connected, to know which goes first.
    Instantiator {
        model: Bluetooth.devices
        Scope {
            required property var modelData
            readonly property bool isUsed: Settings.isLoaded && modelData.connected && modelData.paired
            onIsUsedChanged: {
                if (isUsed && Settings.bluetoothRecent[0] !== modelData.address) {
                    Settings.bluetoothRecent = [modelData.address, ...Settings.bluetoothRecent.filter(a => a !== modelData.address)].slice(0, 10);
                }
            }
        }
    }
}
