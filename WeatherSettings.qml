import QtQuick
import Quickshell

// The weather in the settings: which place, and in which units.
Column {
    id: root
    readonly property var texts: Translations.t.weather
    spacing: 10

    PlaceSearch {
        id: search
        width: parent.width
        placeholder: Weather.isOn ? root.texts.searchAnother : root.texts.search
        onChosen: place => Settings.weatherPlace = place
        Component.onCompleted: {
            if (!Weather.isOn) {
                // Later: the header takes the focus when the page is opened with the keyboard.
                Qt.callLater(() => search.focusField());
            }
        }
    }
    Column {
        visible: Weather.isOn && search.query === ""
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
