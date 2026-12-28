import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../LookModel.js" as Model

// Over the preview: point at a piece to see its name, click to change it, drag to
// move it, pull its corner to resize it. One mouse area does it all, because the
// pieces are drawn anew with every change.
Item {
  id: root
  property var page: null
  property var scene: null
  property real ratio: 1
  readonly property var app: page.app
  readonly property var areas: scene ? scene.areas().filter(function(a) { return a.part === "login" || Model.PARTS[a.part] !== undefined }) : []
  property string over: ""
  readonly property string chosen: page.piece
  property real guideX: -1
  property real guideY: -1

  function area(name) { return areas.find(function(a) { return a.part === name }) || null }
  function named(part) { return part === "login" ? "box" : part }
  // The smallest under the pointer, with a little to spare around thin ones.
  function hit(x, y) {
    for (var i = areas.length - 1; i >= 0; i--) {
      var a = areas[i], spare = Math.max(0, 14 - a.h * ratio) / 2 / ratio
      if (x >= a.x - spare && x <= a.x + a.w + spare && y >= a.y - spare && y <= a.y + a.h + spare) return named(a.part)
    }
    return ""
  }

  // Puts a piece with its corner at x, y, held by the edge or middle it is nearest to.
  function put(name, x, y, a, snap) {
    var W = scene.width, H = scene.height, u = scene.u, near = 1.1 * u
    guideX = guideY = -1
    if (snap) {
      var xs = [[8 * u, 0], [W / 2, 0.5], [W - 8 * u, 1]], ys = [[8 * u, 0], [H / 2, 0.5], [H - 8 * u, 1]]
      areas.forEach(function(o) { if (o.part !== name && o.part !== "cards" && o.w < W * 0.9) { xs.push([o.x, 0], [o.x + o.w / 2, 0.5], [o.x + o.w, 1]); ys.push([o.y + o.h / 2, 0.5]) } })
      var dx = near, dy = near, X = x, Y = y
      xs.forEach(function(g) { var d = Math.abs(x + a.w * g[1] - g[0]); if (d < dx) { dx = d; X = g[0] - a.w * g[1]; root.guideX = g[0] } })
      ys.forEach(function(g) { var d = Math.abs(y + a.h * g[1] - g[0]); if (d < dy) { dy = d; Y = g[0] - a.h * g[1]; root.guideY = g[0] } })
      x = X; y = Y
    }
    x = Math.max(0, Math.min(W - a.w, x)); y = Math.max(0, Math.min(H - a.h, y))
    if (a.pin) {
      var raw = scene.unseen(x, y)
      x = raw[0]; y = raw[1]
      a = { w: a.w / scene.pose.zoom, h: a.h / scene.pose.zoom }
    }
    var cx = (x + a.w / 2) / W, cy = (y + a.h / 2) / H
    var col = cx < 0.36 ? "left" : cx > 0.64 ? "right" : "center", row = cy < 0.36 ? "top" : cy > 0.64 ? "bottom" : "middle"
    function tidy(v, most) { return Math.max(-most, Math.min(most, Math.round(v * 100) / 100)) }
    app.setPart(name, { at: row + "-" + col,
      x: tidy((col === "left" ? x : col === "right" ? x + a.w - W : x - (W - a.w) / 2) / u, 200),
      y: tidy((row === "top" ? y : row === "bottom" ? y + a.h - H : y - (H - a.h) / 2) / u, 100) })
  }

  component Outline: Rectangle {
    property var on: null
    visible: !!on
    x: on ? Math.max(0, on.x * root.ratio - 4) : 0
    y: on ? Math.max(0, on.y * root.ratio - 4) : 0
    width: on ? Math.min(root.width - x, on.w * root.ratio + 8) : 0
    height: on ? Math.min(root.height - y, on.h * root.ratio + 8) : 0
    color: "transparent"
    border.color: Commons.Color.accent
  }
  Outline {
    id: hoverLine
    on: root.over && root.over !== root.chosen ? root.area(root.over) : null
    border.width: 1
  }
  Outline { id: chosenLine; on: root.chosen ? root.area(root.chosen) : null; border.width: 2 }
  Rectangle {
    readonly property var on: root.over ? root.area(root.over) : null
    visible: !!on && !mouse.pressed
    x: on ? Math.max(0, Math.min(root.width - width, on.x * root.ratio - 4)) : 0
    y: on ? (on.y * root.ratio - 4 - height >= 0 ? on.y * root.ratio - 4 - height : Math.min(root.height - height, (on.y + on.h) * root.ratio + 4)) : 0
    width: tag.implicitWidth + 12
    height: tag.implicitHeight + 6
    color: Commons.Color.accent
    Text { id: tag; anchors.centerIn: parent; textFormat: Text.PlainText; text: root.over ? root.app.words.t("piece." + root.over) : ""; color: Commons.Color.accent.hslLightness > 0.5 ? "#111111" : "#ffffff"; font.family: Style.font.family; font.pixelSize: Style.font.caption }
  }
  Rectangle { visible: root.guideX >= 0; x: Math.round(root.guideX * root.ratio); width: 1; height: parent.height; color: Commons.Color.accent }
  Rectangle { visible: root.guideY >= 0; y: Math.round(root.guideY * root.ratio); height: 1; width: parent.width; color: Commons.Color.accent }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    preventStealing: true
    property string held: ""
    property bool moving: false
    property var from: null
    property real fromX: 0
    property real fromY: 0
    cursorShape: moving ? Qt.ClosedHandCursor : root.over ? Qt.PointingHandCursor : Qt.ArrowCursor
    onExited: if (!pressed) root.over = ""
    onPressed: function(e) {
      root.forceActiveFocus()
      held = root.hit(e.x / root.ratio, e.y / root.ratio)
      from = held ? root.area(held) : null
      fromX = e.x; fromY = e.y
      moving = false
    }
    onPositionChanged: function(e) {
      if (!pressed) { root.over = root.hit(e.x / root.ratio, e.y / root.ratio); return }
      if (!from || held === "cards") return
      if (!moving && Math.abs(e.x - fromX) + Math.abs(e.y - fromY) < 6) return
      moving = true
      next = [e.x, e.y, !(e.modifiers & Qt.ShiftModifier)]
    }
    // A mouse tells of its way far more often than the preview can be drawn.
    property var next: null
    function follow() {
      if (!next || !from) return
      var to = next
      next = null
      root.put(held, from.x + (to[0] - fromX) / root.ratio, from.y + (to[1] - fromY) / root.ratio, from, to[2])
      root.app.holding = true
    }
    FrameAnimation { running: mouse.moving; onTriggered: mouse.follow() }
    onReleased: {
      follow()
      if (!moving) root.page.piece = held || "background"
      else root.page.piece = held
      done()
    }
    onCanceled: done()
    function done() { moving = false; next = null; root.app.holding = false; root.guideX = root.guideY = -1 }
  }
  Rectangle {
    id: corner
    objectName: "corner"
    readonly property var on: root.chosen && root.chosen !== "cards" ? root.area(root.chosen) : null
    visible: !!on
    width: 13; height: 13
    x: Math.min(root.width - width, chosenLine.x + chosenLine.width - 7)
    y: Math.min(root.height - height, chosenLine.y + chosenLine.height - 7)
    color: Commons.Color.accent
    border.width: 1
    border.color: Commons.Color.background
    MouseArea {
      anchors.fill: parent
      anchors.margins: -5
      preventStealing: true
      cursorShape: Qt.SizeFDiagCursor
      property real scaleWas: 1
      property real size: 1
      property real startX: 0
      property real startY: 0
      onPressed: function(e) {
        var at = mapToItem(root, e.x, e.y), one = root.app.parts[root.chosen]
        startX = at.x; startY = at.y
        scaleWas = one && one.scale ? one.scale : 1
        size = (corner.on.w + corner.on.h) * root.ratio
      }
      onPositionChanged: function(e) {
        var at = mapToItem(root, e.x, e.y)
        var next = scaleWas * (size + (at.x - startX) + (at.y - startY)) / size
        root.app.setPart(root.chosen, { scale: Math.max(0.3, Math.min(3, Math.round(next * 50) / 50)) })
        root.app.holding = true
      }
      onReleased: root.app.holding = false
      onCanceled: root.app.holding = false
    }
  }
  function nudge(x, y) {
    var a = chosen && chosen !== "cards" ? area(chosen) : null
    if (a) put(chosen, a.x + x * scene.u / 2, a.y + y * scene.u / 2, a, false)
  }
  Keys.onLeftPressed: nudge(-1, 0)
  Keys.onRightPressed: nudge(1, 0)
  Keys.onUpPressed: nudge(0, -1)
  Keys.onDownPressed: nudge(0, 1)
  Keys.onDeletePressed: if (chosen && chosen !== "box" && area(chosen)) { app.showPart(chosen, false); page.piece = "" }
}
