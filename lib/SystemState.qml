import QtQuick
import Quickshell.Io

// Real system facts: uptime from /proc/uptime and the login session start from
// loginctl. Both are anchored to an epoch so the displayed duration advances
// every second without re-reading the sources that often.
Item {
  id: root

  property string backendDir: ""

  property real uptimeBase: 0
  property double uptimeStampMs: 0
  property double logonEpoch: 0
  property bool uptimeReady: false
  property bool logonReady: false

  function uptimeSeconds(nowMs) {
    if (!root.uptimeReady || root.uptimeStampMs <= 0) return -1
    return Math.max(0, root.uptimeBase + (Number(nowMs) - root.uptimeStampMs) / 1000)
  }

  function logonSeconds(nowMs) {
    if (!root.logonReady || root.logonEpoch <= 0) return -1
    return Math.max(0, Number(nowMs) / 1000 - root.logonEpoch)
  }

  function readUptime() {
    if (uptimeProc.running) return
    uptimeProc.command = ["cat", "/proc/uptime"]
    uptimeProc.running = true
  }

  function readLogon() {
    if (logonProc.running) return
    logonProc.command = ["bash", root.backendDir + "/logon_epoch.sh"]
    logonProc.running = true
  }

  Process {
    id: uptimeProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var fields = String(text || "").trim().split(/\s+/)
        var seconds = Number(fields[0])
        if (!isFinite(seconds) || seconds <= 0) return
        root.uptimeBase = seconds
        root.uptimeStampMs = Date.now()
        root.uptimeReady = true
      }
    }
  }

  Process {
    id: logonProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var epoch = Number(String(text || "").trim())
        if (!isFinite(epoch) || epoch <= 0) return
        root.logonEpoch = epoch
        root.logonReady = true
      }
    }
  }

  Timer {
    interval: 60 * 1000
    repeat: true
    running: root.backendDir !== ""
    triggeredOnStart: true
    onTriggered: root.readUptime()
  }

  Timer {
    interval: 5 * 60 * 1000
    repeat: true
    running: root.backendDir !== ""
    triggeredOnStart: true
    onTriggered: root.readLogon()
  }

  onBackendDirChanged: {
    if (backendDir === "") return
    readUptime()
    readLogon()
  }
}
