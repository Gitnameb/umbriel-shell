pragma Singleton
import Quickshell
import Quickshell.Io

// What each person chooses, in ~/.config/umbriel-edit/shell.json. Changes to the file apply right away.
Singleton {
    // The file has been read, or there is none.
    property bool isLoaded: false
    property alias wallpaper: values.wallpaper
    property alias autoHideBar: values.autoHideBar
    property alias keyboardLayouts: values.keyboardLayouts
    property alias keyboardLayout: values.keyboardLayout

    FileView {
        path: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/umbriel-edit/shell.json`
        // So that nothing is drawn with the default values first.
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: isLoaded = true
        onLoadFailed: isLoaded = true
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: values
            // Path of an image; empty for the plain background.
            property string wallpaper: ""
            property bool autoHideBar: false
            // Empty to leave the keyboard as it is configured.
            property list<string> keyboardLayouts: []
            // The one in use.
            property string keyboardLayout: ""
        }
    }
}
