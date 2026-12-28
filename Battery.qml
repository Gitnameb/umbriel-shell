pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Battery of the computer, all of them as one if there are several. Computers without any have nothing to show.
Singleton {
    id: root
    readonly property var device: UPower.displayDevice
    readonly property bool available: device !== null && device.ready && device.isPresent && device.type === UPowerDeviceType.Battery
    // From 0 to 1.
    readonly property real level: available ? device.percentage : 1
    readonly property string levelText: `${Math.round(level * 100)}%`
    readonly property bool isCharging: available && device.state === UPowerDeviceState.Charging
    readonly property bool isFull: available && device.state === UPowerDeviceState.FullyCharged
    // Also when it waits, such as the ones that stop at 80% to last longer.
    readonly property bool isPlugged: isCharging || isFull || available && device.state === UPowerDeviceState.PendingCharge
    // Plugged in there is nothing to worry about.
    readonly property color color: isPlugged ? Theme.text : Theme.batteryColor(level)
    readonly property string glyph: `battery${isPlugged ? "-plugged" : ""}-${Math.round(level * 100)}`
    // Seconds until it is empty or full; 0 while it is not known.
    readonly property real timeLeft: !available ? 0 : isCharging ? device.timeToFull : isPlugged ? 0 : device.timeToEmpty
    readonly property string status: isFull ? Translations.t.fullyCharged : isCharging ? Translations.t.charging : isPlugged ? Translations.t.pluggedIn : Translations.t.onBattery
    // In watts.
    readonly property real power: available ? Math.abs(device.changeRate) : 0
    // What is left of its capacity when it was new, from 0 to 100; 0 if it does not tell.
    readonly property real health: UPower.devices.values.find(d => d.isLaptopBattery && d.healthSupported)?.healthPercentage ?? 0
}
