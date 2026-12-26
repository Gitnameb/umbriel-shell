import QtQuick
import Quickshell.Bluetooth

// Bluetooth: azul cuando hay algo conectado.
Boton {
    id: raiz
    readonly property var adaptador: Bluetooth.defaultAdapter
    readonly property var conectados: (adaptador?.devices.values ?? []).filter(d => d.connected)

    visible: adaptador !== null
    simbolo: "bluetooth"
    colorTexto: !adaptador?.enabled ? Tema.textoSuave : conectados.length > 0 ? Tema.acento : Tema.texto
    activo: menu.visible
    onPulsado: Menus.alternar(menu)

    Etiqueta {
        ancla: raiz
        visible: raiz.encima && !menu.visible
        texto: `Bluetooth: ${raiz.conectados.map(d => d.name).join(", ") || Textos.t.sinConexion}`
    }
    MenuBarra {
        id: menu
        ancla: raiz
        ListaBluetooth { activa: menu.visible }
    }
}
