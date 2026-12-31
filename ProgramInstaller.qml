import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The window that installs a program: a .deb file with a double click (deb-install.py), or the button of Flathub (flatpak-install.py).
Scope {
    id: scope
    // A file, or a link.
    property string file: ""
    readonly property bool isFile: file.startsWith("/")
    // "deb" or "flatpak".
    property string kind: "deb"
    // While the password is asked for.
    property bool isHidden: false
    // What is known of the file. Empty while it is read.
    property var about: ({})
    property bool isOpen: false
    // How the installation goes. It goes on by itself, even if the window is closed or the shell starts again.
    property var progress: ({})
    readonly property string step: progress.step ?? ""
    readonly property bool isBusy: ["asking", "preparing", "downloading", "installing"].includes(step)
    readonly property string helper: Quickshell.shellPath(`${kind}-install.py`)

    function open(newKind, path) {
        isOpen = true;
        // One at a time: it shows the one that is being installed.
        if (isBusy) {
            return;
        }
        progress = {};
        about = {};
        kind = newKind;
        file = path;
        reader.exec([helper, "info", path]);
    }
    function install() {
        progress = { step: "asking" };
        Quickshell.execDetached([helper, "install", file, String((about.added?.length ?? 0) + (about.updated?.length ?? 0))]);
    }
    readonly property string stepText: {
        const { step, package: id, number, total } = progress;
        // Without who makes it: "org.gnome.Platform" is "Platform".
        const name = id === about.package ? about.name : (id ?? "").replace(kind === "flatpak" ? /^\w+\.[\w-]+\./ : "", "");
        if (step === "downloading") {
            return Translations.t.setupDownloading.arg(name) + (total > 1 ? ` (${number}/${Math.max(number, total)})` : "");
        }
        return step === "installing" && name ? Translations.t.setupInstalling.arg(name) : Translations.t.setupPreparing;
    }
    Binding {
        target: Tasks
        property: "installation"
        value: scope.isBusy && scope.step !== "asking"
            ? { app: scope.about.source ?? "", title: scope.about.name ?? "", detail: scope.stepText, icon: scope.about.icon ? `file://${scope.about.icon}` : "", progress: scope.progress.progress ?? 0 }
            : null
    }
    Connections {
        target: Tasks
        function onInstallationOpened() { scope.isOpen = true; }
    }
    // To go on following it if the shell reloads.
    readonly property string kept: isBusy ? JSON.stringify({ kind, file, about, progress: { step: "preparing" } }) : ""
    onKeptChanged: saved.text = kept
    PersistentProperties {
        id: saved
        reloadableId: "installer"
        property string text: ""
        onReloaded: {
            if (text !== "") {
                const last = JSON.parse(text);
                scope.kind = last.kind;
                scope.about = last.about;
                scope.file = last.file;
                scope.progress = last.progress;
            }
        }
    }
    function versionText(version) {
        // Without what only matters to apt.
        return (version ?? "").replace(/^\d+:/, "");
    }
    onStepChanged: {
        if (!isOpen && (step === "done" || step === "failed")) {
            Quickshell.execDetached(["notify-send", "-a", about.name ?? "", "-i", about.icon || "package-x-generic", "--", about.name ?? "",
                step === "done" ? Translations.t.setupDone : Translations.t.setupFailed]);
        }
    }

    IpcHandler {
        target: "install"
        function open(kind: string, path: string): void { scope.open(kind === "flatpak" ? kind : "deb", path); }
    }
    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    scope.about = JSON.parse(text);
                } catch (error) {
                    scope.about = { problem: "broken" };
                }
            }
        }
    }
    FileView {
        id: state
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/umbriel-edit-install/state.json`
        // Only while there is something to follow.
        watchChanges: scope.isBusy
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const read = JSON.parse(text());
                if (scope.isBusy && read.file === scope.file) {
                    scope.progress = read;
                }
            } catch (error) {}
        }
    }
    // The file is a new one each time, which can be missed.
    Timer {
        interval: 300
        repeat: true
        running: scope.isBusy
        onTriggered: state.reload()
    }

    LazyLoader {
        // The password is asked for in a window of its own.
        active: scope.isOpen && !scope.isHidden && scope.step !== "asking"
        PanelWindow {
            id: root
            readonly property var about: scope.about
            readonly property string problem: about.problem ?? ""
            readonly property string kind: about.kind ?? ""
            readonly property bool isRead: about.problem !== undefined
            readonly property bool isDone: scope.step === "done"
            readonly property bool hasFailed: scope.step === "failed"
            readonly property bool canInstall: isRead && problem === "" && !scope.isBusy && !isDone
            readonly property var app: isDone && about.entry ? DesktopEntries.byId(about.entry) : null
            property bool isInTrash: false

            // The names of the first ones, and how many more there are.
            function few(names) {
                const all = names ?? [];
                return all.slice(0, 4).join(", ") + (all.length > 4 ? ` +${all.length - 4}` : "");
            }
            function count(names) {
                const many = names?.length ?? 0;
                return many === 0 ? "" : many === 1 ? Translations.t.setupOnePackage : Translations.t.setupPackages.arg(many);
            }
            function close() {
                scope.isOpen = false;
            }
            function accept() {
                if (canInstall) {
                    scope.install();
                } else if (app) {
                    Apps.open(app);
                    close();
                } else if (!scope.isBusy && isRead) {
                    close();
                }
            }

            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
            PanelRegion { id: blurred; panel: panel }
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "shell-install"

            Process {
                id: trash
                onExited: code => root.isInTrash = code === 0
            }

            component Label: Text {
                width: parent.width
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            component Fact: Item {
                property alias name: name.text
                property alias value: value.text
                property alias wrapMode: value.wrapMode
                visible: value.text !== ""
                width: parent.width
                height: Math.max(20, value.implicitHeight + 3)
                Label { id: name; width: implicitWidth }
                Label {
                    id: value
                    x: name.width + 12
                    width: parent.width - x
                    horizontalAlignment: Text.AlignRight
                    wrapMode: Text.NoWrap
                    elide: Text.ElideMiddle
                    color: Theme.text
                }
            }

            // Clicks outside do nothing, as in the window of the password.
            MouseArea { anchors.fill: parent }
            Rectangle {
                id: panel
                anchors.centerIn: parent
                width: 400
                height: content.implicitHeight + 36
                radius: Theme.radius + 4
                color: Theme.panel
                border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
                PanelBorder { z: 1; radius: parent.radius }
                focus: true
                Keys.onEscapePressed: root.close()
                Keys.onReturnPressed: root.accept()
                Keys.onEnterPressed: root.accept()

                Column {
                    id: content
                    layer.enabled: Appearance.hasTextShadow
                    layer.effect: TextShadow {}
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 12

                    Item {
                        width: parent.width
                        height: 52
                        Image {
                            visible: status === Image.Ready
                            width: 52
                            height: 52
                            sourceSize: Qt.size(104, 104)
                            fillMode: Image.PreserveAspectFit
                            source: root.about.icon ? `file://${root.about.icon}` : ""
                        }
                        Rectangle {
                            visible: !root.about.icon
                            width: 52
                            height: 52
                            radius: 14
                            color: Theme.surface
                            Glyph { anchors.centerIn: parent; name: "window"; size: 26 }
                        }
                        Column {
                            x: 66
                            width: parent.width - x
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Label {
                                text: root.about.name || scope.file.split("/").pop().replace(/\.flatpakref$/, "")
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                                color: Theme.text
                                font { pixelSize: 17; weight: Font.DemiBold }
                            }
                            Label {
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                                text: !root.isRead ? Translations.t.setupReading
                                    : root.isDone ? (root.kind === "update" ? Translations.t.setupUpdated : Translations.t.setupInstalled).arg(scope.versionText(root.about.version))
                                    : root.about.installed && (root.kind === "update" || root.kind === "older") && root.about.installed !== root.about.version ? `${scope.versionText(root.about.installed)}  →  ${scope.versionText(root.about.version)}`
                                    : root.about.version ? Translations.t.setupVersion.arg(scope.versionText(root.about.version)) : ""
                            }
                        }
                    }

                    // Before.
                    Label {
                        visible: root.canInstall && !root.hasFailed && text !== ""
                        text: root.about.about ?? ""
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        color: Theme.text
                    }
                    Label {
                        visible: root.canInstall && !root.hasFailed && text !== ""
                        text: root.kind === "older" ? Translations.t.setupOlder : root.kind === "same" ? Translations.t.setupSame : ""
                        color: root.kind === "older" ? Theme.warning : Theme.mutedText
                    }
                    Rectangle {
                        visible: root.canInstall && !root.hasFailed
                        width: parent.width
                        height: facts.implicitHeight + 20
                        radius: 14
                        color: Theme.surface
                        Column {
                            id: facts
                            x: 14
                            y: 10
                            width: parent.width - 28
                            Fact { name: Translations.t.setupSource; value: root.about.source ?? "" }
                            Fact { name: Translations.t.setupAuthor; value: root.about.author ? root.about.author + (root.about.isVerified ? ` · ${Translations.t.setupVerified}` : "") : "" }
                            Fact { name: Translations.t.setupDownload; value: Translations.size(root.about.download ?? 0) }
                            Fact { name: Translations.t.setupSize; value: root.about.size ? Translations.size(root.about.size) : "" }
                            Fact {
                                name: Translations.t.setupAdded
                                value: [root.count(root.about.added), Translations.size(root.about.addedSize ?? 0)].filter(part => part).join(", ")
                            }
                            Fact { name: Translations.t.setupAlsoUpdates; value: scope.kind === "flatpak" ? root.count(root.about.updated) : root.few(root.about.updated); wrapMode: Text.Wrap }
                            Fact { name: Translations.t.setupFile; value: scope.isFile ? scope.file.split("/").pop() : "" }
                        }
                    }
                    Label { visible: root.canInstall && !root.hasFailed && root.about.isNewSource === true; text: Translations.t.setupNewSource.arg(root.about.source); font.pixelSize: 11 }
                    Label { visible: root.canInstall && !root.hasFailed && !root.about.isVerified; text: Translations.t.setupTrust; font.pixelSize: 11 }

                    // Meanwhile.
                    ProgressLine { visible: scope.isBusy; width: parent.width; height: 8; progress: scope.progress.progress ?? 0 }
                    Item {
                        visible: scope.isBusy
                        width: parent.width
                        height: 20
                        Label {
                            width: parent.width - 48
                            wrapMode: Text.NoWrap
                            elide: Text.ElideRight
                            text: scope.stepText
                        }
                        Label { text: `${Math.round((scope.progress.progress ?? 0) * 100)}%`; horizontalAlignment: Text.AlignRight; color: Theme.text }
                    }
                    Label { visible: scope.isBusy; text: Translations.t.setupCanClose; font.pixelSize: 11 }

                    // After.
                    Row {
                        visible: root.isDone
                        spacing: 8
                        Glyph { name: "check"; color: Theme.accentText }
                        Label { width: implicitWidth; color: Theme.text; text: root.app ? Translations.t.setupInMenu : Translations.t.setupDone }
                    }

                    // What went wrong, or what does not let it be installed.
                    Label {
                        visible: text !== ""
                        color: Theme.warning
                        text: root.hasFailed ? Translations.t.setupFailed
                            : ({ broken: Translations.t.setupBroken, machine: Translations.t.setupMachine, removes: Translations.t.setupRemoves, missing: Translations.t.setupMissing, refused: Translations.t.setupRefused, offline: Translations.t.setupOffline, flatpak: Translations.t.setupNoFlatpak })[root.problem] ?? ""
                    }
                    Label {
                        visible: text !== ""
                        maximumLineCount: 8
                        elide: Text.ElideRight
                        color: Theme.text
                        text: (root.hasFailed ? scope.progress.errors : root.about.details)?.join(root.problem === "removes" ? ", " : "\n") ?? ""
                    }
                    Label { visible: root.problem !== ""; text: Translations.t.setupNothingChanged }
                    // A failure does not undo what was brought for it.
                    Label {
                        readonly property string added: root.few(scope.progress.added)
                        readonly property string updated: root.few(scope.progress.updated)
                        visible: root.hasFailed
                        text: [added ? Translations.t.setupAddedStays.arg(added) : "", updated ? Translations.t.setupUpdatedStays.arg(updated) : ""].filter(line => line).join("\n")
                            || Translations.t.setupNothingElse
                    }

                    Row {
                        anchors.right: parent.right
                        spacing: 6
                        ShellButton {
                            visible: root.isDone && scope.isFile
                            height: 34
                            enabled: !root.isInTrash
                            textColor: enabled ? Theme.text : Theme.mutedText
                            text: root.isInTrash ? Translations.t.setupInTrash : Translations.t.setupToTrash
                            onClicked: trash.exec(["gio", "trash", "--", scope.file])
                        }
                        ShellButton { height: 34; text: root.canInstall ? Translations.t.cancel : scope.isBusy ? Translations.t.setupHide : Translations.t.close; onClicked: root.close() }
                        PillButton {
                            visible: root.canInstall || root.app !== null
                            height: 34
                            radius: 17
                            isMain: true
                            text: !root.canInstall ? Translations.t.open : root.hasFailed ? Translations.t.adminTryAgain
                                : ({ update: Translations.t.setupUpdate, same: Translations.t.setupReinstall, older: Translations.t.setupInstallOlder })[root.kind] ?? Translations.t.setupInstall
                            onClicked: root.accept()
                        }
                    }
                }
            }
        }
    }
}
