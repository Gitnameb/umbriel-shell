import QtQuick
import Quickshell.Io

// The time zone of the hours of an event, in the form.
Item {
    id: root
    required property var form
    // One for each place, without the old names.
    readonly property var zones: file.text().split("\n").filter(line => line && line[0] !== "#").map(line => line.split("\t")[2]).sort()
    readonly property var found: {
        const plain = text => text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().replace(/[_/]/g, " ");
        const query = plain(search.text.trim());
        return ["", ...zones].filter(z => query === "" || plain(z || form.words.ownZone).includes(query));
    }
    function choose(zone) {
        form.set({ zone: zone });
        form.goBack();
    }
    FileView {
        id: file
        path: "/usr/share/zoneinfo/zone.tab"
        blockLoading: true
    }
    FormBox {
        id: box
        first: true
        last: true
        glyph: "globe"
        border { width: search.activeFocus ? 2 : 0; color: Theme.accent }
        TextInput {
            id: search
            anchors { left: parent.left; leftMargin: 44; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            focus: true
            Component.onCompleted: forceActiveFocus()
            clip: true
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            onAccepted: {
                if (text !== "" && root.found.length > 0) {
                    root.choose(root.found[0]);
                }
            }
            Text { visible: search.text === ""; text: root.form.words.searchCity; color: Theme.mutedText; font: search.font }
        }
    }
    Hint { visible: list.count === 0; anchors { fill: parent; topMargin: 48; bottomMargin: parent.height - 100 } text: Translations.t.weather.notFound }
    ListView {
        id: list
        anchors { fill: parent; topMargin: 48 }
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        SmoothWheel { list: list }
        model: root.found
        delegate: FormBox {
            required property string modelData
            required property int index
            readonly property var parts: modelData.split("/")
            width: ListView.view.width
            first: index === 0
            last: index === list.count - 1
            hasMark: true
            checked: root.form.draft.zone === modelData
            title: modelData ? parts[parts.length - 1].replace(/_/g, " ") : root.form.words.ownZone
            value: modelData ? parts.slice(0, -1).join(", ").replace(/_/g, " ") : ""
            onClicked: root.choose(modelData)
        }
    }
}
