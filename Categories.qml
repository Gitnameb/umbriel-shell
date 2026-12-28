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

    function ofApp(app) {
        const ids = standard.filter(c => c.from.some(name => app.categories.includes(name))).map(c => c.id);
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
    function add(apps) {
        const id = `own-${Date.now()}`;
        Settings.ownCategories = [...own, { id, name: Translations.t.newCategory, glyph: glyphs[0], apps }];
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
        const apps = own.find(c => c.id === id).apps;
        change(id, { apps: apps.includes(app.id) ? apps.filter(a => a !== app.id) : [...apps, app.id] });
    }
    function toggleHidden(id) {
        Settings.hiddenCategories = hidden.includes(id) ? hidden.filter(h => h !== id) : [...hidden, id];
    }
}
