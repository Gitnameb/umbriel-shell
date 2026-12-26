import QtQuick
import Quickshell.Networking

// Red por cable; atenuada cuando no está conectada.
Boton {
    id: raiz
    readonly property var equipo: Networking.devices.values.find(d => d.type === DeviceType.Wired) ?? null
    readonly property string estado: !equipo ? "" : equipo.connected ? `${Textos.t.conectado} · ${equipo.linkSpeed} Mb/s`
        : equipo.state === ConnectionState.Connecting ? Textos.t.conectando
        : equipo.hasLink ? Textos.t.sinConexion : Textos.t.sinCable

    visible: equipo !== null
    simbolo: "ethernet"
    colorTexto: equipo?.connected ? Tema.texto : Tema.textoSuave
    activo: menu.visible
    onPulsado: Menus.alternar(menu)

    Etiqueta { ancla: raiz; visible: raiz.encima && !menu.visible; texto: `Ethernet: ${raiz.estado}` }
    MenuBarra {
        id: menu
        ancla: raiz
        Boton {
            width: 230
            enabled: false
            texto: raiz.estado
            colorTexto: Tema.textoSuave
        }
        Boton {
            readonly property bool conectada: raiz.equipo?.connected ?? false
            visible: conectada || (raiz.equipo?.hasLink && raiz.equipo?.network) ? true : false
            width: 230
            texto: conectada ? Textos.t.desconectar : Textos.t.conectar
            onPulsado: {
                menu.visible = false;
                if (conectada) {
                    raiz.equipo.disconnect();
                } else {
                    raiz.equipo.network.connect();
                }
            }
        }
    }
}
