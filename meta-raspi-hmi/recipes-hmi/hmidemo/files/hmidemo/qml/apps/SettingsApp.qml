pragma ComponentBehavior: Bound
import QtQuick

AppPage {
    id: page

    property string section: "display"
    property string passwordFor // D-Bus path of the network that needs a password
    property string passwordName
    property string confirm // "reboot" or "power off" while the question is open

    function choose(network: var) {
        if (network.connected) {
            Network.disconnectFrom(network.path);
        } else if (network.secured && !network.saved) {
            askPassword(network.path, network.name);
        } else {
            Network.connectTo(network.path);
        }
    }

    function askPassword(path: string, name: string) {
        passwordFor = path;
        passwordName = name;
        password.text = "";
        password.input.forceActiveFocus();
    }

    function join() {
        Network.connectTo(passwordFor, password.text);
        closePassword();
    }

    function closePassword() {
        passwordFor = "";
        password.text = "";
        page.forceActiveFocus();
    }

    title: qsTr("Settings")
    onSectionChanged: {
        if (section === "wifi")
            Network.scanWifi();
    }

    Connections {
        target: Network
        function onPassphraseNeeded(path) {
            const network = Network.wifiNetworks.find(item => item.path === path);
            page.askPassword(path, network ? network.name : "");
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: page.section === "system"
        onTriggered: SystemInfo.refresh()
    }

    component Line: Item {
        property string text
        property string value
        default property alias control: holder.data
        width: parent.width
        height: 48
        Label { height: parent.height; text: parent.text; font.pixelSize: 15 }
        Label {
            anchors.right: parent.right
            width: parent.width - 120
            height: parent.height
            horizontalAlignment: Text.AlignRight
            text: parent.value
            color: Theme.textDim
        }
        Item {
            id: holder
            anchors.right: parent.right
            width: childrenRect.width
            height: childrenRect.height
            anchors.verticalCenter: parent.verticalCenter
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
    }

    component Choice: Row {
        id: choice
        required property var options
        required property int current
        signal chosen(int index)
        spacing: 6
        Repeater {
            model: choice.options
            PushButton {
                required property int index
                required property string modelData
                height: 38
                implicitHeight: 38
                text: modelData
                active: choice.current === index
                onClicked: choice.chosen(index)
            }
        }
    }

    Column {
        id: sections
        width: 136
        spacing: 6
        Repeater {
            model: [
                { name: "display", symbol: "sun", text: qsTr("Display") },
                { name: "wifi", symbol: "wifi", text: qsTr("Wi-Fi") },
                { name: "bluetooth", symbol: "bluetooth", text: qsTr("Bluetooth") },
                { name: "gps", symbol: "satellite", text: qsTr("GPS") },
                { name: "system", symbol: "cpu", text: qsTr("System") }
            ]
            MouseArea {
                id: entry
                required property var modelData
                readonly property bool current: page.section === modelData.name
                width: 136
                height: 46
                onClicked: {
                    page.closePassword();
                    page.section = modelData.name;
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: entry.current ? Theme.card : "transparent"
                }
                Icon {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    size: 20
                    name: entry.modelData.symbol
                    color: entry.current ? Theme.accent : Theme.textDim
                }
                Label {
                    x: 42
                    height: parent.height
                    text: entry.modelData.text
                    strong: entry.current
                }
            }
        }
    }

    Item {
        id: area
        anchors.left: sections.right
        anchors.leftMargin: 20
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        // --- Display ---
        Column {
            width: parent.width
            visible: page.section === "display"
            Line {
                text: qsTr("Colours")
                Choice {
                    options: [qsTr("Day"), qsTr("Night")]
                    current: Store.night ? 1 : 0
                    onChosen: index => Store.night = index === 1
                }
            }
            Line {
                text: qsTr("Units")
                Choice {
                    options: ["km", "mi"]
                    current: Store.miles ? 1 : 0
                    onChosen: index => Store.miles = index === 1
                }
            }
            Line {
                text: qsTr("Map")
                Choice {
                    options: [qsTr("North up"), qsTr("With the car")]
                    current: Store.headingUp ? 1 : 0
                    onChosen: index => Store.headingUp = index === 1
                }
            }
            Line {
                text: qsTr("Brightness")
                value: SystemInfo.hasBrightness ? "" : qsTr("Set it on the screen itself")
                LevelSlider {
                    visible: SystemInfo.hasBrightness
                    width: 200
                    from: 0.05
                    value: SystemInfo.brightness
                    Accessible.name: qsTr("Brightness")
                    onMoved: SystemInfo.brightness = value
                }
            }
            Line { text: qsTr("Date and time"); value: Store.date + "  " + Store.time }
        }

        // --- Wi-Fi ---
        Item {
            anchors.fill: parent
            visible: page.section === "wifi" && page.passwordFor === ""
            Line {
                id: wifiLine
                text: qsTr("Wi-Fi")
                value: Network.wifiPresent ? "" : qsTr("Not available")
                Toggle {
                    visible: Network.wifiPresent
                    checked: Network.wifiPowered
                    Accessible.name: qsTr("Wi-Fi")
                    onToggled: Network.setWifiPowered(checked)
                }
            }
            Label {
                id: wifiNote
                anchors.top: wifiLine.bottom
                width: parent.width
                height: text === "" ? 0 : 36
                text: Network.error !== "" ? Network.error
                    : Network.wifiPowered && Network.wifiNetworks.length === 0 ? qsTr("Looking for networks…")
                    : ""
                color: Network.error !== "" ? Theme.bad : Theme.textDim
            }
            ListView {
                anchors.top: wifiNote.bottom
                anchors.bottom: parent.bottom
                width: parent.width
                clip: true
                model: Network.wifiNetworks
                delegate: MouseArea {
                    id: network
                    required property var modelData
                    width: ListView.view.width
                    height: 48
                    onClicked: page.choose(modelData)
                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        color: network.pressed ? Theme.cardPressed : "transparent"
                    }
                    Icon {
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        size: 20
                        name: "wifi"
                        color: network.modelData.connected ? Theme.good : Theme.text
                        opacity: 0.35 + 0.65 * Math.min(1, network.modelData.strength / 70)
                    }
                    Label {
                        x: 40
                        height: parent.height
                        width: state.x - 48
                        text: network.modelData.name
                        strong: network.modelData.connected
                        font.pixelSize: 15
                    }
                    Label {
                        id: state
                        anchors.right: lock.left
                        anchors.rightMargin: 10
                        height: parent.height
                        text: network.modelData.connected ? qsTr("Connected")
                            : network.modelData.busy ? qsTr("Connecting…")
                            : network.modelData.saved ? qsTr("Saved") : ""
                        color: network.modelData.connected ? Theme.good : Theme.textDim
                        font.pixelSize: 13
                    }
                    Icon {
                        id: lock
                        anchors.right: forget.left
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        size: 16
                        name: network.modelData.secured ? "lock" : "lock-open"
                        color: Theme.textDim
                    }
                    IconButton {
                        id: forget
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        flat: true
                        enabled: network.modelData.saved
                        opacity: enabled ? 1 : 0
                        symbol: "trash-2"
                        symbolSize: 18
                        text: qsTr("Forget %1").arg(network.modelData.name)
                        onClicked: Network.forget(network.modelData.path)
                    }
                }
            }
        }
        Column {
            width: parent.width
            visible: page.section === "wifi" && page.passwordFor !== ""
            spacing: 12
            Label {
                width: parent.width
                text: qsTr("Password for %1").arg(page.passwordName)
                strong: true
                font.pixelSize: 16
            }
            Field {
                id: password
                width: parent.width
                symbol: "lock"
                placeholder: qsTr("Password")
                input.inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase
                onAccepted: page.join()
            }
            Row {
                spacing: 10
                PushButton { text: qsTr("Cancel"); onClicked: page.closePassword() }
                PushButton { active: true; text: qsTr("Connect"); enabled: password.text !== ""; onClicked: page.join() }
            }
        }

        // --- Bluetooth ---
        Column {
            width: parent.width
            visible: page.section === "bluetooth"
            spacing: 12
            Line {
                text: qsTr("Bluetooth")
                value: Network.bluetoothPresent ? "" : qsTr("Not available")
                Toggle {
                    visible: Network.bluetoothPresent
                    checked: Network.bluetoothPowered
                    Accessible.name: qsTr("Bluetooth")
                    onToggled: Network.setBluetoothPowered(checked)
                }
            }
            Label {
                width: parent.width
                wrapMode: Text.WordWrap
                color: Theme.textDim
                text: qsTr("Pair devices with bluetoothctl in the terminal.")
            }
        }

        // --- GPS ---
        Column {
            width: parent.width
            visible: page.section === "gps"
            Line {
                text: qsTr("Receiver")
                value: Gps.fix ? qsTr("Position found")
                     : Gps.receiver ? qsTr("Waiting for satellites") : qsTr("Not connected")
            }
            Line {
                text: qsTr("Satellites")
                value: qsTr("%1 used of %2").arg(Gps.satellitesUsed).arg(Gps.satellitesSeen)
            }
            Line {
                text: qsTr("Position")
                value: Navigator.positionKnown
                       ? Navigator.position.latitude.toFixed(5) + ", " + Navigator.position.longitude.toFixed(5)
                       : qsTr("Unknown")
            }
            Line {
                text: qsTr("Altitude")
                value: Gps.fix ? qsTr("%1 m").arg(Math.round(Gps.altitude)) : "–"
            }
            Label {
                width: parent.width
                height: 60
                wrapMode: Text.WordWrap
                color: Theme.textDim
                visible: !Gps.receiver
                text: qsTr("Plug in a USB GPS receiver. Without one, hold a finger on the map to set where you are, and the car drives in demo mode.")
            }
        }

        // --- System ---
        Column {
            width: parent.width
            visible: page.section === "system"
            Line { text: qsTr("Board"); value: SystemInfo.board }
            Line { text: qsTr("Address"); value: SystemInfo.addresses || qsTr("Not connected") }
            Line {
                text: qsTr("Load")
                value: (isNaN(SystemInfo.cpuTemperature) ? "" : qsTr("%1 °C, ").arg(Math.round(SystemInfo.cpuTemperature)))
                     + qsTr("%1 of %2 MB, up %3").arg(SystemInfo.memoryUsedMb).arg(SystemInfo.memoryTotalMb).arg(SystemInfo.uptime)
            }
            Label {
                width: parent.width
                height: 44
                text: SystemInfo.versions
                color: Theme.textDim
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
            Row {
                visible: page.confirm === ""
                spacing: 5
                PushButton { symbol: "terminal"; symbolSize: 18; text: qsTr("Terminal"); onClicked: SystemControl.openTerminal() }
                PushButton { symbol: "rotate-cw"; symbolSize: 18; text: qsTr("Restart"); onClicked: page.confirm = "reboot" }
                PushButton { symbol: "power"; symbolSize: 18; text: qsTr("Power off"); tint: Theme.bad; onClicked: page.confirm = "power off" }
            }
            Row {
                visible: page.confirm !== ""
                spacing: 10
                Label {
                    height: 44
                    text: page.confirm === "reboot" ? qsTr("Restart now?") : qsTr("Power off now?")
                    strong: true
                }
                PushButton { text: qsTr("Cancel"); onClicked: page.confirm = "" }
                PushButton {
                    active: true
                    fill: Theme.bad
                    text: page.confirm === "reboot" ? qsTr("Restart") : qsTr("Power off")
                    onClicked: {
                        if (page.confirm === "reboot")
                            SystemControl.reboot();
                        else
                            SystemControl.powerOff();
                        page.confirm = "";
                    }
                }
            }
        }
    }
}
