import QtQuick
import Quickshell.Services.UPower

// Battery of the computer, only in those that have one. Its color only changes when it runs low.
ShellButton {
    id: root
    visible: Battery.available
    implicitWidth: content.implicitWidth + 2 * padding
    active: menu.visible
    buttons: Battery.preview ? Qt.LeftButton | Qt.MiddleButton : Qt.LeftButton
    onClicked: event => {
        if (event.button === Qt.MiddleButton) {
            Battery.simulate(Battery.level, !Battery.isPlugged);
        } else {
            Menus.toggle(menu);
        }
    }
    scrollable: Battery.preview !== null
    onScrolled: steps => Battery.simulate(Battery.level + steps * 0.05, Battery.isPlugged)

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 7
        BatteryIcon { anchors.verticalCenter: parent.verticalCenter }
        Text {
            visible: Settings.showBatteryLevel
            anchors.verticalCenter: parent.verticalCenter
            text: Battery.levelText
            color: Battery.color
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
    }
    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: [`${Translations.t.battery}: ${Battery.levelText}`, Battery.timeLeft > 0 ? (Battery.isCharging ? Translations.t.fullIn : Translations.t.lastsFor).arg(Translations.duration(Battery.timeLeft)) : Battery.status].join(" · ")
    }
    BarMenu {
        id: menu
        anchorItem: root
        PageHeader { width: 280; title: Translations.t.battery }
        StatRow {
            width: 280
            last: false
            label: Battery.status
            value: Battery.levelText
            valueColor: Battery.color
            fraction: Battery.level
        }
        StatRow {
            visible: Battery.timeLeft > 0
            width: 280
            first: false
            last: false
            label: Battery.isCharging ? Translations.t.timeToFull : Translations.t.timeLeft
            value: Translations.duration(Battery.timeLeft)
        }
        StatRow {
            visible: Battery.power > 0
            width: 280
            first: false
            last: false
            label: Battery.isCharging ? Translations.t.chargePower : Translations.t.powerUse
            value: `${Battery.power.toFixed(1)} W`
        }
        StatRow {
            width: 280
            first: false
            label: Translations.t.batteryHealth
            value: Battery.health > 0 ? `${Math.round(Battery.health)}%` : Translations.t.unknown
        }
        Caption { topPadding: 10; text: Translations.t.powerMode }
        Repeater {
            // In the same order as Translations.t.powerProfiles.
            model: [PowerProfile.PowerSaver, PowerProfile.Balanced, ...(PowerProfiles.hasPerformanceProfile ? [PowerProfile.Performance] : [])]
            ListRow {
                required property var modelData
                required property int index
                width: 280
                isPlain: true
                glyph: ["leaf", "gauge", "bolt"][index]
                first: index === 0
                last: index === (PowerProfiles.hasPerformanceProfile ? 2 : 1)
                title: Translations.t.powerProfiles[index]
                active: PowerProfiles.profile === modelData
                endGlyph: active ? "check" : ""
                onClicked: PowerProfiles.profile = modelData
            }
        }
    }
}
