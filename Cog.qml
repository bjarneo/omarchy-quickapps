import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell

// A single hexagonal app tile on the wheel.
//
// Composition (back to front):
//   1. Halo  - blurred stroke-only hex, only visible when focused. Provides
//              the accent-coloured glow without softening the icon.
//   2. Frame - crisp hex outline + translucent fill. Always visible.
//   3. Icon  - centred app icon, falls back to a single-letter glyph if the
//              icon theme can't resolve the name.
//   4. Notch - four short corner-edge ticks shown when focused.
//   5. Label - app name beneath, dim when idle, bright when focused.
Item {
    id: cog

    property string appName: ""
    property string iconName: ""
    property string accent: "#b8d4ff"
    property bool focused: false
    property int hexSize: 108

    // Slot in the wheel (0..N-1) — used to stagger the entrance animation.
    property int slot: 0

    // Hex height + caption gap + caption height.
    implicitWidth: hexSize
    implicitHeight: hexSize + 26

    // ----- Hex path helper -----
    // Drawn flat-top inside an `hexSize`-square bounding box.
    // Vertices: ( 0.25w, 0 ), ( 0.75w, 0 ), ( w, 0.5h ), ( 0.75w, h ),
    //           ( 0.25w, h ), ( 0, 0.5h ).
    component HexPath: ShapePath {
        startX: cog.hexSize * 0.25; startY: 0
        PathLine { x: cog.hexSize * 0.75; y: 0 }
        PathLine { x: cog.hexSize;        y: cog.hexSize * 0.5 }
        PathLine { x: cog.hexSize * 0.75; y: cog.hexSize }
        PathLine { x: cog.hexSize * 0.25; y: cog.hexSize }
        PathLine { x: 0;                  y: cog.hexSize * 0.5 }
        PathLine { x: cog.hexSize * 0.25; y: 0 }
    }

    // ---------- 1. Halo (focus glow) ----------
    Shape {
        id: halo
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: cog.hexSize
        height: cog.hexSize
        antialiasing: true
        opacity: cog.focused ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }

        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 48
            blur: 1.0
            brightness: 0.15
        }

        HexPath {
            strokeColor: cog.accent
            strokeWidth: 4
            fillColor: "transparent"
            joinStyle: ShapePath.MiterJoin
        }
    }

    // ---------- 2. Frame ----------
    Shape {
        id: frame
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: cog.hexSize
        height: cog.hexSize
        antialiasing: true

        HexPath {
            strokeColor: cog.focused ? cog.accent : Qt.rgba(0.6, 0.72, 0.83, 0.45)
            strokeWidth: cog.focused ? 1.8 : 1.0
            fillColor: cog.focused
                ? Qt.rgba(1, 1, 1, 0.04)
                : Qt.rgba(0.05, 0.08, 0.12, 0.5)
            joinStyle: ShapePath.MiterJoin
            capStyle: ShapePath.FlatCap
        }
    }

    // ---------- 3. Icon (or letter fallback) ----------
    Image {
        id: icon
        anchors.centerIn: frame
        width: cog.hexSize * 0.46
        height: width
        smooth: true
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        // `true` = check-then-return-empty-if-missing, silencing image loader warnings
        // when the icon theme doesn't ship the requested name. The Text below handles fallback.
        source: cog.iconName ? Quickshell.iconPath(cog.iconName, true) : ""
        visible: status === Image.Ready
    }

    Text {
        anchors.centerIn: frame
        visible: !icon.visible
        text: cog.appName ? cog.appName.charAt(0).toUpperCase() : "?"
        color: cog.focused ? cog.accent : "#cfd8dc"
        font.family: "monospace"
        font.pixelSize: cog.hexSize * 0.42
        font.weight: Font.Bold
    }

    // ---------- 4. Side notches (4 ticks at the hex's left+right side vertices) ----------
    // Visible only on focus; reinforces the "selected" feel.
    Repeater {
        model: cog.focused ? 4 : 0
        delegate: Rectangle {
            required property int index
            width: index < 2 ? 8 : 1.5
            height: index < 2 ? 1.5 : 8
            color: cog.accent
            // index 0: left tick going outward at the left vertex
            // index 1: right tick going outward at the right vertex
            // index 2: top tick at top edge centre
            // index 3: bottom tick at bottom edge centre
            x: frame.x + (
                index === 0 ? -10
              : index === 1 ? cog.hexSize + 2
              : cog.hexSize * 0.5 - width / 2)
            y: frame.y + (
                index === 0 || index === 1 ? cog.hexSize * 0.5 - height / 2
              : index === 2 ? -10
              : cog.hexSize + 2)
        }
    }

    // ---------- 5. Caption ----------
    Text {
        id: label
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: frame.bottom
        anchors.topMargin: 8
        text: cog.appName
        color: cog.focused ? "#ffffff" : "#7a8a96"
        font.family: "monospace"
        font.pixelSize: 10
        font.letterSpacing: 2.6
        font.weight: Font.Bold
    }

    // ---------- Behaviour ----------
    scale: focused ? 1.14 : 1.0
    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    // Staggered entrance: each cog fades in offset by its slot index.
    opacity: 0
    NumberAnimation {
        id: entrance
        target: cog
        property: "opacity"
        from: 0; to: 1
        duration: 260
        easing.type: Easing.OutCubic
    }
    Timer {
        interval: cog.slot * 45
        repeat: false
        running: true
        onTriggered: entrance.start()
    }
}
