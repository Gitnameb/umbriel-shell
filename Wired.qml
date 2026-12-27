pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// What connects with a cable: the network cable, and a phone that shares its internet over USB. The system gives both as Ethernet.
Singleton {
    id: root
    readonly property var devices: Networking.devices.values.filter(d => d.type === DeviceType.Wired)
    readonly property var phoneInfo: infos.instances.find(i => i.isPhone && i.modelData.connected) ?? infos.instances.find(i => i.isPhone) ?? null
    readonly property var phone: phoneInfo?.modelData ?? null
    readonly property string phoneName: phoneInfo?.product ?? ""
    readonly property bool hasPhone: phone?.connected ?? false
    readonly property var cables: devices.filter(d => !infos.instances.some(i => i.isPhone && i.modelData === d))
    readonly property var cable: cables.find(d => d.connected) ?? cables[0] ?? null
    readonly property bool hasCable: cable?.connected ?? false

    // It is also kept in its connection, so that on the next start it connects by itself only if it was not disconnected here.
    function toggle(device) {
        if (!device) {
            return;
        }
        Quickshell.execDetached(["sh", "-c", `
            profile() { nmcli -g GENERAL.CON-UUID device show "$1"; }
            if [ "$2" = off ]; then
                uuid=$(profile "$1")
                nmcli device disconnect "$1" && nmcli connection modify uuid "$uuid" connection.autoconnect no
            else
                nmcli device connect "$1" && nmcli connection modify uuid "$(profile "$1")" connection.autoconnect yes
            fi`, "sh", device.name, device.connected ? "off" : "on"]);
    }

    Variants {
        id: infos
        model: root.devices

        Scope {
            id: info
            required property var modelData
            readonly property string folder: `/sys/class/net/${modelData.name}/device`
            readonly property string driver: driverFile.text().match(/^DRIVER=(.*)$/m)?.[1] ?? ""
            readonly property string product: productFile.text().trim()
            // USB network adapters can use the same drivers as phones, but their address is given by the maker. Phones make theirs
            // up, and the second bit of the address tells it.
            readonly property bool isPhone: ["rndis_host", "ipheth"].includes(driver)
                || ["cdc_ncm", "cdc_ether"].includes(driver) && (parseInt(modelData.address.slice(0, 2), 16) & 2) !== 0

            FileView { id: driverFile; path: `${info.folder}/uevent`; blockLoading: true; printErrors: false }
            FileView { id: productFile; path: info.isPhone ? `${info.folder}/../product` : ""; blockLoading: true; printErrors: false }
        }
    }
}
