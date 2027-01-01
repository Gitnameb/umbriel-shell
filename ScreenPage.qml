import QtQuick
import Quickshell

// Where the screens are, and the scale, resolution, refresh rate and rotation of the chosen one.
Column {
    id: root
    signal pageRequested(string page)
    // Its size is in its own page.
    readonly property bool isVirtual: Screens.current !== null && Screens.isVirtual(Screens.current)
    spacing: 8

    ScreenMap { visible: Screens.all.length > 1; width: parent.width }
    Hint { visible: Screens.all.length > 1; width: parent.width; height: implicitHeight; text: Translations.t.dragScreens }
    Column {
        visible: Screens.off.length > 0
        width: parent.width
        spacing: 2
        Repeater {
            model: ScriptModel { values: Screens.off; objectProp: "name" }
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === Screens.off.length - 1
                glyph: "computer"
                title: Screens.nameOf(modelData)
                status: Translations.t.off
                hasSwitch: true
                onClicked: Screens.turnOn(modelData)
            }
        }
    }
    ListRow {
        visible: Screens.known.length > 1 && Screens.current !== null
        width: parent.width
        glyph: "computer"
        title: Screens.current ? Screens.nameOf(Screens.current) : ""
        status: Screens.current?.name ?? ""
        // Never the last one; and the virtual one has its own page.
        hasSwitch: Screens.realCount > 1 && !root.isVirtual
        checked: true
        onClicked: {
            if (hasSwitch) {
                Screens.turnOff(Screens.current);
            }
        }
    }
    Column {
        visible: Screens.mode !== null && !root.isVirtual
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            title: Translations.t.resolution
            status: Screens.mode ? Screens.sizeText(Screens.mode) : ""
            endText: Screens.mode ? Screens.ratioText(Screens.mode) : ""
            endTextColor: Theme.mutedText
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("resolution")
        }
        ListRow {
            width: parent.width
            first: false
            last: false
            title: Translations.t.refreshRate
            status: Screens.mode ? Screens.rateText(Screens.mode) : ""
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("refreshRate")
        }
        ListRow {
            width: parent.width
            first: false
            title: Translations.t.rotation
            status: Screens.rotationText(Screens.current?.transform ?? "normal")
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("rotation")
        }
    }
    // Out of the middle of its black bars, as to avoid a damaged part of the screen.
    QuickSlider {
        id: place
        // Applied once it stops, as the menu moves with it.
        property real wanted: Screens.position ?? 0.5
        visible: Screens.canMove && !root.isVirtual
        width: parent.width
        glyph: "computer"
        title: Translations.t.picturePosition
        value: wanted
        stepSize: 0.1
        valueText: wanted === 0.5 ? Translations.t.centered
            : wanted === 0 ? (Screens.movesUpAndDown ? Translations.t.edgeTop : Translations.t.edgeLeft)
            : wanted === 1 ? (Screens.movesUpAndDown ? Translations.t.edgeBottom : Translations.t.edgeRight)
            : `${Math.round(wanted * 100)}%`
        onMoved: newValue => {
            wanted = Math.round(newValue * 20) / 20;
            apply.restart();
        }
        Timer { id: apply; interval: 500; onTriggered: Screens.setPosition(place.wanted) }
        Connections {
            target: Screens
            function onPositionChanged() { place.wanted = Screens.position ?? 0.5; }
        }
    }
    Column {
        visible: Screens.mode !== null
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.scale }
        ListRow {
            visible: Screens.canBeAutomatic
            width: root.width
            last: false
            title: Translations.t.automatic
            status: Translations.t.automaticScale
            active: Screens.isAutomatic
            endText: active ? `${Math.round((Screens.current?.scale ?? 1) * 100)} %` : ""
            fills: true
            onClicked: Screens.setAutomatic()
        }
        Repeater {
            model: Screens.scales
            ListRow {
                required property real modelData
                required property int index
                width: root.width
                first: index === 0 && !Screens.canBeAutomatic
                last: index === Screens.scales.length - 1
                title: `${Math.round(modelData * 100)} %`
                status: Screens.mode ? Translations.t.roomFor.arg(Screens.roomText(modelData)) : ""
                active: !Screens.isAutomatic && Math.abs(modelData - (Screens.current?.scale ?? 1)) < 0.01
                fills: true
                onClicked: Screens.setScale(modelData)
            }
        }
    }
}
