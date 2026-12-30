import QtQuick

// All the timers, in the tab of the clock. The one chosen is in the ring of TimerView.qml.
Column {
    id: root
    required property TimerView view
    readonly property var texts: Translations.t.clock
    spacing: 10
    Column {
        visible: Settings.timers.length > 0
        width: parent.width
        spacing: 2
        Repeater {
            model: Settings.timers
            FormBox {
                required property var modelData
                required property int index
                first: index === 0
                last: index === Settings.timers.length - 1
                glyph: modelData.end === 0 ? "pause" : "clock"
                title: [modelData.name?.trim(), Alarms.length(modelData.total)].filter(part => part).join(" · ")
                value: root.view.digits(root.view.remaining(modelData))
                isChosen: !root.view.isNew && modelData.id === root.view.timer.id
                isPressable: true
                onClicked: root.view.show(modelData.id)
            }
        }
    }
    Hint { visible: Settings.timers.length === 0; width: parent.width; text: root.texts.noTimers }
    FormBox {
        first: true
        last: true
        title: root.texts.repeatSound
        hasSwitch: true
        checked: Settings.timerRepeats
        onClicked: Settings.timerRepeats = !checked
    }
}
