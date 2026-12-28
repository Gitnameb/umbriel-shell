import QtQuick

// Button of the login screen that opens a list to choose from. With only one there is nothing to open.
Item {
    id: root
    // [{ id, name }]
    property var options: []
    property string chosen: ""
    property string glyph: ""
    property alias fontSize: button.fontSize
    // The list goes over the middle of the button instead of from its left side.
    property bool isCentered: false
    property bool isOpen: false
    readonly property bool hasChoice: options.length > 1
    signal picked(string id)

    implicitWidth: button.width
    implicitHeight: button.height
    ShellButton {
        id: button
        padding: 12
        implicitHeight: 34
        radius: 17
        maxWidth: 280
        enabled: root.hasChoice
        active: root.isOpen
        glyph: root.glyph
        text: root.options.find(o => o.id === root.chosen)?.name ?? root.chosen
        onClicked: root.isOpen = !root.isOpen
    }
    Glyph {
        visible: root.hasChoice && root.isCentered
        anchors { left: button.right; leftMargin: -6; verticalCenter: parent.verticalCenter }
        name: root.isOpen ? "chevron-up" : "chevron-down"
        color: Theme.text
    }
    Rectangle {
        visible: opacity > 0
        opacity: root.isOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
        anchors { bottom: button.top; bottomMargin: 6 }
        x: root.isCentered ? Math.round((button.width - width) / 2) : 0
        width: 240
        height: list.height + 12
        radius: 14
        color: Theme.background
        ListView {
            id: list
            x: 6
            y: 6
            width: parent.width - 12
            height: Math.min(contentHeight, 5.5 * 38)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            SmoothWheel { list: list }
            spacing: 2
            model: root.options
            delegate: ShellButton {
                id: option
                required property var modelData
                width: list.width
                implicitHeight: 36
                maxWidth: list.width - 30
                padding: 12
                text: modelData.name
                onClicked: {
                    root.isOpen = false;
                    root.picked(modelData.id);
                }
                Glyph {
                    visible: option.modelData.id === root.chosen
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    name: "check"
                    color: Theme.accent
                }
            }
        }
    }
}
