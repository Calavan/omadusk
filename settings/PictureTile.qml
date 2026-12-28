import QtQuick
import qs.Commons
import qs.Commons as Commons

// A picture to press, with its name under it.
Item {
  id: tile
  property string name: ""
  property real ratio: 9 / 16
  property bool selected: false
  property bool inUse: false
  // A word in the corner, such as how many pictures a tour has.
  property string badge: ""
  readonly property bool lively: pointer.containsMouse || activeFocus
  default property alias content: inside.data
  signal chosen()
  height: inside.height + Style.space(26)
  activeFocusOnTab: true
  Keys.onReturnPressed: chosen()
  Keys.onSpacePressed: chosen()
  Rectangle { anchors.fill: inside; color: Commons.Color.background }
  Item { id: inside; width: parent.width; height: Math.round(width * tile.ratio); clip: true }
  Rectangle {
    visible: tile.badge !== ""
    anchors.right: inside.right
    anchors.top: inside.top
    anchors.margins: Style.space(5)
    width: count.implicitWidth + Style.space(10)
    height: count.implicitHeight + Style.space(4)
    radius: height / 2
    color: Qt.rgba(0, 0, 0, 0.6)
    Text {
      id: count
      textFormat: Text.PlainText
      anchors.centerIn: parent
      text: tile.badge
      color: "white"
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }
  Rectangle {
    anchors.fill: inside
    color: "transparent"
    border.width: tile.selected ? 3 : 1
    border.color: tile.selected || tile.lively ? Commons.Color.accent : Util.alpha(Commons.Color.foreground, 0.22)
  }
  Text {
    textFormat: Text.PlainText
    anchors.top: inside.bottom
    anchors.topMargin: Style.space(5)
    width: parent.width
    elide: Text.ElideRight
    text: (tile.inUse ? "󰄬 " : "") + tile.name
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: tile.selected
    color: tile.inUse ? Commons.Color.accent : Commons.Color.foreground
  }
  MouseArea { id: pointer; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.chosen() }
}
