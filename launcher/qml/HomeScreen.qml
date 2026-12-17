import QtQuick

Item {
    id: root
    property var items: []
    property int currentIndex: 0
    readonly property var current: items.length > 0 ? items[Math.min(currentIndex, items.length - 1)] : null
    readonly property var hints: [{ b: "A", t: "Select" }, { b: "Start", t: "Power" }]
    readonly property real tileW: Theme.px(360)
    readonly property real tileH: Theme.px(220)
    signal activated(var item)
    signal powerRequested()

    onItemsChanged: if (currentIndex >= items.length) currentIndex = Math.max(0, items.length - 1)

    function move(d) {
        var n = Math.max(0, Math.min(items.length - 1, currentIndex + d))
        if (n !== currentIndex) { currentIndex = n; Sfx.move() }
    }

    function handleKey(k) {
        if (k === Qt.Key_Left) move(-1)
        else if (k === Qt.Key_Right) move(1)
        else if (k === Qt.Key_PageUp) move(-4)
        else if (k === Qt.Key_PageDown) move(4)
        else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
            if (current) { Sfx.select(); activated(current) }
        }
        else if (k === Qt.Key_Menu) powerRequested()
    }

    Column {
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: Theme.px(12) }
        spacing: Theme.px(8)

        Text {
            text: "GAMES"
            font.family: Theme.family
            font.pixelSize: Theme.px(22)
            font.letterSpacing: Theme.px(4)
            font.bold: true
            color: Theme.dim
        }
        Text {
            text: "Your games"
            font.family: Theme.family
            font.pixelSize: Theme.px(48)
            font.bold: true
            color: Theme.text
        }
    }

    ListView {
        id: rail
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: Theme.px(112) }
        height: root.tileH + Theme.px(30)
        orientation: ListView.Horizontal
        interactive: false
        spacing: Theme.px(24)
        model: root.items
        currentIndex: root.currentIndex
        leftMargin: Theme.px(8)
        rightMargin: Theme.px(80)
        highlightMoveDuration: 260
        delegate: Tile {
            required property var modelData
            required property int index
            width: root.tileW
            height: rail.height
            item: modelData
            selected: index === root.currentIndex
        }
    }

    Rectangle {
        anchors { left: parent.left; leftMargin: Theme.px(8); right: parent.right; rightMargin: Theme.px(80); top: rail.bottom; topMargin: Theme.px(24) }
        height: 1
        color: Qt.rgba(1, 1, 1, 0.14)
    }

    Column {
        anchors { left: parent.left; leftMargin: Theme.px(8); top: rail.bottom; topMargin: Theme.px(52) }
        spacing: Theme.px(8)
        Text {
            text: root.current ? root.current.name : "No games"
            font.family: Theme.family
            font.pixelSize: Theme.px(54)
            font.bold: true
            color: Theme.text
        }
        Text {
            text: root.current ? (root.current.sub || (root.current.kind === "settings" ? "System settings" : root.current.kind === "power" ? "Power options" : "Ready to play")) : ""
            font.family: Theme.family
            font.pixelSize: Theme.px(25)
            color: Theme.dim
        }
    }

    Text {
        visible: backend.games.length === 0
        anchors { right: parent.right; rightMargin: Theme.px(80); top: rail.bottom; topMargin: Theme.px(58) }
        width: Theme.px(520)
        horizontalAlignment: Text.AlignRight
        wrapMode: Text.WordWrap
        text: "No games found yet. Install Steam or an emulator, or add games to your Games folder. Settings > About shows the folder location."
        font.family: Theme.family
        font.pixelSize: Theme.px(22)
        color: Theme.faint
    }
}
