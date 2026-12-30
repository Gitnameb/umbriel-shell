import QtQuick

// The laps of the stopwatch, the newest first.
Column {
    id: root
    required property StopwatchView view
    spacing: 2
    Repeater {
        id: list
        model: root.view.watch.laps.map((count, i, all) => ({ number: i + 1, count: count, own: count - (all[i - 1] ?? 0) })).reverse()
        FormBox {
            id: entry
            required property var modelData
            required property int index
            first: index === 0
            last: index === list.count - 1
            title: root.view.texts.lapNumber.arg(modelData.number)
            value: root.view.whole(modelData.count) + root.view.rest(modelData.count)
            Text { anchors.centerIn: parent; text: root.view.whole(entry.modelData.own) + root.view.rest(entry.modelData.own); color: Theme.text; font { family: Theme.fontFamily; pixelSize: Theme.fontSize } }
        }
    }
    Hint { visible: list.count === 0; width: parent.width; text: root.view.texts.noLaps }
}
