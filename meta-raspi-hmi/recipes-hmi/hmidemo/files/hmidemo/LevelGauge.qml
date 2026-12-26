import QtQuick
import QtQuick.Controls.Basic

// Slider with a segmented bar next to it. The number of lit segments follows
// from the slider value alone, so the two cannot get out of step.
Item {
    id: gauge

    required property real u
    required property color accent
    required property string label
    readonly property int segments: 19
    readonly property int level: Math.round(slider.value)

    width: 111 * u
    height: 400 * u

    Slider {
        id: slider

        objectName: "slider"
        anchors.verticalCenter: parent.verticalCenter
        width: 40 * gauge.u
        height: 208 * gauge.u
        padding: 6 * gauge.u
        orientation: Qt.Vertical
        from: 0
        to: gauge.segments
        stepSize: 1
        snapMode: Slider.SnapAlways
        Accessible.name: gauge.label

        background: Rectangle {
            x: (slider.width - width) / 2
            y: slider.topPadding
            width: 6 * gauge.u
            height: slider.availableHeight
            radius: width / 2
            color: "#d0d0d0"

            Rectangle {
                y: slider.visualPosition * parent.height
                width: parent.width
                height: parent.height - y
                radius: parent.radius
                color: gauge.accent
            }
        }

        handle: Rectangle {
            x: (slider.width - width) / 2
            y: slider.topPadding + slider.visualPosition * (slider.availableHeight - height)
            width: 28 * gauge.u
            height: width
            radius: width / 2
            color: slider.pressed ? "#c8c8c8" : "#f6f6f6"
            border.width: (slider.visualFocus ? 3 : 1) * gauge.u
            border.color: slider.visualFocus ? gauge.accent : "#808080"
        }
    }

    Rectangle {
        id: frame

        readonly property real inset: 12 * gauge.u
        readonly property real gap: 4 * gauge.u
        readonly property real segmentHeight:
            (height - 2 * inset - (gauge.segments - 1) * gap) / gauge.segments

        objectName: "frame"
        anchors.right: parent.right
        width: 59 * gauge.u
        height: parent.height
        radius: 20 * gauge.u
        color: "#0d0b0b"
        border.width: 4 * gauge.u
        border.color: gauge.accent

        Repeater {
            model: gauge.segments

            Rectangle {
                required property int index // 0 is the lowest segment

                objectName: "segment"
                x: 9 * gauge.u
                y: frame.height - frame.inset - height
                   - index * (height + frame.gap)
                width: frame.width - 2 * x
                height: frame.segmentHeight
                radius: 3 * gauge.u
                color: gauge.accent
                visible: index < gauge.level
            }
        }
    }
}
