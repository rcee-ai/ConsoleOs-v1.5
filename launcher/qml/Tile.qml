import QtQuick

// Landscape game card inspired by the PlayStation home-screen library.
Item {
    id: t
    property var item
    property bool selected: false
    readonly property color base: item && item.color ? item.color : "#344b82"
    readonly property real cardW: Theme.px(340)
    readonly property real cardH: Theme.px(192)

    Rectangle {
        id: card
        width: t.cardW
        height: t.cardH
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Theme.px(4) }
        radius: Theme.px(18)
        clip: true
        scale: t.selected ? 1.055 : 0.96
        opacity: t.selected ? 1.0 : 0.68
        color: Qt.darker(t.base, 1.8)
        border.width: t.selected ? Theme.px(3) : Theme.px(1)
        border.color: t.selected ? "#ffffff" : Qt.rgba(1, 1, 1, 0.12)
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 220 } }

        Image {
            anchors.fill: parent
            visible: !!(t.item && t.item.icon)
            source: t.item && t.item.icon ? t.item.icon : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 680
            sourceSize.height: 384
            smooth: true
            mipmap: true
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.04) }
                GradientStop { position: 0.48; color: Qt.rgba(0, 0, 0, 0.12) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.76) }
            }
        }

        Glyph {
            visible: !!(t.item && t.item.glyph)
            anchors.centerIn: parent
            width: parent.width * 0.24
            height: width
            kind: t.item && t.item.glyph ? t.item.glyph : ""
            color: Qt.rgba(1, 1, 1, 0.94)
        }

        Text {
            visible: !!t.item && !t.item.icon && !t.item.glyph
            anchors.centerIn: parent
            text: t.item && t.item.letter ? t.item.letter : (t.item && t.item.name ? t.item.name.charAt(0) : "")
            font.family: Theme.family
            font.pixelSize: Theme.px(76)
            font.bold: true
            color: Qt.rgba(1, 1, 1, 0.92)
        }
    }

    Text {
        anchors { left: parent.left; right: parent.right; top: card.bottom; topMargin: Theme.px(15) }
        text: t.item && t.item.name ? t.item.name : ""
        font.family: Theme.family
        font.pixelSize: Theme.px(23)
        font.bold: t.selected
        color: t.selected ? Theme.text : Theme.dim
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
    }

    Rectangle {
        visible: t.selected
        width: Theme.px(38)
        height: Theme.px(4)
        radius: height / 2
        color: "#ffffff"
        anchors { horizontalCenter: parent.horizontalCenter; top: card.bottom; topMargin: Theme.px(46) }
    }
}
