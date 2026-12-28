.pragma library
.import "../LookModel.js" as Model
.import "../Designs.js" as Designs

// What a tab of either page offers for a look: each choice with its name, whether
// it is the one in use, and what it would change.
function of(tab, v, design, say) {
  if (tab === "mood") return Designs.MOODS.map(function(m) { return { id: m.id, name: say("mood." + m.id), on: Designs.moodOf(v) === m.id, look: m.look } })
  if (tab === "effect") return Model.offered("effect", v.effect).map(function(e) { return { id: e, name: say("effect." + e), on: v.effect === e, look: { effect: e, strength: e === "embers" ? 45 : 100 } } })
  var c = design.pieces.find(function(p) { return p.kind === "clock" }), now = c ? c.style : ""
  function parts(clock) { return { parts: Object.assign({}, v.parts, { clock: clock }) } }
  if (tab === "font") {
    var chosen = c ? c.family || v.font || c.font : ""
    return Designs.CHOICES.map(function(f) {
      var set = Object.assign({}, v.parts.clock, { font: "@" + f })
      delete set.weight   // each has one that suits it
      return { id: f, name: say("face." + f), on: Designs.face(chosen) === Designs.face(f), look: parts(set) }
    })
  }
  return []
}

// What to call a picture, and the theme it is from, by where its file is.
function title(path) {
  var name = String(path).split("/").pop().replace(/\.[^.]*$/, "").replace(/^[0-9]+-/, "").replace(/^[0-9]+x[0-9]+_/, "").replace(/[-_]+/g, " ")
  return name.charAt(0).toUpperCase() + name.slice(1)
}
function theme(path) {
  var at = String(path).split("/"), i = at.lastIndexOf("backgrounds"), name = i > 0 ? at[i - 1] === "omarchy" ? at[i + 1] : at[i - 1] : ""
  return name.replace(/-v[0-9]+$/, "").replace(/-/g, " ").replace(/\b[a-z]/g, function(c) { return c.toUpperCase() })
}
