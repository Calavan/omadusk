import QtQuick
import qs.Commons

// What could not be used of the looks people made, so that it can be put right.
Column {
  id: root
  property var app: null
  readonly property var all: app.packProblems
  visible: all.length > 0
  width: parent ? parent.width : 0
  spacing: Style.space(4)
  Hint { objectName: "pack-problems"; text: root.app.words.t(root.all.length === 1 ? "make.problem" : "make.problems").replace("%1", root.all.length) }
  Repeater { model: root.all.slice(0, 4); Hint { required property string modelData; text: "• " + modelData } }
}
