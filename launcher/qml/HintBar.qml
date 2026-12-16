import QtQuick

// Controller hints along the bottom edge. hints: [{b: "A", t: "Select"}, ...]
Row {
    id: bar
    property var hints: []
    spacing: Theme.px(40)

    function colorFor(b) {
        if (b === "A") return Theme.good
        if (b === "B") return Theme.bad
        if (b === "X") return Theme.info
        if (b === "Y") return Theme.warn
        return Theme.dim
    }

    Repeater {
        model: bar.hints
        delegate: Row {
            required property var modelData
            spacing: Theme.px(12)
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            Rectangle {
                visible: modelData.b !== ""
                readonly property bool pill: modelData.b.length > 1
                width: pill ? btnText.implicitWidth + Theme.px(26) : Theme.px(40)
                height: Theme.px(40)
                radius: height / 2
                color: "transparent"
                border.width: Theme.px(3)
                border.color: bar.colorFor(modelData.b)
                Text {
                    id: btnText
                    anchors.centerIn: parent
                    text: modelData.b
                    font.family: Theme.family; font.pixelSize: Theme.px(22); font.bold: true
                    color: bar.colorFor(modelData.b)
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.t
                font.family: Theme.family; font.pixelSize: Theme.px(26)
                color: Theme.dim
            }
        }
    }
}
