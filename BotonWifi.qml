import QtQuick
import Quickshell
import Quickshell.Networking

// Wifi: el icono muestra la señal y el menú, las redes cercanas.
Boton {
    id: raiz
    readonly property var equipo: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var red: equipo?.networks.values.find(r => r.connected) ?? null
    readonly property bool encendido: Networking.wifiEnabled && Networking.wifiHardwareEnabled
    // Por niveles, para que la lista no baile con cada cambio pequeño de señal.
    readonly property var redes: [...(equipo?.networks.values ?? [])].filter(r => r.name !== "").sort((a, b) =>
        b.connected - a.connected || b.known - a.known || nivel(b) - nivel(a) || a.name.localeCompare(b.name))
    // La red a la que se intenta conectar, por si falla la contraseña.
    property var intento: null

    function nivel(r) {
        return r.signalStrength > 0.7 ? 3 : r.signalStrength > 0.45 ? 2 : r.signalStrength > 0.2 ? 1 : 0;
    }
    function abierta(r) {
        return r.security === WifiSecurityType.Open || r.security === WifiSecurityType.Owe;
    }
    function conClave(r) {
        return [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(r.security);
    }
    function conectar(r) {
        intento = r;
        if (r.known || abierta(r)) {
            r.connect();
        } else {
            ventanaClave.pedir(r, false);
        }
    }

    visible: equipo !== null
    simbolo: !encendido ? "wifi-no" : red ? `wifi-${nivel(red)}` : "wifi-0"
    colorTexto: red ? Tema.texto : Tema.textoSuave
    activo: menu.visible
    onPulsado: Menus.alternar(menu)

    // Solo busca redes con el menú abierto.
    Binding {
        when: raiz.equipo !== null
        target: raiz.equipo
        property: "scannerEnabled"
        value: menu.visible && raiz.encendido
    }
    Etiqueta { ancla: raiz; visible: raiz.encima && !menu.visible; texto: `Wi-Fi: ${raiz.red?.name ?? Textos.t.sinConexion}` }

    Connections {
        target: raiz.intento
        function onConnectionFailed() {
            if (raiz.conClave(raiz.intento)) {
                menu.visible = false;
                ventanaClave.pedir(raiz.intento, true);
            }
        }
        function onConnectedChanged() {
            if (raiz.intento.connected) {
                raiz.intento = null;
            }
        }
    }
    ClaveWifi {
        id: ventanaClave
        screen: raiz.QsWindow.window?.screen ?? null
        onAceptada: (red, clave) => red.connectWithPsk(clave)
    }
    MenuBarra {
        id: menu
        readonly property int ancho: 260
        ancla: raiz

        Boton {
            width: menu.ancho
            texto: raiz.encendido ? Textos.t.apagarWifi : Textos.t.encenderWifi
            onPulsado: Networking.wifiEnabled = !Networking.wifiEnabled
        }
        Rectangle { visible: raiz.encendido; width: menu.ancho; height: 1; color: Tema.resaltado }
        Boton {
            visible: raiz.encendido && raiz.redes.length === 0
            width: menu.ancho
            enabled: false
            texto: Textos.t.buscandoRedes
            colorTexto: Tema.textoSuave
        }
        ListView {
            visible: raiz.encendido && raiz.redes.length > 0
            width: menu.ancho
            height: Math.min(contentHeight, 310)
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: raiz.redes }
            delegate: Boton {
                id: fila
                required property var modelData
                width: menu.ancho
                anchoMaximo: menu.ancho - 24
                simbolo: `wifi-${raiz.nivel(modelData)}`
                texto: modelData.state === ConnectionState.Connecting ? `${modelData.name} · ${Textos.t.conectando}` : modelData.name
                // Las redes de empresa nuevas necesitan más datos que una contraseña.
                enabled: modelData.known || raiz.abierta(modelData) || raiz.conClave(modelData)
                colorTexto: modelData.connected ? Tema.acento : enabled ? Tema.texto : Tema.textoSuave
                onPulsado: {
                    if (modelData.connected) {
                        modelData.disconnect();
                    } else {
                        if (!modelData.known && !raiz.abierta(modelData)) {
                            menu.visible = false;
                        }
                        raiz.conectar(modelData);
                    }
                }
                Simbolo {
                    visible: !raiz.abierta(fila.modelData)
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    lado: 14
                    nombre: "candado"
                    color: Tema.textoSuave
                }
            }
        }
    }
}
