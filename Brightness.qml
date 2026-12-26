pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Monitor brightness over DDC. Monitors answer slowly, so changes are sent one at a time and always the latest one.
Singleton {
    id: root
    // From 0 to 1; negative when the monitor does not support it.
    property real value: -1
    readonly property bool available: value >= 0
    property int maximum: 100
    property int sent: -1

    function read() {
        if (!reader.running && !writer.running) {
            reader.running = true;
        }
    }
    function setValue(newValue) {
        value = Math.max(0, Math.min(1, newValue));
        send();
    }
    function send() {
        const level = Math.round(value * maximum);
        if (!writer.running && level !== sent) {
            sent = level;
            writer.command = ["ddcutil", "setvcp", "10", level];
            writer.running = true;
        }
    }

    Process {
        id: reader
        command: ["ddcutil", "--brief", "getvcp", "10"]
        stdout: StdioCollector {
            onStreamFinished: {
                // "VCP 10 C current maximum"
                const info = text.match(/^VCP 10 C (\d+) (\d+)/m);
                if (info && !writer.running) {
                    root.maximum = Number(info[2]) || 100;
                    root.sent = Number(info[1]);
                    root.value = root.sent / root.maximum;
                }
            }
        }
    }
    Process {
        id: writer
        onExited: root.send()
    }
}
