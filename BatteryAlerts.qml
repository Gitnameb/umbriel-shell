import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Sends a notification when a connected Bluetooth device runs low: once, until it is charged again.
Scope {
    id: root
    // Addresses of the devices already announced.
    property var announced: []

    function check(device) {
        if (!device.connected || !device.batteryAvailable) {
            return;
        }
        const known = announced.includes(device.address);
        if (device.battery <= Theme.lowBattery && !known) {
            announced = [...announced, device.address];
            Quickshell.execDetached(["notify-send", "-a", "Bluetooth", "-i", device.icon || "bluetooth",
                Translations.t.lowBattery, `${device.name}: ${Math.round(device.battery * 100)}%`]);
        } else if (device.battery > Theme.lowBattery + 0.05 && known) {
            // A margin, so that a level going back and forth does not repeat it.
            announced = announced.filter(a => a !== device.address);
        }
    }

    onAnnouncedChanged: saved.announced = JSON.stringify(announced)
    // Survives a shell reload. Stored as text because lists are not kept.
    PersistentProperties {
        id: saved
        reloadableId: "batteryAlerts"
        property string announced: "[]"
        onReloaded: root.announced = JSON.parse(announced)
    }
    Instantiator {
        model: Bluetooth.devices
        Scope {
            id: watch
            required property var modelData
            readonly property string status: `${modelData.connected} ${modelData.batteryAvailable} ${modelData.battery}`
            onStatusChanged: settle.restart()
            // A device that has just connected takes a moment to tell its level.
            Timer {
                id: settle
                interval: 2000
                running: true
                onTriggered: root.check(watch.modelData)
            }
        }
    }
}
