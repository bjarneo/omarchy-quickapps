import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// COFFEE theme: warm cream paper, coffee stains, mug-shaped tiles, latte swirl.
ShellRoot {
    id: root

    property var apps: []
    property int selectedIndex: 0
    readonly property var selectedApp: apps.length ? apps[selectedIndex] : null

    readonly property color cream: "#f5e6d3"
    readonly property color foam:  "#e8d5b9"
    readonly property color brew:  "#5b3a1c"
    readonly property color crema: "#a07050"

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
        color: "#f0f5e6d3"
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

        // Scattered coffee stain rings (decorative)
        Canvas {
            anchors.fill: parent
            antialiasing: true
            onPaint: {
                const ctx = getContext("2d"); ctx.reset();
                const stains = [
                    [width * 0.12, height * 0.20, 70],
                    [width * 0.88, height * 0.18, 50],
                    [width * 0.08, height * 0.78, 90],
                    [width * 0.92, height * 0.82, 60],
                    [width * 0.20, height * 0.55, 30]
                ];
                for (const [x, y, r] of stains) {
                    ctx.strokeStyle = "rgba(91,58,28,0.18)"; ctx.lineWidth = 3;
                    ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2); ctx.stroke();
                    ctx.strokeStyle = "rgba(91,58,28,0.10)"; ctx.lineWidth = 1.2;
                    ctx.beginPath(); ctx.arc(x, y, r - 7, 0, Math.PI * 2); ctx.stroke();
                    // Fill speckle
                    for (let i = 0; i < 30; ++i) {
                        ctx.fillStyle = "rgba(91,58,28," + (0.04 + Math.random() * 0.06) + ")";
                        const a = Math.random() * Math.PI * 2;
                        const rr = Math.random() * (r - 4);
                        ctx.fillRect(x + Math.cos(a) * rr, y + Math.sin(a) * rr, 2, 2);
                    }
                }
                // Paper grain
                for (let i = 0; i < 800; ++i) {
                    ctx.fillStyle = "rgba(91,58,28," + (Math.random() * 0.03) + ")";
                    ctx.fillRect(Math.random() * width, Math.random() * height, 1.5, 1.5);
                }
            }
        }

        // Top hand-lettered title
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top; anchors.topMargin: 60
            spacing: 4
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "the daily pour"
                color: root.brew
                font.family: "serif"; font.pixelSize: 38; font.italic: true; font.weight: Font.Bold
            }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 80; height: 1; color: root.crema }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "·  small batch · freshly ground  ·"
                color: root.crema
                font.family: "serif"; font.pixelSize: 12; font.italic: true; font.letterSpacing: 2
            }
        }

        Item {
            id: stage
            anchors.centerIn: parent
            width: 800; height: 800

            // Centre: latte mug viewed top-down with swirl
            Rectangle {
                id: mug
                anchors.centerIn: parent
                width: 260; height: 260; radius: 130
                color: root.brew
                border.color: root.crema; border.width: 4

                // Crema ring
                Rectangle {
                    anchors.centerIn: parent
                    width: 230; height: 230; radius: 115
                    color: root.foam
                    opacity: 0.9
                }
                // Latte art swirl (rosetta-ish)
                Canvas {
                    id: swirl
                    anchors.centerIn: parent
                    width: 220; height: 220
                    antialiasing: true
                    property real phase: 0
                    NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 18000; loops: Animation.Infinite }
                    onPhaseChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d"); ctx.reset();
                        ctx.translate(width/2, height/2);
                        ctx.strokeStyle = "rgba(91,58,28,0.55)"; ctx.lineWidth = 2;
                        ctx.beginPath();
                        for (let t = 0; t < 200; ++t) {
                            const r = t * 0.5;
                            const a = t * 0.18 + phase;
                            const x = Math.cos(a) * r;
                            const y = Math.sin(a) * r;
                            t === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y);
                        }
                        ctx.stroke();
                        // Heart at center
                        ctx.fillStyle = "rgba(91,58,28,0.7)";
                        ctx.beginPath();
                        ctx.moveTo(0, 6);
                        ctx.bezierCurveTo(-14, -8, -22, 8, 0, 22);
                        ctx.bezierCurveTo(22, 8, 14, -8, 0, 6);
                        ctx.fill();
                    }
                }

                // App name printed on the foam
                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 80
                    text: root.selectedApp ? root.selectedApp.name.toLowerCase() : "—"
                    color: root.brew
                    font.family: "serif"; font.pixelSize: 18; font.italic: true; font.letterSpacing: 4; font.weight: Font.Bold
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 170
                text: root.selectedApp ? "order:  " + root.selectedApp.exec : ""
                color: root.crema
                font.family: "serif"; font.pixelSize: 12; font.italic: true; font.letterSpacing: 2
            }

            Repeater {
                model: root.apps
                delegate: Tile {
                    required property var modelData
                    required property int index
                    appName: modelData.name || ""
                    iconName: modelData.icon || ""
                    focused: index === root.selectedIndex
                    property real angleRad: root.angleDegFor(index) * Math.PI / 180
                    x: stage.width/2  - width/2  + Math.cos(angleRad) * 310
                    y: stage.height/2 - height/2 + Math.sin(angleRad) * 310
                    Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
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
            anchors.bottom: parent.bottom; anchors.bottomMargin: 50
            text: "tab to taste · enter to sip · esc when full"
            color: root.crema
            font.family: "serif"; font.pixelSize: 12; font.italic: true; font.letterSpacing: 2
        }
    }

    component Tile: Item {
        property string appName: ""
        property string iconName: ""
        property bool focused: false
        implicitWidth: 100; implicitHeight: 130

        // Mug body (rounded rectangle) + handle on the right
        Rectangle {
            id: body
            anchors.horizontalCenter: parent.horizontalCenter
            width: 86; height: 96; radius: 8
            color: focused ? root.brew : root.cream
            border.color: focused ? root.crema : root.brew
            border.width: focused ? 3 : 1.5
        }
        // Handle (open ring on right side)
        Rectangle {
            anchors.verticalCenter: body.verticalCenter
            anchors.left: body.right; anchors.leftMargin: -4
            width: 16; height: 30; radius: 8
            color: "transparent"
            border.color: focused ? root.crema : root.brew
            border.width: focused ? 3 : 1.5
        }
        // Coffee surface inside the mug (small circle)
        Rectangle {
            anchors.horizontalCenter: body.horizontalCenter
            anchors.top: body.top; anchors.topMargin: 8
            width: 68; height: 16; radius: 8
            color: focused ? root.foam : root.brew
            opacity: 0.7
        }
        Image {
            id: iconImg
            anchors.horizontalCenter: body.horizontalCenter
            anchors.verticalCenter: body.verticalCenter
            anchors.verticalCenterOffset: 6
            width: 40; height: 40
            source: iconName ? Quickshell.iconPath(iconName, true) : ""
            smooth: true; asynchronous: true; fillMode: Image.PreserveAspectFit
            visible: status === Image.Ready
            opacity: focused ? 0.95 : 0.7
        }
        Text {
            anchors.horizontalCenter: body.horizontalCenter
            anchors.verticalCenter: body.verticalCenter
            anchors.verticalCenterOffset: 8
            visible: !iconImg.visible
            text: appName ? appName.charAt(0).toLowerCase() : "?"
            color: focused ? root.foam : root.brew
            font.family: "serif"; font.pixelSize: 32; font.italic: true; font.weight: Font.Bold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            text: (appName || "").toLowerCase()
            color: focused ? root.brew : root.crema
            font.family: "serif"; font.pixelSize: 11; font.italic: true; font.letterSpacing: 2; font.weight: Font.Bold
        }
        scale: focused ? 1.14 : 1.0
        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        rotation: focused ? -3 : 0
        Behavior on rotation { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    }
}
