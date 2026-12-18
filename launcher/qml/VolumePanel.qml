import QtQuick

Item {
    id: p
    property int outputIndex: 0
    readonly property var outputs: backend.audioOutputs
    readonly property var hints: [
        { b: "Left / Right", t: "Volume" },
        { b: "Up / Down", t: "Audio output" },
        { b: "X", t: "Mute" },
        { b: "B", t: "Back" }
    ]

    function enter() {
        backend.refreshVolume()
        backend.refreshSystemSettings()
        outputIndex = Math.max(0, outputs.findIndex(function(item) { return item.active }))
    }
    function handleKey(k) {
        if (k === Qt.Key_Left) { backend.setVolume(backend.volume - 5); Sfx.move(); return true }
        if (k === Qt.Key_Right) { backend.setVolume(backend.volume + 5); Sfx.move(); return true }
        if (k === Qt.Key_X) { backend.toggleMute(); Sfx.select(); return true }
        if (k === Qt.Key_Up && outputIndex > 0) { outputIndex--; Sfx.move(); return true }
        if (k === Qt.Key_Down && outputIndex < outputs.length - 1) { outputIndex++; Sfx.move(); return true }
        if ((k === Qt.Key_Return || k === Qt.Key_Enter) && outputs.length) {
            backend.setAudioOutput(outputs[outputIndex].id); Sfx.select(); return true
        }
        return false
    }

    Text {
        id: head
        text: "Sound"
        font.family: Theme.family; font.pixelSize: Theme.px(46); font.bold: true
        color: Theme.text
    }
    Text {
        anchors { top: head.bottom; topMargin: Theme.px(58) }
        text: backend.muted ? "Muted" : backend.volume + "%"
        font.family: Theme.family; font.pixelSize: Theme.px(112); font.bold: true
        color: backend.muted ? Theme.faint : Theme.text
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: Theme.px(190) }
        height: Theme.px(16); radius: height / 2; color: Theme.panelStrong
        Rectangle {
            width: parent.width * (backend.muted ? 0 : backend.volume / 100)
            height: parent.height; radius: height / 2; color: Theme.text
            Behavior on width { NumberAnimation { duration: 120 } }
        }
    }
    Text {
        anchors { left: parent.left; top: parent.top; topMargin: Theme.px(260) }
        text: "Output device"
        color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(25); font.bold: true
    }
    ListView {
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: Theme.px(305); bottom: parent.bottom }
        clip: true; spacing: Theme.px(8); model: p.outputs; currentIndex: p.outputIndex
        delegate: Rectangle {
            required property var modelData
            required property int index
            width: parent.width; height: Theme.px(54); radius: Theme.px(10)
            color: index === p.outputIndex ? Theme.panelStrong : "transparent"
            Text {
                anchors { left: parent.left; leftMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
                width: parent.width - Theme.px(32); elide: Text.ElideRight
                text: (modelData.active ? "✓  " : "") + modelData.name
                color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(19)
            }
        }
    }
    Text {
        anchors { right: parent.right; bottom: parent.bottom }
        text: p.outputs.length ? "Press A to select output" : "No audio outputs detected"
        color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(16)
    }
}
