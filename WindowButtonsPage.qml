import QtQuick

// When the buttons of the windows are shown.
Column {
    id: root
    // The mode of Umbriel is the one with Super, and rules add the bar to the loose windows.
    readonly property bool onFloating: mode === "mod_held" && Settings.titleBarOnFloating
    readonly property string mode: UmbrielSettings.value("appearance.title_bar.mode") ?? ""
    spacing: 8

    Column {
        width: parent.width
        spacing: 2
        component Mode: ConfigChoice { width: parent.width; key: "appearance.title_bar.mode"; onClicked: Settings.titleBarOnFloating = false }
        Mode { last: false; value: "mod_held"; active: root.mode === value && !root.onFloating; title: Translations.t.whileHoldingSuper }
        Mode { first: false; last: false; value: "on"; title: Translations.t.inTitleBar; status: Translations.t.inTitleBarStatus }
        ListRow {
            width: parent.width
            first: false
            last: false
            title: Translations.t.onlyFloating
            status: Translations.t.onlyFloatingStatus
            active: root.onFloating
            endGlyph: active ? "check" : ""
            onClicked: {
                UmbrielSettings.set("appearance.title_bar.mode", "mod_held");
                Settings.titleBarOnFloating = true;
            }
        }
        Mode { first: false; value: "off"; title: Translations.t.never }
    }
    ConfigSlider {
        visible: root.mode === "mod_held"
        width: parent.width
        key: "appearance.title_bar.mod_held_blur"
        to: 10
        glyph: "blur"
        title: Translations.t.blurWindow
        valueText: number > 0 ? number : Translations.t.off
    }
    ConfigSlider {
        visible: root.mode === "mod_held"
        width: parent.width
        key: "appearance.title_bar.mod_held_delay_ms"
        to: 600
        unit: 25
        suffix: " ms"
        glyph: "clock"
        title: Translations.t.waitBeforeShowing
    }
}
