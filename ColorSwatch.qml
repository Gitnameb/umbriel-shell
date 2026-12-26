import QtQuick

// Round color to choose from. The chosen one has a ring around.
Item {
    id: root
    property color swatch
    property bool chosen: false
    signal clicked()

    implicitWidth: 32
    implicitHeight: 32
    activeFocusOnTab: true
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked())

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border { width: 2; color: root.chosen ? root.swatch : root.activeFocus ? Theme.text : "transparent" }
    }
    Rectangle {
        anchors.centerIn: parent
        width: root.chosen ? 22 : mouse.containsMouse ? 28 : 26
        height: width
        radius: width / 2
        color: root.swatch
        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
