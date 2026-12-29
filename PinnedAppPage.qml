import QtQuick

// What a pinned application does.
Column {
    id: root
    property string pinId: ""
    readonly property var pin: PinnedApps.find(pinId) ?? {}
    signal removed()
    spacing: 10

    Column {
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            title: Translations.t.openAtStart
            hasSwitch: true
            checked: root.pin.opensAtStart ?? false
            onClicked: PinnedApps.change(root.pinId, { opensAtStart: !checked })
        }
        ListRow {
            width: parent.width
            first: false
            last: false
            title: Translations.t.rememberPlace
            status: Translations.t.rememberPlaceAbout
            hasSwitch: true
            checked: root.pin.remembers ?? false
            onClicked: PinnedApps.change(root.pinId, { remembers: !checked })
        }
        // A click goes to the next one.
        ListRow {
            readonly property int workspace: root.pin.workspace ?? 1
            width: parent.width
            first: false
            title: Translations.t.workspaceName
            endText: workspace
            onClicked: PinnedApps.change(root.pinId, { workspace: workspace >= Settings.shownWorkspaces ? 1 : workspace + 1 })
        }
    }
    ListRow {
        width: parent.width
        glyph: "trash"
        title: Translations.t.unpinApp
        onClicked: {
            PinnedApps.unpin(root.pinId);
            root.removed();
        }
    }
}
