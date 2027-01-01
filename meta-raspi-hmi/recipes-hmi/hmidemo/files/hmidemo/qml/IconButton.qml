import QtQuick

// Square button that shows only an icon. The text is for screen readers.
PushButton {
    id: control

    implicitWidth: 44
    implicitHeight: 44

    contentItem: Item {
        Icon {
            anchors.centerIn: parent
            name: control.symbol
            size: control.symbolSize
            color: control.tint
        }
    }
}
