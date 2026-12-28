import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "LookModel.js" as Model
import "Designs.js" as Designs
import "Backdrop.js" as Backdrop

// Draws the look: one design from Designs.js with what was changed about it. No
// clicks, no keys, only the number of characters typed, and a place for the
// password field, which LockView.qml draws above all of this. If this file fails,
// the stock lock is what is left.
Item {
  id: root

  property var look: null
  property int passwordLength: 0
  property bool checking: false
  property bool failed: false
  property bool awake: true
  property real noticeHeight: 0
  // The picture behind this, and where it has moved to, for the glass.
  property Item wallpaper: null
  property var pose: ({ zoom: 1, x: 0, y: 0 })
  readonly property var tones: look && look.tones ? look.tones : Commons.Color

  readonly property var values: look.values
  readonly property var design: Designs.compose(values, turned)
  // What the picture shows, or null: then all is as the theme and design say.
  readonly property var map: look.map && drawnFor.scene === "wallpaper" ? look.map : null
  // The one an animation leaves it for, if it does.
  readonly property var lastMap: map && look.lastMap ? look.lastMap : null
  function pale(map) { return map.cells.reduce(function(s, c) { return s + Backdrop.lab(c)[0] }, 0) / map.cells.length }
  readonly property var drawnFor: Designs.compose(values)
  // The other way round when the clock would hide what the picture is about.
  readonly property bool turned: {
    if (values.mirror === "yes" || values.mirror === "no") return values.mirror === "yes"
    var h = Designs.headline(drawnFor)
    if (!h || !map || Designs.moved(values)) return false
    var u = Math.min(height / 100, width / drawnFor.span), w = h.w * u, high = h.h * u, v = h.at.split("-")
    var y = (v[0] === "top" ? 0 : v[0] === "bottom" ? height - high : (height - high) / 2) + h.y * u, left = Math.abs(h.x) * u, right = width - left - w
    if (!(width > 0) || right - left < w * 0.6) return false
    var here = Backdrop.busy(map, width, height, v[1] === "left" ? left : right, y, w, high)
    return here > 0.2 && Backdrop.busy(map, width, height, v[1] === "left" ? right : left, y, w, high) < here * 0.72
  }
  readonly property var parts: values.parts || ({})
  readonly property real u: Math.min(height / 100, width / design.span)

  // The drawn scenes are dark whatever the theme, so a light theme's dark text
  // would vanish on them: there the two swap places.
  readonly property bool night: ["horizon", "city", "glow", "space", "sunset"].indexOf(design.scene) !== -1
  // So it is with a dark picture under a light theme, and the reverse.
  readonly property bool swap: {
    var pale = root.tones.background.hslLightness > 0.5
    if (night || dusk) return pale
    if (!map) return false
    // The last one counts double: it stays.
    var mean = lastMap ? (root.pale(map) + 2 * root.pale(lastMap)) / 3 : root.pale(map)
    return pale ? mean < 0.45 : mean > 0.84
  }
  // A neon sign is something for the dark: on a pale picture it turns the lights
  // down, which LockView does.
  readonly property bool lamp: design.pieces.some(function(p) { return p.kind === "clock" && p.style === "neon" })
  readonly property real glare: map ? pale(map) : 0
  readonly property bool dusk: lamp && glare > 0.6
  readonly property color veilColor: dusk ? (tones.background.hslLightness > 0.5 ? Qt.darker(tones.foreground, tones.foreground.hslLightness > 0.2 ? 2.4 : 1) : tones.background) : tones.background
  readonly property real dimmed: dusk ? Math.max(68, values.dim) / 100 : lamp && design.scene === "wallpaper" ? Math.max(52, values.dim) / 100 : values.dim / 100
  readonly property color base: swap ? root.tones.foreground : root.tones.background
  // Off-white or near-black with a breath of the picture's own color: a theme's
  // gray text looks dull and foreign on a photograph. Drawn scenes lend theirs.
  readonly property color ink: {
    var plain = swap ? root.tones.background : root.tones.lock.text
    var c = Backdrop.ink(trio(plain), values.vivid === 0 ? [] : map ? map.cells : [trio(accent)])
    return Qt.rgba(c[0], c[1], c[2], 1)
  }
  function hue(name) { return look.hues && look.hues[name] ? Qt.color(look.hues[name]) : root.tones.accent }
  readonly property color accent: values.accent.charAt(0) === "#" ? values.accent
    : Model.HUES.indexOf(values.accent) !== -1 ? hue(values.accent)
    : values.accent === "foreground" ? root.tones.foreground
    : values.accent === "urgent" ? root.tones.urgent
    : values.accent === "warning" ? root.tones.warning : root.tones.accent
  readonly property bool dark: base.hslLightness < 0.5
  readonly property var dateLocale: Qt.locale(Commons.I18n.formatLocale)
  readonly property bool moves: awake && !Style.reduceMotion

  // ---- The password field, for LockView ----

  readonly property var spec: design.box
  readonly property real grown: spec.look.scale || 1
  readonly property real fieldWidth: Math.max(240, spec.w * u * grown * (spec.look.wide || 1))
  readonly property real fieldHeight: Math.max(36, Math.min(160, spec.h * u * grown))
  readonly property var spot: spec.placed || spec
  readonly property real fieldX: along(spot.at, spot.x, fieldWidth)
  readonly property real fieldY: down(spot.at, spot.y, fieldHeight + noticeHeight)
  readonly property var box: {
    var o = spec.look, style = spec.style
    var main = o.color ? tint(o.color) : accent
    var line = failed ? root.tones.lock.textError : main
    var thin = Math.max(1, Math.round(0.14 * u)), firm = Math.max(2, Math.round(0.3 * u))
    var out = { fill: "transparent", line: line, widths: [0, 0, 0, 0], radius: 0, left: false, font: family("sans"), quiet: false, ink: tint(spec.ink), size: Math.round(fieldHeight * 0.36) }
    function around(n) { return [n, n, n, n] }
    if (style === "underline") { out.widths = [0, 0, firm, 0]; out.left = true }
    else if (style === "pill") { out.fill = Util.alpha(base, 0.42); out.line = failed || o.color ? line : Util.alpha(ink, 0.45); out.widths = around(thin); out.radius = fieldHeight / 2 }
    else if (style === "glass") { out.line = failed || o.color ? line : Util.alpha(ink, 0.28); out.widths = around(thin); out.radius = 2.4 * u }
    else if (style === "frame") { out.fill = Util.alpha(base, 0.55); out.widths = around(thin); out.radius = 0.8 * u }
    else if (style === "solid") { out.fill = main; out.line = line; out.radius = 1.2 * u; out.ink = main.hslLightness > 0.55 ? "#111111" : "#ffffff" }
    else if (style === "terminal") { out.left = true; out.font = Style.font.family; out.size = Math.round(2.5 * u * grown) }
    else if (style === "stock") { out.fill = root.tones.lock.background; out.line = failed ? root.tones.lock.borderError : o.color || values.accent !== "accent" ? main : root.tones.lock.borderActive
      out.widths = around(3); out.radius = Style.cornerRadius; out.ink = root.tones.lock.text; out.font = Style.font.family }
    else if (style === "hidden") out.quiet = true
    if (spec.round >= 0) out.radius = spec.round * u
    if (o.round !== undefined) out.radius = Math.min(fieldHeight / 2, o.round / 100 * fieldHeight)
    if (o.fill !== undefined) out.fill = Util.alpha(style === "solid" ? main : base, o.fill / 100)
    if (o.line !== undefined) { var n = Math.round(o.line * 0.14 * u); out.widths = style === "underline" ? [0, 0, n, 0] : around(n) }
    if (map) {
      var under = style === "glass" ? Util.alpha(base, dark ? 0.44 : 0.55) : out.fill
      var there = behind(fieldX, fieldY, fieldWidth, fieldHeight, under.a !== undefined ? under : null)
      if (style !== "solid" && style !== "stock") out.ink = clear(out.ink, spec.ink, there, true)
      if (style === "underline" && !failed) out.line = clear(line, o.color || "accent", behind(fieldX, fieldY, fieldWidth, fieldHeight), true)
    }
    if (o.align) out.left = o.align === "left"
    out.font = values.font ? family(values.font) : out.font
    out.axes = out.font === Style.font.family ? ({}) : Designs.axes(Designs.face(values.font || "sans"), 450, out.size)
    out.mark = o.mark || "●"
    out.words = o.words !== undefined ? o.words : style === "terminal" ? "_" : null
    out.shown = o.opacity ? o.opacity / 100 : 1
    return out
  }

  function family(name) { return Designs.face(values.font || name).family || Style.font.family }
  function along(at, x, w) {
    var side = at.split("-")[1]
    return Math.round((side === "left" ? 0 : side === "right" ? width - w : (width - w) / 2) + x * u)
  }
  function down(at, y, h) {
    var side = at.split("-")[0]
    return Math.round((side === "top" ? 0 : side === "bottom" ? height - h : (height - h) / 2) + y * u)
  }
  function tint(name) {
    if (name.charAt(0) === "#" || name === "white" || name === "black") return Qt.color(name)
    if (Model.HUES.indexOf(name) !== -1) return hue(name)
    return name === "accent" ? accent : name === "soft" ? Util.alpha(ink, 0.85) : name === "urgent" ? tones.urgent : name === "warning" ? tones.warning : ink
  }

  // ---- Readable on this very picture ----

  // The colors behind a place, with everything between them and the words.
  function behind(x, y, w, h, fill, unveiled) {
    if (!map || !(w > 0) || !(h > 0)) return []
    if (sheeted && fill !== undefined) return [trio(sheet)]
    var dim = dimmed, back = trio(veilColor), under = trio(base), mid = (x + w / 2) / Math.max(1, width), low = (y + h / 2) / Math.max(1, height), shade = 0
    if (!unveiled) shade = design.shade === "left" ? 0.82 * Math.max(0, 1 - mid / 0.6) : design.shade === "right" ? 0.82 * Math.max(0, 1 - (1 - mid) / 0.6)
      : design.shade === "bottom" ? 0.85 * Math.max(0, 1 - (1 - low) / 0.62) : design.shade === "top" ? 0.85 * Math.max(0, 1 - low / 0.62) : 0
    var gray = 1 - Math.min(1, values.vivid / 100)
    var cells = Backdrop.behind(map, width, height, x, y, w, h).cells
    if (lastMap) cells = cells.concat(Backdrop.behind(lastMap, width, height, x, y, w, h).cells)
    return cells.map(function(c) {
      if (gray > 0) { var g = 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]; c = Backdrop.mix(c, [g, g, g], gray) }
      c = Backdrop.mix(c, back, dim)
      if (shade > 0) c = Backdrop.mix(c, under, shade * (unveiled === undefined ? veil : 1))
      return fill && fill.a > 0 ? Backdrop.mix(c, trio(fill), fill.a) : c
    })
  }
  // Cutout's sheet has to differ from what is seen through it, and is then what
  // the other words are on.
  readonly property var cut: design.pieces.find(function(p) { return p.style === "cutout" }) || null
  readonly property bool sheeted: !!cut
  readonly property color sheet: {
    if (!cut) return base
    if (cut.look.color) return tint(cut.look.color)
    var seen = behind(width * 0.15, height * 0.12, width * 0.7, height * 0.66)
    if (!seen.length || Backdrop.bears(trio(base), seen, false)) return base
    // A pale sheet on a pale picture: the theme's dark ink instead of a gray.
    return base.hslLightness > 0.5 && ink.hslLightness < 0.5 && Backdrop.bears(trio(ink), seen, false) ? ink : clear(base, "base", seen, false)
  }
  function trio(c) { return [c.r, c.g, c.b] }
  // A color picked by hand, from the palette too, stays what it is; the usual ones give way.
  function own(name) { return name.charAt(0) === "#" || name === "white" || name === "black" || Model.HUES.indexOf(name) !== -1 || (name === "accent" && values.accent !== "accent" && own(values.accent)) }
  // `along`, the way another color of the same clock has to go, takes this along.
  function clear(color, name, cells, small, along) {
    if (!cells.length || own(name) || !along && Backdrop.bears(trio(color), cells, small)) return color
    var c = Backdrop.readable(trio(color), cells, small, along || Backdrop.way(trio(color), cells, small))
    return Qt.rgba(c[0], c[1], c[2], color.a)
  }
  // No more shade over the picture than its words need.
  readonly property real veil: {
    if (!map || values.shade !== "auto" || design.shade === "none") return 1
    var places = [[fieldX, fieldY, fieldWidth, fieldHeight]], text = trio(ink), under = trio(base)
    for (var name in groups) { var g = groups[name]; if (g.p.size < 12 || g.p.kind === "date" && g.p.size < 20) places.push([g.x, g.y, g.w, g.h]) }
    var steps = [0.25, 0.5, 0.75]
    for (var i = 0; i < steps.length; i++) if (places.every(function(p) {
      var mid = (p[0] + p[2] / 2) / Math.max(1, width), low = (p[1] + p[3] / 2) / Math.max(1, height)
      var much = design.shade === "left" ? 1 - mid / 0.6 : design.shade === "right" ? 1 - (1 - mid) / 0.6 : design.shade === "bottom" ? 1 - (1 - low) / 0.62 : 1 - low / 0.62
      return much <= 0 || Backdrop.lost(text, behind(p[0], p[1], p[2], p[3], null, true).map(function(c) { return Backdrop.mix(c, under, 0.82 * much * steps[i]) }), true) <= 0.06
    })) return steps[i]
    return 1
  }

  // As light through colored glass: the same hue, vivid and neither dark nor pale.
  function bright(c) { return Qt.hsla(c.hslHue, c.hslSaturation < 0.08 ? 0 : Math.max(0.9, c.hslSaturation), Math.max(0.6, Math.min(0.68, c.hslLightness)), 1) }
  function day(format) { return look.now.toLocaleDateString(dateLocale, format) }

  readonly property var fonts: Designs.files(design, values.font)
  FontLoader { source: root.fonts["GoogleSansFlex"] ? Qt.resolvedUrl("fonts/GoogleSansFlex.ttf") : "" }
  FontLoader { source: root.fonts["Unbounded"] ? Qt.resolvedUrl("fonts/Unbounded.ttf") : "" }
  FontLoader { source: root.fonts["Bricolage"] ? Qt.resolvedUrl("fonts/Bricolage.ttf") : "" }
  FontLoader { source: root.fonts["BodoniModa"] ? Qt.resolvedUrl("fonts/BodoniModa.ttf") : "" }
  FontLoader { source: root.fonts["Fraunces"] ? Qt.resolvedUrl("fonts/Fraunces.ttf") : "" }
  FontLoader { source: root.fonts["Gloock"] ? Qt.resolvedUrl("fonts/Gloock.ttf") : "" }
  FontLoader { source: root.fonts["TiltNeon"] ? Qt.resolvedUrl("fonts/TiltNeon.ttf") : "" }
  FontLoader { source: root.fonts["InstrumentSerif-Regular"] ? Qt.resolvedUrl("fonts/InstrumentSerif-Regular.ttf") : "" }
  FontLoader { source: root.fonts["InstrumentSerif-Italic"] ? Qt.resolvedUrl("fonts/InstrumentSerif-Italic.ttf") : "" }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // ---- What is behind everything ----

  ShaderEffect {
    id: drawn
    readonly property int kind: ["horizon", "city", "glow", "space", "sunset", "tide", "grid", "plain"].indexOf(root.design.scene)
    property real time: 40
    readonly property real aspect: width / Math.max(1, height)
    readonly property real px: 1 / Math.max(1, height)
    readonly property real hour: root.look.now.getHours() + root.look.now.getMinutes() / 60
    readonly property color base: root.base
    readonly property color ink: root.ink
    readonly property color accent: root.accent
    anchors.fill: parent
    visible: kind >= 0
    layer.enabled: visible && (root.values.vivid !== 100 || root.values.contrast !== 100)
    layer.effect: MultiEffect { saturation: (root.values.vivid - 100) / 100; contrast: (root.values.contrast - 100) / 100 }
    fragmentShader: visible ? Qt.resolvedUrl("shaders/scenes.frag.qsb") : ""
    NumberAnimation on time { running: parent.visible && !Style.reduceMotion; paused: running && !root.moves; from: 40; to: 36040; duration: 36000000 }
  }

  component Shade: Rectangle {
    property bool sideways: false
    property real one: 0
    property real two: 0
    gradient: Gradient {
      orientation: sideways ? Gradient.Horizontal : Gradient.Vertical
      GradientStop { position: 0; color: Util.alpha(root.base, one) }
      GradientStop { position: 1; color: Util.alpha(root.base, two) }
    }
  }
  Rectangle { anchors.fill: parent; visible: root.values.tint > 0; color: root.accent; opacity: root.values.tint / 100 }
  Shade { visible: root.design.shade === "left"; sideways: true; one: 0.82 * root.veil; width: parent.width * 0.6; height: parent.height }
  Shade { visible: root.design.shade === "right"; sideways: true; two: 0.82 * root.veil; width: parent.width * 0.6; height: parent.height; x: parent.width - width }
  Shade { visible: root.design.shade === "bottom"; two: 0.85 * root.veil; width: parent.width; height: parent.height * 0.62; y: parent.height - height }
  Shade { visible: root.design.shade === "top"; one: 0.85 * root.veil; width: parent.width; height: parent.height * 0.62 }
  Shade { visible: root.design.shade === "bottom"; one: 0.5 * root.veil; width: parent.width; height: parent.height * 0.25 }
  ShaderEffect {
    readonly property real much: root.values.vignette / 100
    readonly property real aspect: width / Math.max(1, height)
    anchors.fill: parent
    visible: much > 0
    fragmentShader: visible ? Qt.resolvedUrl("shaders/vignette.frag.qsb") : ""
  }

  Loader {
    anchors.fill: parent
    active: root.values.effect !== "none" && !Style.reduceMotion
    source: "Effects.qml"
    onLoaded: {
      item.kind = Qt.binding(function() { return root.values.effect })
      item.tones = Qt.binding(function() { return root.tones })
      item.accent = Qt.binding(function() { return root.accent })
      item.running = Qt.binding(function() { return root.awake })
      item.speed = Qt.binding(function() { return root.values.effectSpeed / 100 })
      item.opacity = Qt.binding(function() { return root.values.strength / 100 })
    }
  }
  Loader {
    anchors.fill: parent
    active: root.values.typing !== "none" && !Style.reduceMotion
    source: "Typing.qml"
    onLoaded: {
      item.kind = Qt.binding(function() { return root.values.typing })
      item.tones = Qt.binding(function() { return root.tones })
      item.accent = Qt.binding(function() { return root.accent })
      item.unit = Qt.binding(function() { return root.u / 10.8 })
      item.passwordLength = Qt.binding(function() { return root.passwordLength })
      item.failed = Qt.binding(function() { return root.failed })
      item.field = Qt.binding(function() { return Qt.rect(root.fieldX, root.fieldY, root.fieldWidth, root.fieldHeight) })
    }
    z: 1
  }

  // ---- Frosted glass: one soft, small copy of the wallpaper for every pane ----

  readonly property bool glassy: spec.style === "glass" || design.pieces.some(function(p) { return p.kind === "glass" || p.card === true || p.style === "liquid" })
  Item {
    id: frost
    width: 640
    height: Math.max(1, Math.round(640 * root.height / Math.max(1, root.width)))
    visible: false
    // Always, or glass that was there before it keeps an empty picture: black.
    layer.enabled: true
    layer.smooth: true
    Rectangle { anchors.fill: parent; color: root.base }
    ShaderEffectSource {
      id: small
      anchors.fill: parent
      visible: false
      sourceItem: !root.glassy ? null : drawn.kind >= 0 ? drawn : root.wallpaper
      textureSize: Qt.size(frost.width, frost.height)
      smooth: true
    }
    MultiEffect { anchors.fill: parent; source: small; blurEnabled: true; blur: 1; blurMax: 40; autoPaddingEnabled: false; saturation: 0.25 }
  }
  component Glass: ShaderEffect {
    property real round: 2.4
    property real thick: -1
    property color stain: root.base
    property real atX: 0
    property real atY: 0
    property var source: frost
    readonly property var move: drawn.kind >= 0 ? ({ zoom: 1, x: 0, y: 0 }) : root.pose
    readonly property size screen: Qt.size(root.width, root.height)
    readonly property vector4d pose: Qt.vector4d(move.zoom, (move.zoom - 1) / 2 * move.x, (move.zoom - 1) / 2 * move.y, 0)
    readonly property vector4d spot: Qt.vector4d(atX, atY, width, height)
    readonly property real radius: Math.max(0.5, Math.min(round * root.u, height / 2, width / 2))
    readonly property color tint: Util.alpha(stain, Math.max(0.01, thick >= 0 ? thick : root.dark ? 0.44 : 0.55))
    readonly property color edge: Util.alpha(root.dark ? "#ffffff" : root.ink, root.dark ? 0.22 : 0.16)
    fragmentShader: Qt.resolvedUrl("shaders/glass.frag.qsb")
  }
  Glass {
    visible: root.spec.style === "glass"
    x: root.fieldX; y: root.fieldY
    atX: x; atY: y
    width: root.fieldWidth; height: root.fieldHeight
    round: root.box.radius / Math.max(0.01, root.u)
  }

  // ---- The pieces ----

  // The pieces of one part move and grow together. This is where each part is
  // before it is moved: the edges of everything in it.
  property int made: 0   // asked for below, as itemAt() does not tell of a piece that comes later
  readonly property var groups: {
    var out = {}, all = made
    for (var i = 0; i < pieces.count; i++) {
      var it = pieces.itemAt(i)
      if (!it || !(it.width > 0) || !(it.height > 0)) continue
      var g = out[it.p.part]
      if (!g) out[it.p.part] = { x0: it.rawX, y0: it.rawY, x1: it.rawX + it.width, y1: it.rawY + it.height, p: it.p }
      else { g.x0 = Math.min(g.x0, it.rawX); g.y0 = Math.min(g.y0, it.rawY); g.x1 = Math.max(g.x1, it.rawX + it.width); g.y1 = Math.max(g.y1, it.rawY + it.height) }
    }
    for (var name in out) {
      var a = out[name], w = a.x1 - a.x0, h = a.y1 - a.y0, s = a.p.scale, to = a.p.placed
      // Only a moved part is held on the screen; a design may reach past it.
      a.x = to ? Math.max(0, Math.min(width - w, along(to.at, to.x, w))) : a.p.mid ? width - (width - a.x0 - w / 2) / s - w / 2 : home(a.p.at.split("-")[1], a.x0, w, width, s)
      a.y = to ? Math.max(0, Math.min(height - h, down(to.at, to.y, h))) : home(a.p.at.split("-")[0], a.y0, h, height, s)
      a.w = w; a.h = h
    }
    return out
  }
  // Growing keeps the edge a part holds on to where it was.
  function home(side, start, size, room, scale) {
    if (side === "left" || side === "top") return start / scale
    if (side === "right" || side === "bottom") return room - (room - start - size) / scale - size
    return room / 2 + (start + size / 2 - room / 2) / scale - size / 2
  }
  // On its spot in the picture, whose movement it shares.
  function pins(p) { return !!p.look && p.look.pin === true && drawn.kind < 0 && p.style !== "cutout" && p.style !== "liquid" }
  function seen(a) {
    var z = pose.zoom
    return { part: a.part, pin: true, w: a.w * z, h: a.h * z, x: a.x * z + width * (z - 1) / 2 * (pose.x - 1), y: a.y * z + height * (z - 1) / 2 * (pose.y - 1) }
  }
  function unseen(x, y) {
    var z = pose.zoom
    return [(x - width * (z - 1) / 2 * (pose.x - 1)) / z, (y - height * (z - 1) / 2 * (pose.y - 1)) / z]
  }
  // For the settings window: what is where, the largest first.
  function areas() {
    var out = Object.keys(groups).map(function(name) { var g = groups[name]; var a = { part: name, x: g.x, y: g.y, w: g.w, h: g.h }; return pins(g.p) ? seen(a) : a })
    out.push({ part: "box", x: fieldX, y: fieldY, w: fieldWidth, h: fieldHeight })
    return out.sort(function(a, b) { return b.w * b.h - a.w * a.h })
  }
  // The emptiest of the usual places, for something new of about this size.
  function freeSpot(wide, high) {
    var taken = areas().filter(function(a) { return a.part !== "cards" }), best = null, least = Infinity
    var places = ["top-left", "top-right", "bottom-left", "bottom-right", "top-center", "bottom-center", "middle-left", "middle-right", "middle-center"]
    for (var row = 0; row < 3; row++) places.forEach(function(at, i) {
      var v = at.split("-")
      if (row > 0 && v[0] === "middle") return
      var x = v[1] === "left" ? 8 : v[1] === "right" ? -8 : 0, y = v[0] === "top" ? 8 + row * 11 : v[0] === "bottom" ? -8 - row * 11 : 0
      var w = wide * u, h = high * u, left = along(at, x, w), top = down(at, y, h), over = row * 0.001 * w * h + i
      taken.forEach(function(t) {
        var ox = Math.min(left + w, t.x + t.w) - Math.max(left, t.x) + 2 * u, oy = Math.min(top + h, t.y + t.h) - Math.max(top, t.y) + 2 * u
        if (ox > 0 && oy > 0) over += ox * oy
      })
      if (over < least) { least = over; best = { at: at, x: x, y: y } }
    })
    return best
  }

  function say(text) {
    return text.replace(/\{user\}/g, String(Quickshell.env("USER") || "")).replace(/\{date\}/g, day("MMMM d, yyyy")).replace(/\{time\}/g, time.hourText + ":" + time.minuteText)
  }
  LockClock { id: time; tones: root.tones; visible: false; now: root.look.now; kind: "off"; twentyFour: root.values.hours === "24" }

  Repeater {
    id: pieces
    onItemAdded: root.made += 1
    // By number, so that a changed option changes a piece rather than replaces all of them.
    model: root.design.pieces.length
    Item {
      id: piece
      required property int index
      property var p: root.design.pieces[index]
      Binding { target: piece; property: "p"; value: root.design.pieces[piece.index]; when: piece.index < root.design.pieces.length; restoreMode: Binding.RestoreNone }
      readonly property real u: root.u * p.scale
      // Where its hours are and where its minutes: two colors may lie on two backgrounds.
      readonly property bool small: p.kind !== "clock" && p.size < 12
      readonly property bool double: p.kind === "clock" && (p.style === "stacked" || p.style === "split")
      readonly property var first: root.behind(x, y, p.style === "split" ? width / 2 : width, p.style === "stacked" ? height / 2 : height, null)
      readonly property var last: !double ? first : root.behind(p.style === "split" ? x + width / 2 : x, p.style === "stacked" ? y + height / 2 : y, p.style === "split" ? width / 2 : width, p.style === "stacked" ? height / 2 : height, null)
      // Two colors of one clock change together or not at all, and the same way.
      readonly property int along: {
        if (!double || carries || !first.length || root.own(p.color)) return 0
        var one = root.trio(root.tint(p.color)), other = root.trio(root.accent)
        return Backdrop.bears(one, first, false) && Backdrop.bears(other, last, false) ? 0 : Backdrop.way(one, first.concat(last), false)
      }
      readonly property color tint: carries ? root.tint(p.color) : root.clear(root.tint(p.color), p.color, first, small, along)
      // These stand on something of their own.
      readonly property bool carries: p.kind === "clock" && ["cutout", "liquid", "flip", "tubes", "analog"].indexOf(p.style) !== -1 || p.card === true || !!root.design.pieces.some(function(q) { return q.kind === "glass" || q.kind === "panel" })
      // Two colors only when the highlight itself can be seen there. Pushed towards
      // white it would be nearly the other one, which looks like a mistake.
      readonly property bool paired: double || p.kind === "clock" && ["hours", "minutes", "words", "letters"].indexOf(p.style) !== -1
      readonly property color glow: carries ? root.accent : paired ? (root.own("accent") || along === 0 && Backdrop.lost(root.trio(root.accent), last, false) <= 0.35 ? root.accent : tint) : root.clear(root.accent, "accent", last, small, p.style === "neon" && root.dusk ? 1 : along)
      // Where no color is enough by itself, a soft shadow lifts it off the picture.
      readonly property real lift: carries || !root.map || p.kind === "photo" || p.style === "neon" ? 0 : Backdrop.lost(root.trio(tint), first, small) > (small ? 0 : 0.2) || double && Backdrop.lost(root.trio(minuteTint), last, false) > 0.2 ? 70 : small ? 45 : 0
      readonly property var cast: Designs.face(p.family || root.values.font || p.font)
      readonly property string face: cast.family || Style.font.family
      // What is true of this face at any size: how high its digits are, and how far
      // its colon sits from their middle. Both differ a lot from face to face.
      TextMetrics { id: one; text: "1"; font.family: piece.face; font.weight: piece.p.weight; font.variableAxes: Designs.axes(piece.cast, piece.p.weight, 200); font.pixelSize: 200 }
      TextMetrics { id: two; text: ":"; font: one.font }
      readonly property real cap: one.tightBoundingRect.height > 20 ? -one.tightBoundingRect.y / 200 : 0.7
      readonly property real low: two.tightBoundingRect.height > 5 ? cap / 2 + (two.tightBoundingRect.y + two.tightBoundingRect.height / 2) / 200 : 0
      readonly property real even: Math.max(0.6, Math.min(1.6, 0.7 / cap)) * (cast.grow || 1)
      readonly property real rawX: root.along(p.at, p.x * p.scale, width) + (p.mid ? width / 2 * (p.at.indexOf("right") > 0 ? 1 : -1) : 0)
      readonly property real rawY: root.down(p.at, p.y * p.scale, height)
      readonly property var group: root.groups[p.part] || null
      width: part.item ? part.item.width : 0
      height: part.item ? part.item.height : 0
      x: group ? Math.round(group.x + rawX - group.x0) : rawX
      y: group ? Math.round(group.y + rawY - group.y0) : rawY
      opacity: root.look.settling ? 0 : (p.opacity || 100) / 100
      readonly property bool pinned: root.pins(p)
      transform: [
        Scale { xScale: piece.pinned ? root.pose.zoom : 1; yScale: xScale },
        Translate {
          x: piece.pinned ? piece.x * (root.pose.zoom - 1) + root.width * (root.pose.zoom - 1) / 2 * (root.pose.x - 1) : 0
          y: piece.pinned ? piece.y * (root.pose.zoom - 1) + root.height * (root.pose.zoom - 1) / 2 * (root.pose.y - 1) : 0
        }
      ]
      // The shadow is a picture of its own behind the words, which are drawn
      // straight onto the screen: nothing of them is softened or cut off.
      readonly property real shade: Math.max(p.shadow, lift)
      readonly property bool shaded: shade > 0 && width > 0 && height > 0 && width < 8000
      Loader {
        active: piece.shaded
        z: -1
        sourceComponent: Item {
          readonly property real room: 40
          x: -room; y: -room
          width: piece.width + 2 * room; height: piece.height + 2 * room
          ShaderEffectSource {
            id: cast
            anchors.fill: parent
            visible: false
            sourceItem: part
            sourceRect: Qt.rect(-parent.room, -parent.room, parent.width, parent.height)
            textureSize: Qt.size(Math.max(1, Math.ceil(width)), Math.max(1, Math.ceil(height)))
          }
          MultiEffect {
            anchors.fill: parent
            source: cast
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 0.8
            blurMax: 32
            // Dark behind light words and light behind dark ones, whatever the theme.
            brightness: 1
            colorization: 1
            // By how light it looks: a pure blue is a dark color.
            readonly property bool pale: Backdrop.lab(root.trio(piece.tint))[0] > 0.62
            colorizationColor: pale === (root.base.hslLightness > 0.5) ? (pale ? "black" : "white") : root.base
            opacity: Math.min(1, piece.shade / 70)
          }
        }
      }
      readonly property string sort: p.kind === "clock" ? "clock-" + p.style : p.kind
      Loader {
        id: part
        sourceComponent: ({ glass: glass, panel: panel, rule: rule, date: date, greeting: greeting, weather: weather, quote: quote, message: message,
          photo: photo, music: music, calendar: calendar, progress: progress, "clock-digital": digital, "clock-split": split, "clock-stacked": stacked,
          "clock-ring": ring, "clock-tubes": tubes, "clock-neon": neon, "clock-dots": lamps, "clock-binary": lamps, "clock-letters": letters, "clock-hours": pair, "clock-minutes": pair, "clock-cutout": carved, "clock-liquid": carved })[piece.sort] || older
      }

      component Line: Text {
        textFormat: Text.PlainText
        renderTypeQuality: Text.VeryHighRenderTypeQuality
        style: Text.Raised; styleColor: "transparent"
        color: piece.tint
        font.family: piece.face
        font.weight: piece.p.weight
        // One file holds every weight of most; the weight alone is not enough.
        font.variableAxes: Designs.axes(piece.cast, piece.p.weight, high)
        // Digits of one width have a clumsy 1; only seconds, which tick, need them.
        font.features: ({ "tnum": piece.second !== "" ? 1 : 0 })
        font.italic: piece.p.italic
        font.capitalization: piece.p.caps ? Font.AllUppercase : Font.MixedCase
        property real high: piece.p.size * piece.u
        font.letterSpacing: piece.p.spacing / 100 * high
        font.pixelSize: Math.max(1, Math.round(high))
      }
      // The digits by themselves: as high in every face, with the colon in their
      // middle, and no empty edge, so that they line up with the words below.
      component Digits: Item {
        id: digits
        property string text: ""
        property color color: piece.tint
        property real tight: 0.76
        readonly property var bits: text.split(/(:)/).filter(function(b) { return b !== "" })
        TextMetrics { id: whole; text: digits.text; font: one.font }
        readonly property real wanted: piece.p.size * piece.u * piece.even
        readonly property real high: wanted * Math.min(1, root.width * 0.9 / Math.max(1, whole.advanceWidth / 200 * wanted))
        readonly property real before: text.charAt(0) === ":" ? 0 : whole.tightBoundingRect.x / 200 * high
        readonly property real after: text.slice(-1) === ":" ? 0 : (whole.advanceWidth - whole.tightBoundingRect.x - whole.tightBoundingRect.width) / 200 * high
        width: Math.max(1, Math.ceil(row.width - before - after))
        height: Math.round(piece.p.size * piece.u * tight)
        Row {
          id: row
          x: -digits.before
          Repeater {
            model: digits.bits.length
            Line {
              required property int index
              text: digits.bits[index] || ""
              color: digits.color
              high: digits.high
              transform: Translate { y: Math.round(digits.height / 2 + (piece.cap / 2 - (text === ":" ? piece.low : 0)) * digits.high - baselineOffset) }
            }
          }
        }
      }
      readonly property string hour: time.hourText
      readonly property string twoHour: (time.hourText.length < 2 ? "0" : "") + time.hourText
      readonly property string minute: time.minuteText
      readonly property string second: p.kind === "clock" && p.look.seconds ? ("0" + root.look.now.getSeconds()).slice(-2) : ""
      readonly property color minuteTint: p.look && p.look.second ? root.tint(p.look.second) : p.style === "split" || p.style === "stacked" ? glow : tint
      readonly property int side: p.align === "left" ? Text.AlignLeft : p.align === "right" ? Text.AlignRight : Text.AlignHCenter

      Component {
        id: glass
        Glass {
          width: piece.p.w * piece.u; height: piece.p.h * piece.u; atX: piece.x; atY: piece.y
          round: piece.p.look.round !== undefined ? piece.p.look.round : piece.p.round
          thick: piece.p.look.opacity !== undefined ? piece.p.look.opacity / 100 : -1
          stain: piece.p.look.color ? root.tint(piece.p.look.color) : root.base
        }
      }
      Component {
        id: panel
        Rectangle {
          width: piece.p.w > 0 ? piece.p.w * piece.u : root.width
          height: piece.p.h > 0 ? piece.p.h * piece.u : root.height
          radius: piece.p.w > 0 && piece.p.h > 0 ? (piece.p.look.round !== undefined ? piece.p.look.round : piece.p.round) * root.u : 0
          color: Util.alpha(piece.p.look.color ? root.tint(piece.p.look.color) : piece.p.painted ? piece.tint : root.base, (piece.p.look.opacity !== undefined ? piece.p.look.opacity : piece.p.strength) / 100)
        }
      }
      Component {
        id: rule
        Rectangle {
          width: piece.p.w > 0 ? piece.p.w * piece.u : root.width - 2 * Math.abs(piece.p.x) * piece.u
          height: Math.max(1, piece.p.h * piece.u)
          color: Util.alpha(piece.tint, 0.5)
        }
      }

      // ---- Clocks ----

      Component {
        id: digital
        Row {
          readonly property real gap: Math.round(piece.p.size * piece.u * 0.045)
          spacing: gap
          Digits { text: piece.hour + ":" }
          Digits { text: piece.minute; color: piece.minuteTint }
          Digits { visible: piece.second !== ""; text: ":" + piece.second; opacity: 0.6 }
        }
      }
      Component {
        id: split
        Row {
          spacing: Math.round(piece.p.size * piece.u * 0.2)
          Digits { text: piece.twoHour }
          Digits { text: piece.minute; color: piece.minuteTint }
          Digits { visible: piece.second !== ""; text: piece.second; opacity: 0.6 }
        }
      }
      Component {
        id: stacked
        Column {
          Digits { x: piece.p.at.indexOf("left") > 0 && !piece.p.placed ? 0 : parent.width - width; text: piece.twoHour; tight: 0.87 }
          Digits { x: piece.p.at.indexOf("left") > 0 && !piece.p.placed ? 0 : parent.width - width; text: piece.minute; color: piece.minuteTint; tight: 0.87 }
          Digits { x: piece.p.at.indexOf("left") > 0 && !piece.p.placed ? 0 : parent.width - width; visible: piece.second !== ""; text: piece.second; opacity: 0.6; tight: 0.87 }
        }
      }
      Component {
        id: ring
        Item {
          width: Math.round(piece.p.size * piece.u * 3.5)
          height: width
          Ring {
            anchors.fill: parent
            tones: root.tones
            track: piece.tint
            accent: piece.p.look.second ? root.tint(piece.p.look.second) : piece.glow
            passwordLength: root.passwordLength
            checking: root.checking
            failed: root.failed
            awake: root.awake
          }
          Digits { anchors.centerIn: parent; text: piece.hour + ":" + piece.minute + (piece.second ? ":" + piece.second : ""); scale: Math.min(1, parent.width * 0.78 / width) }
        }
      }
      Component {
        id: neon
        Item {
          readonly property color lit: piece.p.look.color ? piece.tint : root.bright(piece.glow)
          width: sign.width
          height: sign.height
          Digits { id: sign; visible: false; text: piece.hour + ":" + piece.minute + (piece.second ? ":" + piece.second : ""); color: parent.lit }
          // Light on the air around it, wide and faint, then close and strong.
          MultiEffect { anchors.fill: sign; source: sign; blurEnabled: true; blur: 1; blurMax: 64; blurMultiplier: 1.6; opacity: 0.55 }
          MultiEffect { anchors.fill: sign; source: sign; blurEnabled: true; blur: 1; blurMax: Math.max(8, Math.round(2 * piece.u)); opacity: 0.8 }
          Carved { kind: 2; tone: parent.lit; words: sign.text }
        }
      }
      Component {
        id: tubes
        Row {
          spacing: Math.round(1.4 * piece.u)
          Repeater {
            model: [piece.twoHour.charAt(0), piece.twoHour.charAt(1), "", piece.minute.charAt(0), piece.minute.charAt(1)]
              .concat(piece.second ? ["", piece.second.charAt(0), piece.second.charAt(1)] : [])
            Loader {
              required property string modelData
              source: "Tube.qml"
              onLoaded: {
                item.digit = Qt.binding(function() { return modelData })
                item.size = Qt.binding(function() { return piece.p.size * piece.u })
                item.cast = Qt.binding(function() { return piece.cast })
                item.glow = Qt.binding(function() { return piece.p.look.color ? piece.tint : root.accent })
              }
            }
          }
        }
      }
      Component {
        id: lamps
        Lamps {
          binary: piece.p.style === "binary"
          text: binary ? piece.twoHour + ":" + piece.minute + (piece.second ? ":" + piece.second : "") : piece.hour + ":" + piece.minute + (piece.second ? ":" + piece.second : "")
          size: piece.p.size * piece.u
          on: piece.p.look.color ? piece.tint : piece.glow
          // Unlit lamps belong to a board; on a photograph they are only smudges.
          off: Util.alpha(root.ink, root.design.scene === "wallpaper" ? 0 : 0.09)
        }
      }
      Component {
        id: pair
        Digits { text: piece.p.style === "hours" ? piece.twoHour : piece.minute; color: piece.p.style === "hours" ? piece.tint : piece.p.look.second ? root.tint(piece.p.look.second) : piece.glow }
      }
      // Digits as a shape for a shader: clear glass (kind 0), a sheet over the whole
      // screen with the time cut out (kind 1), or a lit tube (kind 2).
      component Carved: Item {
        id: carving
        property int kind: 0
        property color tone: root.sheet
        property string words: piece.hour + ":" + piece.minute + (piece.second ? ":" + piece.second : "")
        readonly property bool sheet: kind === 1
        readonly property bool stained: kind === 0 && !!piece.p.look.color
        readonly property real pad: Math.round(5 * piece.u)
        width: glyphs.width
        height: glyphs.height
        // Pictures of the digits and of their blur. Each is taken by a source that
        // hides the original: a hidden item with a layer sometimes stayed empty.
        Item {
          id: plate
          x: -carving.pad; y: -carving.pad
          width: glyphs.width + 2 * carving.pad; height: glyphs.height + 2 * carving.pad
          Digits { id: glyphs; x: carving.pad; y: carving.pad; text: carving.words; color: "white" }
        }
        ShaderEffectSource { id: stamped; anchors.fill: plate; visible: false; sourceItem: plate; hideSource: true; smooth: true }
        MultiEffect { id: blurred; anchors.fill: plate; source: stamped; autoPaddingEnabled: false; blurEnabled: true; blur: 1; blurMax: Math.min(64, Math.max(6, Math.round((carving.kind === 2 ? 0.065 * piece.p.size : 2.6) * piece.u))) }
        ShaderEffectSource { id: hazed; anchors.fill: plate; visible: false; sourceItem: blurred; hideSource: true; smooth: true }
        ShaderEffect {
          x: carving.sheet ? -piece.x : plate.x
          y: carving.sheet ? -piece.y : plate.y
          width: carving.sheet ? root.width : plate.width
          height: carving.sheet ? root.height : plate.height
          property var source: frost
          property var mask: stamped
          property var haze: hazed
          readonly property var move: drawn.kind >= 0 ? ({ zoom: 1, x: 0, y: 0 }) : root.pose
          readonly property real kind: carving.kind
          readonly property real u: root.u
          readonly property real smoke: carving.kind === 0 && !carving.stained && root.map && Backdrop.lost([0.96, 0.96, 0.96], piece.first, false) > 0.6 ? 1 : 0
          readonly property size screen: Qt.size(root.width, root.height)
          readonly property vector4d spot: Qt.vector4d(piece.x + x, piece.y + y, width, height)
          readonly property vector4d digits: Qt.vector4d(piece.x + plate.x, piece.y + plate.y, plate.width, plate.height)
          // For clear glass this is its stain, if a color was chosen.
          readonly property color sheet: Util.alpha(carving.stained ? piece.tint : carving.tone, carving.sheet ? 0.94 : carving.kind === 2 ? 1 : carving.stained ? 0.62 : 0)
          readonly property vector4d pose: Qt.vector4d(move.zoom, (move.zoom - 1) / 2 * move.x, (move.zoom - 1) / 2 * move.y, 0)
          fragmentShader: Qt.resolvedUrl("shaders/digits.frag.qsb")
        }
      }
      Component {
        id: carved
        Carved { kind: piece.p.style === "cutout" ? 1 : 0 }
      }
      Component {
        id: letters
        LetterGrid {
          hours: root.look.now.getHours()
          minutes: root.look.now.getMinutes()
          size: piece.p.size * piece.u * 2.6
          family: piece.face
          weight: piece.p.weight
          axes: Designs.axes(piece.cast, piece.p.weight, 30)
          on: piece.tint
          name: piece.minuteTint === piece.tint ? piece.glow : piece.minuteTint
          off: Util.alpha(root.ink, 0.16)
        }
      }
      // Flip cards, hands, and words.
      Component {
        id: older
        LockClock {
          tones: root.tones
          now: root.look.now
          kind: piece.p.style || "digital"
          twentyFour: root.values.hours === "24"
          size: piece.p.size * piece.u * (kind === "words" ? 0.8 : 1)
          color: piece.tint
          accent: piece.p.look && piece.p.look.second ? root.tint(piece.p.look.second) : piece.glow
          family: piece.face
          weight: piece.p.weight
          axes: Designs.axes(piece.cast, piece.p.weight, size)
          limit: root.width * 0.8
          side: piece.p.at.indexOf("left") > 0 ? Text.AlignLeft : piece.p.at.indexOf("right") > 0 ? Text.AlignRight : Text.AlignHCenter
          width: implicitWidth
          height: implicitHeight
        }
      }

      // ---- Words ----

      Component {
        id: date
        Line {
          text: root.day(({ long: "dddd, MMMM d", short: "ddd, MMM d", weekday: "dddd", day: "d", month: "MMMM", monthday: "MMMM d, yyyy", numbers: "d.M.yyyy", iso: "yyyy-MM-dd" })[piece.p.show])
          height: piece.p.show === "day" ? Math.round(high * 0.8) : implicitHeight
          verticalAlignment: Text.AlignVCenter
        }
      }
      Component { id: greeting; Line { text: root.hello } }
      Component {
        id: message
        Line { text: root.say(piece.p.text || strings.t("message.sample")); width: Math.min(implicitWidth, piece.p.w * piece.u); wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight; horizontalAlignment: piece.side }
      }
      Component {
        id: weather
        Column {
          spacing: Math.round(0.12 * piece.p.size * piece.u)
          readonly property var now: root.look.weather
          // Without a forecast a design's tile holds the greeting; one that was added stays away.
          visible: now !== null || !piece.p.extra
          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.round(0.28 * piece.p.size * piece.u)
            visible: parent.now !== null
            Line { text: parent.parent.now ? parent.parent.now.glyph : ""; font.family: Style.font.family; font.weight: 400; color: root.accent }
            Line { text: parent.parent.now ? strings.t("weather.short").arg(Commons.I18n.formatNumber(parent.parent.now.temperature)) : "" }
          }
          Line {
            anchors.horizontalCenter: parent.horizontalCenter
            text: parent.now ? strings.t("weather." + parent.now.condition) : root.hello
            wrapMode: Text.WordWrap
            width: parent.now ? implicitWidth : Math.min(implicitWidth, 44 * piece.u)
            horizontalAlignment: Text.AlignHCenter
            high: (parent.now ? 0.42 : 0.8) * piece.p.size * piece.u
            color: parent.now ? root.tint("soft") : root.ink
          }
        }
      }
      Component {
        id: quote
        Column {
          width: Math.round(piece.p.w * piece.u)
          spacing: Math.round(0.7 * piece.u)
          visible: root.look.quote !== null
          Line { width: parent.width; text: root.look.quote ? root.look.quote.text : ""; wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight; horizontalAlignment: piece.side; lineHeight: 1.12 }
          Line { width: parent.width; visible: text !== ""; text: root.look.quote ? root.look.quote.author : ""; elide: Text.ElideRight; horizontalAlignment: piece.side; high: piece.p.size * 0.8 * piece.u; opacity: 0.75 }
        }
      }

      // ---- The rest ----

      Component {
        id: photo
        Item {
          id: face
          readonly property string shape: piece.p.look.shape || "round"
          readonly property string path: piece.p.look.path || ""
          readonly property bool ringed: piece.p.look.ring === true && shape === "round"
          width: Math.round(piece.p.size * piece.u)
          height: width
          ClippingRectangle {
            anchors.fill: parent
            anchors.margins: face.ringed ? Math.round(face.width / 12) : 0
            radius: face.shape === "round" ? width / 2 : face.shape === "soft" ? width * 0.18 : 0
            color: Util.alpha(root.accent, 0.3)
            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              renderTypeQuality: Text.VeryHighRenderTypeQuality
              style: Text.Raised; styleColor: "transparent"
              visible: portrait.status !== Image.Ready
              text: String(Quickshell.env("USER") || "").charAt(0).toUpperCase()
              color: root.ink
              font.family: root.family("sans")
              font.pixelSize: Math.round(face.width * 0.42)
              font.variableAxes: Designs.axes(Designs.face(root.values.font || "sans"), 600, face.width * 0.42)
            }
            SizedImage { id: portrait; anchors.fill: parent; crop: true; url: face.path ? Util.fileUrl(face.path) : "" }
          }
          Ring { anchors.fill: parent; visible: face.ringed; tones: root.tones; accent: root.accent; passwordLength: root.passwordLength; checking: root.checking; failed: root.failed; awake: root.awake }
        }
      }
      Component {
        id: music
        Row {
          id: song
          readonly property bool full: piece.p.look.detail !== "hidden"
          // In the settings window there may be nothing playing to show.
          readonly property var track: root.look.track || (root.look.app ? { title: strings.t("music.sample"), artist: strings.t("music.sample.artist"), art: "" } : null)
          visible: track !== null
          spacing: Math.round(0.5 * piece.p.size * piece.u)
          ClippingRectangle {
            width: Math.round(2.9 * piece.p.size * piece.u); height: width
            radius: width * 0.12
            color: Util.alpha(root.base, 0.6)
            Line { anchors.centerIn: parent; text: "󰝚"; font.family: Style.font.family; color: root.accent; high: parent.width * 0.45 }
            SizedImage { anchors.fill: parent; crop: true; cache: false; url: song.full && song.track ? song.track.art : "" }
          }
          Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(0.15 * piece.p.size * piece.u)
            Line { width: Math.min(implicitWidth, 50 * piece.u); elide: Text.ElideRight; text: song.full && song.track ? song.track.title : strings.t("playing.hidden") }
            Line { visible: song.full && text !== ""; width: Math.min(implicitWidth, 50 * piece.u); elide: Text.ElideRight; text: song.track ? song.track.artist : ""; high: 0.8 * piece.p.size * piece.u; opacity: 0.75 }
          }
        }
      }
      Component {
        id: calendar
        Item {
          id: month
          readonly property real cell: piece.p.size * piece.u * 2.05
          readonly property real pad: piece.p.card ? cell * 0.7 : 0
          readonly property date now: root.look.now
          readonly property int first: root.dateLocale.firstDayOfWeek % 7
          readonly property int lead: (new Date(now.getFullYear(), now.getMonth(), 1).getDay() - first + 7) % 7
          readonly property int days: new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate()
          width: Math.round(cell * 7 + pad * 2)
          height: Math.round(cell * (2.1 + Math.ceil((lead + days) / 7)) + pad * 2)
          Loader { active: piece.p.card; anchors.fill: parent; sourceComponent: Glass { atX: piece.x; atY: piece.y; round: 3 } }
          Line { x: month.pad + month.cell * 0.28; y: month.pad; text: root.day("MMMM yyyy"); high: piece.p.size * 1.25 * piece.u }
          Repeater {
            model: 7 + month.days
            Item {
              id: cell
              required property int index
              readonly property int day: index - 6
              readonly property int slot: day > 0 ? month.lead + day - 1 : index
              readonly property bool today: day === month.now.getDate()
              width: month.cell; height: month.cell
              x: month.pad + (slot % 7) * width
              y: month.pad + (day > 0 ? 2.1 + Math.floor(slot / 7) : 1.15) * height
              Rectangle { anchors.centerIn: parent; visible: cell.today; width: parent.width * 0.88; height: width; radius: width / 2; color: root.accent }
              Line {
                anchors.centerIn: parent
                text: cell.day > 0 ? Commons.I18n.formatNumber(cell.day) : root.dateLocale.dayName((month.first + cell.index) % 7, Locale.NarrowFormat)
                high: piece.p.size * piece.u * (cell.day > 0 ? 1 : 0.8)
                color: cell.today ? (root.accent.hslLightness > 0.55 ? "#111111" : "#ffffff") : cell.day > 0 ? piece.tint : root.tint("soft")
              }
            }
          }
        }
      }
      Component {
        id: progress
        Column {
          id: line
          readonly property real done: Model.passed(piece.p.of, root.look.now, root.dateLocale.firstDayOfWeek % 7)
          width: Math.round(piece.p.w * piece.u)
          spacing: Math.round(0.6 * piece.p.size * piece.u)
          Line { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: strings.t("progress." + piece.p.of).arg(Commons.I18n.formatNumber(Math.floor(line.done * 100))) }
          Rectangle {
            width: parent.width; height: Math.max(3, Math.round(0.32 * piece.p.size * piece.u)); radius: height / 2
            color: Util.alpha(piece.tint, 0.25)
            Rectangle { width: Math.max(height, parent.width * line.done); height: parent.height; radius: height / 2; color: root.accent }
          }
        }
      }
    }
  }
  readonly property string hello: {
    var h = look.now.getHours(), name = String(Quickshell.env("USER") || "")
    return strings.t("hello." + (h < 5 ? "night" : h < 12 ? "morning" : h < 18 ? "afternoon" : "evening")).arg(name)
  }
}
