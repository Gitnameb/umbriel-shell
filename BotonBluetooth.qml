import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Bluetooth: azul cuando hay algo conectado. El menú conecta los dispositivos conocidos y busca otros nuevos.
Boton {
    id: raiz
    readonly property var adaptador: Bluetooth.defaultAdapter
    readonly property bool encendido: adaptador?.enabled ?? false
    readonly property var conectados: (adaptador?.devices.values ?? []).filter(d => d.connected)
    readonly property var dispositivos: [...(adaptador?.devices.values ?? [])]
        .filter(d => d.paired || d.connected || (adaptador.discovering && d.deviceName !== ""))
        .sort((a, b) => b.paired - a.paired || a.name.localeCompare(b.name))

    visible: adaptador !== null
    simbolo: "bluetooth"
    colorTexto: !encendido ? Tema.textoSuave : conectados.length > 0 ? Tema.acento : Tema.texto
    activo: menu.visible
    onPulsado: Menus.alternar(menu)

    Etiqueta {
        ancla: raiz
        visible: raiz.encima && !menu.visible
        texto: `Bluetooth: ${raiz.conectados.map(d => d.name).join(", ") || Textos.t.sinConexion}`
    }
    MenuBarra {
        id: menu
        readonly property int ancho: 260
        // Solo se detiene la búsqueda que empezó este menú.
        property bool buscando: false
        ancla: raiz
        onVisibleChanged: {
            if (!visible && buscando) {
                buscando = false;
                raiz.adaptador.discovering = false;
            }
        }

        Boton {
            width: menu.ancho
            texto: raiz.encendido ? Textos.t.apagarBluetooth : Textos.t.encenderBluetooth
            onPulsado: raiz.adaptador.enabled = !raiz.encendido
        }
        Rectangle { visible: raiz.encendido; width: menu.ancho; height: 1; color: Tema.resaltado }
        ListView {
            visible: raiz.encendido && count > 0
            width: menu.ancho
            height: Math.min(contentHeight, 310)
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: raiz.dispositivos }
            delegate: Boton {
                id: fila
                required property var modelData
                property bool emparejando: false
                readonly property bool ocupado: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
                width: menu.ancho
                anchoMaximo: menu.ancho
                texto: modelData.name + (ocupado ? ` · ${Textos.t.conectando}`
                    : modelData.connected && modelData.batteryAvailable ? ` · ${Math.round(modelData.battery * 100)}%` : "")
                colorTexto: modelData.connected ? Tema.acento : modelData.paired ? Tema.texto : Tema.textoSuave
                onPulsado: {
                    if (modelData.connected) {
                        modelData.disconnect();
                    } else if (modelData.paired) {
                        modelData.connect();
                    } else {
                        emparejando = true;
                        modelData.pair();
                    }
                }
                Connections {
                    target: fila.modelData
                    function onPairedChanged() {
                        if (fila.emparejando && fila.modelData.paired) {
                            fila.emparejando = false;
                            fila.modelData.trusted = true;
                            fila.modelData.connect();
                        }
                    }
                }
            }
        }
        Boton {
            visible: raiz.encendido
            width: menu.ancho
            texto: raiz.adaptador?.discovering ? Textos.t.buscandoDispositivos : Textos.t.buscarDispositivos
            colorTexto: Tema.textoSuave
            onPulsado: {
                menu.buscando = !raiz.adaptador.discovering;
                raiz.adaptador.discovering = menu.buscando;
            }
        }
    }
}
