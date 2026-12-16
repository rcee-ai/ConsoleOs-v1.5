pragma Singleton
import QtQuick
import QtMultimedia

QtObject {
    property SoundEffect _move: SoundEffect { source: Qt.resolvedUrl("../../sounds/move.wav"); volume: 0.5 }
    property SoundEffect _select: SoundEffect { source: Qt.resolvedUrl("../../sounds/select.wav"); volume: 0.6 }
    property SoundEffect _back: SoundEffect { source: Qt.resolvedUrl("../../sounds/back.wav"); volume: 0.5 }
    property SoundEffect _startup: SoundEffect { source: Qt.resolvedUrl("../../sounds/startup.wav"); volume: 0.8 }

    function move() { _move.play() }
    function select() { _select.play() }
    function back() { _back.play() }
    function startup() { _startup.play() }
}
