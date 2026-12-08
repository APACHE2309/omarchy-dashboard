import QtQuick
import "../lib/Weather.js" as Weather
import "../lib/DateMath.js" as DateMath

// The right-hand weather station. Every value comes from the cached Open-Meteo
// snapshot written by backend/collect.py; missing values render as "--" or
// "N/A" rather than a guess.
Item {
  id: root

  property var pal
  property string mono: "monospace"
  property var weather: ({})
  property var config
  property double nowMs: Date.now()
  property bool refreshing: false
  property string refreshError: ""

  signal hover(string text)
  signal clearHover(string text)
  signal refreshRequested()
  signal locationClicked()

  readonly property var current: (weather && weather.current) ? weather.current : ({})
  readonly property var today: (weather && weather.today) ? weather.today : ({})
  readonly property var wind: (weather && weather.wind) ? weather.wind : ({})
  readonly property var pressure: (weather && weather.pressure) ? weather.pressure : ({})
  readonly property var uv: (weather && weather.uv) ? weather.uv : null
  readonly property var sun: (weather && weather.sun) ? weather.sun : ({})
  readonly property var moon: (weather && weather.moon) ? weather.moon : ({})
  readonly property bool hasData: !!(weather && weather.current && weather.current.temp !== undefined && weather.current.temp !== null)
  readonly property bool offline: !!(weather && weather.ok === false)
  readonly property bool cached: !offline && !!(weather && weather.stale)
  readonly property bool isDay: current.is_day === undefined || current.is_day === null ? true : !!current.is_day

  readonly property string conditionIcon: Weather.iconFor(current.code, isDay)
  readonly property string conditionKind: Weather.kindFor(current.code)
  readonly property string tempText: Weather.tempText(current.temp, "C")
  readonly property string feelsText: Weather.bareTemp(current.feels)
  readonly property string highText: Weather.bareTemp(today.high)
  readonly property string lowText: Weather.bareTemp(today.low)
  readonly property string description: current.description || "Weather unavailable"
  readonly property string locationLabel: weather && weather.location
    ? (weather.location.label || weather.location.name || "--")
    : (config ? (config.locationRegion ? config.locationName + ", " + config.locationRegion : config.locationName) : "--")
  readonly property string updatedText: weather && weather.updated_at ? String(weather.updated_at) : "--"
  readonly property string errorText: {
    if (refreshError) return refreshError
    if (weather && weather.error) return String(weather.error)
    return ""
  }

  readonly property string pressureText: {
    var value = pressure.value
    if (value === null || value === undefined || !isFinite(Number(value))) return "N/A"
    return Math.round(Number(value)) + " hPa"
  }
  readonly property string windText: {
    var speed = wind.speed
    if (speed === null || speed === undefined || !isFinite(Number(speed))) return "N/A"
    var text = Math.round(Number(speed)) + " km/h"
    if (wind.dir && config && config.get("weather.show_wind_direction", true)) text += " " + wind.dir
    return text
  }
  readonly property string gustText: wind.gust === null || wind.gust === undefined || !isFinite(Number(wind.gust))
    ? "N/A" : Math.round(Number(wind.gust)) + " km/h"
  readonly property string visibilityText: Weather.km(weather ? weather.visibility_km : null)
  readonly property string humidityText: Weather.percent(current.humidity)
  readonly property string rainText: Weather.percent(weather ? weather.precip_prob : null)
  readonly property string uvText: uv && uv.value !== undefined
    ? Number(uv.value).toFixed(1) + " " + (uv.category || "")
    : "N/A"
  readonly property real uvFraction: uv && uv.fraction !== undefined ? Number(uv.fraction) : 0
  readonly property color uvTint: Weather.uvColor(uv ? uv.value : null, pal)
  readonly property string pressureArrow: Weather.trendArrow(pressure.trend)
  readonly property color trendColor: pressure.trend === "Rising" ? pal.green
    : (pressure.trend === "Falling" ? pal.orange : pal.secondary)

  readonly property real sunFractionValue: DateMath.sunFraction(
    nowMs, Number(sun.sunrise_epoch), Number(sun.sunset_epoch)).fraction
  readonly property string sunState: DateMath.sunFraction(
    nowMs, Number(sun.sunrise_epoch), Number(sun.sunset_epoch)).state

  readonly property string moonName: moon.name || "Unknown"
  readonly property string moonRise: moon.rise || "--:--"
  readonly property string moonSet: moon.set || "--:--"
  readonly property string moonIllum: moon.illumination === undefined || moon.illumination === null
    ? "--" : moon.illumination + "%"

  function pressureHint() {
    var delta = pressure.delta
    var change = (delta === null || delta === undefined || !isFinite(Number(delta)))
      ? "change unavailable" : (Number(delta) >= 0 ? "+" : "") + Number(delta).toFixed(1) + " hPa in 3h"
    return "Mean sea-level pressure · " + change + " · " + (pressure.trend || "no trend")
  }

  // ---------------------------------------------------------------- header --
  Item {
    id: header
    width: parent.width
    height: 14

    Text {
      id: headerLabel
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: "WEATHER MONITOR"
      color: root.pal.text
      opacity: 0.72
      font.family: root.mono
      font.pixelSize: 7
      font.letterSpacing: 1.1
    }

    Rectangle {
      id: statusDot
      width: 4; height: 4
      radius: 2
      anchors.left: headerLabel.right
      anchors.leftMargin: 6
      anchors.verticalCenter: parent.verticalCenter
      color: root.offline ? root.pal.red : (root.cached ? root.pal.orange : root.pal.green)
    }

    Text {
      id: statusText
      anchors.left: statusDot.right
      anchors.leftMargin: 3
      anchors.verticalCenter: parent.verticalCenter
      text: root.offline ? "OFFLINE" : (root.cached ? "CACHED" : "LIVE")
      color: root.offline ? root.pal.red : (root.cached ? root.pal.orange : root.pal.green)
      font.family: root.mono
      font.pixelSize: 6
      font.letterSpacing: 0.7
      opacity: 0.9
    }

    Item {
      id: refreshButton
      width: 18; height: 14
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter

      Text {
        id: refreshIcon
        anchors.centerIn: parent
        text: "↻"
        color: refreshArea.containsMouse ? root.pal.accent : root.pal.secondary
        font.family: root.mono
        font.pixelSize: 12

        RotationAnimator on rotation {
          from: 0; to: 360
          duration: 900
          loops: Animation.Infinite
          running: root.refreshing
        }
      }

      MouseArea {
        id: refreshArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.refreshRequested()
        onEntered: root.hover(root.refreshing ? "Refreshing weather…" : "Refresh weather now")
        onExited: root.clearHover("")
      }

      Connections {
        target: root
        function onRefreshingChanged() {
          if (!root.refreshing) refreshIcon.rotation = 0
        }
      }
    }
  }

  // ------------------------------------------------------------ main block --
  Item {
    id: main
    y: 16
    width: parent.width
    height: 60

    WeatherIcon {
      id: condition
      x: 0
      y: 6
      width: 34
      height: 34
      pal: root.pal
      kind: root.conditionKind
      isDay: root.isDay
    }

    Text {
      id: bigTemp
      anchors.left: condition.right
      anchors.leftMargin: 6
      y: 0
      text: root.tempText
      color: root.pal.textBright
      font.family: root.mono
      font.pixelSize: root.tempText.length >= 5 ? 27 : 31
      font.weight: Font.Medium
      font.letterSpacing: -1.2
    }

    Column {
      anchors.right: parent.right
      anchors.rightMargin: 0
      y: 7
      spacing: 2

      Repeater {
        model: [
          { label: "H", value: root.highText, color: root.pal.orange },
          { label: "L", value: root.lowText, color: root.pal.cyan },
          { label: "FEELS", value: root.feelsText, color: root.pal.textBright }
        ]

        Item {
          width: 58
          height: 11
          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.label
            color: root.pal.text
            opacity: 0.82
            font.family: root.mono
            font.pixelSize: 6
            font.letterSpacing: 0.5
          }
          Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.value
            color: modelData.color
            opacity: modelData.label === "FEELS" ? 0.92 : 1.0
            font.family: root.mono
            font.pixelSize: 10
            font.weight: Font.Medium
          }
        }
      }
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.NoButton
      onEntered: root.hover(root.hasData
        ? root.description + " · " + root.tempText + " · high " + root.highText + " · low " + root.lowText
        : "Weather data is not available yet")
      onExited: root.clearHover("")
    }
  }

  // ----------------------------------------------- description + location --
  Item {
    id: descriptionBlock
    y: 80
    width: parent.width
    height: 22

    Text {
      width: parent.width
      text: root.description
      color: root.hasData ? root.pal.text : root.pal.secondary
      elide: Text.ElideRight
      font.family: root.mono
      font.pixelSize: 10
    }

    Text {
      id: locationText
      anchors.top: parent.top
      anchors.topMargin: 12
      width: parent.width
      text: root.locationLabel
      color: locationArea.containsMouse ? root.pal.accent : root.pal.secondary
      elide: Text.ElideRight
      font.family: root.mono
      font.pixelSize: 9
      opacity: locationArea.containsMouse ? 1.0 : 0.9
    }

    MouseArea {
      id: locationArea
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: locationText.top
      anchors.topMargin: -2
      height: 13
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.locationClicked()
      onEntered: root.hover("Click to change the weather location")
      onExited: root.clearHover("")
    }
  }

  Rectangle {
    y: 106
    width: parent.width
    height: 1
    color: root.pal.border
    opacity: 0.6
  }

  // ----------------------------------------------------------- metrics --
  Metric {
    x: 0; y: 108
    width: (parent.width - 4) / 2
    pal: root.pal; mono: root.mono
    label: "HUMIDITY"
    value: root.humidityText
    hint: "Relative humidity at 2 m"
    onHover: function(text) { root.hover(text) }
    onClearHover: function(text) { root.clearHover(text) }
  }
  Metric {
    x: (parent.width - 4) / 2 + 4; y: 108
    width: (parent.width - 4) / 2
    pal: root.pal; mono: root.mono
    label: "VISIBILITY"
    value: root.visibilityText
    hint: "Horizontal visibility at the current hour, converted from metres to kilometres"
    onHover: function(text) { root.hover(text) }
    onClearHover: function(text) { root.clearHover(text) }
  }
  Metric {
    x: 0; y: 129
    width: (parent.width - 4) / 2
    pal: root.pal; mono: root.mono
    label: "PRESSURE"
    value: root.pressureText + (root.pressureArrow ? " " + root.pressureArrow : "")
    valueColor: root.trendColor
    hint: root.pressureHint()
    onHover: function(text) { root.hover(text) }
    onClearHover: function(text) { root.clearHover(text) }
  }
  Metric {
    x: (parent.width - 4) / 2 + 4; y: 129
    width: (parent.width - 4) / 2
    pal: root.pal; mono: root.mono
    label: "WIND"
    value: root.windText
    hint: "10 m wind · " + (root.wind.dir_deg !== undefined && root.wind.dir_deg !== null ? root.wind.dir_deg + "° " : "") + (root.wind.dir || "direction unavailable")
    onHover: function(text) { root.hover(text) }
    onClearHover: function(text) { root.clearHover(text) }
  }
  Metric {
    x: 0; y: 150
    width: (parent.width - 4) / 2
    pal: root.pal; mono: root.mono
    label: "GUSTS"
    value: root.gustText
    hint: "Peak 10 m wind gust at the current hour"
    onHover: function(text) { root.hover(text) }
    onClearHover: function(text) { root.clearHover(text) }
  }
  Metric {
    x: (parent.width - 4) / 2 + 4; y: 150
    width: (parent.width - 4) / 2
    pal: root.pal; mono: root.mono
    label: "RAIN"
    value: root.rainText
    hint: "Chance of precipitation at the current hour"
    onHover: function(text) { root.hover(text) }
    onClearHover: function(text) { root.clearHover(text) }
  }

  // -------------------------------------------------------------- UV row --
  Item {
    id: uvRow
    y: 175
    width: parent.width
    height: 22

    Text {
      anchors.left: parent.left
      anchors.top: parent.top
      text: "UV INDEX"
      color: root.pal.secondary
      font.family: root.mono
      font.pixelSize: 6
      font.letterSpacing: 0.6
    }
    Text {
      anchors.right: parent.right
      anchors.top: parent.top
      text: root.uvText
      color: root.uvTint
      font.family: root.mono
      font.pixelSize: 10
    }
    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 2
      height: 3
      radius: 1.5
      color: root.pal.panelAlt
      Rectangle {
        width: parent.width * Math.max(0.0, Math.min(1.0, root.uvFraction))
        height: parent.height
        radius: parent.radius
        color: root.uvTint
      }
    }
    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.NoButton
      onEntered: root.hover(root.uv ? "UV index " + Number(root.uv.value).toFixed(1) + " · " + root.uv.category + " (WHO scale)" : "UV index unavailable")
      onExited: root.clearHover("")
    }
  }

  // ------------------------------------------------------------ sun block --
  Item {
    id: sunBlock
    y: 201
    width: parent.width
    height: 44

    Canvas {
      id: sunArc
      width: parent.width
      height: 26
      property real fraction: root.sunFractionValue
      property string state: root.sunState
      property color lineColor: root.pal.border
      property color dayColor: root.pal.cyan
      property color sunColor: root.pal.yellow
      onFractionChanged: requestPaint()
      onStateChanged: requestPaint()
      onLineColorChanged: requestPaint()
      onDayColorChanged: requestPaint()
      onSunColorChanged: requestPaint()

      onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        var w = width, h = height
        var cx = w / 2
        var cy = 20
        var rx = Math.max(10, w / 2 - 18)
        var ry = 15

        ctx.lineWidth = 1
        ctx.strokeStyle = lineColor
        ctx.beginPath()
        ctx.ellipse(cx - rx, cy - ry, rx * 2, ry * 2, 0, Math.PI, 2 * Math.PI)
        ctx.stroke()

        var f = isFinite(fraction) ? Math.max(0, Math.min(1, fraction)) : 0
        if (state === "day" || fraction >= 0) {
          ctx.strokeStyle = dayColor
          ctx.beginPath()
          var steps = Math.max(2, Math.round(f * 48))
          for (var i = 0; i <= steps; i++) {
            var t = (i / steps) * f
            var angle = Math.PI + t * Math.PI
            var x = cx + rx * Math.cos(angle)
            var y = cy + ry * Math.sin(angle)
            if (i === 0) ctx.moveTo(x, y)
            else ctx.lineTo(x, y)
          }
          ctx.stroke()
        }

        var dotT = state === "before" ? 0 : (state === "after" ? 1 : f)
        var dotAngle = Math.PI + dotT * Math.PI
        var dx = cx + rx * Math.cos(dotAngle)
        var dy = cy + ry * Math.sin(dotAngle)
        ctx.fillStyle = state === "day" ? sunColor : lineColor
        ctx.beginPath()
        ctx.arc(dx, dy, 2.6, 0, Math.PI * 2)
        ctx.fill()
      }
    }

    Text {
      anchors.left: parent.left
      anchors.bottom: parent.bottom
      text: "SUNRISE " + (root.sun.sunrise || "--:--")
      color: root.pal.text
      opacity: 0.72
      font.family: root.mono
      font.pixelSize: 7
    }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      text: root.sun.day_length ? "DAY " + root.sun.day_length : "DAY --"
      color: root.pal.text
      font.family: root.mono
      font.pixelSize: 7
    }
    Text {
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      text: "SUNSET " + (root.sun.sunset || "--:--")
      color: root.pal.text
      opacity: 0.72
      font.family: root.mono
      font.pixelSize: 7
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.NoButton
      onEntered: root.hover("Sunrise " + (root.sun.sunrise || "--:--") + " · sunset " + (root.sun.sunset || "--:--")
        + " · daylight " + (root.sun.day_length || "--"))
      onExited: root.clearHover("")
    }
  }

  // ----------------------------------------------------------- moon block --
  Item {
    id: moonBlock
    y: 249
    width: parent.width
    height: 46

    Canvas {
      id: moonDisc
      x: 0
      y: 3
      width: 32
      height: 32
      property real phase: root.moon.fraction === undefined || root.moon.fraction === null ? 0 : Number(root.moon.fraction)
      property color litColor: root.pal.textBright
      property color darkColor: root.pal.panelAlt
      property color edgeColor: root.pal.border
      onPhaseChanged: requestPaint()
      onLitColorChanged: requestPaint()
      onDarkColorChanged: requestPaint()
      onEdgeColorChanged: requestPaint()

      onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        var cx = width / 2, cy = height / 2
        var r = Math.min(width, height) / 2 - 2

        ctx.fillStyle = darkColor
        ctx.beginPath()
        ctx.arc(cx, cy, r, 0, Math.PI * 2)
        ctx.fill()

        var p = ((phase % 1) + 1) % 1
        var k = Math.cos(2 * Math.PI * p)
        var waxing = p < 0.5
        var lit = 0.5 * (1 - k)
        if (lit > 0.01) {
          ctx.fillStyle = litColor
          ctx.beginPath()
          var first = true
          for (var y = -r; y <= r; y += 0.8) {
            var half = Math.sqrt(Math.max(0, r * r - y * y))
            var x1 = waxing ? k * half : -half
            var x2 = waxing ? half : -k * half
            if (x1 > x2) { var swap = x1; x1 = x2; x2 = swap }
            ctx.rect(cx + x1, cy + y, Math.max(0, x2 - x1), 1.2)
          }
          ctx.fill()
        }

        ctx.strokeStyle = edgeColor
        ctx.lineWidth = 1
        ctx.beginPath()
        ctx.arc(cx, cy, r, 0, Math.PI * 2)
        ctx.stroke()
      }
    }

    Item {
      x: 38
      width: parent.width - 38
      height: parent.height

      Text {
        id: phaseName
        width: parent.width
        text: root.moonName
        color: root.hasData ? root.pal.text : root.pal.secondary
        elide: Text.ElideRight
        font.family: root.mono
        font.pixelSize: 10
      }
      Text {
        width: parent.width
        anchors.top: phaseName.bottom
        anchors.topMargin: 2
        text: root.moonIllum + " illuminated"
        color: root.pal.secondary
        font.family: root.mono
        font.pixelSize: 7
      }
      Text {
        width: parent.width
        anchors.top: phaseName.bottom
        anchors.topMargin: 12
        text: "RISE " + root.moonRise + "   SET " + root.moonSet
        color: root.pal.secondary
        font.family: root.mono
        font.pixelSize: 7
      }
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.NoButton
      onEntered: root.hover(root.moonName + " · " + root.moonIllum + " illuminated · moonrise " + root.moonRise + " · moonset " + root.moonSet)
      onExited: root.clearHover("")
    }
  }

  // -------------------------------------------------------------- footer --
  Rectangle {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: 1
    color: root.pal.border
    opacity: 0.4
  }

  Text {
    id: footerText
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 2
    width: parent.width - 52
    text: root.offline && !root.hasData ? "Weather unavailable · retrying" : "Updated " + root.updatedText
    color: root.offline ? root.pal.red : (root.cached ? root.pal.orange : root.pal.secondary)
    elide: Text.ElideRight
    font.family: root.mono
    font.pixelSize: 7

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.NoButton
      onEntered: root.hover(root.errorText ? "Last error: " + root.errorText : "Last successful weather update")
      onExited: root.clearHover("")
    }
  }

  Text {
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 2
    text: "OPEN-METEO"
    color: root.pal.secondary
    opacity: 0.75
    font.family: root.mono
    font.pixelSize: 6
    font.letterSpacing: 0.4
  }
}
