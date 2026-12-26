pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Warmer colors at night, by hand or on a schedule. The schedule only acts when it starts and ends: in between, it can be
// turned on and off by hand.
Singleton {
    id: root
    property bool available: false
    // The screen does not allow it, or another program is already doing it.
    property bool failed: false
    readonly property bool isOn: Settings.nightLight
    // From 0 to 1. Kept here while it changes, and saved when it settles.
    property real warmth: Settings.nightLightWarmth
    readonly property int kelvin: isOn ? Math.round(5500 - warmth * 3000) : 6500
    // "manual", "sunset" or "custom".
    readonly property string schedule: Settings.nightLightSchedule
    // Start and end of the night, in minutes of the day.
    readonly property var sunHours: hoursOfSun(clock.date, place)
    readonly property var hours: schedule === "sunset" ? sunHours
        : [minutes(Settings.nightLightStart), minutes(Settings.nightLightEnd)]
    readonly property bool isNight: {
        const now = clock.hours * 60 + clock.minutes;
        const [start, end] = hours;
        return start <= end ? now >= start && now < end : now >= start || now < end;
    }
    readonly property bool canFollow: Settings.isLoaded && zone.isLoaded
    // [latitude, longitude] of the main city of the time zone: close enough for the sun.
    property var place: [0, -new Date().getTimezoneOffset() / 4]

    function toggle() {
        failed = false;
        Settings.nightLight = !isOn;
    }
    function setWarmth(value) {
        warmth = value;
        saveDelay.restart();
        if (!isOn) {
            toggle();
        }
    }
    function setSchedule(name) {
        Settings.nightLightSchedule = name;
        if (name !== "manual") {
            adopt();
        }
    }
    function setHours(start, end) {
        Settings.nightLightStart = start;
        Settings.nightLightEnd = end;
        adopt();
    }
    function adopt() {
        Settings.nightLightWasNight = isNight;
        Settings.nightLight = isNight;
    }
    // Also when the night started or ended with the computer off.
    function follow() {
        if (canFollow && schedule !== "manual" && Settings.nightLightWasNight !== isNight) {
            adopt();
        }
    }
    function minutes(text) {
        const [hour, minute] = text.split(":").map(Number);
        return hour * 60 + minute;
    }
    function text(minutes) {
        return Qt.formatTime(new Date(2000, 0, 1, Math.floor(minutes / 60), minutes % 60), "HH:mm");
    }
    // Sunset and sunrise, within a few minutes.
    function hoursOfSun(date, [latitude, longitude]) {
        const rad = Math.PI / 180;
        const day = Math.floor((date - new Date(date.getFullYear(), 0, 0)) / 86400000);
        const b = 2 * Math.PI * (day - 81) / 365;
        const declination = 23.45 * rad * Math.sin(b);
        const equation = 9.87 * Math.sin(2 * b) - 7.53 * Math.cos(b) - 1.5 * Math.sin(b);
        const noon = 720 - 4 * longitude - equation - date.getTimezoneOffset();
        // Without a sunset, near the poles, it is limited to the longest day or night.
        const cosine = (Math.sin(-0.833 * rad) - Math.sin(latitude * rad) * Math.sin(declination))
            / (Math.cos(latitude * rad) * Math.cos(declination));
        const half = 4 * Math.acos(Math.max(-1, Math.min(1, cosine))) / rad;
        return [noon + half, noon - half].map(m => (Math.round(m) % 1440 + 1440) % 1440);
    }

    onIsNightChanged: follow()
    onCanFollowChanged: {
        follow();
        agent.send();
    }
    onKelvinChanged: agent.send()

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Timer { id: saveDelay; interval: 500; onTriggered: Settings.nightLightWarmth = root.warmth }
    Process {
        id: zone
        property bool isLoaded: false
        running: true
        command: ["sh", "-c", 'zone=$(readlink -f /etc/localtime); awk -F "\\t" -v zone="${zone#*/zoneinfo/}" \'$3 == zone { print $2 }\' /usr/share/zoneinfo/zone.tab']
        stdout: StdioCollector {
            onStreamFinished: {
                // Such as -1203-07703: degrees, minutes and, at times, seconds.
                const parts = text.trim().match(/^([+-])(\d\d)(\d\d)(?:\d\d)?([+-])(\d{3})(\d\d)(?:\d\d)?$/);
                if (parts) {
                    const angle = (sign, degrees, minutes) => Number(sign + 1) * (Number(degrees) + minutes / 60);
                    root.place = [angle(...parts.slice(1, 4)), angle(...parts.slice(4, 7))];
                }
                zone.isLoaded = true;
            }
        }
    }
    Process {
        id: agent
        function send() {
            // Not with the default values while the chosen ones are read.
            if (running && Settings.isLoaded) {
                write(`${root.kelvin}\n`);
            }
        }
        running: true
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("night-light.py")]
        onStarted: send()
        stdout: SplitParser {
            onRead: line => {
                if (line === "failed") {
                    root.failed = true;
                } else {
                    root.available = line === "ready";
                }
            }
        }
        stderr: SplitParser { onRead: line => console.warn("night-light:", line) }
        onExited: agentRestart.start()
    }
    Timer { id: agentRestart; interval: 3000; onTriggered: agent.running = true }
}
