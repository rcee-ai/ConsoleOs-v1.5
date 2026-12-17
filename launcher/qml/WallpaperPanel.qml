import QtQuick
import QtQuick.Dialogs

Item {
    id: root
    property int selected: 0
    readonly property var presets: [
        { name: "Midnight", top: "#10213d", bottom: "#050812" },
        { name: "Aurora", top: "#12463f", bottom: "#071018" },
        { name: "Ember", top: "#54251f", bottom: "#10090d" },
        { name: "Monochrome", top: "#393d49", bottom: "#08090d" }
    ]
    readonly property var hints: [
        { b: "D-pad", t: "Choose background" },
        { b: "A", t: "Apply" },
        { b: "Y", t: "Custom image" },
        { b: "B", t: "Back" }
    ]

    function enter() {
        selected = backend.wallpaperSource === "" ? backend.wallpaperPreset : 4
    }

    function handleKey(k) {
        if (k === Qt.Key_Up || k === Qt.Key_Left) {
            selected = Math.max(0, selected - 1)
            Sfx.move()
            return true
        }
        if (k === Qt.Key_Down || k === Qt.Key_Right) {
            selected = Math.min(4, selected + 1)
            Sfx.move()
            return true
        }
        if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
            if (selected === 4) picker.open()
            else backend.setWallpaperPreset(selected)
            Sfx.select()
            return true
        }
        if (k === Qt.Key_Y) { picker.open(); return true }
        return false
    }

    FileDialog {
        id: picker
        title: "Choose a Hexplay background"
        fileMode: FileDialog.OpenFile
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: backend.setCustomWallpaper(selectedFile.toString())
    }

    Column {
        anchors.fill: parent
        spacing: Theme.px(22)

        Text {
            text: "Background"
            color: Theme.text
            font.family: Theme.family
            font.pixelSize: Theme.px(38)
            font.bold: true
        }
        Text {
            text: "Choose a built-in Hexplay look or use an image from your drive."
            color: Theme.dim
            font.family: Theme.family
            font.pixelSize: Theme.px(20)
            wrapMode: Text.WordWrap
            width: parent.width
        }

        Grid {
            columns: 2
            spacing: Theme.px(14)
            Repeater {
                model: root.presets
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: (root.width - Theme.px(14)) / 2
                    height: Theme.px(112)
                    radius: Theme.px(14)
                    border.width: root.selected === index ? Theme.px(3) : Theme.px(1)
                    border.color: root.selected === index ? "#ffffff" : Theme.panelStrong
                    gradient: Gradient {
                        GradientStop { position: 0; color: modelData.top }
                        GradientStop { position: 1; color: modelData.bottom }
                    }
                    Text {
                        anchors { left: parent.left; bottom: parent.bottom; margins: Theme.px(14) }
                        text: modelData.name
                        color: "#ffffff"
                        font.family: Theme.family
                        font.pixelSize: Theme.px(20)
                        font.bold: true
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.selected = index; backend.setWallpaperPreset(index) }
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: Theme.px(82)
            radius: Theme.px(14)
            color: root.selected === 4 ? Theme.panelStrong : Theme.panel
            border.width: root.selected === 4 ? Theme.px(2) : 0
            border.color: "#ffffff"
            Row {
                anchors { fill: parent; margins: Theme.px(18) }
                spacing: Theme.px(14)
                Glyph { width: Theme.px(34); height: width; kind: "plus"; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: "Custom background"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(20); font.bold: true }
                    Text { text: backend.wallpaperSource === "" ? "Select PNG, JPG or WebP" : "A custom image is active"; color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(15) }
                }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: { root.selected = 4; picker.open() }
            }
        }

        Text {
            text: "Images are copied into your Hexplay profile and remain selected after restart when the storage is persistent."
            color: Theme.faint
            font.family: Theme.family
            font.pixelSize: Theme.px(15)
            wrapMode: Text.WordWrap
            width: parent.width
        }
    }
}
