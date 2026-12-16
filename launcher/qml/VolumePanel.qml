import QtQuick

Item {
    id: p
    readonly property var hints: [{ b: "Left/Right", t: "Adjust" }, { b: "X", t: "Mute" }, { b: "B", t: "Back" }]

    function enter() { backend.refreshVolume() }
    function handleKey(k) {
        if (k === Qt.Key_Left) { backend.setVolume(backend.volume - 5); Sfx.move(); return true }
        if (k === Qt.Key_Right) { backend.setVolume(backend.volume + 5); Sfx.move(); return true }
        if (k === Qt.Key_X) { backend.toggleMute(); Sfx.select(); return true }
        return false
    }

    Text {
        id: head
        text: "Volume"
        font.family: Theme.family; font.pixelSize: Theme.px(46); font.bold: true
        color: Theme.text
    }
    Text {
        anchors { top: head.bottom; topMargin: Theme.px(90) }
        text: backend.muted ? "Muted" : backend.volume + "%"
        font.family: Theme.family; font.pixelSize: Theme.px(150); font.bold: true
        color: backend.muted ? Theme.faint : Theme.text
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: Theme.px(60) }
        height: Theme.px(22); radius: height / 2
        color: Theme.panelStrong
        Rectangle {
            width: parent.width * (backend.muted ? 0 : backend.volume / 100)
            height: parent.height; radius: height / 2
            color: Theme.text
            Behavior on width { NumberAnimation { duration: 120 } }
        }
    }
}
