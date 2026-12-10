#!/bin/bash
# build.sh - build nbt_esp32 (Arduino core 3.x + NimBLE-Arduino) and stage the flashable parts:
#   firmware/  bootloader.bin @0x1000, partitions.bin @0x8000, boot_app0.bin @0xe000, nbt_esp32.bin @0x10000
#              + firmware.json {name, version, chip, parts: [{file, offset, size, sha256}]}  (nbt_installer.py)
#   web/       the same parts + manifest.json for the browser flasher (web/index.html, ESP Web Tools)
# The parts skip NVS (0x9000-0xe000), so an update keeps the car Wi-Fi settings; a full erase is a separate choice.
# needs: arduino-cli with esp32:esp32 and the NimBLE-Arduino library.
set -euo pipefail
cd "$(dirname "$0")"
FQBN="esp32:esp32:esp32:PartitionScheme=min_spiffs"
OUT=build/nbt_esp32
arduino-cli compile --fqbn "$FQBN" --output-dir "$OUT" nbt_esp32 >/dev/null
VER=$(sed -n 's/^#define NBT_ESP_VERSION "\(.*\)"/\1/p' nbt_esp32/nbt_esp32.ino)
[ -n "$VER" ] || { echo "no NBT_ESP_VERSION in nbt_esp32.ino" >&2; exit 1; }
BOOT_APP0=$(ls -d "$HOME"/Library/Arduino15/packages/esp32/hardware/esp32/*/tools/partitions/boot_app0.bin \
            "$HOME"/.arduino15/packages/esp32/hardware/esp32/*/tools/partitions/boot_app0.bin 2>/dev/null | tail -1 || true)
[ -f "$BOOT_APP0" ] || { echo "boot_app0.bin not found in the esp32 core" >&2; exit 1; }
mkdir -p firmware web
rm -f firmware/*.bin firmware/firmware.json web/*.bin web/manifest.json
for d in firmware web; do
    cp "$OUT/nbt_esp32.ino.bootloader.bin" "$d/bootloader.bin"
    cp "$OUT/nbt_esp32.ino.partitions.bin" "$d/partitions.bin"
    cp "$BOOT_APP0" "$d/boot_app0.bin"
    cp "$OUT/nbt_esp32.ino.bin" "$d/nbt_esp32.bin"
done
python3 -I - "$VER" <<'EOF'
import hashlib, json, os, sys
ver = sys.argv[1]
parts = [("bootloader.bin", 0x1000), ("partitions.bin", 0x8000), ("boot_app0.bin", 0xE000), ("nbt_esp32.bin", 0x10000)]
def info(f, off):
    data = open(os.path.join("firmware", f), "rb").read()
    return {"file": f, "offset": off, "size": len(data), "sha256": hashlib.sha256(data).hexdigest()}
fw = {"name": "nbt_esp32", "version": ver, "chip": "esp32", "flash_size": "4MB", "parts": [info(f, o) for f, o in parts]}
with open("firmware/firmware.json", "w") as fh:
    json.dump(fw, fh, indent=1)
web = {"name": "nbt_esp32 - internet over USB + App Installer relay", "version": ver, "new_install_prompt_erase": True,
       "builds": [{"chipFamily": "ESP32", "parts": [{"path": f, "offset": o} for f, o in parts]}]}
with open("web/manifest.json", "w") as fh:
    json.dump(web, fh, indent=1)
app = fw["parts"][-1]
print("nbt_esp32 %s staged in firmware/ and web/: app %d bytes, sha256 %s" % (ver, app["size"], app["sha256"][:12]))
EOF
