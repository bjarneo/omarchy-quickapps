import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// HEXGRID theme: clean honeycomb, configurable accent, no chrome.
// The neutral default — same hex tile language as ironman, stripped of HUD.
ShellRoot {
    id: root

    property var apps: []
    property int selectedIndex: 0
    readonly property var selectedApp: apps.length ? apps[selectedIndex] : null
    readonly property color accent: selectedApp ? Qt.color(selectedApp.color) : Qt.color("#b8d4ff")

    function rotate(d) { if (apps.length) selectedIndex = (selectedIndex + d + apps.length) % apps.length; }
    function angleDegFor(i) { return apps.length ? (360 * i) / apps.length - 90 : -90; }

    Process {
        running: true
        command: ["bash","-c","cat \"$HOME/.config/omarchy-quickapps/apps.json\" 2>/dev/null || cat \""+Quickshell.shellDir+"/apps.example.json\""]
        stdout: StdioCollector {
            onStreamFinished: { try { root.apps = (JSON.parse(this.text).apps) || []; } catch(e) { console.warn(e); } }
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
        color: "#e81a1d24"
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

        // Faint honeycomb background pattern
        Canvas {
            anchors.fill: parent
            antialiasing: true
            onPaint: {
                const ctx = getContext("2d"); ctx.reset();
                ctx.strokeStyle = "rgba(255,255,255,0.03)"; ctx.lineWidth = 1;
                const s = 38; // hex size
                for (let row = -1; row * s * 0.75 < height + s; ++row) {
                    for (let col = -1; col * s * 1.5 < width + s; ++col) {
                        const cx = col * s * 1.5 + (row % 2 ? s * 0.75 : 0);
                        const cy = row * s * 0.866;
                        ctx.beginPath();
                        for (let i = 0; i < 6; ++i) {
                            const a = i * Math.PI / 3;
                            const x = cx + Math.cos(a) * s / 2;
                            const y = cy + Math.sin(a) * s / 2;
                            i ? ctx.lineTo(x, y) : ctx.moveTo(x, y);
                        }
                        ctx.closePath(); ctx.stroke();
                    }
                }
            }
        }

        Item {
            id: stage
            anchors.centerIn: parent
            width: 780; height: 780

            // Centre cluster
            Column {
                anchors.centerIn: parent
                spacing: 8
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.selectedApp ? root.selectedApp.name : "—"
                    color: root.accent
                    Behavior on color { ColorAnimation { duration: 200 } }
                    font.family: "sans-serif"; font.pixelSize: 28; font.letterSpacing: 4; font.weight: Font.DemiBold
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 60; height: 2; color: root.accent
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.selectedApp ? root.selectedApp.exec : ""
                    color: "#7a8896"
                    font.family: "monospace"; font.pixelSize: 11
                }
            }

            Repeater {
                model: root.apps
                delegate: Tile {
                    required property var modelData
                    required property int index
                    appName: modelData.name || ""
                    iconName: modelData.icon || ""
                    tileAccent: modelData.color || "#b8d4ff"
                    focused: index === root.selectedIndex
                    property real angleRad: root.angleDegFor(index) * Math.PI / 180
                    x: stage.width/2  - width/2  + Math.cos(angleRad) * 270
                    y: stage.height/2 - height/2 + Math.sin(angleRad) * 270
                    Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedIndex = parent.index
                        onClicked: { root.selectedIndex = parent.index; root.launchSelected(); }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40
            text: "tab cycle  ·  enter launch  ·  esc quit"
            color: "#5a6670"
            font.family: "sans-serif"; font.pixelSize: 11; font.letterSpacing: 3
        }
    }

    component Tile: Item {
        property string appName: ""
        property string iconName: ""
        property color tileAccent: "#b8d4ff"
        property bool focused: false
        implicitWidth: 100; implicitHeight: 124

        Shape {
            id: hex
            width: 100; height: 100
            anchors.horizontalCenter: parent.horizontalCenter
            antialiasing: true
            ShapePath {
                strokeColor: focused ? tileAccent : Qt.rgba(1, 1, 1, 0.15)
                strokeWidth: focused ? 2 : 1
                fillColor: focused ? Qt.rgba(tileAccent.r, tileAccent.g, tileAccent.b, 0.12) : Qt.rgba(1, 1, 1, 0.03)
                startX: 25; startY: 0
                PathLine { x: 75;  y: 0 }
                PathLine { x: 100; y: 50 }
                PathLine { x: 75;  y: 100 }
                PathLine { x: 25;  y: 100 }
                PathLine { x: 0;   y: 50 }
                PathLine { x: 25;  y: 0 }
            }
        }
        Image {
            id: iconImg
            anchors.centerIn: hex
            width: 44; height: 44
            source: iconName ? Quickshell.iconPath(iconName, true) : ""
            smooth: true; asynchronous: true; fillMode: Image.PreserveAspectFit
            visible: status === Image.Ready
        }
        Text {
            anchors.centerIn: hex
            visible: !iconImg.visible
            text: appName ? appName.charAt(0) : "?"
            color: focused ? tileAccent : "#cfd8dc"
            font.family: "sans-serif"; font.pixelSize: 32; font.weight: Font.DemiBold
        }
        Text {
            anchors.horizontalCenter: hex.horizontalCenter
            anchors.top: hex.bottom; anchors.topMargin: 6
            text: appName
            color: focused ? "#ffffff" : "#7a8896"
            font.family: "sans-serif"; font.pixelSize: 10; font.letterSpacing: 2
        }
        scale: focused ? 1.12 : 1.0
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }
}
