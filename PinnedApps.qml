pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The applications that go first in the launcher, and opening some of them when the session starts.
Singleton {
    id: root
    // [{ id, opensAtStart }], in the order they were pinned. Copied because the lists that come from the file are not arrays.
    readonly property var pinned: JSON.parse(JSON.stringify(Settings.pinnedApps))
    // [{ app, opensAtStart }], without the ones that were uninstalled, which come back if they are installed again.
    readonly property var all: pinned.map(p => ({ app: DesktopEntries.applications.values.find(a => a.id === p.id), opensAtStart: p.opensAtStart })).filter(p => p.app)

    // From 0; negative when it is not pinned.
    function place(app) {
        return pinned.findIndex(p => p.id === app?.id);
    }
    function toggle(app) {
        Settings.pinnedApps = place(app) < 0 ? [...pinned, { id: app.id, opensAtStart: false }] : pinned.filter(p => p.id !== app.id);
    }
    function setOpensAtStart(app, opens) {
        Settings.pinnedApps = pinned.map(p => p.id === app.id ? { id: p.id, opensAtStart: opens } : p);
    }

    readonly property bool isReady: Settings.isLoaded && Umbriel.isReady && DesktopEntries.applications.values.length > 0
    onIsReadyChanged: start()
    Component.onCompleted: start()
    function start() {
        if (isReady && !firstTime.running) {
            firstTime.running = true;
        }
    }
    // Once in each session, even if the shell starts again: the socket of Umbriel is another one in each. It tells the ones that the
    // system opens by itself.
    Process {
        id: firstTime
        command: ["sh", "-c", `
            mark="$XDG_RUNTIME_DIR/$(basename "$UMBRIEL_SOCKET").started"
            session=$(stat -c %i-%Y "$UMBRIEL_SOCKET") || exit
            [ "$(cat "$mark" 2>/dev/null)" != "$session" ] || exit
            echo "$session" > "$mark"
            echo first
            systemctl --user --quiet is-active xdg-desktop-autostart.target || exit 0
            ls "\${XDG_CONFIG_HOME:-$HOME/.config}/autostart" /etc/xdg/autostart 2>/dev/null`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [first, ...files] = text.split("\n");
                if (first === "first") {
                    opening.queue = root.all.filter(p => p.opensAtStart && !files.includes(`${p.app.id}.desktop`)).map(p => p.app);
                    opening.running = opening.queue.length > 0;
                }
            }
        }
    }
    // One at a time, when the bar is already there, and not those that something else has opened.
    Timer {
        id: opening
        property var queue: []
        interval: 1200
        repeat: true
        onTriggered: {
            const [app, ...rest] = queue;
            queue = rest;
            running = rest.length > 0;
            if (!Umbriel.windows.some(w => Apps.ofWindow(w.app_id)?.id === app.id)) {
                Apps.open(app);
            }
        }
    }
}
