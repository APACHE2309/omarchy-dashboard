import QtQuick
import "../lib/DateMath.js" as DateMath

// Large wall clock, English long date, and the timezone abbreviation.
Item {
  id: root

  property var pal
  property string mono: "monospace"
  property double nowMs: Date.now()
  property int offsetSeconds: 0
  property string abbreviation: ""
  property bool showSeconds: true

  readonly property var wall: DateMath.wallDate(nowMs, offsetSeconds)
  readonly property string hhmm: DateMath.pad2(wall.getHours()) + ":" + DateMath.pad2(wall.getMinutes())
  readonly property string ss: DateMath.pad2(wall.getSeconds())
  readonly property string longDate: DateMath.formatLongDate(wall)

  Text {
    id: timeText
    x: 0
    y: 0
    text: root.hhmm
    color: root.pal.textBright
    font.family: root.mono
    font.pixelSize: 34
    font.weight: Font.Medium
    font.letterSpacing: -1
  }

  Text {
    id: secondsText
    visible: root.showSeconds
    anchors.left: timeText.right
    anchors.leftMargin: 4
    anchors.baseline: timeText.baseline
    text: root.ss
    color: root.pal.accent
    font.family: root.mono
    font.pixelSize: 15
    font.weight: Font.Medium
  }

  Text {
    anchors.right: parent.right
    anchors.baseline: timeText.baseline
    text: root.abbreviation
    color: root.pal.secondary
    font.family: root.mono
    font.pixelSize: 7
    font.letterSpacing: 0.6
  }

  Text {
    id: dateText
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: timeText.bottom
    anchors.topMargin: 4
    text: root.longDate
    color: root.pal.text
    elide: Text.ElideRight
    font.family: root.mono
    font.pixelSize: 10
  }
}
