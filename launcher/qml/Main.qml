import QtQuick
import QtQuick.Window
import QtQuick.Shapes

Window {
    id: win
    width: 1280; height: 720
    visible: true
    visibility: backend.windowedMode ? Window.Windowed : Window.FullScreen
    color: "#05060a"
    title: Theme.osName

    Binding { target: Theme; property: "u"; value: Math.max(0.4, Math.min(win.width / 1920, win.height / 1080)) * backend.uiScale }

    property string screen: "home"
    property bool introDone: true
    property color accent: home.current && home.current.color ? home.current.color : "#4f7cff"
    Behavior on accent { ColorAnimation { duration: 500 } }

    readonly property var homeItems: backend.games.concat(backend.liveSession ? [
        { name: "Install Hexplay", sub: "Install to an internal HDD or SSD", color: "#2f8fcb", glyph: "disk", kind: "installer" }
    ] : [])

    function dispatch(k) {
        if (!introDone || backend.running) return
        if (power.visible) power.handleKey(k)
        else if (screen === "settings") settings.handleKey(k)
        else if (screen === "installer") installer.handleKey(k)
        else if (screen === "account") account.handleKey(k)
        else if (screen === "mygames" || screen === "media" || screen === "library") collection.handleKey(k)
        else home.handleKey(k)
    }

    Item {
        id: root
        anchors.fill: parent
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onPressed: (e) => { win.dispatch(e.key); e.accepted = true }

        // Built-in Hexplay backgrounds remain available offline.
        readonly property var wallpaperTops: ["#10213d", "#12463f", "#54251f", "#393d49"]
        readonly property var wallpaperBottoms: ["#050812", "#071018", "#10090d", "#08090d"]
        Image {
            anchors.fill: parent
            source: backend.wallpaperSource
            visible: backend.wallpaperSource !== ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
        }
        Image {
            anchors.fill: parent
            source: home.current && (home.current.cover || home.current.icon) ? (home.current.cover || home.current.icon) : ""
            visible: win.screen === "home" && !!(home.current && (home.current.cover || home.current.icon))
            fillMode: Image.PreserveAspectCrop
            opacity: 0.20
            asynchronous: true
            cache: true
        }
        Rectangle {
            anchors.fill: parent
            visible: backend.wallpaperSource === ""
            gradient: Gradient {
                GradientStop { position: 0.0; color: root.wallpaperTops[backend.wallpaperPreset] }
                GradientStop { position: 0.62; color: Qt.darker(root.wallpaperTops[backend.wallpaperPreset], 2.0) }
                GradientStop { position: 1.0; color: root.wallpaperBottoms[backend.wallpaperPreset] }
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, backend.wallpaperSource === "" ? 0.04 : 0.42) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.72) }
            }
        }
        // The selected game contributes a restrained ambient accent over the wallpaper.
        
        Shape {
            anchors.fill: parent
            ShapePath {
                strokeColor: "transparent"
                startX: 0; startY: 0
                fillGradient: RadialGradient {
                    centerX: win.width * 0.5; centerY: win.height * 0.3
                    centerRadius: win.height * 0.75
                    focalX: centerX; focalY: centerY
                    GradientStop { position: 0.0; color: Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.14) }
                    GradientStop { position: 1.0; color: Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.0) }
                }
                PathLine { x: win.width; y: 0 }
                PathLine { x: win.width; y: win.height }
                PathLine { x: 0; y: win.height }
                PathLine { x: 0; y: 0 }
            }
        }

        HomeScreen {
            id: home
            anchors { fill: parent; leftMargin: Theme.px(72); rightMargin: Theme.px(72); topMargin: Theme.px(82); bottomMargin: Theme.px(88) }
            items: win.homeItems
            opacity: win.screen === "home" ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 220 } }
            onActivated: (item) => {
                if (item.kind === "installer") { installer.reset(); win.screen = "installer" }
                else backend.launch(item.gid)
            }
            onSettingsRequested: { settings.reset(); win.screen = "settings" }
            onAccountRequested: { account.reset(); win.screen = "account" }
            onMessageRequested: (message) => toast.show(message)
            onSectionRequested: (sectionName) => { win.screen = sectionName; if (sectionName === "mygames") backend.refreshGames(); else backend.scanMedia() }
            onPowerRequested: power.open()
        }
        CollectionScreen {
            id: collection
            anchors { fill: parent; leftMargin: Theme.px(140); rightMargin: Theme.px(140); topMargin: Theme.px(120); bottomMargin: Theme.px(110) }
            mode: win.screen
            title: win.screen === "mygames" ? "My games" : win.screen === "media" ? "Media" : "Library"
            items: win.screen === "mygames" ? backend.games : win.screen === "media" ? backend.media : backend.games.concat(backend.media)
            visible: win.screen === "mygames" || win.screen === "media" || win.screen === "library"
            onActivated: (item) => { if (item.kind === "media") backend.openMedia(item.path); else if (item.gid !== undefined) backend.launch(item.gid) }
            onClosed: win.screen = "home"
        }
        SettingsScreen {
            id: settings
            anchors { fill: parent; topMargin: Theme.px(130); bottomMargin: Theme.px(120) }
            opacity: win.screen === "settings" ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 220 } }
            onClosed: win.screen = "home"
        }


        AccountScreen {
            id: account
            anchors { fill: parent; leftMargin: Theme.px(220); rightMargin: Theme.px(220); topMargin: Theme.px(120); bottomMargin: Theme.px(120) }
            opacity: win.screen === "account" ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 220 } }
            onClosed: win.screen = "home"
        }

        InstallerScreen {
            id: installer
            anchors { fill: parent; topMargin: Theme.px(130); bottomMargin: Theme.px(120) }
            opacity: win.screen === "installer" ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 220 } }
            onClosed: win.screen = "home"
        }

        TopBar { anchors { left: parent.left; right: parent.right; top: parent.top } }
        HintBar {
            anchors { right: parent.right; rightMargin: Theme.px(80); bottom: parent.bottom; bottomMargin: Theme.px(36) }
            hints: power.visible ? power.hints : (win.screen === "settings" ? settings.hints : win.screen === "installer" ? installer.hints : win.screen === "account" ? account.hints : home.hints)
        }

        PowerMenu { id: power; onChosen: (act) => backend.power(act) }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.02, 0.02, 0.05, 0.9)
            opacity: backend.running ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Text {
                anchors.centerIn: parent
                text: "Starting " + backend.runningName
                font.family: Theme.family; font.pixelSize: Theme.px(52); font.bold: true
                color: Theme.text
            }
        }

        Toast {
            id: toast
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.px(120) }
        }

        // Startup animation
        Rectangle {
            id: intro
            anchors.fill: parent
            color: "#05060a"
            visible: !win.introDone
            Text {
                id: logo
                anchors.centerIn: parent
                text: Theme.osName
                font.family: Theme.family; font.pixelSize: Theme.px(120); font.bold: true
                color: Theme.text
                opacity: 0
                font.letterSpacing: Theme.px(4)
            }
            SequentialAnimation {
                running: !win.introDone
                PauseAnimation { duration: 300 }
                ScriptAction { script: Sfx.startup() }
                NumberAnimation { target: logo; property: "opacity"; to: 1; duration: 900; easing.type: Easing.OutCubic }
                PauseAnimation { duration: 900 }
                NumberAnimation { target: intro; property: "opacity"; to: 0; duration: 700 }
                ScriptAction { script: win.introDone = true }
            }
        }

        MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton; cursorShape: Qt.BlankCursor }
    }

    Connections {
        target: backend
        function onToast(msg) { toast.show(msg) }
    }
}
