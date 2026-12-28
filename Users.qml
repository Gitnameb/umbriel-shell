pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The people with an account in this computer: { id, name }.
Singleton {
    readonly property var all: file.text().split("\n").map(line => line.split(":"))
        .filter(([id, , uid, , , , program]) => uid >= 1000 && uid < 60000 && !/\/(nologin|false)$/.test(program))
        .map(([id, , , , details]) => ({ id, name: details.split(",")[0] || id }))
    readonly property string own: name(Quickshell.env("USER") ?? "")

    function name(id) {
        return all.find(u => u.id === id)?.name ?? id;
    }
    FileView { id: file; path: "/etc/passwd"; blockLoading: true }
}
