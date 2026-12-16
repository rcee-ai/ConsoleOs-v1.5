import QtQuick

Item {
    id: root
    property int section: 0
    property bool inPanel: false
    readonly property var sections: [
        { name: "Wi-Fi", glyph: "wifi" }, { name: "Bluetooth", glyph: "bt" },
        { name: "Volume", glyph: "volume" }, { name: "Add games", glyph: "plus" }, { name: "Storage", glyph: "disk" }, { name: "About", glyph: "info" }
    ]
    readonly property var panels: [wifi, bt, vol, games, storage, about]
    readonly property var hints: kb.visible ? kb.hints
                                 : inPanel ? panels[section].hints
                                 : [{ b: "A", t: "Open" }, { b: "B", t: "Back" }]
    signal closed()

    function reset() { inPanel = false; section = 0 }

    function handleKey(k) {
        if (kb.visible) { kb.handleKey(k); return }
        if (!inPanel) {
            if (k === Qt.Key_Up && section > 0) { section--; Sfx.move() }
            else if (k === Qt.Key_Down && section < sections.length - 1) { section++; Sfx.move() }
            else if (k === Qt.Key_Right || k === Qt.Key_Return || k === Qt.Key_Enter) {
                Sfx.select(); inPanel = true; panels[section].enter()
            }
            else if (k === Qt.Key_Escape) { Sfx.back(); closed() }
            return
        }
        var used = panels[section].handleKey(k)
        if (!used && (k === Qt.Key_Escape || k === Qt.Key_Left)) { Sfx.back(); inPanel = false }
    }

    Column {
        id: menu
        anchors { left: parent.left; leftMargin: Theme.px(140); top: parent.top; topMargin: Theme.px(20) }
        spacing: Theme.px(14)
        Text {
            text: "Settings"
            font.family: Theme.family; font.pixelSize: Theme.px(68); font.bold: true
            color: Theme.text
            bottomPadding: Theme.px(24)
        }
        Repeater {
            model: root.sections
            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property bool on: index === root.section
                width: Theme.px(440); height: Theme.px(96); radius: Theme.px(20)
                color: on ? (root.inPanel ? Theme.panelStrong : Qt.rgba(1, 1, 1, 0.95)) : "transparent"
                Behavior on color { ColorAnimation { duration: 140 } }
                Glyph {
                    anchors { left: parent.left; leftMargin: Theme.px(30); verticalCenter: parent.verticalCenter }
                    width: Theme.px(40); height: width
                    kind: modelData.glyph
                    color: parent.on && !root.inPanel ? "#10121c" : Theme.text
                }
                Text {
                    anchors { left: parent.left; leftMargin: Theme.px(96); verticalCenter: parent.verticalCenter }
                    text: modelData.name
                    font.family: Theme.family; font.pixelSize: Theme.px(36); font.bold: parent.on
                    color: parent.on && !root.inPanel ? "#10121c" : Theme.text
                }
            }
        }
    }

    Rectangle {
        id: pane
        anchors { left: menu.right; leftMargin: Theme.px(70); right: parent.right; rightMargin: Theme.px(140)
                  top: parent.top; topMargin: Theme.px(20); bottom: parent.bottom }
        radius: Theme.px(32)
        color: Theme.panel
        border.width: root.inPanel ? Theme.px(2) : 0
        border.color: Theme.panelStrong

        Item {
            anchors { fill: parent; margins: Theme.px(44) }
            opacity: root.inPanel ? 1 : 0.5
            Behavior on opacity { NumberAnimation { duration: 160 } }
            WifiPanel { id: wifi; anchors.fill: parent; visible: root.section === 0
                onPasswordNeeded: (ssid) => kb.open("Password for " + ssid, function (v) { wifi.connectTo(ssid, v) }) }
            BluetoothPanel { id: bt; anchors.fill: parent; visible: root.section === 1 }
            VolumePanel { id: vol; anchors.fill: parent; visible: root.section === 2 }
            GamesPanel { id: games; anchors.fill: parent; visible: root.section === 3 }
            StoragePanel { id: storage; anchors.fill: parent; visible: root.section === 4 }
            AboutPanel { id: about; anchors.fill: parent; visible: root.section === 5 }
        }
    }

    OnScreenKeyboard { id: kb }
}
