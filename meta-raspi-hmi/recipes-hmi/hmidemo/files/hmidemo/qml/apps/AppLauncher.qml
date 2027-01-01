pragma ComponentBehavior: Bound
import QtQuick

AppPage {
    id: page

    signal appRequested(string name)

    title: qsTr("Apps")

    Grid {
        id: grid
        anchors.fill: parent
        columns: 5
        rowSpacing: 14

        Repeater {
            model: [
                { name: "", text: qsTr("Map"), symbol: "map", color: "#2f7df6" },
                { name: "music", text: qsTr("Music"), symbol: "music", color: "#d6336c" },
                { name: "car", text: qsTr("Car"), symbol: "car", color: "#5b6573" },
                { name: "climate", text: qsTr("Climate"), symbol: "fan", color: "#0c8599" },
                { name: "energy", text: qsTr("Energy"), symbol: "chart-line", color: "#2b8a3e" },
                { name: "weather", text: qsTr("Weather"), symbol: "cloud-sun", color: "#1c7ed6" },
                { name: "timer", text: qsTr("Timer"), symbol: "timer", color: "#c2580a" },
                { name: "calculator", text: qsTr("Calculator"), symbol: "calculator", color: "#495057" },
                { name: "game", text: qsTr("2048"), symbol: "gamepad-2", color: "#7048e8" },
                { name: "settings", text: qsTr("Settings"), symbol: "settings", color: "#5b6573" }
            ]

            MouseArea {
                id: entry

                required property var modelData
                width: grid.width / 5
                height: 104
                Accessible.role: Accessible.Button
                Accessible.name: modelData.text
                onClicked: page.appRequested(modelData.name)

                Rectangle {
                    id: square
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 4
                    width: 68
                    height: 68
                    radius: 18
                    color: entry.pressed ? Qt.darker(entry.modelData.color, 1.25) : entry.modelData.color
                    Icon { anchors.centerIn: parent; size: 32; name: entry.modelData.symbol; color: "#ffffff" }
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: square.bottom
                    anchors.topMargin: 6
                    text: entry.modelData.text
                    font.pixelSize: 13
                }
            }
        }
    }
}
