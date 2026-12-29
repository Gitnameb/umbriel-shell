pragma Singleton
import QtQuick
import Quickshell

// Airplane mode: turns off the mobile network, Wi-Fi, the hotspot and Bluetooth at once, and later brings back the ones that were on. As on a phone, any of
// them can be turned on again meanwhile. The cable is not touched.
Singleton {
    id: root
    readonly property bool available: Wifi.device !== null || Mobile.available || BluetoothDevices.adapter !== null || isOn
    readonly property bool isOn: Settings.airplaneMode
    // Without its keyboard there would be no way to use the computer, and headphones are for the whole flight.
    readonly property bool needsBluetooth: BluetoothDevices.paired.some(d => d.connected && ["keyboard", "mouse", "headphones", "speaker"].includes(BluetoothDevices.glyph(d)))
    readonly property bool keepsBluetooth: isOn && BluetoothDevices.isOn && needsBluetooth

    function toggle() {
        if (isOn) {
            turnOff();
        } else {
            turnOn();
        }
    }
    function turnOn() {
        const stopsBluetooth = BluetoothDevices.isOn && !needsBluetooth;
        // The hotspot does not come back: it never starts by itself.
        Settings.airplaneReturns = [...(Mobile.isOn ? ["mobile"] : []), ...(Wifi.isOn ? ["wifi"] : []), ...(stopsBluetooth ? ["bluetooth"] : [])];
        Settings.airplaneMode = true;
        if (stopsBluetooth) {
            BluetoothDevices.toggle();
        }
        Mobile.set(false);
        if (Hotspot.isOn && !Hotspot.isBusy) {
            Hotspot.toggle();
        }
        stopWifi();
    }
    // The hotspot uses it, so that ends first.
    function stopWifi() {
        if (isOn && Wifi.isOn && !Hotspot.isBusy) {
            Wifi.toggle();
        }
    }
    function turnOff() {
        const returns = [...Settings.airplaneReturns];
        Settings.airplaneMode = false;
        Settings.airplaneReturns = [];
        if (returns.includes("mobile")) {
            Mobile.set(true);
        }
        if (returns.includes("wifi") && !Wifi.isOn) {
            Wifi.toggle();
        }
        if (returns.includes("bluetooth") && !BluetoothDevices.isOn) {
            BluetoothDevices.toggle();
        }
    }
    property bool waitsForHotspot: false
    Connections {
        target: Hotspot
        function onIsBusyChanged() {
            if (Hotspot.isBusy) {
                root.waitsForHotspot = root.isOn && Hotspot.isOn;
            } else if (root.waitsForHotspot) {
                root.waitsForHotspot = false;
                root.stopWifi();
            }
        }
    }
}
