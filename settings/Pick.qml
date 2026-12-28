import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// One question with a few answers to press.
Column {
  id: root
  property string title: ""
  property string name: ""   // for tests
  property string hint: ""
  // [{ value, label }]
  property var answers: []
  property var current
  signal picked(var value)
  width: parent ? parent.width : 0
  spacing: Style.space(6)
  Text {
    textFormat: Text.PlainText
    visible: root.title !== ""
    width: parent.width
    text: root.title
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.Wrap
  }
  Flow {
    width: parent.width
    spacing: Style.space(4)
    Repeater {
      model: root.answers
      Button {
        required property var modelData
        objectName: root.name ? root.name + "-" + modelData.value : ""
        text: modelData.label
        bordered: true
        focusable: true
        selected: root.current === modelData.value
        onClicked: root.picked(modelData.value)
      }
    }
  }
  Hint { text: root.hint }
}
