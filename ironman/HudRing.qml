import QtQuick

// Decorative HUD overlay behind the cog ring.
//
//   r0  -  inner hairline circle
//   r_cog - implicit ring the cogs sit on (not drawn directly)
//   r1  -  middle dashed ring (just outside cog edges)
//   r2  -  rotating tick band
//   r3  -  outer faint dashed ring
//
//   scan - bracketed focus indicator at the angle of the selected cog.
Item {
    id: ring

    property real cogRadius: 240
    property color accent: "#b8d4ff"
    property real focusAngleDeg: -90  // 12 o'clock by default

    // Repaint the focus arc when accent shifts to reflect the new colour.
    onAccentChanged: scan.requestPaint()

    // ---------- Static concentric rings ----------
    Canvas {
        id: rings
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.translate(width / 2, height / 2);

            const r0 = ring.cogRadius - 110;   // inner
            const r1 = ring.cogRadius + 78;    // just outside cog edge
            const r3 = ring.cogRadius + 148;   // outer faint

            // Inner hairline
            ctx.strokeStyle = Qt.rgba(0.6, 0.72, 0.83, 0.28);
            ctx.lineWidth = 1;
            ctx.setLineDash([]);
            ctx.beginPath();
            ctx.arc(0, 0, r0, 0, Math.PI * 2);
            ctx.stroke();

            // Middle dashed - fine pattern, hugs the cogs
            ctx.strokeStyle = Qt.rgba(0.6, 0.72, 0.83, 0.4);
            ctx.setLineDash([3, 7]);
            ctx.beginPath();
            ctx.arc(0, 0, r1, 0, Math.PI * 2);
            ctx.stroke();

            // Outer faint, longer dashes
            ctx.strokeStyle = Qt.rgba(0.6, 0.72, 0.83, 0.16);
            ctx.setLineDash([10, 10]);
            ctx.beginPath();
            ctx.arc(0, 0, r3, 0, Math.PI * 2);
            ctx.stroke();
        }
    }

    // ---------- Rotating tick band ----------
    Item {
        id: ticks
        anchors.fill: parent
        RotationAnimator on rotation {
            from: 0; to: 360
            duration: 90000
            loops: Animation.Infinite
            running: true
        }

        Canvas {
            anchors.fill: parent
            antialiasing: true
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.translate(width / 2, height / 2);
                ctx.strokeStyle = Qt.rgba(0.6, 0.72, 0.83, 0.5);
                ctx.lineWidth = 1;
                const r = ring.cogRadius + 112;
                // 72 ticks every 5 degrees; every 6th is longer.
                for (let i = 0; i < 72; ++i) {
                    const a = (i / 72) * Math.PI * 2;
                    const long = (i % 6 === 0);
                    const inner = long ? r - 9 : r - 3;
                    ctx.beginPath();
                    ctx.moveTo(Math.cos(a) * inner, Math.sin(a) * inner);
                    ctx.lineTo(Math.cos(a) * r,     Math.sin(a) * r);
                    ctx.stroke();
                }
            }
        }
    }

    // ---------- Focus scan: bracket above + below the selected cog ----------
    // Canvas zero-angle is 3 o'clock; cogs are placed with 0 at 12 o'clock.
    // Rotate the whole canvas by focusAngleDeg + 90 so 12 o'clock points at
    // the selected cog.
    Canvas {
        id: scan
        anchors.fill: parent
        antialiasing: true
        rotation: ring.focusAngleDeg + 90
        Behavior on rotation { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.translate(width / 2, height / 2);
            ctx.strokeStyle = ring.accent;
            ctx.lineWidth = 2;
            ctx.lineCap = "square";

            // Outer chevron arc (just inside the rotating tick band)
            const rOuter = ring.cogRadius + 100;
            ctx.beginPath();
            ctx.arc(0, 0, rOuter, -Math.PI / 2 - 0.20, -Math.PI / 2 + 0.20);
            ctx.stroke();

            // Inner cap arc (just outside the cog edge)
            const rInner = ring.cogRadius - 92;
            ctx.beginPath();
            ctx.arc(0, 0, rInner, -Math.PI / 2 - 0.12, -Math.PI / 2 + 0.12);
            ctx.stroke();

            // Vertical bracket tick connecting outer arc to outer tick band
            ctx.beginPath();
            ctx.moveTo(0, -rOuter);
            ctx.lineTo(0, -(rOuter + 12));
            ctx.stroke();
        }
    }
}
