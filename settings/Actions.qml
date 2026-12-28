import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The end of each page: one button that puts it to use, one that shows it, and
// the ways back in small print.
Column {
  id: root
  property var words: null
  property string name: "lock"
  property bool changed: false
  property bool busy: false
  property bool canTry: true
  property bool canGoBack: false
  property string notice: ""
  property string extra: ""
  signal use()
  signal test()
  signal undo()
  signal goBack()
  signal more()
  spacing: Style.space(10)

  component Link: Text {
    signal pressed()
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    opacity: pointer.containsMouse || activeFocus ? 1 : 0.65
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.underline: true
    activeFocusOnTab: true
    Keys.onReturnPressed: pressed()
    MouseArea { id: pointer; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.pressed() }
  }

  Rectangle {
    id: main
    objectName: "use-" + root.name
    width: parent.width
    height: Style.spacing.controlHeight + Style.space(18)
    radius: Style.cornerRadius
    activeFocusOnTab: root.changed
    color: root.changed ? Commons.Color.accent : Util.alpha(Commons.Color.foreground, 0.08)
    opacity: root.changed && over.containsMouse ? 0.88 : 1
    border.width: activeFocus ? 2 : 0
    border.color: Commons.Color.foreground
    Keys.onReturnPressed: if (root.changed) root.use()
    Text {
      textFormat: Text.PlainText
      anchors.centerIn: parent
      text: root.busy ? root.words.t("lock.switching.short") : root.changed ? root.words.t(root.name + ".use") : "󰄬  " + root.words.t(root.name + ".inUse")
      color: root.changed ? (Commons.Color.accent.hslLightness > 0.5 ? "#111111" : "#ffffff") : Commons.Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.subtitle
      font.bold: true
    }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; enabled: root.changed; cursorShape: Qt.PointingHandCursor; onClicked: root.use() }
  }
  Button {
    objectName: "try-" + root.name
    visible: root.canTry
    width: parent.width
    text: root.words.t("try")
    iconText: "󰊓"
    bordered: true
    focusable: true
    onClicked: root.test()
  }
  Hint { text: root.notice || root.words.t(root.changed ? "unsaved" : root.name + ".about") }
  Flow {
    width: parent.width
    spacing: Style.space(16)
    Link { objectName: "undo-" + root.name; visible: root.changed; text: root.words.t("undo"); onPressed: root.undo() }
    Link { objectName: "back-" + root.name; visible: root.canGoBack && !root.changed; text: root.words.t("restore.previous"); onPressed: root.goBack() }
    Link { visible: root.extra !== ""; text: root.extra; onPressed: root.more() }
  }
}
