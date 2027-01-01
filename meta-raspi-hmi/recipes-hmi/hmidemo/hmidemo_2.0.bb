SUMMARY = "Car style HMI application"
DESCRIPTION = "Full screen Qt Quick interface in the style of a car display: \
drive view, map with GPS, search and route guidance, music, climate, weather \
and other apps, and settings with Wi-Fi."
SECTION = "x11/applications"
# The application, the Inter font and the Lucide icons.
LICENSE = "MIT & OFL-1.1 & ISC"
LIC_FILES_CHKSUM = "\
    file://LICENSE;md5=247d3fc610a10b191de56287310fc52c \
    file://fonts/LICENSE;md5=5e95cb23ed621124015c5d23224ba2d3 \
    file://icons/LICENSE;md5=0ac379ab65904bcb1cf0c068528e82ce \
"

SRC_URI = "file://hmidemo"

S = "${UNPACKDIR}/hmidemo"

inherit qt6-cmake

DEPENDS += "\
    qtbase \
    qtdeclarative \
    qtdeclarative-native \
    qtlocation \
    qtmultimedia \
    qtpositioning \
    qtshadertools \
    qtshadertools-native \
    qtsvg \
"

# Loaded at run time, so not found by the automatic library dependencies:
# platform, TLS, SVG, map and audio plugins, and the QML modules.
RDEPENDS:${PN} += "\
    qtbase-plugins \
    qtdeclarative-qmlplugins \
    qtlocation-plugins \
    qtlocation-qmlplugins \
    qtmultimedia-plugins \
    qtmultimedia-qmlplugins \
    qtpositioning-qmlplugins \
    qtsvg-plugins \
"

# The map, routes, search and weather use HTTPS.
RDEPENDS:${PN} += "ca-certificates"

# GStreamer elements that play MP3, FLAC, Ogg Vorbis and WAV through ALSA.
# Qt's player does not start without videoconvertscale, even for sound only.
RDEPENDS:${PN} += "\
    gstreamer1.0-plugins-base-alsa \
    gstreamer1.0-plugins-base-audioconvert \
    gstreamer1.0-plugins-base-audioresample \
    gstreamer1.0-plugins-base-ogg \
    gstreamer1.0-plugins-base-playback \
    gstreamer1.0-plugins-base-app \
    gstreamer1.0-plugins-base-typefindfunctions \
    gstreamer1.0-plugins-base-videoconvertscale \
    gstreamer1.0-plugins-base-volume \
    gstreamer1.0-plugins-base-vorbis \
    gstreamer1.0-plugins-good-audioparsers \
    gstreamer1.0-plugins-good-autodetect \
    gstreamer1.0-plugins-good-flac \
    gstreamer1.0-plugins-good-id3demux \
    gstreamer1.0-plugins-good-mpg123 \
    gstreamer1.0-plugins-good-wavparse \
"

# Receiver support, and USB drives with music below /run/media. The
# application also runs without them.
RRECOMMENDS:${PN} += "gpsd udev-extraconf"

# The application brings its own Latin font. This one covers place names in
# other scripts, such as Arabic, Greek and Cyrillic.
RRECOMMENDS:${PN} += "ttf-dejavu-sans"
