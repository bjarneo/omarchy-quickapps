import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// MEDIEVAL theme: parchment, blackletter, red wax seal, illuminated capitals.
ShellRoot {
    id: root

    property var apps: []
    property int selectedIndex: 0
    readonly property var selectedApp: apps.length ? apps[selectedIndex] : null

    readonly property color parchment: "#f4ecd2"
    readonly property color ink: "#2a1f10"
    readonly property color wax: "#9b1b1b"
    readonly property color gilt: "#a07823"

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
        color: "#fa1a1207"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "omarchy-quickapps"

        // Parchment panel
        Rectangle {
            anchors.centerIn: parent
            width: parent.width - 100
            height: parent.height - 100
            color: root.parchment
            // Speckle parchment texture
            Canvas {
                anchors.fill: parent
                antialiasing: true
                onPaint: {
                    const ctx = getContext("2d"); ctx.reset();
                    for (let i = 0; i < 1200; ++i) {
                        ctx.fillStyle = "rgba(42,31,16," + (Math.random() * 0.06) + ")";
                        const r = 0.5 + Math.random() * 1.5;
                        ctx.fillRect(Math.random() * width, Math.random() * height, r, r);
                    }
                    // Edge darkening (vignette)
                    const grad = ctx.createRadialGradient(width/2, height/2, Math.min(width, height) * 0.3, width/2, height/2, Math.max(width, height) * 0.7);
                    grad.addColorStop(0, "rgba(42,31,16,0)");
                    grad.addColorStop(1, "rgba(42,31,16,0.25)");
                    ctx.fillStyle = grad;
                    ctx.fillRect(0, 0, width, height);
                }
            }

            // Decorative double border
            Rectangle { anchors.fill: parent; anchors.margins: 18; color: "transparent"; border.color: root.gilt; border.width: 2 }
            Rectangle { anchors.fill: parent; anchors.margins: 24; color: "transparent"; border.color: root.ink; border.width: 1 }

            // Corner fleur-de-lis (stylized as nested diamonds)
            Repeater {
                model: 4
                delegate: Item {
                    required property int index
                    width: 30; height: 30
                    anchors.top: index < 2 ? parent.top : undefined
                    anchors.bottom: index < 2 ? undefined : parent.bottom
                    anchors.left: index % 2 === 0 ? parent.left : undefined
                    anchors.right: index % 2 === 0 ? undefined : parent.right
                    anchors.margins: 32
                    Rectangle { anchors.centerIn: parent; width: 18; height: 18; color: root.gilt; rotation: 45 }
                    Rectangle { anchors.centerIn: parent; width: 8; height: 8; color: root.wax; rotation: 45 }
                }
            }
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

        // Title scroll
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top; anchors.topMargin: 110
            spacing: 4
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "𝕮𝖔𝖉𝖊𝖝 𝖔𝖋 𝕬𝖕𝖕𝖑𝖎𝖈𝖆𝖙𝖎𝖔𝖓𝖘"
                color: root.ink
                font.family: "serif"; font.pixelSize: 38; font.weight: Font.Bold
            }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 280; height: 1; color: root.gilt }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "wherein the noble user selecteth a programme"
                color: root.ink
                opacity: 0.65
                font.family: "serif"; font.pixelSize: 13; font.italic: true; font.letterSpacing: 1
            }
        }

        Item {
            id: stage
            anchors.centerIn: parent
            width: 780; height: 780

            // Illuminated dropcap of selected name (huge)
            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -10
                text: root.selectedApp ? root.selectedApp.name.charAt(0).toUpperCase() : "—"
                color: root.wax
                style: Text.Outline; styleColor: root.gilt
                font.family: "serif"; font.pixelSize: 140; font.weight: Font.Bold
            }
            // Subtitle below dropcap
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 70
                text: root.selectedApp ? root.selectedApp.name : "—"
                color: root.ink
                font.family: "serif"; font.pixelSize: 22; font.letterSpacing: 6; font.weight: Font.Bold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 102
                text: root.selectedApp ? "by incantation:  " + root.selectedApp.exec : ""
                color: root.ink
                opacity: 0.6
                font.family: "serif"; font.pixelSize: 12; font.italic: true; font.letterSpacing: 1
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
                    x: stage.width/2  - width/2  + Math.cos(angleRad) * 290
                    y: stage.height/2 - height/2 + Math.sin(angleRad) * 290
                    Behavior on x { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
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
            anchors.bottom: parent.bottom; anchors.bottomMargin: 90
            text: "❦  press enter to invoke  ❦"
            color: root.ink
            opacity: 0.55
            font.family: "serif"; font.pixelSize: 14; font.italic: true; font.letterSpacing: 4
        }
    }

    component Tile: Item {
        property string appName: ""
        property string iconName: ""
        property bool focused: false
        implicitWidth: 92; implicitHeight: 122

        // Wax seal (round, only on focus)
        Rectangle {
            id: seal
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: 88; height: 88; radius: 44
            color: focused ? root.wax : "#2a1f10"
            border.color: focused ? "#5a0a0a" : root.gilt
            border.width: focused ? 3 : 1.5

            // Inner highlight ring
            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 12; height: parent.height - 12; radius: (parent.width - 12) / 2
                color: "transparent"
                border.color: focused ? Qt.rgba(1, 0.85, 0.85, 0.4) : root.gilt
                border.width: 1
            }
        }
        Image {
            id: iconImg
            anchors.centerIn: seal
            width: 44; height: 44
            source: iconName ? Quickshell.iconPath(iconName, true) : ""
            smooth: true; asynchronous: true; fillMode: Image.PreserveAspectFit
            visible: status === Image.Ready
            opacity: 0.9
        }
        Text {
            anchors.centerIn: seal
            visible: !iconImg.visible
            text: appName ? appName.charAt(0) : "?"
            color: focused ? "#f4d8a4" : root.gilt
            style: Text.Raised; styleColor: "#3a0808"
            font.family: "serif"; font.pixelSize: 36; font.weight: Font.Bold
        }
        Text {
            anchors.horizontalCenter: seal.horizontalCenter
            anchors.top: seal.bottom; anchors.topMargin: 6
            text: (appName || "").toLowerCase()
            color: focused ? root.wax : root.ink
            font.family: "serif"; font.pixelSize: 11; font.italic: true; font.letterSpacing: 2; font.weight: Font.Bold
        }
        scale: focused ? 1.14 : 1.0
        Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
    }
}
