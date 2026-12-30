import QtQuick

// What the on-screen keyboard has over its keys.
Item {
    id: root
    signal settingsRequested()
    readonly property var buttons: [
        { glyph: "clipboard", name: Translations.t.clipboard, isOn: ScreenKeyboard.showsClipboard, act: () => ScreenKeyboard.showsClipboard = !ScreenKeyboard.showsClipboard },
        { glyph: "keyboard", name: Translations.t.computerKeys, isOn: Settings.screenKeyboardHasTools && !ScreenKeyboard.showsClipboard, act: () => {
            // From what was copied, it goes back to the keys to see them.
            Settings.screenKeyboardHasTools = ScreenKeyboard.showsClipboard || !Settings.screenKeyboardHasTools;
            ScreenKeyboard.showsClipboard = false;
        } },
        { glyph: Settings.screenKeyboardFloats ? "bar" : "float", name: Settings.screenKeyboardFloats ? Translations.t.dockedKeyboard : Translations.t.floatingKeyboard, isOn: false,
            act: () => Settings.screenKeyboardFloats = !Settings.screenKeyboardFloats },
        { glyph: "gear", name: Translations.t.settings, isOn: false, act: () => root.settingsRequested() },
        { glyph: "keyboard-hide", name: Translations.t.hideKeyboard, isOn: false, act: () => ScreenKeyboard.isOpen = false }
    ]
    // While there are suggestions they take the place of the buttons, which can be brought back until the next word.
    readonly property bool hasWords: (Writing.words.length > 0 || pause.running && !Writing.isPaused) && !ScreenKeyboard.showsClipboard
    property bool wantsButtons: false
    onHasWordsChanged: wantsButtons = false
    readonly property bool showsWords: hasWords && !wantsButtons
    // Between two words there is nothing to suggest, and the buttons do not come and go.
    Timer { id: pause; interval: 3000 }
    Connections {
        target: Writing
        function onWordsChanged() {
            if (Writing.words.length === 0) {
                pause.restart();
            }
        }
    }
    IconButton {
        visible: root.showsWords
        x: 2
        anchors.verticalCenter: parent.verticalCenter
        glyph: "apps"
        activeFocusOnTab: false
        onClicked: root.wantsButtons = true
    }
    IconButton {
        visible: root.showsWords
        anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
        glyph: "keyboard-hide"
        activeFocusOnTab: false
        onClicked: ScreenKeyboard.isOpen = false
    }
    Row {
        id: wordRow
        visible: root.showsWords
        anchors { fill: parent; leftMargin: 42; rightMargin: 42 }
        Repeater {
            model: Writing.words
            Item {
                id: word
                required property string modelData
                required property int index
                width: wordRow.width / Writing.words.length
                height: root.height
                Rectangle {
                    anchors { fill: parent; margins: 3 }
                    radius: 14
                    color: Theme.highlight
                    visible: touch.containsMouse
                }
                Rectangle {
                    visible: word.index > 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 14
                    color: Theme.mutedText
                    opacity: 0.4
                }
                Text {
                    anchors { fill: parent; margins: 8 }
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: word.modelData
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: word.index === Writing.main ? Theme.accentText : Theme.text
                    font { family: Theme.fontFamily; pixelSize: 15; weight: word.index === Writing.main ? Font.DemiBold : Font.Normal }
                }
                MouseArea {
                    id: touch
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: ScreenKeyboard.choose(word.modelData)
                }
            }
        }
    }
    Row {
        visible: !root.showsWords
        anchors.fill: parent
        Repeater {
            model: root.buttons.length
            Item {
                id: button
                required property int index
                readonly property var info: root.buttons[index]
                width: root.width / root.buttons.length
                height: root.height
                Rectangle {
                    anchors.centerIn: parent
                    width: 52
                    height: 30
                    radius: 15
                    color: button.info.isOn ? Theme.accent : mouse.containsMouse ? Theme.highlight : "transparent"
                }
                Glyph {
                    anchors.centerIn: parent
                    size: 19
                    name: button.info.glyph
                    color: button.info.isOn ? Theme.background : Theme.text
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: button.info.act()
                }
                Tooltip {
                    anchorItem: button
                    visible: mouse.containsMouse && !button.info.isOn
                    text: button.info.name
                }
            }
        }
    }
}
