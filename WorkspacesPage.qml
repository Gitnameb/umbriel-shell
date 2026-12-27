import QtQuick

// How many workspaces are always on sight, the mode they start with, and how to move around them.
Column {
    id: root
    signal pageRequested(string page)
    spacing: 8

    QuickSlider {
        readonly property int most: 9
        width: parent.width
        glyph: "bar"
        title: Translations.t.shownWorkspaces
        stepSize: 1 / (most - 1)
        value: (Settings.shownWorkspaces - 1) / (most - 1)
        valueText: Settings.shownWorkspaces
        onMoved: newValue => Settings.shownWorkspaces = 1 + Math.round(newValue * (most - 1))
    }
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
                last: false
                key: "layout.mode"
                value: modelData
                glyph: modelData
                title: Translations.t[modelData]
            }
        }
        ListRow {
            width: root.width
            first: false
            glyph: "apps"
            title: Translations.t.eachWorkspace
            status: Translations.t.eachWorkspaceStatus
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("workspaceModes")
        }
    }
    Column {
        width: parent.width
        spacing: 2
        ConfigSwitch {
            width: parent.width
            last: false
            key: "workspaces.back_and_forth"
            title: Translations.t.backAndForth
            status: Translations.t.backAndForthStatus
        }
        ConfigSwitch {
            width: parent.width
            first: false
            key: "hot_corners.top_left.enabled"
            title: Translations.t.hotCorner
            status: Translations.t.hotCornerStatus
        }
    }
}
