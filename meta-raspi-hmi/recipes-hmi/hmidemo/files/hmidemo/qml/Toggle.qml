import QtQuick
import QtQuick.Templates as T

T.Switch {
    id: control

    implicitWidth: 52
    implicitHeight: 40
    focusPolicy: Qt.NoFocus
    opacity: enabled ? 1 : 0.4

    indicator: Rectangle {
        y: (control.height - height) / 2
        width: 52
        height: 28
        radius: 14
        color: control.checked ? Theme.accent : Theme.line

        Rectangle {
            x: control.checked ? parent.width - width - 3 : 3
            y: 3
            width: 22
            height: 22
            radius: 11
            color: "#ffffff"
            Behavior on x { NumberAnimation { duration: 120 } }
        }
    }
}
