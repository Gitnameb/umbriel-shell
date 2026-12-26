pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Logo de la distribución: el que declare os-release o, si no lo hace, el instalado con el nombre habitual.
Singleton {
    readonly property string logo: {
        const datos = archivo.text();
        const valor = clave => datos.match(new RegExp(`^${clave}="?([^"\\n]*)`, "m"))?.[1] ?? "";
        const id = valor("ID");
        for (const nombre of [valor("LOGO"), `${id}-logo`, `distributor-logo-${id}`, "distributor-logo"]) {
            const ruta = nombre === "" ? "" : Quickshell.iconPath(nombre, true);
            if (ruta !== "") {
                return ruta;
            }
        }
        return "";
    }

    FileView {
        id: archivo
        path: "/etc/os-release"
        blockLoading: true
    }
}
