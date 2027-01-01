import QtQuick
import QtQuick.Templates as T

// Button with an icon, a text, or both. Keeps the keyboard focus where it is.
T.Button {
    id: control

    property string symbol
    property bool active: false
    property bool vertical: false
    property real symbolSize: 22
    property color tint: active ? Theme.accentText : Theme.text
    property color fill: active ? Theme.accent : flat ? "transparent" : Theme.card

    implicitWidth: Math.max(44, content.implicitWidth + 24)
    implicitHeight: Math.max(44, content.implicitHeight + 12)
    focusPolicy: Qt.NoFocus
    opacity: enabled ? 1 : 0.4
    font.pixelSize: 14
    Accessible.name: text

    background: Rectangle {
        radius: Math.min(Theme.radius, height / 2)
        color: control.down ? (control.active ? Qt.darker(Theme.accent, 1.2) : Theme.cardPressed)
                            : control.fill
    }

    contentItem: Item {
        Grid {
            id: content

            anchors.centerIn: parent
            columns: control.vertical || control.symbol === "" || control.text === "" ? 1 : 2
            spacing: control.vertical ? 5 : 8
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter

            Icon {
                visible: control.symbol !== ""
                name: control.symbol
                size: control.symbolSize
                color: control.tint
            }
            Label {
                visible: text !== ""
                width: Math.min(implicitWidth,
                                control.width - 12 - (control.vertical || control.symbol === ""
                                                      ? 0 : control.symbolSize + 8))
                text: control.text
                color: control.tint
                font.pixelSize: control.font.pixelSize
                strong: true
            }
        }
    }
}
