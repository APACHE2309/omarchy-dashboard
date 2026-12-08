import QtQuick

// Settings overlay. Every control writes straight to config.json through the
// backend helper, so the running widget and the file never disagree.
Item {
  id: root

  property var pal
  property string mono: "monospace"
  property var config
  property string themeName: ""

  signal closed()

  function toggle(path, current) {
    root.config.set(path, !current)
  }

  Rectangle {
    anchors.fill: parent
    anchors.margins: 1
    radius: 4
    color: Qt.rgba(root.pal.background.r, root.pal.background.g, root.pal.background.b, 0.96)

    Text {
      id: title
      x: 12; y: 10
      text: "SETTINGS"
      color: root.pal.accent
      font.family: root.mono
      font.pixelSize: 9
      font.letterSpacing: 1.2
    }

    Text {
      anchors.left: title.right
      anchors.leftMargin: 8
      anchors.baseline: title.baseline
      text: root.themeName ? "· " + root.themeName : "· no theme"
      color: root.pal.secondary
      font.family: root.mono
      font.pixelSize: 7
    }

    Item {
      x: parent.width - 26; y: 8
      width: 18; height: 18
      Text {
        anchors.centerIn: parent
        text: "\u00D7"
        color: closeArea.containsMouse ? root.pal.accent : root.pal.secondary
        font.family: root.mono
        font.pixelSize: 13
      }
      MouseArea {
        id: closeArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.closed()
      }
    }

    Column {
      x: 12
      y: 34
      width: parent.width - 24
      spacing: 0

      Repeater {
        model: [
          { label: "Follow Omarchy theme", path: "appearance.follow_theme", fallback: true },
          { label: "Show clock seconds", path: "appearance.show_seconds", fallback: true },
          { label: "Always on top", path: "widget.always_on_top", fallback: false },
          { label: "Start on login", path: "widget.start_on_login", fallback: true }
        ]

        Item {
          width: parent.width
          height: 28
          readonly property bool value: root.config.boolValue(modelData.path, modelData.fallback)

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.label
            color: root.pal.text
            font.family: root.mono
            font.pixelSize: 9
          }

          Toggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            pal: root.pal
            on: parent.value
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggle(modelData.path, parent.value)
          }
        }
      }
    }

    Text {
      x: 12; y: 152
      text: "REFRESH INTERVAL"
      color: root.pal.secondary
      font.family: root.mono
      font.pixelSize: 7
      font.letterSpacing: 0.8
    }

    Row {
      x: 12; y: 167
      spacing: 5
      Repeater {
        model: [5, 10, 15, 30, 60]
        Rectangle {
          width: 32; height: 19
          radius: 3
          readonly property bool selected: root.config.refreshMinutes === modelData
          color: selected ? root.pal.accent : (intervalArea.containsMouse ? root.pal.panelAlt : "transparent")
          border.width: selected ? 0 : 1
          border.color: root.pal.border
          Text {
            anchors.centerIn: parent
            text: modelData + "m"
            color: parent.selected ? root.pal.background : root.pal.text
            font.family: root.mono
            font.pixelSize: 8
          }
          MouseArea {
            id: intervalArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.config.set("weather.refresh_interval_minutes", modelData)
          }
        }
      }
    }

    Text {
      x: 12; y: 196
      text: "Weather: Open-Meteo · update every " + root.config.refreshMinutes + " min"
      color: root.pal.secondary
      font.family: root.mono
      font.pixelSize: 7
    }

    Text {
      x: 12
      y: 212
      width: parent.width - 24
      text: "Theme changes and hand edits to config.json apply automatically. "
        + "Location is changed from the right-click menu."
      color: root.pal.secondary
      opacity: 0.8
      wrapMode: Text.WordWrap
      font.family: root.mono
      font.pixelSize: 7
      lineHeight: 1.25
    }

    Rectangle {
      x: 12
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 12
      width: parent.width - 24
      height: 1
      color: root.pal.border
      opacity: 0.5
    }

    Text {
      x: 12
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 17
      text: "Saved automatically · config.json"
      color: root.pal.secondary
      font.family: root.mono
      font.pixelSize: 7
    }

    Rectangle {
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 14
      width: 58; height: 22
      radius: 3
      color: doneArea.containsMouse ? root.pal.accent : "transparent"
      border.width: 1
      border.color: doneArea.containsMouse ? root.pal.accent : root.pal.border
      Text {
        anchors.centerIn: parent
        text: "DONE"
        color: doneArea.containsMouse ? root.pal.background : root.pal.text
        font.family: root.mono
        font.pixelSize: 8
        font.letterSpacing: 0.8
      }
      MouseArea {
        id: doneArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.closed()
      }
    }
  }
}
