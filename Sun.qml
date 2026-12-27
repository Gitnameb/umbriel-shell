pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// When the sun sets and rises here, for what changes at night.
Singleton {
    id: root
    property bool isLoaded: false
    // [latitude, longitude] of the main city of the time zone: close enough for the sun.
    property var place: [0, -new Date().getTimezoneOffset() / 4]
    // Sunset and sunrise, in minutes of the day.
    readonly property var hours: hoursOfSun(clock.date, place)
    readonly property bool isDown: isBetween(...hours)

    // Whether it is now between two times of the day, in minutes. The end can be on the next day.
    function isBetween(start, end) {
        const now = clock.hours * 60 + clock.minutes;
        return start <= end ? now >= start && now < end : now >= start || now < end;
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

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process {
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
                root.isLoaded = true;
            }
        }
    }
}
