import QtQuick

// Keyboard layouts and repetition of the keys.
Column {
    id: root
    signal layoutsRequested()
    spacing: 8

    Caption { text: Translations.t.layouts }
    KeyboardList { width: parent.width }
    ListRow {
        width: parent.width
        glyph: "plus"
        title: Translations.t.addLayout
        onClicked: root.layoutsRequested()
    }
    Caption { text: Translations.t.writing }
    ListRow {
        width: parent.width
        implicitHeight: 58
        title: Translations.t.correctsWriting
        status: Writing.languages.length === 0 ? Translations.t.noDictionary : Writing.isNeeded && Translations.t.writingStatus[Writing.status] || Translations.t.correctsWritingAbout
        hasSwitch: true
        checked: Settings.correctsWriting
        onClicked: Settings.correctsWriting = !checked
    }
    ScreenKeyboardOptions { width: parent.width }
    Caption { text: Translations.t.holdingKey }
    ConfigSlider {
        width: parent.width
        key: "input.keyboard.repeat_delay"
        from: 150
        to: 1000
        unit: 25
        suffix: " ms"
        glyph: "clock"
        title: Translations.t.repeatDelay
    }
    ConfigSlider {
        width: parent.width
        key: "input.keyboard.repeat_rate"
        from: 5
        to: 80
        glyph: "keyboard"
        title: Translations.t.repeatRate
        valueText: Translations.t.perSecond.arg(number)
    }
    ConfigSwitch { width: parent.width; key: "input.keyboard.numlock_toggle"; title: Translations.t.numLock }
}
