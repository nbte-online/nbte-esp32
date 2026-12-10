# nbte-esp32: прошивка ESP32 для застосунків NBT Evo

Одна прошивка для звичайної плати ESP32. Вставлена в USB авто, вона **дає головному блоку інтернет** через точку
доступу телефона. Вставлена в ПК, вона **пересилає App Installer** до блока через Wi-Fi авто. Версія 1.1.0.

English: [README.md](README.md). Частина [nbte.online](https://nbte.online).

## Інтернет для головного блока (працює в авто)

У NBT Evo немає власного Wi-Fi-клієнта, тому до точки доступу телефона підключається ESP32:

```
точка доступу iPhone / Android  <--Wi-Fi-->  ESP32 (NAT)  <--USB serial, SLIP-->  tun0 блока (192.168.7.2)
```

- ESP32 вставлено в USB-порт авто (USB serial CP210x / CH34x / FTDI). З боку блока працює
  [NetLink](https://github.com/nbte-online/nbte-netlink), шлях у Setup **«ESP32 via USB»**. NetLink піднімає власний
  мережевий стек і `tun0`, маршрутизує через ESP32 (192.168.7.1) і передає їй назву та пароль точки доступу.
- ESP32 маршрутизує IPv4-пакети блока з NAPT. Маршрут за замовчуванням іде через її Wi-Fi.
- Перевірено в авто з точкою доступу iPhone: ping 1.1.1.1, у NetLink «Internet: OK», Погода оновлюється.
- NetLink показує стан ESP32: «ESP32 online <ip>», «підключається до точки доступу...», «не бачить <ssid>» або
  мережі, які вона бачить.

Для більшості власників як простіший шлях заплановано USB LTE-модем прямо в авто (NetLink). Шлях через ESP32 — для
тих, у кого плата вже є.

## Ретранслятор App Installer (ПК по USB)

Вставлена в ПК, ESP32 пересилає пакети App Installer (NDK1) між `deck_client.py --serial PORT` і `deck-qnx` блока
(UDP 50020) через Wi-Fi авто. NDK1 автентифікований з кінця в кінець, а кожну зміну підтверджують на екрані iDrive,
тож ESP32 не має ключів і нічого не може встановити сама. Пароль Wi-Fi авто задають один раз по USB:
`deck_client.py --serial PORT relay-wifi`.

## У планах: RaceChrono

Можливо, згодом спробуємо міст RaceChrono: ESP32 як Bluetooth-пристрій RaceChrono «DIY», а час кола й дельта — на
екрані iDrive ([RCDash](https://github.com/nbte-online/nbte-rcdash)). Чернетка цього є в прошивці, але в авто її ще
не пробували, тож покладатися на неї поки не варто.

## Безпека

- На платі зберігаються лише пароль Wi-Fi авто й налаштування точки доступу (NVS). У логи вони не потрапляють.
- На шини авто нічого не надсилається. Застосунки на блоці лише читають те, що приходить.
- Оновлення пише тільки частини застосунку й не чіпає NVS, тож налаштування лишаються.

## Прошивка

Готові частини — у `firmware/` (`firmware.json` зі зміщеннями й sha256) і `web/` (`manifest.json` для прошивальника
в браузері, наприклад ESP Web Tools). Через esptool:

```bash
pip install "esptool>=4.7,<5"
esptool.py --chip esp32 --port PORT --baud 921600 write_flash \
  0x1000 firmware/bootloader.bin 0x8000 firmware/partitions.bin 0xe000 firmware/boot_app0.bin 0x10000 firmware/nbt_esp32.bin
```

Плата: ESP32 з 4 МБ flash (Wi-Fi + Bluetooth LE).

## Збірка

`./build.sh` потребує `arduino-cli` з ядром `esp32:esp32` 3.x і бібліотекою NimBLE-Arduino 2.x. Він компілює
`nbt_esp32/` і складає `firmware/` та `web/`. Протокол USB (SLIP-кадри: `D` пакет App Installer, `C` команда,
`P` IPv4-пакет, `R` відповідь) описано на початку `nbt_esp32/nbt_esp32.ino`.
