pragma Singleton
import QtQuick
import Quickshell

// Tracks the open menu. Umbriel closes a menu on a click in another application, but not on a click in the wallpaper or
// the bar, which belong to the shell itself: those call close().
Singleton {
    property var open: null
    property var justClosed: null
    // A menu asks the launcher for the page with all the options.
    signal pageRequested(string page)
    // Or for one of the settings.
    signal settingsRequested(string page)
    // Or for what an application is allowed to do.
    signal appRequested(string key)
    // Or for a VPN.
    signal vpnRequested(string uuid)
    // Or for the rules of a window.
    signal rulesRequested(var windowInfo)

    function openPage(page) {
        close();
        pageRequested(page);
    }
    function openSettings(page) {
        close();
        settingsRequested(page);
    }
    function openApp(key) {
        close();
        appRequested(key);
    }
    function openVpn(uuid) {
        close();
        vpnRequested(uuid);
    }
    function openRules(windowInfo) {
        close();
        rulesRequested(windowInfo);
    }
    function close() {
        justClosed = open;
        if (open) {
            open.visible = false;
        }
    }
    // For buttons with several icons: the second click on the same one closes the menu, and another one changes what it shows.
    function togglePart(menu, wasShown) {
        if (justClosed !== menu) {
            menu.visible = true;
        } else if (!wasShown) {
            reopening.menu = menu;
            reopening.restart();
        }
        justClosed = null;
    }
    // A menu that opens at the very moment it closes loses its blur.
    Timer {
        id: reopening
        property var menu: null
        interval: 50
        onTriggered: menu.visible = true
    }
    // For buttons: the second click closes the menu, and the press already did.
    function toggle(menu) {
        if (justClosed !== menu) {
            menu.visible = true;
        }
        justClosed = null;
    }
}
