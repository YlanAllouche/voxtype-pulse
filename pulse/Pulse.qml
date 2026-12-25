import QtQuick
import QtQuick.Effects

Item {
    id: root
    // Supplied by Voxtype's Quickshell style loader.
    property string daemonState: "idle"
    property var session: null
    property var outcome: null
    property var audio: null

    readonly property bool listening: daemonState === "recording" || daemonState === "streaming"
    readonly property bool working: daemonState === "transcribing"
    readonly property bool finished: !listening && !working && !!outcome
        && !outcome.suppressed && outcome.at_ms >= started - 100
    readonly property bool success: finished && outcome.outcome === "ok"
    readonly property color accent: finished ? (success ? "#66f2bf" : "#ffbc64")
        : working ? "#bca6ff" : "#ff686d"
    readonly property string title: {
        if (listening) return "Recording"
        if (!finished) return "Transcribing"
        switch (outcome.outcome) {
        case "ok": return "Done"
        case "no_input": return "Microphone silent"
        case "empty":
        case "no_speech": return "No speech detected"
        case "output_failed": return "Couldn’t paste text"
        default: return "Transcription failed"
        }
    }

    property double started: 0
    property double now: 0
    readonly property double elapsed: Math.max(0, (now - started) / 1000)
    readonly property int limit: session?.max_duration_secs ?? 0
    readonly property bool ending: listening && limit > 0 && limit - elapsed <= 10
    readonly property int seconds: ending ? Math.max(0, Math.ceil(limit - elapsed)) : Math.floor(elapsed)
    readonly property string clock: Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")

    onListeningChanged: {
        if (listening) {
            now = Date.now()
            started = session?.started_at_ms || now
            samples = []
            peak = 0
        }
    }
    onSessionChanged: {
        if (listening && session?.started_at_ms) started = session.started_at_ms
    }

    // Keep the highest mic peak in each sample window so short syllables are visible.
    property real peak: 0
    property var samples: []
    readonly property int barCount: 34
    Connections {
        target: root.audio
        enabled: root.listening
        function onFrameReceived(peak, rms, vad, tsMs) {
            root.peak = Math.max(root.peak, peak)
        }
    }
    Timer {
        interval: 50
        running: root.visible && (root.listening || root.working)
        repeat: true
        onTriggered: {
            if (root.listening) {
                root.now = Date.now()
                const level = Math.min(1, Math.max(0, (20 * Math.log10(Math.max(0.001, root.peak)) + 48) / 46))
                root.samples = root.samples.slice(1 - root.barCount).concat(level * level)
                root.peak = 0
            } else {
                wave.phase += 0.32
            }
        }
    }

    Rectangle {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 54
        width: root.finished ? Math.max(282, heading.implicitWidth + 130) : 590
        height: root.finished ? 84 : 104
        scale: Math.min(1, (root.width - 24) / width)
        radius: 30
        color: "#15151e"
        border.width: 1
        border.color: "#626070"
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.tint("#191820", Qt.alpha(root.accent, 0.14)) }
            GradientStop { position: 0.38; color: "#191923" }
            GradientStop { position: 1; color: "#101119" }
        }
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#b0000000"
            shadowVerticalOffset: 7
            shadowBlur: 0.7
        }

        Rectangle {
            id: badge
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            width: root.finished ? 50 : 60
            height: width
            radius: width / 2
            color: root.accent
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 10
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 2
                border.color: root.accent
                opacity: 0.22
                SequentialAnimation on opacity {
                    running: root.listening && root.visible
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.55; duration: 800; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.15; duration: 800; easing.type: Easing.InOutSine }
                }
            }
            Canvas {
                id: glyph
                anchors.centerIn: parent
                width: 36
                height: 36
                property string symbol: root.finished ? (root.success ? "done" : "error")
                    : root.listening ? "mic" : "working"
                onSymbolChanged: requestPaint()
                property real angle: 0
                rotation: symbol === "working" ? angle : 0
                NumberAnimation on angle {
                    running: root.working && root.visible
                    from: 0; to: 360; duration: 1100; loops: Animation.Infinite
                }
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    ctx.strokeStyle = "#19151e"
                    ctx.fillStyle = "#19151e"
                    ctx.lineWidth = 3
                    ctx.lineCap = "round"
                    ctx.lineJoin = "round"
                    ctx.beginPath()
                    if (symbol === "mic") {
                        ctx.roundedRect(12.5, 3, 11, 19, 5.5, 5.5)
                        ctx.fill()
                        ctx.beginPath()
                        ctx.moveTo(7.5, 15)
                        ctx.arc(18, 16, 10.5, Math.PI, 0, true)
                        ctx.lineTo(28.5, 15)
                        ctx.moveTo(18, 27); ctx.lineTo(18, 32)
                        ctx.moveTo(13, 32); ctx.lineTo(23, 32)
                    } else if (symbol === "done") {
                        ctx.moveTo(7, 18); ctx.lineTo(15, 26); ctx.lineTo(29, 10)
                    } else if (symbol === "error") {
                        ctx.moveTo(18, 7); ctx.lineTo(18, 20)
                        ctx.moveTo(18, 27); ctx.lineTo(18, 28)
                    } else {
                        ctx.arc(18, 18, 12, 0, Math.PI * 1.53)
                    }
                    ctx.stroke()
                }
            }
        }

        Column {
            anchors.left: badge.right
            anchors.leftMargin: 21
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            Text {
                id: heading
                text: root.title
                font.family: "Adwaita Sans"
                font.pixelSize: 25
                font.weight: Font.Bold
                color: "#fffaff"
            }
            Text {
                visible: !root.listening && text.length > 0
                width: root.finished ? implicitWidth : 185
                elide: Text.ElideRight
                textFormat: Text.PlainText
                color: "#d7d4e0"
                font.family: "Adwaita Sans"
                font.pixelSize: 15
                text: {
                    if (root.finished) {
                        if (root.outcome.limit_reached) return "Time limit reached"
                        if (!root.success) return ""
                        return root.outcome.chars === 1 ? "1 character" : root.outcome.chars + " characters"
                    }
                    return root.session?.model || ""
                }
            }
        }

        Row {
            id: wave
            visible: !root.finished
            anchors.verticalCenter: parent.verticalCenter
            x: 294
            spacing: 2
            property real phase: 0
            Repeater {
                model: root.barCount
                Rectangle {
                    required property int index
                    readonly property real sample: root.samples[index - root.barCount + root.samples.length] || 0
                    readonly property real level: root.working
                        ? 0.12 + 0.52 * Math.pow(Math.cos(index * 0.145 - wave.phase), 6) : sample
                    anchors.verticalCenter: parent.verticalCenter
                    width: 4
                    height: 5 + 54 * level
                    radius: 2
                    color: Qt.tint(root.accent, Qt.alpha("#bb9afe", index / root.barCount))
                    Behavior on height { NumberAnimation { duration: 65; easing.type: Easing.OutQuad } }
                }
            }
        }

        Column {
            visible: !root.finished
            anchors.right: parent.right
            anchors.rightMargin: 22
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.clock
                color: root.ending ? "#ffbc64" : "#fffaff"
                font.family: "Noto Sans Mono"
                font.pixelSize: 23
                font.weight: Font.Bold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.ending
                text: "LEFT"
                font.pixelSize: 12
                font.letterSpacing: 1
                font.bold: true
                color: "#ffbc64"
            }
        }
    }
}
