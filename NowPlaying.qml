import QtQuick
import Quickshell.Services.Mpris
import "LookModel.js" as Model

// The song a media player reports. Read only: the lock cannot control players.
QtObject {
  readonly property var players: Mpris.players ? Mpris.players.values : []
  readonly property var player: {
    for (var i = 0; i < players.length; i++) {
      var candidate = players[i]
      // playerctld repeats what another player already reports.
      if (candidate && candidate.isPlaying && candidate.trackTitle && String(candidate.dbusName || "").indexOf("playerctld") === -1)
        return candidate
    }
    return null
  }
  readonly property var track: player ? {
    title: Model.cap(player.trackTitle, 120),
    artist: Model.cap(player.trackArtist, 120),
    art: Model.localArt(player.trackArtUrl)
  } : null
}
