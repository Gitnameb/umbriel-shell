pragma Singleton
import QtQuick
import Quickshell

// The shell's own texts, in the system language (English when there is no translation). Application options are not
// here: they are shown as each application provides them. To add a language, add another list with the same keys.
Singleton {
    readonly property var languages: ({
        en: {
            applications: "Applications", search: "Search applications",
            stacking: "Stacking", dwindle: "Dwindle", master: "Master", scrolling: "Scrolling",
            volume: "Volume", microphone: "Microphone", muted: "Muted",
            lowBattery: "Low battery", audioOutput: "Sound output", audioInput: "Sound input", brightness: "Brightness",
            logOut: "Log out", restart: "Restart", shutDown: "Shut down", confirm: "%1? Click again",
            connect: "Connect", connected: "Connected", disconnect: "Disconnect", connecting: "Connecting…", notConnected: "Not connected",
            searchingNetworks: "Searching for networks…", networkOptions: "Network", isOff: "%1 is off",
            password: "Password", connectionFailed: "Could not connect. Check the password.", cancel: "Cancel",
            cableUnplugged: "Cable unplugged",
            processor: "Processor", graphics: "Graphics", temperature: "Temperature", load: "Load", memory: "Memory", fan: "Fan",
            tooHot: "Too hot: %1 °C", heatLimit: "At %1 °C it slows down to protect itself. Check the fans and the dust.",
            appearance: "Appearance", appearanceStatus: "Color, effects", accentFromWallpaper: "Color from the wallpaper", transparency: "Transparency", blur: "Blur",
            showWallpaperBehind: "Show only the wallpaper", showWindowsBehind: "Show what is behind",
            nightLight: "Night light", nightLightFailed: "Not possible on this screen", intensity: "Intensity", manual: "Manual",
            sunsetToSunrise: "From sunset to sunrise", customHours: "Custom hours", startHour: "Start", endHour: "End",
            hotspot: "Hotspot", hotspotFailed: "Could not turn it on",
            hotspotCutsInternet: "This computer gets its internet over Wi-Fi. Turning this on disconnects it, and there will be no internet to share without a cable.",
            hotspotCutsWifi: "Turning this on disconnects the Wi-Fi. The internet of the cable will be shared.",
            hotspotSharesCable: "Shares the internet of the cable.", hotspotNoInternet: "Without a cable there is no internet to share, but devices can connect to this computer.",
            keyboard: "Keyboard", addLayout: "Add layout", searchLayouts: "Search language",
            forget: "Forget", clickAgain: "Click again", saved: "Saved", deviceOptions: "Device",
            pairDevice: "Pair new device", receive: "Receive", receiving: "Receiving %1%", open: "Open", fileReceived: "File received", fileNotReceived: "File not received",
            pair: "Pair", pairing: "Pairing…",
            pairingPrompts: {
                confirm: "Does the device show this same code?", display: "Type this code on the device and press Enter",
                pin: "Type the PIN of the device. It is often 0000 or 1234.", passkey: "Type the code shown on the device",
                authorize: "Wants to pair with this computer", file: "Wants to send you a file", done: "Paired", failed: "Could not pair"
            },
            noDevices: "No saved devices", connectAutomatically: "Connect automatically", name: "Name",
            thisComputer: "This computer", visibleToOthers: "Visible to other devices", visibleFor: "Visible for", always: "Always",
            searchingDevices: "Searching for devices…",
            today: "Today", on: "On", off: "Off", powerMode: "Power mode",
            powerProfiles: ["Power saver", "Balanced", "Performance"],
            calendar: "Calendar", notifications: "Notifications", noNotifications: "No notifications", doNotDisturb: "Do not disturb", clearAll: "Clear all",
            openAgain: "Open again", restore: "Restore", minimize: "Minimize",
            maximize: "Maximize", unmaximize: "Unmaximize",
            fullscreen: "Fullscreen", exitFullscreen: "Exit fullscreen",
            float: "Float", tile: "Tile",
            fixedResolution: "Fixed resolution", turnOffFixedResolution: "Turn off fixed resolution",
            moveToWorkspace: "Move to workspace", close: "Close"
        },
        es: {
            applications: "Aplicaciones", search: "Buscar aplicaciones",
            stacking: "Flotante", dwindle: "Mosaico", master: "Principal", scrolling: "Tira",
            volume: "Volumen", microphone: "Micrófono", muted: "Silenciado",
            lowBattery: "Batería baja", audioOutput: "Salida de sonido", audioInput: "Entrada de sonido", brightness: "Brillo",
            logOut: "Cerrar sesión", restart: "Reiniciar", shutDown: "Apagar", confirm: "¿%1? Pulsa otra vez",
            connect: "Conectar", connected: "Conectado", disconnect: "Desconectar", connecting: "Conectando…", notConnected: "Sin conexión",
            searchingNetworks: "Buscando redes…", networkOptions: "Red", isOff: "%1 está apagado",
            password: "Contraseña", connectionFailed: "No se pudo conectar. Revisa la contraseña.", cancel: "Cancelar",
            cableUnplugged: "Cable desconectado",
            processor: "Procesador", graphics: "Gráfica", temperature: "Temperatura", load: "Uso", memory: "Memoria", fan: "Ventilador",
            tooHot: "Demasiado calor: %1 °C", heatLimit: "A %1 °C baja su velocidad para protegerse. Revisa los ventiladores y el polvo.",
            appearance: "Apariencia", appearanceStatus: "Color, efectos", accentFromWallpaper: "Color del fondo de pantalla", transparency: "Transparencia", blur: "Desenfoque",
            showWallpaperBehind: "Mostrar solo el fondo", showWindowsBehind: "Mostrar lo que hay detrás",
            nightLight: "Luz nocturna", nightLightFailed: "No es posible en esta pantalla", intensity: "Intensidad", manual: "Manual",
            sunsetToSunrise: "Del atardecer al amanecer", customHours: "Horario propio", startHour: "Inicio", endHour: "Fin",
            hotspot: "Hotspot", hotspotFailed: "No se pudo encender",
            hotspotCutsInternet: "Este equipo tiene internet por wifi. Al encenderlo se desconecta, y sin cable no habrá internet que compartir.",
            hotspotCutsWifi: "Al encenderlo se desconecta el wifi. Se compartirá el internet del cable.",
            hotspotSharesCable: "Comparte el internet del cable.", hotspotNoInternet: "Sin cable no hay internet que compartir, pero otros dispositivos pueden conectarse a este equipo.",
            keyboard: "Teclado", addLayout: "Añadir distribución", searchLayouts: "Buscar idioma",
            forget: "Olvidar", clickAgain: "Pulsa otra vez", saved: "Guardado", deviceOptions: "Dispositivo",
            pairDevice: "Vincular dispositivo", receive: "Recibir", receiving: "Recibiendo %1 %", open: "Abrir", fileReceived: "Archivo recibido", fileNotReceived: "No se recibió el archivo",
            pair: "Vincular", pairing: "Vinculando…",
            pairingPrompts: {
                confirm: "¿El dispositivo muestra este mismo código?", display: "Escribe este código en el dispositivo y pulsa Enter",
                pin: "Escribe el PIN del dispositivo. Suele ser 0000 o 1234.", passkey: "Escribe el código que muestra el dispositivo",
                authorize: "Quiere vincularse con este equipo", file: "Quiere enviarte un archivo", done: "Vinculado", failed: "No se pudo vincular"
            },
            noDevices: "No hay dispositivos guardados", connectAutomatically: "Conectar automáticamente", name: "Nombre",
            thisComputer: "Este equipo", visibleToOthers: "Visible para otros dispositivos", visibleFor: "Visible durante", always: "Siempre",
            searchingDevices: "Buscando dispositivos…",
            today: "Hoy", on: "Activado", off: "Desactivado", powerMode: "Energía",
            powerProfiles: ["Ahorro", "Equilibrado", "Rendimiento"],
            calendar: "Calendario", notifications: "Notificaciones", noNotifications: "No hay notificaciones", doNotDisturb: "No molestar", clearAll: "Borrar todo",
            openAgain: "Abrir otra vez", restore: "Mostrar", minimize: "Minimizar",
            maximize: "Maximizar", unmaximize: "Quitar maximizado",
            fullscreen: "Pantalla completa", exitFullscreen: "Salir de pantalla completa",
            float: "Flotar", tile: "Volver al mosaico",
            fixedResolution: "Resolución fija", turnOffFixedResolution: "Quitar resolución fija",
            moveToWorkspace: "Mover al escritorio", close: "Cerrar"
        }
    })
    readonly property var t: languages[Qt.locale().name.split("_")[0]] ?? languages.en

    function size(bytes) {
        return bytes > 0 ? Qt.locale().formattedDataSize(bytes, 1, Locale.DataSizeSIFormat) : "";
    }
}
