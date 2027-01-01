import QtQuick
import Quickshell

// Every application, with a search, to choose what it is allowed to do. Those that only send notifications are here too.
Item {
    id: root
    // The one that was open, to come back to where it is.
    property string lastKey: ""
    readonly property var all: {
        const apps = DesktopEntries.applications.values.filter(app => !app.noDisplay && !app.id.startsWith("umbriel-")).map(app => ({ key: app.id, app, name: app.name }));
        return [...apps, ...Notifications.strangers.map(key => ({ key, app: null, name: key }))].sort((a, b) => a.name.localeCompare(b.name));
    }
    readonly property var results: all.filter(a => a.name.toLowerCase().includes(searchField.text.toLowerCase()))
    signal chosen(string key)
    // The header takes the focus when the page is opened with the keyboard.
    Component.onCompleted: {
        Autostart.read();
        Qt.callLater(() => {
            searchField.forceActiveFocus();
            list.positionViewAtIndex(results.findIndex(r => r.key === lastKey), ListView.Center);
        });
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
                    root.chosen(root.results[0].key);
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
        model: ScriptModel { values: root.results; objectProp: "key" }
        delegate: ListRow {
            required property var modelData
            required property int index
            width: list.width
            first: index === 0
            last: index === root.results.length - 1
            icon: modelData.app ? Icons.ofApp(modelData.app.icon) : ""
            glyph: modelData.app ? "" : "bell"
            title: modelData.name
            // Only what is not as usual.
            status: [
                Notifications.modeOf(modelData.key) !== "" ? `${Translations.t.notifications}: ${Notifications.modeName(modelData.key).toLowerCase()}` : "",
                Autostart.find(modelData.key)?.on ? Translations.t.apps.autostart : ""
            ].filter(text => text).join(" · ")
            endGlyph: "chevron-right"
            onClicked: root.chosen(modelData.key)
            onActiveFocusChanged: {
                if (activeFocus) {
                    list.positionViewAtIndex(index, ListView.Contain);
                }
            }
        }
    }
}
