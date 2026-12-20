import QtQuick

Item {
    id: root
    property string mode: "signin"
    property string emailValue: ""
    property string passwordValue: ""
    property string displayValue: ""
    property string usernameValue: ""
    property int fieldIndex: 0
    property bool busy: identity.busy
    readonly property var hints: keyboard.visible ? keyboard.hints
        : [{ b: "A", t: "Select field" }, { b: "Start", t: "Continue" }, { b: "B", t: "Back" }]
    signal closed()

    function reset() { fieldIndex = 0; mode = identity.signedIn ? "profile" : "signin"; identity.resume() }
    function handleKey(k) {
        if (keyboard.visible) { keyboard.handleKey(k); return }
        if (k === Qt.Key_Up) fieldIndex = Math.max(0, fieldIndex - 1)
        else if (k === Qt.Key_Down) fieldIndex = Math.min(identity.signedIn ? 1 : mode === "signup" ? 5 : 4, fieldIndex + 1)
        else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) activateField()
        else if (k === Qt.Key_Escape) closed()
    }
    function activateField() {
        if (identity.signedIn) {
            if (fieldIndex === 0) identity.signOut()
            else closed()
            return
        }
        if (fieldIndex === 0) keyboard.open("Email address", function(v) { emailValue = v })
        else if (fieldIndex === 1) keyboard.open("Password", function(v) { passwordValue = v })
        else if (mode === "signup" && fieldIndex === 2) keyboard.open("Display name", function(v) { displayValue = v })
        else if (mode === "signup" && fieldIndex === 3) keyboard.open("Username (optional)", function(v) { usernameValue = v })
        else if (fieldIndex === (mode === "signup" ? 4 : 2)) submit()
        else if (mode === "signin" && fieldIndex === 3) identity.recoverPassword(emailValue)\n        else if (fieldIndex === (mode === "signup" ? 5 : 4)) mode = mode === "signup" ? "signin" : "signup"
    }
    function submit() {
        if (mode === "signup") identity.signUp(emailValue, passwordValue, displayValue, usernameValue)
        else identity.signIn(emailValue, passwordValue)
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.px(30)
        color: Theme.panel
        border.color: Theme.panelStrong
        border.width: Theme.px(1)
    }
    Column {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.72, Theme.px(900))
        spacing: Theme.px(16)
        Text {
            text: identity.signedIn ? "Your Hexplay ID" : (root.mode === "signup" ? "Create your Hexplay ID" : "Sign in to Hexplay")
            color: Theme.text
            font.family: Theme.family; font.pixelSize: Theme.px(42); font.bold: true
        }
        Text {
            visible: identity.signedIn
            text: identity.hexplayId
            color: "#8caeff"
            font.family: Theme.family; font.pixelSize: Theme.px(38); font.bold: true
        }
        Text {
            visible: identity.signedIn
            text: identity.displayName + (identity.username ? "  ·  @" + identity.username : "") + "\n" + identity.email
            color: Theme.dim
            font.family: Theme.family; font.pixelSize: Theme.px(22)
        }
        Repeater {
            model: identity.signedIn ? ["Sign out", "Back"] :
                (root.mode === "signup"
                    ? ["Email: " + (root.emailValue || "Select"), "Password: " + (root.passwordValue ? "••••••••" : "Select"), "Display name: " + (root.displayValue || "Select"), "Username: " + (root.usernameValue || "Optional"), "Create account", "Already have an account? Sign in"]
                    : ["Email: " + (root.emailValue || "Select"), "Password: " + (root.passwordValue ? "••••••••" : "Select"), "Sign in", "Forgot password?", "Create a new account"])
            delegate: Rectangle {
                required property string modelData
                required property int index
                width: parent.width; height: Theme.px(58); radius: Theme.px(12)
                color: root.fieldIndex === index ? Theme.panelStrong : Qt.rgba(1,1,1,0.035)
                Text {
                    anchors { left: parent.left; leftMargin: Theme.px(20); verticalCenter: parent.verticalCenter }
                    text: parent.modelData
                    color: Theme.text
                    font.family: Theme.family; font.pixelSize: Theme.px(21)
                }
                MouseArea { anchors.fill: parent; onClicked: { root.fieldIndex = index; root.activateField() } }
            }
        }
        Text {
            width: parent.width
            text: identity.statusMessage
            color: identity.signedIn ? Theme.good : Theme.dim
            wrapMode: Text.WordWrap
            font.family: Theme.family; font.pixelSize: Theme.px(18)
        }
        Text {
            visible: identity.busy
            text: "Connecting to Hexplay…"
            color: Theme.info
            font.family: Theme.family; font.pixelSize: Theme.px(18)
        }
        Text {
            visible: !identity.signedIn
            text: "Local play and local saves remain available without an account or internet."
            color: Theme.faint
            wrapMode: Text.WordWrap
            font.family: Theme.family; font.pixelSize: Theme.px(16)
        }
    }
    OnScreenKeyboard { id: keyboard; z: 10 }
}
