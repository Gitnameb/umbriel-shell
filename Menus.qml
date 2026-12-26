pragma Singleton
import Quickshell

// Tracks the open menu. Umbriel closes a menu on a click in another application, but not on a click in the wallpaper or
// the bar, which belong to the shell itself: those call close().
Singleton {
    property var open: null
    property var justClosed: null

    function close() {
        justClosed = open;
        if (open) {
            open.visible = false;
        }
    }
    // For buttons: the second click closes the menu, and the press already did.
    function toggle(menu) {
        if (justClosed !== menu) {
            menu.visible = true;
        }
        justClosed = null;
    }
}
