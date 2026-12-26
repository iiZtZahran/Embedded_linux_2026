import QtQuick
import QtQuick.Controls.Basic

// Round button that shows only a picture.
RoundButton {
    id: control

    required property real size
    required property url source
    required property string label

    width: size
    height: size
    padding: 0
    Accessible.name: label

    background: Rectangle {
        radius: width / 2
        color: "#e0e0e0"
        visible: control.visualFocus
        scale: 1.08
    }

    contentItem: Image {
        source: control.source
        sourceSize: Qt.size(control.size, control.size)
        fillMode: Image.PreserveAspectFit
        opacity: control.down ? 0.6 : 1.0
    }
}
