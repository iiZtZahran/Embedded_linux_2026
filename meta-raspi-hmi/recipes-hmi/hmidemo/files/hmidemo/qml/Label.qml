import QtQuick

Text {
    property bool strong: false

    color: Theme.text
    font.family: "Inter"
    font.pixelSize: 14
    font.weight: strong ? Font.DemiBold : Font.Normal
    elide: Text.ElideRight
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
