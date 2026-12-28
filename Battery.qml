pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Battery of the computer, all of them as one if there are several. Computers without any have nothing to show.
Singleton {
    id: root
    // One that is not real, to see everything in a computer without a battery. The wheel over its icon in the bar changes the level, and
    // the middle button plugs it in: qs -p ~/shell ipc call battery preview, or stop
    property var preview: null
    function simulate(level, isCharging) {
        const value = Math.max(0, Math.min(1, level));
        preview = {
            isPreview: true, percentage: value, changeRate: !isCharging ? 11.2 : value < 1 ? 38.5 : 0, timeToEmpty: value * 14400, timeToFull: (1 - value) * 5400,
            state: !isCharging ? UPowerDeviceState.Discharging : value < 1 ? UPowerDeviceState.Charging : UPowerDeviceState.FullyCharged
        };
    }
    readonly property var device: preview ?? UPower.displayDevice
    readonly property bool available: device?.isPreview || device !== null && device.ready && device.isPresent && device.type === UPowerDeviceType.Battery
    // From 0 to 1.
    readonly property real level: available ? device.percentage : 1
    readonly property string levelText: `${Math.round(level * 100)}%`
    readonly property bool isCharging: available && device.state === UPowerDeviceState.Charging
    readonly property bool isFull: available && device.state === UPowerDeviceState.FullyCharged
    // Also when it waits, such as the ones that stop at 80% to last longer.
    readonly property bool isPlugged: isCharging || isFull || available && device.state === UPowerDeviceState.PendingCharge
    // Plugged in there is nothing to worry about.
    readonly property color color: isPlugged ? Theme.text : Theme.batteryColor(level)
    // Seconds until it is empty or full; 0 while it is not known.
    readonly property real timeLeft: !available ? 0 : isCharging ? device.timeToFull : isPlugged ? 0 : device.timeToEmpty
    readonly property string status: isFull ? Translations.t.fullyCharged : isCharging ? Translations.t.charging : isPlugged ? Translations.t.pluggedIn : Translations.t.onBattery
    // In watts.
    readonly property real power: available ? Math.abs(device.changeRate) : 0
    // What is left of its capacity when it was new, from 0 to 100; 0 if it does not tell.
    readonly property real health: preview ? 87 : UPower.devices.values.find(d => d.isLaptopBattery && d.healthSupported)?.healthPercentage ?? 0
}
