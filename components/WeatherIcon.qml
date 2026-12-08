import QtQuick

// Drawn weather symbol. Unlike a font glyph this follows the actual WMO code:
// sun, moon, cloud, fog, drizzle, rain, snow, freezing rain, showers and
// thunder each get their own shape, with a very light animation for motion
// that makes sense (rays, drifting cloud, falling drops/snow, a rare flash).
Item {
  id: root

  property var pal
  property string kind: "cloudy"
  property bool isDay: true
  property real phase: 0
  property bool animated: true

  implicitWidth: 30
  implicitHeight: 30
  width: 30
  height: 30

  Timer {
    interval: 140
    repeat: true
    running: root.visible && root.animated
    onTriggered: root.phase = (root.phase + 0.012) % 1
  }

  function rgba(color, alpha) {
    return Qt.rgba(color.r, color.g, color.b, alpha)
  }

  function cloudColor() {
    return rgba(root.pal.textBright, root.isDay ? 0.78 : 0.68)
  }

  function backCloudColor() {
    return rgba(root.pal.secondary, 0.55)
  }

  function drawSun(ctx, cx, cy, radius) {
    var pulse = 0.5 + 0.5 * Math.sin(root.phase * Math.PI * 2)
    ctx.strokeStyle = root.pal.yellow
    ctx.lineWidth = 1.2
    ctx.lineCap = "round"
    for (var i = 0; i < 8; i++) {
      var angle = i * Math.PI / 4
      var inner = radius + 1.7
      var outer = inner + 2.2 + pulse * 0.9
      ctx.beginPath()
      ctx.moveTo(cx + Math.cos(angle) * inner, cy + Math.sin(angle) * inner)
      ctx.lineTo(cx + Math.cos(angle) * outer, cy + Math.sin(angle) * outer)
      ctx.stroke()
    }
    ctx.fillStyle = root.pal.yellow
    ctx.beginPath()
    ctx.arc(cx, cy, radius, 0, Math.PI * 2)
    ctx.fill()
  }

  function drawMoon(ctx, cx, cy, radius) {
    // Crescent drawn as a path (no carve) so it stays clean on translucent surfaces.
    ctx.fillStyle = root.pal.textBright
    ctx.beginPath()
    ctx.arc(cx, cy, radius, -Math.PI * 0.5, Math.PI * 0.5, false)
    ctx.quadraticCurveTo(cx - radius * 0.15, cy, cx, cy - radius)
    ctx.closePath()
    ctx.fill()
  }

  function drawStars(ctx) {
    var twinkle = 0.55 + 0.45 * Math.abs(Math.sin(root.phase * Math.PI * 2))
    ctx.fillStyle = rgba(root.pal.textBright, 0.75 + twinkle * 0.25)
    ctx.fillRect(23, 5, 1.6, 1.6)
    ctx.fillRect(26, 12, 1.2, 1.2)
    ctx.fillRect(20, 17, 1.2, 1.2)
  }

  function drawCloud(ctx, cx, cy, width, color) {
    var r1 = width * 0.18
    var r2 = width * 0.24
    var r3 = width * 0.17
    ctx.fillStyle = color
    ctx.beginPath()
    ctx.arc(cx - width * 0.22, cy, r1, 0, Math.PI * 2)
    ctx.arc(cx - width * 0.02, cy - width * 0.13, r2, 0, Math.PI * 2)
    ctx.arc(cx + width * 0.23, cy, r3, 0, Math.PI * 2)
    ctx.rect(cx - width * 0.22, cy, width * 0.45, width * 0.17)
    ctx.fill()
  }

  function drawDrops(ctx, cx, baseY, count, color, longDrop) {
    ctx.strokeStyle = color
    ctx.lineWidth = 1.4
    ctx.lineCap = "round"
    for (var i = 0; i < count; i++) {
      var x = cx + (i - (count - 1) / 2) * 5.2
      var p = (root.phase * 3.2 + i * 0.31) % 1
      var y = baseY + p * 6.5
      ctx.beginPath()
      ctx.moveTo(x, y)
      ctx.lineTo(x - (longDrop ? 1.2 : 0.7), y + (longDrop ? 2.7 : 1.8))
      ctx.stroke()
    }
  }

  function drawSnow(ctx, cx, baseY, count) {
    ctx.strokeStyle = root.pal.textBright
    ctx.lineWidth = 1
    ctx.lineCap = "round"
    for (var i = 0; i < count; i++) {
      var x = cx + (i - (count - 1) / 2) * 6
      var p = (root.phase * 2.4 + i * 0.37) % 1
      var y = baseY + p * 6
      ctx.beginPath()
      ctx.moveTo(x - 1.4, y)
      ctx.lineTo(x + 1.4, y)
      ctx.moveTo(x, y - 1.4)
      ctx.lineTo(x, y + 1.4)
      ctx.stroke()
    }
  }

  function drawFog(ctx) {
    ctx.strokeStyle = rgba(root.pal.secondary, 0.65)
    ctx.lineWidth = 1.2
    ctx.lineCap = "round"
    var drift = Math.sin(root.phase * Math.PI * 2) * 1.0
    for (var i = 0; i < 3; i++) {
      var y = 19 + i * 3.6
      var inset = 6 + (i % 2) * 2 + drift
      ctx.beginPath()
      ctx.moveTo(inset, y)
      ctx.lineTo(30 - inset, y)
      ctx.stroke()
    }
  }

  function drawBolt(ctx) {
    var flash = root.phase > 0.47 && root.phase < 0.51
    ctx.fillStyle = flash ? root.pal.textBright : root.pal.yellow
    ctx.beginPath()
    ctx.moveTo(16, 15)
    ctx.lineTo(12.4, 21)
    ctx.lineTo(15, 21)
    ctx.lineTo(13.6, 26)
    ctx.lineTo(18.2, 19.5)
    ctx.lineTo(15.5, 19.5)
    ctx.closePath()
    ctx.fill()
  }

  Canvas {
    id: canvas
    anchors.fill: parent

    onPaint: {
      var ctx = getContext("2d")
      ctx.clearRect(0, 0, width, height)
      if (!root.pal) return

      var kind = root.kind
      var cloud = root.cloudColor()

      if (kind === "clear") {
        if (root.isDay) {
          root.drawSun(ctx, 15, 14.5, 6.2)
        } else {
          root.drawMoon(ctx, 14.5, 14.5, 6.8)
          root.drawStars(ctx)
        }
      } else if (kind === "partly") {
        if (root.isDay) root.drawSun(ctx, 9.5, 9.5, 4.6)
        else { root.drawMoon(ctx, 9, 9, 4.8); root.drawStars(ctx) }
        root.drawCloud(ctx, 17.5, 19, 17, cloud)
      } else if (kind === "cloudy") {
        root.drawCloud(ctx, 11.5, 11.5, 13, root.backCloudColor())
        root.drawCloud(ctx, 17, 17, 18, cloud)
      } else if (kind === "fog") {
        root.drawCloud(ctx, 15, 11.5, 20, cloud)
        root.drawFog(ctx)
      } else if (kind === "drizzle") {
        root.drawCloud(ctx, 15, 11.5, 20, cloud)
        root.drawDrops(ctx, 15, 17.5, 2, root.pal.cyan, false)
      } else if (kind === "rain") {
        root.drawCloud(ctx, 15, 11, 21, cloud)
        root.drawDrops(ctx, 15, 17, 3, root.pal.cyan, true)
      } else if (kind === "freezing") {
        root.drawCloud(ctx, 15, 10.5, 20, cloud)
        root.drawDrops(ctx, 13.5, 16.5, 2, root.pal.cyan, false)
        root.drawSnow(ctx, 19, 21, 1)
      } else if (kind === "showers") {
        if (root.isDay) root.drawSun(ctx, 8.5, 8.5, 4.2)
        else { root.drawMoon(ctx, 8, 8, 4.4); root.drawStars(ctx) }
        root.drawCloud(ctx, 17.5, 15, 16, cloud)
        root.drawDrops(ctx, 17.5, 20, 2, root.pal.cyan, true)
      } else if (kind === "snow") {
        root.drawCloud(ctx, 15, 10.5, 20, cloud)
        root.drawSnow(ctx, 15, 18, 3)
      } else if (kind === "thunder") {
        root.drawCloud(ctx, 15, 10.5, 21, cloud)
        root.drawBolt(ctx)
      } else {
        root.drawCloud(ctx, 15, 15, 19, cloud)
      }
    }
  }

  onPalChanged: canvas.requestPaint()
  onKindChanged: canvas.requestPaint()
  onIsDayChanged: canvas.requestPaint()
  onPhaseChanged: canvas.requestPaint()
  Component.onCompleted: canvas.requestPaint()
}
