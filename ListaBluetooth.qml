import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Encender el Bluetooth, conectar los dispositivos conocidos y buscar otros nuevos.
Column {
    id: raiz
    property int ancho: 260
    property int altoLista: 310
    property bool activa: false
    // Solo se detiene la búsqueda que empezó esta lista.
    property bool buscando: false
    readonly property var adaptador: Bluetooth.defaultAdapter
    readonly property bool encendido: adaptador?.enabled ?? false
    readonly property var dispositivos: [...(adaptador?.devices.values ?? [])]
        .filter(d => d.paired || d.connected || (adaptador.discovering && d.deviceName !== ""))
        .sort((a, b) => b.paired - a.paired || a.name.localeCompare(b.name))

    onActivaChanged: {
        if (!activa && buscando) {
            buscando = false;
            adaptador.discovering = false;
        }
    }
    width: ancho
    spacing: 2

    Boton {
        width: raiz.ancho
        enfocable: true
        texto: raiz.encendido ? Textos.t.apagarBluetooth : Textos.t.encenderBluetooth
        onPulsado: raiz.adaptador.enabled = !raiz.encendido
    }
    Rectangle { visible: raiz.encendido; width: raiz.ancho; height: 1; color: Tema.resaltado }
    ListView {
        visible: raiz.encendido && count > 0
        width: raiz.ancho
        height: Math.min(contentHeight, raiz.altoLista)
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: raiz.dispositivos }
        delegate: Boton {
            id: fila
            required property var modelData
            property bool emparejando: false
            readonly property bool ocupado: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
            width: raiz.ancho
            anchoMaximo: raiz.ancho
            enfocable: true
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
        width: raiz.ancho
        enfocable: true
        texto: raiz.adaptador?.discovering ? Textos.t.buscandoDispositivos : Textos.t.buscarDispositivos
        colorTexto: Tema.textoSuave
        onPulsado: {
            raiz.buscando = !raiz.adaptador.discovering;
            raiz.adaptador.discovering = raiz.buscando;
        }
    }
}
