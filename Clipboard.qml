pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What was copied since the session started. clipboard.py keeps it.
Singleton {
    id: root
    // Newest first: { id, kind, text, path }, with kind being "text" or "image".
    property var entries: []
    readonly property string script: Quickshell.shellPath("clipboard.py")

    function run(args) {
        runner.queue = [...runner.queue, args];
        runner.next();
    }
    function copy(id) {
        run(["copy", id]);
    }
    function remove(ids) {
        run(["delete", ...ids]);
    }

    component Reader: SplitParser { onRead: line => root.entries = JSON.parse(line) }
    Process {
        running: true
        command: ["wl-paste", "--watch", "python3", root.script, "store"]
        stdout: Reader {}
    }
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
        onExited: next()
        stdout: Reader {}
    }
}
