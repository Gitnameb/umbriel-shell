pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Estado y acciones del wifi, comunes a la barra y al cajón de aplicaciones.
Singleton {
    id: raiz
    readonly property var equipo: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var red: equipo?.networks.values.find(r => r.connected) ?? null
    readonly property bool encendido: Networking.wifiEnabled && Networking.wifiHardwareEnabled
    readonly property string simbolo: !encendido ? "wifi-no" : red ? `wifi-${nivel(red)}` : "wifi-0"
    // Por niveles, para que la lista no baile con cada cambio pequeño de señal.
    readonly property var redes: [...(equipo?.networks.values ?? [])].filter(r => r.name !== "").sort((a, b) =>
        b.connected - a.connected || b.known - a.known || nivel(b) - nivel(a) || a.name.localeCompare(b.name))
    // Cuántas listas hay a la vista: solo se buscan redes si hay alguna.
    property int listas: 0
    // La red a la que se intenta conectar, por si falla la contraseña.
    property var intento: null
    // Avisa de que se va a pedir una contraseña, para que se cierre lo que esté abierto.
    signal vaAPedirClave()

    function nivel(r) {
        return r.signalStrength > 0.7 ? 3 : r.signalStrength > 0.45 ? 2 : r.signalStrength > 0.2 ? 1 : 0;
    }
    function abierta(r) {
        return r.security === WifiSecurityType.Open || r.security === WifiSecurityType.Owe;
    }
    function conClave(r) {
        return [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(r.security);
    }
    function alternar() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }
    function pedirClave(r, fallida) {
        espera.red = r;
        espera.fallida = fallida;
        vaAPedirClave();
        espera.restart();
    }
    function pulsar(r) {
        if (r.connected) {
            r.disconnect();
            return;
        }
        intento = r;
        if (r.known || abierta(r)) {
            r.connect();
        } else {
            pedirClave(r, false);
        }
    }

    Binding {
        when: raiz.equipo !== null
        target: raiz.equipo
        property: "scannerEnabled"
        value: raiz.listas > 0 && raiz.encendido
    }
    Connections {
        target: raiz.intento
        function onConnectionFailed() {
            if (raiz.conClave(raiz.intento)) {
                raiz.pedirClave(raiz.intento, true);
            }
        }
        function onConnectedChanged() {
            if (raiz.intento.connected) {
                raiz.intento = null;
            }
        }
    }
    // El cajón debe soltar el teclado antes de que esta ventana lo pida.
    Timer {
        id: espera
        property var red: null
        property bool fallida: false
        interval: 100
        onTriggered: ventanaClave.pedir(red, fallida)
    }
    ClaveWifi {
        id: ventanaClave
        onAceptada: (red, clave) => red.connectWithPsk(clave)
    }
}
