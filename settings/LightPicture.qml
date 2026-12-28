import QtQuick
import qs.Commons

// A wallpaper, small: from its light copy, which is made if there is none yet.
Image {
  property var app: null
  property string path: ""
  property int pixels: 480
  readonly property string light: path ? app.light[path] || "" : ""
  function ask() { if (path && !light) app.wantLight(path) }
  onPathChanged: ask()
  onLightChanged: ask()
  Component.onCompleted: ask()
  anchors.fill: parent
  source: light ? Util.fileUrl(light) : ""
  sourceSize: Qt.size(pixels, Math.round(pixels * app.screenHeight / app.screenWidth))
  fillMode: Image.PreserveAspectCrop
  asynchronous: true
  retainWhileLoading: true
}
