pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Received notifications. Popups go away on their own but stay in the list until they are opened or dismissed, or until
// the application that sent them withdraws them.
Singleton {
    id: root
    readonly property int maximum: 50
    readonly property var all: server.trackedNotifications.values
    readonly property var popups: all.filter(a => live.popups.includes(a.id))
    readonly property var unseenList: all.filter(a => live.unseen.includes(a.id))
    readonly property int unseen: unseenList.length
    // Ids of the applications they come from.
    readonly property var unseenApps: unseenList.map(a => appOf(a)?.id).filter(id => id)
    property alias doNotDisturb: saved.doNotDisturb
    // Those of something that has not ended, which Tasks.qml shows.
    readonly property var ongoing: all.filter(a => isOngoing(a))
    // Newest first.
    readonly property var recent: [...all].sort((a, b) => (live.times[b.id] ?? 0) - (live.times[a.id] ?? 0) || b.id - a.id)
    // The same ones by application, and the applications from the newest notification to the oldest.
    readonly property var byApp: {
        const groups = {};
        for (const notification of recent.filter(a => !ongoing.includes(a))) {
            const app = notification.desktopEntry || notification.appName;
            // The prefix keeps the order: keys that look like numbers would go first.
            const key = app ? `app:${app}` : `id:${notification.id}`;
            groups[key] = [...(groups[key] ?? []), notification];
        }
        return groups;
    }
    // No popup is needed while the list is on screen.
    property bool listOpen: false

    onListOpenChanged: {
        live.popups = [];
        live.unseen = [];
    }

    // Entering a window of an application marks its notifications as seen. Coming back to the same window from the
    // launcher does not count, and neither does the first one after loading.
    readonly property var activeWindow: Umbriel.windows.find(w => w.active) ?? null
    readonly property string activeId: activeWindow?.id ?? ""
    property string lastActiveId: ""
    onActiveIdChanged: {
        if (activeId === "") {
            return;
        }
        if (lastActiveId !== "" && lastActiveId !== activeId) {
            const app = Apps.ofWindow(activeWindow.app_id)?.id;
            const seen = unseenList.filter(a => app && appOf(a)?.id === app).map(a => a.id);
            live.unseen = live.unseen.filter(id => !seen.includes(id));
        }
        lastActiveId = activeId;
    }

    function time(notification) {
        return timeText(new Date(live.times[notification.id] ?? Date.now()));
    }
    function timeText(date) {
        const today = date.toDateString() === new Date().toDateString();
        return Qt.locale().toString(date, today ? "HH:mm" : "ddd HH:mm");
    }
    function hide(notification) {
        live.popups = live.popups.filter(id => id !== notification.id);
        if (notification.transient) {
            notification.expire();
        }
    }
    function activate(notification) {
        const action = notification.actions.find(a => a.identifier === "default");
        const staysOpen = notification.resident;
        // Invoking an action already closes the notification, unless it asks to stay.
        action?.invoke();
        if (!action || staysOpen) {
            notification.dismiss();
        }
    }
    function appOf(notification) {
        return DesktopEntries.heuristicLookup(notification.desktopEntry || notification.appName);
    }
    function appIcon(notification) {
        return Quickshell.iconPath(notification.appIcon, true) || Quickshell.iconPath(appOf(notification)?.icon ?? "", true);
    }
    // Icon of Glyph.qml that the shell asks for in its own notifications.
    function glyph(notification) {
        const name = notification.hints["x-shell-glyph"] ?? "";
        return name in Drawings.all ? name : "";
    }
    // From 0 to 1, or -1 if it does not tell. Volume and brightness use it too, in notifications that are not kept.
    function progress(notification) {
        const value = notification.hints["value"];
        return value === undefined || notification.transient || !(value >= 0) ? -1 : Math.min(1, value / 100);
    }
    function isOngoing(notification) {
        const part = progress(notification);
        return part >= 0 && part < 1;
    }
    function dismissAll(notifications) {
        // A copy, because the list changes with each one.
        for (const notification of [...notifications]) {
            notification.dismiss();
        }
    }
    function record(notification) {
        const alive = all.map(a => a.id);
        const append = ids => [...ids.filter(id => id !== notification.id && alive.includes(id)), notification.id];
        const times = { [notification.id]: Date.now() };
        for (const id of alive) {
            times[id] = times[id] ?? live.times[id];
        }
        live.times = times;
        if (listOpen || isOngoing(notification)) {
            return;
        }
        live.unseen = append(live.unseen);
        if (!doNotDisturb || notification.urgency === NotificationUrgency.Critical) {
            live.popups = append(live.popups);
        }
    }

    QtObject {
        id: live
        property var popups: []
        property var unseen: []
        property var times: ({})
        onPopupsChanged: saved.popups = JSON.stringify(popups)
        onUnseenChanged: saved.unseen = JSON.stringify(unseen)
        onTimesChanged: saved.times = JSON.stringify(times)
    }
    // What must survive a shell reload. Stored as text because lists are not kept.
    PersistentProperties {
        id: saved
        reloadableId: "notifications"
        property bool doNotDisturb: false
        property string popups: "[]"
        property string unseen: "[]"
        property string times: "{}"
        onReloaded: {
            const [e, s, h] = [popups, unseen, times].map(t => JSON.parse(t));
            live.popups = e;
            live.unseen = s;
            live.times = h;
        }
    }
    NotificationServer {
        id: server
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: notification => {
            notification.tracked = true;
            if (!notification.lastGeneration) {
                root.record(notification);
                if (!root.isOngoing(notification)) {
                    AlertSounds.notify(notification);
                }
                if (root.all.length > root.maximum) {
                    root.all[0].dismiss();
                }
            }
        }
    }
    // For the lock screen, which is another program.
    onUnseenChanged: countFile.setText(`${unseen}\n`)
    Component.onCompleted: countFile.setText(`${unseen}\n`)
    FileView {
        id: countFile
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/umbriel-edit-notifications`
        preload: false
        printErrors: false
    }
    // An application can change a notification it already sent: that counts as a new one.
    Instantiator {
        model: server.trackedNotifications
        Connections {
            required property var modelData
            target: modelData
            function onSummaryChanged() { root.record(modelData); }
            function onBodyChanged() { root.record(modelData); }
            // Something that has just ended is told as any other.
            property bool wasOngoing: root.isOngoing(modelData)
            function onHintsChanged() {
                const isOngoing = root.isOngoing(modelData);
                if (wasOngoing && !isOngoing) {
                    root.record(modelData);
                }
                wasOngoing = isOngoing;
            }
        }
    }
}
