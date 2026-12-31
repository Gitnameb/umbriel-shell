import QtQuick
import Quickshell

// The applications that can open when the session starts, with a search.
Item {
    id: root
    readonly property var results: {
        const text = searchField.text.toLowerCase();
        // Those in a terminal, or that are there already, are left out.
        return DesktopEntries.applications.values
            .filter(app => !app.noDisplay && !app.runInTerminal && !Autostart.find(app.id) && app.name.toLowerCase().includes(text) && !app.id.startsWith("umbriel-"))
            .sort((a, b) => a.name.localeCompare(b.name));
    }
    signal chosen()
    // The header takes the focus when the page is opened with the keyboard.
    Component.onCompleted: Qt.callLater(() => searchField.forceActiveFocus())

    function choose(app) {
        Autostart.run(["add", app.id]);
        chosen();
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
                    root.choose(root.results[0]);
                }
            }
            Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus()
            Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
            Text {
                visible: searchField.text === ""
                anchors.verticalCenter: parent.verticalCenter
                text: Translations.t.search
                color: Theme.mutedText
                font: searchField.font
            }
        }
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
            icon: Icons.ofApp(modelData.icon)
            title: modelData.name
            onClicked: root.choose(modelData)
            onActiveFocusChanged: {
                if (activeFocus) {
                    list.positionViewAtIndex(index, ListView.Contain);
                }
            }
        }
    }
}
