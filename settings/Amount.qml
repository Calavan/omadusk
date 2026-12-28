import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// A slider with its number beside its name.
Column {
  id: root
  property string title: ""
  property real value: 0
  property real least: 0
  property real most: 100
  property real step: 5
  property string unit: "%"
  signal picked(real value)
  width: parent ? parent.width : 0
  spacing: Style.space(2)
  Item {
    width: parent.width
    height: name.implicitHeight
    Text {
      id: name
      textFormat: Text.PlainText
      text: root.title
      color: Commons.Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    Text {
      anchors.right: parent.right
      textFormat: Text.PlainText
      text: Commons.I18n.formatNumber(slider.dragging ? slider.liveValue : root.value) + root.unit
      color: Commons.Color.foreground
      opacity: 0.7
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
  }
  PanelSlider {
    id: slider
    objectName: "slider"
    width: parent.width
    height: Style.spacing.controlHeight
    trackColor: Util.alpha(Commons.Color.foreground, 0.2)
    minimum: root.least
    maximum: root.most
    step: root.step
    integer: true
    value: root.value
    onMoved: function(value) { root.picked(Math.round(value)) }
  }
}
