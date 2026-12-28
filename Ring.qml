import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons

// A ring that answers typing. It is told how many characters there are, which
// the field shows anyway, and nothing else about them.
Item {
  id: root
  // The colors: the desktop theme's, or those of the lock's own picture.
  property var tones: Commons.Color

  property int passwordLength: 0
  property bool checking: false
  property bool failed: false
  property bool awake: true
  property color accent: root.tones.accent
  property color track: root.accent
  readonly property color tint: failed ? root.tones.lock.textError : accent
  readonly property real thickness: Math.max(2, width * 0.014)

  Rectangle {
    anchors.fill: parent
    radius: width / 2
    color: "transparent"
    border.width: root.thickness
    border.color: Util.alpha(root.failed ? root.tint : root.track, root.passwordLength > 0 || root.checking || root.failed ? 0.4 : 0.22)
  }

  Shape {
    id: arc
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    rotation: root.passwordLength * 47
    Behavior on rotation {
      enabled: !root.checking
      NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic }
    }
    ShapePath {
      strokeColor: root.tint
      strokeWidth: root.thickness
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc {
        centerX: root.width / 2
        centerY: root.height / 2
        radiusX: (root.width - root.thickness) / 2
        radiusY: radiusX
        startAngle: -90
        sweepAngle: root.failed ? 360 : 70
      }
    }
    RotationAnimation on rotation {
      running: root.checking && root.awake && !Style.reduceMotion
      from: 0
      to: 360
      duration: 900
      loops: Animation.Infinite
    }
  }
}
