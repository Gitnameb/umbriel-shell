pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// How fast data comes and goes through the connections with internet, in bytes per second. It is only measured while something
// shows it.
Singleton {
    id: root
    property int viewers: 0
    property real received: 0
    property real sent: 0
    // Not the hotspot, whose data would count twice, nor what goes through another connection, as a VPN does.
    readonly property var interfaces: [...Wired.devices.filter(d => d.connected), ...(Wifi.network ? [Wifi.device] : [])].map(d => d.name)
    // The previous counts by interface: { time, counts: { name: [received, sent] } }.
    property var last: null

    // [received, sent] since they started, by interface.
    function countsOf(text) {
        const counts = {};
        for (const line of text.split("\n")) {
            const [name, data] = line.split(":");
            if (data !== undefined && interfaces.includes(name.trim())) {
                const fields = data.trim().split(/\s+/).map(Number);
                counts[name.trim()] = [fields[0], fields[8]];
            }
        }
        return counts;
    }
    // For AutoSuspend.qml.
    function total(text) {
        return Object.values(countsOf(text)).reduce((sum, [received, sent]) => sum + received + sent, 0);
    }

    function read(text) {
        const counts = countsOf(text);
        const time = Date.now();
        if (last && time > last.time) {
            // One that has just connected has nothing to compare with, and counts start again when it does.
            const speed = i => Object.keys(counts).filter(name => last.counts[name])
                .reduce((sum, name) => sum + Math.max(0, counts[name][i] - last.counts[name][i]), 0) * 1000 / (time - last.time);
            received = speed(0);
            sent = speed(1);
        }
        last = { time, counts };
    }

    onViewersChanged: {
        if (viewers === 0) {
            last = null;
        }
    }
    FileView { id: file; path: "/proc/net/dev"; onLoaded: root.read(text()) }
    Timer {
        interval: 2000
        running: root.viewers > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: file.reload()
    }
}
