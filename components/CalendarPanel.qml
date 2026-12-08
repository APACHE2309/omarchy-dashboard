import QtQuick
import "../lib/DateMath.js" as DateMath

// Sunday-first monthly calendar. Days outside the shown month are dimmed;
// today is the orange marker. Clicking a day selects it, and an optional
// `events` map (ISO date -> array of titles) marks days that have entries.
Item {
  id: root

  property var pal
  property string mono: "monospace"
  property double nowMs: Date.now()
  property int offsetSeconds: 0
  property var events: ({})
  property string countryCode: ""
  property int monthOffset: 0
  property string selectedIso: ""

  readonly property var wall: DateMath.wallDate(nowMs, offsetSeconds)
  readonly property int todayYear: wall.getFullYear()
  readonly property int todayMonth: wall.getMonth()
  readonly property var shownMonth: new Date(todayYear, todayMonth + monthOffset, 1)
  readonly property int shownYear: shownMonth.getFullYear()
  readonly property int shownIndex: shownMonth.getMonth()
  readonly property var cells: DateMath.monthGrid(shownYear, shownIndex, wall)
  readonly property string title: DateMath.monthName(shownIndex).toUpperCase() + " " + shownYear
  readonly property real cellWidth: width / 7
  readonly property real cellHeight: 21

  signal hover(string text)
  signal clearHover(string text)

  function eventCount(iso) {
    var list = root.events ? root.events[iso] : null
    return list && list.length ? list.length : 0
  }

  function cellHint(cell, holiday) {
    var text = DateMath.weekdayName(new Date(cell.year, cell.month, cell.day).getDay())
      + ", " + DateMath.monthName(cell.month) + " " + cell.day + ", " + cell.year
    if (holiday) text += " · " + holiday
    var events = root.eventCount(cell.iso)
    if (events) text += " · " + events + " event(s)"
    return text
  }

  Item {
    id: header
    width: parent.width
    height: 16

    Rectangle {
      id: prevButton
      width: 16; height: 16
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      radius: 3
      color: prevArea.containsMouse ? root.pal.panelAlt : "transparent"
      Text {
        anchors.centerIn: parent
        text: "\u2039"
        color: prevArea.containsMouse ? root.pal.accent : root.pal.secondary
        font.family: root.mono
        font.pixelSize: 13
      }
      MouseArea {
        id: prevArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.monthOffset -= 1
        onEntered: root.hover("Previous month")
        onExited: root.clearHover("Previous month")
      }
    }

    Text {
      anchors.centerIn: parent
      text: root.title
      color: root.pal.text
      font.family: root.mono
      font.pixelSize: 10
      font.letterSpacing: 0.8
    }

    MouseArea {
      anchors.fill: parent
      anchors.leftMargin: 20
      anchors.rightMargin: 20
      cursorShape: Qt.PointingHandCursor
      onClicked: root.monthOffset = 0
      onEntered: root.hover("Back to " + DateMath.monthName(root.todayMonth) + " " + root.todayYear)
      onExited: root.clearHover("Back to " + DateMath.monthName(root.todayMonth) + " " + root.todayYear)
    }

    Rectangle {
      id: nextButton
      width: 16; height: 16
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      radius: 3
      color: nextArea.containsMouse ? root.pal.panelAlt : "transparent"
      Text {
        anchors.centerIn: parent
        text: "\u203A"
        color: nextArea.containsMouse ? root.pal.accent : root.pal.secondary
        font.family: root.mono
        font.pixelSize: 13
      }
      MouseArea {
        id: nextArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.monthOffset += 1
        onEntered: root.hover("Next month")
        onExited: root.clearHover("Next month")
      }
    }
  }

  Row {
    id: weekdays
    y: 19
    width: parent.width
    Repeater {
      model: ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
      Item {
        width: root.cellWidth
        height: 11
        Text {
          anchors.centerIn: parent
          text: modelData
          color: modelData === "SUN" ? root.pal.orange : root.pal.secondary
          font.family: root.mono
          font.pixelSize: 7
          font.letterSpacing: 0.3
        }
      }
    }
  }

  Item {
    id: grid
    y: 32
    width: parent.width
    height: root.cellHeight * 6

    Repeater {
      model: root.cells
      Item {
        width: root.cellWidth
        height: root.cellHeight

        readonly property int column: index % 7
        readonly property int row: Math.floor(index / 7)
        x: column * root.cellWidth
        y: row * root.cellHeight
        readonly property var cell: modelData
        readonly property bool selected: root.selectedIso !== "" && cell.iso === root.selectedIso
        readonly property string holiday: DateMath.holidayName(cell.year, cell.month, cell.day, root.countryCode)

        Rectangle {
          width: 17; height: 17
          anchors.centerIn: parent
          radius: 3
          color: cell.isToday ? root.pal.orange
                 : (parent.holiday !== "" ? Qt.rgba(root.pal.green.r, root.pal.green.g, root.pal.green.b, 0.15) : "transparent")
          border.width: cell.isToday ? 0 : (parent.selected ? 1 : (parent.holiday !== "" ? 1 : 0))
          border.color: parent.selected ? root.pal.accent
                        : (parent.holiday !== "" ? Qt.rgba(root.pal.green.r, root.pal.green.g, root.pal.green.b, 0.45) : root.pal.accent)
        }

        Text {
          anchors.centerIn: parent
          text: cell.day
          color: cell.isToday ? root.pal.background
                 : (cell.inMonth ? (parent.selected ? root.pal.accent : root.pal.text) : root.pal.secondary)
          opacity: cell.inMonth ? 1.0 : 0.38
          font.family: root.mono
          font.pixelSize: 10
          font.weight: cell.isToday ? Font.Bold : Font.Normal
        }

        Rectangle {
          visible: root.eventCount(cell.iso) > 0
          width: 3; height: 3
          radius: 1.5
          color: root.pal.cyan
          anchors.horizontalCenter: parent.horizontalCenter
          y: parent.height - 3
        }

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            root.selectedIso = cell.iso
            root.hover(root.cellHint(cell, parent.holiday))
          }
          onEntered: root.hover(root.cellHint(cell, parent.holiday))
          onExited: root.clearHover("")
        }
      }
    }
  }

  // A barely-there rule closes the calendar without adding another box.
  Rectangle {
    x: 8
    y: parent.height - 3
    width: parent.width - 16
    height: 1
    color: root.pal.border
    opacity: 0.18
  }
}
