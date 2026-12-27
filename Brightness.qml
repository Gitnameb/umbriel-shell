pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Brightness of the screen: that of a laptop with brightnessctl, or that of a monitor over DDC. Monitors answer slowly, so changes
// are sent one at a time and always the latest one.
Singleton {
    id: root
    // From 0 to 1; negative when the monitor does not support it.
    property real value: -1
    readonly property bool available: value >= 0
    property int maximum: 100
    property int sent: -1
    property bool isLaptop: false
    // Asked for before knowing the value.
    property int pendingSteps: 0
    // The keys changed it.
    signal stepped()

    function read() {
        if (!reader.running && !writer.running) {
            reader.running = true;
        }
    }
    function setValue(newValue) {
        value = Math.max(0, Math.min(1, newValue));
        send();
    }
    function step(steps) {
        if (available) {
            setValue(Math.round((value + steps * 0.05) * 100) / 100);
            stepped();
        } else {
            pendingSteps += steps;
            read();
        }
    }
    function send() {
        const level = Math.round(value * maximum);
        if (!writer.running && level !== sent) {
            sent = level;
            writer.command = isLaptop ? ["brightnessctl", "--class=backlight", "set", level] : ["ddcutil", "setvcp", "10", level];
            writer.running = true;
        }
    }

    Process {
        id: reader
        command: ["sh", "-c", 'brightnessctl --class=backlight --machine-readable info 2>/dev/null || ddcutil --brief getvcp 10']
        stdout: StdioCollector {
            onStreamFinished: {
                // "device,backlight,current,percentage,maximum"
                const laptop = text.match(/^[^,]+,backlight,(\d+),\d+%,(\d+)/m);
                // "VCP 10 C current maximum"
                const info = laptop ?? text.match(/^VCP 10 C (\d+) (\d+)/m);
                root.isLaptop = laptop !== null;
                if (info && !writer.running) {
                    root.maximum = Number(info[2]) || 100;
                    root.sent = Number(info[1]);
                    root.value = root.sent / root.maximum;
                    if (root.pendingSteps !== 0) {
                        root.step(root.pendingSteps);
                    }
                }
                root.pendingSteps = 0;
            }
        }
    }
    Process {
        id: writer
        onExited: root.send()
    }
}
