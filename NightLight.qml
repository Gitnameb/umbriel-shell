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
    // Its program already told whether it is available.
    property bool wasAnswered: false
    readonly property bool isOn: Settings.nightLight
    // From 0 to 1. Kept here while it changes, and saved when it settles.
    property real warmth: Settings.nightLightWarmth
    readonly property int kelvin: isOn ? Math.round(5500 - warmth * 3000) : 6500
    // "manual", "sunset" or "custom".
    readonly property string schedule: Settings.nightLightSchedule
    // Start and end of the night, in minutes of the day.
    readonly property var hours: schedule === "sunset" ? Sun.hours
        : [minutes(Settings.nightLightStart), minutes(Settings.nightLightEnd)]
    readonly property bool isNight: Sun.isBetween(...hours)
    readonly property bool canFollow: Settings.isLoaded && Sun.isLoaded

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

    onIsNightChanged: follow()
    onCanFollowChanged: {
        follow();
        agent.send();
    }
    onKelvinChanged: agent.send()

    // Its program runs to tell whether the screens allow it, and then only while there is something to change: without it, their
    // colors are the normal ones.
    onIsOnChanged: {
        if (isOn) {
            leaving.stop();
            agent.running = true;
        } else {
            leaving.restart();
        }
    }
    Component.onCompleted: agent.running = true
    // Enough for the colors to fade back.
    Timer { id: leaving; interval: 2000; onTriggered: agent.running = root.isOn }

    Timer { id: saveDelay; interval: 500; onTriggered: Settings.nightLightWarmth = root.warmth }
    Process {
        id: agent
        function send() {
            // Not with the default values while the chosen ones are read.
            if (running && Settings.isLoaded) {
                write(`${root.kelvin}\n`);
            }
        }
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("night-light.py")]
        onStarted: send()
        stdout: SplitParser {
            onRead: line => {
                if (line === "failed") {
                    root.failed = true;
                } else {
                    root.available = line === "ready";
                    root.wasAnswered = true;
                    if (!root.isOn && !leaving.running) {
                        leaving.restart();
                    }
                }
            }
        }
        stderr: SplitParser { onRead: line => console.warn("night-light:", line) }
        onExited: agentRestart.start()
    }
    Timer { id: agentRestart; interval: 3000; onTriggered: agent.running = root.isOn || !root.wasAnswered }
}
