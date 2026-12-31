pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// What is listening or watching now: microphone, camera, screen and location. PipeWire tells who gets sound or pictures, and
// usage-watch.py the rest. That one also locks the session before the computer sleeps, so it is always running.
Singleton {
    id: root
    readonly property var groups: Pipewire.linkGroups.values
    // Each use is { kind, app }, with kind being a key of `kinds`.
    readonly property var now: {
        const uses = watched.camera.map(name => ({ kind: "camera", app: appName(name) }));
        for (const group of groups) {
            const kind = group.state === PwLinkState.Active ? kindOf(group.source, group.target) : "";
            if (kind) {
                const properties = group.target.properties;
                uses.push({ kind, app: appName(properties["application.process.binary"], properties["application.name"] || group.target.name) });
            }
        }
        if (watched.location) {
            uses.push({ kind: "location", app: "" });
        }
        return uses.filter((use, i) => uses.findIndex(u => u.kind === use.kind && u.app === use.app) === i);
    }
    // Whether any program makes a sound, for AutoSuspend.qml.
    readonly property bool hasSound: groups.some(g => g.state === PwLinkState.Active && g.source && (g.source.type & PwNodeType.AudioOutStream) === PwNodeType.AudioOutStream)
    // What the bar shows. The end takes a moment, so that a short pause does not make it blink.
    property var uses: []
    onNowChanged: {
        if (now.length >= uses.length) {
            uses = now;
        } else {
            ending.restart();
        }
    }
    Timer { id: ending; interval: 1000; onTriggered: root.uses = root.now }

    readonly property var kinds: ["camera", "microphone", "screen", "location"]
    readonly property var used: kinds.filter(kind => uses.some(u => u.kind === kind))

    // Sound taken from an output is not the microphone, and Easy Effects only passes it on.
    function kindOf(source, target) {
        if (!source || !target || target.name.startsWith("ee_") || target.name.startsWith("easyeffects")) {
            return "";
        }
        const has = (node, type) => (node.type & type) === type;
        if (has(source, PwNodeType.VideoSource)) {
            const properties = source.properties;
            return properties["device.api"] || properties["media.role"] === "Camera" ? "camera" : "screen";
        }
        // By who listens: virtual microphones have no type of their own here.
        if (has(target, PwNodeType.AudioInStream) && !source.isStream && !source.isSink && target.properties["stream.monitor"] !== "true") {
            return "microphone";
        }
        return "";
    }
    function appName(program, fallback) {
        const entry = [program, fallback].filter(name => name).map(name => Apps.ofWindow(name)).find(found => found);
        return entry?.name || fallback || program || "";
    }

    // Their state and properties are only known while tracked.
    PwObjectTracker { objects: [...root.groups, ...root.groups.map(g => g.source), ...root.groups.map(g => g.target)] }

    // What programs are doing, by the id of each one: { progress, count }. For Tasks.qml.
    property var tasks: ({})
    readonly property var unknown: ({ camera: [], location: false, awake: 0 })
    property var watched: unknown
    // How many programs ask not to lock the session, for AutoLock.qml.
    readonly property int awakeRequests: watched.awake
    Process {
        id: watcher
        running: true
        command: ["python3", Quickshell.shellPath("usage-watch.py")]
        stdout: SplitParser { 
            onRead: line => {
                const read = JSON.parse(line);
                if (read.tasks) {
                    root.tasks = read.tasks;
                } else if (read.disks) {
                    Disks.update(read);
                } else if (read.takenOut !== undefined) {
                    Disks.onTakenOut(read.takenOut);
                } else {
                    root.watched = read;
                }
            }
        }
        stderr: SplitParser { onRead: line => console.warn("usage-watch:", line) }
        onExited: {
            root.watched = root.unknown;
            root.tasks = {};
            again.restart();
        }
    }
    Timer { id: again; interval: 10000; onTriggered: watcher.running = true }
}
