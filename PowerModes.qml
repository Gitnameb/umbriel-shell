import QtQuick
import Quickshell.Services.UPower

// The power modes, for the menus of the performance and of the battery.
Column {
    id: root
    // In the same order as Translations.t.powerProfiles.
    readonly property var modes: [PowerProfile.PowerSaver, PowerProfile.Balanced, ...(PowerProfiles.hasPerformanceProfile ? [PowerProfile.Performance] : [])]
    spacing: 2

    Caption { topPadding: 10; text: Translations.t.powerMode }
    Repeater {
        model: root.modes
        ListRow {
            required property var modelData
            required property int index
            width: root.width
            isPlain: true
            first: index === 0
            last: index === root.modes.length - 1
            glyph: ["leaf", "gauge", "bolt"][index]
            title: Translations.t.powerProfiles[index]
            active: PowerProfiles.profile === modelData
            endGlyph: active ? "check" : ""
            onClicked: PowerProfiles.profile = modelData
        }
    }
}
