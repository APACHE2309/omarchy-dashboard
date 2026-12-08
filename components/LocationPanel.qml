import QtQuick
import Quickshell.Io

// Change-location overlay: geocodes worldwide and saves the chosen result's
// exact coordinates, so refreshes never geocode again.
Item {
  id: root

  property var pal
  property string mono: "monospace"
  property var config
  property string backendDir: ""

  property var results: []
  property string status: "Search worldwide · press Enter"
  property color statusColor: pal ? pal.secondary : "#929DA2"
  property bool searching: false

  signal closed()
  signal saved()

  function reset() {
    results = []
    status = "Search worldwide · press Enter"
    statusColor = root.pal.secondary
    searching = false
    searchInput.text = ""
    Qt.callLater(function() { searchInput.forceActiveFocus() })
  }

  function searchFor(query) {
    searchInput.text = String(query || "")
    search()
  }

  function search() {
    var query = String(searchInput.text || "").trim()
    if (query.length < 2) {
      status = "Type at least 2 characters"
      statusColor = root.pal.orange
      results = []
      return
    }
    if (geoProc.running) return
    searching = true
    results = []
    status = "Searching…"
    statusColor = root.pal.secondary
    geoProc.command = ["python3", root.backendDir + "/geocode.py", query]
    geoProc.running = true
  }

  function choose(result) {
    if (applyProc.running) return
    status = "Saving location…"
    statusColor = root.pal.secondary
    applyProc.command = ["python3", root.backendDir + "/apply_location.py", JSON.stringify(result)]
    applyProc.running = true
  }

  Process {
    id: geoProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.searching = false
        var raw = String(text || "").trim()
        if (!raw) {
          root.status = "No response from the geocoder"
          root.statusColor = root.pal.red
          return
        }
        try {
          var data = JSON.parse(raw)
          if (!data.ok) {
            root.status = String(data.error || "No matching place found")
            root.statusColor = root.pal.orange
            root.results = []
            return
          }
          var list = data.results || []
          if (!list.length) {
            root.status = "No matching place found"
            root.statusColor = root.pal.orange
            root.results = []
            return
          }
          root.results = list.slice(0, 5)
          root.status = root.results.length + (root.results.length === 1 ? " result" : " results") + " · click one to use it"
          root.statusColor = root.pal.secondary
        } catch (error) {
          root.status = "Could not read the geocoder response"
          root.statusColor = root.pal.red
        }
      }
    }
  }

  Process {
    id: applyProc
    stderr: StdioCollector { id: applyError; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode === 0) {
        root.saved()
      } else {
        var message = String(applyError.text || "").trim()
        root.status = message || "Could not save the location"
        root.statusColor = root.pal.red
      }
    }
  }

  onVisibleChanged: if (visible) reset()

  Rectangle {
    anchors.fill: parent
    anchors.margins: 1
    radius: 4
    color: Qt.rgba(root.pal.background.r, root.pal.background.g, root.pal.background.b, 0.96)

    Text {
      id: title
      x: 12; y: 10
      text: "CHANGE LOCATION"
      color: root.pal.accent
      font.family: root.mono
      font.pixelSize: 9
      font.letterSpacing: 1.2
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

    Rectangle {
      id: field
      x: 12; y: 32
      width: parent.width - 24 - 56
      height: 24
      radius: 3
      color: root.pal.panel
      border.width: 1
      border.color: searchInput.activeFocus ? root.pal.accent : root.pal.border

      Text {
        anchors.left: parent.left
        anchors.leftMargin: 7
        anchors.verticalCenter: parent.verticalCenter
        visible: searchInput.text.length === 0
        text: "City or town, e.g. Križ"
        color: root.pal.secondary
        opacity: 0.75
        font.family: root.mono
        font.pixelSize: 9
      }

      TextInput {
        id: searchInput
        anchors.fill: parent
        anchors.leftMargin: 7
        anchors.rightMargin: 6
        verticalAlignment: TextInput.AlignVCenter
        color: root.pal.text
        selectionColor: root.pal.accent
        selectedTextColor: root.pal.background
        font.family: root.mono
        font.pixelSize: 9
        clip: true
        onAccepted: root.search()
        Keys.onEscapePressed: root.closed()
      }
    }

    Rectangle {
      id: searchButton
      x: parent.width - 12 - 48
      y: 32
      width: 48; height: 24
      radius: 3
      color: searchArea.containsMouse ? root.pal.accent : "transparent"
      border.width: 1
      border.color: searchArea.containsMouse ? root.pal.accent : root.pal.border
      Text {
        anchors.centerIn: parent
        text: "FIND"
        color: searchArea.containsMouse ? root.pal.background : root.pal.text
        font.family: root.mono
        font.pixelSize: 8
        font.letterSpacing: 0.8
      }
      MouseArea {
        id: searchArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.search()
      }
    }

    Text {
      x: 12; y: 61
      width: parent.width - 24
      text: root.status
      color: root.statusColor
      elide: Text.ElideRight
      font.family: root.mono
      font.pixelSize: 8
    }

    Column {
      x: 12
      y: 78
      width: parent.width - 24
      spacing: 1

      Repeater {
        id: resultsRepeater
        model: root.results

        Rectangle {
          width: parent.width
          height: 24
          radius: 3
          color: resultArea.containsMouse ? root.pal.panelAlt : "transparent"

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.top: parent.top
            anchors.topMargin: 2
            text: modelData.name
            color: resultArea.containsMouse ? root.pal.accent : root.pal.text
            font.family: root.mono
            font.pixelSize: 9
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.top: parent.top
            anchors.topMargin: 12
            width: parent.width - 12
            elide: Text.ElideRight
            text: [modelData.region, modelData.country, modelData.country_code]
              .filter(function(part) { return !!part }).join(", ")
              + (modelData.timezone ? " · " + modelData.timezone : "")
            color: root.pal.secondary
            font.family: root.mono
            font.pixelSize: 7
          }

          MouseArea {
            id: resultArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.choose(modelData)
          }
        }
      }
    }

    Text {
      x: 12
      y: 214
      width: parent.width - 24
      text: "Open-Meteo geocoding · coordinates are stored once, then reused for every refresh."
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
      anchors.bottomMargin: 26
      width: parent.width - 24
      height: 1
      color: root.pal.border
      opacity: 0.5
    }

    Text {
      x: 12
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 10
      width: parent.width - 24
      text: "Current: " + (root.config.locationRegion
        ? root.config.locationName + ", " + root.config.locationRegion
        : root.config.locationName)
      color: root.pal.text
      elide: Text.ElideRight
      font.family: root.mono
      font.pixelSize: 8
    }
  }
}
