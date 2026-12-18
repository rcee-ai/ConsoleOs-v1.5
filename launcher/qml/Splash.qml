import QtQuick
import QtQuick.Window
import QtMultimedia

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

    // Reuse the repository's existing Hexplay mark. Keep the artwork untouched.
    MediaPlayer {
        id: startupAudio
        audioOutput: AudioOutput { volume: 0.42 }
        source: Qt.resolvedUrl("../../sounds/startup.wav")
        Component.onCompleted: play()
    }

    SequentialAnimation {
        id: intro
        running: true
        NumberAnimation { target: mark; property: "opacity"; from: 0; to: 1; duration: 650; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 250 }
        NumberAnimation { target: brand; property: "opacity"; from: 0; to: 1; duration: 650; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 450 }
        NumberAnimation { target: progressTrack; property: "opacity"; from: 0; to: 1; duration: 350 }
    }

    Column {
        anchors.centerIn: parent
        spacing: 25

        Image {
            id: mark
            anchors.horizontalCenter: parent.horizontalCenter
            source: "../assets/hexplay-mark.svg"
            sourceSize.width: 264
            sourceSize.height: 264
            width: 264
            height: 264
            fillMode: Image.PreserveAspectFit
            smooth: true
            opacity: 0
            scale: 0.88
            SequentialAnimation on scale {
                running: true
                NumberAnimation { from: 0.88; to: 1.04; duration: 850; easing.type: Easing.OutCubic }
                NumberAnimation { to: 1.0; duration: 350; easing.type: Easing.OutCubic }
            }
        }

        Text {
            id: brand
            anchors.horizontalCenter: parent.horizontalCenter
            text: "HEXPLAY"
            color: "#ffffff"
            font.family: "Noto Sans"
            font.pixelSize: 34
            font.weight: Font.DemiBold
            font.letterSpacing: 7
            opacity: 0
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "YOUR WORLD IN PLAY"
            color: "#777777"
            font.family: "Noto Sans"
            font.pixelSize: 10
            font.letterSpacing: 3
            opacity: 0.9
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "RCEE STUDIOS"
            color: "#555b68"
            font.family: "Noto Sans"
            font.pixelSize: 9
            font.letterSpacing: 3
        }

        Item {
            id: progressTrack
            width: 360
            height: 3
            opacity: 0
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
            font.family: "Noto Sans"
            font.pixelSize: 13
            opacity: 0.9
        }
    }
}
