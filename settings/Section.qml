import QtQuick
import qs.Commons
import qs.Commons as Commons

// A named part of a gallery, with a line on what is in it.
Column {
  id: root
  property string title: ""
  property string about: ""
  property int columns: 4
  default property alias content: grid.data
  width: parent ? parent.width : 0
  spacing: Style.space(8)
  Item {
    visible: root.title !== ""
    width: parent.width
    height: name.implicitHeight
    Text { id: name; textFormat: Text.PlainText; text: root.title; color: Commons.Color.foreground; font.family: Style.font.family; font.pixelSize: Style.font.body; font.bold: true }
    Text {
      textFormat: Text.PlainText
      anchors.left: name.right
      anchors.leftMargin: Style.space(10)
      anchors.right: parent.right
      anchors.baseline: name.baseline
      elide: Text.ElideRight
      text: root.about
      color: Commons.Color.foreground
      opacity: 0.65
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }
  Grid { id: grid; width: parent.width; columns: root.columns; spacing: Style.space(10) }
}
