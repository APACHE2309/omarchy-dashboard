import QtQuick

// In-widget context menu. Clamped inside the widget by the caller so it never
// spills off the layer surface.
Item {
  id: root

  property var pal
  property string mono: "monospace"
  property var items: []
  property real menuX: 0
  property real menuY: 0
  property int menuWidth: 176

  signal picked(string action)
  signal dismissed()

  readonly property real contentHeight: menuColumn.height + 8
  readonly property real sheetX: Math.max(4, Math.min(menuX, width - menuWidth - 4))
  readonly property real sheetY: Math.max(4, Math.min(menuY, height - contentHeight - 4))

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: root.dismissed()
  }

  Rectangle {
    x: root.sheetX
    y: root.sheetY
    width: root.menuWidth
    height: root.contentHeight
    radius: 4
    color: Qt.rgba(root.pal.panel.r, root.pal.panel.g, root.pal.panel.b, 0.96)
    border.width: 1
    border.color: Qt.rgba(root.pal.border.r, root.pal.border.g, root.pal.border.b, 0.85)

    Column {
      id: menuColumn
      x: 4
      y: 4
      width: parent.width - 8

      Repeater {
        model: root.items

        Item {
          width: menuColumn.width
          height: modelData.separator ? 7 : 21

          Rectangle {
            visible: !!modelData.separator
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 1
            color: root.pal.border
            opacity: 0.6
          }

          Rectangle {
            visible: !modelData.separator
            anchors.fill: parent
            radius: 3
            color: itemArea.containsMouse
              ? (modelData.danger ? root.pal.red : root.pal.panelAlt)
              : "transparent"
            opacity: itemArea.containsMouse && modelData.danger ? 0.22 : 1.0
          }

          Text {
            visible: !modelData.separator
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.label || ""
            color: root.pal.text
            font.family: root.mono
            font.pixelSize: 9
          }

          Text {
            visible: !modelData.separator && !!modelData.shortcut
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.shortcut || ""
            color: root.pal.secondary
            font.family: root.mono
            font.pixelSize: 7
          }

          MouseArea {
            id: itemArea
            anchors.fill: parent
            visible: !modelData.separator
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              if (modelData.action) root.picked(modelData.action)
            }
          }
        }
      }
    }
  }
}
