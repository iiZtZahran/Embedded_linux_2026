pragma ComponentBehavior: Bound
import QtQuick

// The number game 2048. Swipe, or use the arrow keys.
AppPage {
    id: page

    property var cells: []
    property int score: 0
    property bool over: false

    function restart() {
        cells = Array(16).fill(0);
        score = 0;
        over = false;
        addTile();
        addTile();
    }

    function addTile() {
        const empty = cells.map((value, i) => value === 0 ? i : -1).filter(i => i >= 0);
        const next = cells.slice();
        next[empty[Math.floor(Math.random() * empty.length)]] = Math.random() < 0.9 ? 2 : 4;
        cells = next;
    }

    // Cells of one line, starting at the side that the tiles move to.
    function line(direction: string, n: int): var {
        return [0, 1, 2, 3].map(i => {
            switch (direction) {
            case "left": return n * 4 + i;
            case "right": return n * 4 + 3 - i;
            case "up": return i * 4 + n;
            default: return (3 - i) * 4 + n;
            }
        });
    }

    function slide(board: var, direction: string): var {
        const next = board.slice();
        let points = 0;
        for (let n = 0; n < 4; ++n) {
            const places = line(direction, n);
            const values = places.map(i => board[i]).filter(value => value > 0);
            for (let i = 0; i < values.length - 1; ++i) {
                if (values[i] === values[i + 1]) {
                    values[i] *= 2;
                    points += values[i];
                    values.splice(i + 1, 1);
                }
            }
            places.forEach((place, i) => next[place] = values[i] ?? 0);
        }
        return { cells: next, points: points, moved: next.some((value, i) => value !== board[i]) };
    }

    function move(direction: string) {
        const result = slide(cells, direction);
        if (!result.moved)
            return;
        cells = result.cells;
        score += result.points;
        if (score > Store.bestScore)
            Store.bestScore = score;
        addTile();
        over = !["left", "right", "up", "down"].some(way => slide(cells, way).moved);
    }

    title: "2048"
    focus: true
    Keys.onLeftPressed: move("left")
    Keys.onRightPressed: move("right")
    Keys.onUpPressed: move("up")
    Keys.onDownPressed: move("down")
    Component.onCompleted: {
        restart();
        forceActiveFocus();
    }

    Column {
        width: 130
        spacing: 14
        Label { text: qsTr("Score"); color: Theme.textDim }
        Label { text: page.score; strong: true; font.pixelSize: 30 }
        Label { text: qsTr("Best"); color: Theme.textDim }
        Label { text: Store.bestScore; strong: true; font.pixelSize: 20 }
        PushButton { width: 120; symbol: "rotate-cw"; symbolSize: 18; text: qsTr("New"); onClicked: page.restart() }
        Label {
            width: parent.width
            visible: page.over
            text: qsTr("No more moves")
            color: Theme.bad
            strong: true
        }
    }

    Rectangle {
        id: board
        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: 50
        width: Math.min(parent.height, parent.width - 150)
        height: width
        radius: Theme.radius
        color: Theme.card

        Grid {
            anchors.centerIn: parent
            columns: 4
            spacing: 8
            Repeater {
                model: 16
                Rectangle {
                    required property int index
                    readonly property int value: page.cells[index] ?? 0
                    readonly property int step: value > 0 ? Math.log2(value) : 0
                    width: (board.width - 40) / 4
                    height: width
                    radius: 10
                    color: value === 0 ? Theme.panel
                                       : Qt.hsla((0.6 + step * 0.055) % 1, 0.55, 0.42, 1)
                    Label {
                        anchors.centerIn: parent
                        visible: parent.value > 0
                        text: parent.value
                        color: "#ffffff"
                        strong: true
                        font.pixelSize: parent.value > 999 ? 20 : 26
                    }
                }
            }
        }
        MouseArea {
            property point start
            anchors.fill: parent
            preventStealing: true
            onPressed: mouse => start = Qt.point(mouse.x, mouse.y)
            onReleased: mouse => {
                const dx = mouse.x - start.x;
                const dy = mouse.y - start.y;
                if (Math.max(Math.abs(dx), Math.abs(dy)) < 20)
                    return;
                if (Math.abs(dx) > Math.abs(dy))
                    page.move(dx > 0 ? "right" : "left");
                else
                    page.move(dy > 0 ? "down" : "up");
            }
        }
    }
}
