import QtQuick

Rectangle {
    id: panel
    implicitWidth: 472
    implicitHeight: footer.y + footer.height + 20
    radius: 28
    color: "#171720"
    border.color: "#575665"
    property var presets: []
    property int current: -1
    property int selected: Math.max(0, current)
    property string message: ""
    property bool busy: false
    property bool failed: false
    signal chosen(int index)
    signal dismissed()

    function move(step) {
        if (!busy && presets.length)
            selected = (selected + step + presets.length) % presets.length
    }

    focus: true
    Keys.onEscapePressed: if (!busy) dismissed()
    Keys.onUpPressed: move(-1)
    Keys.onDownPressed: move(1)
    Keys.onReturnPressed: if (!busy) chosen(selected)
    Keys.onEnterPressed: if (!busy) chosen(selected)

    Row {
        x: 26
        y: 23
        height: 30
        spacing: 14
        Row {
            height: parent.height
            spacing: 3
            Repeater {
                model: [9, 20, 28, 14, 22, 10]
                Rectangle {
                    required property int modelData
                    required property int index
                    anchors.verticalCenter: parent.verticalCenter
                    width: 4
                    height: modelData
                    radius: 2
                    color: Qt.tint("#ff686d", Qt.alpha("#bb9afe", index / 5))
                }
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Dictation model"
            font.family: "Adwaita Sans"
            font.pixelSize: 23
            font.bold: true
            color: "#fffaff"
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 22
        y: 23
        height: 30
        width: 30
        radius: 15
        color: closeMouse.containsMouse ? "#444452" : "#2b2b36"
        Text {
            anchors.centerIn: parent
            text: "×"
            font.pixelSize: 20
            color: "#dbd9e8"
        }
        MouseArea {
            id: closeMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: !panel.busy
            onClicked: panel.dismissed()
        }
    }

    Column {
        id: choices
        x: 16
        y: 74
        width: parent.width - 32
        spacing: 6
        Repeater {
            model: panel.presets
            Rectangle {
                id: choice
                required property var modelData
                required property int index
                readonly property bool highlighted: index === panel.selected
                readonly property bool active: index === panel.current
                width: choices.width
                height: 64
                radius: 15
                color: highlighted ? "#332b47" : "#22222e"
                border.color: highlighted ? "#bc9eff" : "transparent"
                Rectangle {
                    x: 17
                    anchors.verticalCenter: parent.verticalCenter
                    width: 17
                    height: 17
                    radius: 9
                    border.width: 2
                    border.color: choice.active ? "#66f2bf" : "#757386"
                    color: "transparent"
                    Rectangle {
                        anchors.centerIn: parent
                        width: 7
                        height: 7
                        radius: 4
                        visible: choice.active
                        color: "#66f2bf"
                    }
                }
                Column {
                    x: 49
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text {
                        text: choice.modelData.title
                        color: "#fffaff"
                        font.family: "Adwaita Sans"
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: choice.modelData.detail
                        color: "#c2bfd0"
                        font.family: "Adwaita Sans"
                        font.pixelSize: 13
                    }
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    width: 68
                    height: 26
                    radius: 8
                    color: Qt.alpha(tag.color, 0.12)
                    Text {
                        id: tag
                        anchors.centerIn: parent
                        text: choice.modelData.tag
                        font.pixelSize: 12
                        font.bold: true
                        font.letterSpacing: 1
                        color: text === "CLOUD" ? "#ffbc80" : text === "CPU" ? "#8dd6ff" : "#cfb9ff"
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: !panel.busy
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: panel.selected = choice.index
                    onClicked: panel.chosen(choice.index)
                }
            }
        }
    }
    Text {
        id: footer
        x: 24
        width: panel.width - 48
        y: choices.y + choices.height + 18
        text: panel.message || "↑ ↓   Navigate          Enter   Select          Esc   Close"
        color: panel.failed ? "#ffbc80" : "#c2bfd0"
        font.family: "Adwaita Sans"
        font.pixelSize: 14
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
    }
}
