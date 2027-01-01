pragma ComponentBehavior: Bound
import QtQuick

// On-screen keyboard. It opens whenever a text field has the focus.
Rectangle {
    id: keyboard

    property var target: null // TextInput
    property bool shift: false
    property bool symbols: false

    readonly property var letters: ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
    readonly property var signs: ["1234567890", "@#$%&-+()", "*\"':;!?/_"]
    readonly property var moreSigns: ["[]{}<>^~|\\", "=€£°§,.`", ""]

    function type(text: string) {
        target.insert(target.cursorPosition, text);
        shift = false;
    }

    function erase() {
        if (target.selectedText !== "")
            target.remove(target.selectionStart, target.selectionEnd);
        else
            target.remove(target.cursorPosition - 1, target.cursorPosition);
    }

    onTargetChanged: {
        shift = false;
        symbols = false;
    }

    color: Theme.panel
    border.color: Theme.line

    MouseArea { anchors.fill: parent }

    component Key: PushButton {
        width: 64
        height: 42
        font.pixelSize: 17
    }

    Column {
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: 3

            Row {
                id: keyRow

                required property int index
                readonly property string keys: (!keyboard.symbols ? keyboard.letters
                                                : keyboard.shift ? keyboard.moreSigns
                                                                 : keyboard.signs)[index]

                anchors.horizontalCenter: parent?.horizontalCenter
                spacing: 6

                Key {
                    visible: keyRow.index === 2
                    width: 88
                    symbol: keyboard.symbols ? "" : "arrow-big-up"
                    text: keyboard.symbols ? "#+=" : ""
                    active: keyboard.shift
                    onClicked: keyboard.shift = !keyboard.shift
                }
                Repeater {
                    model: keyRow.keys.length

                    Key {
                        required property int index
                        text: keyboard.shift ? keyRow.keys[index].toUpperCase() : keyRow.keys[index]
                        onClicked: keyboard.type(text)
                    }
                }
                Key {
                    visible: keyRow.index === 2
                    width: 88
                    symbol: "delete"
                    autoRepeat: true
                    onClicked: keyboard.erase()
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Key {
                width: 88
                text: keyboard.symbols ? "abc" : "123"
                onClicked: {
                    keyboard.symbols = !keyboard.symbols;
                    keyboard.shift = false;
                }
            }
            Key { text: ","; onClicked: keyboard.type(text) }
            Key { width: 300; text: qsTr("space"); onClicked: keyboard.type(" ") }
            Key { text: "."; onClicked: keyboard.type(text) }
            Key {
                width: 120
                symbol: "check"
                active: true
                onClicked: keyboard.target.accepted()
            }
        }
    }
}
