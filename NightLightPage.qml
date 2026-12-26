import QtQuick

// Intensity and schedule of the night light.
Column {
    id: root
    spacing: 10

    QuickSlider {
        width: parent.width
        glyph: "moon"
        title: Translations.t.intensity
        value: NightLight.warmth
        onMoved: newValue => NightLight.setWarmth(newValue)
    }
    Column {
        width: parent.width
        spacing: 2
        component Option: ListRow {
            property string name: ""
            width: parent.width
            active: NightLight.schedule === name
            endGlyph: active ? "check" : ""
            onClicked: NightLight.setSchedule(name)
        }
        Option { name: "manual"; last: false; title: Translations.t.manual }
        Option {
            name: "sunset"
            first: false
            last: false
            title: Translations.t.sunsetToSunrise
            status: NightLight.sunHours.map(NightLight.text).join(" – ")
        }
        Option { name: "custom"; first: false; title: Translations.t.customHours }
    }
    Column {
        visible: NightLight.schedule === "custom"
        width: parent.width
        spacing: 2
        component Hour: EditRow {
            width: parent.width
            maximumLength: 5
            pattern: /^([01]?\d|2[0-3]):[0-5]\d$/
        }
        Hour {
            last: false
            label: Translations.t.startHour
            value: Settings.nightLightStart
            onEdited: text => NightLight.setHours(text, Settings.nightLightEnd)
        }
        Hour {
            first: false
            label: Translations.t.endHour
            value: Settings.nightLightEnd
            onEdited: text => NightLight.setHours(Settings.nightLightStart, text)
        }
    }
    Hint {
        visible: NightLight.failed
        width: parent.width
        text: Translations.t.nightLightFailed
        color: Theme.warning
    }
}
