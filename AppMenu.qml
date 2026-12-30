import QtQuick
import Quickshell

// Right-click menu of an application of the launcher: what it offers and where it is installed. Clicking outside closes it.
MouseArea {
    id: root
    property var app: null
    property point place
    readonly property int contentWidth: 240
    readonly property bool hasFileManager: DesktopEntries.applications.values.some(a => a.categories.includes("FileManager"))
    signal launched()

    function openAt(newApp, x, y) {
        app = newApp;
        place = Qt.point(x, y);
        // Nothing to offer.
        visible = hasFileManager || app.actions.length > 0;
    }

    visible: false
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: true
    onClicked: visible = false
    onWheel: event => event.accepted = true

    component Option: ShellButton {
        width: root.contentWidth
        maxWidth: root.contentWidth
        height: 30
    }
    Rectangle {
        x: Math.max(8, Math.min(root.width - width - 8, root.place.x))
        y: Math.max(8, Math.min(root.height - height - 8, root.place.y))
        width: root.contentWidth + 12
        height: options.height + 12
        radius: Theme.radius
        color: Theme.solidSurface
        border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
        PanelBorder { z: 1; radius: parent.radius }
        MouseArea { anchors.fill: parent }
        ScrollColumn {
            id: options
            x: 6
            y: 6
            width: root.contentWidth
            maxHeight: root.height - 28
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
            }
        }
    }
}
