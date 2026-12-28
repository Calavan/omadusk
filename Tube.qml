import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.Commons
import "Designs.js" as Designs

// One digit alight inside a glass tube. Without a digit, the two dots between.
Item {
  id: root
  property string digit: "0"
  property string old: digit
  property real size: 100
  property var cast: Designs.face("sans")
  property color glow: "orange"
  readonly property bool colon: digit === ""
  readonly property color core: Qt.lighter(Qt.hsla(glow.hslHue, Math.max(0.55, glow.hslSaturation), 0.72, 1), 1.12)
  width: Math.round(size * (colon ? 0.2 : 0.78))
  height: Math.round(size * 1.62)

  Repeater {
    model: root.colon ? 2 : 0
    Item {
      required property int index
      width: root.size * 0.09; height: width
      x: (root.width - width) / 2
      y: root.height * (index ? 0.58 : 0.38)
      Rectangle { id: bead; anchors.fill: parent; radius: width / 2; color: root.core }
      MultiEffect { anchors.fill: bead; source: bead; z: -1; blurEnabled: true; blur: 1; blurMax: 48; colorization: 1; colorizationColor: root.glow; scale: 1.6 }
    }
  }

  Item {
    anchors.fill: parent
    visible: !root.colon
    // The light it throws on the air around it.
    Rectangle {
      id: air
      anchors.centerIn: parent
      width: root.size * 0.5; height: root.size * 0.9
      radius: width / 2
      color: root.glow
      visible: false
    }
    MultiEffect { anchors.fill: air; source: air; blurEnabled: true; blur: 1; blurMax: 64; opacity: 0.10; scale: 1.5 }

    Rectangle {
      id: glass
      width: parent.width
      height: root.size * 1.36
      radius: width * 0.46
      border.width: Math.max(1, root.size * 0.008)
      border.color: Util.alpha("#ffffff", 0.2)
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: Util.alpha("#ffffff", 0.13) }
        GradientStop { position: 0.16; color: Util.alpha("#ffffff", 0.03) }
        GradientStop { position: 0.6; color: Util.alpha(root.glow, 0.05) }
        GradientStop { position: 0.88; color: Util.alpha("#ffffff", 0.04) }
        GradientStop { position: 1; color: Util.alpha("#ffffff", 0.15) }
      }
      // The fine grid in front of the digits.
      Repeater {
        model: 9
        Rectangle {
          required property int index
          x: glass.width * 0.1; width: glass.width * 0.8; height: 1
          y: glass.height * (0.17 + index * 0.085)
          color: Util.alpha("#ffffff", 0.055)
        }
      }
      // The digits that are off, one behind another.
      Repeater {
        model: ["8", "3", "0"]
        Text {
          required property string modelData
          required property int index
          textFormat: Text.PlainText
          renderTypeQuality: Text.VeryHighRenderTypeQuality
          style: Text.Raised; styleColor: "transparent"
          anchors.centerIn: parent
          anchors.verticalCenterOffset: root.size * 0.05
          anchors.horizontalCenterOffset: (index - 1) * root.size * 0.008
          text: modelData
          font.family: root.cast.family || Style.font.family; font.variableAxes: Designs.axes(root.cast, 150, root.size); font.pixelSize: root.size * 0.88
          color: Util.alpha("#ffffff", 0.03)
        }
      }
      Text {
        id: lit
        textFormat: Text.PlainText
        renderTypeQuality: Text.VeryHighRenderTypeQuality
        style: Text.Raised; styleColor: "transparent"
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.size * 0.05
        text: root.digit
        font.family: root.cast.family || Style.font.family; font.variableAxes: Designs.axes(root.cast, 260, root.size); font.pixelSize: root.size * 0.88
        color: root.core
      }
      MultiEffect { anchors.fill: lit; source: lit; z: -1; blurEnabled: true; blur: 1; blurMax: 40; colorization: 1; colorizationColor: root.glow; opacity: 0.75 }
      MultiEffect { anchors.fill: lit; source: lit; z: -1; blurEnabled: true; blur: 0.6; blurMax: 20; colorization: 1; colorizationColor: root.glow }
      // A highlight down the glass, and the sealed tip.
      Rectangle { x: glass.width * 0.11; y: glass.height * 0.16; width: Math.max(1, glass.width * 0.035); height: glass.height * 0.56; radius: width / 2; color: Util.alpha("#ffffff", 0.2) }
    }
    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -root.size * 0.045; width: root.size * 0.05; height: root.size * 0.07; radius: width / 2; color: Util.alpha("#ffffff", 0.2) }
    // The socket.
    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      y: root.size * 1.27
      width: parent.width * 0.94; height: root.size * 0.24
      radius: root.size * 0.04
      gradient: Gradient {
        GradientStop { position: 0; color: "#2b2622" }
        GradientStop { position: 0.12; color: Qt.tint("#3a332d", Util.alpha(root.glow, 0.25)) }
        GradientStop { position: 1; color: "#0e0c0b" }
      }
    }
  }
}
