import QtQuick

Item {
    id: root
    property int section: 0
    property bool inPanel: false
    readonly property var sections: [
        { name: "Wi-Fi", glyph: "wifi" }, { name: "Bluetooth", glyph: "bt" },
        { name: "Display", glyph: "display" }, { name: "Personalisation", glyph: "image" },
        { name: "Volume", glyph: "volume" }, { name: "Add games", glyph: "plus" },
        { name: "Storage", glyph: "disk" }, { name: "Power", glyph: "power" }, { name: "About", glyph: "info" }
    ]
    readonly property var panels: [wifi, bt, display, wallpapers, vol, games, storage, power, about]
    readonly property var hints: kb.visible ? kb.hints
                                 : inPanel ? panels[section].hints
                                 : [{ b: "A", t: "Open" }, { b: "B", t: "Back" }]
    signal closed()

    function reset() { inPanel = false; section = 0; sectionList.positionViewAtIndex(0, ListView.Beginning) }

    onSectionChanged: sectionList.positionViewAtIndex(section, ListView.Contain)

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
        anchors { left: parent.left; leftMargin: Theme.px(140); top: parent.top; topMargin: Theme.px(18); bottom: parent.bottom }
        width: Theme.px(440)
        spacing: Theme.px(10)
        Text {
            text: "Settings"
            font.family: Theme.family; font.pixelSize: Theme.px(58); font.bold: true
            color: Theme.text
            bottomPadding: Theme.px(8)
        }
        ListView {
            id: sectionList
            width: parent.width
            height: parent.height - Theme.px(78)
            clip: true
            spacing: Theme.px(6)
            model: root.sections
            currentIndex: root.section
            highlightMoveDuration: 150
            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property bool on: index === root.section
                width: sectionList.width
                height: Theme.px(72)
                radius: Theme.px(16)
                color: on ? (root.inPanel ? Theme.panelStrong : Qt.rgba(1, 1, 1, 0.95)) : "transparent"
                Behavior on color { ColorAnimation { duration: 140 } }
                Glyph {
                    anchors { left: parent.left; leftMargin: Theme.px(24); verticalCenter: parent.verticalCenter }
                    width: Theme.px(32); height: width
                    kind: modelData.glyph
                    color: parent.on && !root.inPanel ? "#10121c" : Theme.text
                }
                Text {
                    anchors { left: parent.left; leftMargin: Theme.px(78); verticalCenter: parent.verticalCenter }
                    text: modelData.name
                    font.family: Theme.family; font.pixelSize: Theme.px(27); font.bold: parent.on
                    color: parent.on && !root.inPanel ? "#10121c" : Theme.text
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        root.section = index
                        if (!root.inPanel) root.inPanel = true
                        root.panels[index].enter()
                    }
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
            DisplayPanel { id: display; anchors.fill: parent; visible: root.section === 2 }
            WallpaperPanel { id: wallpapers; anchors.fill: parent; visible: root.section === 3 }
            VolumePanel { id: vol; anchors.fill: parent; visible: root.section === 4 }
            GamesPanel { id: games; anchors.fill: parent; visible: root.section === 5 }
            StoragePanel { id: storage; anchors.fill: parent; visible: root.section === 6 }
            PowerPanel { id: power; anchors.fill: parent; visible: root.section === 7 }
            AboutPanel { id: about; anchors.fill: parent; visible: root.section === 8 }
        }
    }

    OnScreenKeyboard { id: kb }
}
