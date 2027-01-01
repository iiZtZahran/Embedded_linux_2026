pragma ComponentBehavior: Bound
import QtQuick

AppPage {
    id: page

    property int minutes: 5
    readonly property bool running: Store.timerEnd > 0
    readonly property int seconds: running ? Math.max(0, Math.ceil((Store.timerEnd - Store.now) / 1000))
                                           : minutes * 60

    title: qsTr("Timer")

    Column {
        anchors.centerIn: parent
        spacing: 22

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 24
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                width: 56
                height: 56
                symbol: "minus"
                text: qsTr("One minute less")
                enabled: !page.running && page.minutes > 1
                autoRepeat: true
                onClicked: --page.minutes
            }
            Label {
                width: 260
                horizontalAlignment: Text.AlignHCenter
                text: String(Math.floor(page.seconds / 60)).padStart(2, "0") + ":"
                    + String(page.seconds % 60).padStart(2, "0")
                strong: true
                font.pixelSize: 78
                font.features: { "tnum": 1 }
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                width: 56
                height: 56
                symbol: "plus"
                text: qsTr("One minute more")
                enabled: !page.running && page.minutes < 180
                autoRepeat: true
                onClicked: ++page.minutes
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Repeater {
                model: [5, 10, 15, 30, 60]
                PushButton {
                    required property int modelData
                    width: 78
                    enabled: !page.running
                    text: qsTr("%1 min").arg(modelData)
                    onClicked: page.minutes = modelData
                }
            }
        }
        PushButton {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 200
            height: 54
            active: !page.running
            symbol: page.running ? "x" : "play"
            text: page.running ? qsTr("Cancel") : qsTr("Start")
            font.pixelSize: 16
            onClicked: {
                Store.updateClock();
                Store.timerEnd = page.running ? 0 : Store.now + page.minutes * 60000;
            }
        }
    }
}
