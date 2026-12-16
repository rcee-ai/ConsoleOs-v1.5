import QtQuick

Rectangle {
    id: t
    property string message: ""
    function show(m) { message = m; opacity = 1; hideTimer.restart() }

    width: label.implicitWidth + Theme.px(70); height: Theme.px(70)
    radius: height / 2
    color: Qt.rgba(0.05, 0.06, 0.1, 0.92)
    border.width: 1; border.color: Theme.panelStrong
    opacity: 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: 220 } }
    Timer { id: hideTimer; interval: 3500; onTriggered: t.opacity = 0 }
    Text {
        id: label
        anchors.centerIn: parent
        text: t.message
        font.family: Theme.family; font.pixelSize: Theme.px(28)
        color: Theme.text
    }
}
