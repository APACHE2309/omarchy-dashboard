import QtQuick
import "../lib/DateMath.js" as DateMath

// Day / ISO week / quarter, then real uptime, session duration and the New
// Year countdown. Every value is derived from the clock, /proc/uptime,
// loginctl and the configured timezone - nothing is estimated.
Item {
  id: root

  property var pal
  property string mono: "monospace"
  property double nowMs: Date.now()
  property int offsetSeconds: 0
  property var timeState
  property var systemState

  readonly property var wall: DateMath.wallDate(nowMs, offsetSeconds)
  readonly property int dayNumber: DateMath.dayOfYear(wall)
  readonly property int weekNumber: DateMath.isoWeek(wall)
  readonly property int quarterNumber: DateMath.quarter(wall)
  readonly property int daysInYear: ((wall.getFullYear() % 4 === 0 && wall.getFullYear() % 100 !== 0) || wall.getFullYear() % 400 === 0) ? 366 : 365

  readonly property real uptime: systemState ? systemState.uptimeSeconds(nowMs) : -1
  readonly property real logon: systemState ? systemState.logonSeconds(nowMs) : -1
  readonly property real yearRemaining: timeState ? Math.max(0, timeState.newYearEpoch - nowMs / 1000) : 0
  readonly property string yearText: timeState ? DateMath.durationParts(yearRemaining).text : "--"

  function durationText(seconds, withSeconds) {
    if (!(seconds >= 0)) return "--"
    return withSeconds ? DateMath.durationParts(seconds).text : DateMath.durationShort(seconds)
  }

  Column {
    anchors.fill: parent
    spacing: 0

    Item {
      width: parent.width
      height: 28

      Row {
        anchors.fill: parent
        spacing: 0

        Repeater {
          model: [
            { label: "DAY", value: String(root.dayNumber), hint: "Day " + root.dayNumber + " of " + root.daysInYear + " in " + root.wall.getFullYear() },
            { label: "WEEK", value: String(root.weekNumber), hint: "ISO week " + root.weekNumber + " · Sunday-first calendar" },
            { label: "QUARTER", value: "Q" + root.quarterNumber, hint: "Quarter " + root.quarterNumber + " of " + root.wall.getFullYear() }
          ]

          Item {
            width: root.width / 3
            height: 28

            Text {
              anchors.left: parent.left
              anchors.top: parent.top
              text: modelData.label
              color: root.pal.secondary
              font.family: root.mono
              font.pixelSize: 7
              font.letterSpacing: 0.9
            }
            Text {
              anchors.left: parent.left
              anchors.bottom: parent.bottom
              text: modelData.value
              color: root.pal.textBright
              font.family: root.mono
              font.pixelSize: 13
              font.weight: Font.Medium
            }
            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              acceptedButtons: Qt.NoButton
              onEntered: root.hover(modelData.hint)
              onExited: root.clearHover(modelData.hint)
            }
          }
        }
      }

      // Barely-there rules keep the three values readable as one group.
      Rectangle {
        x: parent.width / 3
        y: 3
        width: 1
        height: 22
        color: root.pal.border
        opacity: 0.22
      }
      Rectangle {
        x: parent.width * 2 / 3
        y: 3
        width: 1
        height: 22
        color: root.pal.border
        opacity: 0.22
      }
    }

    Item { width: parent.width; height: 4 }

    Repeater {
      model: [
        { label: "UPTIME", value: root.durationText(root.uptime, false), hint: "Time since the system booted (/proc/uptime)" },
        { label: "LOGON", value: root.durationText(root.logon, false), hint: "Time since your session started (loginctl)" },
        { separator: true, height: 2 },
        { separator: true, height: 1, rule: true },
        { separator: true, height: 2 },
        { label: "NEW YEAR", value: root.yearText, hint: "Countdown to 1 January " + (root.timeState ? root.timeState.newYearYear : "") }
      ]

      Item {
        width: parent.width
        height: modelData.separator ? modelData.height : 13

        Rectangle {
          visible: modelData.rule === true
          width: parent.width
          height: 1
          color: root.pal.border
          opacity: 0.3
        }

        Text {
          visible: !modelData.separator
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: modelData.label || ""
          color: root.pal.secondary
          font.family: root.mono
          font.pixelSize: 7
          font.letterSpacing: 0.8
        }
        Text {
          visible: !modelData.separator
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: modelData.value || ""
          color: modelData.label === "NEW YEAR" ? root.pal.green : root.pal.text
          font.family: root.mono
          font.pixelSize: 10
        }
        MouseArea {
          visible: !modelData.separator
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.NoButton
          onEntered: if (modelData.hint) root.hover(modelData.hint)
          onExited: if (modelData.hint) root.clearHover(modelData.hint)
        }
      }
    }
  }

  signal hover(string text)
  signal clearHover(string text)
}
