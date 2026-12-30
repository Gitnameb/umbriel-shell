import QtQuick
import Quickshell
import Quickshell.Networking

// Turns off Wi-Fi, the hotspot and Bluetooth after some time without use, and tells it. Each one has its own time.
Scope {
    component Watch: Scope {
        id: watch
        required property string title
        required property string icon
        required property real minutes
        required property bool isIdle
        signal timeUp()

        readonly property double startTime: Date.now()
        onIsIdleChanged: {
            if (isIdle) {
                start();
            } else {
                saved.idleSince = 0;
            }
        }
        // Right after a reload it goes on counting from before. Later, what is saved is of another time.
        function start() {
            if (isIdle && (saved.idleSince === 0 || Date.now() - startTime > 10000)) {
                saved.idleSince = Date.now();
            }
        }
        // When it started to be without use. It is kept when the shell reloads, which would start to count again.
        PersistentProperties {
            id: saved
            reloadableId: `autoOff-${watch.icon}`
            property double idleSince: 0
            onLoaded: watch.start()
            onReloaded: watch.start()
        }
        Timer {
            // Not at once: after a reload, what is connected takes a moment to be known.
            interval: Math.max(5000, saved.idleSince + watch.minutes * 60000 - Date.now())
            running: Settings.isLoaded && watch.minutes > 0 && watch.isIdle && saved.idleSince > 0
            onTriggered: {
                Quickshell.execDetached(["notify-send", "-a", watch.title, "-i", watch.icon, Translations.t.turnedOff, Translations.t.unusedFor.arg(watch.minutes)]);
                watch.timeUp();
            }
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
