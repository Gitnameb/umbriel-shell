import QtQuick

// How many workspaces are always on sight, the mode they start with, and how to move around them.
Column {
    id: root
    signal pinnedAppsRequested()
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
        Caption { text: Translations.t.eachWorkspace }
        WorkspaceModes { width: parent.width }
    }
    ListRow {
        width: parent.width
        glyph: "pin"
        title: Translations.t.pinnedApps
        status: Translations.t.pinnedAppsSection
        endGlyph: "chevron-right"
        onClicked: root.pinnedAppsRequested()
    }
    // How many windows the master layout tiles. The last step is no limit, which is 0 for Umbriel.
    QuickSlider {
        readonly property int most: 8
        readonly property var limit: UmbrielSettings.value("layout.master.max_tiled")
        visible: limit !== undefined
        width: parent.width
        glyph: "master"
        title: Translations.t.masterTiles
        stepSize: 1 / (most - 1)
        value: ((limit || most + 1) - 2) / (most - 1)
        valueText: limit ? Translations.t.masterLimit.arg(limit) : Translations.t.masterNoLimit
        onMoved: newValue => {
            const tiles = 2 + Math.round(newValue * (most - 1));
            UmbrielSettings.set("layout.master.max_tiled", tiles > most ? 0 : tiles);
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
