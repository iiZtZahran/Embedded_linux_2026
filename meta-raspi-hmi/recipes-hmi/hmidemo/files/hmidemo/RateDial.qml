import QtQuick
import QtQuick.Controls.Basic

// Dial with a caption below it.
Item {
    id: root

    required property real u
    required property color accent
    required property color labelColor
    required property string label
    property alias from: dial.from
    property alias to: dial.to
    property alias stepSize: dial.stepSize
    property alias value: dial.value

    width: 133 * u
    height: 150 * u

    Dial {
        id: dial

        objectName: "dial"
        anchors.horizontalCenter: parent.horizontalCenter
        width: 120 * root.u
        height: width
        inputMode: Dial.Circular
        palette.dark: root.accent
        Accessible.name: root.label

        // Same as the style's own handle, which has a fixed pixel size.
        handle: Rectangle {
            x: (dial.width - width) / 2
            y: (dial.height - height) / 2
            width: 14 * root.u
            height: 10 * root.u
            radius: 4 * root.u
            color: root.accent
            transform: [
                Translate {
                    y: -dial.width * 0.4 + 5 * root.u
                },
                Rotation {
                    angle: dial.angle
                    origin.x: 7 * root.u
                    origin.y: 5 * root.u
                }
            ]
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        color: root.labelColor
        text: root.label
        font.bold: true
        font.pixelSize: 20 * root.u
    }
}
