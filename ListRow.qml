import QtQuick

// Row of a page: icon, name with its status below, and something at the end. Rows that follow each other form a group:
// only the first and the last have round corners.
Rectangle {
    id: root
    property string glyph: ""
    // Its own color, instead of that of the text.
    property var glyphColor: null
    // A colored dot instead of the glyph.
    property var dotColor: null
    // An image instead of the glyph, such as the icon of an application.
    property string icon: ""
    property string title: ""
    property string status: ""
    // Short text after the status, with its own color.
    property string detail: ""
    property color detailColor: Theme.mutedText
    property string endGlyph: ""
    property string endText: ""
    property color endTextColor: Theme.accentText
    // Leaves the place of the check, or of the button of the options, when other rows of the list have it, for the texts to line up.
    property bool keepsCheck: false
    property bool keepsOptions: false
    // A gear that opens the options of this row.
    property bool hasOptions: false
    property string optionsGlyph: "gear"
    // The same with a button that says what it does.
    property string buttonText: ""
    property bool canPress: true
    signal pressed()
    property bool hasSwitch: false
    property bool checked: false
    // Only tells something: it cannot be pressed, but it is not dimmed.
    property bool isPlain: false
    // Connected or chosen.
    property bool active: false
    property bool first: true
    property bool last: true
    signal clicked()
    signal optionsRequested()

    implicitHeight: 50
    color: mouse.containsMouse ? Theme.highlight : Theme.surface
    topLeftRadius: first ? 14 : 4
    topRightRadius: topLeftRadius
    bottomLeftRadius: last ? 14 : 4
    bottomRightRadius: bottomLeftRadius
    border { width: activeFocus ? 2 : 0; color: Theme.accent }
    activeFocusOnTab: enabled
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked())

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: root.enabled
        onClicked: root.clicked()
    }
    Glyph {
        id: symbol
        visible: root.glyph !== ""
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 20
        name: root.glyph
        color: root.glyphColor ? root.glyphColor : root.active ? Theme.accentText : root.enabled || root.isPlain ? Theme.text : Theme.mutedText
    }
    Rectangle {
        visible: root.dotColor !== null
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        width: 12
        height: 12
        radius: 6
        color: root.dotColor ?? "transparent"
    }
    Image {
        visible: root.icon !== ""
        x: 13
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        height: 22
        sourceSize: Qt.size(44, 44)
        source: root.icon
    }
    Column {
        anchors {
            left: parent.left; leftMargin: symbol.visible || root.icon !== "" || root.dotColor !== null ? 46 : 16
            right: end.left; rightMargin: 8
            verticalCenter: parent.verticalCenter
        }
        spacing: 1
        Text {
            width: parent.width
            text: root.title
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.enabled || root.isPlain ? Theme.text : Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: root.active ? Font.DemiBold : Font.Normal }
        }
        Row {
            visible: root.status !== "" || root.detail !== ""
            spacing: 6
            Text {
                visible: text !== ""
                width: Math.min(implicitWidth, root.width - Math.max(90, end.width + 68))
                text: root.status
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
            Text {
                visible: text !== ""
                text: root.detail
                color: root.detailColor
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
        }
    }
    Row {
        id: end
        anchors { right: parent.right; rightMargin: root.hasOptions || root.keepsOptions || root.buttonText !== "" ? 8 : 14; verticalCenter: parent.verticalCenter }
        spacing: 8
        Text {
            visible: root.endText !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.endText
            color: root.endTextColor
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
        PillButton {
            visible: root.buttonText !== ""
            enabled: root.canPress
            anchors.verticalCenter: parent.verticalCenter
            width: implicitTextWidth + 24
            height: 30
            radius: 15
            color: Theme.raise(Theme.highlight, isUnder ? 1.6 : 1.3)
            text: root.buttonText
            onClicked: root.pressed()
        }
        Glyph {
            visible: root.endGlyph !== "" || root.keepsCheck
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            name: root.endGlyph
            color: Theme.mutedText
        }
        ToggleSwitch {
            // Only shows the state: the row takes the mouse and the keyboard.
            visible: root.hasSwitch
            anchors.verticalCenter: parent.verticalCenter
            enabled: false
            checked: root.checked
        }
        IconButton {
            visible: root.hasOptions || root.keepsOptions
            enabled: root.hasOptions
            opacity: root.hasOptions ? 1 : 0
            glyph: root.optionsGlyph
            quiet: true
            onClicked: root.optionsRequested()
        }
    }
}
