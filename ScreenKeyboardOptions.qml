import QtQuick

// Options of the on-screen keyboard.
Column {
    spacing: 8
    Caption { text: Translations.t.screenKeyboard }
    QuickSlider {
        width: parent.width
        glyph: "keyboard"
        title: Translations.t.size
        value: Settings.screenKeyboardSize
        onMoved: newValue => Settings.screenKeyboardSize = newValue
    }
    ListRow {
        width: parent.width
        implicitHeight: 58
        title: Translations.t.openOnFields
        status: Translations.t.openOnFieldsAbout
        hasSwitch: true
        checked: Settings.screenKeyboardOpensOnFields
        onClicked: Settings.screenKeyboardOpensOnFields = !checked
    }
    ListRow {
        width: parent.width
        implicitHeight: 58
        title: Translations.t.suggestsWords
        status: Translations.t.suggestsWordsAbout
        hasSwitch: true
        checked: Settings.suggestsWords
        onClicked: Settings.suggestsWords = !checked
    }
    ListRow {
        width: parent.width
        implicitHeight: 58
        title: Translations.t.writingHelps
        status: Translations.t.writingHelpsAbout
        hasSwitch: true
        checked: Settings.screenKeyboardHelps
        onClicked: Settings.screenKeyboardHelps = !checked
    }
    ListRow {
        width: parent.width
        implicitHeight: 58
        title: Translations.t.makeRoom
        status: Translations.t.makeRoomAbout
        hasSwitch: true
        checked: Settings.screenKeyboardMakesRoom
        onClicked: Settings.screenKeyboardMakesRoom = !checked
    }
}
