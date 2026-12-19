import QtQuick

Item {
    id: t
    property var item
    property bool selected: false
    readonly property color base: item && item.color ? item.color : "#344b82"

    Rectangle {
        id: card
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Theme.px(4) }
        width: parent.width - Theme.px(8)
        height: Theme.px(132)
        radius: Theme.px(12)
        clip: true
        scale: t.selected ? 1.065 : 0.955
        opacity: t.selected ? 1 : 0.68
        color: Qt.darker(t.base, 1.8)
        border.width: t.selected ? Theme.px(3) : Theme.px(1)
        border.color: t.selected ? "#e8efff" : Qt.rgba(1, 1, 1, 0.12)
        Behavior on border.color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 220 } }

        Image {
            anchors.fill: parent
            visible: !!(t.item && (t.item.cover || t.item.icon))
            source: t.item && (t.item.cover || t.item.icon) ? (t.item.cover || t.item.icon) : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 620
            sourceSize.height: 360
            smooth: true
            mipmap: true
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.02) }
                GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.18) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.66) }
            }
        }
        Glyph {
            visible: !!(t.item && t.item.glyph) && !(t.item && (t.item.cover || t.item.icon))
            anchors.centerIn: parent
            width: parent.width * 0.23
            height: width
            kind: t.item && t.item.glyph ? t.item.glyph : ""
            color: "#ffffff"
        }
        Text {
            visible: !!t.item && !t.item.cover && !t.item.icon && !t.item.glyph
            anchors.centerIn: parent
            text: t.item && t.item.letter ? t.item.letter : (t.item && t.item.name ? t.item.name.charAt(0) : "")
            font.family: Theme.family
            font.pixelSize: Theme.px(58)
            font.bold: true
            color: "#ffffff"
        }
    }
    Text {
        anchors { left: parent.left; right: parent.right; top: card.bottom; topMargin: Theme.px(12) }
        text: t.item && t.item.name ? t.item.name : ""
        font.family: Theme.family
        font.pixelSize: Theme.px(18)
        font.bold: t.selected
        color: t.selected ? Theme.text : Theme.dim
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
    }
    Rectangle {
        visible: t.selected
        width: Theme.px(30)
        height: Theme.px(3)
        radius: height / 2
        color: "#ffffff"
        anchors { horizontalCenter: parent.horizontalCenter; top: card.bottom; topMargin: Theme.px(39) }
    }
}
