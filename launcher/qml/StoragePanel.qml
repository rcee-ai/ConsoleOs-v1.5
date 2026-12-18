import QtQuick

// Disk space and game removal.
Item {
    id: p
    property var info: ({ total: "", free: "", usedPct: 0, games: [] })
    property string mode: "list"       // list | confirm | busy
    property int index: 0
    property string status: ""
    property bool ok: true
    readonly property var games: info.games
    readonly property var hints: mode === "confirm" ? [{ b: "A", t: "Delete for good" }, { b: "B", t: "Cancel" }]
                               : mode === "busy" ? [{ b: "", t: "Working..." }]
                               : [{ b: "A", t: "Remove game" }, { b: "X", t: "Clean cache" }, { b: "B", t: "Back" }]

    function enter() { mode = "list"; status = "Measuring"; ok = true; backend.scanStorage() }

    function handleKey(k) {
        if (mode === "busy") return true
        if (mode === "confirm") {
            if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                Sfx.select(); mode = "busy"; status = "Removing " + games[index].name; backend.deleteGame(games[index].path)
            } else if (k === Qt.Key_Escape) { Sfx.back(); mode = "list" }
            return true
        }
        if (k === Qt.Key_X) {
            Sfx.select(); mode = "busy"; status = "Cleaning regenerable cache"; backend.cleanStorageCache(); return true
        }
        if (k === Qt.Key_Up && index > 0) { index--; Sfx.move(); return true }
        if (k === Qt.Key_Down && index < games.length - 1) { index++; Sfx.move(); return true }
        if ((k === Qt.Key_Return || k === Qt.Key_Enter) && games.length) { Sfx.select(); mode = "confirm"; return true }
        return false
    }

    Connections {
        target: backend
        function onStorageScanned(d) {
            p.info = d; p.index = Math.min(p.index, Math.max(0, d.games.length - 1))
            if (p.mode !== "busy") p.status = ""
        }
        function onStorageResult(good, msg) { p.ok = good; p.status = msg; p.mode = "list"; backend.scanStorage() }
    }

    Text {
        id: head
        text: "Storage"
        font.family: Theme.family; font.pixelSize: Theme.px(46); font.bold: true
        color: Theme.text
    }
    Text {
        anchors { top: head.bottom; topMargin: Theme.px(4) }
        width: parent.width; elide: Text.ElideRight
        text: p.status
        font.family: Theme.family; font.pixelSize: Theme.px(26)
        color: p.mode === "busy" || p.status === "Measuring" ? Theme.info : (p.ok ? Theme.dim : Theme.bad)
    }

    Column {
        id: usage
        anchors { top: head.bottom; topMargin: Theme.px(60); left: parent.left; right: parent.right }
        spacing: Theme.px(12)
        Row {
            spacing: Theme.px(14)
            Text { text: p.info.free; font.family: Theme.family; font.pixelSize: Theme.px(56); font.bold: true; color: p.info.usedPct > 92 ? Theme.bad : Theme.text }
            Text { text: "free of " + p.info.total; anchors.baseline: parent.children[0].baseline; font.family: Theme.family; font.pixelSize: Theme.px(28); color: Theme.dim }
        }
        Rectangle {
            width: parent.width; height: Theme.px(16); radius: height / 2
            color: Theme.panelStrong
            Rectangle {
                width: parent.width * p.info.usedPct / 100; height: parent.height; radius: height / 2
                color: p.info.usedPct > 92 ? Theme.bad : Theme.text
            }
        }
    }

    Text {
        anchors { left: parent.left; right: parent.right; top: usage.bottom; topMargin: Theme.px(14) }
        text: "Storage Sense  ·  " + (p.info.cacheSize || "0 MB") + " regenerable cache"
        color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(18)
    }

    ListView {
        id: lv
        anchors { top: usage.bottom; topMargin: Theme.px(54); left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        model: p.games
        spacing: Theme.px(10)
        currentIndex: p.index
        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property bool on: index === p.index
            readonly property bool asking: on && p.mode === "confirm"
            width: lv.width; height: Theme.px(80); radius: Theme.px(16)
            color: asking ? Theme.bad : (on ? Qt.rgba(1, 1, 1, 0.95) : Theme.panel)
            Text {
                anchors { left: parent.left; leftMargin: Theme.px(26); verticalCenter: parent.verticalCenter }
                text: asking ? "Delete " + modelData.name + "?" : modelData.name
                font.family: Theme.family; font.pixelSize: Theme.px(30); font.bold: true
                color: asking ? "white" : (on ? "#10121c" : Theme.text)
            }
            Text {
                anchors { right: parent.right; rightMargin: Theme.px(26); verticalCenter: parent.verticalCenter }
                text: modelData.size
                font.family: Theme.family; font.pixelSize: Theme.px(26)
                color: asking ? "white" : (on ? "#10121c" : Theme.text)
            }
        }
        Text {
            visible: p.games.length === 0
            text: "No copied games yet."
            font.family: Theme.family; font.pixelSize: Theme.px(26); color: Theme.faint
        }
    }
}
