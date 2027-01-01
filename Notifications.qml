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
    // For how long: one of quietTimes, and when it ends, or 0.
    readonly property var quietTimes: ["half", "hour", "tomorrow", "always"]
    readonly property string quietFor: saved.quietFor
    readonly property string quietText: saved.quietUntil > 0 ? Translations.t.until.arg(timeText(new Date(saved.quietUntil))) : Translations.t.untilTurnedOff
    function setQuiet(isOn) {
        saved.quietFor = "always";
        saved.quietUntil = 0;
        doNotDisturb = isOn;
    }
    function setQuietFor(time) {
        const end = new Date();
        if (time === "tomorrow") {
            // Of the same day, for who is still up.
            end.setDate(end.getDate() + (end.getHours() < 5 ? 0 : 1));
            end.setHours(7, 0, 0, 0);
        } else {
            end.setMinutes(end.getMinutes() + (time === "half" ? 30 : 60));
        }
        saved.quietFor = time;
        saved.quietUntil = time === "always" ? 0 : end.getTime();
        doNotDisturb = true;
    }
    // By the clock and not by adding up, as the computer can be suspended meanwhile.
    Timer {
        running: saved.doNotDisturb && saved.quietUntil > 0
        interval: 15000
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (Date.now() >= saved.quietUntil) {
                root.setQuiet(false);
            }
        }
    }

    // How each application tells things. In the settings there are only those that are not as the rest.
    readonly property var modes: [
        { value: "", glyph: "bell", name: Translations.t.modeNormal, about: Translations.t.modeNormalAbout },
        { value: "listed", glyph: "bell-off", name: Translations.t.modeListed, about: Translations.t.modeListedAbout },
        { value: "blocked", glyph: "forbidden", name: Translations.t.modeBlocked, about: Translations.t.modeBlockedAbout }
    ]
    // Browsers write the address of the page as a first line, apart from the text. It is always shown, next to the time: the page
    // chooses everything else, and could pose as another.
    function siteOf(notification) {
        const [line, next] = notification.body.split("\n");
        const isAddress = /^(localhost|[^\s\/@:]+\.[^\s\/@:]+)(:\d+)?$/.test(line) && !next;
        return isAddress && appOf(notification)?.categories.includes("WebBrowser") ? line : "";
    }
    function siteName(notification) {
        return siteOf(notification).replace(/^www\./, "");
    }
    function textOf(notification) {
        return siteOf(notification) === "" ? notification.body : notification.body.split("\n").slice(2).join("\n");
    }
    // Who tells it, when it goes alone.
    function nameOf(notification) {
        return siteName(notification) || notification.appName;
    }
    // Each page can count as an application.
    function groupName(notification) {
        return Settings.groupsSites ? nameOf(notification) : notification.appName;
    }
    function groupHeader(notification) {
        return [groupName(notification), Settings.groupsSites ? "" : siteName(notification), time(notification)].filter(t => t).join(" · ");
    }
    function appKey(notification) {
        return appOf(notification)?.id || notification.desktopEntry || notification.appName;
    }
    function groupKey(notification) {
        return Settings.groupsSites && siteOf(notification) || appKey(notification);
    }
    // Not the one of the browser for its own settings, as how each page tells things is chosen here.
    function actionsOf(notification) {
        const isSite = siteOf(notification) !== "";
        return notification.actions.filter(a => a.identifier !== "default" && !(isSite && a.identifier === "settings"));
    }
    // Settings.notificationModes has the key of each application, and "site:" with the address of each page.
    function modeOf(key) {
        return Settings.notificationModes[key] ?? "";
    }
    function modeName(key) {
        return modes.find(m => m.value === modeOf(key)).name;
    }
    // That of its browser, unless it has its own.
    function modeOfSite(site, browser) {
        return Settings.notificationModes[`site:${site}`] ?? modeOf(browser);
    }
    function modeFor(notification) {
        return modeOfSite(siteOf(notification), appKey(notification));
    }
    // Only what differs from the usual is kept.
    function setMode(key, mode, usual = "") {
        const all = Object.assign({}, Settings.notificationModes);
        delete all[key];
        if (mode !== usual) {
            all[key] = mode;
        }
        Settings.notificationModes = all;
    }
    function setSiteMode(site, browser, mode) {
        setMode(`site:${site}`, mode, modeOf(browser));
    }
    // The pages with something chosen, and those that sent something through that browser.
    function sitesOf(browser) {
        const chosen = Object.keys(Settings.notificationModes).filter(key => key.startsWith("site:")).map(key => key.slice(5));
        const sent = all.filter(n => appKey(n) === browser).map(siteOf).filter(site => site);
        return [...new Set([...chosen, ...sent])].sort();
    }
    // Who sends notifications without being in the menu, such as the shell.
    readonly property var strangers: {
        const keys = [...Object.keys(Settings.notificationModes).filter(key => !key.startsWith("site:")), ...all.map(appKey)];
        return [...new Set(keys)].filter(key => key && !DesktopEntries.applications.values.some(app => app.id === key));
    }
    // Neither a popup nor a sound. What is important is always told, but not by an application that was silenced. An alarm that
    // rings always is.
    function isQuiet(notification) {
        return !("x-shell-alarm" in notification.hints) && (modeFor(notification) !== ""
            || notification.urgency !== NotificationUrgency.Critical
            && (doNotDisturb || Settings.quietInFullscreen && Umbriel.hasFullscreen(Umbriel.focusedOutput)));
    }
    // Those of something that has not ended, which Tasks.qml shows.
    readonly property var ongoing: all.filter(a => isOngoing(a))
    // Newest first.
    readonly property var recent: [...all].sort((a, b) => (live.times[b.id] ?? 0) - (live.times[a.id] ?? 0) || b.id - a.id)
    // The same ones by application, and the applications from the newest notification to the oldest.
    readonly property var byApp: {
        const groups = {};
        for (const notification of recent.filter(a => !ongoing.includes(a))) {
            const app = groupKey(notification);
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
        return Apps.ofWindow(notification.desktopEntry || notification.appName);
    }
    // What it brings, or the icon of its page, or that of its application.
    function pictureOf(notification) {
        return imageOf(notification) || SiteIcons.path(siteOf(notification)) || appIcon(notification);
    }
    function groupPicture(notification) {
        const site = Settings.groupsSites ? siteOf(notification) : "";
        return site === "" ? appIcon(notification) : SiteIcons.path(site) || pictureOf(notification);
    }
    // Empty too when it is an icon by its name and there is none.
    function imageOf(notification) {
        const name = notification.image.startsWith("image://icon/") ? notification.image.slice(13).split("?")[0] : "";
        return name === "" || name.startsWith("/") ? notification.image : Icons.path(name);
    }
    function appIcon(notification) {
        return Icons.path(notification.appIcon) || Icons.path(appOf(notification)?.icon ?? "");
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
        if (!isQuiet(notification)) {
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
        property string quietFor: "always"
        property real quietUntil: 0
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
            // Without keeping it, it is closed right away.
            if (root.modeFor(notification) === "blocked" && !notification.lastGeneration && !("x-shell-alarm" in notification.hints)) {
                return;
            }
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
        QtObject {
            id: watched
            required property var modelData
            readonly property string site: root.siteOf(modelData)
            onSiteChanged: SiteIcons.look(site)
            readonly property Connections changes: Connections {
                target: watched.modelData
                function onSummaryChanged() { root.record(watched.modelData); }
                function onBodyChanged() { root.record(watched.modelData); }
                // Something that has just ended is told as any other.
                property bool wasOngoing: root.isOngoing(watched.modelData)
                function onHintsChanged() {
                    const isOngoing = root.isOngoing(watched.modelData);
                    if (wasOngoing && !isOngoing) {
                        root.record(watched.modelData);
                    }
                    wasOngoing = isOngoing;
                }
            }
        }
    }
}
