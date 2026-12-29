pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// How much light there is around, for the automatic brightness. Only some laptops have a sensor, which iio-sensor-proxy reads.
Singleton {
    id: root
    property bool hasSensor: false
    // One that is not real, in lux, to see it in a computer without a sensor: qs -p ~/shell ipc call light preview, or stop
    property var preview: null
    readonly property bool available: preview !== null || hasSensor
    // The sensor works only while somebody asks.
    property bool isUsed: false
    property real measured: -1
    readonly property real light: preview ?? measured
    // The brightness for that light, from 0 to 1; negative without knowing it. Eyes notice how many times more light there is, not how much
    // more: 10 % in the dark, 40 % with a lamp, 85 % in an office and everything from 1000 lux, by a window.
    readonly property real level: light < 0 ? -1 : 0.1 + 0.9 * Math.min(1, Math.log(1 + light) / Math.log(1001))

    // From one turn of the wheel to the next, half as much light again.
    function simulateStep(steps) {
        preview = Math.max(0, Math.min(2000, Math.round(steps > 0 ? Math.max(preview * 1.5, preview + 1) : preview / 1.5 - 0.3)));
    }

    Process {
        running: true
        command: ["busctl", "get-property", "net.hadess.SensorProxy", "/net/hadess/SensorProxy", "net.hadess.SensorProxy", "HasAmbientLight"]
        stdout: StdioCollector { onStreamFinished: root.hasSensor = text.trim() === "b true" }
        // Without the service there is no sensor.
        stderr: StdioCollector {}
    }
    Process {
        running: root.isUsed && root.hasSensor && root.preview === null
        command: ["env", "LC_ALL=C.UTF-8", "monitor-sensor", "--light"]
        stdout: SplitParser {
            onRead: line => {
                // "=== Has ambient light sensor (value: 12.000000, unit: lux)" and "Light changed: 40.000000 (lux)"
                const [, value, unit] = line.match(/(?:value|changed): ([\d.]+)(?:, unit:)? \(?(\w+)\)/) ?? [];
                if (value !== undefined) {
                    // The others give a percentage of what they can see.
                    root.measured = unit === "lux" ? Number(value) : Math.pow(1001, Math.min(1, Number(value) / 100)) - 1;
                }
            }
        }
        onRunningChanged: {
            if (!running) {
                root.measured = -1;
            }
        }
    }
}
