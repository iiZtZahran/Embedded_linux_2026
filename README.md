# Embedded_linux_2026

Custom HMI image for the Raspberry Pi 3 B+, 64-bit, built on Yocto 6.0.5 (Wrynose) and Qt 6.12.1. It starts a full-screen car-style interface, written in Qt Quick, under the Matchbox window manager and includes SSH, Wi-Fi, Bluetooth and GPS.

![Map with route guidance](docs/drive-night.png)

- `kas/raspi-hmi.yml`: the machine, pinned layer versions and build settings
- `kas/dev.yml`: optional login without a password, for testing
- `meta-raspi-hmi/recipes-core/images/core-image-hmi.bb`: the image
- `meta-raspi-hmi/recipes-hmi/hmidemo/`: the Qt app
- `meta-raspi-hmi/recipes-hmi/hmi-session/`: starts Matchbox and the app, and restarts the app if it stops

## The interface

- **Drive view:** speed, gear, battery, range, turn signals and power. Touch P, R, N or D to change the gear.
- **Map:** search, route, turn-by-turn directions, arrival time, and a new route when you leave the old one. Places that you have seen stay on the SD card for use without internet.
- **Apps:** music from a USB drive, car, climate, energy, weather, timer, calculator and 2048.
- **Settings:** day and night colours, km or miles, Wi-Fi with password, Bluetooth on and off, GPS status, terminal, restart and power off.

No car is connected. The car, climate and battery values are simulated, and the drive view says "demo". With a GPS receiver, the speed and position are real. To use a real car, set the properties in `hmidemo/files/hmidemo/qml/Vehicle.qml` from CAN bus data.

### GPS

Plug in a USB GPS receiver, for example one with a u-blox chip. `gpsd` finds it by itself. The first fix needs a view of the sky and can take some minutes. Without a receiver, search for your town or hold a finger on the map, and touch **I am here**. Then choose a destination, and the demo car drives there.

### Online services

The app uses free public services, which get your position or search text: OpenStreetMap for the map and search, the OSRM demo server for routes, and Open-Meteo for the weather. They are for light, non-commercial use. For a product, run your own servers or use a paid service, and set the addresses in the environment of `hmi-session`:

| Variable | Default |
| --- | --- |
| `HMI_TILE_URL` | `https://tile.openstreetmap.org/` |
| `HMI_ROUTING_URL` | `https://router.project-osrm.org/route/v1/driving/` |
| `HMI_GEOCODING_URL` | `https://nominatim.openstreetmap.org` |
| `HMI_WEATHER_URL` | `https://api.open-meteo.com/v1/forecast` |
| `HMI_GPSD` | `127.0.0.1:2947` |
| `HMI_MUSIC_DIR` | none, an extra folder with music |

### Try it on a PC

You need Qt 6.8 or later with the modules Location, Positioning, Multimedia, Shader Tools and SVG.

```bash
cmake -S meta-raspi-hmi/recipes-hmi/hmidemo/files/hmidemo -B /tmp/hmidemo
cmake --build /tmp/hmidemo
/tmp/hmidemo/hmidemo
```

## Build

You need Linux with the [Yocto host packages](https://docs.yoctoproject.org/6.0/brief-yoctoprojectqs/index.html), at least 140 GB of free disk space and, as Yocto recommends, 32 GB of RAM. On Windows, use WSL 2 or a virtual machine, and keep the files inside the Linux file system, not under `/mnt/c`. Build as a normal user, because BitBake refuses to run as root.

```bash
python3 -m venv ~/kas-venv
~/kas-venv/bin/pip install kas
git clone https://github.com/iiZtZahran/Embedded_linux_2026
cd Embedded_linux_2026
~/kas-venv/bin/kas build kas/raspi-hmi.yml:kas/dev.yml
```

`kas/dev.yml` lets anyone log in as root without a password, also over SSH. Use it only on a network you trust. If you leave it out, nobody can log in at all, because the image has no other account yet.

If the build runs out of memory, limit the parallel work:

```bash
BB_NUMBER_THREADS=4 PARALLEL_MAKE="-j 4" ~/kas-venv/bin/kas build kas/raspi-hmi.yml:kas/dev.yml
```

## Flash

The SD card image is `build/tmp/deploy/images/raspberrypi3-64/core-image-hmi-raspberrypi3-64.rootfs.wic.bz2`. If your shell sets `TMPDIR`, run `unset TMPDIR` before building, or Yocto writes its output there instead.

On Windows, copy it out of Linux and write it with [balenaEtcher](https://etcher.balena.io/), which reads `.bz2` files directly. On Linux, use `bmaptool` and replace `/dev/sdX` with the SD card. Everything on that device is erased.

```bash
cd build/tmp/deploy/images/raspberrypi3-64
sudo bmaptool copy core-image-hmi-raspberrypi3-64.rootfs.wic.bz2 /dev/sdX
```

## Test on the board

Connect a screen over HDMI and Ethernet, insert the card and power on. For boot messages, use a 3.3 V USB serial adapter on GPIO 14 and 15 at 115200 baud.

1. **App:** the drive view and the map fill the screen. Touch **D**, and the car drives.
2. **Wi-Fi:** open Settings, Wi-Fi, choose your network and enter the password. The map and the weather appear. Or start `connmanctl` and enter:

   ```
   enable wifi
   scan wifi
   services
   agent on
   connect wifi_<id from the list>
   quit
   ```

   Check it with `ip addr show wlan0`.
3. **SSH:** run `ssh root@<board address>`. Settings, System shows the address.
4. **Bluetooth:** switch it on in Settings, or run `connmanctl enable bluetooth`, then start `bluetoothctl` and enter:

   ```
   power on
   agent on
   default-agent
   scan on
   pair <address>
   trust <address>
   connect <address>
   ```
5. **Restart of the app:** run `killall hmidemo`. The app comes back after about two seconds.
6. **GPS:** plug in the receiver and open Settings, GPS. It shows the satellites and the position.
7. **Music:** plug in a USB drive with music and open Music. The sound comes out of HDMI or the headphone jack.

If something fails, these logs help:

```bash
journalctl -b -u xserver-nodm     # X, Matchbox and the app
journalctl -b -u gpsd             # GPS
cat /var/log/Xorg.0.log
dmesg | grep -iE 'brcm|bluetooth|vc4'
```

## Licences

The app started from [hmidemo](https://github.com/programmerkm/hmidemo) by Kuldeep Mann, under the MIT licence in its folder. The rest of `meta-raspi-hmi` is also MIT. The app contains the [Inter](https://rsms.me/inter/) font (OFL 1.1) and [Lucide](https://lucide.dev/) icons (ISC). Map data is © OpenStreetMap contributors, and weather data is from Open-Meteo.com.
