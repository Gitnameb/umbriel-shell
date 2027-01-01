import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Choice of the wallpaper, among those that come with the shell and the images of a folder.
Column {
    id: root
    // The dialog to choose a folder is a window, which would be under the launcher.
    signal leaving()
    signal returning()

    readonly property string ownFolder: Quickshell.shellPath("wallpapers")
    readonly property string folder: Settings.wallpaperFolder || (Settings.wallpaper.startsWith(`${ownFolder}/`) ? "" : Settings.wallpaper.replace(/\/[^/]*$/, ""))
        || picturesFolder.path
    spacing: 8

    function url(path) {
        return `file://${path.split("/").map(encodeURIComponent).join("/")}`;
    }

    Process {
        id: picturesFolder
        property string path: ""
        running: true
        command: ["xdg-user-dir", "PICTURES"]
        stdout: StdioCollector { onStreamFinished: picturesFolder.path = text.trim() }
    }
    Process {
        id: chooser
        command: ["python3", Quickshell.shellPath("choose-folder.py"), Translations.t.chooseFolder, root.folder]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "") {
                    Settings.wallpaperFolder = text.trim();
                }
            }
        }
        onExited: root.returning()
    }
    component Images: FolderListModel {
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
        caseSensitive: false
        showDirs: false
        sortField: FolderListModel.Name
    }
    Images { id: ownImages; folder: root.url(root.ownFolder) }
    Images { id: images; folder: root.folder === "" ? "" : root.url(root.folder) }

    ListRow {
        width: parent.width
        glyph: "folder"
        title: Translations.t.folder
        status: root.folder.replace(Quickshell.env("HOME"), "~")
        endGlyph: "chevron-right"
        onClicked: {
            chooser.running = true;
            root.leaving();
        }
    }
    Grid {
        id: grid
        columns: 3
        spacing: 8
        readonly property int cell: Math.floor((root.width - 2 * spacing) / 3)
        component Choice: Thumbnail {
            required property string filePath
            width: grid.cell
            source: root.url(filePath)
            chosen: Settings.wallpaper === filePath
            onClicked: Settings.wallpaper = filePath
        }
        Repeater { model: root.visible ? ownImages : null; Choice {} }
        Repeater { model: root.visible && root.folder !== root.ownFolder ? images : null; Choice {} }
    }
    Text {
        visible: images.status === FolderListModel.Ready && images.count === 0
        width: parent.width
        topPadding: 24
        horizontalAlignment: Text.AlignHCenter
        text: Translations.t.noImages
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
}
