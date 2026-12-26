import QtQuick

// Layout that workspaces start with, and the overview.
Column {
    id: root
    spacing: 8

    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.defaultLayout }
        Repeater {
            model: ["stacking", "dwindle", "master", "scrolling"]
            ConfigChoice {
                required property string modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === 3
                key: "layout.mode"
                value: modelData
                title: Translations.t[modelData]
            }
        }
    }
    ConfigSwitch {
        width: parent.width
        key: "hot_corners.top_left.enabled"
        title: Translations.t.hotCorner
        status: Translations.t.hotCornerStatus
    }
}
