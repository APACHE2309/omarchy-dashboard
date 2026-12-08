import QtQuick
import Quickshell.Io

// Time-zone facts for the configured weather location. The Python helper
// supplies the UTC offset (QML has no Intl), next New Year epoch and the zone
// abbreviation. Re-read periodically so a DST change is picked up.
Item {
  id: root

  property string backendDir: ""
  property int offsetSeconds: -new Date().getTimezoneOffset() * 60
  property string abbreviation: ""
  property string timezone: ""
  property double newYearEpoch: new Date(new Date().getFullYear() + 1, 0, 1).getTime() / 1000
  property int newYearYear: new Date().getFullYear() + 1
  property bool ready: false

  function reload() {
    if (timeProc.running) return
    timeProc.command = ["python3", root.backendDir + "/timeinfo.py"]
    timeProc.running = true
  }

  Process {
    id: timeProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var raw = String(text || "").trim()
        if (!raw) return
        try {
          var data = JSON.parse(raw)
          if (typeof data.offset_seconds !== "number") return
          root.offsetSeconds = Math.round(data.offset_seconds)
          root.abbreviation = String(data.abbreviation || "")
          root.timezone = String(data.timezone || "")
          root.newYearEpoch = Number(data.new_year_epoch)
          root.newYearYear = Number(data.new_year_year)
          root.ready = true
        } catch (error) {
          // Keep the system-zone fallback already loaded.
        }
      }
    }
  }

  Timer {
    interval: 20 * 60 * 1000
    repeat: true
    running: root.backendDir !== ""
    onTriggered: root.reload()
  }

  onBackendDirChanged: if (backendDir !== "") reload()
  Component.onCompleted: if (backendDir !== "") reload()
}
