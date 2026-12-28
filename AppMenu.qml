import QtQuick

// Right-click menu of an application of the launcher: what it offers and the categories it is in. Clicking outside closes it.
MouseArea {
    id: root
    property var app: null
    property point place
    readonly property int contentWidth: 240
    signal launched()

    function openAt(newApp, x, y) {
        app = newApp;
        place = Qt.point(x, y);
        field.text = "";
        visible = true;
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
        border { width: 1; color: Theme.panelBorder }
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
                            modelData.execute();
                            root.launched();
                        }
                    }
                }
                Caption { leftPadding: 8; text: Translations.t.categories }
                Repeater {
                    model: Categories.choices
                    Option {
                        id: category
                        required property var modelData
                        readonly property bool isIn: root.app !== null && Categories.has(modelData.id, root.app)
                        glyph: modelData.glyph
                        text: modelData.name
                        maxWidth: root.contentWidth - 24
                        textColor: isIn ? Theme.accent : Theme.text
                        onClicked: Categories.toggleApp(modelData.id, root.app)
                        Glyph {
                            visible: category.isIn
                            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            size: 16
                            name: "check"
                            color: Theme.accent
                        }
                    }
                }
                // A new one is typed here.
                Rectangle {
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
