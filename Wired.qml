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

    // It is also kept in its connections, so that on the next start it connects by itself only if it was not disconnected here.
    function toggle(device) {
        const network = device?.network;
        if (!network) {
            return;
        }
        const profiles = [...network.nmSettings];
        if (device.connected) {
            profiles.forEach(profile => remember(profile, false));
            device.disconnect();
        } else {
            // The last one used, which is what NetworkManager would take.
            const time = profile => Number(profile.read().connection?.timestamp ?? 0);
            const last = profiles.sort((a, b) => time(b) - time(a))[0];
            if (last) {
                remember(last, true);
                network.connectWithSettings(last);
            } else {
                network.connect();
            }
        }
    }
    function remember(profile, connects) {
        // Without it, NetworkManager takes it as true.
        if ((profile.read().connection?.autoconnect ?? true) !== connects) {
            profile.write({ connection: { autoconnect: connects } });
        }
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
