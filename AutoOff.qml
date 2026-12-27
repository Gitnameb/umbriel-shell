import QtQuick
import Quickshell
import Quickshell.Networking

// Turns off Wi-Fi, the hotspot and Bluetooth after some time without use, and tells it. Each one has its own time.
Scope {
    component Watch: Timer {
        id: watch
        required property string title
        required property string icon
        required property real minutes
        required property bool isIdle
        signal timeUp()

        interval: Math.max(1, minutes * 60000)
        running: Settings.isLoaded && minutes > 0 && isIdle
        onTriggered: {
            Quickshell.execDetached(["notify-send", "-a", title, "-i", icon, Translations.t.turnedOff, Translations.t.unusedFor.arg(minutes)]);
            timeUp();
        }
    }

    Watch {
        title: "Wi-Fi"
        icon: "network-wireless"
        minutes: Settings.wifiAutoOff
        // Not while someone is choosing a network.
        isIdle: Wifi.device !== null && Wifi.isOn && !Wifi.isUsedByHotspot && !Wifi.network && Wifi.openLists === 0
            && Wifi.device.state !== ConnectionState.Connecting && !Hotspot.isBusy
        onTimeUp: Wifi.toggle()
    }
    Watch {
        title: Translations.t.hotspot
        icon: "network-wireless-hotspot"
        minutes: Settings.hotspotAutoOff
        isIdle: Hotspot.isUnused && !Hotspot.isBusy
        onTimeUp: Hotspot.toggle()
    }
    Watch {
        title: "Bluetooth"
        icon: "bluetooth"
        minutes: Settings.bluetoothAutoOff
        isIdle: BluetoothDevices.isOn && !BluetoothDevices.isNeeded && !BluetoothDevices.paired.some(d => d.connected)
        onTimeUp: BluetoothDevices.toggle()
    }
}
