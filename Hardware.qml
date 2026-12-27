pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Temperature and load of the processor and the graphics card, as the kernel tells them. The temperature is always
// watched, and the rest is only read while something shows it.
Singleton {
    id: root
    property int viewers: 0
    // Whether there is a menu open, to follow it closely.
    property int closeViewers: 0

    readonly property Part processor: Part {
        kind: "cpu"
        load: root.cpuLoad
    }
    readonly property Part graphics: Part {
        kind: "gpu"
        load: gpuLoad.value / 100
        memoryUsed: gpuMemoryUsed.value
        memoryTotal: gpuMemoryTotal.value
        fan: gpuFan.value
    }
    // Files found for each part: { cpu: { temperature, limit }, gpu: { temperature, limit, device, fan } }.
    property var found: ({})
    property real cpuLoad: 0
    property var lastTimes: null
    // The highest temperature of each part since the computer was turned on: { cpu: { temperature, time }, gpu: ... }.
    property var peaks: ({})
    // Of the system: used and total, in bytes.
    property var memory: [0, 0]

    component Part: QtObject {
        id: part
        property string kind: ""
        readonly property var files: root.found[kind] ?? null
        // In degrees Celsius.
        readonly property real temperature: sensor.value / 1000
        // null until there is one.
        readonly property var peak: root.peaks[kind] ?? null
        onTemperatureChanged: root.notePeak(this)
        // Where the hardware starts to protect itself; not every one tells it.
        readonly property real limit: limitFile.value > 0 ? limitFile.value / 1000 : 95
        readonly property bool available: files !== null && sensor.value > 0
        // Where 1 is the limit.
        readonly property real heat: temperature / limit
        readonly property color color: Theme.heatColor(heat)
        property real load: 0
        property real memoryUsed: 0
        property real memoryTotal: 0
        // In turns per minute; 0 if stopped or unknown.
        property real fan: 0
        readonly property NumberFile sensor: NumberFile { path: part.files?.temperature ?? "" }
        readonly property NumberFile limitFile: NumberFile { path: part.files?.limit ?? "" }
    }
    // The kernel does not notify changes in these files: they are read again on each beat.
    component NumberFile: FileView {
        property real value: 0
        printErrors: false
        onLoaded: value = Number(text()) || 0
        onLoadFailed: value = 0
    }

    function notePeak(part) {
        if (peakFile.isRead && part.temperature > (part.peak?.temperature ?? 0)) {
            setPeak(part);
        }
    }
    // Starts again from the temperature of now.
    function setPeak(part) {
        peaks = Object.assign({}, peaks, { [part.kind]: { temperature: part.temperature, time: Date.now() } });
        peakDelay.restart();
    }
    // In the folder of the session, which the system empties on turning off: it only has to survive the shell.
    FileView {
        id: peakFile
        property bool isRead: false
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/umbriel-edit-peaks.json`
        printErrors: false
        onLoaded: {
            try {
                root.peaks = JSON.parse(text());
            } catch (error) {
                console.warn("Hardware: the highest temperatures could not be read:", error);
            }
            isRead = true;
        }
        onLoadFailed: isRead = true
    }
    Timer { id: peakDelay; interval: 2000; onTriggered: peakFile.setText(JSON.stringify(root.peaks)) }

    function readTimes(text) {
        const times = text.split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
        const now = { total: times.reduce((a, b) => a + b, 0), idle: times[3] + times[4] };
        if (lastTimes && now.total > lastTimes.total) {
            cpuLoad = 1 - (now.idle - lastTimes.idle) / (now.total - lastTimes.total);
        }
        lastTimes = now;
    }
    function readMemory(text) {
        const field = name => Number(text.match(new RegExp(`^${name}:\\s+(\\d+)`, "m"))?.[1] ?? 0) * 1024;
        memory = [field("MemTotal") - field("MemAvailable"), field("MemTotal")];
    }

    NumberFile { id: gpuLoad; path: root.found.gpu ? `${root.found.gpu.device}/gpu_busy_percent` : "" }
    NumberFile { id: gpuMemoryUsed; path: root.found.gpu ? `${root.found.gpu.device}/mem_info_vram_used` : "" }
    NumberFile { id: gpuMemoryTotal; path: root.found.gpu ? `${root.found.gpu.device}/mem_info_vram_total` : "" }
    NumberFile { id: gpuFan; path: root.found.gpu?.fan ?? "" }
    FileView { id: timesFile; path: "/proc/stat"; onLoaded: root.readTimes(text()) }
    FileView { id: memoryFile; path: "/proc/meminfo"; onLoaded: root.readMemory(text()) }

    Timer {
        interval: root.closeViewers > 0 ? 1000 : root.viewers > 0 ? 3000 : 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const shown = root.viewers > 0 ? [gpuLoad, gpuMemoryUsed, gpuFan, timesFile, memoryFile] : [];
            for (const file of [root.processor.sensor, root.graphics.sensor, ...shown]) {
                file.reload();
            }
        }
    }
    // Sensors change number on each start, so they are found by name.
    Process {
        running: true
        command: ["sh", "-c", `
            cd /sys/class/hwmon || exit
            for name in coretemp k10temp zenpower cpu_thermal; do
                for sensor in hwmon*; do
                    [ "$(cat $sensor/name)" = $name ] || continue
                    echo "cpu $PWD/$sensor/temp1_input $PWD/$sensor/temp1_crit"
                    break 2
                done
            done
            # The one of the main screen first.
            for card in $(grep -l 1 /sys/class/drm/card*/device/boot_vga) /sys/class/drm/card*/device/boot_vga; do
                device=$(dirname "$card")
                for sensor in "$device"/hwmon/hwmon*; do
                    [ -r "$sensor/temp1_input" ] || continue
                    echo "gpu $sensor/temp1_input $sensor/temp1_crit $device $sensor/fan1_input"
                    break 2
                done
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const line of text.trim().split("\n")) {
                    const [kind, temperature, limit, device, fan] = line.split(" ");
                    found[kind] = { temperature, limit, device, fan };
                }
                root.found = found;
            }
        }
    }
}
