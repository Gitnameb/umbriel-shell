pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What each person chooses, in ~/.config/umbriel-edit/shell.json. Changes to the file apply right away.
Singleton {
    readonly property string ownFolder: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/umbriel-edit`
    // The login screen uses the one of whoever is going to enter.
    property string folder: ownFolder
    // The file has been read, or there is none.
    property bool isLoaded: false
    property alias wallpaper: values.wallpaper
    property alias wallpaperFolder: values.wallpaperFolder
    readonly property string wallpaperUrl: wallpaper === "" ? "" : `file://${wallpaper.split("/").map(encodeURIComponent).join("/")}`
    property alias barPosition: values.barPosition
    readonly property bool barIsOnTop: barPosition === "top"
    property alias barStyle: values.barStyle
    property alias panelBorder: values.panelBorder
    property alias autoHideBar: values.autoHideBar
    property alias shownWorkspaces: values.shownWorkspaces
    property alias showTraffic: values.showTraffic
    property alias showBatteryLevel: values.showBatteryLevel
    property alias showMusic: values.showMusic
    property alias lastVpn: values.lastVpn
    property alias lastPrivateDns: values.lastPrivateDns
    property alias pausedPrivateDns: values.pausedPrivateDns
    property alias privateDnsRestsWithVpn: values.privateDnsRestsWithVpn
    property alias showLyrics: values.showLyrics
    property alias lyricsAlignment: values.lyricsAlignment
    property alias theme: values.theme
    property alias themes: values.themes
    property alias themeInApps: values.themeInApps
    property alias appThemes: values.appThemes
    property alias transparency: values.transparency
    property alias transparencyLevel: values.transparencyLevel
    property alias textShadow: values.textShadow
    property alias blur: values.blur
    property alias blurLevel: values.blurLevel
    property alias showWindowsBehind: values.showWindowsBehind
    property alias keyboardLayouts: values.keyboardLayouts
    property alias keyboardLayout: values.keyboardLayout
    property alias umbriel: values.umbriel
    property alias titleBarOnFloating: values.titleBarOnFloating
    property alias windowOpacity: values.windowOpacity
    property alias unfocusedOpacity: values.unfocusedOpacity
    property alias windowRules: values.windowRules
    property alias opensPinnedApps: values.opensPinnedApps
    property alias mountsDisks: values.mountsDisks
    property alias tellsUpdates: values.tellsUpdates
    property alias toldUpdates: values.toldUpdates
    property alias pinnedApps: values.pinnedApps
    property alias screenKeyboardSize: values.screenKeyboardSize
    property alias screenKeyboardMakesRoom: values.screenKeyboardMakesRoom
    property alias screenKeyboardOpensOnFields: values.screenKeyboardOpensOnFields
    property alias screenKeyboardHasTools: values.screenKeyboardHasTools
    property alias screenKeyboardHelps: values.screenKeyboardHelps
    property alias screenKeyboardFloats: values.screenKeyboardFloats
    property alias screenKeyboardX: values.screenKeyboardX
    property alias screenKeyboardY: values.screenKeyboardY
    property alias virtualScreenSize: values.virtualScreenSize
    property alias virtualScreenSizes: values.virtualScreenSizes
    property alias ownModes: values.ownModes
    property alias virtualScreenForGames: values.virtualScreenForGames
    property alias virtualScreenOnLeft: values.virtualScreenOnLeft
    property alias wifiAutoOff: values.wifiAutoOff
    property alias hotspotAutoOff: values.hotspotAutoOff
    property alias bluetoothAutoOff: values.bluetoothAutoOff
    property alias bluetoothReconnect: values.bluetoothReconnect
    property alias automaticBrightness: values.automaticBrightness
    property alias bluetoothRecent: values.bluetoothRecent
    property alias hotspotBand: values.hotspotBand
    property alias airplaneMode: values.airplaneMode
    property alias airplaneSparesBluetooth: values.airplaneSparesBluetooth
    property alias airplaneReturns: values.airplaneReturns
    property alias lockAfter: values.lockAfter
    property alias screenOffAfter: values.screenOffAfter
    property alias suspendAfter: values.suspendAfter
    property alias shownCalendars: values.shownCalendars
    property alias calendarReminders: values.calendarReminders
    property alias calendarRemindedUntil: values.calendarRemindedUntil
    property alias notificationSound: values.notificationSound
    property alias notificationTone: values.notificationTone
    property alias notificationSeconds: values.notificationSeconds
    property alias keepsImportant: values.keepsImportant
    property alias quietInFullscreen: values.quietInFullscreen
    property alias groupsSites: values.groupsSites
    property alias notificationModes: values.notificationModes
    property alias alarms: values.alarms
    property alias timers: values.timers
    property alias timerRepeats: values.timerRepeats
    property alias stopwatch: values.stopwatch
    property alias cities: values.cities
    property alias weatherPlace: values.weatherPlace
    property alias weatherInFahrenheit: values.weatherInFahrenheit
    property alias nightLight: values.nightLight
    property alias nightLightWarmth: values.nightLightWarmth
    property alias nightLightSchedule: values.nightLightSchedule
    property alias nightLightStart: values.nightLightStart
    property alias nightLightEnd: values.nightLightEnd
    property alias nightLightWasNight: values.nightLightWasNight

    // Several changes in a row are written once.
    Timer { id: saveDelay; interval: 100; onTriggered: file.writeAdapter() }
    FileView {
        id: file
        path: `${folder}/shell.json`
        // So that nothing is drawn with the default values first.
        blockLoading: true
        watchChanges: true
        printErrors: false
        // Not with changes still to be written: reading would undo them for a moment.
        onFileChanged: {
            if (!saveDelay.running) {
                reload();
            }
        }
        onLoaded: isLoaded = true
        onLoadFailed: {
            isLoaded = true;
            // Not with those of the previous person.
            if (folder !== ownFolder) {
                values.wallpaper = "";
                values.theme = "dark";
                values.keyboardLayouts = [];
            }
        }
        onAdapterUpdated: {
            if (folder === ownFolder) {
                saveDelay.restart();
            }
        }
        JsonAdapter {
            id: values
            // The look of a new installation is the one of these values, the same as in the pictures of the README and in the demo of the web.
            // Path of an image; empty for the plain background.
            property string wallpaper: Quickshell.shellPath("wallpapers/sunset.png")
            // With the images to choose from; empty for the one of the wallpaper.
            property string wallpaperFolder: ""
            // "bottom" or "top".
            property string barPosition: "top"
            // "full", "floating" or "islands".
            property string barStyle: "islands"
            // "subtle", "glass" or "accent".
            property string panelBorder: "subtle"
            property bool autoHideBar: false
            // How many of the first ones are in the bar even without windows.
            property int shownWorkspaces: 3
            // How fast data comes and goes, in the bar.
            property bool showTraffic: true
            property bool showBatteryLevel: false
            // What is playing, in the bar.
            property bool showMusic: true
            // The one that the quick setting connects.
            property string lastVpn: ""
            // The one that the quick setting turns on.
            property string lastPrivateDns: "automatic"
            // The one that comes back when the VPN ends.
            property string pausedPrivateDns: ""
            property bool privateDnsRestsWithVpn: false
            property bool showLyrics: true
            // Of the tab: "center" or "left".
            property string lyricsAlignment: "center"
            // "dark", "light", "automatic", which is dark from sunset to sunrise, or the id of one of "themes".
            property string theme: "dark"
            // Those that each person makes, as Themes.qml explains.
            property var themes: []
            property bool themeInApps: true
            // What the applications had before AppTheme.qml changed it: { key: name }.
            property var appThemes: ({})
            property bool transparency: true
            // From 0 to 1.
            property real transparencyLevel: 0.25
            // Behind the text and icons, once there is little color left behind them.
            property bool textShadow: true
            // Behind what is transparent.
            property bool blur: true
            // From 0 to 1.
            property real blurLevel: 0.5
            // Through the panels, what they cover instead of only the wallpaper.
            property bool showWindowsBehind: false
            // Empty to leave the keyboard as it is configured.
            property list<string> keyboardLayouts: []
            // The one in use.
            property string keyboardLayout: ""
            // From 0 to 1, where 1 takes the whole width of the screen.
            property real screenKeyboardSize: 0.3
            // Windows shrink so that it does not cover them.
            property bool screenKeyboardMakesRoom: true
            // By itself when a text field is pressed.
            property bool screenKeyboardOpensOnFields: false
            // With a row for Escape, Tab, the modifiers and the arrows.
            property bool screenKeyboardHasTools: true
            // The period with two spaces, and the capital letter after it.
            property bool screenKeyboardHelps: true
            // Where it was dragged to, instead of at the bottom. From 0 to 1, over the space it can move in.
            property bool screenKeyboardFloats: false
            property real screenKeyboardX: 0.5
            property real screenKeyboardY: 0.5
            // Options of Umbriel by their key, over its own configuration.
            property var umbriel: ({})
            // A title bar on the windows that are not tiled, when the rest only have buttons while holding Super.
            property bool titleBarOnFloating: false
            // From 0.3 to 1. The second one is for the windows that are not focused, which are never more solid than the rest.
            property real windowOpacity: 1
            property real unfocusedOpacity: 1
            // What is chosen for each application, as WindowRules.qml explains.
            property var windowRules: []
            property bool opensPinnedApps: true
            property bool mountsDisks: true
            // Whether it looks for updates once a day, and the ones that it has told about.
            property bool tellsUpdates: true
            property var toldUpdates: []
            // As in PinnedApps.qml.
            property var pinnedApps: []
            property string virtualScreenSize: "1280x720"
            // Those typed by hand, to choose them again.
            property var virtualScreenSizes: []
            property bool virtualScreenOnLeft: false
            // Resolutions typed by hand, which the screen does not announce: { "HDMI-A-1": ["1920x864@60"] }.
            property var ownModes: ({})
            property bool virtualScreenForGames: false
            // Minutes without use after which they are turned off; 0 is never. Only the hotspot by default: the others would not
            // connect again by themselves.
            property real wifiAutoOff: 0
            property real hotspotAutoOff: 15
            property real bluetoothAutoOff: 0
            property bool bluetoothReconnect: true
            property bool automaticBrightness: false
            // Addresses of the last devices connected, the newest first.
            property var bluetoothRecent: []
            // One of the names in WifiBand.qml.
            property string hotspotBand: "bg"
            property bool airplaneMode: false
            // Whether it leaves Bluetooth on for what is connected.
            property bool airplaneSparesBluetooth: true
            // What it turned off, to turn it on again: "mobile", "wifi" and "bluetooth".
            property var airplaneReturns: []
            // Minutes without use; 0 is never.
            property real lockAfter: 10
            property real screenOffAfter: 15
            // With -1 it was not chosen, and Suspend.qml decides.
            property real suspendAfter: -1
            // Of Google Calendar: what is chosen here instead of what the web of Google shows, { id: whether it is shown }.
            property var shownCalendars: ({})
            property bool calendarReminders: true
            // In milliseconds: the reminders until then were already given.
            property real calendarRemindedUntil: 0
            // Whether the notifications have a sound. The alarms always do.
            property bool notificationSound: false
            // One of those in AlertSounds.qml.
            property string notificationTone: "message-new-instant"
            // How long a popup stays, and whether the important ones wait to be closed by hand.
            property int notificationSeconds: 6
            property bool keepsImportant: true
            property bool quietInFullscreen: false
            property bool groupsSites: false
            // { "Discord": "listed" or "blocked" }
            property var notificationModes: ({})
            // [{ id, time, days, name, sound, snooze, isOn, next, snoozed }], as Alarms.qml explains.
            property var alarms: []
            // [{ id, name, total, left, end }]
            property var timers: []
            // Its sound, until it is stopped.
            property bool timerRepeats: true
            // As in StopwatchView.qml.
            property var stopwatch: ({})
            // Those whose time is in the tab of the clock: [{ name, zone }]
            property var cities: []
            // { name, region, latitude, longitude }; without it there is no weather.
            property var weatherPlace: null
            property bool weatherInFahrenheit: false
            property bool nightLight: false
            // From 0 to 1.
            property real nightLightWarmth: 0.5
            // "manual", "sunset" or "custom", from the start to the end hour.
            property string nightLightSchedule: "manual"
            property string nightLightStart: "22:00"
            property string nightLightEnd: "07:00"
            // Whether the schedule was in its night the last time, to notice when it changes.
            property bool nightLightWasNight: false
        }
    }
}
