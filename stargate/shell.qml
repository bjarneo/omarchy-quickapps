import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// STARGATE theme: a faithful gate.
//   - 39-segment stone ring with etched glyphs (canon glyph count).
//   - 9 red chevron locks at canon angles around the outer ring; the chevron
//     pointing at the selected app glows.
//   - Inner event horizon: radial gradient + animated ripple, "kawhoosh" pulse
//     when the selection changes.
//   - Top: 7-chevron lock indicator showing how many cogs are aligned.
ShellRoot {
    id: root

    property var apps: []
    property int selectedIndex: 0
    readonly property var selectedApp: apps.length ? apps[selectedIndex] : null

    readonly property color stoneDark:   "#1d1812"
    readonly property color stoneMid:    "#3a3128"
    readonly property color stoneLight:  "#6f5f48"
    readonly property color glyphInk:    "#1a1410"
    readonly property color chevronOff:  "#5a3a2a"
    readonly property color chevronOn:   "#ff5a2a"
    readonly property color horizon:     "#9bcdff"
    readonly property color horizonDeep: "#0b2447"

    // Canon-ish set of "glyphs" (using boxed unicode shapes that look engraved).
    readonly property var glyphs: ["✦","☉","☿","♀","♁","♂","♃","♄","♅","♆","⚳","☄","✶","✷","✸","✹","✺","❂","❄","❉","❋","✱","✲","✳","✴","✵","✿","❀","❁","✤","✥","✪","☼","☽","☾","✦","✧","✩","✫"]

    // Kawhoosh trigger: bumped whenever selection changes.
    property real splashPhase: 0
    onSelectedIndexChanged: splashAnim.restart()
    NumberAnimation {
        id: splashAnim
        target: root; property: "splashPhase"
        from: 0; to: 1; duration: 700; easing.type: Easing.OutCubic
    }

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
        color: "#f4070a0e"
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

        // -------- 7-chevron lock status (top) --------
        Row {
            anchors.top: parent.top; anchors.topMargin: 40
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 16
            Repeater {
                model: 7
                delegate: Item {
                    required property int index
                    width: 28; height: 18
                    readonly property bool lit: index <= ((root.selectedIndex + 1) % 7)
                    Shape {
                        anchors.fill: parent
                        antialiasing: true
                        ShapePath {
                            strokeColor: parent.lit ? root.chevronOn : root.chevronOff
                            strokeWidth: 1.5
                            fillColor: parent.lit ? Qt.rgba(1, 0.35, 0.16, 0.5) : Qt.rgba(0.35, 0.23, 0.16, 0.3)
                            startX: 0; startY: 0
                            PathLine { x: 28; y: 0 }
                            PathLine { x: 14; y: 18 }
                            PathLine { x: 0;  y: 0 }
                        }
                    }
                }
            }
        }
        Text {
            anchors.top: parent.top; anchors.topMargin: 66
            anchors.horizontalCenter: parent.horizontalCenter
            text: "CHEVRONS LOCKED  ·  " + (root.apps.length ? String(root.selectedIndex + 1).padStart(2, "0") : "--")
                  + " / " + (root.apps.length ? String(root.apps.length).padStart(2, "0") : "--")
            color: root.stoneLight
            font.family: "serif"; font.pixelSize: 10; font.letterSpacing: 5; font.weight: Font.Bold
        }

        // -------- Stage --------
        Item {
            id: stage
            anchors.centerIn: parent
            width: 820; height: 820

            readonly property real outerR: 380
            readonly property real innerR: 300
            readonly property real glyphR: 340
            readonly property real chevronR: 388

            // Ring backplate (dark)
            Rectangle {
                anchors.centerIn: parent
                width: stage.outerR * 2 + 6; height: stage.outerR * 2 + 6; radius: stage.outerR + 3
                color: "#0a0905"
            }

            // 39-segment stone ring
            Canvas {
                id: ringSegments
                anchors.fill: parent
                antialiasing: true
                onPaint: {
                    const ctx = getContext("2d"); ctx.reset();
                    ctx.translate(width/2, height/2);
                    // Stone band fill
                    ctx.beginPath();
                    ctx.arc(0, 0, stage.outerR, 0, Math.PI * 2);
                    ctx.arc(0, 0, stage.innerR, 0, Math.PI * 2, true);
                    ctx.fillStyle = "#3a3128"; ctx.fill();
                    // Segment dividers
                    const N = 39;
                    ctx.strokeStyle = "rgba(20,16,12,0.85)";
                    ctx.lineWidth = 1.4;
                    for (let i = 0; i < N; ++i) {
                        const a = (i / N) * Math.PI * 2 - Math.PI / 2;
                        ctx.beginPath();
                        ctx.moveTo(Math.cos(a) * stage.innerR, Math.sin(a) * stage.innerR);
                        ctx.lineTo(Math.cos(a) * stage.outerR, Math.sin(a) * stage.outerR);
                        ctx.stroke();
                    }
                    // Inner + outer rim highlights
                    ctx.strokeStyle = "#8a7556"; ctx.lineWidth = 1.2;
                    ctx.beginPath(); ctx.arc(0, 0, stage.innerR + 1, 0, Math.PI * 2); ctx.stroke();
                    ctx.beginPath(); ctx.arc(0, 0, stage.outerR - 1, 0, Math.PI * 2); ctx.stroke();
                    // Stone grain speckle
                    for (let s = 0; s < 800; ++s) {
                        const a = Math.random() * Math.PI * 2;
                        const r = stage.innerR + Math.random() * (stage.outerR - stage.innerR);
                        ctx.fillStyle = "rgba(20,16,12," + (Math.random() * 0.25) + ")";
                        ctx.fillRect(Math.cos(a) * r, Math.sin(a) * r, 1.6, 1.6);
                    }
                }
            }

            // Glyphs on each segment
            Repeater {
                model: 39
                delegate: Text {
                    required property int index
                    readonly property real a: (index / 39) * Math.PI * 2 - Math.PI / 2
                    text: root.glyphs[index % root.glyphs.length]
                    color: root.glyphInk
                    font.family: "serif"; font.pixelSize: 18; font.weight: Font.Bold
                    x: stage.width / 2 - width / 2 + Math.cos(a) * stage.glyphR
                    y: stage.height / 2 - height / 2 + Math.sin(a) * stage.glyphR
                    rotation: index / 39 * 360
                }
            }

            // 9 red chevron locks at canon angles (45-deg increments offset)
            // Canon Stargate has chevrons at roughly 0/40/80/120/160/200/240/280/320 around the top.
            // We approximate with 9 evenly-spaced chevrons, starting at -90 (top).
            Repeater {
                model: 9
                delegate: Item {
                    required property int index
                    readonly property real a: ((index / 9) * 360 - 90) * Math.PI / 180
                    readonly property bool selected: {
                        if (!root.apps.length) return false;
                        const chevAng = (index / 9) * 360;
                        const sel = ((root.selectedIndex / root.apps.length) * 360 + 360) % 360;
                        const diff = Math.min(Math.abs(chevAng - sel), 360 - Math.abs(chevAng - sel));
                        return diff < (180 / 9);
                    }
                    width: 36; height: 26
                    x: stage.width / 2 - width / 2 + Math.cos(a) * stage.chevronR
                    y: stage.height / 2 - height / 2 + Math.sin(a) * stage.chevronR
                    rotation: (index / 9) * 360
                    Shape {
                        anchors.fill: parent; antialiasing: true
                        ShapePath {
                            strokeColor: parent.selected ? "#ffb088" : "#2a1810"
                            strokeWidth: 1.8
                            fillColor: parent.selected ? root.chevronOn : "#1f120a"
                            startX: 0; startY: 0
                            PathLine { x: 36; y: 0 }
                            PathLine { x: 30; y: 18 }
                            PathLine { x: 18; y: 26 }
                            PathLine { x: 6;  y: 18 }
                            PathLine { x: 0;  y: 0 }
                        }
                    }
                    // Inner glow gem
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top; anchors.topMargin: 6
                        width: 16; height: 6; radius: 3
                        color: parent.selected ? "#fff1c0" : "#3a2a14"
                    }
                }
            }

            // -------- Event horizon --------
            Rectangle {
                id: pool
                anchors.centerIn: parent
                width: stage.innerR * 2 - 8; height: stage.innerR * 2 - 8
                radius: stage.innerR - 4
                color: root.horizonDeep
                clip: true

                // Radial gradient base
                Canvas {
                    anchors.fill: parent
                    antialiasing: true
                    onPaint: {
                        const ctx = getContext("2d"); ctx.reset();
                        const g = ctx.createRadialGradient(width/2, height/2, 30, width/2, height/2, width/2);
                        g.addColorStop(0, "#cde8ff");
                        g.addColorStop(0.4, "#3a7fc9");
                        g.addColorStop(1, "#0b2447");
                        ctx.fillStyle = g;
                        ctx.beginPath(); ctx.arc(width/2, height/2, width/2, 0, Math.PI * 2); ctx.fill();
                    }
                }

                // Slow rippling rings
                Canvas {
                    id: ripples
                    anchors.fill: parent
                    property real phase: 0
                    NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 6000; loops: Animation.Infinite }
                    onPhaseChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d"); ctx.reset();
                        ctx.translate(width/2, height/2);
                        for (let i = 0; i < 6; ++i) {
                            ctx.strokeStyle = "rgba(255,255,255," + (0.22 - i*0.03) + ")";
                            ctx.lineWidth = 1.2;
                            ctx.beginPath();
                            ctx.arc(0, 0, 40 + i*36 + Math.sin(phase + i * 0.8)*10, 0, Math.PI * 2);
                            ctx.stroke();
                        }
                    }
                }

                // Kawhoosh splash: bright disc that expands and fades on selection change
                Rectangle {
                    id: kawhoosh
                    anchors.centerIn: parent
                    readonly property real maxR: pool.width * 0.55
                    width: 60 + root.splashPhase * (maxR * 2 - 60)
                    height: width
                    radius: width / 2
                    color: Qt.rgba(0.85, 0.95, 1, 1)
                    opacity: (1 - root.splashPhase) * 0.6
                }
            }

            // -------- Centre identity --------
            Column {
                anchors.centerIn: parent
                spacing: 6
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "DESTINATION"
                    color: Qt.rgba(0.7, 0.85, 1, 0.7)
                    font.family: "serif"; font.pixelSize: 10; font.letterSpacing: 6; font.weight: Font.Bold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.selectedApp ? root.selectedApp.name : "—"
                    color: "#ffffff"
                    style: Text.Raised; styleColor: root.horizonDeep
                    font.family: "serif"; font.pixelSize: 32; font.letterSpacing: 8; font.weight: Font.Bold
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 120; height: 1; color: root.horizon
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.selectedApp ? root.selectedApp.exec : ""
                    color: Qt.rgba(0.7, 0.85, 1, 0.85)
                    font.family: "monospace"; font.pixelSize: 11; font.letterSpacing: 2
                }
                Item { width: 1; height: 4 }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "press enter to engage"
                    color: Qt.rgba(0.6, 0.78, 1, 0.55)
                    font.family: "serif"; font.pixelSize: 10; font.letterSpacing: 4; font.italic: true
                }
            }

            // App "destinations" - small glyph badges placed just inside the
            // ring, one per app, around the horizon pool.
            Repeater {
                model: root.apps
                delegate: Item {
                    required property var modelData
                    required property int index
                    readonly property bool focused: index === root.selectedIndex
                    readonly property real angleDeg: root.angleDegFor(index)
                    readonly property real angleRad: angleDeg * Math.PI / 180
                    width: 76; height: 76

                    x: stage.width/2  - width/2  + Math.cos(angleRad) * (stage.innerR - 50)
                    y: stage.height/2 - height/2 + Math.sin(angleRad) * (stage.innerR - 50)

                    Behavior on x { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }

                    // Hex-ish glyph badge
                    Rectangle {
                        anchors.centerIn: parent
                        width: 60; height: 60; radius: 30
                        color: focused ? Qt.rgba(1, 0.95, 0.8, 0.95) : Qt.rgba(0, 0, 0, 0.55)
                        border.color: focused ? "#fff1c0" : Qt.rgba(0.6, 0.78, 1, 0.45)
                        border.width: focused ? 2 : 1
                        Behavior on color { ColorAnimation { duration: 260 } }
                    }
                    Image {
                        id: iconImg
                        anchors.centerIn: parent
                        width: 38; height: 38
                        source: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""
                        smooth: true; asynchronous: true; fillMode: Image.PreserveAspectFit
                        visible: status === Image.Ready
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !iconImg.visible
                        text: root.glyphs[index % root.glyphs.length]
                        color: focused ? "#0b2447" : Qt.rgba(0.7, 0.85, 1, 0.85)
                        font.family: "serif"; font.pixelSize: 26; font.weight: Font.Bold
                    }
                    // Caption
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.bottom; anchors.topMargin: -6
                        text: modelData.name || ""
                        color: focused ? "#ffffff" : Qt.rgba(0.6, 0.78, 1, 0.55)
                        font.family: "serif"; font.pixelSize: 9; font.letterSpacing: 2; font.weight: Font.Bold
                    }

                    scale: focused ? 1.2 : 1.0
                    Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }

                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedIndex = parent.index
                        onClicked: { root.selectedIndex = parent.index; root.launchSelected(); }
                    }
                }
            }
        }
    }
}
