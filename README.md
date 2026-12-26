# Embedded_linux_2026

Custom HMI image for the Raspberry Pi 3 B+, 64-bit, built on Yocto 6.0.5 (Wrynose) and Qt 6.12.1. It starts a full-screen Qt Quick app under the Matchbox window manager and includes SSH, Wi-Fi and Bluetooth.

- `kas/raspi-hmi.yml`: the machine, pinned layer versions and build settings
- `kas/dev.yml`: optional login without a password, for testing
- `meta-raspi-hmi/recipes-core/images/core-image-hmi.bb`: the image
- `meta-raspi-hmi/recipes-hmi/hmidemo/`: the Qt app
- `meta-raspi-hmi/recipes-hmi/hmi-session/`: starts Matchbox and the app, and restarts the app if it stops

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

1. **App:** the "Industrial HMI Usage" panel fills the screen. The bars follow their sliders.
2. **SSH:** run `ssh root@<board address>`. Find the address in your router, or run `ip addr` in the app's terminal.
3. **Wi-Fi:** start `connmanctl` and enter:

   ```
   enable wifi
   scan wifi
   services
   agent on
   connect wifi_<id from the list>
   quit
   ```

   Check it with `ip addr show wlan0`.
4. **Bluetooth:** run `connmanctl enable bluetooth`, then start `bluetoothctl` and enter:

   ```
   power on
   agent on
   default-agent
   scan on
   pair <address>
   trust <address>
   connect <address>
   ```
5. **Restart of the app:** run `killall hmidemo`. The panel comes back after about two seconds.
6. **Buttons:** the terminal button opens xterm. The reboot and power buttons act at once, without asking.

If something fails, these logs help:

```bash
journalctl -b -u xserver-nodm     # X, Matchbox and the app
cat /var/log/Xorg.0.log
dmesg | grep -iE 'brcm|bluetooth|vc4'
```

## Licences

The app is based on [hmidemo](https://github.com/programmerkm/hmidemo) by Kuldeep Mann, under the MIT licence in its folder. The rest of `meta-raspi-hmi` is also MIT.
