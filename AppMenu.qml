import QtQuick

// Right-click menu of an application of the launcher: what it offers and the categories it is in. Clicking outside closes it.
MouseArea {
    id: root
    property var app: null
    property point place
    readonly property int contentWidth: 240
    signal launched()
    signal categoryAdded(string id)

    function openAt(newApp, x, y) {
        app = newApp;
        place = Qt.point(x, y);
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
                    model: Categories.own
                    Option {
                        id: category
                        required property var modelData
                        readonly property bool isIn: root.app !== null && modelData.apps.includes(root.app.id)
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
                Option {
                    glyph: "plus"
                    text: Translations.t.addToNewCategory
                    onClicked: {
                        root.visible = false;
                        root.categoryAdded(Categories.add([root.app.id]));
                    }
                }
            }
        }
    }
}
