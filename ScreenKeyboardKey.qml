import QtQuick

// One key of the on-screen keyboard. It fills its place, with a margin that also counts for the finger.
Item {
    id: root
    // See ScreenKeyboard.rows.
    property var key: ({})
    property bool isSmall: false
    property bool isDown: false
    property bool isHovered: false
    readonly property bool isMain: key.role === "main" || (key.active ?? false)
    readonly property bool isQuiet: key.role === "function" && !isMain
    readonly property color base: isMain ? Theme.accent : isSmall ? "transparent" : isQuiet ? Theme.surface : Theme.highlight
    readonly property color ink: isMain ? Theme.background : key.role === "space" ? Theme.mutedText : Theme.text

    Text {
        visible: text !== ""
        z: 1
        anchors { right: parent.right; rightMargin: 9; top: parent.top; topMargin: 5 }
        text: root.key.corner ?? ""
        textFormat: Text.PlainText
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: Math.max(9, Math.round(root.height * 0.22)) }
    }
    Rectangle {
        anchors { fill: parent; margins: 3 }
        radius: Math.min(height / 2, root.key.role === "main" || root.key.role === "space" ? 24 : 10)
        color: root.base
        // Lighter on touching it, or darker over the accent.
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.isMain !== Theme.isLight ? "black" : "white"
            opacity: root.isDown ? 0.22 : root.isHovered ? 0.07 : 0
            Behavior on opacity { enabled: !root.isDown; NumberAnimation { duration: 120 } }
        }
        Text {
            visible: !root.key.glyph
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - 6)
            text: root.key.label ?? ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.ink
            font {
                family: Theme.fontFamily
                pixelSize: root.key.role === "character" ? Math.round(root.height * 0.38) : Math.max(12, Math.round(root.height * (root.isSmall ? 0.34 : 0.27)))
                weight: root.key.role === "character" ? Font.Normal : Font.Medium
            }
        }
        Glyph {
            visible: name !== ""
            anchors.centerIn: parent
            name: root.key.glyph ?? ""
            size: Math.round(Math.max(18, root.height * (root.isSmall ? 0.46 : 0.36)))
            color: root.ink
        }
        // Until pressed again.
        Rectangle {
            visible: root.key.locked ?? false
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 }
            width: 14
            height: 2
            radius: 1
            color: root.ink
        }
    }
}
