import QtQuick

// Look and behavior of the windows, with the way to their buttons and rules.
Column {
    id: root
    signal pageRequested(string page)
    spacing: 8

    Column {
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            glyph: "window-buttons"
            title: Translations.t.windowButtons
            status: Translations.t.windowButtonsSection
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("windowButtons")
        }
        ListRow {
            width: parent.width
            first: false
            glyph: "gear"
            title: Translations.t.windowRules
            status: Translations.t.windowRulesSection
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("windowRules")
        }
    }

    ConfigSlider { width: parent.width; key: "layout.gap"; to: 40; suffix: " px"; glyph: "gap"; title: Translations.t.windowGap }
    ConfigSlider { width: parent.width; key: "appearance.corner_radius"; to: 30; suffix: " px"; glyph: "corner"; title: Translations.t.roundedCorners }
    ConfigSlider { width: parent.width; key: "appearance.border_width"; to: 8; suffix: " px"; glyph: "border"; title: Translations.t.border }
    // Of a tile that never floated: it keeps its shape.
    ConfigSlider {
        width: parent.width
        key: "layout.first_float_size"
        from: 0.3
        to: 0.8
        unit: 0.05
        glyph: "float"
        title: Translations.t.firstFloatSize
        valueText: `${Math.round(number * 100)}%`
    }
    OpacitySlider {
        width: parent.width
        opacityValue: Settings.windowOpacity
        onChosen: newOpacity => Settings.windowOpacity = newOpacity
    }
    OpacitySlider {
        width: parent.width
        title: Translations.t.unfocusedOpacity
        opacityValue: Math.min(Settings.unfocusedOpacity, Settings.windowOpacity)
        onChosen: newOpacity => Settings.unfocusedOpacity = newOpacity
    }
    Column {
        width: parent.width
        spacing: 2
        ConfigSwitch { width: parent.width; last: false; key: "appearance.shadow.enabled"; title: Translations.t.shadow }
        ConfigSwitch { width: parent.width; first: false; last: false; key: "animation.enabled"; title: Translations.t.animations }
        ConfigSwitch {
            width: parent.width
            first: false
            key: "layout.stacking.drop_zones"
            title: Translations.t.snapToEdges
            status: Translations.t.snapToEdgesStatus
        }
    }
}
