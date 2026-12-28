import QtQuick
import qs.Commons
import qs.Ui

// Looks of one's own, with the help of an AI agent; MAKE-LOOKS.md tells it how.
Column {
  id: root
  property var app: null
  property string name: ""
  width: parent ? parent.width : 0
  spacing: Style.space(8)
  Hint { text: root.app.words.t(root.app.promptCopied ? "make.copied" : "make.about") }
  Button { objectName: root.name; text: root.app.words.t("make.copy"); iconText: "󰆏"; bordered: true; focusable: true; onClicked: root.app.copyPrompt() }
}
