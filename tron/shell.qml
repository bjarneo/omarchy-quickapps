import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// TRON theme: neon cyan-on-black, sharp right angles, grid floor.
ShellRoot {
    id: root

    property var apps: []
    property int selectedIndex: 0
    readonly property var selectedApp: apps.length ? apps[selectedIndex] : null
    readonly property color accent: selectedApp ? Qt.color(selectedApp.color) : Qt.color("#00f0ff")

    function rotate(d) { if (apps.length) selectedIndex = (selectedIndex + d + apps.length) % apps.length; }
    function angleDegFor(i) { return apps.length ? (360 * i) / apps.length - 90 : -90; }

    Process {
        running: true
        command: ["bash","-c","cat \"$HOME/.config/omarchy-quickapps/apps.json\" 2>/dev/null || cat \""+Quickshell.shellDir+"/apps.example.json\""]
        stdout: StdioCollector {
            onStreamFinished: { try { root.apps = (JSON.parse(this.text).apps) || []; } catch(e) { console.warn("parse failed:",e); } }
        }
    }

    Process { id: launchProc; running: false; onExited: Qt.quit() }
    function launchSelected() {
        const a = selectedApp; if (!a) return;
        launchProc.command = ["sh","-c","setsid -f " + a.exec + " >/dev/null 2>&1"];
        launchProc.running = true;
    }

    PanelWindow {
        anchors { top: true; bottom: true; left: true; right: true }
        color: "#ee000308"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "omarchy-quickapps"

        MouseArea { anchors.fill: parent; onClicked: Qt.quit() }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Escape || e.key === Qt.Key_Q) { Qt.quit(); e.accepted = true; }
                else if (e.key === Qt.Key_Left || e.key === Qt.Key_H || e.key === Qt.Key_Up || e.key === Qt.Key_K
                       || (e.key === Qt.Key_Tab && (e.modifiers & Qt.ShiftModifier))) { root.rotate(-1); e.accepted = true; }
                else if (e.key === Qt.Key_Right || e.key === Qt.Key_L || e.key === Qt.Key_Down || e.key === Qt.Key_J
                       || e.key === Qt.Key_Tab) { root.rotate(+1); e.accepted = true; }
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { root.launchSelected(); e.accepted = true; }
                else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) {
                    const i = e.key - Qt.Key_1;
                    if (i < root.apps.length) { root.selectedIndex = i; root.launchSelected(); }
                    e.accepted = true;
                }
            }
        }

        // Perspective grid floor
        Canvas {
            anchors.fill: parent
            antialiasing: true
            onPaint: {
                const ctx = getContext("2d"); ctx.reset();
                ctx.strokeStyle = "rgba(0, 240, 255, 0.15)"; ctx.lineWidth = 1;
                const horizon = height * 0.55;
                // verticals converging at center
                for (let i = -20; i <= 20; ++i) {
                    const x = width/2 + (i * width/8);
                    ctx.beginPath(); ctx.moveTo(x, horizon); ctx.lineTo(width/2, horizon); ctx.stroke();
                    ctx.beginPath(); ctx.moveTo(x, height); ctx.lineTo(width/2, horizon); ctx.stroke();
                }
                // horizontals receding
                for (let r = 0; r < 14; ++r) {
                    const t = Math.pow(r / 14, 2.2);
                    const y = horizon + t * (height - horizon);
                    ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke();
                }
            }
        }

        // Bracket frame corners (sharp Tron-style)
        Repeater {
            model: 4
            delegate: Item {
                required property int index
                width: 60; height: 60
                x: (index % 2) ? parent.width - width - 30 : 30
                y: (index < 2) ? 30 : parent.height - height - 30
                Rectangle { width: parent.width; height: 2; color: "#00f0ff"; y: (index < 2) ? 0 : parent.height - 2 }
                Rectangle { width: 2; height: parent.height; color: "#00f0ff"; x: (index % 2) ? parent.width - 2 : 0 }
            }
        }

        // Top label
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top; anchors.topMargin: 50
            text: "/ / / G R I D / / /"
            color: "#00f0ff"
            font.family: "monospace"; font.pixelSize: 14; font.letterSpacing: 8; font.weight: Font.Bold
        }

        // Stage with circular tile layout
        Item {
            id: stage
            anchors.centerIn: parent
            width: 760; height: 760

            // Concentric ring outlines (right-angle hexagon)
            Shape {
                anchors.fill: parent
                antialiasing: true
                ShapePath {
                    strokeColor: Qt.rgba(0, 0.94, 1, 0.45); strokeWidth: 1.5; fillColor: "transparent"
                    startX: stage.width/2; startY: 60
                    PathLine { x: stage.width - 80; y: stage.height/2 - 100 }
                    PathLine { x: stage.width - 80; y: stage.height/2 + 100 }
                    PathLine { x: stage.width/2;    y: stage.height - 60 }
                    PathLine { x: 80;               y: stage.height/2 + 100 }
                    PathLine { x: 80;               y: stage.height/2 - 100 }
                    PathLine { x: stage.width/2;    y: 60 }
                }
                ShapePath {
                    strokeColor: Qt.rgba(0, 0.94, 1, 0.18); strokeWidth: 1; fillColor: "transparent"
                    startX: stage.width/2; startY: 120
                    PathLine { x: stage.width - 140; y: stage.height/2 - 60 }
                    PathLine { x: stage.width - 140; y: stage.height/2 + 60 }
                    PathLine { x: stage.width/2;     y: stage.height - 120 }
                    PathLine { x: 140;               y: stage.height/2 + 60 }
                    PathLine { x: 140;               y: stage.height/2 - 60 }
                    PathLine { x: stage.width/2;     y: 120 }
                }
            }

            // Centre identity
            Column {
                anchors.centerIn: parent
                spacing: 12
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "PROGRAM"
                    color: "#005f6b"
                    font.family: "monospace"; font.pixelSize: 10; font.letterSpacing: 4; font.weight: Font.Bold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.selectedApp ? root.selectedApp.name : "IDLE"
                    color: root.accent
                    Behavior on color { ColorAnimation { duration: 220 } }
                    font.family: "monospace"; font.pixelSize: 28; font.letterSpacing: 10; font.weight: Font.Bold
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 120; height: 2; color: root.accent
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.selectedApp ? "> " + root.selectedApp.exec : ""
                    color: "#5fc6d4"
                    font.family: "monospace"; font.pixelSize: 11; font.letterSpacing: 2
                }
            }

            // Tile orbit
            Repeater {
                model: root.apps
                delegate: Tile {
                    required property var modelData
                    required property int index
                    appName: modelData.name || ""
                    iconName: modelData.icon || ""
                    accent: modelData.color || "#00f0ff"
                    focused: index === root.selectedIndex
                    property real angleRad: root.angleDegFor(index) * Math.PI / 180
                    x: stage.width/2  - width/2  + Math.cos(angleRad) * 280
                    y: stage.height/2 - height/2 + Math.sin(angleRad) * 280
                    Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedIndex = parent.index
                        onClicked: { root.selectedIndex = parent.index; root.launchSelected(); }
                    }
                }
            }
        }

        // Bottom hint
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 50
            text: "[ < > ] CYCLE   [ ENTER ] DERESOLUTION   [ ESC ] ESCAPE"
            color: "#3d8a99"
            font.family: "monospace"; font.pixelSize: 10; font.letterSpacing: 4; font.weight: Font.Bold
        }
    }

    component Tile: Item {
        property string appName: ""
        property string iconName: ""
        property color accent: "#00f0ff"
        property bool focused: false
        implicitWidth: 100; implicitHeight: 124

        Rectangle {
            id: box
            width: 100; height: 100
            anchors.horizontalCenter: parent.horizontalCenter
            color: focused ? Qt.rgba(0, 0.94, 1, 0.08) : "#000a0f"
            border.color: focused ? accent : "#1a5560"
            border.width: focused ? 2 : 1
        }
        // Tron corner brackets at the four corners of the tile
        Repeater {
            model: focused ? 4 : 0
            delegate: Item {
                required property int index
                width: 10; height: 10
                x: box.x + (index % 2 ? box.width - width : 0)
                y: box.y + (index < 2 ? 0 : box.height - height)
                Rectangle { width: 10; height: 2; color: accent; y: 0 }
                Rectangle { width: 2; height: 10; color: accent; x: 0 }
            }
        }
        Image {
            id: iconImg
            anchors.centerIn: box
            width: 46; height: 46
            source: iconName ? Quickshell.iconPath(iconName, true) : ""
            smooth: true; asynchronous: true; fillMode: Image.PreserveAspectFit
            visible: status === Image.Ready
        }
        Text {
            anchors.centerIn: box
            visible: !iconImg.visible
            text: appName ? appName.charAt(0) : "?"
            color: focused ? accent : "#5fc6d4"
            font.family: "monospace"; font.pixelSize: 36; font.weight: Font.Bold
        }
        Text {
            anchors.horizontalCenter: box.horizontalCenter
            anchors.top: box.bottom; anchors.topMargin: 6
            text: appName
            color: focused ? "#ffffff" : "#3d8a99"
            font.family: "monospace"; font.pixelSize: 10; font.letterSpacing: 2.5; font.weight: Font.Bold
        }
        scale: focused ? 1.12 : 1.0
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }
}
