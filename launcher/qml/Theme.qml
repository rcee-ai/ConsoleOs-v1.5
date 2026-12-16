pragma Singleton
import QtQuick

QtObject {
    // Scale factor: 1.0 at 1920x1080. Main.qml keeps it in sync with the window.
    property real u: 1.0
    function px(n) { return Math.round(n * u) }

    readonly property string osName: "ConsoleOS"   // rename the system here
    readonly property color text: "#f4f5fb"
    readonly property color dim: "#a3a8c0"
    readonly property color faint: "#6d7391"
    readonly property color panel: Qt.rgba(1, 1, 1, 0.07)
    readonly property color panelStrong: Qt.rgba(1, 1, 1, 0.14)
    readonly property color good: "#5fd48a"
    readonly property color bad: "#ff6b6b"
    readonly property color warn: "#ffd24d"
    readonly property color info: "#5b9bff"

    property FontLoader regular: FontLoader { source: Qt.resolvedUrl("../fonts/Barlow-Regular.ttf") }
    property FontLoader medium: FontLoader { source: Qt.resolvedUrl("../fonts/Barlow-Medium.ttf") }
    property FontLoader bold: FontLoader { source: Qt.resolvedUrl("../fonts/Barlow-Bold.ttf") }
    // Keep a known installed family available while the bundled face loads.
    readonly property string family: regular.status === FontLoader.Ready && regular.name.length > 0
                                    ? regular.name : "DejaVu Sans"
}
