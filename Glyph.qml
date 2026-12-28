import QtQuick
import QtQuick.Shapes

// The shell's own icons, drawn with strokes so they can take any color. They do not depend on the icon theme.
Item {
    id: root
    property string name: ""
    property color color: Theme.text
    property int size: 18

    readonly property string speaker: "M3.5 9.5h3.5l5-4.5v14l-5-4.5h-3.5z"
    readonly property string microphone: "M12 3a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0v-5a3 3 0 0 1 3-3z M6 11a6 6 0 0 0 12 0 M12 17v4"
    readonly property string bell: "M6 10a6 6 0 0 1 12 0c0 5 2 6.5 2 6.5h-16s2 -1.5 2 -6.5z M10 20.2a2.3 2.3 0 0 0 4 0"
    readonly property string loop: "M5 11.500v-1.500a3 3 0 0 1 3 -3h11 M16 4l3 3l-3 3 M19 12.500v1.500a3 3 0 0 1 -3 3h-11 M8 20l-3 -3l3 -3"
    readonly property string slash: " M4 4l16 16"
    readonly property var waves: ["M12 19h0.01", "M8.8 15.4a4.5 4.5 0 0 1 6.4 0", "M5.8 12a8.8 8.8 0 0 1 12.4 0", "M2.8 8.6a13 13 0 0 1 18.4 0"]
    // Each icon: the part in full color and, optionally, the dimmed part and the filled one.
    readonly property var drawings: ({
        "volume-0": [speaker],
        "volume-1": [speaker + " M15.5 9.2a4 4 0 0 1 0 5.6"],
        "volume-2": [speaker + " M15.5 9.2a4 4 0 0 1 0 5.6 M18.3 6.4a8 8 0 0 1 0 11.2"],
        "volume-off": [speaker + " M16 9.5l5 5 M21 9.5l-5 5"],
        "microphone": [microphone],
        "microphone-off": [microphone + slash],
        "wifi-0": [waves[0], waves.slice(1).join(" ")],
        "wifi-1": [waves.slice(0, 2).join(" "), waves.slice(2).join(" ")],
        "wifi-2": [waves.slice(0, 3).join(" "), waves[3]],
        "wifi-3": [waves.join(" ")],
        "wifi-off": [waves.join(" ") + slash],
        "ethernet": ["M3.5 5h17v14h-4v-3h-9v3h-4z M8 5v4 M12 5v4 M16 5v4"],
        "usb": ["M12 20v-15.500 M9.500 6.500l2.500 -3l2.500 3 M12 16.500l-5 -3v-3.500 M12 14l5 -3v-3 M5.500 8.500h3v2h-3z M15.500 6h3v2h-3z M10.500 20a1.500 1.500 0 1 0 3 0a1.500 1.500 0 1 0 -3 0"],
        "bluetooth": ["M7 7.5l10 9l-5 4.5v-18l5 4.5l-10 9"],
        "apps": ["M4.5 4.5h5.5v5.5h-5.5z M14 4.5h5.5v5.5h-5.5z M4.5 14h5.5v5.5h-5.5z M14 14h5.5v5.5h-5.5z"],
        "calendar": ["M4.5 6h15v13.5h-15z M4.5 10.5h15 M8.5 3.5v4 M15.5 3.5v4"],
        "bell": [bell],
        "bell-off": [bell + slash],
        "close": ["M7 7l10 10 M17 7l-10 10"],
        "log-out": ["M14 4h-8v16h8 M10.5 12h9.5 M16.5 8.5l3.5 3.5l-3.5 3.5"],
        "restart": ["M19.5 12a7.5 7.5 0 1 1 -2.2 -5.3l2.2 2.2 M19.5 4v4.9h-4.9"],
        "power": ["M12 3v8 M7 6.2a8 8 0 1 0 10 0"],
        "chevron-down": ["M6 9.5l6 6l6-6"],
        "chevron-up": ["M6 14.5l6-6l6 6"],
        "chevron-left": ["M14.5 6l-6 6l6 6"],
        "chevron-right": ["M9.5 6l6 6l-6 6"],
        "traffic": ["M8 19.500v-15 M4 8.500l4 -4l4 4 M16 4.500v15 M12 15.500l4 4l4 -4"],
        "gauge": ["M5.600 18.400a9 9 0 1 1 12.800 0 M12 12.500l3.800 -3.800 M12 12.500h0.01"],
        "memory": ["M3.500 7.500h17v8.500h-17z M7 16v2.500 M10.300 16v2.500 M13.700 16v2.500 M17 16v2.500 M8 10.500v2.500 M12 10.500v2.500 M16 10.500v2.500"],
        "camera": ["M3.500 7h11.500v10h-11.500z M15 11l5.500 -3v8l-5.500 -3"],
        "screen": ["M3.500 5h17v11h-17z M9 20h6 M12 13.500v-5 M9.800 10.500l2.200 -2.200l2.200 2.200"],
        "location": ["M12 21c-4 -4.500 -6 -7.500 -6 -10.800a6 6 0 0 1 12 0c0 3.300 -2 6.300 -6 10.800z M12 8a2.200 2.200 0 1 1 0 4.400a2.200 2.200 0 0 1 0 -4.400"],
        "gear": ["M18.70 10.36L21.20 10.61L21.20 13.39L18.70 13.64L17.90 15.58L19.48 17.52L17.52 19.48L15.58 17.90L13.64 18.70L13.39 21.20L10.61 21.20L10.36 18.70L8.42 17.90L6.48 19.48L4.52 17.52L6.10 15.58L5.30 13.64L2.80 13.39L2.80 10.61L5.30 10.36L6.10 8.42L4.52 6.48L6.48 4.52L8.42 6.10L10.36 5.30L10.61 2.80L13.39 2.80L13.64 5.30L15.58 6.10L17.52 4.52L19.48 6.48L17.90 8.42z M12 9a3 3 0 1 1 0 6a3 3 0 0 1 0 -6"],
        "hotspot": ["M12 11.5a1.5 1.5 0 1 1 0 3a1.5 1.5 0 0 1 0 -3 M8.5 16.5a5 5 0 1 1 7 0 M5.8 19.2a8.8 8.8 0 1 1 12.4 0"],
        "moon": ["M19.5 14.5a8 8 0 1 1 -10 -10a6.5 6.5 0 0 0 10 10z"],
        "cpu": ["M6.5 6.5h11v11h-11z M10 10h4v4h-4z M9.5 3.5v3 M14.5 3.5v3 M9.5 17.5v3 M14.5 17.5v3 M3.5 9.5h3 M3.5 14.5h3 M17.5 9.5h3 M17.5 14.5h3"],
        "gpu": ["M3.5 4.5v15 M3.5 7h17v9.5h-17 M7 16.5v2.5 M11 16.5v2.5 M14.5 9a2.75 2.75 0 1 1 0 5.5a2.75 2.75 0 0 1 0 -5.5 M7 10v3.5"],
        "palette": ["M12 3.5a8.5 8.5 0 0 0 0 17c1.3 0 1.9 -.9 1.6 -2c-.4 -1.5 .4 -2.8 2 -2.8h2.2c1.6 0 2.7 -1.2 2.7 -3.2c0 -5 -3.8 -9 -8.5 -9z M8 11.2v.6 M11 7.7v.6 M15.5 8.7v.6"],
        "transparency": ["M12 3.5c3.5 4 6 7 6 10.5a6 6 0 0 1 -12 0c0 -3.500 2.500 -6.500 6 -10.500z M9 14.500a3 3 0 0 0 3 3"],
        "blur": ["M5.4 6a.6 .6 0 1 0 1.2 0a.6 .6 0 1 0 -1.2 0 M5.4 12a.6 .6 0 1 0 1.2 0a.6 .6 0 1 0 -1.2 0 M5.4 18a.6 .6 0 1 0 1.2 0a.6 .6 0 1 0 -1.2 0 M11.4 6a.6 .6 0 1 0 1.2 0a.6 .6 0 1 0 -1.2 0 M11.4 12a.6 .6 0 1 0 1.2 0a.6 .6 0 1 0 -1.2 0 M11.4 18a.6 .6 0 1 0 1.2 0a.6 .6 0 1 0 -1.2 0 M17.4 6a.6 .6 0 1 0 1.2 0a.6 .6 0 1 0 -1.2 0 M17.4 12a.6 .6 0 1 0 1.2 0a.6 .6 0 1 0 -1.2 0 M17.4 18a.6 .6 0 1 0 1.2 0a.6 .6 0 1 0 -1.2 0"],
        "bar": ["M3.5 5h17v14h-17z M7 15.500h10"],
        "window": ["M3.5 5h17v14h-17z M3.5 9h17"],
        "window-buttons": ["M3.5 5h17v14h-17z M10 8.500h0.01 M13.500 8.500h0.01 M17 8.500h0.01"],
        "stacking": ["M8 15.500h-4.500v-11h11.500v3.500 M8 8h12.500v11.500h-12.500z"],
        "dwindle": ["M3.500 5h17v14h-17z M10.500 5v14 M10.500 11.500h10 M15.500 11.500v7.500"],
        "master": ["M3.500 5h17v14h-17z M13.500 5v14 M13.500 12h7", "", "M3.500 5h10v14h-10z"],
        "scrolling": ["M8 5h8v14h-8z M2.500 5h2v14h-2 M21.500 5h-2v14h2"],
        "minimize": ["M5 12h14"],
        "maximize": ["M3.500 5h17v14h-17z M7.500 11.500v-3h3.500 M16.500 12.500v3h-3.500"],
        "unmaximize": ["M3.500 5h17v14h-17z M10.500 8.500v2.500h-3.500 M13.500 15.500v-2.500h3.500"],
        "fullscreen": ["M3.500 4.500h17v11.500h-17z M9 20h6", "", "M3.500 4.500h17v11.500h-17z"],
        "exit-fullscreen": ["M9 4.500v4.500h-4.500 M15 4.500v4.500h4.500 M19.500 15h-4.500v4.500 M4.500 15h4.500v4.500"],
        "float": ["M3.500 5h17v14h-17z", "", "M12 11.500h5.500v4.500h-5.500z"],
        "tile": ["M3.500 5h17v14h-17z M12 5v14 M12 12h8.500"],
        "fixed-resolution": ["M3.500 8.500v-4h4 M16.500 4.500h4v4 M20.500 15.500v4h-4 M7.500 19.500h-4v-4", "", "M7.500 8.500h9v7h-9z"],
        "fixed-resolution-off": ["M16.500 4.500h4v4 M7.500 19.500h-4v-4 M4 4l16 16", "", "M10.700 8.500h5.800v5.800z M7.500 9.700v5.800h5.800z"],
        "automatic": ["M6.500 18.500l5.500 -13l5.500 13 M8.500 14h7"],
        "title-bar": ["M3.500 5h17v14h-17z", "", "M3.500 5h17v5h-17z"],
        "no-title-bar": ["M3.500 5h17v14h-17z"],
        "place-center": ["M3.500 5h17v14h-17z", "", "M9 9.75h6v4.500h-6z"],
        "place-top-left": ["M3.500 5h17v14h-17z", "", "M5.5 7h6v4.500h-6z"],
        "place-top-right": ["M3.500 5h17v14h-17z", "", "M12.5 7h6v4.500h-6z"],
        "place-bottom-left": ["M3.500 5h17v14h-17z", "", "M5.5 12.5h6v4.500h-6z"],
        "place-bottom-right": ["M3.500 5h17v14h-17z", "", "M12.5 12.5h6v4.500h-6z"],
        "new-window": ["M20.500 11v-6h-17v14h8 M3.500 9h17 M17.500 14v6.500 M14.250 17.250h6.500"],
        "private-window": ["M3.500 11.500h17 M6.500 11.500l1.700 -7h7.600l1.700 7 M4.400 17a2.700 2.700 0 1 0 5.400 0a2.700 2.700 0 1 0 -5.400 0 M14.200 17a2.700 2.700 0 1 0 5.400 0a2.700 2.700 0 1 0 -5.400 0 M9.800 16.500h4.400"],
        "open": ["M13.500 4.500h6v6 M19.500 4.500l-8 8 M17 14.500v5h-12.500v-12.500h5"],
        "gap": ["M4 5h5v14h-5z M15 5h5v14h-5z M12 9v6"],
        "corner": ["M5 19v-6a8 8 0 0 1 8 -8h6"],
        "border": ["M4.5 4.5h15v15h-15z", "M8.500 8.500h7v7h-7z"],
        "clock": ["M12 3.5a8.5 8.5 0 1 1 0 17a8.5 8.5 0 0 1 0 -17 M12 7.500v4.500l3 2"],
        "info": ["M12 3.5a8.5 8.5 0 1 1 0 17a8.5 8.5 0 0 1 0 -17 M12 11.200v5 M12 7.800h0.01"],
        "virtual-screen": ["M12 16.500h-8.500v-11.500h17v4 M8 20h4.500 M15.500 12.500h5v8.500h-5z"],
        "qr-code": ["M4.500 4.500h5.500v5.500h-5.500z M14 4.500h5.500v5.500h-5.500z M4.500 14h5.500v5.500h-5.500z M14 14h2 M19.500 14v2 M14 17.500v2 M17.500 19.500h2 M17 17h.01"],
        "check": ["M5 12.5l4.5 4.5l9.5 -10"],
        "plus": ["M12 5v14 M5 12h14"],
        "plug": ["M8 3.5v5 M16 3.5v5 M6 8.5h12v3a6 6 0 0 1 -12 0z M12 17.5v3.5"],
        "save": ["M4.500 4.500h11.500l3.500 3.500v11.500h-15z M8 8.500h4.500 M8 19.500v-6h8v6"],
        "border-subtle": ["", "M8 7h8a5 5 0 0 1 0 10h-8a5 5 0 0 1 0 -10z"],
        "border-glass": ["M3 13v-1a5 5 0 0 1 5 -5h6 M21 11v1a5 5 0 0 1 -5 5h-6", "M8 7h8a5 5 0 0 1 0 10h-8a5 5 0 0 1 0 -10z"],
        "border-accent": ["M8 7h8a5 5 0 0 1 0 10h-8a5 5 0 0 1 0 -10z"],
        "bar-full": ["M3.500 5h17v14h-17z M3.500 9.500h17"],
        "bar-floating": ["M3.500 5h17v14h-17z M7 9h10"],
        "bar-islands": ["M3.500 5h17v14h-17z M6.700 9h1.300 M11.350 9h1.300 M16 9h1.300"],
        "trash": ["M5 7h14 M9.5 7v-2.5h5v2.5 M7 7l0.8 12.5h8.4l0.8 -12.5 M10.5 10.5v5.5 M13.5 10.5v5.5"],
        "headphones": ["M4.5 15v-2.5a7.5 7.5 0 0 1 15 0v2.5 M4.5 14h3v6h-3z M16.5 14h3v6h-3z"],
        "speaker": ["M6.5 3.5h11v17h-11z M12 11a3 3 0 1 1 0 6a3 3 0 0 1 0 -6 M12 7h0.01"],
        "gamepad": ["M8 7h8a5 5 0 0 1 5 5v3a2.6 2.6 0 0 1 -4.9 1.2l-1.1 -1.7h-6l-1.1 1.7a2.6 2.6 0 0 1 -4.9 -1.2v-3a5 5 0 0 1 5 -5z M7 11h3 M8.5 9.5v3 M15.5 11h0.01"],
        "keyboard": ["M3.5 7h17v10h-17z M7 10.5h0.01 M10.3 10.5h0.01 M13.7 10.5h0.01 M17 10.5h0.01 M8.5 13.8h7"],
        "keyboard-hide": ["M3.5 4h17v9.5h-17z M7 7.200h0.01 M10.3 7.200h0.01 M13.7 7.200h0.01 M17 7.200h0.01 M9 10.300h6 M9 17.500l3 3l3 -3"],
        "backspace": ["M8.5 6h12v12h-12l-5.500 -6z M12 9.700l4.600 4.600 M16.600 9.700l-4.600 4.600"],
        "shift": ["M12 4.500l7.500 8h-4v6.500h-7v-6.500h-4z"],
        "enter": ["M19.500 6v6.500h-14.500 M9 8.500l-4 4l4 4"],
        "star": ["M12 3.800l2.500 5.300l5.800 0.750l-4.250 4l1.050 5.750l-5.100 -2.800l-5.100 2.800l1.050 -5.750l-4.250 -4l5.800 -0.750z"],
        "heart": ["M12 19.500c-5 -3.800 -8.500 -6.800 -8.500 -10.700a4.400 4.400 0 0 1 8.500 -1.500a4.400 4.400 0 0 1 8.500 1.500c0 3.900 -3.500 6.900 -8.500 10.700z"],
        "home": ["M4 11.500l8 -7.500l8 7.500 M6 10v10h12v-10 M10 20v-5.500h4v5.500"],
        "briefcase": ["M3.500 8h17v11.500h-17z M9 8v-3.500h6v3.500 M3.500 13h17"],
        "book": ["M12 6.500c-2 -1.500 -5 -2 -8.500 -2v13.500c3.500 0 6.500 0.500 8.500 2c2 -1.500 5 -2 8.500 -2v-13.500c-3.500 0 -6.500 0.500 -8.500 2z M12 6.500v13.500"],
        "wrench": ["M19.800 7.200l-3.300 3.300l-3 -3l3.300 -3.300a5 5 0 0 0 -6.300 6.500l-6.300 6.300a2.100 2.100 0 0 0 3 3l6.300 -6.300a5 5 0 0 0 6.300 -6.500z"],
        "document": ["M6 3.500h8l4 4v13h-12z M9.500 12h5 M9.500 16h5"],
        "code": ["M8 7.500l-4.500 4.500l4.500 4.500 M16 7.500l4.500 4.500l-4.500 4.500 M13.500 5.500l-3 13"],
        "more": ["M6 12h0.01 M12 12h0.01 M18 12h0.01"],
        "globe": ["M12 3.5a8.5 8.5 0 1 1 0 17a8.5 8.5 0 0 1 0 -17 M3.500 12h17 M12 3.500c5 4.500 5 12.500 0 17c-5 -4.500 -5 -12.500 0 -17"],
        "offline": ["M11.500 19a8 8 0 1 1 7.500 -7.500 M3 11h16 M11 3c-4 4.500 -4 11.500 0 16 M11 3c2.200 2.400 3.200 5.200 3.200 8 M15.500 15.500l5.500 5.500 M21 15.500l-5.500 5.500"],
        "mouse": ["M12 3.5a5 5 0 0 1 5 5v7a5 5 0 0 1 -10 0v-7a5 5 0 0 1 5 -5z M12 7v3"],
        "phone": ["M7.5 3.5h9v17h-9z M11 17.5h2"],
        "computer": ["M3.5 5h17v11h-17z M9 20h6 M12 16v4"],
        "sun": ["M12 8a4 4 0 1 1 0 8a4 4 0 0 1 0 -8 M12 2.5v2 M12 19.5v2 M2.5 12h2 M19.5 12h2 M5.3 5.3l1.4 1.4 M17.3 17.3l1.4 1.4 M5.3 18.7l1.4 -1.4 M17.3 6.7l1.4 -1.4"],
        "music": ["M9 17.500a2.500 2.500 0 1 1 -5 0a2.500 2.500 0 0 1 5 0v-11.500l10.500 -2v11.500a2.500 2.500 0 1 1 -5 0a2.500 2.500 0 0 1 5 0"],
        "play": ["M8 5.500l10.500 6.500l-10.500 6.500z"],
        "pause": ["M8.500 6v12 M15.500 6v12"],
        "stop": ["M7 7h10v10h-10z"],
        "next": ["M6 6l9 6l-9 6z M18.500 6v12"],
        "previous": ["M18 6l-9 6l9 6z M5.500 6v12"],
        "shuffle": ["M4 7.500h3l9 9h4 M4 16.500h3l2.500 -2.500 M13.500 10l2.500 -2.500h4 M17.500 5l2.500 2.500l-2.500 2.500 M17.500 14l2.500 2.500l-2.500 2.500"],
        "repeat": [loop],
        "repeat-one": [loop + " M12 10.300v3.400"],
        "clipboard": ["M8.500 5.500h-3v15h13v-15h-3 M8.500 3.500h7v4h-7z"],
        "image": ["M3.500 5h17v14h-17z M4 17.500l5 -5.500l4 4l2.500 -2.500l4.500 4.500 M15.500 9.300h0.01"],
        "folder": ["M3.500 5.500h6l2 2.500h9v11h-17z"],
        "bolt": ["M13 3l-8 11h6l-1 7l8 -11h-6z"],
        "lock": ["M6 11h12v9h-12z M8.5 11v-3a3.5 3.5 0 0 1 7 0v3"]
    })
    // "battery-73" or "battery-plugged-73": as full as the number says, and with a bolt instead of its tip while plugged in.
    function battery(name) {
        const parts = name.split("-");
        const plugged = parts[1] === "plugged";
        const level = Math.max(0, Math.min(100, Number(parts[parts.length - 1])));
        const width = plugged ? 13 : 17;
        const corner = "a1.500 1.500 0 0 1 ";
        const body = `M4 7.500h${width - 3}${corner}1.500 1.500v6${corner}-1.500 1.500h-${width - 3}${corner}-1.500 -1.500v-6${corner}1.500 -1.500z`;
        // Never so thin that it cannot be seen.
        const filled = level > 0 ? Math.max(1.5, (width - 4) * level / 100).toFixed(2) : 0;
        return [body + (plugged ? " M20.300 7l-2.300 5h3.500l-2.300 5" : " M22 11v2"), "", filled > 0 ? `M4.500 9.500h${filled}v5h-${filled}z` : ""];
    }
    readonly property var drawing: name.startsWith("battery-") ? battery(name) : drawings[name] ?? []

    implicitWidth: size
    implicitHeight: size

    component Stroke: ShapePath {
        property alias pathData: line.path
        fillColor: "transparent"
        strokeWidth: 1.9
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathSvg { id: line }
    }
    // Only once it has something to draw: one that starts empty may never show inside a layer, such as with TextShadow.qml.
    Loader {
        active: root.drawing.length > 0
        sourceComponent: Shape {
            width: 24
            height: 24
            scale: root.size / 24
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            Stroke { strokeColor: root.color; pathData: root.drawing[0] ?? "" }
            Stroke { strokeColor: Qt.alpha(root.color, 0.3); pathData: root.drawing[1] ?? "" }
            Stroke { strokeColor: "transparent"; fillColor: root.color; pathData: root.drawing[2] ?? "" }
        }
    }
}
