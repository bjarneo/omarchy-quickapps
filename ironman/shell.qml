import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

ShellRoot {
    id: root

    // ---------- Model ----------
    property var apps: []                 // [{ name, icon, exec, color }, ...]
    property int selectedIndex: 0

    readonly property var selectedApp: apps.length ? apps[selectedIndex] : null

    readonly property color accent: selectedApp
        ? Qt.color(selectedApp.color)
        : Qt.color("#b8d4ff")

    function rotate(delta) {
        if (!apps.length) return;
        selectedIndex = (selectedIndex + delta + apps.length) % apps.length;
    }

    // Polar position helper: item 0 at 12 o'clock, clockwise.
    function angleDegFor(i) {
        if (!apps.length) return -90;
        return (360 * i) / apps.length - 90;
    }

    // ---------- Telemetry ----------
    property int cpuVal: -1
    property int memVal: -1
    property string clock: ""
    property string dateStr: ""
    readonly property string cpuPct: cpuVal < 0 ? "--" : String(cpuVal).padStart(2, "0")
    readonly property string memPct: memVal < 0 ? "--" : String(memVal).padStart(2, "0")

    // ---------- Config load ----------
    Process {
        id: loadProc
        running: true
        command: ["bash", "-c",
            "cat \"$HOME/.config/omarchy-quickapps/apps.json\" 2>/dev/null"
            + " || cat \"" + Quickshell.shellDir + "/apps.example.json\""]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const obj = JSON.parse(this.text);
                    root.apps = obj.apps || [];
                } catch (e) {
                    console.warn("apps.json parse failed:", e);
                }
            }
        }
    }

    // ---------- Telemetry tick (1 Hz) ----------
    Process {
        id: telProc
        running: false
        command: ["bash", "-c",
            "read _ a b c d _ < <(grep '^cpu ' /proc/stat); "
            + "sleep 0.2; "
            + "read _ e f g h _ < <(grep '^cpu ' /proc/stat); "
            + "du=$(( (e+f+g) - (a+b+c) )); dt=$(( (e+f+g+h) - (a+b+c+d) )); "
            + "cpu=$(( dt>0 ? du*100/dt : 0 )); "
            + "mem=$(awk '/MemTotal/{t=$2}/MemAvailable/{m=$2}END{printf \"%d\",(t-m)*100/t}' /proc/meminfo); "
            + "printf '%d|%d|%s|%s' \"$cpu\" \"$mem\" \"$(date +%H:%M:%S)\" \"$(date +%Y-%m-%d)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = this.text.split("|");
                if (p.length === 4) {
                    root.cpuVal = parseInt(p[0]) || 0;
                    root.memVal = parseInt(p[1]) || 0;
                    root.clock  = p[2];
                    root.dateStr = p[3];
                }
            }
        }
    }
    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { telProc.running = false; telProc.running = true; }
    }

    // ---------- Launch ----------
    // `setsid -f` double-forks into a new session so the child survives this
    // shell quitting. Quit only after the spawner has exited, otherwise the
    // child can be killed mid-fork.
    Process {
        id: launchProc
        running: false
        onExited: Qt.quit()
    }

    function launchSelected() {
        const a = selectedApp;
        if (!a) return;
        launchProc.command = ["sh", "-c",
            "setsid -f " + a.exec + " >/dev/null 2>&1"];
        launchProc.running = true;
    }

    // ---------- UI ----------
    PanelWindow {
        id: panel
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: 0
        color: "#d805080e"

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "omarchy-quickapps"

        // Backdrop click = dismiss.
        MouseArea { anchors.fill: parent; onClicked: Qt.quit() }

        // ---------- Keyboard ----------
        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Escape || e.key === Qt.Key_Q) {
                    Qt.quit(); e.accepted = true;
                } else if (e.key === Qt.Key_Left || e.key === Qt.Key_H
                        || e.key === Qt.Key_Up   || e.key === Qt.Key_K
                        || (e.key === Qt.Key_Tab && (e.modifiers & Qt.ShiftModifier))) {
                    root.rotate(-1); e.accepted = true;
                } else if (e.key === Qt.Key_Right || e.key === Qt.Key_L
                        || e.key === Qt.Key_Down  || e.key === Qt.Key_J
                        || e.key === Qt.Key_Tab) {
                    root.rotate(+1); e.accepted = true;
                } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                    root.launchSelected(); e.accepted = true;
                } else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) {
                    const i = e.key - Qt.Key_1;
                    if (i < root.apps.length) {
                        root.selectedIndex = i;
                        root.launchSelected();
                    }
                    e.accepted = true;
                }
            }
        }

        // ---------- Corner brackets (FUI frame) ----------
        CornerBracket { pinTop: true;    pinLeft: true  }
        CornerBracket { pinTop: true;    pinLeft: false }
        CornerBracket { pinTop: false;   pinLeft: true  }
        CornerBracket { pinTop: false;   pinLeft: false }

        // ---------- Top HUD bar ----------
        Item {
            id: topBar
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 28
            anchors.leftMargin: 60
            anchors.rightMargin: 60
            height: 28

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8; height: 8
                    color: root.accent
                    Behavior on color { ColorAnimation { duration: 220 } }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "OMARCHY"
                    color: "white"
                    font.family: "monospace"
                    font.pixelSize: 12
                    font.letterSpacing: 4
                    font.weight: Font.Bold
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "//"
                    color: "#4a5560"
                    font.family: "monospace"
                    font.pixelSize: 12
                    font.letterSpacing: 1
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "QUICK APPS"
                    color: "#cfd8dc"
                    font.family: "monospace"
                    font.pixelSize: 12
                    font.letterSpacing: 4
                    font.weight: Font.Bold
                }
            }

            // Right side: animated index counter
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "SLOT"
                    color: "#4a5560"
                    font.family: "monospace"
                    font.pixelSize: 10
                    font.letterSpacing: 2.5
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.apps.length
                          ? String(root.selectedIndex + 1).padStart(2, "0")
                          : "--"
                    color: root.accent
                    Behavior on color { ColorAnimation { duration: 220 } }
                    font.family: "monospace"
                    font.pixelSize: 14
                    font.letterSpacing: 2
                    font.weight: Font.Bold
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "//"
                    color: "#4a5560"
                    font.family: "monospace"
                    font.pixelSize: 12
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.apps.length ? String(root.apps.length).padStart(2, "0") : "--"
                    color: "#cfd8dc"
                    font.family: "monospace"
                    font.pixelSize: 14
                    font.letterSpacing: 2
                    font.weight: Font.Bold
                }
            }
        }

        // ---------- Stage (centred wheel) ----------
        Item {
            id: stage
            anchors.centerIn: parent
            width: 820
            height: 820

            // Decorative HUD ring
            HudRing {
                anchors.fill: parent
                cogRadius: 240
                // Accent snaps (no Behavior): animating it would call
                // scan.requestPaint() on every interpolated frame.
                accent: root.accent
                focusAngleDeg: root.angleDegFor(root.selectedIndex)
            }

            // ----- Centre cluster -----
            // Anchored: tagline / name / divider / exec / status, stacked
            // around the stage's centre point.

            // Pre-name tagline.
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -56
                text: root.selectedApp ? "// TARGET ACQUIRED" : "// NO APPS LOADED"
                color: "#5a6670"
                font.family: "monospace"
                font.pixelSize: 10
                font.letterSpacing: 3.5
                font.weight: Font.Bold
            }

            // Selected app name (large, accent).
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -24
                text: root.selectedApp ? root.selectedApp.name : "STANDBY"
                color: root.accent
                Behavior on color { ColorAnimation { duration: 220 } }
                font.family: "monospace"
                font.pixelSize: 24
                font.letterSpacing: 7
                font.weight: Font.Bold
            }

            // Accent divider line.
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 4
                width: 80; height: 1
                color: root.accent
                opacity: 0.7
                Behavior on color { ColorAnimation { duration: 220 } }
            }

            // Exec line.
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 24
                text: root.selectedApp ? "$ " + root.selectedApp.exec : ""
                color: "#8a99a4"
                font.family: "monospace"
                font.pixelSize: 11
                font.letterSpacing: 1.8
            }

            // Status line.
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 54
                text: root.selectedApp ? "READY // PRESS ENTER" : ""
                color: "#4a5560"
                font.family: "monospace"
                font.pixelSize: 10
                font.letterSpacing: 3
                font.weight: Font.Bold
            }

            // ----- Cogs orbiting the centre -----
            Repeater {
                model: root.apps
                delegate: Cog {
                    required property var modelData
                    required property int index

                    appName: modelData.name || ""
                    iconName: modelData.icon || ""
                    accent: modelData.color || "#b8d4ff"
                    focused: index === root.selectedIndex
                    slot: index

                    property real angleDeg: root.angleDegFor(index)
                    property real angleRad: angleDeg * Math.PI / 180
                    x: stage.width / 2  - width / 2  + Math.cos(angleRad) * 240
                    y: stage.height / 2 - height / 2 + Math.sin(angleRad) * 240

                    Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedIndex = parent.index
                        onClicked: {
                            root.selectedIndex = parent.index;
                            root.launchSelected();
                        }
                    }
                }
            }
        }

        // ---------- Bottom HUD: telemetry (left) + hints (centre) + clock (right) ----------
        Item {
            id: bottomBar
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottomMargin: 28
            anchors.leftMargin: 60
            anchors.rightMargin: 60
            height: 56

            // Left: CPU / MEM with mini bars
            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Row {
                    spacing: 10
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "CPU"
                        color: "#4a5560"
                        font.family: "monospace"; font.pixelSize: 10; font.letterSpacing: 2.5; font.weight: Font.Bold
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 100; height: 3
                        color: Qt.rgba(0.6, 0.72, 0.83, 0.15)
                        Rectangle {
                            width: parent.width * (Math.min(root.cpuVal, 100) / 100)
                            height: parent.height
                            color: root.cpuVal > 80 ? "#fb7185" : "#06ffa5"
                            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.cpuPct + "%"
                        color: "#cfd8dc"
                        font.family: "monospace"; font.pixelSize: 10; font.letterSpacing: 1
                    }
                }
                Row {
                    spacing: 10
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "MEM"
                        color: "#4a5560"
                        font.family: "monospace"; font.pixelSize: 10; font.letterSpacing: 2.5; font.weight: Font.Bold
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 100; height: 3
                        color: Qt.rgba(0.6, 0.72, 0.83, 0.15)
                        Rectangle {
                            width: parent.width * (Math.min(root.memVal, 100) / 100)
                            height: parent.height
                            color: root.memVal > 80 ? "#fb7185" : "#8be9fd"
                            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.memPct + "%"
                        color: "#cfd8dc"
                        font.family: "monospace"; font.pixelSize: 10; font.letterSpacing: 1
                    }
                }
            }

            // Centre: key-cap hint pills
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                spacing: 18

                KeyHint { keyText: "← →"; label: "CYCLE" }
                KeyHint { keyText: "↵";       label: "LAUNCH" }
                KeyHint { keyText: "1-9";          label: "JUMP" }
                KeyHint { keyText: "ESC";          label: "EXIT" }
            }

            // Right: clock + date
            Column {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Text {
                    anchors.right: parent.right
                    text: root.clock
                    color: "#ffffff"
                    font.family: "monospace"
                    font.pixelSize: 16
                    font.letterSpacing: 3
                    font.weight: Font.Bold
                }
                Text {
                    anchors.right: parent.right
                    text: root.dateStr
                    color: "#7a8a96"
                    font.family: "monospace"
                    font.pixelSize: 10
                    font.letterSpacing: 2
                }
            }
        }
    }

    component CornerBracket: Item {
        property bool pinTop: true
        property bool pinLeft: true
        readonly property color stroke: Qt.rgba(0.6, 0.72, 0.83, 0.55)

        anchors.top:    pinTop  ? parent.top   : undefined
        anchors.bottom: pinTop  ? undefined    : parent.bottom
        anchors.left:   pinLeft ? parent.left  : undefined
        anchors.right:  pinLeft ? undefined    : parent.right
        anchors.margins: 22
        width: 24; height: 24

        // Horizontal arm: spans full width, hugs top or bottom.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top:    pinTop ? parent.top    : undefined
            anchors.bottom: pinTop ? undefined     : parent.bottom
            height: 1.5
            color: stroke
        }
        // Vertical arm: spans full height, hugs left or right.
        Rectangle {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left:  pinLeft ? parent.left  : undefined
            anchors.right: pinLeft ? undefined    : parent.right
            width: 1.5
            color: stroke
        }
    }

    // ---------- Inline KeyHint component ----------
    // A bordered pill displaying a key glyph + its function label.
    component KeyHint: Row {
        property string keyText: ""
        property string label: ""
        spacing: 8

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: keyGlyph.implicitWidth + 14
            implicitHeight: 20
            color: Qt.rgba(0.05, 0.08, 0.12, 0.6)
            border.color: Qt.rgba(0.6, 0.72, 0.83, 0.35)
            border.width: 1
            radius: 2

            Text {
                id: keyGlyph
                anchors.centerIn: parent
                text: keyText
                color: "#cfd8dc"
                font.family: "monospace"
                font.pixelSize: 10
                font.letterSpacing: 1
                font.weight: Font.Bold
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: label
            color: "#5a6670"
            font.family: "monospace"
            font.pixelSize: 9
            font.letterSpacing: 2.5
            font.weight: Font.Bold
        }
    }
}
