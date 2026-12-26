import QtQuick

// Row of a list with its own options, folded until the arrow or a right click opens them.
Column {
    id: root
    property alias text: main.text
    property alias glyph: main.glyph
    property alias textColor: main.textColor
    property alias pressable: main.enabled
    // Short text or icon at the end.
    property alias detail: detailText.text
    property alias detailColor: detailText.color
    property string detailGlyph: ""
    property bool hasOptions: false
    property bool expanded: false
    default property alias options: optionColumn.data
    signal clicked()
    signal expandToggled()

    spacing: 2

    Item {
        width: root.width
        height: main.implicitHeight
        ShellButton {
            id: main
            width: parent.width - (root.hasOptions ? arrow.width + 2 : 0)
            maxWidth: width - (detailRow.width > 0 ? detailRow.width + 8 : 0)
            focusable: true
            buttons: Qt.LeftButton | Qt.RightButton
            onClicked: event => {
                if (event.button === Qt.RightButton) {
                    if (root.hasOptions) {
                        root.expandToggled();
                    }
                } else {
                    root.clicked();
                }
            }
            Row {
                id: detailRow
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                spacing: 6
                Text {
                    id: detailText
                    visible: text !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.mutedText
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                }
                Glyph {
                    visible: root.detailGlyph !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    size: 14
                    name: root.detailGlyph
                    color: Theme.mutedText
                }
            }
        }
        ShellButton {
            id: arrow
            visible: root.hasOptions
            anchors.right: parent.right
            focusable: true
            padding: 5
            glyph: root.expanded ? "chevron-up" : "chevron-down"
            textColor: Theme.mutedText
            onClicked: root.expandToggled()
        }
    }
    Column {
        id: optionColumn
        visible: root.expanded && root.hasOptions
        x: 14
        width: root.width - x
        spacing: 2
    }
}
