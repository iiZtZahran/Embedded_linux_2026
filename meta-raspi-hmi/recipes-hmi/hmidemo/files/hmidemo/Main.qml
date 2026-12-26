import QtQuick
import QtQuick.Controls.Basic
import HmiDemo

ApplicationWindow {
    id: window

    // The panel is designed for 800x480. All sizes below are in design
    // pixels times u, so it fits any screen and stays sharp.
    readonly property real u: Math.min(width / 800, height / 480)

    width: 800
    height: 480
    visible: true
    visibility: Window.FullScreen
    title: qsTr("Industrial HMI Usage")

    background: Rectangle {
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#141416" }
            GradientStop { position: 0.55; color: "#2c2d31" }
            GradientStop { position: 1.0; color: "#101012" }
        }
    }

    Item {
        id: panel

        anchors.centerIn: parent
        width: 800 * window.u
        height: 480 * window.u

        Text {
            anchors.horizontalCenter: mixRate.horizontalCenter
            y: 22 * window.u
            color: "#b81cb6"
            text: qsTr("Industrial HMI Usage")
            font.bold: true
            font.pixelSize: 30 * window.u
        }

        LevelGauge {
            objectName: "leftGauge"
            x: 46 * window.u
            y: 50 * window.u
            u: window.u
            accent: "#16e52e"
            label: qsTr("Left level")
        }

        RateDial {
            id: mixRate

            objectName: "mixRate"
            x: 317 * window.u
            y: 98 * window.u
            u: window.u
            accent: "red"
            labelColor: "#c53157"
            label: qsTr("Mix rate")
            from: 0.1
            to: 1.9
            stepSize: 0.1
        }

        RateDial {
            objectName: "flowRate"
            x: 317 * window.u
            y: 295 * window.u
            u: window.u
            accent: "#18de3a"
            labelColor: "#18de3a"
            label: qsTr("Flow rate")
            from: 0.1
            to: 20
            stepSize: 1
        }

        LevelGauge {
            objectName: "rightGauge"
            x: 552 * window.u
            y: 50 * window.u
            u: window.u
            accent: "#c53157"
            label: qsTr("Right level")
        }

        IconButton {
            objectName: "powerButton"
            x: 709 * window.u
            y: 100 * window.u
            size: 70 * window.u
            source: "images/powerbutton.png"
            label: qsTr("Power off")
            onClicked: SystemControl.powerOff()
        }

        IconButton {
            objectName: "terminalButton"
            x: 709 * window.u
            y: 200 * window.u
            size: 70 * window.u
            source: "images/terminal.png"
            label: qsTr("Terminal")
            onClicked: SystemControl.openTerminal()
        }

        IconButton {
            objectName: "rebootButton"
            x: 709 * window.u
            y: 300 * window.u
            size: 70 * window.u
            source: "images/restart.png"
            label: qsTr("Reboot")
            onClicked: SystemControl.reboot()
        }
    }
}
