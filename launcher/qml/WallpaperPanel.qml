import QtQuick
Item {
    id: root
    property int selected: 0
    property int fileIndex: 0
    property bool browsing: false
    property var files: []
    readonly property var presets: [
        { name: "Midnight", top: "#10213d", bottom: "#050812" },
        { name: "Aurora", top: "#12463f", bottom: "#071018" },
        { name: "Ember", top: "#54251f", bottom: "#10090d" },
        { name: "Monochrome", top: "#393d49", bottom: "#08090d" }
    ]
    readonly property var hints: browsing
        ? [{ b: "D-pad", t: "Choose image" }, { b: "A", t: "Apply" }, { b: "B", t: "Back" }]
        : [{ b: "D-pad", t: "Choose background" }, { b: "A", t: "Apply" }, { b: "Y", t: "Browse USB / phone" }, { b: "B", t: "Back" }]
    function enter() { selected = backend.wallpaperPreset; browsing = false; backend.scanWallpapers() }
    function handleKey(k) {
        if (browsing) {
            if (k === Qt.Key_Up && fileIndex > 0) { fileIndex--; Sfx.move(); return true }
            if (k === Qt.Key_Down && fileIndex < files.length - 1) { fileIndex++; Sfx.move(); return true }
            if (k === Qt.Key_Escape || k === Qt.Key_Left) { browsing = false; Sfx.back(); return true }
            if ((k === Qt.Key_Return || k === Qt.Key_Enter) && files.length) { backend.setCustomWallpaper(files[fileIndex].path); browsing = false; Sfx.select(); return true }
            return true
        }
        if (k === Qt.Key_Left || k === Qt.Key_Up) { selected = Math.max(0, selected - 1); Sfx.move(); return true }
        if (k === Qt.Key_Right || k === Qt.Key_Down) { selected = Math.min(3, selected + 1); Sfx.move(); return true }
        if (k === Qt.Key_Y) { browsing = true; fileIndex = 0; backend.scanWallpapers(); return true }
        if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) { backend.setWallpaperPreset(selected); Sfx.select(); return true }
        return false
    }
    Connections { target: backend; function onWallpaperFilesChanged(list) { root.files = list; root.fileIndex = 0 } }
    Column {
        anchors.fill: parent; spacing: Theme.px(14)
        Text { text: root.browsing ? "Choose an image" : "Background"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(38); font.bold: true }
        Text { visible: !root.browsing; text: "Choose a built-in theme or browse images on connected USB storage and mounted phones."; color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(18); wrapMode: Text.WordWrap; width: parent.width }
        Grid {
            visible: !root.browsing; columns: 2; spacing: Theme.px(12)
            Repeater {
                model: root.presets
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: (root.width - Theme.px(12)) / 2; height: Theme.px(84); radius: Theme.px(12)
                    border.width: root.selected === index ? Theme.px(3) : 1; border.color: root.selected === index ? "#ffffff" : Theme.panelStrong
                    gradient: Gradient { GradientStop { position: 0; color: modelData.top } GradientStop { position: 1; color: modelData.bottom } }
                    Text {
                        anchors {
                            left: parent.left
                            bottom: parent.bottom
                            margins: Theme.px(12)
                        }
                        text: modelData.name
                        color: "#ffffff"
                        font.family: Theme.family
                        font.pixelSize: Theme.px(18)
                        font.bold: true
                    }
                    MouseArea { anchors.fill: parent; onClicked: { root.selected = index; backend.setWallpaperPreset(index) } }
                }
            }
        }
        Rectangle {
            visible: !root.browsing; width: parent.width; height: Theme.px(62); radius: Theme.px(12); color: Theme.panelStrong
            Row { anchors.fill: parent; anchors.margins: Theme.px(14); spacing: Theme.px(12)
                Glyph { width: Theme.px(28); height: width; kind: "image"; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
                Column { anchors.verticalCenter: parent.verticalCenter
                    Text { text: "Browse connected storage"; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(18); font.bold: true }
                    Text { text: "USB drives and mounted phone storage"; color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(14) }
                }
            }
            MouseArea { anchors.fill: parent; onClicked: { root.browsing = true; root.fileIndex = 0; backend.scanWallpapers() } }
        }
        Text { visible: root.browsing; text: root.files.length ? root.files.length + " images found" : "No images found. Connect a USB drive or a phone in file-transfer mode."; color: Theme.dim; font.family: Theme.family; font.pixelSize: Theme.px(18) }
        ListView {
            visible: root.browsing; width: parent.width; height: parent.height - Theme.px(110); clip: true; spacing: Theme.px(8)
            model: root.files; currentIndex: root.fileIndex
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: ListView.view.width; height: Theme.px(66); radius: Theme.px(10); color: index === root.fileIndex ? Theme.panelStrong : Theme.panel
                Row { anchors.fill: parent; anchors.margins: Theme.px(10); spacing: Theme.px(12)
                    Image { width: Theme.px(76); height: Theme.px(46); source: "file://" + modelData.path; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    Column { anchors.verticalCenter: parent.verticalCenter; width: parent.width - Theme.px(100)
                        Text { text: modelData.name; color: Theme.text; font.family: Theme.family; font.pixelSize: Theme.px(16); elide: Text.ElideRight; width: parent.width }
                        Text { text: modelData.source; color: Theme.faint; font.family: Theme.family; font.pixelSize: Theme.px(12); elide: Text.ElideMiddle; width: parent.width }
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: { root.fileIndex = index; backend.setCustomWallpaper(modelData.path); root.browsing = false } }
            }
        }
    }
}
