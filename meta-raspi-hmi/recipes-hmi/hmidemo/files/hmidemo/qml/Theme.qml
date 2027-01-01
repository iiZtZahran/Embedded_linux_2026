pragma Singleton
import QtQuick

// Colours and sizes. The interface is drawn in units of 1/480 of the screen
// height and scaled as a whole, so only pictures need the scale.
QtObject {
    property real scale: 1
    readonly property bool night: Store.night

    readonly property color background: night ? "#0b0d10" : "#dfe3e8"
    readonly property color panel: night ? "#14171c" : "#f4f6f8"
    readonly property color card: night ? "#1e232a" : "#ffffff"
    readonly property color cardPressed: night ? "#2b323c" : "#e3e7ec"
    readonly property color line: night ? "#2b313a" : "#d5dae0"
    readonly property color text: night ? "#f3f5f8" : "#15181c"
    readonly property color textDim: night ? "#949dab" : "#5d6673"
    readonly property color accent: night ? "#4a94ff" : "#1a68e0"
    readonly property color accentText: "#ffffff"
    readonly property color good: night ? "#3ccf91" : "#12875a"
    readonly property color warn: night ? "#ffb020" : "#a86500"
    readonly property color bad: night ? "#ff5d63" : "#cf2a33"

    readonly property int radius: 14
}
