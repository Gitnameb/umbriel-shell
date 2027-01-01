import QtQuick
import Quickshell

// How long the popups stay, and the sound they make.
Column {
    id: root
    spacing: 8
    QuickSlider {
        readonly property int shortest: 2
        readonly property int longest: 30
        width: root.width
        glyph: "clock"
        title: Translations.t.popupTime
        stepSize: 1 / (longest - shortest)
        value: (Settings.notificationSeconds - shortest) / (longest - shortest)
        valueText: `${Settings.notificationSeconds} s`
        onMoved: newValue => Settings.notificationSeconds = Math.round(shortest + newValue * (longest - shortest))
    }
    ListRow {
        width: root.width
        title: Translations.t.keepImportant
        status: Settings.keepsImportant ? Translations.t.keepImportantAbout : Translations.t.importantLeave.arg(Math.max(15, Settings.notificationSeconds))
        hasSwitch: true
        checked: Settings.keepsImportant
        onClicked: Settings.keepsImportant = !checked
    }
    ListRow {
        width: root.width
        title: Translations.t.quietInFullscreen
        status: Translations.t.quietInFullscreenAbout
        hasSwitch: true
        checked: Settings.quietInFullscreen
        onClicked: Settings.quietInFullscreen = !checked
    }
    ListRow {
        width: root.width
        title: Translations.t.groupSites
        status: Translations.t.groupSitesAbout
        hasSwitch: true
        checked: Settings.groupsSites
        onClicked: Settings.groupsSites = !checked
    }
    AlertSlider { width: root.width; hasDetails: false }
    // The blocked ones are nowhere else.
    Column {
        visible: apps.count > 0
        width: root.width
        spacing: 2
        Caption { text: Translations.t.applications }
        Repeater {
            id: apps
            model: ScriptModel { values: Object.keys(Settings.notificationModes).sort((a, b) => a.localeCompare(b)) }
            ChoiceRow {
                required property string modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === apps.count - 1
                title: Apps.ofWindow(modelData)?.name ?? modelData
                options: Notifications.modes
                value: Notifications.modeOf(modelData)
                onChosen: value => Notifications.setMode(modelData, value)
            }
        }
    }
}
