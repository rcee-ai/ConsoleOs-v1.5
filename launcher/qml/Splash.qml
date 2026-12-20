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

    Rectangle {
        anchors.fill: parent
        color: "#000000"
    }

    // Keep the existing Hexplay logo and startup sound.
    MediaPlayer {
        id: startupAudio
        audioOutput: AudioOutput { volume: 0.42 }
        source: Qt.resolvedUrl("../../sounds/startup.wav")
        Component.onCompleted: play()
    }

    Column {
        anchors.centerIn: parent
        spacing: 24

        Image {
            id: mark
            anchors.horizontalCenter: parent.horizontalCenter
            source: "../assets/hexplay-mark.svg"
            sourceSize.width: 220
            sourceSize.height: 220
            width: 220
            height: 220
            fillMode: Image.PreserveAspectFit
            smooth: true
            opacity: 0
            scale: 0.94

            ParallelAnimation {
                running: true
                NumberAnimation {
                    target: mark
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 700
                    easing.type: Easing.OutCubic
                }
                SequentialAnimation {
                    NumberAnimation {
                        target: mark
                        property: "scale"
                        from: 0.94
                        to: 1.02
                        duration: 850
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: mark
                        property: "scale"
                        to: 1.0
                        duration: 250
                        easing.type: Easing.OutCubic
                    }
                }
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

            NumberAnimation on opacity {
                from: 0
                to: 1
                duration: 650
                easing.type: Easing.OutCubic
                running: true
            }
        }
    }
}
