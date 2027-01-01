pragma Singleton
import QtQuick
import Quickshell

// What is being done now and how far it is: what ProgramInstaller.qml and Updates.qml install, what programs tell as they would to the icons of
// Ubuntu or KDE (usage-watch.py listens), and the notifications that have a progress. NotificationList.qml shows it, and the bell a ring.
Singleton {
    id: root
    // { title, detail, icon, progress }, or null.
    property var installation: null
    signal installationOpened()
    readonly property var update: Updates.task

    // Each one is { app, title, detail, icon, progress, notification }, by a key that lasts as long as the task.
    readonly property var all: {
        const tasks = {};
        if (installation) {
            tasks.installation = installation;
        }
        if (update) {
            tasks.update = update;
        }
        for (const id in InUse.tasks) {
            const { progress, count } = InUse.tasks[id];
            const app = Apps.ofWindow(id);
            tasks[`app:${id}`] = { appId: id, app: "", title: app?.name ?? id, detail: count > 0 ? Translations.t.tasksInProgress.arg(count) : "",
                icon: Icons.path(app?.icon ?? ""), progress };
        }
        for (const notification of Notifications.ongoing) {
            tasks[`notification:${notification.id}`] = { notification, app: notification.appName, title: notification.summary, detail: notification.body,
                icon: Notifications.imageOf(notification) || Notifications.appIcon(notification), progress: Notifications.progress(notification) };
        }
        return tasks;
    }
    readonly property var keys: Object.keys(all)
    // Of all of them together.
    readonly property real progress: keys.length > 0 ? keys.reduce((sum, key) => sum + all[key].progress, 0) / keys.length : 0

    function open(key) {
        const task = all[key];
        if (key === "installation") {
            installationOpened();
        } else if (key === "update") {
            Menus.openSettings("updates");
        } else if (task?.notification) {
            Notifications.activate(task.notification);
        } else if (task) {
            const app = Apps.ofWindow(task.appId);
            const window = Umbriel.windows.find(w => app && Apps.ofWindow(w.app_id)?.id === app.id);
            if (window) {
                Umbriel.action("window-focus", { window: window.id });
            } else if (app) {
                Apps.open(app);
            }
        }
    }
}
