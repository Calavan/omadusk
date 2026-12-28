import QtQuick
import qs.Commons
import qs.Commons as Commons

Rectangle {
  property bool on: false
  width: Style.space(32)
  height: Style.space(17)
  radius: height / 2
  color: on ? Commons.Color.accent : Util.alpha(Commons.Color.foreground, 0.25)
  Rectangle { width: parent.height - 4; height: width; radius: width / 2; y: 2; x: parent.on ? parent.width - width - 2 : 2; color: Commons.Color.background }
}
