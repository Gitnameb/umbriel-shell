pragma Singleton
import Quickshell
import Quickshell.Io

// The programs that open when the session starts. autostart.py finds and changes them.
Singleton {
    id: root
    // [{ id, name, icon, on, delay, state, when, canRemove }]. "state" is "running", "failed", "missing" if it was uninstalled,
    // "closed" or "waiting" for the next session.
    property var all: []
    property var pending: []

    function find(id) {
        return all.find(e => e.id === id) ?? null;
    }
    function read() {
        run(["list"]);
    }
    function run(words) {
        pending = [...pending, words];
        next();
    }
    function next() {
        if (!helper.running && pending.length > 0) {
            helper.command = [Quickshell.shellPath("autostart.py"), ...pending[0]];
            pending = pending.slice(1);
            helper.running = true;
        }
    }
    // It shows at once, before it is written.
    function change(id, values, words) {
        all = all.map(e => e.id === id ? Object.assign({}, e, values) : e);
        run(words);
    }
    function toggle(entry) {
        change(entry.id, { on: !entry.on }, [entry.on ? "off" : "on", entry.id]);
    }
    function setDelay(entry, seconds) {
        change(entry.id, { delay: seconds }, ["delay", entry.id, seconds]);
    }
    function remove(entry) {
        all = all.filter(e => e.id !== entry.id);
        run(["remove", entry.id]);
    }
    function hasFailed(entry) {
        return entry?.on && (entry.state === "failed" || entry.state === "missing");
    }
    function status(entry) {
        const texts = Translations.t.autostart;
        return !entry.on ? texts.off : ({ running: texts.running, failed: texts.failed, missing: texts.missing, closed: texts.closed })[entry.state] ?? texts.waiting;
    }
    Process {
        id: helper
        stdout: StdioCollector {
            onStreamFinished: {
                // What was changed meanwhile comes in the next answer.
                if (text !== "" && root.pending.length === 0) {
                    root.all = JSON.parse(text);
                }
            }
        }
        onExited: root.next()
    }
}
