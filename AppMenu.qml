import QtQuick
import Quickshell

// Right-click menu of an application of the launcher: what it offers and the categories it is in. Clicking outside closes it.
MouseArea {
    id: root
    property var app: null
    property point place
    readonly property int contentWidth: 240
    readonly property bool hasFileManager: DesktopEntries.applications.values.some(a => a.categories.includes("FileManager"))
    // Name of the category under the pointer.
    property string pointed: ""
    signal launched()

    function openAt(newApp, x, y) {
        app = newApp;
        place = Qt.point(x, y);
        field.text = "";
        newCategory.visible = false;
        pointed = "";
        visible = true;
    }

    function point(name, isPointed) {
        if (isPointed) {
            pointed = name;
        } else if (pointed === name) {
            pointed = "";
        }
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
    // Eight in a row.
    component CategoryButton: IconButton {
        implicitWidth: root.contentWidth / 8
        implicitHeight: implicitWidth
        radius: width / 2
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
                    glyph: "pin"
                    text: PinnedApps.place(root.app) < 0 ? Translations.t.pinApp : Translations.t.unpinApp
                    onClicked: {
                        PinnedApps.toggle(root.app);
                        root.visible = false;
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
                // Only icons, to take little space: the title says the name of the one pointed at.
                Caption { leftPadding: 8; text: root.pointed || Translations.t.categories }
                Flow {
                    width: root.contentWidth
                    Repeater {
                        model: Categories.choices
                        CategoryButton {
                            required property var modelData
                            readonly property bool isIn: root.app !== null && Categories.has(modelData.id, root.app)
                            glyph: modelData.glyph
                            tint: isIn ? Theme.accent : Theme.mutedText
                            color: isIn ? Qt.alpha(Theme.accent, hovered ? 0.3 : 0.18) : hovered ? Theme.highlight : "transparent"
                            onHoveredChanged: root.point(modelData.name, hovered)
                            onClicked: Categories.toggleApp(modelData.id, root.app)
                        }
                    }
                    CategoryButton {
                        readonly property string name: Translations.t.newCategory
                        glyph: "plus"
                        quiet: true
                        onHoveredChanged: root.point(name, hovered)
                        onClicked: {
                            newCategory.visible = !newCategory.visible;
                            if (newCategory.visible) {
                                field.forceActiveFocus();
                            }
                        }
                    }
                }
                // A new one is typed here.
                Rectangle {
                    id: newCategory
                    visible: false
                    width: root.contentWidth
                    height: 32
                    radius: Theme.radius
                    color: field.activeFocus || newMouse.containsMouse ? Theme.highlight : "transparent"
                    border { width: field.activeFocus ? 2 : 0; color: Theme.accent }
                    MouseArea {
                        id: newMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.IBeamCursor
                        onClicked: field.forceActiveFocus()
                    }
                    Glyph { x: 8; anchors.verticalCenter: parent.verticalCenter; name: "plus"; color: Theme.text }
                    TextInput {
                        id: field
                        anchors { left: parent.left; leftMargin: 33; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        clip: true
                        selectByMouse: true
                        maximumLength: 24
                        color: Theme.text
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                        onAccepted: {
                            const name = text.trim();
                            if (name !== "") {
                                Categories.add([root.app.id], name);
                                text = "";
                                newCategory.visible = false;
                            }
                        }
                        Keys.onEscapePressed: root.visible = false
                        Text {
                            visible: field.text === ""
                            text: Translations.t.addToNewCategory
                            color: field.activeFocus ? Theme.mutedText : Theme.text
                            font: field.font
                        }
                    }
                }
            }
        }
    }
}
