import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The four things to do below a preview, the same on both pages, with a line
// that says what the open one is for.
Column {
  id: root
  property var app: null
  property string prefix: ""
  property string shelf: ""
  property string about: ""
  property int kept: 0
  default property alias tools: more.data
  signal chosen(string shelf)
  spacing: Style.space(6)
  Flow {
    width: parent.width
    spacing: Style.space(6)
    Repeater {
      model: ["ready", "picture", "style", "mine"]
      Button {
        required property string modelData
        objectName: root.prefix + "shelf-" + modelData
        text: root.app.words.t("shelf." + modelData) + (modelData === "mine" && root.kept ? " (" + root.kept + ")" : "")
        iconText: ({ ready: "󰓎", picture: "󰋩", style: "󰏘", mine: "󰃀" })[modelData]
        bordered: true
        focusable: true
        selected: root.shelf === modelData
        onClicked: root.chosen(modelData)
      }
    }
    Item { width: Style.space(8); height: 1 }
    Row { id: more; spacing: Style.space(6) }
  }
  Hint { text: root.about }
}
