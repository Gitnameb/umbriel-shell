pragma Singleton
import Quickshell

// Which application a window belongs to.
Singleton {
    function ofWindow(appId) {
        // X11 programs often give their name instead of the one of their menu entry, such as "AIMP" for ru.aimp.app.
        return DesktopEntries.heuristicLookup(appId ?? "")
            ?? DesktopEntries.applications.values.find(app => appId && app.name.toLowerCase() === appId.toLowerCase()) ?? null;
    }
}
