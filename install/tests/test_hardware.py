#!/usr/bin/env python3
"""Tries hardware.py as if it ran on other computers: python3 install/tests/test_hardware.py

The devices are real codes, and the kernel of this computer tells their drivers. It needs the whole kernel of Debian.
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "modules"))
sys.dont_write_bytecode = True
import hardware  # noqa: E402


def pci(code, kind, board="00000001"):
    maker, model = code.upper().split(":")
    return f"pci:v0000{maker}d0000{model}sv00001043sd{board}bc{kind[:2]}sc{kind[2:]}i00"


def usb(code, bluetooth=False):
    maker, model = code.upper().split(":")
    return f"usb:v{maker}p{model}d0100" + ("dcE0dsc01dp01icE0isc01ip01in00" if bluetooth else "dc00dsc00dp00icFFiscFFipFFin00")


GRAPHICS, GRAPHICS_3D, WIFI, CABLE, SOUND, SOUND_DSP = "0300", "0302", "0280", "0200", "0403", "0401"
# name: (processor, laptop, virtual, devices, packages, a word of each warning)
COMPUTERS = {
    "desktop with an AMD A10-7850K": (
        "AuthenticAMD", False, False, [pci("1002:130f", GRAPHICS), pci("10ec:8168", CABLE), pci("1022:780d", SOUND)],
        "amd64-microcode firmware-amd-graphics firmware-realtek", []),
    "laptop with Intel UHD 620": (
        "GenuineIntel", True, False, [pci("8086:5917", GRAPHICS), pci("8086:24fd", WIFI, "00000010"), usb("8087:0a2b", True), pci("8086:15d8", CABLE)],
        "intel-microcode firmware-intel-graphics intel-media-va-driver i965-va-driver firmware-iwlwifi", []),
    "laptop with Intel Iris Xe and sound with a processor of its own": (
        "GenuineIntel", True, False, [pci("8086:9a49", GRAPHICS), pci("8086:a0f0", WIFI), usb("8087:0026", True), pci("8086:a0c8", SOUND_DSP)],
        "intel-microcode firmware-intel-graphics intel-media-va-driver i965-va-driver firmware-iwlwifi firmware-sof-signed firmware-intel-sound", []),
    "laptop with Ryzen and Wi-Fi of MediaTek": (
        "AuthenticAMD", True, False, [pci("1002:1638", GRAPHICS), pci("14c3:7961", WIFI), usb("0e8d:7961", True), pci("10ec:8168", CABLE)],
        "amd64-microcode firmware-amd-graphics firmware-mediatek firmware-realtek", []),
    "laptop with Ryzen and Wi-Fi of Realtek": (
        "AuthenticAMD", True, False, [pci("1002:15d8", GRAPHICS), pci("10ec:c822", WIFI), usb("0bda:c123", True)],
        "amd64-microcode firmware-amd-graphics firmware-realtek", []),
    "laptop with two graphics cards, Intel and NVIDIA": (
        "GenuineIntel", True, False, [pci("8086:3e9b", GRAPHICS), pci("10de:1f91", GRAPHICS_3D), pci("168c:003e", WIFI)],
        "intel-microcode firmware-intel-graphics firmware-nvidia-graphics intel-media-va-driver i965-va-driver firmware-atheros", ["NVIDIA"]),
    "desktop with an NVIDIA GTX 1650": (
        "AuthenticAMD", False, False, [pci("10de:1f82", GRAPHICS), pci("8086:1539", CABLE)],
        "amd64-microcode firmware-nvidia-graphics", ["NVIDIA"]),
    "old laptop with Intel HD 3000 and Wi-Fi of Atheros": (
        "GenuineIntel", True, False, [pci("8086:0116", GRAPHICS), pci("168c:0032", WIFI)],
        "intel-microcode firmware-intel-graphics intel-media-va-driver i965-va-driver", []),
    "MacBook with Wi-Fi of Broadcom": (
        "GenuineIntel", True, False, [pci("8086:0a2e", GRAPHICS), pci("14e4:43a0", WIFI)],
        "intel-microcode firmware-intel-graphics intel-media-va-driver i965-va-driver", ["Broadcom"]),
    "adapters of Wi-Fi by USB": (
        "GenuineIntel", False, False, [pci("1002:67df", GRAPHICS), usb("0bda:8179"), usb("0cf3:9271"), usb("148f:5370"), usb("0e8d:7612")],
        "intel-microcode firmware-amd-graphics firmware-realtek firmware-ath9k-htc firmware-mediatek", []),
    "laptop with a modem for a SIM card": (
        "GenuineIntel", True, False, [pci("8086:5917", GRAPHICS), "usb:v1199p9079d0006dc00dsc00dp00ic02isc0Eip00in0C"],
        "intel-microcode firmware-intel-graphics intel-media-va-driver i965-va-driver modemmanager", []),
    "virtual machine": ("GenuineIntel", False, True, [pci("1af4:1050", "0380"), pci("1af4:1000", CABLE)], "", []),
    "something that Debian does not know": (
        "AuthenticAMD", False, False, [pci("1002:67df", GRAPHICS), pci("abcd:1234", WIFI)],
        "amd64-microcode firmware-amd-graphics", ["abcd"]),
    "no graphics card": ("AuthenticAMD", False, False, [pci("10ec:8168", CABLE)], "amd64-microcode firmware-realtek", ["graphics"]),
}


class Hardware(unittest.TestCase):
    def test_computers(self):
        for name, (cpu, laptop, virtual, devices, packages, warnings) in COMPUTERS.items():
            with self.subTest(name):
                rows, told = hardware.needs({"cpu": cpu, "laptop": laptop, "virtual": virtual, "devices": devices})
                self.assertEqual(sorted({p for _, _, ps in rows for p in ps}), sorted(packages.split()))
                self.assertEqual(len(told), len(warnings), told)
                for word, warning in zip(warnings, told):
                    self.assertIn(word.lower(), warning.lower())

    def test_light_sensor(self):
        computer = {"cpu": "GenuineIntel", "laptop": True, "virtual": False, "devices": [pci("8086:5917", GRAPHICS)]}
        for has_light in (True, False):
            rows, _ = hardware.needs(dict(computer, light=has_light))
            self.assertEqual(any("iio-sensor-proxy" in packages for _, _, packages in rows), has_light)


if __name__ == "__main__":
    unittest.main()
