import QtQuick

// One tile on the home rail.
Item {
    id: t
    property var item
    property bool selected: false
    readonly property color base: item && item.color ? item.color : "#4f7cff"
    readonly property real size: Theme.px(270)

    Rectangle {
        id: card
        width: t.size; height: t.size
        anchors.centerIn: parent
        radius: Theme.px(30)
        scale: t.selected ? 1.2 : 1.0
        opacity: t.selected ? 1.0 : 0.6
        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 240 } }
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.lighter(t.base, 1.2) }
            GradientStop { position: 1.0; color: Qt.darker(t.base, 2.0) }
        }
        border.width: t.selected ? Theme.px(4) : 0
        border.color: Qt.rgba(1, 1, 1, 0.92)

        Image {
            visible: !!(t.item && t.item.icon)
            anchors.centerIn: parent
            width: parent.width * 0.62; height: width
            source: t.item && t.item.icon ? t.item.icon : ""
            fillMode: Image.PreserveAspectFit
            sourceSize.width: 256; sourceSize.height: 256
            smooth: true; mipmap: true
        }
        Glyph {
            visible: !!(t.item && t.item.glyph)
            anchors.centerIn: parent
            width: parent.width * 0.5; height: width
            kind: t.item && t.item.glyph ? t.item.glyph : ""
            color: Qt.rgba(1, 1, 1, 0.95)
        }
        Text {
            visible: !!t.item && !t.item.icon && !t.item.glyph
            anchors.centerIn: parent
            text: t.item && t.item.letter ? t.item.letter : ""
            font.family: Theme.family; font.pixelSize: Theme.px(150); font.bold: true
            color: Qt.rgba(1, 1, 1, 0.9)
        }
    }
}
