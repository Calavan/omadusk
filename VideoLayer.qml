import QtQuick
import QtQuick.Effects
import QtMultimedia

// A moving wallpaper. Silent, because no audio output is attached. The still
// picture stays underneath and shows until, and unless, frames arrive.
Item {
  id: root

  property url source: ""
  property bool playing: true
  property real softness: 0
  property real rate: 1
  // It ends on the picture underneath, and makes way for it.
  property bool once: false
  property bool prompt: false   // there at once, for a curtain that opens on it
  property real from: 0         // where in it to begin, from 0 to 1
  property int arrive: 3500     // how long it takes to come up
  signal ended()
  signal covers()   // nothing behind it can be seen
  readonly property bool failed: player.error !== MediaPlayer.NoError
  readonly property bool seen: player.hasVideo && begun && player.position > first && !failed
  property bool begun: from === 0
  property int first: 0
  // How far through its scene it is; the last picture stands two seconds more.
  readonly property real share: player.duration > 2000 ? Math.min(1, player.position / (player.duration - 2000)) : 0
  readonly property int depart: from > 0 || arrive < 1000 ? Math.min(1800, (player.duration - first) / 2) : 1800
  // Not a frame yet, for whoever would rather begin with it.
  readonly property bool waiting: !seen && !failed && !leaving
  readonly property bool leaving: once && player.duration > 0 && player.position > player.duration - depart
  onFailedChanged: if (failed) ended()

  // It comes and goes softly: its first picture may be much darker.
  opacity: seen && !leaving ? 1 : 0
  Behavior on opacity { enabled: root.leaving || !root.prompt; NumberAnimation { duration: root.leaving ? root.depart - 100 : root.arrive; easing.type: Easing.InOutSine } }
  onOpacityChanged: { if (opacity === 0 && leaving) ended(); if (opacity === 1) covers() }

  MediaPlayer {
    id: player
    source: root.source
    videoOutput: output
    loops: root.once ? 1 : MediaPlayer.Infinite
    playbackRate: root.rate
    onMediaStatusChanged: {
      if (!root.begun && (mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferedMedia)) {
        root.first = Math.max(0, Math.min(root.from * duration, duration - 1000))
        position = root.first
        root.begun = true
      }
      if (root.once && mediaStatus === MediaPlayer.EndOfMedia) root.ended()
    }
    onSourceChanged: root.apply()
  }
  function apply() {
    if (!source.toString()) return
    if (playing) player.play()
    else player.pause()
  }
  onPlayingChanged: apply()
  Component.onCompleted: { apply(); if (opacity === 1) covers() }

  VideoOutput {
    id: output
    anchors.fill: parent
    fillMode: VideoOutput.PreserveAspectCrop
  }
  MultiEffect {
    anchors.fill: output
    source: output
    visible: root.softness > 0
    autoPaddingEnabled: false
    blurEnabled: true
    blur: root.softness
    blurMax: 128
    blurMultiplier: root.softness < 1 ? 0 : 1.25
  }
}
