import QtQuick
import qs.Commons
import qs.Ui

// Says that more ready-made looks exist, for pictures that are not on this PC.
Column {
  id: root
  property var app: null
  property int count: 0
  property string name: ""
  visible: count > 0
  width: parent ? parent.width : 0
  spacing: Style.space(8)
  Hint { text: root.app.words.t(root.count === 1 ? "more.one" : "more.about").replace("%1", root.count) }
  Button { objectName: root.name; text: root.app.words.t("more.show"); bordered: true; focusable: true; onClicked: root.app.showMoreLooks() }
}
