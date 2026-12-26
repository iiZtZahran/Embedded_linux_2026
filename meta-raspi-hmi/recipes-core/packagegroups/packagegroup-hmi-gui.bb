SUMMARY = "Graphical HMI: X server, Matchbox, session and application"

# packagegroup-core-x11-xserver and the kernel modules depend on the machine.
PACKAGE_ARCH = "${MACHINE_ARCH}"

inherit packagegroup features_check

REQUIRED_DISTRO_FEATURES = "x11"

# packagegroup-core-x11-base is not used: it adds mini-x-session, a second
# session manager. packagegroup-core-x11-utils is not used either: it adds
# xinput-calibrator, which opens a calibration window when the session starts.
RDEPENDS:${PN} = "\
    packagegroup-core-x11-xserver \
    xserver-nodm-init \
    xf86-input-libinput \
    matchbox-wm \
    hmi-session \
    hmidemo \
    liberation-fonts \
"

# The vc4 display driver and the touchscreen drivers are kernel modules.
RRECOMMENDS:${PN} = "kernel-modules"
