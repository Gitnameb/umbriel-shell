import QtQuick

// The mode that each workspace starts with. The rest have the one of the configuration, layout.mode.
Column {
    id: root
    // The rules of the configuration for workspaces: { index, name, output, layout: { mode } }.
    readonly property var rules: UmbrielSettings.value("workspace") ?? []
    readonly property int count: Math.max(Settings.shownWorkspaces, ...rules.filter(r => isOwn(r)).map(r => r.index))
    spacing: 2

    function isOwn(rule) {
        return rule.index !== undefined && rule.output === undefined && rule.layout?.mode !== undefined;
    }
    function choose(index, mode) {
        const own = rules.find(r => isOwn(r) && r.index === index) ?? { index };
        UmbrielSettings.set("workspace", rules.filter(r => r !== own)
            .concat(Object.assign({}, own, { layout: Object.assign({}, own.layout, { mode }) })));
    }

    Repeater {
        model: root.count
        Rectangle {
            id: row
            required property int index
            readonly property int number: index + 1
            readonly property string mode: root.rules.find(r => root.isOwn(r) && r.index === number)?.layout.mode
                ?? UmbrielSettings.value("layout.mode") ?? ""
            width: root.width
            height: 46
            color: Theme.surface
            topLeftRadius: index === 0 ? 14 : 4
            topRightRadius: topLeftRadius
            bottomLeftRadius: number === root.count ? 14 : 4
            bottomRightRadius: bottomLeftRadius

            Text {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                text: Translations.t.workspace.arg(row.number)
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: Font.DemiBold }
            }
            Row {
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                spacing: 2
                Repeater {
                    model: ["stacking", "dwindle", "master", "scrolling"]
                    IconButton {
                        id: button
                        required property string modelData
                        glyph: modelData
                        isChosen: row.mode === modelData
                        tint: isChosen ? Theme.background : Theme.mutedText
                        onClicked: root.choose(row.number, modelData)
                        Tooltip { anchorItem: button; visible: button.hovered; text: Translations.t[button.modelData] }
                    }
                }
            }
        }
    }
}
