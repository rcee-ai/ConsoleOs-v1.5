import QtQuick

Item {
    id: p
    property int index: 1
    readonly property var profiles: backend.hasBattery ? [
        { id: "power-saver", name: "Power saver", detail: "Reduce power use and heat. Best for battery life." },
        { id: "balanced", name: "Balanced", detail: "A practical balance between performance and battery life." },
        { id: "performance", name: "Performance", detail: "Prioritise responsiveness when plugged in." }
    ] : [
        { id: "performance", name: "Maximum performance", detail: "Desktop detected. Hexplay keeps this system in maximum-performance mode." }
    ]
    readonly property var hints: [
        { b: "Up / Down", t: "Choose power mode" },
        { b: "A", t: "Apply power mode" },
        { b: "X", t: "Sleep" },
        { b: "B", t: "Back" }
    ]

    function enter() {
        backend.refreshSystemSettings()
        index = Math.max(0, profiles.findIndex(function(item) { return item.id === backend.powerProfile }))
    }
    function handleKey(k) {
        if (k === Qt.Key_Up && index > 0) { index--; Sfx.move(); return true }
        if (k === Qt.Key_Down && index < profiles.length - 1) { index++; Sfx.move(); return true }
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            backend.setPowerProfile(profiles[index].id); Sfx.select(); return true
        }
        if (k === Qt.Key_X) { Sfx.select(); backend.power("suspend"); return true }
        return false
    }

    Column {
        anchors.fill: parent
        spacing: Theme.px(18)
        Text { text: "Power"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(38); font.bold: true }
        Text {
            text: backend.hasBattery ? "Choose how Hexplay balances performance, heat and battery life." : "No battery detected. This system uses maximum performance automatically."
            color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(18); wrapMode: Text.WordWrap; width: parent.width
        }
        Repeater {
            model: p.profiles
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: parent.width
                height: Theme.px(94)
                radius: Theme.px(14)
                color: index === p.index ? Theme.panelStrong : Qt.rgba(1, 1, 1, 0.035)
                border.width: modelData.id === backend.powerProfile ? Theme.px(2) : 0
                border.color: Theme.text
                Column {
                    anchors { left: parent.left; right: parent.right; leftMargin: Theme.px(18); rightMargin: Theme.px(18); verticalCenter: parent.verticalCenter }
                    spacing: Theme.px(4)
                    Text { text: modelData.name + (modelData.id === backend.powerProfile ? "  ✓" : ""); color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(23); font.bold: true }
                    Text { text: modelData.detail; color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(15); wrapMode: Text.WordWrap; width: parent.width }
                }
            }
        }
        Text {
            text: "Press X to put this PC into sleep mode. Waking with a controller depends on USB wake support in the PC firmware and controller."
            color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(16); wrapMode: Text.WordWrap; width: parent.width
        }
    }
}
