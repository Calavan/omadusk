import QtQuick
import "LookModel.js" as Model

// The time spelled out by lighting words in a square of letters, to five minutes.
Grid {
  id: root
  property int hours: 0
  property int minutes: 0
  property real size: 400
  property string family: ""
  property int weight: 500
  property var axes: ({})
  property color on: "white"
  property color name: on
  property color off: "gray"
  readonly property var time: Model.spoken(hours, minutes)
  readonly property var lit: Model.lettersLit(time.part, time.hour)
  columns: 11
  Repeater {
    model: 110
    Text {
      required property int index
      readonly property int state: root.lit[index] || 0
      textFormat: Text.PlainText
      renderTypeQuality: Text.VeryHighRenderTypeQuality
      style: Text.Raised; styleColor: "transparent"
      width: root.size / 11
      height: root.size / 10
      text: Model.LETTERS.charAt(index)
      color: state === 2 ? root.name : state === 1 ? root.on : root.off
      font.family: root.family
      font.weight: root.weight
      font.variableAxes: root.axes
      font.pixelSize: Math.max(1, Math.round(root.size / 15))
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
    }
  }
}
