import QtQuick
import Quickshell
import Quickshell.Io

// Root visual of the dashboard: two themed panels, a tooltip layer, the
// context menu and the settings/location overlays. All data comes from the
// live properties handed in by shell.qml.
Item {
  id: root

  property var config
  property var theme
  property var timeState
  property var systemState

  readonly property var pal: theme.activePalette
  readonly property string mono: theme.monoFamily || "monospace"
  // Resolved from this file so paths work when loaded as an Omarchy plugin.
  readonly property string pluginDir: Qt.resolvedUrl("..").toString().replace("file://", "")

  property double nowMs: Date.now()
  property var weather: ({})
  property bool cacheChecked: false
  property bool refreshing: false
  property string refreshError: ""
  property string refreshStderr: ""
  property string hoverText: ""

  property bool menuOpen: false
  property real menuX: 0
  property real menuY: 0
  property bool settingsOpen: false
  property bool locationOpen: false
  property bool hidden: false

  readonly property bool wantsKeyboard: settingsOpen || locationOpen
  readonly property bool overlayOpen: menuOpen || settingsOpen || locationOpen
  readonly property var locationResults: locationPanel.results
  readonly property int locationResultCount: locationResults ? locationResults.length : 0
  readonly property string locationStatus: locationPanel.status
  readonly property bool locationSearching: locationPanel.searching

  signal moveRequested(real dx, real dy)
  signal moveFinished()
  property bool dragging: false

  function tint(color, a) {
    var c = Qt.color(color)
    return Qt.rgba(c.r, c.g, c.b, a)
  }

  readonly property var menuItems: [
    { label: "Refresh Weather", action: "refresh", shortcut: "R" },
    { label: "Settings", action: "settings", shortcut: "S" },
    { label: "Change Location", action: "location", shortcut: "L" },
    { separator: true },
    { label: "Hide Panel", action: "hide" },
    { label: "Close Menu", action: "closemenu" }
  ]

  // ------------------------------------------------------------- lifecycle --
  Timer {
    interval: 1000
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: root.nowMs = Date.now()
  }

  Timer {
    id: refreshTimer
    interval: root.config.refreshMinutes * 60 * 1000
    repeat: true
    running: true
    onTriggered: root.refreshWeather(false)
  }

  Timer {
    id: retryTimer
    interval: 60 * 1000
    repeat: false
    onTriggered: root.refreshWeather(false)
  }

  Connections {
    target: root.config
    function onLocationNameChanged() { root.refreshWeather(false) }
    function onLocationRegionChanged() { root.refreshWeather(false) }
    function onLocationTimezoneChanged() { root.refreshWeather(false) }
  }

  // --------------------------------------------------------------- weather --
  function loadWeather(text) {
    root.cacheChecked = true
    var raw = String(text || "")
    if (raw.trim() === "") { root.maybeRefresh(); return }
    try {
      var parsed = JSON.parse(raw)
      if (parsed && typeof parsed === "object") {
        root.weather = parsed
        root.refreshError = ""
      }
    } catch (error) {
      // Keep the last good snapshot rather than blanking the panel.
    }
    root.maybeRefresh()
  }

  function maybeRefresh() {
    if (!root.cacheChecked || refreshProc.running) return
    var hasSnapshot = root.weather && typeof root.weather === "object" && Object.keys(root.weather).length > 0
    var fetchedAt = hasSnapshot ? Number(root.weather.fetched_at || 0) : 0
    var age = Date.now() / 1000 - fetchedAt
    var stale = !fetchedAt || age > root.config.refreshMinutes * 60 + 30
    var mismatch = hasSnapshot && root.weather.location && root.weather.location.name
      && root.config.locationName && root.weather.location.name !== root.config.locationName

    if (!hasSnapshot) {
      root.refreshWeather(false)
      return
    }
    if (root.weather.ok === false) {
      // An offline snapshot is usable but must not cause a refresh loop when
      // collect.py rewrites it; the retry timer paces recovery instead.
      if (!retryTimer.running) retryTimer.start()
      return
    }
    if (stale || mismatch) root.refreshWeather(false)
  }

  function refreshWeather(manual) {
    if (refreshProc.running) return
    root.refreshing = true
    root.refreshError = ""
    root.refreshStderr = ""
    refreshProc.command = ["python3", root.config.backendDir + "/collect.py"]
    refreshProc.running = true
    if (manual) retryTimer.stop()
  }

  Process {
    id: refreshProc
    stderr: StdioCollector {
      id: refreshErrCollector
      waitForEnd: true
      onStreamFinished: root.refreshStderr = String(text || "").trim()
    }
    onExited: function(exitCode) {
      root.refreshing = false
      weatherFile.reload()
      if (exitCode !== 0) {
        root.refreshError = root.refreshStderr !== ""
          ? root.refreshStderr
          : "Weather refresh failed (exit " + exitCode + ")"
        retryTimer.start()
      }
    }
  }

  FileView {
    id: weatherFile
    path: root.config.weatherPath
    watchChanges: true
    printErrors: false
    onLoaded: root.loadWeather(text())
    onFileChanged: reload()
    onLoadFailed: {
      root.cacheChecked = true
      root.maybeRefresh()
    }
  }

  // --------------------------------------------------------------- tooltip --
  function showHover(text) {
    if (!text) return
    root.hoverText = String(text)
  }

  function hideHover(text) {
    if (text === "" || root.hoverText === String(text)) root.hoverText = ""
  }

  // ------------------------------------------------------------------ menu --
  function openMenu(x, y) {
    root.menuX = Math.max(4, Math.min(Number(x) || 0, root.width - 184))
    root.menuY = Math.max(4, Math.min(Number(y) || 0, root.height - 170))
    root.menuOpen = true
    root.settingsOpen = false
    root.locationOpen = false
  }

  signal hideRequested()

  function handleMenu(action) {
    root.menuOpen = false
    if (action === "refresh") root.refreshWeather(true)
    else if (action === "settings") root.settingsOpen = true
    else if (action === "location") root.locationOpen = true
    else if (action === "hide") root.hideToTray()
    else if (action === "closemenu") root.menuOpen = false
  }

  function hideToTray() {
    root.menuOpen = false
    root.settingsOpen = false
    root.locationOpen = false
    root.hidden = true
    root.hideRequested()
  }

  function showFromTray() {
    root.hidden = false
  }

  function toggleVisibility() {
    if (root.hidden) root.showFromTray()
    else root.hideToTray()
  }

  function reloadWidget() {
    // No-op inside plugin mode; config is live-watched.
    root.config.reload()
  }

  function locationSaved() {
    root.locationOpen = false
    root.config.reload()
    root.refreshWeather(true)
  }

  // Automation hooks shared with the IpcHandler in shell.qml, so the widget can
  // be driven from a terminal without synthetic mouse input.
  function searchLocation(query) {
    root.locationOpen = true
    locationPanel.searchFor(String(query || ""))
  }

  function pickLocation(index) {
    var list = locationPanel.results || []
    var i = Number(index)
    if (i >= 0 && i < list.length) locationPanel.choose(list[i])
  }

  // ------------------------------------------------------------------ view --
  Rectangle {
    id: surface
    anchors.fill: parent
    radius: 4
    // Slightly translucent so the wallpaper breathes through, but still solid
    // enough for the data to stay readable.
    color: Qt.rgba(root.pal.background.r, root.pal.background.g, root.pal.background.b, 0.74)
    border.width: 1
    border.color: root.tint(root.pal.border, 0.8)

    Item {
      id: content
      anchors.fill: parent

      Rectangle {
        id: leftPanel
        x: 8; y: 8
        width: 188
        height: parent.height - 16
        radius: 3
        color: Qt.rgba(root.pal.panel.r, root.pal.panel.g, root.pal.panel.b, 0.60)
        border.width: 1
        border.color: Qt.rgba(root.pal.border.r, root.pal.border.g, root.pal.border.b, 0.62)
      }

      Rectangle {
        id: rightPanel
        x: 204; y: 8
        width: parent.width - 212
        height: parent.height - 16
        radius: 3
        color: Qt.rgba(root.pal.panel.r, root.pal.panel.g, root.pal.panel.b, 0.60)
        border.width: 1
        border.color: Qt.rgba(root.pal.border.r, root.pal.border.g, root.pal.border.b, 0.62)
      }

      Item {
        id: leftContent
        x: leftPanel.x + 8
        y: leftPanel.y + 10
        width: leftPanel.width - 16
        height: leftPanel.height - 18

        ClockBlock {
          width: parent.width
          height: 56
          pal: root.pal
          mono: root.mono
          nowMs: root.nowMs
          offsetSeconds: root.timeState.offsetSeconds
          abbreviation: root.timeState.abbreviation
          showSeconds: root.config.showSeconds
        }

        StatsBlock {
          y: 62
          width: parent.width
          height: 74
          pal: root.pal
          mono: root.mono
          nowMs: root.nowMs
          offsetSeconds: root.timeState.offsetSeconds
          timeState: root.timeState
          systemState: root.systemState
          onHover: function(text) { root.showHover(text) }
          onClearHover: function(text) { root.hideHover(text) }
        }

        Rectangle {
          y: 140
          width: parent.width
          height: 1
          color: root.pal.border
          opacity: 0.30
        }

        CalendarPanel {
          y: 146
          width: parent.width
          height: parent.height - 146
          pal: root.pal
          mono: root.mono
          nowMs: root.nowMs
          offsetSeconds: root.timeState.offsetSeconds
          events: root.config.calendarEvents
          countryCode: root.config.locationCountryCode
          onHover: function(text) { root.showHover(text) }
          onClearHover: function(text) { root.hideHover(text) }
        }
      }

      Item {
        id: rightContent
        x: rightPanel.x + 8
        y: rightPanel.y + 10
        width: rightPanel.width - 16
        height: rightPanel.height - 18

        WeatherPanel {
          anchors.fill: parent
          pal: root.pal
          mono: root.mono
          weather: root.weather
          config: root.config
          nowMs: root.nowMs
          refreshing: root.refreshing
          refreshError: root.refreshError
          onHover: function(text) { root.showHover(text) }
          onClearHover: function(text) { root.hideHover(text) }
          onRefreshRequested: root.refreshWeather(true)
          onLocationClicked: root.locationOpen = true
        }
      }
    }

    // Right-click anywhere for the menu (above content, below drag controls).
    MouseArea {
      id: baseInput
      anchors.fill: parent
      z: 10
      acceptedButtons: Qt.RightButton
      onClicked: function(mouse) { root.openMenu(mouse.x, mouse.y) }
    }

    // Top bar: drag handle + minimize. Placed above content so it always works.
    Item {
      id: dragGrip
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      height: 18
      z: 20

      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 5
        width: 36
        height: 3
        radius: 1.5
        color: dragArea.containsMouse || dragArea.pressed ? root.pal.accent : root.pal.border
        opacity: dragArea.containsMouse || dragArea.pressed ? 0.95 : 0.35
      }

      MouseArea {
        id: dragArea
        anchors.left: parent.left
        anchors.right: minimizeButton.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        hoverEnabled: true
        preventStealing: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property real pressGlobalX: 0
        property real pressGlobalY: 0
        onPressed: function(mouse) {
          if (mouse.button === Qt.RightButton) {
            root.openMenu(mouse.x, mouse.y)
            return
          }
          var p = dragArea.mapToItem(null, mouse.x, mouse.y)
          pressGlobalX = p.x
          pressGlobalY = p.y
          root.dragging = true
        }
        onPositionChanged: function(mouse) {
          if (!pressed || !root.dragging) return
          var p = dragArea.mapToItem(null, mouse.x, mouse.y)
          var dx = Math.round(p.x - pressGlobalX)
          var dy = Math.round(p.y - pressGlobalY)
          if (dx === 0 && dy === 0) return
          pressGlobalX = p.x
          pressGlobalY = p.y
          root.moveRequested(dx, dy)
        }
        onReleased: function(mouse) {
          if (root.dragging) {
            root.dragging = false
            root.moveFinished()
          }
        }
        onCanceled: {
          if (root.dragging) {
            root.dragging = false
            root.moveFinished()
          }
        }
        onEntered: root.showHover("Drag to move")
        onExited: root.hideHover("Drag to move")
      }

      // Minimize / hide to tray.
      Rectangle {
        id: minimizeButton
        width: 18
        height: 16
        radius: 3
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.top: parent.top
        anchors.topMargin: 3
        color: minimizeArea.containsMouse ? Qt.rgba(root.pal.accent.r, root.pal.accent.g, root.pal.accent.b, 0.16) : "transparent"
        border.width: 1
        border.color: minimizeArea.containsMouse ? Qt.rgba(root.pal.accent.r, root.pal.accent.g, root.pal.accent.b, 0.45) : Qt.rgba(root.pal.border.r, root.pal.border.g, root.pal.border.b, 0.35)

        Text {
          anchors.centerIn: parent
          anchors.verticalCenterOffset: -1
          text: "–"
          color: minimizeArea.containsMouse ? root.pal.accent : root.pal.secondary
          font.family: root.mono
          font.pixelSize: 12
          font.weight: Font.Medium
        }

        MouseArea {
          id: minimizeArea
          anchors.fill: parent
          hoverEnabled: true
          preventStealing: true
          cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.LeftButton
          onClicked: root.hideToTray()
          onEntered: root.showHover("Hide to tray (bar icon brings it back)")
          onExited: root.hideHover("Hide to tray (bar icon brings it back)")
        }
      }
    }
  }

  // --------------------------------------------------------------- overlays --
  Item {
    id: tooltipLayer
    anchors.fill: parent
    z: 40
    visible: root.hoverText !== "" && !root.overlayOpen

    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height - height - 10
      width: Math.min(344, Math.max(90, root.hoverText.length * 4.3 + 18))
      height: tooltipText.paintedHeight + 10
      radius: 3
      color: Qt.rgba(root.pal.panel.r, root.pal.panel.g, root.pal.panel.b, 0.94)
      border.width: 1
      border.color: root.tint(root.pal.border, 0.8)

      Text {
        id: tooltipText
        x: 8
        y: 4
        width: parent.width - 16
        text: root.hoverText
        color: root.pal.text
        wrapMode: Text.WordWrap
        font.family: root.mono
        font.pixelSize: 7
        lineHeight: 1.15
      }
    }
  }

  ContextMenu {
    anchors.fill: parent
    z: 50
    visible: root.menuOpen
    pal: root.pal
    mono: root.mono
    items: root.menuItems
    menuX: root.menuX
    menuY: root.menuY
    onPicked: function(action) { root.handleMenu(action) }
    onDismissed: root.menuOpen = false
  }

  SettingsPanel {
    anchors.fill: parent
    z: 60
    visible: root.settingsOpen
    pal: root.pal
    mono: root.mono
    config: root.config
    themeName: root.theme.themeName
    onClosed: root.settingsOpen = false
  }

  LocationPanel {
    id: locationPanel
    anchors.fill: parent
    z: 60
    visible: root.locationOpen
    pal: root.pal
    mono: root.mono
    config: root.config
    backendDir: root.config.backendDir
    onClosed: root.locationOpen = false
    onSaved: root.locationSaved()
  }

  Component.onCompleted: weatherFile.reload()
}
