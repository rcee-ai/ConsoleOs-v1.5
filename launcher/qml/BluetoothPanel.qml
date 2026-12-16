import QtQuick

Item {
    id: p
    property var devices: []
    property int index: 0
    property bool busy: false
    property string status: ""
    readonly property var hints: [{ b: "A", t: "Pair or connect" }, { b: "Y", t: "Scan" }, { b: "B", t: "Back" }]

    function enter() { scan() }
    function scan() { busy = true; status = "Scanning for devices. Put your controller in pairing mode."; backend.scanBluetooth() }

    function handleKey(k) {
        if (busy) return false
        if (k === Qt.Key_Up && index > 0) { index--; Sfx.move(); return true }
        if (k === Qt.Key_Down && index < devices.length - 1) { index++; Sfx.move(); return true }
        if (k === Qt.Key_Y) { Sfx.select(); scan(); return true }
        if ((k === Qt.Key_Return || k === Qt.Key_Enter) && devices.length) {
            var d = devices[index]
            Sfx.select()
            busy = true
            status = d.connected ? "Disconnecting" : (d.paired ? "Connecting" : "Pairing. This takes about 20 seconds.")
            backend.toggleBluetooth(d.mac, d.paired, d.connected)
            return true
        }
        return false
    }

    Connections {
        target: backend
        function onBtScanned(list) {
            p.devices = list; p.busy = false
            p.index = Math.min(p.index, Math.max(0, list.length - 1))
            if (p.status.indexOf("Scanning") === 0)
                p.status = list.length ? "" : "No devices found. Press Y to scan again."
        }
        function onBtResult(ok, msg) { p.status = msg; p.busy = false }
    }

    Text {
        id: head
        text: "Bluetooth"
        font.family: Theme.family; font.pixelSize: Theme.px(46); font.bold: true
        color: Theme.text
    }
    Text {
        anchors { top: head.bottom; topMargin: Theme.px(4) }
        width: parent.width
        elide: Text.ElideRight
        text: p.status
        font.family: Theme.family; font.pixelSize: Theme.px(26)
        color: p.busy ? Theme.info : Theme.dim
    }
    ListView {
        id: list
        anchors { top: head.bottom; topMargin: Theme.px(56); left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        model: p.devices
        spacing: Theme.px(10)
        delegate: Rectangle {
            required property var modelData
            required property int index
            width: list.width; height: Theme.px(84); radius: Theme.px(16)
            color: index === p.index ? Qt.rgba(1, 1, 1, 0.95) : Theme.panel
            Text {
                anchors { left: parent.left; leftMargin: Theme.px(26); verticalCenter: parent.verticalCenter }
                text: modelData.name
                font.family: Theme.family; font.pixelSize: Theme.px(32); font.bold: modelData.connected
                color: index === p.index ? "#10121c" : Theme.text
            }
            Text {
                anchors { right: parent.right; rightMargin: Theme.px(26); verticalCenter: parent.verticalCenter }
                text: modelData.connected ? "Connected" : (modelData.paired ? "Paired" : "New")
                font.family: Theme.family; font.pixelSize: Theme.px(24)
                color: modelData.connected ? (index === p.index ? "#12823f" : Theme.good) : Theme.faint
            }
        }
    }
}
