import QtQuick
import qs.Commons
import qs.Commons as Commons

// A quiet line of explanation; takes no room when empty.
Text {
  textFormat: Text.PlainText
  visible: text !== ""
  width: parent ? parent.width : 0
  color: Commons.Color.foreground
  opacity: 0.7
  font.family: Style.font.family
  font.pixelSize: Style.font.caption
  wrapMode: Text.Wrap
}
