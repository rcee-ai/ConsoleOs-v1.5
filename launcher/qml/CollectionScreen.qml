import QtQuick
Item {
    id: root
    property string mode: "mygames"
    property string title: "My games"
    property var items: []
    property int index: 0
    signal activated(var item)
    signal closed()
    readonly property var hints: mode === "media" ? [{ b: "A", t: "Play media" }, { b: "X", t: "Cast screen" }, { b: "B", t: "Back" }] : [{ b: "A", t: "Open" }, { b: "B", t: "Back" }]
    function handleKey(k) {
        if (k === Qt.Key_Escape || k === Qt.Key_Back) { Sfx.back(); closed(); return }
        if (mode === "media" && k === Qt.Key_X) { backend.startScreenCast(); return }
        if (k === Qt.Key_Left && index > 0) { index--; Sfx.move(); return }
        if (k === Qt.Key_Right && index < items.length - 1) { index++; Sfx.move(); return }
        if (k === Qt.Key_Up && index >= 4) { index -= 4; Sfx.move(); return }
        if (k === Qt.Key_Down && index + 4 < items.length) { index += 4; Sfx.move(); return }
        if ((k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) && items.length) { Sfx.select(); activated(items[index]) }
    }
    onItemsChanged: index = Math.min(index, Math.max(0, items.length - 1))
    Column {
        anchors.fill: parent; spacing: Theme.px(20)
        Row {
            width: parent.width; spacing: Theme.px(24)
            Text { text: root.title; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(46); font.bold: true }
            Rectangle {
                visible: root.mode === "media"; width: Theme.px(190); height: Theme.px(48); radius: Theme.px(12); color: Theme.panelStrong
                Row { anchors.centerIn: parent; spacing: Theme.px(9)
                    Glyph { width: Theme.px(20); height: width; kind: "display"; color: Theme.text }
                    Text { text: "Cast screen"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(16) }
                }
                MouseArea { anchors.fill: parent; onClicked: backend.startScreenCast() }
            }
        }
        Text {
            visible: root.items.length === 0
            text: root.mode === "media" ? "No music or videos found. Add files to Music or Videos, or connect a USB drive."
                 : root.mode === "mygames" ? "No games installed yet. Add games from Settings or connect a USB drive."
                 : "Your games and media will appear here."
            color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(20); wrapMode: Text.WordWrap; width: parent.width
        }
        GridView {
            id: grid; width: parent.width; height: parent.height - Theme.px(80); visible: root.items.length > 0; clip: true
            cellWidth: width / 4; cellHeight: Theme.px(190); model: root.items; currentIndex: root.index
            delegate: Item {
                required property var modelData
                required property int index
                width: grid.cellWidth; height: grid.cellHeight
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: Theme.px(8); rightMargin: Theme.px(8); topMargin: Theme.px(4) }
                    height: Theme.px(142); radius: Theme.px(12); clip: true; color: modelData.color || "#263653"
                    border.width: root.index === index ? Theme.px(3) : 1; border.color: root.index === index ? "#ffffff" : Theme.panelStrong
                    Image { anchors.fill: parent; visible: !!(modelData.cover || modelData.icon); source: modelData.cover || modelData.icon || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    Glyph { anchors.centerIn: parent; width: Theme.px(42); height: width; visible: !(modelData.cover || modelData.icon); kind: modelData.kind === "media" ? (modelData.mediaType === "video" ? "display" : "volume") : "plus"; color: Theme.text }
                }
                Text {
                    anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: Theme.px(151); leftMargin: Theme.px(10); rightMargin: Theme.px(10) }
                    text: modelData.name; color: root.index === index ? Theme.text : Theme.dim
                    font.family: Theme.family; font.pixelSize: Theme.px(16); font.bold: root.index === index; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
                }
                MouseArea { anchors.fill: parent; onClicked: { if (root.index === index) root.activated(modelData); else root.index = index } }
            }
        }
    }
}
