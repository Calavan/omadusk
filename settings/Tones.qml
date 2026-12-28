import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "../LookModel.js" as Model

// Reads the colors of a theme as a look keeps them.
Item {
  property var home: null   // the root, which the reader is made in
  property url base         // a file next to it, from where its imports are found
  readonly property string own: ownShell.text()

  // Omarchy's own reader of theme colors, once more and by itself: reading each
  // theme with the one the window is drawn with would redraw it every time,
  // which took seconds. Null if Omarchy has changed it so that this fails.
  property var reader: null
  FileView { id: readerFile; path: Quickshell.env("OMARCHY_PATH") + "/shell/Commons/Color.qml"; blockLoading: true; printErrors: false }
  FileView { id: ownShell; path: Quickshell.env("HOME") + "/.config/omarchy/shell.toml"; blockLoading: true; printErrors: false }
  function makeReader() {
    var code = readerFile.text(), alone = code.replace("pragma Singleton", "").replace("Style.applyShellValues(merged)", "")
      .replace('"BorderGeometry.js" as Geometry', '"Commons/BorderGeometry.js" as Geometry\nimport qs.Commons')
    if (/pragma Singleton|\bStyle\.[a-z]/.test(alone)) return null   // it would change the window again
    try {
      var made = Qt.createQmlObject(alone, home, base)
      made.loadUserShell(ownShell.text())
      return made
    } catch (e) { return null }
  }
  // A theme's colors as the look keeps them. Without a reader of its own they
  // are put on for an instant, and the window's own put straight back.
  function of(entry, current) {
    if (!entry || !entry.colors) return ""
    if (!reader) reader = makeReader() || Commons.Color
    var c = reader, mine = c === Commons.Color ? current : null
    c.loadColors(entry.colors); c.loadShell(entry.shell)
    var out = [c.background, c.foreground, c.accent, c.urgent, c.warning, c.lock.background, c.lock.text, c.lock.placeholder,
      c.lock.textError, c.lock.borderActive, c.lock.borderError, c.lock.selection]
    // A theme without one of them has its highlight color there.
    var hues = Model.hues(entry.colors)
    out = out.concat(Model.HUES.map(function(name) { return hues[name] ? Qt.color(hues[name]) : c.accent })).map(hex).join(" ")
    if (mine) { c.loadColors(mine.colors); c.loadShell(mine.shell) }
    return out
  }
  function hex(color) {
    return "#" + [color.a, color.r, color.g, color.b].map(function(v) { return ("0" + Math.round(v * 255).toString(16)).slice(-2) }).join("")
  }
}
