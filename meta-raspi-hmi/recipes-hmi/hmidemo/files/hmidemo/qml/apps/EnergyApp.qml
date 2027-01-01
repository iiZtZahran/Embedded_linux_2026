pragma ComponentBehavior: Bound
import QtQuick

AppPage {
    id: page

    readonly property real perUnit: Store.miles ? 1.609344 : 1

    title: qsTr("Energy")
    tools: PushButton {
        flat: true
        symbol: "rotate-cw"
        symbolSize: 18
        text: qsTr("Reset trip")
        onClicked: Vehicle.resetTrip()
    }

    Row {
        id: facts
        width: parent.width
        spacing: 10

        component Fact: Rectangle {
            required property string value
            required property string caption
            width: (facts.width - 30) / 4
            height: 70
            radius: Theme.radius
            color: Theme.card
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 12
                text: parent.value
                strong: true
                font.pixelSize: 21
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 44
                text: parent.caption
                color: Theme.textDim
                font.pixelSize: 12
            }
        }

        Fact {
            value: Store.kilometres(Vehicle.range, 0) + " " + Store.distanceUnit
            caption: qsTr("range")
        }
        Fact {
            value: Store.kilometres(Vehicle.tripDistance, 1) + " " + Store.distanceUnit
            caption: qsTr("trip")
        }
        Fact {
            value: Vehicle.tripEnergy.toFixed(1) + " kWh"
            caption: qsTr("used on the trip")
        }
        Fact {
            value: Math.round(Vehicle.power) + " kW"
            caption: qsTr("power now")
        }
    }

    Rectangle {
        anchors.top: facts.bottom
        anchors.topMargin: 12
        anchors.bottom: parent.bottom
        width: parent.width
        radius: Theme.radius
        color: Theme.card

        Label {
            x: 16
            y: 10
            text: qsTr("Consumption in Wh/%1, one bar for each 250 m").arg(Store.distanceUnit)
            font.pixelSize: 13
            color: Theme.textDim
        }
        Label {
            anchors.centerIn: parent
            visible: Vehicle.history.length === 0
            text: qsTr("The first bar appears after 250 m of driving")
            color: Theme.textDim
        }

        Item {
            id: chart

            readonly property real limit: 400 * page.perUnit

            x: 50
            y: 44
            width: parent.width - 66
            height: parent.height - 62
            visible: Vehicle.history.length > 0

            Repeater {
                model: [0, 200, 400]
                Rectangle {
                    id: grid
                    required property int modelData
                    y: chart.height * (1 - modelData * page.perUnit / chart.limit)
                    width: chart.width
                    height: 1
                    color: Theme.line
                    Label {
                        anchors.right: parent.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: Math.round(grid.modelData * page.perUnit)
                        color: Theme.textDim
                        font.pixelSize: 11
                    }
                }
            }
            Repeater {
                model: Vehicle.history
                Rectangle {
                    required property int index
                    required property real modelData
                    readonly property real slot: chart.width / 40
                    readonly property real part: Math.max(0, Math.min(1, modelData / 400))
                    x: index * slot
                    width: slot - 2
                    height: Math.max(2, chart.height * part)
                    y: chart.height - height
                    radius: 2
                    color: Theme.accent
                }
            }
        }
    }
}
