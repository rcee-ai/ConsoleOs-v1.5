import QtQuick

Item {
    id: p
    property var rows: []
    property bool busy: false
    property string status: ""
    property bool ok: true
    readonly property var hints: [{ b: "A", t: "Update system" }, { b: "B", t: "Back" }]
    function enter() { rows = backend.systemInfo() }
    Component.onCompleted: rows = backend.systemInfo()
    function handleKey(k) {
        if ((k === Qt.Key_Return || k === Qt.Key_Enter) && !busy) {
            Sfx.select(); busy = true; ok = true; status = "Updating. This can take several minutes. Don't turn the console off."
            backend.updateSystem()
            return true
        }
        return busy
    }
    Connections {
        target: backend
        function onUpdateDone(good, msg) { p.busy = false; p.ok = good; p.status = msg }
    }

    Text {
        id: head
        text: "About"
        font.family: Theme.family; font.pixelSize: Theme.px(46); font.bold: true
        color: Theme.text
    }
    Column {
        anchors { top: head.bottom; topMargin: Theme.px(40); left: parent.left; right: parent.right }
        spacing: Theme.px(22)
        Repeater {
            model: p.rows
            delegate: Row {
                required property var modelData
                spacing: Theme.px(30)
                Text { width: Theme.px(230); text: modelData.k; font.family: Theme.family; font.pixelSize: Theme.px(28); color: Theme.faint }
                Text { width: p.width - Theme.px(270); elide: Text.ElideRight; text: modelData.v; font.family: Theme.family; font.pixelSize: Theme.px(30); color: Theme.text }
            }
        }
    }
    Text {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        wrapMode: Text.WordWrap
        text: p.status
        font.family: Theme.family; font.pixelSize: Theme.px(28)
        color: p.busy ? Theme.info : (p.ok ? Theme.good : Theme.bad)
    }
}
