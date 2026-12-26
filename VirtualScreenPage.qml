import QtQuick

// How to connect to the virtual screen, and its size and place.
Column {
    id: root
    spacing: 10
    onVisibleChanged: {
        if (visible) {
            VirtualScreen.check();
        }
    }

    Hint {
        visible: !VirtualScreen.isOn
        width: parent.width
        height: implicitHeight + 16
        color: VirtualScreen.failed ? Theme.warning : Theme.mutedText
        text: !VirtualScreen.isInstalled ? Translations.t.virtualScreenMissing
            : VirtualScreen.failed ? Translations.t.virtualScreenFailed
            : VirtualScreen.isBusy ? Translations.t.connecting : Translations.t.virtualScreenAbout
    }
    Column {
        visible: VirtualScreen.isOn
        width: parent.width
        spacing: 10
        Rectangle {
            visible: VirtualScreen.code !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            width: 156
            height: 156
            radius: 14
            color: "white"
            Image {
                anchors { fill: parent; margins: 8 }
                source: VirtualScreen.code
                smooth: false
                fillMode: Image.PreserveAspectFit
            }
        }
        Hint { width: parent.width; height: implicitHeight; text: Translations.t.virtualScreenConnect }
        Column {
            width: parent.width
            spacing: 2
            StatRow { width: parent.width; last: false; label: Translations.t.address; value: VirtualScreen.addresses.join(", ") || Translations.t.notConnected }
            StatRow { width: parent.width; first: false; last: false; label: Translations.t.user; value: VirtualScreen.user }
            StatRow { width: parent.width; first: false; label: Translations.t.password; value: VirtualScreen.password }
        }
    }
    ListRow {
        width: parent.width
        title: Translations.t.openGamesHere
        status: Translations.t.openGamesHereAbout
        hasSwitch: true
        checked: Settings.virtualScreenForGames
        onClicked: Settings.virtualScreenForGames = !checked
    }
    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.size }
        Repeater {
            model: VirtualScreen.sizes
            ListRow {
                required property string modelData
                required property int index
                width: root.width
                first: index === 0
                last: false
                title: modelData.replace("x", " × ")
                active: VirtualScreen.size === modelData
                endGlyph: active ? "check" : ""
                onClicked: Settings.virtualScreenSize = modelData
            }
        }
        EditRow {
            width: parent.width
            first: false
            label: Translations.t.customSize
            value: VirtualScreen.customSize.replace("x", " × ")
            placeholder: "1920 × 864"
            pattern: ({ test: text => VirtualScreen.parseSize(text) !== "" })
            onEdited: text => VirtualScreen.setCustomSize(text)
        }
    }
    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.place }
        component Side: ListRow {
            property bool isLeft: false
            width: parent.width
            active: VirtualScreen.isOnLeft === isLeft
            endGlyph: active ? "check" : ""
            onClicked: Settings.virtualScreenOnLeft = isLeft
        }
        Side { last: false; isLeft: true; title: Translations.t.onTheLeft }
        Side { first: false; title: Translations.t.onTheRight }
    }
}
