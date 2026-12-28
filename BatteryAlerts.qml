import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Sends a notification when the computer or a connected Bluetooth device runs low: once, until it is charged again.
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

    // The computer, which would turn off: it says so again when almost nothing is left.
    readonly property real almostEmpty: 0.05
    readonly property int urgency: !Battery.available || Battery.isPlugged || Battery.level > Theme.lowBattery ? 0 : Battery.level > almostEmpty ? 1 : 2
    readonly property bool isPlugged: Battery.isPlugged
    onUrgencyChanged: wait.restart()
    onIsPluggedChanged: wait.restart()
    Timer {
        id: wait
        // Until all its values have arrived.
        interval: 2000
        running: true
        onTriggered: {
            if (root.urgency > saved.urgency) {
                Quickshell.execDetached(["notify-send", "-a", Translations.t.battery, "-i", root.urgency > 1 ? "battery-empty" : "battery-low", "-u", root.urgency > 1 ? "critical" : "normal",
                    root.urgency > 1 ? Translations.t.veryLowBattery : Translations.t.lowBattery, Translations.t.plugIn.arg(Battery.levelText)]);
            }
            // Only plugging it in starts again, not a level going back and forth.
            if (root.urgency > saved.urgency || Battery.isPlugged) {
                saved.urgency = root.urgency;
            }
        }
    }

    onAnnouncedChanged: saved.announced = JSON.stringify(announced)
    // Survives a shell reload. Stored as text because lists are not kept.
    PersistentProperties {
        id: saved
        reloadableId: "batteryAlerts"
        property string announced: "[]"
        property int urgency: 0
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
