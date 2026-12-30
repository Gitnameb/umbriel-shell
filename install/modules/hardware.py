#!/usr/bin/env python3
"""Tells what the hardware of this computer needs installed.

    hardware.py                 shows what there is and what each thing needs; it changes nothing
    hardware.py --packages      the same, with the packages alone in the output for hardware.sh
    hardware.py --as FILE       as if this were another computer, to try it (see ../tests)

Each device has a code with its maker and model ("modalias"), and the kernel tells which driver handles it. DRIVERS tells in which
package of Debian 13 is the firmware of each driver, as in https://deb.debian.org/debian/dists/trixie/non-free-firmware/
"""
import argparse
import fnmatch
import glob
import json
import os
import re
import subprocess
import sys

DRIVERS = {
    "firmware-amd-graphics": "amdgpu radeon",
    "firmware-intel-graphics": "i915 xe",
    "firmware-nvidia-graphics": "nouveau",
    "firmware-ast": "ast",
    "firmware-iwlwifi": "iwlwifi iwl3945 iwl4965",
    "firmware-realtek": "r8169 r8152 rtl8188ee rtl8192* rtl8723* rtl8821* rtl8xxxu rtw88_* rtw89_*",
    "firmware-atheros": "ar5523 ath10k_* ath11k_* ath12k ath3k ath6kl_* wil6210",
    "firmware-ath9k-htc": "ath9k_htc",
    "firmware-mediatek": "mt76* mt79* rt2800* rt61pci rt73usb",
    "firmware-brcm80211": "brcmsmac brcmfmac",
    "firmware-libertas": "mwifiex_* mwl8k libertas_* usb8xxx btmrvl_sdio",
    "firmware-ipw2x00": "ipw2100 ipw2200",
    "firmware-zd1211": "zd1211rw",
    "atmel-firmware": "at76c50x_usb",
    "firmware-misc-nonfree": "tg3 cxgb3 cxgb4 kaweth tehuti typhoon",
    "firmware-bnx2": "bnx2",
    "firmware-bnx2x": "bnx2x",
    "firmware-intel-misc": "e100 ice",
    "firmware-sof-signed": "snd_sof_pci_* snd_sof_amd_*",
    "firmware-intel-sound": "snd_soc_avs",
}
# Files of a sensor of light, those that iio-sensor-proxy looks for.
LIGHT_SENSORS = ("in_illuminance*_input", "in_illuminance*_raw", "in_intensity_clear_raw", "scan_elements/in_intensity_both_en")
# Modems for a SIM card. NetworkManager handles them through ModemManager.
MODEMS = {"qmi_wwan", "cdc_mbim", "iosm", "mtk_t7xx", "mhi_pci_generic"}
# One driver handles the Bluetooth of every maker, and its firmware goes with the one of their Wi-Fi.
BLUETOOTH = {"8087": "firmware-iwlwifi", "0bda": "firmware-realtek", "0cf3": "firmware-atheros", "0e8d": "firmware-mediatek",
             "0a5c": "firmware-brcm80211"}
MAKERS = {"1002": "AMD", "1022": "AMD", "8086": "Intel", "8087": "Intel", "10de": "NVIDIA", "10ec": "Realtek", "0bda": "Realtek",
          "14c3": "MediaTek", "0e8d": "MediaTek", "168c": "Qualcomm Atheros", "0cf3": "Qualcomm Atheros", "17cb": "Qualcomm",
          "14e4": "Broadcom", "0a5c": "Broadcom", "1969": "Qualcomm Atheros", "11ab": "Marvell", "1b4b": "Marvell", "1814": "Ralink",
          "148f": "Ralink", "80ee": "VirtualBox", "15ad": "VMware", "1af4": "virtio", "1b36": "QEMU", "1234": "QEMU"}
SPANISH = os.environ.get("LC_ALL", os.environ.get("LANG", "")).startswith("es")


def tr(english, spanish):
    return spanish if SPANISH else english


GRAPHICS, WIFI, MOBILE, CABLE, SOUND, LIGHT, BLUETOOTH_KIND, PROCESSOR = (
    tr("Graphics", "Gráfica"), tr("Wi-Fi", "Wifi"), tr("Mobile network", "Red móvil"), tr("Cable network", "Red por cable"), tr("Sound", "Sonido"),
    tr("Light sensor", "Sensor de luz"), "Bluetooth",
    tr("Processor", "Procesador"))


def this_computer():
    def read(path):
        try:
            with open(path, encoding="utf8", errors="replace") as file:
                return file.read().strip()
        except OSError:
            return ""
    cpu = re.search(r"^vendor_id\s*:\s*(\S+)", read("/proc/cpuinfo"), re.M)
    try:
        virtual = subprocess.run(["systemd-detect-virt", "--vm", "--quiet"], check=False).returncode == 0
    except OSError:
        virtual = False
    return {
        "devices": sorted({read(path) for bus in ("pci", "usb", "sdio") for path in glob.glob(f"/sys/bus/{bus}/devices/*/modalias")} - {""}),
        "cpu": cpu.group(1) if cpu else "",
        "laptop": any(read(f"{path}/type") == "Battery" and read(f"{path}/scope") != "Device" for path in glob.glob("/sys/class/power_supply/*")),
        "light": any(glob.glob(f"/sys/bus/iio/devices/*/{name}") for name in LIGHT_SENSORS) or bool(glob.glob("/sys/class/hwmon/*/light")),
        "virtual": virtual,
    }


def drivers_of(modalias):
    """Those that the kernel would load for a device, also with the firmware missing."""
    try:
        found = subprocess.run(["/sbin/modprobe", "--resolve-alias", modalias], capture_output=True, text=True, check=False)
    except OSError:
        return []
    return list(dict.fromkeys(found.stdout.replace("-", "_").split()))


def kind_of(modalias, drivers):
    """What a device is, by the class that it declares; empty for what never needs anything from here."""
    pci = re.match(r"pci:v0000(\w{4})d\w+sv\w+sd\w+bc(\w\w)sc(\w\w)", modalias)
    if pci and MODEMS.intersection(drivers):
        return pci.group(1).lower(), MOBILE
    if pci:
        maker, group, kind = pci.group(1).lower(), pci.group(2), pci.group(3)
        return maker, {"03": GRAPHICS, "04": SOUND if kind in ("01", "03", "80") else ""}.get(group) or (
            {"00": CABLE, "80": WIFI}.get(kind, "") if group == "02" else "")
    usb = re.match(r"usb:v(\w{4})p", modalias)
    if usb and MODEMS.intersection(drivers):
        return usb.group(1).lower(), MOBILE
    if usb:
        wireless = "btusb" in drivers or "ath3k" in drivers
        # Any network adapter: the drivers of Wi-Fi are the ones in DRIVERS.
        return usb.group(1).lower(), BLUETOOTH_KIND if wireless else CABLE if "r8152" in drivers else WIFI if packages_of(drivers) else ""
    return "", WIFI if packages_of(drivers) else ""


def packages_of(drivers):
    return [package for package, patterns in DRIVERS.items()
            if any(fnmatch.fnmatchcase(driver, pattern) for driver in drivers for pattern in patterns.split())]


def needs(computer):
    """Rows of (what it is, detail, packages), and warnings."""
    rows, warnings = [], []
    if not computer["virtual"] and computer["cpu"] in ("GenuineIntel", "AuthenticAMD"):
        intel = computer["cpu"] == "GenuineIntel"
        rows.append((PROCESSOR, "Intel" if intel else "AMD", ["intel-microcode" if intel else "amd64-microcode"]))
    for modalias in computer["devices"]:
        drivers = computer.get("drivers", {}).get(modalias) or drivers_of(modalias)
        maker, kind = kind_of(modalias, drivers)
        if not kind:
            continue
        packages = [BLUETOOTH[maker]] if kind == BLUETOOTH_KIND and maker in BLUETOOTH else packages_of(drivers)
        if kind == MOBILE:
            packages = ["modemmanager"]
        name = MAKERS.get(maker, maker)
        if kind == GRAPHICS and maker == "8086":
            # Video with the graphics card: one is for those since 2014 and the other for the previous ones.
            packages += ["intel-media-va-driver", "i965-va-driver"]
        if kind == GRAPHICS and maker == "10de":
            warnings.append(tr(
                "NVIDIA: the free driver is used, which may be slow in games. The one of NVIDIA is not installed by this, as it depends on "
                "the model: https://wiki.debian.org/NvidiaGraphicsDrivers",
                "NVIDIA: se usa el controlador libre, que puede ir lento en juegos. Este instalador no pone el de NVIDIA, porque depende del "
                "modelo: https://wiki.debian.org/NvidiaGraphicsDrivers"))
        if kind == WIFI and maker == "14e4" and not packages:
            warnings.append(tr(
                "Wi-Fi of Broadcom without a free driver. It needs one installed by hand: https://wiki.debian.org/wl",
                "Wifi de Broadcom sin controlador libre. Necesita uno puesto a mano: https://wiki.debian.org/wl"))
        elif not drivers and kind != SOUND and not computer["virtual"]:
            warnings.append(tr(f"{kind} ({name}): this Debian has no driver for it. The code is {modalias}",
                               f"{kind} ({name}): este Debian no tiene controlador. El código es {modalias}"))
        row = (kind, f"{name}, {'/'.join(drivers)}" if drivers else name, packages)
        if row not in rows:
            rows.append(row)
    if computer.get("light"):
        rows.append((LIGHT, tr("for the automatic brightness", "para el brillo automático"), ["iio-sensor-proxy"]))
    if not any(kind == GRAPHICS for kind, _, _ in rows):
        warnings.append(tr("No graphics card was found: the desktop may not start.",
                           "No se encontró ninguna gráfica: el escritorio puede no arrancar."))
    order = [PROCESSOR, GRAPHICS, WIFI, MOBILE, CABLE, BLUETOOTH_KIND, SOUND, LIGHT]
    return sorted(rows, key=lambda row: order.index(row[0])), list(dict.fromkeys(warnings))


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n", 1)[0])
    parser.add_argument("--packages", action="store_true")
    parser.add_argument("--as", dest="file")
    options = parser.parse_args()
    if options.file:
        with open(options.file, encoding="utf8") as file:
            computer = json.load(file)
    else:
        computer = this_computer()
    rows, warnings = needs(computer)
    out = sys.stderr if options.packages else sys.stdout
    form = tr("Virtual machine", "Máquina virtual") if computer["virtual"] else tr("Laptop", "Portátil") if computer["laptop"] \
        else tr("Desktop computer", "Equipo de sobremesa")
    print(f"  {form}", file=out)
    nothing = tr("nothing else", "nada más")
    for kind, detail, packages in rows:
        print(f"  {kind + ':':<15}{detail:<34} {', '.join(packages) or nothing}", file=out)
    for warning in warnings:
        print(f"  ! {warning}", file=out)
    if options.packages:
        print("\n".join(sorted({package for _, _, packages in rows for package in packages})))


if __name__ == "__main__":
    main()
