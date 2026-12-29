import QtQuick
import Quickshell

// The weather in the settings: which place, and in which units.
Column {
    id: root
    readonly property var texts: Translations.t.weather
    property var results: []
    // "searching", "none" or "offline"; empty with results, or without a search.
    property string outcome: ""
    property int search: 0
    spacing: 10

    function choose(place) {
        Settings.weatherPlace = place;
        searchField.text = "";
    }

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
            Component.onCompleted: {
                if (!Weather.isOn) {
                    // Later: the header takes the focus when the page is opened with the keyboard.
                    Qt.callLater(() => searchField.forceActiveFocus());
                }
            }
            Text {
                visible: searchField.text === ""
                anchors.verticalCenter: parent.verticalCenter
                text: Weather.isOn ? root.texts.searchAnother : root.texts.search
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
    Column {
        visible: Weather.isOn && searchField.query === ""
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            isPlain: true
            enabled: false
            glyph: Weather.now?.glyph ?? "weather-partly"
            title: Weather.place?.name ?? ""
            status: Weather.place?.region ?? ""
            endText: Weather.now ? Weather.degrees(Weather.now.temperature) : ""
        }
        ListRow {
            width: parent.width
            first: false
            last: false
            glyph: "temperature"
            title: root.texts.fahrenheit
            hasSwitch: true
            checked: Settings.weatherInFahrenheit
            onClicked: Settings.weatherInFahrenheit = !Settings.weatherInFahrenheit
        }
        ListRow {
            width: parent.width
            first: false
            last: false
            glyph: "weather-rain"
            title: root.texts.demo
            status: root.texts.demoAbout
            hasSwitch: true
            checked: Weather.isDemo
            onClicked: Weather.isDemo = !Weather.isDemo
        }
        ListRow {
            width: parent.width
            first: false
            glyph: "close"
            title: root.texts.turnOff
            status: root.texts.turnOffAbout
            onClicked: Settings.weatherPlace = null
        }
    }
    Hint { width: parent.width; height: implicitHeight + 16; text: root.texts.privacy }
}
