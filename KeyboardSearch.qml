import QtQuick
import Quickshell

// Every keyboard layout, with a search.
Item {
    id: root
    readonly property var results: Keyboard.search(searchField.text)
    signal chosen()

    // It may also be created already visible.
    onVisibleChanged: prepare()
    Component.onCompleted: prepare()
    function prepare() {
        if (visible) {
            searchField.text = "";
            list.positionViewAtBeginning();
            // Later: the header takes the focus when the page is opened with the keyboard.
            Qt.callLater(() => searchField.forceActiveFocus());
        }
    }

    Rectangle {
        id: box
        width: parent.width
        height: 40
        radius: 14
        color: Theme.surface
        border { width: searchField.activeFocus ? 2 : 0; color: Theme.accent }
        TextInput {
            id: searchField
            anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
            verticalAlignment: TextInput.AlignVCenter
            activeFocusOnTab: true
            clip: true
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            onTextChanged: list.positionViewAtBeginning()
            onAccepted: {
                if (root.results.length > 0) {
                    root.choose(root.results[0].id);
                }
            }
            Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus()
            Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
            Text {
                visible: searchField.text === ""
                anchors.verticalCenter: parent.verticalCenter
                text: Translations.t.searchLayouts
                color: Theme.mutedText
                font: searchField.font
            }
        }
    }
    function choose(id) {
        Keyboard.use(id);
        chosen();
    }
    ListView {
        id: list
        anchors { top: box.bottom; topMargin: 10; bottom: parent.bottom; left: parent.left; right: parent.right }
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        SmoothWheel { list: list }
        model: ScriptModel { values: root.results; objectProp: "id" }
        delegate: ListRow {
            required property var modelData
            required property int index
            width: list.width
            first: index === 0
            last: index === root.results.length - 1
            title: modelData.name
            endGlyph: Keyboard.chosen.includes(modelData.id) ? "check" : ""
            onClicked: root.choose(modelData.id)
            onActiveFocusChanged: {
                if (activeFocus) {
                    list.positionViewAtIndex(index, ListView.Contain);
                }
            }
        }
    }
}
