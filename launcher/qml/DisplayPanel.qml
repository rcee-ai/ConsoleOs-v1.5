import QtQuick

Item {
    id: root
    property int scalePercent: Math.round(backend.uiScale * 100)
    property int brightnessValue: backend.brightness
    readonly property var hints: [
        { b: "Left / Right", t: "Interface scale" },
        { b: "Up / Down", t: "Screen brightness" },
        { b: "A", t: "Reset interface scale" },
        { b: "B", t: "Back" }
    ]

    function enter() {
        scalePercent = Math.round(backend.uiScale * 100)
        backend.refreshSystemSettings()
        brightnessValue = backend.brightness
    }
    function handleKey(k) {
        if (k === Qt.Key_Left) { scalePercent = Math.max(80, scalePercent - 5); backend.setUiScale(scalePercent); Sfx.move(); return true }
        if (k === Qt.Key_Right) { scalePercent = Math.min(120, scalePercent + 5); backend.setUiScale(scalePercent); Sfx.move(); return true }
        if (k === Qt.Key_Up && backend.brightness >= 0) { backend.setBrightness(Math.min(100, backend.brightness + 5)); Sfx.move(); return true }
        if (k === Qt.Key_Down && backend.brightness >= 0) { backend.setBrightness(Math.max(1, backend.brightness - 5)); Sfx.move(); return true }
        if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
            scalePercent = 100; backend.setUiScale(100); Sfx.select(); return true
        }
        return false
    }

    Column {
        anchors.fill: parent
        spacing: Theme.px(20)
        Text { text: "Display"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(38); font.bold: true }
        Text { text: "Interface scale"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(25); font.bold: true }
        Text { text: scalePercent + "%"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(54); font.bold: true }
        Text {
            text: "Use left and right to change menu size. This does not change monitor resolution."
            color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(19); wrapMode: Text.WordWrap; width: parent.width
        }
        Rectangle {
            width: parent.width; height: Theme.px(8); radius: height / 2; color: Theme.panelStrong
            Rectangle { width: parent.width * (scalePercent - 80) / 40; height: parent.height; radius: height / 2; color: Theme.text }
        }
        Text { text: "Screen brightness"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(25); font.bold: true }
        Text {
            text: backend.brightness < 0 ? "Not supported by this display" : backend.brightness + "%"
            color: backend.brightness < 0 ? Theme.faint : Theme.text
            font.family: Theme.family; font.pixelSize: Theme.px(42); font.bold: true
        }
        Text {
            text: backend.brightness < 0
                ? "This PC or monitor does not expose a controllable backlight."
                : "Use up and down to adjust the physical screen backlight."
            color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(18); wrapMode: Text.WordWrap; width: parent.width
        }
    }
}
