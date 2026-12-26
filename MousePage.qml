import QtQuick

// Speed, wheel and focus of the mouse.
Column {
    id: root
    spacing: 8

    ConfigSlider {
        width: parent.width
        key: "input.mouse.sensitivity"
        from: -1
        unit: 0.05
        glyph: "mouse"
        title: Translations.t.pointerSpeed
        valueText: `${number > 0 ? "+" : ""}${Math.round(number * 100)}`
    }
    Column {
        width: parent.width
        spacing: 2
        ConfigSwitch {
            width: parent.width
            last: false
            key: "input.mouse.accel_profile"
            valueOn: "adaptive"
            valueOff: "flat"
            // What the mouse does when nothing is said.
            checked: value !== "flat"
            title: Translations.t.acceleration
            status: Translations.t.accelerationStatus
        }
        ConfigSwitch { width: parent.width; first: false; last: !trail.visible; key: "input.mouse.natural_scroll"; title: Translations.t.naturalScroll }
        ConfigSwitch {
            id: trail
            // Only when the configuration of Umbriel includes the effect.
            visible: UmbrielSettings.value("effects.preset.trail.kind") !== undefined
            width: parent.width
            first: false
            key: "effects.cursor"
            valueOn: "trail"
            valueOff: ""
            title: Translations.t.pointerTrail
        }
    }
    Column {
        width: parent.width
        spacing: 2
        component Focus: ConfigChoice { width: parent.width; key: "input.focus.follows_mouse" }
        Caption { text: Translations.t.focusedWindow }
        Focus { last: false; value: "off"; title: Translations.t.focusClicked }
        Focus { first: false; last: false; value: "mod"; title: Translations.t.focusWithSuper }
        Focus { first: false; value: "sloppy"; title: Translations.t.focusPointed }
    }
}
