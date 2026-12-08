import QtQuick

// One compact weather metric: small label above, value below. Two lines keep
// long values like "1039 hPa" or "28.84 km" clear even in a narrow column.
Item {
  id: root

  property var pal
  property string mono: "monospace"
  property string label: ""
  property string value: "--"
  property color valueColor: pal ? pal.text : "#D5DADD"
  property string hint: ""

  signal hover(string text)
  signal clearHover(string text)

  width: 94
  height: 21

  Text {
    anchors.left: parent.left
    anchors.top: parent.top
    text: root.label
    color: root.pal ? root.pal.secondary : "#929DA2"
    font.family: root.mono
    font.pixelSize: 7
    font.letterSpacing: 0.5
  }

  Text {
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    text: root.value
    color: root.valueColor
    font.family: root.mono
    font.pixelSize: 10
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.NoButton
    onEntered: if (root.hint !== "") root.hover(root.hint)
    onExited: if (root.hint !== "") root.clearHover(root.hint)
  }
}
