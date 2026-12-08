import QtQuick
import Quickshell
import Quickshell.Io

// Live view of ~/.config/omarchy-dashboard/config.json.
//
// The file is written by the settings panel through apply_setting.py and is
// also watched, so hand edits and theme-tool changes apply immediately. Until
// the file has been read the widget uses the same defaults as the backend.
Item {
  id: root

  readonly property var defaults: ({
    location: {
      name: "Križ", region: "Zagreb County", country: "Croatia",
      country_code: "HR", latitude: 45.665, longitude: 16.52333,
      timezone: "Europe/Zagreb"
    },
    appearance: { follow_theme: true, show_seconds: true },
    widget: {
      width: 408, height: 338, position: "top-left", margin: 8,
      margin_top: 40, margin_left: 8, margin_right: 8, margin_bottom: 8,
      always_on_top: false, start_on_login: true
    },
    weather: {
      refresh_interval_minutes: 15, show_pressure_trend: true,
      show_wind_direction: true
    },
    calendar: { events: {} }
  })

  readonly property string home: Quickshell.env("HOME") || ""
  readonly property string configDir: home + "/.config/omarchy-dashboard"
  // Resolve backend relative to this QML file so it works both as a standalone
  // quickshell config and as an installed Omarchy plugin.
  readonly property string pluginRoot: Qt.resolvedUrl("..").toString().replace("file://", "")
  readonly property string backendDir: pluginRoot + "/backend"
  readonly property string configPath: configDir + "/config.json"
  readonly property string stateDir: home + "/.local/state/omarchy-dashboard"
  readonly property string weatherPath: stateDir + "/weather.json"

  property var configData: defaults
  property bool ready: false

  readonly property int panelWidth: numberValue("widget.width", 408)
  readonly property int panelHeight: numberValue("widget.height", 338)
  readonly property string position: stringValue("widget.position", "top-left")
  readonly property int margin: Math.max(0, numberValue("widget.margin", 8))
  readonly property int marginTop: Math.max(0, numberValue("widget.margin_top", 40))
  readonly property int marginLeft: Math.max(0, numberValue("widget.margin_left", margin))
  readonly property int marginRight: Math.max(0, numberValue("widget.margin_right", margin))
  readonly property int marginBottom: Math.max(0, numberValue("widget.margin_bottom", margin))
  readonly property bool alwaysOnTop: boolValue("widget.always_on_top", false)
  readonly property bool followTheme: boolValue("appearance.follow_theme", true)
  readonly property bool showSeconds: boolValue("appearance.show_seconds", true)
  readonly property int refreshMinutes: Math.min(60, Math.max(1, numberValue("weather.refresh_interval_minutes", 15)))
  readonly property string locationName: stringValue("location.name", "Križ")
  readonly property string locationRegion: stringValue("location.region", "")
  readonly property string locationCountry: stringValue("location.country", "")
  readonly property string locationCountryCode: stringValue("location.country_code", "HR")
  readonly property string locationTimezone: stringValue("location.timezone", "Europe/Zagreb")
  readonly property var calendarEvents: get("calendar.events", {})

  function get(path, fallback) {
    var parts = String(path).split(".")
    var node = root.configData
    for (var i = 0; i < parts.length; i++) {
      if (!node || typeof node !== "object" || !(parts[i] in node)) return fallback
      node = node[parts[i]]
    }
    return node === undefined || node === null ? fallback : node
  }

  function numberValue(path, fallback) {
    var value = Number(root.get(path, fallback))
    return isFinite(value) ? value : fallback
  }

  function boolValue(path, fallback) {
    var value = root.get(path, fallback)
    if (typeof value === "boolean") return value
    if (typeof value === "string") return value.toLowerCase() === "true"
    return fallback
  }

  function stringValue(path, fallback) {
    var value = root.get(path, fallback)
    return typeof value === "string" ? value : fallback
  }

  function applyText(text) {
    try {
      var parsed = JSON.parse(String(text || ""))
      if (parsed && typeof parsed === "object") {
        root.configData = parsed
        root.ready = true
        return
      }
    } catch (error) {
      // A half-written file must never take the widget down; keep the last
      // good configuration and wait for the next change notification.
    }
  }

  function set(path, value) {
    if (applyProc.running) return
    applyProc.command = ["python3", root.backendDir + "/apply_setting.py", path, JSON.stringify(value)]
    applyProc.running = true
  }

  function reload() {
    configFile.reload()
  }

  FileView {
    id: configFile
    path: root.configPath
    watchChanges: true
    printErrors: false
    onLoaded: root.applyText(text())
    onFileChanged: reload()
    onLoadFailed: {
      root.ready = false
      if (!ensureProc.running) ensureProc.running = true
    }
  }

  // load_config() in the backend creates the file with defaults on first use.
  Process {
    id: ensureProc
    command: ["python3", root.backendDir + "/dashboard_config.py"]
    onExited: configFile.reload()
  }

  Process {
    id: applyProc
    onExited: configFile.reload()
  }

  Component.onCompleted: configFile.reload()
}
