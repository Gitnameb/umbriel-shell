import QtQuick

// Field to look for a city, with what is found under it. It asks Open-Meteo, only when it is written in.
Column {
    id: root
    readonly property var texts: Translations.t.weather
    property string placeholder: texts.search
    readonly property alias query: searchField.query
    property var results: []
    // "searching", "none" or "offline"; empty with results, or without a search.
    property string outcome: ""
    property int search: 0
    // { name, region, latitude, longitude, zone }
    signal chosen(var place)

    function focusField() {
        searchField.forceActiveFocus();
    }
    function choose(place) {
        searchField.text = "";
        chosen(place);
    }
    spacing: 10

    Rectangle {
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
            maximumLength: 60
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            readonly property string query: text.trim()
            onQueryChanged: {
                // The answers of what was written before are no longer wanted.
                root.search++;
                root.results = [];
                root.outcome = query.length > 1 ? "searching" : "";
                pause.restart();
            }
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
                text: root.placeholder
                color: Theme.mutedText
                font: searchField.font
            }
        }
    }
    // Not at each letter.
    Timer {
        id: pause
        interval: 500
        onTriggered: {
            if (searchField.query.length < 2) {
                return;
            }
            const own = root.search;
            // The page may be closed by then.
            Weather.search(searchField.query, places => {
                if (root && own === root.search) {
                    root.results = places ?? [];
                    root.outcome = !places ? "offline" : places.length === 0 ? "none" : "";
                }
            });
        }
    }
    Column {
        visible: root.results.length > 0
        width: parent.width
        spacing: 2
        Repeater {
            model: root.results
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === root.results.length - 1
                title: modelData.name
                status: modelData.region
                onClicked: root.choose(modelData)
            }
        }
    }
    Hint {
        visible: root.outcome !== ""
        width: parent.width
        text: root.outcome === "searching" ? root.texts.searching : root.outcome === "none" ? root.texts.notFound : root.texts.offline
    }
}
