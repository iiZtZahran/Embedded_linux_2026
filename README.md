# Embedded_linux_2026

Custom Yocto HMI image for the Raspberry Pi 3 B+, 64-bit, built on Yocto 6.0.5 (Wrynose) and Qt 6.12.1.

- `meta-raspi-hmi/`: the project's own Yocto layer
- `kas/raspi-hmi.yml`: the machine, pinned layer versions and build settings

For now the configuration builds the standard `core-image-base`. The HMI image with SSH, Matchbox and the Qt app comes in later steps.

## Build

You need a Linux host with the [Yocto host packages](https://docs.yoctoproject.org/6.0/brief-yoctoprojectqs/index.html), at least 140 GB of free disk space and, as Yocto recommends, 32 GB of RAM.

```bash
python3 -m venv ~/kas-venv
~/kas-venv/bin/pip install kas
git clone https://github.com/iiZtZahran/Embedded_linux_2026
cd Embedded_linux_2026
~/kas-venv/bin/kas build kas/raspi-hmi.yml
```

The SD card image is written to `build/tmp/deploy/images/raspberrypi3-64/`.
