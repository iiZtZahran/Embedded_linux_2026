SUMMARY = "HMI image for the Raspberry Pi 3 B+ with SSH, Wi-Fi and Bluetooth"
LICENSE = "MIT"

IMAGE_FEATURES += "ssh-server-openssh"

inherit core-image

IMAGE_INSTALL += " \
    connman \
    connman-client \
    wpa-supplicant \
    iw \
    wireless-regdb-static \
    bluez5 \
"

# The machine only recommends these, so a blocked licence would silently drop them.
# Listing them here turns that into a build error.
IMAGE_INSTALL += " \
    kernel-modules \
    linux-firmware-rpidistro-bcm43455 \
    bluez-firmware-rpidistro-bcm4345c0-hcd \
"
