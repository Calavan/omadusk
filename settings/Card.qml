import QtQuick
import qs.Commons
import qs.Commons as Commons

// A big choice: a name and what it means.
Rectangle {
  id: root
  property string title: ""
  property string description: ""
  property bool selected: false
  signal clicked()
  width: parent ? parent.width : 0
  height: words.implicitHeight + Style.space(20)
  radius: Style.cornerRadius
  activeFocusOnTab: true
  color: Util.alpha(selected ? Commons.Color.accent : Commons.Color.foreground, selected ? 0.18 : pointer.containsMouse ? 0.09 : 0.04)
  border.width: selected || activeFocus ? 2 : 1
  border.color: selected || activeFocus ? Commons.Color.accent : Util.alpha(Commons.Color.foreground, 0.25)
  Keys.onReturnPressed: root.clicked()
  Keys.onSpacePressed: root.clicked()
  Column {
    id: words
    anchors.verticalCenter: parent.verticalCenter
    x: Style.space(12)
    width: parent.width - Style.space(24)
    spacing: Style.space(2)
    Text {
      textFormat: Text.PlainText
      text: (root.selected ? "󰄴  " : "󰄰  ") + root.title
      color: Commons.Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.bold: true
    }
    Hint { text: root.description }
  }
  MouseArea {
    id: pointer
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
