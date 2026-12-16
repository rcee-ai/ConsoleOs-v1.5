import QtQuick

// Controller-friendly text entry, used for Wi-Fi passwords.
Rectangle {
    id: kb
    property string title: ""
    property string value: ""
    property bool shift: false
    property bool reveal: false
    property int row: 1
    property int col: 0
    property int special: 1
    property var callback: null
    readonly property var plain: ["1234567890", "qwertyuiop", "asdfghjkl-", "zxcvbnm._@"]
    readonly property var upper: ["!@#$%^&*()", "QWERTYUIOP", "ASDFGHJKL=", "ZXCVBNM,?~"]
    readonly property var specials: ["Shift", "Space", "Delete", "Done"]
    readonly property var hints: [{ b: "A", t: "Type" }, { b: "Y", t: "Delete" }, { b: "X", t: reveal ? "Hide" : "Show" },
                                  { b: "Start", t: "Done" }, { b: "B", t: "Cancel" }]

    anchors.fill: parent
    color: Qt.rgba(0.02, 0.02, 0.05, 0.97)
    visible: false

    function open(t, cb) {
        title = t; value = ""; callback = cb; shift = false; reveal = false; row = 1; col = 0
        visible = true
    }
    function finish(ok) {
        visible = false
        var cb = callback, v = value
        callback = null
        if (ok && cb) cb(v)
    }
    function press() {
        if (row < 4) value += (shift ? upper : plain)[row].charAt(col)
        else if (special === 0) shift = !shift
        else if (special === 1) value += " "
        else if (special === 2) value = value.slice(0, -1)
        else finish(true)
    }
    function handleKey(k) {
        if (k === Qt.Key_Left) { if (row < 4) col = Math.max(0, col - 1); else special = Math.max(0, special - 1); Sfx.move() }
        else if (k === Qt.Key_Right) { if (row < 4) col = Math.min(9, col + 1); else special = Math.min(3, special + 1); Sfx.move() }
        else if (k === Qt.Key_Up && row > 0) {
            if (row === 4) col = Math.min(9, Math.round(special * 2.5 + 1))
            row--; Sfx.move()
        }
        else if (k === Qt.Key_Down && row < 4) {
            row++
            if (row === 4) special = Math.min(3, Math.floor(col / 2.5))
            Sfx.move()
        }
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) { Sfx.select(); press() }
        else if (k === Qt.Key_Y) { value = value.slice(0, -1); Sfx.move() }
        else if (k === Qt.Key_X) { reveal = !reveal; Sfx.move() }
        else if (k === Qt.Key_Menu) { Sfx.select(); finish(true) }
        else if (k === Qt.Key_Escape) { Sfx.back(); finish(false) }
    }

    Column {
        anchors.centerIn: parent
        spacing: Theme.px(16)

        Text {
            text: kb.title
            font.family: Theme.family; font.pixelSize: Theme.px(38); font.bold: true
            color: Theme.text
        }
        Rectangle {
            width: Theme.px(1030); height: Theme.px(84); radius: Theme.px(16)
            color: Theme.panel
            Text {
                anchors { left: parent.left; leftMargin: Theme.px(26); verticalCenter: parent.verticalCenter }
                width: parent.width - Theme.px(52)
                elide: Text.ElideLeft
                text: kb.reveal ? kb.value : new Array(kb.value.length + 1).join("\u2022")
                font.family: Theme.family; font.pixelSize: Theme.px(40)
                color: Theme.text
            }
        }

        Repeater {
            model: 4
            delegate: Row {
                required property int index
                readonly property int r: index
                spacing: Theme.px(10)
                Repeater {
                    model: 10
                    delegate: Rectangle {
                        required property int index
                        readonly property bool on: kb.row === parent.r && kb.col === index
                        width: Theme.px(94); height: Theme.px(84); radius: Theme.px(14)
                        color: on ? Qt.rgba(1, 1, 1, 0.95) : Theme.panel
                        Text {
                            anchors.centerIn: parent
                            text: (kb.shift ? kb.upper : kb.plain)[parent.parent.r].charAt(parent.index)
                            font.family: Theme.family; font.pixelSize: Theme.px(38)
                            color: parent.on ? "#10121c" : Theme.text
                        }
                    }
                }
            }
        }
        Row {
            spacing: Theme.px(10)
            Repeater {
                model: kb.specials
                delegate: Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool on: kb.row === 4 && kb.special === index
                    width: index === 1 ? Theme.px(380) : Theme.px(186); height: Theme.px(84); radius: Theme.px(14)
                    color: on ? Qt.rgba(1, 1, 1, 0.95) : (index === 0 && kb.shift ? Theme.panelStrong : Theme.panel)
                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        font.family: Theme.family; font.pixelSize: Theme.px(30); font.bold: true
                        color: parent.on ? "#10121c" : Theme.text
                    }
                }
            }
        }
    }
}
