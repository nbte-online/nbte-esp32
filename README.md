# nbte-esp32: ESP32 firmware for NBT Evo apps

One firmware for an ordinary ESP32 board. Plugged into a USB port of the car, it **brings internet to the head
unit** through your phone's hotspot. Plugged into a PC, it **relays App Installer** to the head unit over the car
Wi-Fi. Version 1.1.0.

Українською: [README.uk.md](README.uk.md). Part of [nbte.online](https://nbte.online).

## Internet for the head unit (works in the car)

The NBT Evo has no Wi-Fi client of its own, so the ESP32 is the one that joins the phone hotspot:

```
iPhone / Android hotspot  <--Wi-Fi-->  ESP32 (NAT)  <--USB serial, SLIP-->  head unit tun0 (192.168.7.2)
```

- The ESP32 sits in a car USB port (USB serial CP210x / CH34x / FTDI). The head unit side is
  [NetLink](https://github.com/nbte-online/nbte-netlink), Setup path **"ESP32 via USB"**. NetLink starts its own
  network stack and `tun0`, routes through the ESP32 (192.168.7.1) and passes it the hotspot name and password.
- The ESP32 routes the head unit's IPv4 packets with NAPT. Its Wi-Fi station stays the default route.
- Checked in a car with an iPhone hotspot: ping 1.1.1.1, NetLink "Internet: OK", Weather updating.
- NetLink shows the ESP32 state: "ESP32 online <ip>", "joining the hotspot...", "does not see <ssid>" or the
  networks it can see.

For most owners a USB LTE modem plugged straight into the car is planned as the simpler path (NetLink). The ESP32
path is for people who already have a board.

## App Installer relay (PC by USB)

Plugged into a PC, the ESP32 carries App Installer packets (NDK1) between `deck_client.py --serial PORT` and the head
unit's `deck-qnx` (UDP 50020) over the car Wi-Fi. NDK1 is authenticated end to end and every change is approved on
the iDrive screen, so the ESP32 holds no keys and can install nothing by itself. The car Wi-Fi password is set over
USB once: `deck_client.py --serial PORT relay-wifi`.

## Planned: RaceChrono

We may try a RaceChrono bridge later: the ESP32 as a RaceChrono "DIY" Bluetooth device, with lap time and delta shown
on the iDrive screen ([RCDash](https://github.com/nbte-online/nbte-rcdash)). The firmware has a draft of it; it has
not been tried in a car and is not something to rely on yet.

## Safety

- Only the car Wi-Fi password and the hotspot settings are stored on the board (NVS). They are never logged.
- Nothing is sent to the car's buses. The head unit apps only read what arrives.
- An update writes the app parts only and leaves NVS alone, so the settings survive it.

## Flashing

Ready parts are in `firmware/` (`firmware.json` lists offsets and sha256) and `web/` (`manifest.json` for a browser
flasher such as ESP Web Tools). With esptool:

```bash
pip install "esptool>=4.7,<5"
esptool.py --chip esp32 --port PORT --baud 921600 write_flash \
  0x1000 firmware/bootloader.bin 0x8000 firmware/partitions.bin 0xe000 firmware/boot_app0.bin 0x10000 firmware/nbt_esp32.bin
```

Board: ESP32 with 4 MB flash (Wi-Fi + Bluetooth LE).

## Building

`./build.sh` needs `arduino-cli` with the `esp32:esp32` core 3.x and the NimBLE-Arduino 2.x library. It compiles
`nbt_esp32/` and stages `firmware/` and `web/`. The USB protocol (SLIP frames: `D` App Installer packet, `C` command,
`P` IPv4 packet, `R` reply) is described at the top of `nbt_esp32/nbt_esp32.ino`.
