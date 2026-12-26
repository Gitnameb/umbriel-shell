import QtQuick
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Ajustes rápidos: mosaicos, brillo y sonido. Las flechas de los mosaicos abren la lista de redes o dispositivos.
Item {
    id: raiz
    property bool abierto: false
    // "", "wifi" o "bluetooth"
    property string pagina: ""
    readonly property var adaptador: Bluetooth.defaultAdapter
    readonly property var conectados: (adaptador?.devices.values ?? []).filter(d => d.connected)
    // En el mismo orden que Textos.t.energia.
    readonly property var modos: [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]

    function abrir(cual, conTeclado) {
        pagina = cual;
        if (conTeclado) {
            atras.forceActiveFocus();
        }
    }
    function volver() {
        const mosaico = pagina === "wifi" ? mosaicoWifi : mosaicoBluetooth;
        const conTeclado = lista.activeFocus;
        pagina = "";
        if (conTeclado) {
            mosaico.enfocarFlecha();
        }
    }

    width: 320
    height: 440

    Column {
        visible: raiz.pagina === ""
        width: parent.width
        spacing: 8
        Grid {
            columns: 2
            spacing: 8
            Mosaico {
                id: mosaicoWifi
                visible: Wifi.equipo !== null
                simbolo: Wifi.simbolo
                titulo: "Wi-Fi"
                estado: !Wifi.encendido ? Textos.t.apagado : Wifi.red?.name ?? Textos.t.sinConexion
                activo: Wifi.encendido
                conFlecha: true
                onPulsado: Wifi.alternar()
                onAmpliado: conTeclado => raiz.abrir("wifi", conTeclado)
            }
            Mosaico {
                id: mosaicoBluetooth
                visible: raiz.adaptador !== null
                simbolo: "bluetooth"
                titulo: "Bluetooth"
                estado: raiz.conectados.map(d => d.name).join(", ") || (activo ? Textos.t.encendido : Textos.t.apagado)
                activo: raiz.adaptador?.enabled ?? false
                conFlecha: true
                onPulsado: raiz.adaptador.enabled = !activo
                onAmpliado: conTeclado => raiz.abrir("bluetooth", conTeclado)
            }
            Mosaico {
                simbolo: activo ? "campana-no" : "campana"
                titulo: Textos.t.noMolestar
                estado: activo ? Textos.t.encendido : Textos.t.apagado
                activo: Avisos.noMolestar
                onPulsado: Avisos.noMolestar = !Avisos.noMolestar
            }
            Mosaico {
                readonly property int actual: raiz.modos.indexOf(PowerProfiles.profile)
                simbolo: "energia"
                titulo: Textos.t.modoEnergia
                estado: Textos.t.energia[actual] ?? ""
                activo: PowerProfiles.profile !== PowerProfile.Balanced
                onPulsado: PowerProfiles.profile = raiz.modos[(actual + 1) % (PowerProfiles.hasPerformanceProfile ? 3 : 2)]
            }
        }
        Column {
            width: parent.width
            Deslizador {
                visible: Brillo.disponible
                simbolo: "sol"
                valor: Math.max(0, Brillo.valor)
                onMovido: nuevo => Brillo.poner(nuevo)
            }
            Repeater {
                model: [
                    { nodo: Pipewire.defaultAudioSink, simbolo: "volumen-2", mudo: "volumen-mudo" },
                    { nodo: Pipewire.defaultAudioSource, simbolo: "microfono", mudo: "microfono-mudo" }
                ]
                Deslizador {
                    required property var modelData
                    readonly property var audio: modelData.nodo?.audio ?? null
                    PwObjectTracker { objects: [modelData.nodo] }
                    visible: audio !== null
                    apagado: audio?.muted ?? false
                    simbolo: apagado ? modelData.mudo : modelData.simbolo
                    valor: Math.min(1, audio?.volume ?? 0)
                    onMovido: nuevo => audio.volume = nuevo
                    onIconoPulsado: audio.muted = !audio.muted
                }
            }
        }
    }
    FocusScope {
        id: lista
        visible: raiz.pagina !== ""
        anchors.fill: parent
        Boton {
            id: atras
            enfocable: true
            simbolo: "atras"
            texto: raiz.pagina === "wifi" ? "Wi-Fi" : "Bluetooth"
            onPulsado: raiz.volver()
        }
        ListaWifi {
            y: 36
            visible: raiz.pagina === "wifi"
            activa: visible && raiz.abierto
            ancho: raiz.width
            altoLista: 350
        }
        ListaBluetooth {
            y: 36
            visible: raiz.pagina === "bluetooth"
            activa: visible && raiz.abierto
            ancho: raiz.width
            altoLista: 320
        }
    }
}
