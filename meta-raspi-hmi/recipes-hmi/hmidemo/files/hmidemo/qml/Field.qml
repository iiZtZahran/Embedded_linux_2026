import QtQuick

// Text field. Opens the on-screen keyboard when touched.
Rectangle {
    id: field

    property alias input: input
    property alias text: input.text
    property string placeholder
    property string symbol
    signal accepted()

    implicitHeight: 44
    radius: height / 2
    color: Theme.card
    border.width: input.activeFocus ? 2 : 0
    border.color: Theme.accent

    Icon {
        id: icon
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        visible: field.symbol !== ""
        name: field.symbol
        size: 18
        color: Theme.textDim
    }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: field.symbol === "" ? 16 : 40
        anchors.rightMargin: 16
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Theme.text
        selectionColor: Theme.accent
        font.family: "Inter"
        font.pixelSize: 15
        inputMethodHints: Qt.ImhNoPredictiveText
        onAccepted: field.accepted()

        Label {
            anchors.fill: parent
            visible: input.text === ""
            text: field.placeholder
            color: Theme.textDim
            font.pixelSize: 15
        }
    }
}
