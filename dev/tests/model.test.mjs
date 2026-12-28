// The options model, tested without a screen: node --test tests/model.test.mjs
import test from "node:test"
import assert from "node:assert/strict"
import vm from "node:vm"
import { readFileSync } from "node:fs"

const file = name => readFileSync(new URL("../../" + name, import.meta.url), "utf8")
const M = vm.createContext({})
vm.runInContext(file("LookModel.js").replace(".pragma library", ""), M)
const plain = value => JSON.parse(JSON.stringify(value))
const none = M.parseSettings("")

test("damaged or hostile settings fall back to defaults", () => {
  for (const text of ["", "{", "[]", "null", "7", '{"everywhere":[1]}', '{"themes":"x"}', "x".repeat(300000)])
    assert.equal(M.resolve(M.parseSettings(text), "t", "t/w").design, "classic")
  const s = M.parseSettings(JSON.stringify({ everywhere: { layout: "evil.qml", blur: 1e9, dim: "4", accent: "red;", font: "a\nb", ring: 1, date: "short", extra: 1 } }))
  assert.deepEqual(plain(s.everywhere), { date: "short" })
  M.parseSettings('{"themes":{"__proto__":{"layout":"big"}}}')
  assert.equal(M.fill({}).layout, "classic")
})

test("wallpaper wins over theme, theme over everywhere", () => {
  const s = M.parseSettings(JSON.stringify({ everywhere: { clock: "analog", hours: "24", date: "short" }, themes: { nord: { clock: "stacked", hours: "12" } }, wallpapers: { "nord/a.png": { clock: "off" } } }))
  const v = M.resolve(s, "nord", "nord/a.png")
  assert.deepEqual([v.clock, v.hours, v.date], ["off", "12", "short"])
  assert.equal(M.resolve(s, "nord", "nord/b.png").clock, "stacked")
  assert.equal(M.resolve(s, "other", "other/a.png").clock, "analog")
})

test("only offered screen times are used, and always fits a timer", () => {
  assert.equal(M.idleMs(M.fill({})), 5000)
  // No choice keeps the lock lit for longer than five minutes, old ones included.
  for (const long of [0, 300, 900, 1800]) assert.equal(M.idleMs(M.fill({ screenOff: long })), 300000)
  assert.ok(M.OPTIONS.screenOff.values.every(s => s > 0 && s <= 300))
  for (const bad of [null, {}, { screenOff: -1 }, { screenOff: "9" }, { screenOff: 7 }]) assert.equal(M.idleMs(bad), 5000)
})

test("a picture's animation: a length and an ending, slow unless told otherwise", () => {
  const v = M.fill({ design: "tall", motion: "clip" })
  assert.deepEqual([v.play, v.after, v.video], [30, "pan", true])
  for (const bad of [{ play: 5 }, { play: "30" }, { after: "clip" }, { course: "back" }, { speed: 100 }]) assert.deepEqual(plain(M.clean(bad)), {})
  assert.ok(M.videoRate(M.fill({ play: 60 })) < M.videoRate(M.fill({ play: 30 })) && M.videoRate(M.fill({ play: 30 })) < 1)
  assert.deepEqual([{}, { course: "down", play: 60 }].map(o => M.clipOrder(M.fill(o))), ["30", "60back"])
  // On a tour it ends while its picture is still there.
  const tour = each => M.cleanSaver({ kind: "look", each, album: [{ picture: "/a/1.png" }, { picture: "/a/2.png" }], own: { design: "glide", motion: "clip", play: 60 } })
  assert.deepEqual([45, 90].map(e => M.saverValues(tour(e)).play), [30, 60])
})

test("replacing other looks clears only what the save covers", () => {
  const start = M.parseSettings(JSON.stringify({ themes: { t: { dim: 5 }, u: { dim: 6 } }, wallpapers: { "t/w": { dim: 7 }, "t/x": { dim: 8 }, "u/y": { dim: 9 } } }))
  assert.equal(M.scopeOf(start, "t", "t/w"), "wallpaper")
  assert.equal(M.others(start, "everywhere", "t", "t/w").length, 3)
  assert.equal(M.others(start, "theme", "t", "t/w").length, 1)
  const theme = M.save(start, "theme", "t", "t/w", { dim: 1 }, true)
  assert.deepEqual([Object.keys(theme.themes).sort(), Object.keys(theme.wallpapers)], [["t", "u"], ["u/y"]].map(plain))
  const all = M.save(start, "everywhere", "t", "t/w", { dim: 1 }, true)
  assert.deepEqual(plain(all), { version: 1, everywhere: { design: "classic", motion: "still", dim: 1 }, themes: {}, wallpapers: {} })
})

test("the time in words, to the nearest five minutes", () => {
  const at = (h, m) => Object.values(M.spoken(h, m)).join()
  assert.deepEqual([at(9, 0), at(9, 2), at(9, 3), at(9, 32), at(9, 33), at(9, 57), at(9, 58), at(23, 59), at(0, 5), at(12, 45)],
    ["0,9", "0,9", "5,9", "30,9", "35,10", "55,10", "0,10", "0,12", "5,12", "45,1"])
  const words = JSON.parse(file("i18n/en.json"))
  for (let m = 0; m < 60; m++) assert.ok(words["words." + M.spoken(m % 24, m).part] && words["hour." + M.spoken(m % 24, m).hour])
  for (const key in M.SAVER) {
    assert.ok(words["saver.option." + key] || key === "kind", key)
    for (const v of M.SAVER[key].values || []) assert.ok(words[`saver.${key}.${v}`], key + "." + v)
  }
  for (const e of M.STOCK_EFFECTS) assert.ok(words["stock." + e], e)
  for (const key in M.OPTIONS) if (!["design", "layout", "position"].includes(key)) for (const v of M.OPTIONS[key].values || []) assert.ok(v === "auto" || words[key + "." + v], key + "." + v)
  for (const part in M.PARTS) assert.ok(words["piece." + part], part)
  for (const v of M.PARTS.clock.style.values) assert.ok(words["clock." + v], v)
  for (const v of M.PARTS.box.style.values) assert.ok(words["box." + v], v)
})

test("layouts suggest blur and dim until one is chosen", () => {
  assert.equal(M.fill({ layout: "side" }).blur, 0)
  assert.equal(M.fill({ layout: "side", blur: 45 }).blur, 45)
})

test("looks from before designs had parts say the same in parts", () => {
  const v = plain(M.fill({ layout: "big", clock: "flip", date: "short", weather: false, avatar: true, avatarPath: "/a/me.png", ring: true, nowPlaying: "hidden", quotes: "off" }))
  assert.equal(v.design, "big")
  assert.deepEqual(v.parts, { clock: { style: "flip" }, date: { format: "short" }, weather: { show: false }, quote: { show: false }, photo: { show: true, path: "/a/me.png", ring: true }, music: { show: true, detail: "hidden" } })
  assert.deepEqual(plain(M.fill({ layout: "big", clock: "flip", parts: {} }).parts), {})
})

test("saving stores only what differs and shows exactly what was saved", () => {
  for (const scope of ["wallpaper", "theme", "everywhere"]) {
    const start = M.parseSettings(JSON.stringify({ everywhere: { blur: 20, ring: true }, themes: { t: { layout: "big", dim: 5 }, u: { date: "off" } }, wallpapers: { "t/w": { hours: "24" }, "t/x": { clock: "off" } } }))
    const draft = { design: "side", blur: 10, hours: "24", parts: { clock: { scale: 1.5 } } }
    const now = look => { const v = plain(look); M.LEGACY.forEach(k => delete v[k]); return v }
    const saved = M.save(start, scope, "t", "t/w", draft)
    assert.deepEqual(now(M.resolve(saved, "t", "t/w")), now(M.fill(draft)), scope)
    assert.deepEqual(now(M.resolve(M.parseSettings(JSON.stringify(saved)), "t", "t/w")), now(M.fill(draft)), "after reading it back")
    assert.equal(M.resolve(saved, "t", "t/x").clock, "off", "another wallpaper keeps its look")
    assert.equal(M.resolve(saved, "u", "u/y").date, "off", "another theme keeps its look")
  }
  assert.deepEqual(plain(M.save(none, "wallpaper", "t", "t/w", {})), plain(none))
  assert.deepEqual(plain(M.save(none, "theme", "t", "t/w", { hours: "24" }).themes), { t: { design: "classic", motion: "still", hours: "24" } })
})

test("the field is always whole and on screen", () => {
  for (const wanted of [NaN, undefined, null, "x", Infinity, -5000, 5000, 100.4])
    for (const room of [400, 1080, 3440]) {
      const at = M.place(wanted, 381, room, (room - 381) / 2)
      assert.ok(at >= 0 && at + 381 <= room, `${wanted} in ${room}: ${at}`)
    }
})

test("quotes: every line has an author, none repeats until all were shown", () => {
  const quotes = M.parseQuotes(file("quotes.txt"))
  assert.ok(quotes.length >= 100)
  assert.ok(quotes.every(q => q.author && q.text))
  assert.equal(new Set(quotes.map((_, i) => M.quoteAt(quotes, 20000 + i).text)).size, quotes.length)
  assert.equal(M.quoteAt([], 4), null)
  assert.equal(M.quoteAt(quotes.slice(0, 1), 9).text, quotes[0].text)
  assert.equal(M.parseQuotes("# no\n\nJust words\nA — B — C").map(q => q.text + "|" + q.author).join(), "Just words|,A — B|C")
})

test("weather: old, future and impossible reports are hidden", () => {
  const now = 1.8e12, ok = { temperature: 65.6, code: 0, unit: "F", night: true, at: now / 1000 - 60 }
  assert.equal(M.parseWeather(JSON.stringify(ok), now).temperature, 66)
  for (const bad of [{ at: now / 1000 - 11000 }, { at: now / 1000 + 5000 }, { temperature: 900 }, { temperature: "9" }, { code: 12345 }])
    assert.equal(M.parseWeather(JSON.stringify({ ...ok, ...bad }), now), null)
  assert.equal(M.parseWeather("nope", now), null)
})

test("covers come only from this computer", () => {
  assert.equal(M.localArt("file:///tmp/cover"), "file:///tmp/cover")
  for (const url of ["https://a.b/c.png", "http://x", "file://host/tmp/a", "file:///etc/x", "file:///tmp/../etc/x", "data:image/png;base64,AA", "qrc:/x"])
    assert.equal(M.localArt(url), "")
  assert.equal(M.localPicture("/home/a/b.png"), "/home/a/b.png")
  assert.equal(M.localPicture("https://a/b.png"), "")
  assert.equal(M.cap("a\u202eb\nc", 50), "a b c")
})

test("the screensaver: one choice, safe values only, and the old switch carries over", () => {
  const old = M.parseSettings(JSON.stringify({ everywhere: { saver: false, dim: 5 }, themes: { t: { saver: true } }, wallpapers: { "t/w": { saver: false } } }))
  const kind = (s, t, w) => M.saverOptions(s, t, w).kind
  assert.deepEqual([kind(old, "t", "t/x"), kind(old, "t", "t/w"), kind(old, "u", "u/y"), kind(none, "t", "")], ["look", "stock", "stock", "stock"])
  const saved = M.parseSettings(JSON.stringify(M.saveSaver(old, { kind: "stock" })))
  assert.equal(kind(saved, "t", "t/x"), "stock")
  assert.deepEqual(plain(saved.everywhere), { dim: 5 })
  assert.equal(M.save(saved, "theme", "t", "t/w", { dim: 1 }, true).saver.kind, "stock", "saving a look keeps it")
  const odd = plain(M.cleanSaver({ kind: "x", shadow: 900, textEvery: 0, brightness: 500, rest: 1e9, vary: -1, effects: ["none", "snow", "evil"], own: { layout: "evil" }, stockEffect: "$(x)" }))
  assert.deepEqual(odd, plain(M.cleanSaver({ effects: ["snow"], wallpaper: "https://x/a.png" })))
  for (const bad of [[], "x", 7, null]) assert.equal(kind(M.parseSettings(JSON.stringify({ saver: bad })), "t", ""), "stock")
})

test("the screensaver keeps a look of its own", () => {
  const s = M.parseSettings(JSON.stringify({ everywhere: { effect: "rain", clock: "flip", dim: 5 } }))
  const first = M.saverOptions(s, "t", "t/w")
  assert.deepEqual([first.own.effect, first.own.parts.clock.style, first.own.dim], ["rain", "flip", 5], "it starts as the lock's")
  const saved = M.saveSaver(s, first)
  const later = M.save(saved, "everywhere", "t", "t/w", { effect: "snow" })
  assert.equal(M.saverOptions(later, "t", "t/w").own.effect, "rain", "and does not follow it after")
  assert.deepEqual(plain(later.saver), plain(saved.saver))
  const v = M.saverValues(first)
  assert.deepEqual([v.effect, v.parts.box.style], ["rain", "hidden"])
  // Saved by the version before, which could borrow the lock's look.
  const old = M.parseSettings(JSON.stringify({ everywhere: { effect: "rain" }, saver: { kind: "look", source: "lock", date: false, own: { effect: "fog" } } }))
  const o = M.saverOptions(old, "t", "")
  assert.equal(o.own.effect, "rain")
  assert.equal(M.saverOptions(M.parseSettings(JSON.stringify(old)), "t", "").own.effect, "rain")
})

test("a screensaver from before there were designs looks the same", () => {
  const up = own => M.cleanSaver({ kind: "look", own })
  const bare = up({ clock: "off", hours: "24", date: "off", blur: 45, quotes: "off", effect: "snow", video: true, speed: 100 })
  assert.deepEqual([bare.id, bare.own.motion, bare.own.effect, bare.own.blur, bare.own.speed, bare.own.hours], ["picture", "clip", "snow", 45, undefined, "24"])
  const shown = D.shown(D.compose(M.saverValues(bare)))
  assert.ok(!shown.clock && !shown.date && !shown.quote && !shown.box)
  const full = up({ clock: "flip", date: "short" }), v = D.shown(D.compose(M.saverValues(full)))
  assert.ok(full.id === "corner" && v.clock && v.date && v.quote && full.own.parts.clock.style === "flip" && full.own.motion === "pan")
  for (const s of [bare, full]) assert.deepEqual(plain(M.cleanSaver(plain(s))), plain(s), "and stays as it is from then on")
})

test("screensavers: each is valid, says what it is, and brings its pictures", () => {
  const all = [...S.TOURS, ...S.ALIVE, ...S.MADE, ...S.DRAWN, ...S.STYLES], ids = all.map(s => s.id)
  assert.equal(new Set(ids).size, ids.length)
  assert.equal(new Set(all.map(s => s.name)).size, all.length, "no two with one name")
  // Each is where it belongs: a style shows any picture, a drawn one shows none.
  const scene = l => D.compose(M.saverValues(M.cleanSaver({ kind: "look", own: l.look }))).scene
  for (const l of S.STYLES) assert.ok(scene(l) === "wallpaper" && !l.look.picture, l.id)
  for (const l of S.DRAWN) assert.notEqual(scene(l), "wallpaper", l.id)
  for (const s of all) {
    assert.ok(s.name && s.about && !s.about.endsWith("."), s.id)
    const pick = s.pick && P.LIST.find(p => p.name === s.pick)
    assert.ok(!s.pick || pick, s.id)
    const look = S.TOURS.includes(s) ? Object.assign({}, S.QUIET, s.look) : pick ? P.look(pick, 1920, 1080) : s.look || S.PLAYED
    const whole = M.cleanSaver({ kind: "look", id: s.id, own: look })
    for (const key in look) if (key !== "parts") assert.deepEqual(plain(whole.own[key]), plain(look[key]), s.id + "." + key)
    assert.equal(whole.id, s.id)
    assert.deepEqual(plain(M.cleanSaver(plain(whole))), plain(whole), s.id)
  }
  for (const t of S.TOURS) for (const p of t.pictures) assert.match(p, /^[a-z0-9-]+\/[a-z0-9-]+\.(webp|jpg|png)$/)
})

test("a tour: each picture with its own colors, and nothing but pictures of this computer", () => {
  const bad = [{ picture: "https://x/a.png" }, { picture: "/a/b.sh" }, "x", null, {}]
  const s = M.cleanSaver({ kind: "look", each: 7, album: [{ picture: "/a/1.png", tones: "evil" }, ...bad, { picture: "/a/2.jpg" }], own: { design: "glide", effect: "rain" } })
  assert.deepEqual(plain(s.album), [{ picture: "/a/1.png", tones: "" }, { picture: "/a/2.jpg", tones: "" }])
  assert.equal(s.each, 45)
  assert.deepEqual([0, 1].map(i => M.saverValues(s, i).picture), ["/a/1.png", "/a/2.jpg"])
  assert.deepEqual([M.saverValues(s, 1, "snow").effect, M.saverValues(s, 1).effect], ["snow", "rain"], "the effect whose turn it is")
  assert.equal(M.cleanSaver({ album: Array(500).fill({ picture: "/a/1.png" }) }).album.length, 40)
  assert.equal(M.cleanSaver({ id: "../x", own: { design: "glide" } }).id, "")
  const mine = M.parseMineSavers(JSON.stringify({ looks: [], savers: [{ name: "a\nb", saver: s }, { name: 3 }, 4] }))
  assert.deepEqual([mine.length, mine[0].saver.album.length], [1, 2])
  for (const t of ["", "{", "[]", '{"savers":3}']) assert.equal(M.parseMineSavers(t).length, 0)
})

test("going back one save returns only its own part", () => {
  const now = M.parseSettings(JSON.stringify({ everywhere: { dim: 1 }, saver: { kind: "look" } }))
  const p = M.parsePrevious(JSON.stringify({ lock: { everywhere: { dim: 9, evil: 1 }, themes: { t: { dim: 2 } } }, saver: { kind: "none" }, times: { start: 60, lock: 120 } }))
  const back = M.withLockPart(now, p.lock)
  assert.deepEqual([plain(back.everywhere), plain(back.themes), back.saver.kind], [{ dim: 9 }, { t: { dim: 2 } }, "look"])
  assert.deepEqual([p.saver.kind, plain(p.times)], ["none", { start: 60, lock: 120 }])
  for (const bad of ["", "{", "[]", '{"lock":3,"saver":[]}']) assert.deepEqual(plain(M.parsePrevious(bad)), {})
  for (const bad of ["https://a/b.png", "/a/b.sh", "b.png", "/a\nb.png"]) assert.equal(M.localWallpaper(bad), "")
})

test("the lock never comes before the screensaver, and is never switched off", () => {
  for (const start of M.STARTS) for (const lock of [...M.LOCKS, 45]) {
    const t = M.timing(start, lock)
    assert.ok(t.start === start && t.lock > start && t.lock >= lock, `${start} ${lock}`)
  }
  assert.equal(M.timing(600, 0).lock, 0)
  assert.deepEqual(plain(M.parseTiming('{"idle":{"screensaver":60,"lock":"x"}}')), { start: 60, lock: 300 })
  assert.deepEqual(plain(M.parseTiming("{")), { start: 150, lock: 300 })
})

const D = vm.createContext({})
vm.runInContext(file("Designs.js").replace(".pragma library", ""), D)
const P = vm.createContext({}), S = vm.createContext({})
vm.runInContext(file("Picks.js").replace(/^\.pragma.*|^\.import.*/gm, ""), P)
vm.runInContext(file("Savers.js").replace(".pragma library", ""), S)

test("every design is complete, offered, and unchanged by cleaning", () => {
  assert.deepEqual(plain(D.LIST.map(d => d.id)), plain(M.OPTIONS.design.values.slice(1)))
  for (const d of plain(D.LIST)) {
    const c = plain(D.find(d.id))
    assert.equal(c.pieces.length, d.pieces.length)
    for (const key of ["id", "name", "about", "scene", "shade", "span"]) assert.equal(c[key], d[key])
    d.pieces.forEach((p, i) => { for (const key in p) assert.equal(c.pieces[i][key], p[key], d.id + " " + key) })
    for (const key in d.box) assert.equal(c.box[key], d.box[key], d.id + " box " + key)
    // Changed in every way, it still has its password box, and only known things.
    const all = {}
    for (const part in M.PARTS) all[part] = { show: true, scale: 2, at: "top-left", x: 0, y: 0, evil: 1 }
    const made = D.compose(M.fill({ design: d.id, parts: all, scene: "plain" }))
    assert.ok(made.box && made.scene === "plain" && !JSON.stringify(made).includes("evil"))
    for (const part of ["clock", "message", "calendar"]) assert.ok(D.shown(made)[part], d.id + " " + part)
  }
})

test("parts: only known values within bounds, always in one order", () => {
  const bad = { clock: { style: "x.qml", scale: 99, color: "red;", font: "a\nb", shadow: NaN, at: "nowhere", weight: "9" }, photo: { path: "https://x/y.png" }, evil: { show: true }, box: [], message: { text: "x".repeat(121) } }
  assert.deepEqual(plain(M.cleanParts(bad)), {})
  assert.equal(JSON.stringify(M.cleanParts({ box: { mark: "*" }, clock: { scale: 1, show: true } })), JSON.stringify(M.cleanParts({ clock: { show: true, scale: 1 }, box: { mark: "*" } })))
  assert.deepEqual(plain(M.parseMine('{"looks":[{"name":"a","look":{"design":"tall","evil":1}},{"name":7},null]}')), [{ name: "a", look: { design: "tall" } }])
  for (const text of ["", "[]", "{", '{"looks":7}']) assert.equal(M.parseMine(text).length, 0)
})

test("ready-made looks are valid, name real designs, and keep the clock on its spot", () => {
  assert.ok(P.LIST.length >= 20)
  for (const p of P.LIST) for (const [w, h] of [[3440, 1440], [1920, 1080], [1366, 768]]) {
    const look = plain(P.look(p, w, h)), v = plain(M.fill(look))
    assert.ok(D.LIST.some(d => d.id === look.design && !d.old), p.name)
    assert.deepEqual(plain(M.cleanParts(look.parts)), v.parts, p.name)
    for (const k in look) assert.deepEqual(v[k], look[k], p.name + " " + k)
    if (p.spot) { const g = Math.max(w / p.size[0], h / p.size[1]); assert.ok(Math.abs(v.parts.clock.x * h / 100 - (p.spot.x - .5) * p.size[0] * g) < 1, p.name) }
  }
})

test("ready-made clocks stay whole on upright screens", () => {
  for (const p of P.LIST.filter(p => p.spot)) for (const [w, h] of [[1080, 1920], [1440, 2560], [1200, 1920]]) {
    const u = Math.min(h / 100, w / 80), c = P.look(p, w, h).parts.clock, half = c.scale * 30 * (p.clock.style === "dots" ? 1.6 : 1.2)
    assert.ok(Math.abs(c.x) + half <= w / u / 2 || c.x === 0, p.name + " " + w)
  }
})

test("what is offered exists, and what is no longer offered still works", () => {
  for (const k in M.OFFERED) for (const v of M.OFFERED[k]) assert.ok((k === "clock" || k === "box" ? M.PARTS[k].style : M.OPTIONS[k]).values.includes(v), v)
  assert.ok(M.offered("effect", "bokeh").includes("bokeh") && !M.offered("effect", "snow").includes("bokeh"))
  for (const id of ["tiles", "dial", "classic"]) assert.equal(D.find(id).id, id)
})

test("colors give way to a picture only when they must, and the same way every time", () => {
  const B = {}; vm.createContext(B); vm.runInContext(file("Backdrop.js").replace(".pragma library", ""), B)
  const plainMap = (left, right) => ({ path: "/x", size: [1920, 1080], cells: Array.from({ length: 64 * 36 }, (_, i) => i % 64 < 32 ? left : right) })
  const white = [1, 1, 1], navy = [0.05, 0.08, 0.2], cream = [0.93, 0.88, 0.75], gold = [0.9, 0.85, 0.6]
  assert.equal(B.lost(white, [navy], false), 0)
  assert.equal(B.lost(cream, [cream], true), 1)
  for (const [color, back] of [[cream, gold], [white, white], [navy, navy], [[0.5, 0.5, 0.5], [0.5, 0.5, 0.5]], [[1, 0.6, 0.1], [0.95, 0.6, 0.2]]]) for (const small of [true, false]) {
    const to = B.way(color, [back], small), out = B.readable(color, [back], small, to)
    assert.equal(B.lost(out, [back], small), 0, `${color} on ${back}`)
    assert.ok(Array.from(out).every(v => v >= 0 && v <= 1))
  }
  // What stands well already is not touched.
  assert.ok(B.bears(white, [navy, navy, navy, gold], false))
  const map = plainMap(navy, gold), at = (x, w) => Array.from(B.behind(map, 3440, 1440, x, 100, w, 400).cells)
  assert.ok(at(0, 1000).every(c => c === navy) && at(2000, 1000).every(c => c === gold))
  // A quiet side beside one with something on it.
  const busy = { ...map, cells: map.cells.map((c, i) => i % 64 < 32 ? navy : (i + (i >> 6)) % 3 ? navy : gold) }
  assert.ok(B.busy(busy, 1920, 1080, 100, 100, 500, 800) < 0.72 * B.busy(busy, 1920, 1080, 1300, 100, 500, 800))
  for (const bad of ["", "{}", "null", '{"size":[1,1],"cells":"00"}', '{"size":[0,1],"cells":"' + "0".repeat(13824) + '"}']) assert.equal(B.parse(bad), null)
})

test("a design turned around keeps everything on the screen, and twice is once", () => {
  for (const d of D.LIST) {
    const one = plain(D.compose(M.fill({ design: d.id }))), two = plain(D.compose(M.fill({ design: d.id }), true))
    one.pieces.forEach((p, i) => { assert.equal(two.pieces[i].at, D.other(p.at)); assert.equal(two.pieces[i].x, -p.x || 0 * p.x) })
    assert.ok(["left", "right", ""].includes(D.side(one)))
    if (D.side(one)) assert.notEqual(D.side(one), D.side(two))
  }
  assert.equal(D.side(plain(D.compose(M.fill({ design: "tall" })))), "right")
  for (const id of ["cutout", "glass", "duo", "hush"]) assert.equal(D.side(plain(D.compose(M.fill({ design: id })))), "", id)
})

test("the letter grid spells the time", () => {
  const read = (part, hour) => { const lit = M.lettersLit(part, hour); return Object.keys(lit).map(i => M.LETTERS[i]).join("") }
  assert.equal(read(0, 9), "ITISNINEOCLOCK")
  assert.equal(read(25, 12), "ITISTWENTYFIVEPASTTWELVE")
  assert.equal(read(45, 5), "ITISAQUARTERTOFIVE")
})

test("how much of a day, week or year is over", () => {
  const noon = new Date(2026, 5, 17, 12)
  assert.equal(M.passed("day", noon, 1), 0.5)
  assert.ok(Math.abs(M.passed("week", noon, 1) - 2.5 / 7) < 0.01 && M.passed("month", new Date(2026, 0, 1), 0) === 0)
})

test("a hostile design cannot bring anything but bounded, known values", () => {
  for (const bad of [null, 7, [], {}, { id: "../x", pieces: [], box: {} }, { id: "a", pieces: {}, box: {} }, { id: "a", pieces: [], box: [] }]) assert.equal(D.clean(bad), null)
  const c = plain(D.clean({ id: "a", name: "<b>x</b>", scene: "/etc/passwd", span: -1, source: "evil.qml", box: { style: "x", w: 1e9, x: NaN, at: "__proto__" },
    pieces: [{ kind: "constructor" }, { kind: "Image", source: "x" }, { kind: "clock", size: 1e9, font: "constructor", weight: "9", source: "y" }, ...Array(99).fill({ kind: "date", show: "x" })] }))
  assert.equal(c.name, "bx/b")
  assert.deepEqual([c.scene, c.span, c.box.w, c.box.x, c.box.style, c.box.at, "source" in c], ["wallpaper", 40, 120, 0, "glass", "middle-center", false])
  const { kind, size, style, font, weight } = c.pieces[0]
  assert.deepEqual([kind, size, style, font, weight, "source" in c.pieces[0]], ["clock", 110, "digital", "theme", 400, false])
  assert.ok(c.pieces.length <= 40)
})

test("a design saves with its picture, colors and movement", () => {
  const tones = Array(12).fill("#ff102030").join(" ")
  const look = { design: "tall", picture: "/a/b c.webp", tones, motion: "zoom", pace: "fast", hours: "24" }
  assert.deepEqual(plain(M.save(none, "everywhere", "t", "t/w", look, true).everywhere), look)
  for (const bad of ["a.webp", "https://x/y.png", "/a.sh", "/a\n.png", 7]) assert.equal(M.fill({ picture: bad }).picture, "")
  for (const bad of ["red", tones + " #ff102030", "#ff10203"]) assert.equal(M.fill({ tones: bad }).tones, "")
})

test("designs move unless told not to, and the old switch still means the clip", () => {
  assert.equal(M.fill({ design: "tall" }).motion, "pan")
  assert.equal(M.fill({ layout: "big" }).motion, "still")
  assert.deepEqual([M.fill({ video: true }).motion, M.fill({ video: true }).video], ["clip", true])
  assert.deepEqual([M.fill({ video: true, motion: "still" }).video, M.fill({ motion: "clip" }).video], [false, true])
})

test("the picture never shows an edge, and keeps one pace from the start", () => {
  for (const motion of ["pan", "zoom"]) for (const most of [1.12, 1.28]) for (let t = 0; t < 4000; t += 0.7) {
    const p = M.pose(motion, t, most)
    assert.ok(p.zoom >= 1 && p.zoom <= most + 1e-9 && Math.abs(p.x) <= 1 && Math.abs(p.y) <= 1)
  }
  // The fastest corner of a 3440x1440 screen, in pixels a second.
  const at = (p, u, v) => [1720 * (p.zoom * u + (p.zoom - 1) * p.x), 720 * (p.zoom * v + (p.zoom - 1) * p.y)]
  const speed = (motion, t) => { const a = M.pose(motion, t, 1.28), b = M.pose(motion, t + 0.1, 1.28)
    return Math.max(...[[1, 1], [1, -1], [-1, 1], [-1, -1]].map(([u, v]) => { const c = at(a, u, v), d = at(b, u, v); return Math.hypot(c[0] - d[0], c[1] - d[1]) * 10 })) }
  const top = (motion, from, to) => { let m = 0; for (let t = from; t < to; t += 0.25) m = Math.max(m, speed(motion, t)); return m }
  for (const motion of ["pan", "zoom"]) {
    assert.deepEqual(plain(M.pose(motion, 0, 1.28)).zoom, 1)
    const start = top(motion, 0, 60), later = top(motion, 100, 700)
    assert.ok(start < later * 1.1 && start > later * 0.7, `${motion}: ${start} then ${later}`)
  }
  assert.ok(M.mostZoom(0.9, 1) === 1.12 && M.mostZoom(5, 1) === 1.28)
})

test("typefaces: each has a name, a file and settings within bounds; older names still work", async () => {
  const fs = await import("node:fs"), here = new URL("../../", import.meta.url)
  const said = JSON.parse(fs.readFileSync(new URL("i18n/en.json", here))), stage = fs.readFileSync(new URL("Stage.qml", here), "utf8")
  for (const f of D.CHOICES) {
    assert.ok(said["face." + f], f); assert.ok(D.FONTS[f] && D.FACES[f].family, f)
    assert.ok(M.valid("font", "@" + f)); assert.equal(D.face("@" + f), D.FACES[f])
  }
  for (const f in D.FACES) assert.ok(stage.includes(`root.fonts["${D.FILES[D.FACES[f].family]}"]`), f)
  for (const [, file] of stage.matchAll(/fonts\/([\w-]+\.ttf)/g)) assert.ok(fs.existsSync(new URL("fonts/" + file, here)), file)
  assert.equal(D.face("Outfit"), D.FACES.sans); assert.equal(D.face("Big Shoulders"), D.FACES.tall)
  assert.equal(D.face("Some Font").family, "Some Font"); assert.equal(D.face("theme").family, ""); assert.equal(D.face("constructor").family, "constructor")
  assert.equal(D.axes(D.FACES.didone, 100, 500).wght, 400); assert.equal(D.axes(D.FACES.sans, 300, 1000).opsz, 144)
  // A face brings the weight that suits it, unless one was chosen.
  const clock = parts => D.compose({ design: "hush", parts: { clock: parts } }).pieces.find(p => p.kind === "clock")
  assert.equal(clock({ font: "@round" }).weight, D.FACES.round.weight); assert.equal(clock({ font: "@round", weight: 200 }).weight, 200)
})

test("the theme's palette: read by name, kept by name", () => {
  const h = plain(M.hues('accent = "#ffffff"\nred = "#E95678"\nbright_red = "#000000"\nblue = "red;"\n  green = "#111111"\ncyan   = \'#59e1e3\' # x'))
  assert.deepEqual(h, { red: "#e95678", cyan: "#59e1e3" })
  for (const bad of [null, "", "red = 7"]) assert.deepEqual(plain(M.hues(bad)), {})
  for (const c of M.HUES) { assert.ok(M.valid("accent", c)); assert.ok(D.COLORS.includes(c)); assert.equal(M.cleanParts({ clock: { color: c } }).clock.color, c) }
  const nineteen = Array(19).fill("#ff102030").join(" ")
  assert.equal(M.fill({ tones: nineteen }).tones, nineteen)
  assert.equal(M.fill({ tones: Array(15).fill("#ff102030").join(" ") }).tones, "")
})

// People's files were written for this format. If this test fails, their looks
// would change with an update: give the new format another number instead.
test("looks that people made with format 1 stay as they are", () => {
  const D = vm.createContext({})
  vm.runInContext(file("Designs.js").replace(/^\.pragma.*|^\.import.*/gm, ""), D)
  const P = vm.createContext({ Model: M, Designs: D })
  vm.runInContext(file("Picks.js").replace(/^\.pragma.*|^\.import.*/gm, ""), P)
  const pack = JSON.parse(readFileSync(new URL("looks-1.json", import.meta.url), "utf8"))
  const entry = (e, size) => ({ look: {}, clock: {}, ...e, size })
  const [moon, city, planet] = pack.looks
  assert.deepEqual(plain(P.made(entry(moon, [4096, 2730]), false, 1920, 1080)), { design: "hush", parts: { clock:
    { at: "middle-center", x: 0, y: -14.57, scale: 0.47, pin: true, weight: 300 } }, mirror: "no", motion: "pan", pace: "slow", dim: 0 })
  assert.deepEqual(plain(P.made(entry(city), false, 1920, 1080)), { design: "duo", parts: { clock: { color: "white" }, date: { show: false } }, strength: 50, effect: "rain" })
  assert.deepEqual(plain(P.made(entry(planet), false, 1920, 1080)), { design: "space", parts: {}, accent: "#ffcc00" })
  for (const e of [...pack.looks, ...pack.screensavers]) assert.deepEqual(plain(P.mistakes(entry(e))), [])
  // What is not known is left out and told; a theme gets no say over the user's files and screen.
  const bad = entry({ look: { design: "nope", dim: 300, glitter: 1, screenOff: 0, parts: { clock: { size: 4 }, hat: {}, photo: { path: "/home/x/a.png", show: true } } }, clock: { color: "teal" } })
  assert.deepEqual(plain(P.made(bad, true, 1920, 1080)), { parts: { photo: { show: true } } })
  const told = plain(P.mistakes(bad)).join("\n")
  for (const words of ["look.design cannot be", "look.dim cannot be 300; it has to be a number from 0 to 90", "look.glitter is not known", "look.parts.clock.size is not known", "look.parts.hat is not known", "clock.color cannot be"])
    assert.ok(told.includes(words), words + "\n" + told)
})
