import QtQuick
import QtQuick.Window

Window {
    id: window

    // Name of the open app, empty for the map.
    property string app: ""
    property string settingsSection: ""

    readonly property var apps: ({
        apps: "AppLauncher.qml",
        car: "CarApp.qml",
        climate: "ClimateApp.qml",
        music: "MusicApp.qml",
        energy: "EnergyApp.qml",
        weather: "WeatherApp.qml",
        calculator: "CalculatorApp.qml",
        timer: "TimerApp.qml",
        game: "GameApp.qml",
        settings: "SettingsApp.qml"
    })

    function open(name: string) {
        map.closeSearch();
        settingsSection = "";
        app = name;
    }

    width: 800
    height: 480
    visible: true
    visibility: Window.FullScreen
    title: qsTr("Car HMI")
    color: Theme.background

    Binding {
        target: Theme
        property: "scale"
        // At least 800 x 480 units on every screen.
        value: Math.min(window.width / 800, window.height / 480)
    }

    Item {
        id: screen

        width: window.width / Theme.scale
        height: window.height / Theme.scale
        scale: Theme.scale
        transformOrigin: Item.TopLeft

        DrivePanel {
            id: drive
            x: 8
            y: 8
            width: 250
            height: dock.y - 8
            onAppRequested: name => window.open(name)
        }

        Item {
            id: main
            anchors.left: drive.right
            anchors.leftMargin: 8
            anchors.right: parent.right
            anchors.rightMargin: 8
            y: 8
            height: dock.y - 8

            MapPane {
                id: map
                anchors.fill: parent
                visible: window.app === ""
                onSettingsRequested: section => {
                    window.open("settings");
                    window.settingsSection = section;
                }
            }

            Loader {
                id: loader
                anchors.fill: parent
                source: window.app === "" ? "" : window.apps[window.app]
                onLoaded: {
                    if (window.app === "settings" && window.settingsSection !== "")
                        item.section = window.settingsSection;
                }
            }

            Connections {
                target: loader.item
                ignoreUnknownSignals: true
                function onClosed() { window.app = ""; }
                function onAppRequested(name) { window.open(name); }
            }
        }

        Dock {
            id: dock
            y: parent.height - height
            width: parent.width
            height: 64
            currentApp: window.app
            onAppRequested: name => window.open(name)
            onHomeRequested: {
                window.app = "";
                map.closeSearch();
            }
        }

        Rectangle {
            id: toast
            anchors.horizontalCenter: main.horizontalCenter
            y: 100
            width: Math.min(toastText.implicitWidth + 40, main.width - 20)
            height: 46
            radius: 23
            color: Theme.night ? "#f3f5f8" : "#15181c"
            opacity: toastTimer.running ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 200 } }

            Label {
                id: toastText
                anchors.centerIn: parent
                width: Math.min(implicitWidth, parent.width - 30)
                color: Theme.night ? "#15181c" : "#f3f5f8"
                strong: true
            }
            Timer { id: toastTimer; interval: 4000 }
            Connections {
                target: Store
                function onMessage(text) {
                    toastText.text = text;
                    toastTimer.restart();
                }
            }
        }

        Keyboard {
            width: parent.width
            height: 204
            y: parent.height - height
            target: window.activeFocusItem instanceof TextInput ? window.activeFocusItem : null
            visible: target !== null
        }
    }
}
