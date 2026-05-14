import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// TERMINAL theme: green-phosphor TUI with ASCII chrome, vertical list, scanlines.
ShellRoot {
    id: root

    property var apps: []
    property int selectedIndex: 0
    readonly property var selectedApp: apps.length ? apps[selectedIndex] : null
    readonly property color phosphor: "#33ff66"

    property bool cursorOn: true
    Timer { interval: 500; running: true; repeat: true; onTriggered: root.cursorOn = !root.cursorOn }

    function rotate(d) { if (apps.length) selectedIndex = (selectedIndex + d + apps.length) % apps.length; }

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

    function padRight(s, n) { s = s || ""; while (s.length < n) s += " "; return s.slice(0, n); }
    function padLeft(s, n) { s = String(s); while (s.length < n) s = " " + s; return s; }

    PanelWindow {
        anchors { top: true; bottom: true; left: true; right: true }
        color: "#f0000300"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "omarchy-quickapps"

        MouseArea { anchors.fill: parent; onClicked: Qt.quit() }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Escape || e.key === Qt.Key_Q) { Qt.quit(); e.accepted = true; }
                else if (e.key === Qt.Key_Up || e.key === Qt.Key_K
                       || (e.key === Qt.Key_Tab && (e.modifiers & Qt.ShiftModifier))) { root.rotate(-1); e.accepted = true; }
                else if (e.key === Qt.Key_Down || e.key === Qt.Key_J
                       || e.key === Qt.Key_Tab) { root.rotate(+1); e.accepted = true; }
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { root.launchSelected(); e.accepted = true; }
                else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) {
                    const i = e.key - Qt.Key_1;
                    if (i < root.apps.length) { root.selectedIndex = i; root.launchSelected(); }
                    e.accepted = true;
                }
            }
        }

        // CRT scanlines overlay
        Repeater {
            model: 200
            delegate: Rectangle {
                required property int index
                width: parent.width; height: 1
                y: index * 4
                color: Qt.rgba(0.2, 1, 0.4, 0.04)
            }
        }
        // Vignette glow
        Rectangle {
            anchors.fill: parent; color: "transparent"
            border.color: Qt.rgba(0.2, 1, 0.4, 0.25); border.width: 2
            anchors.margins: 24
        }

        // Centered TUI panel
        Column {
            anchors.centerIn: parent
            spacing: 2

            // Header
            Text { text: "+" + Array(64).join("=") + "+"; color: root.phosphor; font.family: "monospace"; font.pixelSize: 14 }
            Text { text: "|  OMARCHY :: QUICK-APPS                                       |"; color: root.phosphor; font.family: "monospace"; font.pixelSize: 14; font.weight: Font.Bold }
            Text { text: "|  ttys001  $(whoami)  " + Qt.formatDateTime(new Date(), "yyyy-MM-dd hh:mm") + "                       |"; color: Qt.rgba(0.2, 1, 0.4, 0.5); font.family: "monospace"; font.pixelSize: 14 }
            Text { text: "+" + Array(64).join("-") + "+"; color: root.phosphor; font.family: "monospace"; font.pixelSize: 14 }

            // App rows
            Repeater {
                model: root.apps
                delegate: Item {
                    required property var modelData
                    required property int index
                    width: 540; height: 22
                    readonly property bool focused: index === root.selectedIndex

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            const cursor = focused ? (root.cursorOn ? ">" : " ") : " ";
                            const num = "[" + (index + 1) + "]";
                            const name = root.padRight(modelData.name || "", 14);
                            const dots = ".".repeat(28 - Math.min(28, (modelData.exec || "").length));
                            const exec = modelData.exec || "";
                            return "| " + cursor + " " + num + " " + name + " " + dots + " " + exec + " |";
                        }
                        color: focused ? "#caffd6" : root.phosphor
                        font.family: "monospace"; font.pixelSize: 14
                        font.weight: focused ? Font.Bold : Font.Normal
                    }

                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedIndex = parent.index
                        onClicked: { root.selectedIndex = parent.index; root.launchSelected(); }
                    }
                }
            }

            Text { text: "+" + Array(64).join("-") + "+"; color: root.phosphor; font.family: "monospace"; font.pixelSize: 14 }

            // Footer
            Text {
                text: "|  j/k cycle   enter exec   1-9 jump   esc quit                 |"
                color: Qt.rgba(0.2, 1, 0.4, 0.6); font.family: "monospace"; font.pixelSize: 14
            }
            Text { text: "+" + Array(64).join("=") + "+"; color: root.phosphor; font.family: "monospace"; font.pixelSize: 14 }

            // Prompt line
            Item { width: 1; height: 8 }
            Text {
                text: "user@omarchy:~$ " + (root.selectedApp ? root.selectedApp.exec : "") + (root.cursorOn ? "_" : " ")
                color: root.phosphor
                font.family: "monospace"; font.pixelSize: 14
                font.weight: Font.Bold
            }
        }
    }
}
