import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Suspends the computer when nobody uses it and it is not doing anything: after the time without use, it waits for some quiet minutes in a row.
Scope {
    id: root
    // Whether nothing on the screen prevents it, as with the lock.
    property bool isAllowed: true
    readonly property int quietMinutes: 5
    // In bytes per second, on average in a minute: more than what mail or chats take, less than a download.
    readonly property int quietTraffic: 50000

    // What would be cut, or would not come on time.
    readonly property bool isBusy: !isAllowed || InUse.hasSound || InUse.now.length > 0 || Tasks.keys.length > 0 || Updates.isBusy
        || Object.values(Disks.working).some(w => w) || Hotspot.isOn || VirtualScreen.isOn || Alarms.isRinging || Settings.timers.some(t => t.end > 0)
    onIsBusyChanged: quiet = 0
    // An alarm does not ring while the computer sleeps.
    function hasAlarmSoon() {
        return Alarms.upcoming !== null && Alarms.moment(Alarms.upcoming.when) - Date.now() < 12 * 3600000;
    }

    property int quiet: 0
    // It could not, and it would not either in a while: not again until somebody uses the computer.
    property bool hasFailed: false
    // { time, bytes } of the previous minute.
    property var last: null

    IdleMonitor {
        id: idle
        enabled: Settings.isLoaded && Suspend.minutes > 0
        // The quiet minutes are the last ones of that time.
        timeout: Math.max(0.1, Suspend.minutes - root.quietMinutes) * 60
        onIsIdleChanged: {
            root.quiet = 0;
            root.hasFailed = false;
            root.last = null;
        }
    }
    Timer {
        interval: 60000
        running: idle.isIdle && !root.hasFailed && !suspending.running
        repeat: true
        triggeredOnStart: true
        onTriggered: counts.reload()
    }
    FileView { id: counts; path: "/proc/net/dev"; onLoaded: root.look(Traffic.total(text())) }
    function look(bytes) {
        if (!idle.isIdle) {
            return;
        }
        const time = Date.now();
        const seconds = last ? (time - last.time) / 1000 : 0;
        // More time than there should be: it was suspended in another way.
        const isQuiet = seconds > 0 && seconds < 90 && Math.abs(bytes - last.bytes) / seconds < quietTraffic && !isBusy && !hasAlarmSoon();
        last = { time, bytes };
        quiet = isQuiet ? quiet + 1 : 0;
        if (quiet >= quietMinutes) {
            quiet = 0;
            last = null;
            suspending.running = true;
        }
    }
    Process {
        id: suspending
        command: [Quickshell.shellPath("suspend.sh"), "unattended"]
        // With 3 something of the system asks to wait.
        onExited: code => root.hasFailed = code !== 0 && code !== 3
    }
}
