import QtQuick

// Copies Windows game folders from a USB drive onto the console's own disk.
Item {
    id: p
    property string mode: "drives"      // drives | games | copying | done
    property var drives: []
    property var found: []
    property string dev: ""
    property int index: 0
    property bool busy: false
    property int progress: 0
    property string status: ""
    property bool ok: true
    readonly property var list: mode === "drives" ? drives : found
    readonly property var hints: mode === "copying" ? [{ b: "", t: "Copying. Please wait." }]
                               : mode === "done" ? [{ b: "A", t: "OK" }]
                               : mode === "games" ? [{ b: "A", t: "Copy to console" }, { b: "B", t: "Back" }]
                               : [{ b: "A", t: "Open drive" }, { b: "Y", t: "Refresh" }, { b: "B", t: "Back" }]

    function enter() { mode = "drives"; refresh() }
    function refresh() { busy = true; index = 0; status = "Looking for USB drives"; backend.listDrives() }

    function handleKey(k) {
        if (mode === "copying") return true
        if (mode === "done") {
            if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Escape) { Sfx.select(); mode = "drives"; refresh() }
            return true
        }
        if (busy) return k === Qt.Key_Escape && mode === "games" ? goBack() : false
        if (k === Qt.Key_Up && index > 0) { index--; Sfx.move(); return true }
        if (k === Qt.Key_Down && index < list.length - 1) { index++; Sfx.move(); return true }
        if (k === Qt.Key_Y && mode === "drives") { Sfx.select(); refresh(); return true }
        if (k === Qt.Key_Escape && mode === "games") return goBack()
        if ((k === Qt.Key_Return || k === Qt.Key_Enter) && list.length) {
            Sfx.select()
            if (mode === "drives") {
                dev = drives[index].dev; busy = true; status = "Reading the drive"; backend.scanDrive(dev)
            } else {
                var g = found[index]
                mode = "copying"; progress = 0; status = "Copying " + g.name
                backend.importGame(g.path, g.exe, g.name)
            }
            return true
        }
        return false
    }
    function goBack() { Sfx.back(); backend.ejectDrive(dev); mode = "drives"; refresh(); return true }

    Connections {
        target: backend
        function onUsbDrives(l) {
            p.drives = l; p.busy = false; p.index = 0
            p.status = l.length ? "" : "No USB drive found. Plug one in and press Y."
        }
        function onUsbGames(l) {
            p.found = l; p.busy = false; p.index = 0
            if (l.length) { p.mode = "games"; p.status = "" }
            else { backend.ejectDrive(p.dev); p.status = "No Windows games found on that drive." }
        }
        function onImportProgress(v) { p.progress = v }
        function onImportDone(ok, msg) {
            p.ok = ok
            p.status = msg
            if (p.mode === "copying") { p.mode = "done"; backend.ejectDrive(p.dev) }
            else { p.busy = false }
        }
    }

    Text {
        id: head
        text: p.mode === "games" ? "Choose a game to copy" : "Add games from USB"
        font.family: Theme.family; font.pixelSize: Theme.px(46); font.bold: true
        color: Theme.text
    }
    Text {
        anchors { top: head.bottom; topMargin: Theme.px(4) }
        width: parent.width
        elide: Text.ElideRight
        text: p.status
        font.family: Theme.family; font.pixelSize: Theme.px(26)
        color: p.mode === "done" && !p.ok ? Theme.bad : (p.busy || p.mode === "copying" ? Theme.info : Theme.dim)
    }

    ListView {
        id: lv
        visible: p.mode === "drives" || p.mode === "games"
        anchors { top: head.bottom; topMargin: Theme.px(56); left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        model: p.list
        spacing: Theme.px(10)
        currentIndex: p.index
        delegate: Rectangle {
            required property var modelData
            required property int index
            width: lv.width; height: Theme.px(92); radius: Theme.px(16)
            color: index === p.index ? Qt.rgba(1, 1, 1, 0.95) : Theme.panel
            readonly property color ink: index === p.index ? "#10121c" : Theme.text
            Text {
                anchors { left: parent.left; leftMargin: Theme.px(26); top: parent.top; topMargin: Theme.px(12) }
                text: p.mode === "drives" ? modelData.label : modelData.name
                font.family: Theme.family; font.pixelSize: Theme.px(32); font.bold: true
                color: parent.ink
            }
            Text {
                anchors { left: parent.left; leftMargin: Theme.px(26); bottom: parent.bottom; bottomMargin: Theme.px(10) }
                text: p.mode === "drives" ? modelData.dev + "  (" + modelData.fs + ")" : "Starts with " + modelData.exe
                font.family: Theme.family; font.pixelSize: Theme.px(22)
                color: index === p.index ? "#4a4f66" : Theme.faint
            }
            Text {
                anchors { right: parent.right; rightMargin: Theme.px(26); verticalCenter: parent.verticalCenter }
                text: modelData.size
                font.family: Theme.family; font.pixelSize: Theme.px(26)
                color: parent.ink
            }
        }
    }

    Column {
        visible: p.mode === "copying"
        anchors.centerIn: parent
        width: parent.width * 0.85
        spacing: Theme.px(26)
        Text {
            text: p.progress + "%"
            font.family: Theme.family; font.pixelSize: Theme.px(120); font.bold: true
            color: Theme.text
        }
        Rectangle {
            width: parent.width; height: Theme.px(22); radius: height / 2
            color: Theme.panelStrong
            Rectangle {
                width: parent.width * p.progress / 100; height: parent.height; radius: height / 2
                color: Theme.text
                Behavior on width { NumberAnimation { duration: 150 } }
            }
        }
        Text {
            text: "Large games take a few minutes. Don't unplug the drive."
            font.family: Theme.family; font.pixelSize: Theme.px(26)
            color: Theme.dim
        }
    }

    Text {
        visible: p.mode === "done"
        anchors.centerIn: parent
        width: parent.width * 0.85
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: p.ok ? "Done" : "Something went wrong"
        font.family: Theme.family; font.pixelSize: Theme.px(80); font.bold: true
        color: p.ok ? Theme.good : Theme.bad
    }
}
