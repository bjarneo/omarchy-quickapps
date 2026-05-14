import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// VAPORWAVE theme v2: cleaner geometry, neon halo selector, no per-tile chaos.
ShellRoot {
    id: root

    property var apps: []
    property int selectedIndex: 0
    readonly property var selectedApp: apps.length ? apps[selectedIndex] : null

    readonly property color hotPink:   "#ff71ce"
    readonly property color cyan:      "#01cdfe"
    readonly property color lemon:     "#fff392"
    readonly property color violet:    "#b967ff"
    readonly property color mint:      "#05ffa1"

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
        color: "#00000000"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "omarchy-quickapps"

        // Sky gradient
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0;  color: "#2a0944" }
                GradientStop { position: 0.45; color: "#a91079" }
                GradientStop { position: 0.65; color: "#ff5470" }
                GradientStop { position: 1.0;  color: "#feae51" }
            }
            opacity: 0.95
        }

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

        // Sun (semicircle behind everything) with horizontal bands
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 40
            width: 560; height: 560
            clip: true
            Rectangle {
                anchors.centerIn: parent
                width: 540; height: 540; radius: 270
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.lemon }
                    GradientStop { position: 0.55; color: root.hotPink }
                    GradientStop { position: 1.0; color: root.violet }
                }
            }
            // Bands across lower half of sun
            Repeater {
                model: 9
                delegate: Rectangle {
                    required property int index
                    width: 540
                    height: 6
                    color: "#2a0944"
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 320 + index * 22
                    opacity: 0.85
                }
            }
        }

        // Floor grid (perspective)
        Canvas {
            anchors.fill: parent
            antialiasing: true
            onPaint: {
                const ctx = getContext("2d"); ctx.reset();
                ctx.strokeStyle = "#ff00ff"; ctx.lineWidth = 1.2;
                const horizon = height * 0.62;
                for (let i = -16; i <= 16; ++i) {
                    const x = width/2 + (i * width/12);
                    ctx.beginPath(); ctx.moveTo(x, height); ctx.lineTo(width/2, horizon); ctx.stroke();
                }
                for (let r = 0; r < 12; ++r) {
                    const t = Math.pow(r / 12, 2.6);
                    const y = horizon + t * (height - horizon);
                    ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke();
                }
            }
        }

        // Top retro title
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top; anchors.topMargin: 60
            spacing: 4
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "ＡＥＳＴＨＥＴＩＣＳ"
                color: "#ffffff"
                font.family: "serif"; font.pixelSize: 42; font.letterSpacing: 12; font.italic: true; font.weight: Font.Bold
                style: Text.Outline; styleColor: root.hotPink
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "～ select your program ～"
                color: "#ffffff"
                font.family: "serif"; font.pixelSize: 14; font.italic: true; font.letterSpacing: 4
            }
        }

        // Stage
        Item {
            id: stage
            anchors.centerIn: parent
            width: 880; height: 880

            // Centre name (one source of truth, big)
            Column {
                anchors.centerIn: parent
                spacing: 6
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.selectedApp ? root.selectedApp.name : "—"
                    color: "#ffffff"
                    style: Text.Outline; styleColor: root.hotPink
                    font.family: "serif"; font.pixelSize: 30; font.italic: true; font.letterSpacing: 6; font.weight: Font.Bold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.selectedApp ? root.selectedApp.exec : ""
                    color: root.cyan
                    font.family: "monospace"; font.pixelSize: 11; font.letterSpacing: 2
                }
            }

            // Floating selector halo — a single ring that travels to the focused tile
            // (drawn before the tiles so they sit on top of the halo)
            Item {
                id: selector
                width: 132; height: 132
                property real angleRad: root.angleDegFor(root.selectedIndex) * Math.PI / 180
                x: stage.width/2  - width/2  + Math.cos(angleRad) * 290
                y: stage.height/2 - height/2 + Math.sin(angleRad) * 290
                Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                visible: root.apps.length > 0

                // Outer neon ring
                Rectangle {
                    anchors.centerIn: parent
                    width: 128; height: 128; radius: 14
                    color: "transparent"
                    border.color: root.cyan; border.width: 3
                }
                // Inner neon ring offset slightly for glow effect
                Rectangle {
                    anchors.centerIn: parent
                    width: 122; height: 122; radius: 12
                    color: "transparent"
                    border.color: root.hotPink; border.width: 1.5
                    opacity: 0.85
                }
                // Pulse
                Rectangle {
                    anchors.centerIn: parent
                    width: 140; height: 140; radius: 16
                    color: "transparent"
                    border.color: root.lemon; border.width: 1
                    opacity: 0.7
                    SequentialAnimation on width {
                        loops: Animation.Infinite
                        NumberAnimation { from: 132; to: 160; duration: 1100; easing.type: Easing.OutQuad }
                        NumberAnimation { from: 160; to: 132; duration: 1100; easing.type: Easing.InQuad }
                    }
                    SequentialAnimation on height {
                        loops: Animation.Infinite
                        NumberAnimation { from: 132; to: 160; duration: 1100; easing.type: Easing.OutQuad }
                        NumberAnimation { from: 160; to: 132; duration: 1100; easing.type: Easing.InQuad }
                    }
                }
                // Tick marks on the corners
                Repeater {
                    model: 4
                    delegate: Item {
                        required property int index
                        width: 10; height: 10
                        x: index % 2 ? selector.width - width - 2 : 2
                        y: index < 2 ? 2 : selector.height - height - 2
                        Rectangle { width: 10; height: 2; color: root.lemon; y: index < 2 ? 0 : 8 }
                        Rectangle { width: 2; height: 10; color: root.lemon; x: index % 2 ? 8 : 0 }
                    }
                }
            }

            // Tiles: clean pastel cards, no jitter
            Repeater {
                model: root.apps
                delegate: Tile {
                    required property var modelData
                    required property int index
                    appName: modelData.name || ""
                    iconName: modelData.icon || ""
                    focused: index === root.selectedIndex
                    property real angleRad: root.angleDegFor(index) * Math.PI / 180
                    x: stage.width/2  - width/2  + Math.cos(angleRad) * 290
                    y: stage.height/2 - height/2 + Math.sin(angleRad) * 290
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
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40
            text: "◄ ►  cycle    ▲  launch    ESC  exit"
            color: "#ffffff"
            font.family: "monospace"; font.pixelSize: 12; font.letterSpacing: 3
            style: Text.Outline; styleColor: root.hotPink
        }
    }

    component Tile: Item {
        property string appName: ""
        property string iconName: ""
        property bool focused: false
        implicitWidth: 116; implicitHeight: 132

        // Card body — flat pastel, soft border. No per-tile chrome gradient
        // (that's what made the old version look chaotic).
        Rectangle {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            width: 100; height: 100
            radius: 8
            color: focused ? "#fff5fb" : Qt.rgba(1, 1, 1, 0.12)
            border.color: focused ? root.hotPink : Qt.rgba(1, 1, 1, 0.35)
            border.width: focused ? 0 : 1
            Behavior on color { ColorAnimation { duration: 180 } }
        }
        Image {
            id: iconImg
            anchors.centerIn: card
            width: 52; height: 52
            source: iconName ? Quickshell.iconPath(iconName, true) : ""
            smooth: true; asynchronous: true; fillMode: Image.PreserveAspectFit
            visible: status === Image.Ready
        }
        Text {
            anchors.centerIn: card
            visible: !iconImg.visible
            text: appName ? appName.charAt(0) : "?"
            color: focused ? root.violet : "#ffffff"
            font.family: "serif"; font.pixelSize: 38; font.italic: true; font.weight: Font.Bold
        }
        Text {
            anchors.horizontalCenter: card.horizontalCenter
            anchors.top: card.bottom; anchors.topMargin: 8
            text: appName
            color: "#ffffff"
            style: Text.Outline; styleColor: focused ? root.hotPink : "#2a0944"
            font.family: "serif"; font.pixelSize: 11; font.italic: true; font.letterSpacing: 2; font.weight: Font.Bold
        }
        scale: focused ? 1.12 : 1.0
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }
}
