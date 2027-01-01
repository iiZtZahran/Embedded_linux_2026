import QtQuick
import QtQuick.Templates as T

T.Slider {
    id: control

    implicitWidth: 160
    implicitHeight: 36
    focusPolicy: Qt.NoFocus

    background: Rectangle {
        y: (control.height - height) / 2
        width: control.width
        height: 6
        radius: 3
        color: Theme.line

        Rectangle {
            width: control.visualPosition * (control.width - 20) + 10
            height: parent.height
            radius: 3
            color: Theme.accent
        }
    }

    handle: Rectangle {
        x: control.visualPosition * (control.width - width)
        y: (control.height - height) / 2
        width: 20
        height: 20
        radius: 10
        color: "#ffffff"
        border.color: Theme.accent
        border.width: control.pressed ? 4 : 2
    }
}
