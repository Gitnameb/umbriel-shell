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
    // It follows the light around, until someone changes it by hand.
    readonly property bool isAutomatic: Settings.isLoaded && Settings.automaticBrightness && LightSensor.available
    // What it was before a simulation, as the screen is real.
    property real before: -1
    // The keys changed it.
    signal stepped()

    function read() {
        if (!reader.running && !writer.running && !glide.running) {
            reader.running = true;
        }
    }
    // By hand.
    function setValue(newValue) {
        Settings.automaticBrightness = false;
        glide.stop();
        value = Math.max(0, Math.min(1, newValue));
        send();
    }
    function toggleAutomatic() {
        if (LightSensor.preview !== null && before < 0) {
            before = value;
        }
        Settings.automaticBrightness = !isAutomatic;
    }
    function simulateLight() {
        if (!LightSensor.hasSensor) {
            Settings.automaticBrightness = false;
        }
        LightSensor.preview = 120;
    }
    function stopSimulation() {
        if (before >= 0) {
            setValue(before);
            before = -1;
        }
        LightSensor.preview = null;
    }
    // A shadow that goes by, or a small change, is not followed.
    function follow() {
        if (!isAutomatic || LightSensor.level < 0 || Math.abs(LightSensor.level - glide.to) < 0.06) {
            settle.stop();
        } else if (!available) {
            read();
        } else if (glide.to < 0) {
            glideTo(LightSensor.level);
        } else {
            settle.start();
        }
    }
    function glideTo(level) {
        glide.stop();
        glide.to = level;
        glide.start();
    }
    readonly property string followed: `${isAutomatic} ${available} ${LightSensor.level}`
    onFollowedChanged: follow()
    onIsAutomaticChanged: {
        LightSensor.isUsed = isAutomatic;
        if (!isAutomatic) {
            glide.stop();
            glide.to = -1;
        }
    }
    onValueChanged: {
        // Monitors are too slow to go little by little.
        if (glide.running && isLaptop) {
            send();
        }
    }
    Timer { id: settle; interval: 1500; onTriggered: root.glideTo(LightSensor.level) }
    NumberAnimation {
        id: glide
        target: root
        property: "value"
        to: -1
        duration: 800
        easing.type: Easing.InOutQuad
        onFinished: root.send()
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
                if (info && !writer.running && !glide.running) {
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
