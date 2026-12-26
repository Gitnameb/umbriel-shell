import QtQuick

// When the buttons of the windows are shown.
Column {
    id: root
    readonly property string mode: UmbrielSettings.value("appearance.title_bar.mode") ?? ""
    spacing: 8

    Column {
        width: parent.width
        spacing: 2
        component Mode: ConfigChoice { width: parent.width; key: "appearance.title_bar.mode" }
        Mode { last: false; value: "mod_held"; title: Translations.t.whileHoldingSuper }
        Mode { first: false; last: false; value: "on"; title: Translations.t.inTitleBar; status: Translations.t.inTitleBarStatus }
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
