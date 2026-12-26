import QtQuick
import Quickshell
import Quickshell.Networking

// Encender el wifi y elegir red.
Column {
    id: raiz
    property int ancho: 260
    property int altoLista: 310
    // Si está a la vista: mientras, se buscan redes.
    property bool activa: false

    onActivaChanged: Wifi.listas += activa ? 1 : -1
    Component.onDestruction: {
        if (activa) {
            Wifi.listas -= 1;
        }
    }
    width: ancho
    spacing: 2

    Boton {
        width: raiz.ancho
        enfocable: true
        texto: Wifi.encendido ? Textos.t.apagarWifi : Textos.t.encenderWifi
        onPulsado: Wifi.alternar()
    }
    Rectangle { visible: Wifi.encendido; width: raiz.ancho; height: 1; color: Tema.resaltado }
    Boton {
        visible: Wifi.encendido && Wifi.redes.length === 0
        width: raiz.ancho
        enabled: false
        texto: Textos.t.buscandoRedes
        colorTexto: Tema.textoSuave
    }
    ListView {
        visible: Wifi.encendido && Wifi.redes.length > 0
        width: raiz.ancho
        height: Math.min(contentHeight, raiz.altoLista)
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Wifi.redes }
        delegate: Boton {
            id: fila
            required property var modelData
            width: raiz.ancho
            anchoMaximo: raiz.ancho - 24
            enfocable: true
            simbolo: `wifi-${Wifi.nivel(modelData)}`
            texto: modelData.state === ConnectionState.Connecting ? `${modelData.name} · ${Textos.t.conectando}` : modelData.name
            // Las redes de empresa nuevas necesitan más datos que una contraseña.
            enabled: modelData.known || Wifi.abierta(modelData) || Wifi.conClave(modelData)
            colorTexto: modelData.connected ? Tema.acento : enabled ? Tema.texto : Tema.textoSuave
            onPulsado: Wifi.pulsar(modelData)
            Simbolo {
                visible: !Wifi.abierta(fila.modelData)
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                lado: 14
                nombre: "candado"
                color: Tema.textoSuave
            }
        }
    }
}
