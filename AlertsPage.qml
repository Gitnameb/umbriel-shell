import QtQuick

// Volume of the notifications and the alarms, and how the first ones sound.
Column {
    id: root
    spacing: 4
    AlertSlider { width: root.width; title: Translations.t.volume; hasSwitch: false }
    Caption { text: Translations.t.notificationSound }
    Column {
        width: root.width
        spacing: 2
        opacity: Settings.notificationSound ? 1 : 0.5
        Repeater {
            model: AlertSounds.tones
            ListRow {
                required property string modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === AlertSounds.tones.length - 1
                glyph: "bell"
                title: Translations.t.notificationTones[index]
                active: Settings.notificationTone === modelData
                endGlyph: active ? "check" : ""
                onClicked: {
                    Settings.notificationTone = modelData;
                    AlertSounds.hear();
                }
            }
        }
    }
    Hint { width: root.width; height: implicitHeight + 16; text: Translations.t.alertsAbout }
}
