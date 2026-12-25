// Run from the repository root with qml6 tools/Capture.qml.
import QtQuick
import "../pulse"
import "../picker"

Window {
    id: window
    width: 680
    height: 480
    visible: true
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput
    color: "transparent"
    readonly property var states: ["recording", "countdown", "transcribing", "ok", "no_input", "no_speech", "output_failed", "error", "picker"]
    property int index: 0
    readonly property string stateName: states[index]
    Presets { id: presets }

    Item {
        id: frame
        anchors.centerIn: parent
        width: picker.visible ? 520 : osd.finished ? 440 : 660
        height: picker.visible ? 450 : osd.finished ? 176 : 196
        Pulse {
            id: osd
            anchors.fill: parent
            visible: !picker.visible
            session: ({ started_at_ms: Date.now() - 13000, max_duration_secs: 60, model: "small" })
            daemonState: window.index < 2 ? "recording" : window.index === 2 ? "transcribing" : "idle"
            outcome: window.index < 3 ? null : ({ at_ms: Date.now(), outcome: window.stateName, chars: 82 })
        }
        ModelPicker {
            id: picker
            anchors.centerIn: parent
            presets: presets.items
            current: 0
            visible: window.stateName === "picker"
        }
    }

    Timer {
        running: true
        interval: 16
        repeat: true
        onTriggered: {
            if (osd.listening) {
                osd.samples = [.09,.16,.28,.1,.25,.48,.78,.54,.32,.18,.38,.72,.93,.69,.28,.13,.07,.1,.21,.36,.67,.46,.83,.62,.33,.23,.18,.28,.47,.67,.34,.19,.07,.04]
                osd.started = Date.now() - (window.index === 0 ? 13000 : 53000)
            }
        }
    }
    Timer {
        id: capture
        running: true
        interval: 500
        onTriggered: {
            if (!frame.grabToImage(result => {
                if (!result.saveToFile("docs/images/" + window.stateName + ".png")) {
                    console.error("Cannot save " + window.stateName)
                    Qt.exit(1)
                    return
                }
                if (window.index + 1 === window.states.length) Qt.quit()
                else {
                    window.index++
                    capture.restart()
                }
            }, Qt.size(frame.width * 2, frame.height * 2))) Qt.exit(1)
        }
    }
}
