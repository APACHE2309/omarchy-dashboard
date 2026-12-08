import QtQuick

// Small pill switch used by the settings panel.
Item {
  id: root

  property var pal
  property bool on: false

  width: 28
  height: 14

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: root.on ? root.pal.accent : root.pal.panelAlt
    border.width: 1
    border.color: root.on ? root.pal.accent : root.pal.border
    opacity: root.on ? 0.9 : 1.0
  }

  Rectangle {
    width: 10; height: 10
    radius: 5
    y: 2
    x: root.on ? root.width - width - 2 : 2
    color: root.on ? root.pal.background : root.pal.secondary
    Behavior on x { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
  }
}
