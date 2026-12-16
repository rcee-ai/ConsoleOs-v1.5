import QtQuick

Item {
    id: root
    property var items: []
    property int currentIndex: 0
    readonly property var current: items.length > 0 ? items[Math.min(currentIndex, items.length - 1)] : null
    readonly property var hints: [{ b: "A", t: "Select" }, { b: "Start", t: "Power" }]
    readonly property real tileW: Theme.px(340)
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

    ListView {
        id: rail
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: root.height * 0.09 }
        height: Theme.px(440)
        orientation: ListView.Horizontal
        interactive: false
        model: root.items
        currentIndex: root.currentIndex
        leftMargin: (width - root.tileW) / 2
        rightMargin: leftMargin
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: leftMargin
        preferredHighlightEnd: leftMargin + root.tileW
        highlightMoveDuration: 300
        delegate: Tile {
            required property var modelData
            required property int index
            width: root.tileW; height: rail.height
            item: modelData
            selected: index === root.currentIndex
        }
    }

    Column {
        anchors { left: parent.left; leftMargin: Theme.px(140); top: rail.bottom; topMargin: Theme.px(18) }
        spacing: Theme.px(6)
        Text {
            text: root.current ? root.current.name : ""
            font.family: Theme.family; font.pixelSize: Theme.px(68); font.bold: true
            color: Theme.text
        }
        Text {
            text: root.current ? root.current.sub : ""
            font.family: Theme.family; font.pixelSize: Theme.px(30)
            color: Theme.dim
        }
    }

    Text {
        visible: backend.games.length === 0
        anchors { right: parent.right; rightMargin: Theme.px(140); top: rail.bottom; topMargin: Theme.px(40) }
        width: Theme.px(620)
        horizontalAlignment: Text.AlignRight
        wrapMode: Text.WordWrap
        text: "No games yet. Install Steam or an emulator, or put games in the Games folder. Settings > About shows where."
        font.family: Theme.family; font.pixelSize: Theme.px(26)
        color: Theme.faint
    }
}
