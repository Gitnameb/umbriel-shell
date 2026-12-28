pragma Singleton
import QtQuick
import Quickshell

// Categories of the applications in the launcher: the standard ones, that each application says, and the ones that each person
// adds. An application can be in several.
Singleton {
    id: root
    // In the order they are shown. "from" has the standard names.
    readonly property var standard: [
        { id: "internet", glyph: "globe", from: ["Network"] },
        { id: "games", glyph: "gamepad", from: ["Game"] },
        { id: "media", glyph: "music", from: ["AudioVideo", "Audio", "Video"] },
        { id: "graphics", glyph: "image", from: ["Graphics"] },
        { id: "office", glyph: "document", from: ["Office", "Education", "Science"] },
        { id: "development", glyph: "code", from: ["Development"] },
        { id: "system", glyph: "computer", from: ["System", "Settings", "Utility"] },
        { id: "other", glyph: "more", from: [] }
    ].map(c => Object.assign(c, { name: Translations.t.appCategories[c.id] }))
    // [{ id, name, glyph, apps }], with the ids of the applications.
    // Copied because the lists that come from the file are not arrays.
    readonly property var own: JSON.parse(JSON.stringify(Settings.ownCategories))
    // { app id: { id: whether it is in it } }, for the standard ones where someone changed what the application says.
    readonly property var changes: JSON.parse(JSON.stringify(Settings.categoryChanges))
    readonly property var hidden: JSON.parse(JSON.stringify(Settings.hiddenCategories))
    readonly property var glyphs: ["star", "heart", "home", "briefcase", "book", "wrench", "folder", "bolt", "sun", "moon", "palette", "camera",
        "headphones", "gamepad", "phone", "clock", "location", "lock"]

    // The standard ones that some application says.
    readonly property var used: {
        const ids = [].concat(...DesktopEntries.applications.values.map(app => ofApp(app)));
        return standard.filter(c => ids.includes(c.id));
    }
    // An own one without applications is not there either.
    readonly property var shown: [...used.filter(c => !hidden.includes(c.id)), ...own.filter(c => appsOf(c).length > 0)]

    // To choose from: "other" is only for the applications that are in none.
    readonly property var choices: [...standard.filter(c => c.id !== "other" && !hidden.includes(c.id)), ...own]

    function says(app, category) {
        return category.from.some(name => app.categories.includes(name));
    }
    function ofApp(app) {
        const ids = standard.filter(c => changes[app.id]?.[c.id] ?? says(app, c)).map(c => c.id);
        return ids.length > 0 ? ids : ["other"];
    }
    function has(id, app) {
        return own.find(c => c.id === id)?.apps.includes(app.id) ?? ofApp(app).includes(id);
    }
    // Without the ones that were uninstalled, which come back if they are installed again.
    function appsOf(category) {
        return DesktopEntries.applications.values.filter(app => category.apps.includes(app.id));
    }

    // Tells the id of the new one.
    function add(apps, name) {
        const id = `own-${Date.now()}`;
        Settings.ownCategories = [...own, { id, name: name ?? Translations.t.newCategory, glyph: glyphs[0], apps }];
        Settings.showAppCategories = true;
        return id;
    }
    function change(id, values) {
        Settings.ownCategories = own.map(c => c.id === id ? Object.assign({}, c, values) : c);
    }
    function remove(id) {
        Settings.ownCategories = own.filter(c => c.id !== id);
    }
    function toggleApp(id, app) {
        const isIn = has(id, app);
        const category = standard.find(c => c.id === id);
        if (category) {
            const all = Object.assign({}, changes, { [app.id]: Object.assign({}, changes[app.id], { [id]: !isIn }) });
            // Back to what the application says.
            if (says(app, category) === !isIn) {
                delete all[app.id][id];
            }
            if (Object.keys(all[app.id]).length === 0) {
                delete all[app.id];
            }
            Settings.categoryChanges = all;
        } else {
            const apps = own.find(c => c.id === id).apps;
            change(id, { apps: isIn ? apps.filter(a => a !== app.id) : [...apps, app.id] });
        }
        if (!isIn) {
            Settings.showAppCategories = true;
        }
    }
    function toggleHidden(id) {
        Settings.hiddenCategories = hidden.includes(id) ? hidden.filter(h => h !== id) : [...hidden, id];
    }
}
