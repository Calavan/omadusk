import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "LookModel.js" as Look

// Everything the lock and the screensaver draw: the picture, its movement and
// animation, and the design on top. The password field is not here but in
// LockView.qml, which draws it above this and says only how many characters
// there are. Nothing in here takes clicks or keys.
Rectangle {
  id: root

  property string backgroundPath: ""
  property string videoPosterPath: ""
  property int backgroundVersion: 0
  property string backgroundVersionPrefix: "v"
  property size wallpaperDecodeSize: Qt.size(0, 0)
  property bool loadBackground: true
  property bool displayAwake: true
  // A preview in the app shows a lighter copy of the picture.
  property bool preview: false
  function shown(path) { return preview && look && look.lighter ? look.lighter(path) : path }

  // What the lock says about itself.
  property int typed: 0             // how many characters
  property bool checking: false
  property bool failed: false
  property real noticeHeight: 0

  // The chosen look, or null for the stock one.
  property var look: null
  // Set only once the layout has loaded whole. Until then, and if it fails,
  // every value below is Omarchy's own.
  readonly property var scene: sceneLoader.status === Loader.Ready ? sceneLoader.item : null
  readonly property real softness: scene ? scene.values.blur / 100 : 1

  // The lock's own picture and colors, or the desktop's.
  readonly property var tones: look && look.tones ? look.tones : Commons.Color
  readonly property string picture: look && look.picture ? look.picture : backgroundPath
  readonly property bool ownPicture: picture !== backgroundPath
  // What an animation left behind, once it has gone away from the picture.
  readonly property bool elsewhere: !!look && !!look.standing && look.standing !== picture && !dawn.covering
  readonly property string standing: elsewhere ? look.standing : picture
  readonly property var pose: scene && look && look.pose ? look.pose : ({ zoom: 1, x: 0, y: 0 })
  readonly property bool moves: !!scene && !!look && look.moves === true
  // For the screensaver, which stays black until there is something to see.
  readonly property bool drawn: !!scene && (scene.design.scene !== "wallpaper" || (wallpaper.ready || wallpaper.failed) && !look.expecting && !(film.active && film.item && film.item.waiting))

  // A video wallpaper shows its still poster: nothing plays behind the lock.
  readonly property bool video: !ownPicture && Util.isVideoPath(root.backgroundPath)

  // How the design wants the password field to look, for LockView. A null box
  // is Omarchy's own. It is always whole and on screen, whatever a design asks.
  readonly property var box: scene && scene.box ? scene.box : null
  readonly property int fieldWidth: scene ? Math.max(240, Math.min(box ? Math.max(240, width - 32) : 600, scene.fieldWidth || 381)) : 381
  readonly property int fieldHeight: box ? scene.fieldHeight : 67
  readonly property real fieldX: Look.place(scene ? scene.fieldX : NaN, fieldWidth, width, Math.floor((width - fieldWidth) / 2))
  readonly property real fieldY: Look.place(scene ? scene.fieldY : NaN, fieldHeight, height, Math.floor((height - fieldHeight) / 2))
  function border(thickness) {
    var theme = Border.surfaceSpec("lock", "border-active", tones.lock.borderActive, thickness, "border-alpha")
    if (failed && !box && !ownPicture) return Border.surfaceSpec("lock", "border-error", tones.lock.borderError, thickness, "border-alpha")
    if (box) return { color: box.line, widths: { top: box.widths[0], right: box.widths[1], bottom: box.widths[2], left: box.widths[3] }, gradient: null }
    if (scene && scene.values.accent !== "accent") return { color: scene.accent, widths: theme.widths, gradient: null }
    return ownPicture ? { color: failed ? tones.lock.borderError : tones.lock.borderActive, widths: theme.widths, gradient: null } : theme
  }

  // A scene that has wound down winds up again when someone types.
  onTypedChanged: if (typed > 0 && scene && look && look.wake) look.wake(look.there || !!film.item && film.item.seen)

  color: tones.background

  // The wallpaper as one picture, so that water can bend all of it.
  Item {
    anchors.fill: parent
    // More or less color and contrast.
    readonly property real vivid: root.scene ? root.scene.values.vivid : 100
    readonly property real contrast: root.scene ? root.scene.values.contrast : 100
    layer.enabled: vivid !== 100 || contrast !== 100
    layer.effect: MultiEffect { saturation: (root.scene.values.vivid - 100) / 100; contrast: (root.scene.values.contrast - 100) / 100 }
    Item {
      id: backdrop
      anchors.fill: parent
      readonly property bool water: !!root.scene && root.scene.values.effect === "water" && !Style.reduceMotion
      layer.enabled: water
      layer.effect: ShaderEffect {
        id: ripple
        property var source
        property real time: 0
        readonly property real aspect: width / Math.max(1, height)
        fragmentShader: Qt.resolvedUrl("shaders/water.frag.qsb")
        NumberAnimation on time { from: 0; to: 3600; duration: 3600000; loops: Animation.Infinite; paused: running && !root.displayAwake }
      }

      BackgroundMedia {
        id: wallpaper
        objectName: "lockWallpaper"
        anchors.fill: parent
        path: root.loadBackground ? (root.video ? root.videoPosterPath : root.shown(root.standing)) : ""
        version: root.ownPicture || root.elsewhere ? 0 : root.backgroundVersion
        versionPrefix: root.ownPicture || root.elsewhere ? "v" : root.backgroundVersionPrefix
        // Decode only once sized, at the lock's own size: an unsized first
        // request decoded the file at its native resolution, then again once
        // sized. That size is what the lock service keeps decoded ahead of the
        // lock, so the first frame has the wallpaper.
        cached: true
        constrainDecode: true
        decodeSize: !root.ownPicture && root.wallpaperDecodeSize.width > 0 && root.wallpaperDecodeSize.height > 0
          ? root.wallpaperDecodeSize
          : Qt.size(width, height)
      }

      MultiEffect {
        anchors.fill: wallpaper
        source: wallpaper
        autoPaddingEnabled: false
        blurEnabled: root.loadBackground && wallpaper.ready && root.softness > 0
        blur: root.softness
        blurMax: 128
        // The extra spread leaves a faint hatch pattern at partial strength.
        blurMultiplier: root.softness < 1 ? 0 : 1.25
        contrast: root.softness > 0 ? -0.08 : 0
        // The picture moves as Look.qml says.
        scale: root.pose.zoom
        transform: Translate { x: backdrop.shiftX; y: backdrop.shiftY }
      }
      readonly property real shiftX: width * (root.pose.zoom - 1) / 2 * root.pose.x
      readonly property real shiftY: height * (root.pose.zoom - 1) / 2 * root.pose.y

      // The same picture in the detail that moving closer needs. Until it is
      // ready nothing moves, so the change cannot be seen.
      Image {
        id: sharp
        anchors.fill: parent
        readonly property bool wanted: !root.preview && root.moves && root.loadBackground && !root.video && root.softness < 0.2 && width > 0
        readonly property bool soft: root.softness > 0
        visible: status === Image.Ready && !soft
        source: wanted ? Util.fileUrl(root.standing) + "?sharp=" + (root.ownPicture || root.elsewhere ? 0 : root.backgroundVersion) : ""
        sourceSize: Qt.size(Math.round(width * 1.28), Math.round(height * 1.28))
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        mipmap: true
        scale: root.pose.zoom
        transform: Translate { x: backdrop.shiftX; y: backdrop.shiftY }
      }
      readonly property real room: !root.moves || !root.loadBackground ? 0
        // As much as the wallpaper itself will have, which the light copy cannot tell.
        : root.preview && root.look.map && root.look.map.size && root.softness < 0.2 ? (wallpaper.ready ? Look.mostZoom(Math.min(root.look.map.size[0] / width, root.look.map.size[1] / height), 1) : 0)
        : sharp.wanted ? (sharp.status === Image.Ready ? Look.mostZoom(Math.min(sharp.implicitWidth / width, sharp.implicitHeight / height), 1) : sharp.status === Image.Error ? 1.12 : 0)
        : wallpaper.ready ? 1.28 : 0
      onRoomChanged: settle()
      Component.onCompleted: settle()
      function settle() { if (room > 0 && root.look && root.look.settled) root.look.settled(room) }
      Connections { target: root.moves ? root.look : null; ignoreUnknownSignals: true; function onMostChanged() { Qt.callLater(backdrop.settle) } }
      Binding { target: root.look; when: !!root.look && root.look.asleep !== undefined; property: "asleep"; value: !root.displayAwake }

      Loader {
        id: film
        anchors.fill: parent
        enabled: false
        // A video wallpaper plays itself; a still one can have a clip from its theme.
        readonly property string movie: !root.look ? "" : root.video ? root.backgroundPath : root.look.movie
        active: movie !== "" && root.loadBackground && root.displayAwake && !!root.scene && root.scene.values.video && (root.video || !root.look.played && !dawn.covering)
        source: "VideoLayer.qml"
        // Woken halfway, it begins again, so the picture it begins with is back too.
        onActiveChanged: if (active && root.look && !root.look.played && root.look.there) root.look.there = false
        onLoaded: {
          item.softness = Qt.binding(function() { return root.softness })
          item.rate = Qt.binding(function() { return root.video && root.scene ? Look.videoRate(root.scene.values) : 1 })
          item.once = !root.video && !root.look.repeats
          item.prompt = root.look.saver === true
          item.playing = Qt.binding(function() { return !dawn.active })
          item.source = Qt.binding(function() { return Util.fileUrl(movie) })
        }
        Connections { target: film.item; ignoreUnknownSignals: true; function onCovers() { if (root.look && root.look.ending) root.look.there = true } function onEnded() { if (root.look && root.look.played === false && !dawn.active) root.look.played = true } }
      }

      Loader {
        id: dawn
        anchors.fill: parent
        enabled: false
        property bool covering: false
        property bool done: false
        readonly property bool woken: !!root.look && root.look.woken === true
        onWokenChanged: { covering = false; done = false }
        active: woken && root.look.rising && !done && root.displayAwake
        source: "VideoLayer.qml"
        scale: root.pose.zoom
        transform: Translate { x: backdrop.shiftX; y: backdrop.shiftY }
        onLoaded: {
          item.softness = Qt.binding(function() { return root.softness })
          item.once = true
          item.arrive = 400
          item.from = film.item ? 1 - film.item.share : 0
          item.source = Util.fileUrl(root.look.rise)
        }
        Connections {
          target: dawn.item
          ignoreUnknownSignals: true
          function onCovers() { dawn.covering = true }
          function onEnded() { dawn.done = true; if (root.look && root.look.rising) root.look.risen() }
        }
      }

    }
  }

  // Toward the theme's own background, so text stays readable on light themes too.
  Rectangle {
    anchors.fill: parent
    visible: !!root.scene
    color: root.scene ? root.scene.veilColor : root.tones.background
    opacity: root.scene ? root.scene.dimmed : 0
  }

  // Disabled items take no clicks or keys.
  Loader {
    id: sceneLoader
    anchors.fill: parent
    enabled: false
    active: !!root.look
    // The first look it gets stays bound, so a change to it changes the scene in place.
    onActiveChanged: give()
    Component.onCompleted: give()
    function give() { if (active && source == "") setSource("Stage.qml", { look: Qt.binding(function() { return root.look }) }) }
    onLoaded: {
      if ("wallpaper" in item) {
        item.wallpaper = wallpaper
        item.pose = Qt.binding(function() { return root.pose })
      }
      item.passwordLength = Qt.binding(function() { return root.typed })
      item.checking = Qt.binding(function() { return root.checking })
      item.failed = Qt.binding(function() { return root.failed })
      item.awake = Qt.binding(function() { return root.displayAwake })
      item.noticeHeight = Qt.binding(function() { return root.noticeHeight })
    }
  }
}
