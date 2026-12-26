import QtQuick

// Slider for a number of the configuration of Umbriel.
QuickSlider {
    property string key: ""
    property real from: 0
    property real to: 1
    property real unit: 1
    property string suffix: ""
    readonly property real number: UmbrielSettings.value(key) ?? from

    visible: UmbrielSettings.value(key) !== undefined
    stepSize: unit / (to - from)
    value: Math.max(0, Math.min(1, (number - from) / (to - from)))
    valueText: `${number}${suffix}`
    onMoved: newValue => {
        const chosen = Number((from + Math.round(newValue * (to - from) / unit) * unit).toFixed(2));
        if (chosen !== number) {
            UmbrielSettings.set(key, chosen);
        }
    }
}
