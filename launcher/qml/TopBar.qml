import QtQuick

Item {
    id: bar
    height: Theme.px(100)
    property string clock: ""

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: bar.clock = Qt.formatDateTime(new Date(), "ddd d MMM   h:mm AP")
    }

    Text {
        anchors { left: parent.left; leftMargin: Theme.px(80); verticalCenter: parent.verticalCenter }
        text: Theme.osName
        font.family: Theme.family; font.pixelSize: Theme.px(38); font.bold: true
        color: Theme.text
    }

    Row {
        anchors { right: parent.right; rightMargin: Theme.px(80); verticalCenter: parent.verticalCenter }
        spacing: Theme.px(34)

        Row {
            spacing: Theme.px(10)
            Glyph { width: Theme.px(30); height: width; kind: "wifi"; color: backend.network === "Offline" ? Theme.faint : Theme.dim; anchors.verticalCenter: parent.verticalCenter }
            Text { text: backend.network; font.family: Theme.family; font.pixelSize: Theme.px(26); color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
        }
        Text {
            text: backend.controllers > 0
                  ? backend.controllers + (backend.controllers === 1 ? " controller" : " controllers")
                  : "No controller"
            font.family: Theme.family; font.pixelSize: Theme.px(26)
            color: backend.controllers > 0 ? Theme.dim : Theme.faint
        }
        Text {
            visible: backend.battery >= 0
            text: backend.battery + "%" + (backend.charging ? " charging" : "")
            font.family: Theme.family; font.pixelSize: Theme.px(26)
            color: backend.battery <= 15 && !backend.charging ? Theme.bad : Theme.dim
        }
        Text {
            text: bar.clock
            font.family: Theme.family; font.pixelSize: Theme.px(26); font.bold: true
            color: Theme.text
        }
    }
}
