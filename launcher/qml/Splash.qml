import QtQuick
import QtQuick.Window

Window {
    id: splash
    width: 1280
    height: 720
    visible: true
    visibility: Window.FullScreen
    color: "#000000"
    title: "Hexplay"

    property int progress: 0
    property string status: "Starting Hexplay"

    Rectangle {
        anchors.fill: parent
        color: "#000000"
    }

    Column {
        anchors.centerIn: parent
        spacing: 34
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "../assets/hexplay-mark.svg"
            sourceSize.width: 164
            sourceSize.height: 164
            width: 164
            height: 164
            fillMode: Image.PreserveAspectFit
            smooth: true
        }

        Item {
            width: 360
            height: 3
            Rectangle {
                anchors.fill: parent
                radius: 2
                color: "#303030"
            }
            Rectangle {
                width: parent.width * splash.progress / 100
                height: parent.height
                radius: 2
                color: "#ffffff"
                Behavior on width {
                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: splash.status
            color: "#8c8c8c"
            font.family: "DejaVu Sans"
            font.pixelSize: 14
            opacity: 0.9
        }
    }
}
