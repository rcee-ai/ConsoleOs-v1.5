import QtQuick

Item {
    id: bar
    height: Theme.px(82)
    property string clock: ""

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: bar.clock = Qt.formatDateTime(new Date(), "h:mm AP")
    }

    Row {
        anchors { left: parent.left; leftMargin: Theme.px(72); verticalCenter: parent.verticalCenter }
        spacing: Theme.px(12)
        Rectangle {
            width: Theme.px(34); height: width; radius: width / 2
            color: Qt.rgba(1, 1, 1, 0.16)
            border.color: Qt.rgba(1, 1, 1, 0.24)
            Text {
                anchors.centerIn: parent
                text: "H"
                font.family: Theme.family; font.pixelSize: Theme.px(19); font.bold: true
                color: Theme.text
            }
        }
        Text {
            text: Theme.osName
            font.family: Theme.family; font.pixelSize: Theme.px(25); font.bold: true
            color: Theme.text
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Row {
        anchors { right: parent.right; rightMargin: Theme.px(72); verticalCenter: parent.verticalCenter }
        spacing: Theme.px(22)
        Row {
            spacing: Theme.px(7)
            Glyph { width: Theme.px(18); height: width; kind: "wifi"; color: backend.network === "Offline" ? Theme.faint : Theme.dim; anchors.verticalCenter: parent.verticalCenter }
            Text { text: backend.network === "Offline" ? "Offline" : "Online"; font.family: Theme.family; font.pixelSize: Theme.px(17); color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
        }
        Text {
            visible: backend.controllers > 0
            text: backend.controllers + (backend.controllers === 1 ? " controller" : " controllers")
            font.family: Theme.family; font.pixelSize: Theme.px(17)
            color: Theme.dim
            anchors.verticalCenter: parent.verticalCenter
        }
        Row {
            visible: backend.battery >= 0
            spacing: Theme.px(6)
            anchors.verticalCenter: parent.verticalCenter
            Glyph { width: Theme.px(24); height: Theme.px(18); kind: "battery"; level: backend.battery; charging: backend.charging; color: backend.battery <= 15 && !backend.charging ? Theme.bad : Theme.dim }
            Text { text: backend.battery + "%"; font.family: Theme.family; font.pixelSize: Theme.px(16); color: backend.battery <= 15 && !backend.charging ? Theme.bad : Theme.dim; anchors.verticalCenter: parent.verticalCenter }
        }
        Text {
            text: bar.clock
            font.family: Theme.family; font.pixelSize: Theme.px(18); font.bold: true
            color: Theme.text
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
