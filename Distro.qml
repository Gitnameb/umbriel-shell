pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Name of the computer and distribution logo: the one os-release declares or, failing that, the one installed under the usual name.
Singleton {
    readonly property string hostName: hostFile.text().trim()
    readonly property string logo: {
        const info = file.text();
        const value = key => info.match(new RegExp(`^${key}="?([^"\\n]*)`, "m"))?.[1] ?? "";
        const id = value("ID");
        for (const name of [value("LOGO"), `${id}-logo`, `distributor-logo-${id}`, "distributor-logo"]) {
            const path = name === "" ? "" : Quickshell.iconPath(name, true);
            if (path !== "") {
                return path;
            }
        }
        return "";
    }

    FileView { id: hostFile; path: "/etc/hostname"; blockLoading: true }
    FileView {
        id: file
        path: "/etc/os-release"
        blockLoading: true
    }
}
