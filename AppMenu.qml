import QtQuick
import Quickshell

// Right-click menu of an application of the launcher: what it offers, where it is installed, and to remove it.
LauncherMenu {
    id: root
    property var app: null
    readonly property int contentWidth: 240
    readonly property bool hasFileManager: DesktopEntries.applications.values.some(a => a.categories.includes("FileManager"))
    // It is in the menu for being pinned, so nothing has to be uninstalled.
    readonly property bool isOnlyPinned: PinnedApps.isOnlyPinned(app?.id)
    readonly property bool canRemove: Apps.removable.includes(app?.id)
    signal launched()

    function openAt(newApp, x, y) {
        app = newApp;
        place = Qt.point(x, y);
        // Nothing to offer.
        visible = hasFileManager || app.actions.length > 0 || canRemove || isOnlyPinned;
    }

    component Option: ShellButton {
        width: root.contentWidth
        maxWidth: root.contentWidth
        height: 30
        focusable: true
    }
    ScrollColumn {
        id: options
        width: root.contentWidth
        maxHeight: (root.screen?.height ?? 720) - 28
        Column {
            spacing: 2
            Repeater {
                model: root.app?.actions ?? []
                Option {
                    required property var modelData
                    glyph: Apps.actionGlyph(modelData.id)
                    text: modelData.name
                    onClicked: {
                        Apps.open(root.app, modelData);
                        root.launched();
                    }
                }
            }
            Option {
                visible: root.hasFileManager
                glyph: "folder"
                text: Translations.t.openLocation
                onClicked: {
                    Apps.showLocation(root.app);
                    root.launched();
                }
            }
            Option {
                visible: root.isOnlyPinned
                glyph: "pin"
                text: Translations.t.unpinApp
                onClicked: {
                    PinnedApps.unpinApp(root.app.id);
                    root.visible = false;
                }
            }
            Option {
                visible: root.canRemove
                glyph: "trash"
                text: Translations.t.uninstall
                onClicked: {
                    Apps.removalRequested(root.app);
                    root.launched();
                }
            }
        }
    }
}
