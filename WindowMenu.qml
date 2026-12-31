import QtQuick

// Right-click menu of a window icon in the bar, or of a pinned application without windows.
BarMenu {
    id: root
    property alias windowInfo: options.windowInfo
    property alias app: options.app
    property var pin: null
    signal chosen()

    function finish() {
        visible = false;
        chosen();
    }
    WindowOptions { id: options; visible: root.pin === null; onChosen: root.finish() }
    Column {
        visible: root.pin !== null
        spacing: 2
        component Option: ShellButton {
            width: options.contentWidth
            maxWidth: width
        }
        Option {
            glyph: "open"
            text: Translations.t.openApp
            onClicked: {
                PinnedApps.open(root.pin);
                root.finish();
            }
        }
        Repeater {
            model: root.pin ? root.app?.actions ?? [] : []
            Option {
                required property var modelData
                glyph: Apps.actionGlyph(modelData.id)
                text: modelData.name
                onClicked: {
                    Apps.open(root.app, modelData);
                    root.finish();
                }
            }
        }
        // It closes the menu by itself, and the launcher has to stay.
        Option { glyph: "gear"; text: Translations.t.pinOptions; onClicked: Menus.openSettings("pinnedApps") }
        Option {
            glyph: "pin"
            text: Translations.t.unpinApp
            onClicked: {
                const key = root.pin.key;
                root.finish();
                PinnedApps.unpin(key);
            }
        }
    }
}
