import QtQuick

// How to connect to the second screen, and its size and place.
Column {
    id: root
    spacing: 10
    onVisibleChanged: {
        if (visible) {
            SecondScreen.check();
        }
    }

    Hint {
        visible: !SecondScreen.isOn
        width: parent.width
        height: implicitHeight + 16
        color: SecondScreen.failed ? Theme.warning : Theme.mutedText
        text: !SecondScreen.isInstalled ? Translations.t.secondScreenMissing
            : SecondScreen.failed ? Translations.t.secondScreenFailed
            : SecondScreen.isBusy ? Translations.t.connecting : Translations.t.secondScreenAbout
    }
    Column {
        visible: SecondScreen.isOn
        width: parent.width
        spacing: 10
        Rectangle {
            visible: SecondScreen.code !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            width: 156
            height: 156
            radius: 14
            color: "white"
            Image {
                anchors { fill: parent; margins: 8 }
                source: SecondScreen.code
                smooth: false
                fillMode: Image.PreserveAspectFit
            }
        }
        Hint { width: parent.width; height: implicitHeight; text: Translations.t.secondScreenConnect }
        Column {
            width: parent.width
            spacing: 2
            StatRow { width: parent.width; last: false; label: Translations.t.address; value: SecondScreen.addresses.join(", ") || Translations.t.notConnected }
            StatRow { width: parent.width; first: false; last: false; label: Translations.t.user; value: SecondScreen.user }
            StatRow { width: parent.width; first: false; label: Translations.t.password; value: SecondScreen.password }
        }
    }
    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.size }
        Repeater {
            model: SecondScreen.sizes
            ListRow {
                required property string modelData
                required property int index
                width: root.width
                first: index === 0
                last: false
                title: modelData.replace("x", " × ")
                active: SecondScreen.size === modelData
                endGlyph: active ? "check" : ""
                onClicked: Settings.secondScreenSize = modelData
            }
        }
        EditRow {
            width: parent.width
            first: false
            label: Translations.t.customSize
            value: SecondScreen.customSize.replace("x", " × ")
            placeholder: "1920 × 864"
            pattern: ({ test: text => SecondScreen.parseSize(text) !== "" })
            onEdited: text => SecondScreen.setCustomSize(text)
        }
    }
    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.place }
        component Side: ListRow {
            property bool isLeft: false
            width: parent.width
            active: SecondScreen.isOnLeft === isLeft
            endGlyph: active ? "check" : ""
            onClicked: Settings.secondScreenOnLeft = isLeft
        }
        Side { last: false; isLeft: true; title: Translations.t.onTheLeft }
        Side { first: false; title: Translations.t.onTheRight }
    }
}
