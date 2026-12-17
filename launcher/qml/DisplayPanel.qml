import QtQuick

Item {
    id: root
    property int scalePercent: Math.round(backend.uiScale * 100)
    readonly property var hints: [
        { b: "Left / Right", t: "Adjust scale" },
        { b: "A", t: "Reset to 100%" },
        { b: "B", t: "Back" }
    ]

    function enter() { scalePercent = Math.round(backend.uiScale * 100) }
    function handleKey(k) {
        if (k === Qt.Key_Left) { scalePercent = Math.max(80, scalePercent - 5); backend.setUiScale(scalePercent); Sfx.move(); return true }
        if (k === Qt.Key_Right) { scalePercent = Math.min(120, scalePercent + 5); backend.setUiScale(scalePercent); Sfx.move(); return true }
        if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
            scalePercent = 100; backend.setUiScale(100); Sfx.select(); return true
        }
        return false
    }

    Column {
        anchors.fill: parent
        spacing: Theme.px(24)
        Text { text: "Display"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(38); font.bold: true }
        Text { text: "Interface scale"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(25); font.bold: true }
        Text { text: scalePercent + "%"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(54); font.bold: true }
        Text {
            text: "Use left and right to change the size of menus and text. This does not change your monitor resolution."
            color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(19); wrapMode: Text.WordWrap; width: parent.width
        }
        Row {
            spacing: Theme.px(10)
            Repeater {
                model: 9
                delegate: Rectangle {
                    required property int index
                    width: Theme.px(22); height: Theme.px(8); radius: Theme.px(4)
                    color: 80 + index * 5 <= scalePercent ? "#ffffff" : Theme.panelStrong
                }
            }
        }
    }
}
