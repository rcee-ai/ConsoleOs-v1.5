import QtQuick

// Small vector icons, drawn so we don't depend on any icon font.
Canvas {
    id: c
    property string kind: "gear"
    property color color: "white"
    property int level: 100
    property bool charging: false
    readonly property real lw: Math.max(2, width * 0.075)

    onColorChanged: requestPaint()
    onKindChanged: requestPaint()
    onWidthChanged: requestPaint()
    onLevelChanged: requestPaint()
    onChargingChanged: requestPaint()

    onPaint: {
        var g = getContext("2d")
        g.reset()
        var cx = width / 2, cy = height / 2, r = Math.min(width, height) / 2 * 0.86
        g.strokeStyle = color; g.fillStyle = color
        g.lineWidth = lw; g.lineCap = "round"; g.lineJoin = "round"
        var i, a
        if (kind === "gear") {
            g.beginPath(); g.arc(cx, cy, r * 0.58, 0, 2 * Math.PI); g.stroke()
            g.beginPath(); g.arc(cx, cy, r * 0.22, 0, 2 * Math.PI); g.stroke()
            g.lineWidth = lw * 2.1
            for (i = 0; i < 8; i++) {
                a = i * Math.PI / 4
                g.beginPath()
                g.moveTo(cx + Math.cos(a) * r * 0.78, cy + Math.sin(a) * r * 0.78)
                g.lineTo(cx + Math.cos(a) * r * 0.97, cy + Math.sin(a) * r * 0.97)
                g.stroke()
            }
        } else if (kind === "power") {
            g.beginPath(); g.arc(cx, cy + r * 0.04, r * 0.7, -Math.PI / 2 + 0.62, -Math.PI / 2 + 2 * Math.PI - 0.62); g.stroke()
            g.beginPath(); g.moveTo(cx, cy - r * 0.9); g.lineTo(cx, cy - r * 0.1); g.stroke()
        } else if (kind === "wifi") {
            var by = cy + r * 0.62
            g.beginPath(); g.arc(cx, by, lw * 0.9, 0, 2 * Math.PI); g.fill()
            for (i = 1; i <= 3; i++) {
                g.beginPath(); g.arc(cx, by, r * 0.38 * i, -3 * Math.PI / 4, -Math.PI / 4); g.stroke()
            }
        } else if (kind === "bt") {
            g.beginPath()
            g.moveTo(cx - r * 0.42, cy - r * 0.36); g.lineTo(cx + r * 0.4, cy + r * 0.36)
            g.lineTo(cx, cy + r * 0.78); g.lineTo(cx, cy - r * 0.78)
            g.lineTo(cx + r * 0.4, cy - r * 0.36); g.lineTo(cx - r * 0.42, cy + r * 0.36)
            g.stroke()
        } else if (kind === "volume") {
            g.beginPath()
            g.moveTo(cx - r * 0.85, cy - r * 0.28); g.lineTo(cx - r * 0.45, cy - r * 0.28)
            g.lineTo(cx - r * 0.02, cy - r * 0.68); g.lineTo(cx - r * 0.02, cy + r * 0.68)
            g.lineTo(cx - r * 0.45, cy + r * 0.28); g.lineTo(cx - r * 0.85, cy + r * 0.28)
            g.closePath(); g.fill()
            g.beginPath(); g.arc(cx - r * 0.02, cy, r * 0.42, -Math.PI / 4, Math.PI / 4); g.stroke()
            g.beginPath(); g.arc(cx - r * 0.02, cy, r * 0.78, -Math.PI / 4, Math.PI / 4); g.stroke()
        } else if (kind === "info") {
            g.beginPath(); g.arc(cx, cy, r * 0.9, 0, 2 * Math.PI); g.stroke()
            g.beginPath(); g.arc(cx, cy - r * 0.42, lw * 0.8, 0, 2 * Math.PI); g.fill()
            g.beginPath(); g.moveTo(cx, cy - r * 0.08); g.lineTo(cx, cy + r * 0.5); g.stroke()
        } else if (kind === "disk") {
            g.beginPath(); g.ellipse(cx - r * 0.75, cy - r * 0.85, r * 1.5, r * 0.6); g.stroke()
            g.beginPath(); g.moveTo(cx - r * 0.75, cy - r * 0.55); g.lineTo(cx - r * 0.75, cy + r * 0.55)
            g.moveTo(cx + r * 0.75, cy - r * 0.55); g.lineTo(cx + r * 0.75, cy + r * 0.55); g.stroke()
            g.beginPath(); g.arc(cx, cy + r * 0.3, r * 0.75, 0.15 * Math.PI, 0.85 * Math.PI); g.stroke()
        } else if (kind === "plus") {
            g.beginPath(); g.moveTo(cx, cy - r * 0.7); g.lineTo(cx, cy + r * 0.7)
            g.moveTo(cx - r * 0.7, cy); g.lineTo(cx + r * 0.7, cy); g.stroke()
        } else if (kind === "display") {
            g.strokeRect(cx - r * 0.82, cy - r * 0.58, r * 1.64, r * 1.08)
            g.beginPath(); g.moveTo(cx, cy + r * 0.5); g.lineTo(cx, cy + r * 0.82)
            g.moveTo(cx - r * 0.38, cy + r * 0.82); g.lineTo(cx + r * 0.38, cy + r * 0.82); g.stroke()
        } else if (kind === "image") {
            g.strokeRect(cx - r * 0.82, cy - r * 0.62, r * 1.64, r * 1.24)
            g.beginPath(); g.arc(cx - r * 0.35, cy - r * 0.25, r * 0.13, 0, 2 * Math.PI); g.fill()
            g.beginPath(); g.moveTo(cx - r * 0.68, cy + r * 0.42)
            g.lineTo(cx - r * 0.12, cy - r * 0.12); g.lineTo(cx + r * 0.18, cy + r * 0.18)
            g.lineTo(cx + r * 0.42, cy - r * 0.08); g.lineTo(cx + r * 0.68, cy + r * 0.42); g.stroke()
        } else if (kind === "battery") {
            var bw = r * 1.48, bh = r * 1.16, bx = cx - r * 0.82, by = cy - r * 0.58
            g.strokeRect(bx, by, bw, bh)
            g.fillRect(cx + r * 0.72, cy - r * 0.24, r * 0.18, r * 0.48)
            g.fillRect(bx + r * 0.12, by + r * 0.12, (bw - r * 0.24) * Math.max(0, Math.min(100, level)) / 100, bh - r * 0.24)
            if (charging) {
                g.strokeStyle = "#10121c"; g.lineWidth = lw * 0.9
                g.beginPath(); g.moveTo(cx + r * 0.08, cy - r * 0.34); g.lineTo(cx - r * 0.12, cy + r * 0.02)
                g.lineTo(cx + r * 0.08, cy + r * 0.02); g.lineTo(cx - r * 0.08, cy + r * 0.34); g.stroke()
            }
        } else if (kind === "lock") {
            g.fillRect(cx - r * 0.6, cy - r * 0.05, r * 1.2, r * 0.95)
            g.beginPath(); g.arc(cx, cy - r * 0.05, r * 0.38, Math.PI, 2 * Math.PI); g.stroke()
        }
    }
}
