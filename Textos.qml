pragma Singleton
import QtQuick
import Quickshell

// Textos propios de la shell, en el idioma del sistema (inglés si no está traducido). Las opciones de las aplicaciones
// no están aquí: se muestran como las da cada una. Para añadir un idioma, basta con otra lista con las mismas claves.
Singleton {
    readonly property var idiomas: ({
        en: {
            aplicaciones: "Applications", buscar: "Search applications",
            stacking: "Stacking", dwindle: "Dwindle", master: "Master", scrolling: "Scrolling",
            volumen: "Volume", microfono: "Microphone", silencio: "Muted",
            cerrarSesion: "Log out", reiniciar: "Restart", apagar: "Shut down", confirmar: "%1? Click again",
            conectar: "Connect", conectado: "Connected", desconectar: "Disconnect", conectando: "Connecting…", sinConexion: "Not connected",
            encenderWifi: "Turn Wi-Fi on", apagarWifi: "Turn Wi-Fi off", buscandoRedes: "Searching for networks…",
            clave: "Password", claveFallida: "Could not connect. Check the password.", cancelar: "Cancel",
            sinCable: "Cable unplugged",
            encenderBluetooth: "Turn Bluetooth on", apagarBluetooth: "Turn Bluetooth off",
            buscarDispositivos: "Search for devices", buscandoDispositivos: "Searching for devices…",
            hoy: "Today", encendido: "On", apagado: "Off", modoEnergia: "Power mode",
            energia: ["Power saver", "Balanced", "Performance"],
            notificaciones: "Notifications", sinNotificaciones: "No notifications", noMolestar: "Do not disturb", borrarTodo: "Clear all",
            abrirOtra: "Open again", mostrar: "Restore", minimizar: "Minimize",
            maximizar: "Maximize", desmaximizar: "Unmaximize",
            pantallaCompleta: "Fullscreen", salirPantallaCompleta: "Exit fullscreen",
            flotar: "Float", mosaico: "Tile",
            resolucionFija: "Fixed resolution", quitarResolucionFija: "Turn off fixed resolution",
            moverEscritorio: "Move to workspace", cerrar: "Close"
        },
        es: {
            aplicaciones: "Aplicaciones", buscar: "Buscar aplicaciones",
            stacking: "Flotante", dwindle: "Mosaico", master: "Principal", scrolling: "Tira",
            volumen: "Volumen", microfono: "Micrófono", silencio: "Silenciado",
            cerrarSesion: "Cerrar sesión", reiniciar: "Reiniciar", apagar: "Apagar", confirmar: "¿%1? Pulsa otra vez",
            conectar: "Conectar", conectado: "Conectado", desconectar: "Desconectar", conectando: "Conectando…", sinConexion: "Sin conexión",
            encenderWifi: "Encender wifi", apagarWifi: "Apagar wifi", buscandoRedes: "Buscando redes…",
            clave: "Contraseña", claveFallida: "No se pudo conectar. Revisa la contraseña.", cancelar: "Cancelar",
            sinCable: "Cable desconectado",
            encenderBluetooth: "Encender Bluetooth", apagarBluetooth: "Apagar Bluetooth",
            buscarDispositivos: "Buscar dispositivos", buscandoDispositivos: "Buscando dispositivos…",
            hoy: "Hoy", encendido: "Activado", apagado: "Desactivado", modoEnergia: "Energía",
            energia: ["Ahorro", "Equilibrado", "Rendimiento"],
            notificaciones: "Notificaciones", sinNotificaciones: "No hay notificaciones", noMolestar: "No molestar", borrarTodo: "Borrar todo",
            abrirOtra: "Abrir otra vez", mostrar: "Mostrar", minimizar: "Minimizar",
            maximizar: "Maximizar", desmaximizar: "Quitar maximizado",
            pantallaCompleta: "Pantalla completa", salirPantallaCompleta: "Salir de pantalla completa",
            flotar: "Flotar", mosaico: "Volver al mosaico",
            resolucionFija: "Resolución fija", quitarResolucionFija: "Quitar resolución fija",
            moverEscritorio: "Mover al escritorio", cerrar: "Cerrar"
        }
    })
    readonly property var t: idiomas[Qt.locale().name.split("_")[0]] ?? idiomas.en
}
