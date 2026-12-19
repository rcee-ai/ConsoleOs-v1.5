import QtQuick

Item {
    id: root
    property var items: []
    property int currentIndex: 0
    property int navIndex: 1
    property bool navFocus: false
    readonly property var current: items.length > 0 ? items[Math.min(currentIndex, items.length - 1)] : null
    readonly property var tabs: ["Store", "My games", "Media", "Library", "Settings"]
    readonly property var hints: navFocus
        ? [{ b: "A", t: "Open" }, { b: "B", t: "Back to games" }]
        : [{ b: "A", t: "Play" }, { b: "Start", t: "Power" }, { b: "Up", t: "Navigation" }]
    readonly property real cardW: Theme.px(248)
    readonly property real cardH: Theme.px(142)
    signal activated(var item)
    signal powerRequested()
    signal settingsRequested()
    signal messageRequested(string message)
    signal sectionRequested(string section)

    onItemsChanged: if (currentIndex >= items.length) currentIndex = Math.max(0, items.length - 1)

    function move(d) {
        var n = Math.max(0, Math.min(items.length - 1, currentIndex + d))
        if (n !== currentIndex) { currentIndex = n; Sfx.move() }
    }
    function openTab() {
        if (navIndex === 4) { Sfx.select(); settingsRequested() }
        else if (navIndex === 0) { Sfx.select(); messageRequested("Hexplay Store is coming in a future update.") }
        else { Sfx.select(); sectionRequested(navIndex === 1 ? "mygames" : navIndex === 2 ? "media" : "library") }
    }
    function handleKey(k) {
        if (k === Qt.Key_Up && !navFocus) { navFocus = true; Sfx.move() }
        else if (k === Qt.Key_Down && navFocus) { navFocus = false; Sfx.move() }
        else if (k === Qt.Key_Left) {
            if (navFocus) { navIndex = Math.max(0, navIndex - 1); Sfx.move() }
            else move(-1)
        }
        else if (k === Qt.Key_Right) {
            if (navFocus) { navIndex = Math.min(tabs.length - 1, navIndex + 1); Sfx.move() }
            else move(1)
        }
        else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
            if (navFocus) openTab()
            else if (current) { Sfx.select(); activated(current) }
        }
        else if (k === Qt.Key_Menu) powerRequested()
    }

    Row {
        id: navigation
        anchors { left: parent.left; top: parent.top; topMargin: Theme.px(8) }
        spacing: Theme.px(38)
        Repeater {
            model: root.tabs
            delegate: Item {
                required property string modelData
                required property int index
                width: navLabel.implicitWidth + Theme.px(12)
                height: Theme.px(54)
                Text {
                    id: navLabel
                    anchors.centerIn: parent
                    text: modelData
                    font.family: Theme.family
                    font.pixelSize: Theme.px(24)
                    font.bold: index === root.navIndex
                    color: index === root.navIndex ? Theme.text : Theme.dim
                    Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                }
                Rectangle {
                    visible: index === root.navIndex
                    width: parent.width
                    height: Theme.px(3)
                    radius: height / 2
                    color: root.navFocus ? "#ffffff" : "#8caeff"
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { root.navIndex = index; root.openTab() }
                }
            }
        }
    }

    Text {
        anchors { left: parent.left; top: navigation.bottom; topMargin: Theme.px(22) }
        text: "My games"
        font.family: Theme.family
        font.pixelSize: Theme.px(36)
        font.bold: true
        color: Theme.text
    }

    ListView {
        id: rail
        anchors { left: parent.left; right: parent.right; top: navigation.bottom; topMargin: Theme.px(76) }
        height: root.cardH + Theme.px(54)
        orientation: ListView.Horizontal
        interactive: false
        spacing: Theme.px(20)
        model: root.items
        currentIndex: root.currentIndex
        leftMargin: Theme.px(8)
        rightMargin: Theme.px(60)
        highlightMoveDuration: 360
        delegate: Tile {
            required property var modelData
            required property int index
            width: root.cardW
            height: rail.height
            item: modelData
            selected: index === root.currentIndex
        }
    }

    Rectangle {
        anchors { left: parent.left; right: parent.right; top: rail.bottom; topMargin: Theme.px(12) }
        height: 1
        color: Qt.rgba(1, 1, 1, 0.13)
    }

    Column {
        anchors { left: parent.left; top: rail.bottom; topMargin: Theme.px(46) }
        width: parent.width * 0.54
        spacing: Theme.px(7)
        Text {
            text: root.current ? root.current.name : "No games installed"
            font.family: Theme.family
            font.pixelSize: Theme.px(42)
            font.bold: true
            color: Theme.text
        }
        Text {
            text: root.current
                ? (root.current.kind === "installer" ? "Install Hexplay to an internal drive" : "Ready to play")
                : "Your installed games will appear here."
            font.family: Theme.family
            font.pixelSize: Theme.px(19)
            color: Theme.dim
            wrapMode: Text.WordWrap
            width: parent.width
        }
    }

    Text {
        visible: root.items.length === 0
        anchors { right: parent.right; rightMargin: Theme.px(24); top: rail.bottom; topMargin: Theme.px(48) }
        width: parent.width * 0.38
        horizontalAlignment: Text.AlignRight
        wrapMode: Text.WordWrap
        text: "Add games from Settings or connect a USB drive to build your library."
        font.family: Theme.family
        font.pixelSize: Theme.px(19)
        color: Theme.faint
    }
}
