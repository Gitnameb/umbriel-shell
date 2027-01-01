import QtQuick

// Title of a page or a menu, with a way back, a button to add something, a gear for its options and a switch, as needed.
Item {
    id: root
    property string title: ""
    property bool canGoBack: false
    property bool canAdd: false
    property bool hasOptions: false
    property bool hasSwitch: false
    property alias checked: toggle.checked
    signal back()
    signal addRequested()
    signal optionsRequested()
    signal toggled()

    function focusBack() {
        backButton.forceActiveFocus();
    }

    implicitHeight: 40
    IconButton {
        id: backButton
        visible: root.canGoBack
        anchors.verticalCenter: parent.verticalCenter
        glyph: "chevron-left"
        onClicked: root.back()
    }
    Text {
        anchors {
            left: parent.left; leftMargin: root.canGoBack ? 42 : 10
            right: controls.left; rightMargin: 8
            verticalCenter: parent.verticalCenter
        }
        text: root.title
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: 16; weight: Font.DemiBold }
    }
    Row {
        id: controls
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 8
        IconButton {
            visible: root.canAdd
            glyph: "plus"
            quiet: true
            onClicked: root.addRequested()
        }
        IconButton {
            visible: root.hasOptions
            glyph: "gear"
            quiet: true
            onClicked: root.optionsRequested()
        }
        ToggleSwitch {
            id: toggle
            visible: root.hasSwitch
            anchors.verticalCenter: parent.verticalCenter
            onToggled: root.toggled()
        }
    }
}
