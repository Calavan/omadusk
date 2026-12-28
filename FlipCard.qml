import QtQuick
import qs.Commons
import qs.Commons as Commons

// One digit of a flip clock: the top half falls and shows the next digit.
Item {
  id: card
  // The colors: the desktop theme's, or those of the lock's own picture.
  property var tones: Commons.Color

  property string value: ""
  property string shown: ""
  property string old: ""
  property real turn: 1
  property color color: card.tones.lock.text
  property string family: Style.font.family
  property int weight: Font.DemiBold
  property var axes: ({})
  property real size: 96

  readonly property bool pale: color.hslLightness < 0.5
  readonly property color paper: color.hslLightness < 0.5 ? Qt.tint("#e9e7e2", Util.alpha(tones.background, tones.background.hslLightness > 0.5 ? 0.35 : 0)) : Qt.tint("#17181b", Util.alpha(tones.background, tones.background.hslLightness < 0.5 ? 0.35 : 0))
  width: Math.round(size * 0.82)
  height: Math.round(size * 1.24 / 2) * 2

  onValueChanged: {
    old = shown
    shown = value
    if (old !== "" && !Style.reduceMotion) fall.restart()
  }
  Component.onCompleted: { fall.stop(); old = shown = value; turn = 1 }
  NumberAnimation { id: fall; target: card; property: "turn"; from: 0; to: 1; duration: 520; easing.type: Easing.InOutQuad }

  component Half: Item {
    id: half
    property bool upper: true
    property string text: ""
    y: upper ? 0 : card.height / 2
    width: card.width
    height: card.height / 2
    clip: true
    Rectangle {
      y: half.upper ? 0 : -card.height / 2
      width: card.width
      height: card.height
      radius: Math.round(card.size * 0.09)
      // Lit from above: each flap is lighter at its top, and the lower one, which
      // lies in the shade of the fold, darker.
      gradient: Gradient {
        GradientStop { position: 0; color: card.pale ? Qt.lighter(card.paper, 1.06) : Qt.lighter(card.paper, 1.55) }
        GradientStop { position: 0.499; color: card.pale ? card.paper : Qt.lighter(card.paper, 1.2) }
        GradientStop { position: 0.5; color: Qt.darker(card.paper, card.pale ? 1.07 : 1.12) }
        GradientStop { position: 1; color: card.pale ? Qt.darker(card.paper, 1.03) : Qt.lighter(card.paper, 1.1) }
      }
      Text {
        textFormat: Text.PlainText
        renderTypeQuality: Text.VeryHighRenderTypeQuality
        style: Text.Raised; styleColor: "transparent"
        anchors.centerIn: parent
        text: half.text
        color: card.color
        font.family: card.family
        font.pixelSize: Math.round(card.size * 1.2)
        font.weight: card.weight
        font.variableAxes: card.axes
      }
    }
  }

  Half { text: card.shown }
  Half { upper: false; text: card.turn < 1 ? card.old : card.shown }
  Half {
    text: card.old
    visible: card.turn < 0.5
    transform: Rotation { origin.x: card.width / 2; origin.y: card.height / 2; axis { x: 1; y: 0; z: 0 } angle: -180 * card.turn }
  }
  Half {
    upper: false
    text: card.shown
    visible: card.turn >= 0.5 && card.turn < 1
    transform: Rotation { origin.x: card.width / 2; origin.y: 0; axis { x: 1; y: 0; z: 0 } angle: 180 * (1 - card.turn) }
  }
  Rectangle { width: parent.width; height: Math.max(1, Math.round(card.size * 0.018)); y: Math.round((parent.height - height) / 2); color: Util.alpha(card.tones.background, 0.9) }
}
