import QtQuick

Item {
    id: p
    property var networks: []
    property int index: 0
    property bool busy: false
    property string status: ""
    readonly property var hints: [{ b: "A", t: "Connect" }, { b: "X", t: "Forget" }, { b: "Y", t: "Rescan" }, { b: "B", t: "Back" }]
    signal passwordNeeded(string ssid)

    function enter() { scan() }
    function scan() { busy = true; status = "Looking for networks"; backend.scanWifi() }
    function connectTo(ssid, pw) { busy = true; status = "Connecting to " + ssid; backend.connectWifi(ssid, pw) }

    function handleKey(k) {
        if (busy) return false
        if (k === Qt.Key_Up && index > 0) { index--; Sfx.move(); return true }
        if (k === Qt.Key_Down && index < networks.length - 1) { index++; Sfx.move(); return true }
        if (k === Qt.Key_Y) { Sfx.select(); scan(); return true }
        if (k === Qt.Key_X) {
            if (networks.length && networks[index].known) {
                Sfx.select(); busy = true; status = "Forgetting " + networks[index].ssid; backend.forgetWifi(networks[index].ssid)
            }
            return true
        }
        if ((k === Qt.Key_Return || k === Qt.Key_Enter) && networks.length) {
            var n = networks[index]
            Sfx.select()
            if (n.active) status = "Already connected to " + n.ssid
            else if (n.secure && !n.known) passwordNeeded(n.ssid)
            else connectTo(n.ssid, "")
            return true
        }
        return false
    }

    Connections {
        target: backend
        function onWifiScanned(list) {
            p.networks = list; p.busy = false
            p.index = Math.min(p.index, Math.max(0, list.length - 1))
            p.status = list.length ? "" : "No networks found. Press Y to try again."
        }
        function onWifiResult(ok, msg) { p.busy = false; p.status = msg; if (ok) p.scan() }
    }

    Text {
        id: head
        text: "Wi-Fi"
        font.family: Theme.family; font.pixelSize: Theme.px(46); font.bold: true
        color: Theme.text
    }
    Text {
        anchors { top: head.bottom; topMargin: Theme.px(4) }
        text: p.status
        font.family: Theme.family; font.pixelSize: Theme.px(26)
        color: p.busy ? Theme.info : Theme.dim
    }
    ListView {
        id: list
        anchors { top: head.bottom; topMargin: Theme.px(56); left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        model: p.networks
        currentIndex: p.index
        spacing: Theme.px(10)
        delegate: Rectangle {
            required property var modelData
            required property int index
            width: list.width; height: Theme.px(84); radius: Theme.px(16)
            color: index === p.index ? Qt.rgba(1, 1, 1, 0.95) : Theme.panel
            readonly property color ink: index === p.index ? "#10121c" : Theme.text
            Text {
                anchors { left: parent.left; leftMargin: Theme.px(26); verticalCenter: parent.verticalCenter }
                text: modelData.ssid
                font.family: Theme.family; font.pixelSize: Theme.px(32); font.bold: modelData.active
                color: parent.ink
            }
            Row {
                anchors { right: parent.right; rightMargin: Theme.px(26); verticalCenter: parent.verticalCenter }
                spacing: Theme.px(22)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.band || ""
                    font.family: Theme.family; font.pixelSize: Theme.px(22)
                    color: index === p.index ? "#4a4f66" : Theme.faint
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: modelData.active || modelData.known
                    text: modelData.active ? "Connected" : "Saved"
                    font.family: Theme.family; font.pixelSize: Theme.px(24)
                    color: modelData.active ? (index === p.index ? "#12823f" : Theme.good) : Theme.faint
                }
                Glyph { visible: modelData.secure; width: Theme.px(30); height: width; kind: "lock"; color: parent.parent.ink; anchors.verticalCenter: parent.verticalCenter }
                Row {
                    spacing: Theme.px(4); anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: 4
                        delegate: Rectangle {
                            required property int index
                            width: Theme.px(8); height: Theme.px(10 + index * 7); radius: 2
                            anchors.bottom: parent.bottom
                            color: parent.parent.parent.ink
                            opacity: modelData.signal >= 20 + index * 20 ? 1 : 0.25
                        }
                    }
                }
            }
        }
    }
}
