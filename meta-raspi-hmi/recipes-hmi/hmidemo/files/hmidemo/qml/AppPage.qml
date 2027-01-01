import QtQuick

// Frame of every app: a title, a close button and the space for the content.
Rectangle {
    id: page

    property string title
    default property alias content: area.data
    property alias tools: toolRow.data
    signal closed()

    color: Theme.panel
    radius: Theme.radius

    // Keep touches away from the map below.
    MouseArea {
        anchors.fill: parent
        onWheel: wheel => wheel.accepted = true
        onPressed: page.forceActiveFocus() // Closes the keyboard.
    }

    Label {
        x: 18
        height: 52
        text: page.title
        strong: true
        font.pixelSize: 19
    }

    Row {
        id: toolRow
        anchors.right: closeButton.left
        anchors.rightMargin: 4
        y: 4
        spacing: 4
    }

    IconButton {
        id: closeButton
        anchors.right: parent.right
        anchors.rightMargin: 4
        y: 4
        flat: true
        symbol: "x"
        text: qsTr("Close")
        onClicked: page.closed()
    }

    Item {
        id: area
        anchors.fill: parent
        anchors.topMargin: 54
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        anchors.bottomMargin: 14
    }
}
