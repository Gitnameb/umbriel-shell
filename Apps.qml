pragma Singleton
import Quickshell

// Which application a window belongs to, and the icons of what each one offers.
Singleton {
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
        return DesktopEntries.heuristicLookup(appId ?? "")
            ?? DesktopEntries.applications.values.find(app => appId && app.name.toLowerCase() === appId.toLowerCase()) ?? null;
    }
}
