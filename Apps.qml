pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which application a window belongs to, the icons of what each one offers, and where it is installed.
Singleton {
    id: root
    // The icons that applications give to their options do not match the others, so the usual ones are told by their names.
    readonly property var actionGlyphs: [
        [/private|incognito/i, "private-window"], [/new-.*window/i, "new-window"], [/^play/i, "play"], [/^stop/i, "stop"],
        [/^next/i, "next"], [/^prev/i, "previous"], [/settings|preferences/i, "gear"], [/trash/i, "trash"]
    ]
    function actionGlyph(id) {
        return actionGlyphs.find(pair => pair[0].test(id))?.[1] ?? "open";
    }
    function ofWindow(appId) {
        // X11 programs often give their name instead of the one of their menu entry, such as "AIMP" for ru.aimp.app.
        // First, for who asks to know when it changes: the search does not tell.
        const all = DesktopEntries.applications.values;
        const exact = DesktopEntries.heuristicLookup(appId ?? "");
        if (exact || !appId) {
            return exact ?? null;
        }
        // Gear Lever names the entry of an AppImage after its file, and only the end of what its window says is in it: "ElyPrismLauncher"
        // for io.github.elyprismlauncher.ElyPrismLauncher.
        const id = appId.toLowerCase();
        const end = id.split(".").length > 2 ? id.split(".").pop() : id;
        return all.find(app => app.name.toLowerCase() === id) ?? all.find(app => (app.startupClass ?? "").toLowerCase() === end) ?? ofProgram(id) ?? ofOrigin(appId);
    }
    // Others are called as what they run: "gnome-disks" for org.gnome.DiskUtility. Only if no other entry runs the same.
    function ofProgram(name) {
        const some = DesktopEntries.applications.values.filter(app => programOf(app) === name.toLowerCase());
        return some.length === 1 ? some[0] : null;
    }
    function programOf(app) {
        const word = app.command.find((w, i) => !(i === 0 && /(^|\/)env$/.test(w)) && !/^\w+=/.test(w)) ?? "";
        const program = word.split("/").pop().toLowerCase();
        return /^((ba|da|z|k|fi)?sh|python[\d.]*|perl|flatpak|java|wine)$/.test(program) ? "" : program;
    }
    // And for the rest it does not matter what they say: the system knows what opened them.
    function ofOrigin(appId) {
        const about = Icons.carried[appId];
        // What a terminal opened is not a terminal.
        const entry = (about?.ids ?? []).map(id => DesktopEntries.byId(id)).find(app => app && !app.categories.includes("TerminalEmulator"));
        // An AppImage has its own icon.
        return entry ?? (about?.icon ? [] : about?.programs ?? []).map(name => ofProgram(name)).find(app => app) ?? null;
    }
    // Quickshell leaves "%%" as it is written, which stands for one.
    function commandOf(entry) {
        return entry.command.map(word => word.replace(/%%/g, "%"));
    }
    // An application, or one of its options.
    function open(app, option) {
        const entry = option ?? app;
        Quickshell.execDetached({
            command: [Quickshell.shellPath("open-app.sh"), app.id, ...(app.runInTerminal ? [Quickshell.shellPath("terminal.sh")] : []), ...commandOf(entry)],
            workingDirectory: app.workingDirectory
        });
    }
    // The ids of those that remove-program.py can remove.
    property var removable: []
    signal removalRequested(var app)
    readonly property var ids: DesktopEntries.applications.values.map(app => app.id)
    onIdsChanged: lookAtRemovable.restart()
    Timer { id: lookAtRemovable; interval: 3000; onTriggered: removableReader.running = true }
    Process {
        id: removableReader
        command: [Quickshell.shellPath("remove-program.py"), "list"]
        stdout: StdioCollector { onStreamFinished: root.removable = text ? JSON.parse(text) : [] }
    }
    // In the file manager.
    function showLocation(app) {
        location.appName = app.name;
        location.exec(["sh", Quickshell.shellPath("app-location.sh"), ...commandOf(app)]);
    }
    Process {
        id: location
        property string appName: ""
        onExited: code => {
            if (code !== 0) {
                Quickshell.execDetached(["notify-send", "-a", appName, appName, Translations.t.locationNotFound]);
            }
        }
    }
}
