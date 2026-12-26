SUMMARY = "X session that runs the HMI application full screen"
DESCRIPTION = "Session manager for xserver-nodm-init: starts the Matchbox \
window manager and the hmidemo application, and restarts the application \
when it exits."
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SECTION = "x11"

SRC_URI = "file://hmi-session"

S = "${UNPACKDIR}"

inherit features_check update-alternatives

# The X client programs below need it.
REQUIRED_DISTRO_FEATURES = "x11"

do_install() {
    install -d ${D}${bindir}
    install -m 0755 ${S}/hmi-session ${D}${bindir}/hmi-session
}

# /etc/X11/Xsession.d/90XWindowManager.sh runs x-session-manager. The priority
# is above mini-x-session (50) and matchbox-session (100) in OE-Core.
ALTERNATIVE:${PN} = "x-session-manager"
ALTERNATIVE_TARGET[x-session-manager] = "${bindir}/hmi-session"
ALTERNATIVE_PRIORITY = "200"

# xterm is started by the terminal button of hmidemo, and by <ctrl><alt>x in
# Matchbox's default kbdconfig.
RDEPENDS:${PN} = "\
    hmidemo \
    matchbox-wm \
    xserver-nodm-init \
    xset \
    xterm \
"
