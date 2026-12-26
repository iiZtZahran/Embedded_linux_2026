SUMMARY = "Industrial HMI demo application"
DESCRIPTION = "Full screen Qt Quick demo panel with two level bars, two rate \
dials and buttons for power off, reboot and a terminal."
SECTION = "x11/applications"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=247d3fc610a10b191de56287310fc52c"

SRC_URI = "file://hmidemo"

S = "${UNPACKDIR}/hmidemo"

inherit qt6-cmake

DEPENDS += "qtbase qtdeclarative qtdeclarative-native"

# Loaded at run time, so not found by the automatic library dependencies:
# the xcb platform plugin, and the QtQuick / QtQuick.Controls.Basic modules.
RDEPENDS:${PN} += "qtbase-plugins qtdeclarative-qmlplugins"

# Qt ships no fonts. Without one installed the labels are invisible.
RRECOMMENDS:${PN} += "liberation-fonts"
