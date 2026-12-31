import QtQuick
import Quickshell

// The updates that there are, and the button to install them.
Column {
    id: root
    readonly property var texts: Translations.t.updates
    signal packagesRequested()
    spacing: 10
    Component.onCompleted: {
        Updates.isShown = true;
        Updates.wasChecked ? Updates.look() : Updates.check();
    }
    Component.onDestruction: Updates.isShown = false

    component Label: Text {
        textFormat: Text.PlainText
        color: Theme.mutedText
        elide: Text.ElideRight
        font { family: Theme.fontFamily; pixelSize: 11 }
    }
    component Heading: Label { x: 4; width: parent.width - 8; topPadding: 4; font.pixelSize: Theme.fontSize }

    Rectangle {
        width: parent.width
        height: header.implicitHeight + 28
        radius: Theme.radius
        color: Theme.surface
        Column {
            id: header
            x: 16
            y: 14
            width: parent.width - 32
            spacing: 6
            Item {
                width: parent.width
                height: Math.max(36, words.implicitHeight)
                Column {
                    id: words
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - (button.visible ? button.width + 12 : 0)
                    spacing: 2
                    Label {
                        width: parent.width
                        text: Updates.isBusy ? root.texts.updating : Updates.isChecking ? root.texts.checking : Updates.count > 0 ? Updates.summary : Updates.step === "done" && Updates.isUpToDate ? root.texts.done : Updates.isUpToDate ? root.texts.upToDate : root.texts.name
                        color: Theme.text
                        font { pixelSize: 16; weight: Font.DemiBold }
                    }
                    Label {
                        width: parent.width
                        text: Updates.isBusy ? (Updates.step === "asking" ? "" : Updates.stepText) : Updates.count > 0 && Updates.size > 0 ? root.texts.download.arg(Translations.size(Updates.size)) : Updates.checkedText
                        visible: text !== ""
                    }
                }
                PillButton {
                    id: button
                    visible: Updates.count > 0 && !Updates.isBusy
                    enabled: Updates.canInstall
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    height: 36
                    radius: 18
                    isMain: true
                    text: root.texts.install
                    onClicked: Updates.install()
                }
            }
            ProgressLine { visible: Updates.isBusy; width: parent.width; progress: Updates.progress.progress ?? 0 }
        }
    }
    Label {
        x: 4
        width: parent.width - 8
        visible: text !== ""
        wrapMode: Text.Wrap
        font.pixelSize: 12
        color: Updates.step === "failed" ? Theme.warning : Theme.mutedText
        text: Updates.step === "failed" ? [root.texts.failed, ...(Updates.progress.errors ?? [])].join("\n") : Updates.step === "done" && Updates.progress.needsRestart ? root.texts.needsRestart : ""
    }

    Heading { visible: Updates.security.length > 0; text: root.texts.security }
    Column {
        visible: Updates.securityRows.length > 0
        width: parent.width
        spacing: 2
        Repeater {
            model: Updates.securityRows.length
            ListRow {
                required property int index
                readonly property var entry: Updates.securityRows[index] ?? {}
                width: root.width
                first: index === 0
                last: index === Updates.securityRows.length - 1
                icon: entry.icon ? Icons.ofApp(DesktopEntries.byId(entry.icon)?.icon ?? "") : ""
                glyph: "lock"
                title: entry.name ?? ""
                status: entry.about ?? ""
                buttonText: root.texts.installOne
                canPress: Updates.canInstall
                onPressed: Updates.install({ apt: entry.packages })
            }
        }
    }
    Heading { visible: programs.visible; text: root.texts.programs }
    Column {
        id: programs
        readonly property var all: [
            ...Updates.apps.map(p => ({ icon: p.entry, title: Updates.nameOf(p.package), status: `${p.from}  →  ${p.to}`, which: { apt: [p.package] } })),
            ...Updates.flatpaks.map(f => ({ icon: f.id, title: Updates.nameOf(f.id), status: ["Flatpak", f.to, Translations.size(f.size)].filter(t => t !== "").join(", "), which: { flatpak: [f.id] } })),
            ...(Updates.flatpakParts.length > 0 ? [{ glyph: "apps", title: root.texts.flatpakParts, status: Updates.flatpakParts.map(f => f.name).join(", "), which: { flatpak: Updates.flatpakParts.map(f => f.id) } }] : []),
            ...(Updates.system.length > 0 ? [{ glyph: "computer", title: root.texts.system, opens: true, which: { apt: Updates.system.map(p => p.package) },
                status: Updates.system.length === 1 ? Translations.t.setupOnePackage : Translations.t.setupPackages.arg(Updates.system.length) }] : [])
        ]
        visible: all.length > 0
        width: parent.width
        spacing: 2
        Repeater {
            model: programs.all.length
            ListRow {
                required property int index
                readonly property var entry: programs.all[index] ?? {}
                width: root.width
                first: index === 0
                last: index === programs.all.length - 1
                icon: entry.icon ? Icons.ofApp(DesktopEntries.byId(entry.icon)?.icon ?? entry.icon) : ""
                glyph: entry.glyph ?? ""
                title: entry.title ?? ""
                status: entry.status ?? ""
                buttonText: root.texts.installOne
                canPress: Updates.canInstall
                onPressed: Updates.install(entry.which)
                endGlyph: entry.opens ? "chevron-right" : ""
                onClicked: {
                    if (entry.opens) {
                        root.packagesRequested();
                    }
                }
            }
        }
    }
    Column {
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            title: root.texts.tell
            status: root.texts.tellAbout
            hasSwitch: true
            checked: Settings.tellsUpdates
            onClicked: Settings.tellsUpdates = !Settings.tellsUpdates
        }
        ListRow {
            width: parent.width
            first: false
            enabled: !Updates.isBusy
            glyph: "restart"
            title: root.texts.checkNow
            status: Updates.isChecking ? root.texts.checking : Updates.checkedText
            onClicked: Updates.check()
        }
    }
    Label {
        x: 4
        width: parent.width - 8
        visible: isBroken
        readonly property bool isBroken: (Updates.about.aptErrors ?? []).length > 0
        wrapMode: Text.Wrap
        font.pixelSize: 12
        color: Theme.warning
        text: isBroken ? root.texts.broken : ""
    }
    component Note: Label { x: 4; width: parent.width - 8; visible: text !== ""; wrapMode: Text.Wrap; font.pixelSize: 12 }
    Note { text: (Updates.about.silent ?? []).length > 0 && !Updates.about.isOffline ? root.texts.silent.arg(Updates.about.silent.join(", ")) : "" }
    Note { text: (Updates.about.kept ?? []).length > 0 ? root.texts.kept.arg(Updates.about.kept.join(", ")) : "" }
    Note { text: (Updates.about.alone ?? []).length > 0 ? root.texts.alone.arg(Updates.about.alone.map(id => DesktopEntries.byId(id)?.name ?? id).join(", ")) : "" }
}
