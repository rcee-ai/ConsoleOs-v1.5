pragma Singleton
import QtQuick

QtObject {
    // Scale factor: 1.0 at 1920x1080. Main.qml keeps it in sync with the window.
    property real u: 1.0
    function px(n) { return Math.round(n * u) }

    readonly property string osName: "ConsoleOS"
    readonly property color text: "#f4f5fb"
    readonly property color dim: "#a3a8c0"
    readonly property color faint: "#6d7391"
    readonly property color panel: Qt.rgba(1, 1, 1, 0.07)
    readonly property color panelStrong: Qt.rgba(1, 1, 1, 0.14)
    readonly property color good: "#5fd48a"
    readonly property color bad: "#ff6b6b"
    readonly property color warn: "#ffd24d"
    readonly property color info: "#5b9bff"

    // Use a distro-installed, fontconfig-discoverable family instead of a
    // QML FontLoader loading three bundled Barlow faces at runtime.
    readonly property string family: "Noto Sans"
}
