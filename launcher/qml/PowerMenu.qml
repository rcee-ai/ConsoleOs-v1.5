import QtQuick

Rectangle {
    id: m
    property int index: 0
    readonly property var options: [
        { label: "Back to games", act: "" },
        { label: "Sleep", act: "suspend" },
        { label: "Restart interface", act: "ui" },
        { label: "Restart", act: "reboot" },
        { label: "Shut down", act: "poweroff" }
    ]
    readonly property var hints: [{ b: "A", t: "Choose" }, { b: "B", t: "Close" }]
    signal chosen(string act)

    anchors.fill: parent
    color: Qt.rgba(0.02, 0.02, 0.05, 0.78)
    visible: opacity > 0.01
    opacity: 0
    Behavior on opacity { NumberAnimation { duration: 180 } }

    function open() { index = 0; opacity = 1 }
    function close() { opacity = 0 }
    function handleKey(k) {
        if (k === Qt.Key_Up && index > 0) { index--; Sfx.move() }
        else if (k === Qt.Key_Down && index < options.length - 1) { index++; Sfx.move() }
        else if (k === Qt.Key_Escape || k === Qt.Key_Menu) { Sfx.back(); close() }
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            Sfx.select()
            var act = options[index].act
            close()
            if (act) chosen(act)
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: Theme.px(14)
        Text {
            text: "Power"
            font.family: Theme.family; font.pixelSize: Theme.px(56); font.bold: true
            color: Theme.text
            bottomPadding: Theme.px(14)
        }
        Repeater {
            model: m.options
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: Theme.px(560); height: Theme.px(92)
                radius: Theme.px(18)
                color: index === m.index ? Qt.rgba(1, 1, 1, 0.95) : Theme.panel
                Behavior on color { ColorAnimation { duration: 120 } }
                Text {
                    anchors { left: parent.left; leftMargin: Theme.px(32); verticalCenter: parent.verticalCenter }
                    text: modelData.label
                    font.family: Theme.family; font.pixelSize: Theme.px(34); font.bold: index === m.index
                    color: index === m.index ? "#10121c" : Theme.text
                }
            }
        }
    }
}
