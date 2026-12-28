import QtQuick
import qs.Commons
import qs.Commons as Commons

// A line with a switch at its end.
Rectangle {
  id: root
  property string label: ""
  property bool checked: false
  signal clicked()
  width: parent ? parent.width : 0
  height: Style.space(34)
  radius: Style.cornerRadius
  activeFocusOnTab: true
  color: Util.alpha(Commons.Color.foreground, over.containsMouse || activeFocus ? 0.12 : 0.05)
  border.width: activeFocus ? 1 : 0
  border.color: Commons.Color.accent
  Keys.onReturnPressed: clicked()
  Keys.onSpacePressed: clicked()
  Text {
    x: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    text: root.label
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }
  Knob { anchors.right: parent.right; anchors.rightMargin: Style.space(8); anchors.verticalCenter: parent.verticalCenter; on: root.checked }
  MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
