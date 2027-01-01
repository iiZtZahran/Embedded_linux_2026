pragma ComponentBehavior: Bound
import QtQuick

AppPage {
    id: page

    property string entry: "0"
    property real stored: 0
    property string operation
    property bool fresh: true // The next digit starts a new number.

    function press(key: string) {
        if (/[0-9.]/.test(key)) {
            if (fresh) {
                entry = key === "." ? "0." : key;
                fresh = false;
            } else if (entry.length < 12 && !(key === "." && entry.includes("."))) {
                entry = entry === "0" && key !== "." ? key : entry + key;
            }
        } else if (key === "C") {
            entry = "0";
            operation = "";
            fresh = true;
        } else if (key === "⌫") {
            if (!fresh)
                entry = entry.slice(0, -1).replace(/^-?$/, "0");
        } else if (key === "±") {
            entry = show(-Number(entry));
        } else if (key === "%") {
            entry = show(Number(entry) / 100);
            fresh = true;
        } else {
            if (operation !== "" && !fresh)
                entry = show(calculate(stored, Number(entry)));
            stored = Number(entry);
            operation = key === "=" ? "" : key;
            fresh = true;
        }
    }

    function calculate(a: real, b: real): real {
        switch (operation) {
        case "+": return a + b;
        case "−": return a - b;
        case "×": return a * b;
        default: return a / b;
        }
    }

    function show(value: real): string {
        // Ten digits hide rounding such as 0.1 + 0.2.
        return isFinite(value) ? String(Number(value.toPrecision(10))) : qsTr("Error");
    }

    title: qsTr("Calculator")

    Label {
        id: display
        width: parent.width
        height: 64
        rightPadding: 14
        horizontalAlignment: Text.AlignRight
        text: page.entry
        strong: true
        font.pixelSize: 42
        fontSizeMode: Text.HorizontalFit
    }

    Grid {
        id: keys
        anchors.top: display.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        columns: 4
        spacing: 8

        Repeater {
            model: ["C", "±", "%", "÷", "7", "8", "9", "×", "4", "5", "6", "−",
                    "1", "2", "3", "+", "0", ".", "⌫", "="]
            PushButton {
                required property string modelData
                readonly property bool operator: "÷×−+=".includes(modelData)
                width: (keys.width - 24) / 4
                height: (keys.height - 32) / 5
                text: modelData
                font.pixelSize: 20
                active: modelData === "=" || (operator && page.operation === modelData && page.fresh)
                tint: active ? Theme.accentText : operator ? Theme.accent : Theme.text
                onClicked: page.press(modelData)
            }
        }
    }
}
