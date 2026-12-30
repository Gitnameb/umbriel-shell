pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What was copied since the session started, and what is pinned. clipboard.py keeps it.
Singleton {
    id: root
    // The pinned ones and then the rest, each newest first: { id, kind, path, time, pinned, text or size }, with kind being "text", "link", "color" or "image".
    property var entries: []
    readonly property string script: Quickshell.shellPath("clipboard.py")

    function run(args) {
        runner.queue = [...runner.queue, args];
        runner.next();
    }
    // What was asked with copy() can be pasted.
    signal copied()
    function copy(id) {
        run(["copy", id]);
    }
    function togglePin(entry) {
        run([entry.pinned ? "unpin" : "pin", entry.id]);
    }
    function remove(ids) {
        run(["delete", ...ids]);
    }

    component Reader: SplitParser { onRead: line => root.entries = JSON.parse(line) }
    Process {
        id: watcher
        running: true
        command: ["wl-paste", "--watch", "python3", root.script, "store"]
        stdout: Reader {}
        onRunningChanged: {
            if (!running) {
                again.restart();
            }
        }
    }
    Timer { id: again; interval: 2000; onTriggered: watcher.running = true }
    Process {
        id: runner
        property var queue: [["list"]]
        function next() {
            if (!running && queue.length > 0) {
                command = ["python3", root.script, ...queue[0]];
                queue = queue.slice(1);
                running = true;
            }
        }
        Component.onCompleted: next()
        onExited: {
            if (command[2] === "copy") {
                root.copied();
            }
            next();
        }
        stdout: Reader {}
    }
}
