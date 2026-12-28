pragma Singleton
import Quickshell

// Which application a window belongs to, and the category of each application.
Singleton {
    // In the order they are shown. Applications say theirs with the standard names in "from".
    readonly property var categories: [
        { name: "internet", glyph: "globe", from: ["Network"] },
        { name: "games", glyph: "gamepad", from: ["Game"] },
        { name: "media", glyph: "music", from: ["AudioVideo", "Audio", "Video"] },
        { name: "graphics", glyph: "image", from: ["Graphics"] },
        { name: "office", glyph: "document", from: ["Office", "Education", "Science"] },
        { name: "development", glyph: "code", from: ["Development"] },
        { name: "system", glyph: "computer", from: ["System", "Settings", "Utility"] },
        { name: "other", glyph: "more", from: [] }
    ]
    // Many say several: the first one here wins, so that Steam is a game although it is also internet.
    readonly property var priority: ["games", "development", "graphics", "media", "office", "internet", "system"]

    function categoryOf(app) {
        return priority.find(name => categories.find(c => c.name === name).from.some(c => app.categories.includes(c))) ?? "other";
    }
    function ofWindow(appId) {
        // X11 programs often give their name instead of the one of their menu entry, such as "AIMP" for ru.aimp.app.
        return DesktopEntries.heuristicLookup(appId ?? "")
            ?? DesktopEntries.applications.values.find(app => appId && app.name.toLowerCase() === appId.toLowerCase()) ?? null;
    }
}
