import QtQuick

Image {
    required property string name
    property color color: Theme.text
    property real size: 24

    width: size
    height: size
    sourceSize: Qt.size(Math.ceil(size * Theme.scale), Math.ceil(size * Theme.scale))
    source: name === "" ? "" : "image://icon/" + name + "/" + color.toString().slice(-6)
}
