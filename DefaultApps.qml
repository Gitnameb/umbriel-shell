pragma Singleton
import Quickshell
import Quickshell.Io

// The programs that open each thing. default-apps.py finds them.
Singleton {
    id: root
    property var found: ({})
    readonly property var kinds: ["browser", "files", "editor", "terminal"]

    // The last one chosen: it shows at once, before it is written.
    property string pickedKind: ""
    property string pickedId: ""

    function read() {
        if (!reader.running) {
            reader.command = [Quickshell.shellPath("default-apps.py"), "list"];
            reader.running = true;
        }
    }
    function chosen(kind) {
        const id = kind === pickedKind ? pickedId : found[kind]?.chosen;
        return found[kind]?.apps.find(app => app.id === id) ?? null;
    }
    function choose(kind, id) {
        if (!reader.running) {
            [pickedKind, pickedId] = [kind, id];
            reader.command = [Quickshell.shellPath("default-apps.py"), "set", kind, id];
            reader.running = true;
        }
    }
    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                if (text !== "") {
                    root.found = JSON.parse(text);
                }
                // If it could not be changed, what there was shows again.
                root.pickedKind = "";
            }
        }
    }
}
