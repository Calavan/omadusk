import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../LookModel.js" as Model
import "../Designs.js" as Designs

// Everything that can be changed about one thing on the lock screen: a piece of
// the design, the background, or a habit of the whole. The page says which.
Column {
  id: page
  property var app: null
  property var spot: null            // the page's function that finds a free place
  property string piece: ""
  property bool more: false
  readonly property var values: app.values
  readonly property var words: app.words
  readonly property var own: app.parts[piece] || ({})
  readonly property var list: app.design.pieces.filter(function(p) { return p.part === page.piece && p.kind === page.piece })
  readonly property var main: list.length ? list[0] : ({})
  readonly property bool isPart: Model.PARTS[piece] !== undefined
  readonly property bool writes: isPart && Model.PARTS[piece].font !== undefined
  readonly property bool on: piece === "box" || app.shown[piece] === true
  onPieceChanged: more = false
  spacing: Style.space(18)

  function put(key, value) { var c = {}; c[key] = value; app.setPart(piece, c) }
  function answers(kind, list) { return list.map(function(v) { return { value: v, label: words.t(kind + "." + v) } }) }

  component Ask: Pick {
    property string option: ""
    property var allowed: Model.OPTIONS[option].values
    title: page.words.t("option." + option)
    answers: page.answers(option, allowed)
    current: page.values[option]
    onPicked: function(value) { page.app.set(option, value) }
  }
  component Level: Amount {
    property string option: ""
    title: page.words.t("option." + option)
    least: Model.OPTIONS[option].range[0]
    most: Model.OPTIONS[option].range[1]
    value: page.values[option]
    onPicked: function(value) { page.app.set(option, value) }
  }
  component Flag: Switch {
    property string key: ""
    label: page.words.t("part." + key)
    checked: page.own[key] === true
    onClicked: page.put(key, !checked)
  }
  component Fonts: Column {
    id: fonts
    property string value: ""
    signal chosen(string value)
    width: parent ? parent.width : 0
    spacing: Style.space(6)
    Pick { title: page.words.t("option.font") }
    SearchableDropdown {
      width: parent.width
      showLabel: false
      options: [{ value: "", label: page.words.t("font.design") }].concat(Designs.CHOICES.map(function(f) { return { value: "@" + f, label: page.words.t("face." + f) } })).concat(Qt.fontFamilies().map(function(f) { return { value: f, label: f } }))
      value: fonts.value
      onChanged: function(value) { fonts.chosen(value) }
    }
  }

  // ---- The background ----

  Column {
    visible: page.piece === "background"
    width: parent.width
    spacing: page.spacing
    Pick {
      title: page.words.t("option.scene")
      answers: page.answers("scene", Model.offered("scene", page.app.design.scene))
      current: page.app.design.scene
      hint: page.words.t(page.app.pictured ? "hint.scene.picture" : "hint.scene.drawn")
      onPicked: function(value) { page.app.set("scene", value) }
    }
    Movement {
      visible: page.app.pictured
      prefix: "detail-"
      app: page.app; from: page.app.lockLook; clip: page.app.clip; locks: true
      onPicked: function(key, value) { page.app.set(key, value) }
      onAgain: page.app.lockLook.still()
    }
    Level { visible: page.app.pictured; option: "blur" }
    Level { visible: page.app.pictured; option: "dim" }
    Ask { option: "effect"; allowed: Model.offered("effect", page.values.effect) }
    Level { visible: page.values.effect !== "none" && page.values.effect !== "water"; option: "strength" }
    Level { visible: page.values.effect !== "none" && page.values.effect !== "water"; option: "effectSpeed" }
  }

  // ---- A piece of the design ----

  Switch {
    visible: page.isPart && page.piece !== "box"
    width: parent.width
    label: page.words.t("part.show")
    checked: page.on
    onClicked: page.app.showPart(page.piece, !checked, page.spot(page.piece))
  }
  Hint { visible: page.on && page.piece === "weather"; text: page.words.t(page.app.lockLook.weather ? "hint.weather" : "hint.weather.none") }
  Hint { visible: page.on && page.piece === "music"; text: page.words.t("hint.music") }

  Column {
    visible: page.isPart && page.on
    width: parent.width
    spacing: page.spacing

    Pick {
      visible: page.piece === "clock"
      name: "clock-style"
      title: page.words.t("part.style")
      answers: page.piece === "clock" ? page.answers("clock", Model.offered("clock", page.main.style)) : []
      current: page.main.style
      onPicked: function(value) { page.put("style", value) }
    }
    Pick {
      visible: page.piece === "box"
      title: page.words.t("part.style")
      answers: page.answers("box", Model.offered("box", page.app.design.box.style))
      current: page.app.design.box.style
      onPicked: function(value) { page.put("style", value) }
    }
    Ask { visible: page.piece === "clock"; option: "hours" }
    Flag { visible: page.piece === "clock" && ["analog", "letters", "words", "flip"].indexOf(page.main.style) === -1; key: "seconds" }
    Pick {
      visible: page.piece === "date" && page.list.length === 1
      title: page.words.t("part.format")
      answers: Model.PARTS.date.format.values.map(function(f) { return { value: f, label: page.app.lockLook.now.toLocaleDateString(Qt.locale(Commons.I18n.formatLocale),
        ({ long: "dddd, MMMM d", short: "ddd, MMM d", weekday: "dddd", monthday: "MMMM d, yyyy", numbers: "d.M.yyyy", iso: "yyyy-MM-dd" })[f]) } })
      current: page.main.show
      onPicked: function(value) { page.put("format", value) }
    }
    Column {
      visible: page.piece === "message"
      width: parent.width
      spacing: Style.space(6)
      Pick { title: page.words.t("part.text") }
      TextField {
        objectName: "message"
        width: parent.width
        maximumLength: 120
        placeholderText: page.words.t("message.sample")
        text: page.piece === "message" ? page.own.text || "" : ""
        onTextEdited: page.put("text", text)
      }
      Hint { text: page.words.t("hint.message") }
    }
    Column {
      visible: page.piece === "quote"
      width: parent.width
      spacing: page.spacing
      Ask { option: "quotes"; allowed: ["daily", "lock"] }
      Button { text: page.words.t("quotes.edit"); bordered: true; focusable: true; onClicked: page.app.editQuotes() }
    }
    Column {
      visible: page.piece === "photo"
      width: parent.width
      spacing: page.spacing
      Button { text: page.words.t("avatar.choose"); bordered: true; focusable: true; onClicked: page.app.choosePicture("avatar") }
      Hint { text: page.piece === "photo" && page.own.path ? page.own.path.split("/").pop() : page.words.t("avatar.initial") }
      Pick {
        title: page.words.t("part.shape")
        answers: page.answers("shape", Model.PARTS.photo.shape.values)
        current: page.own.shape || "round"
        onPicked: function(value) { page.put("shape", value) }
      }
      Flag { visible: (page.own.shape || "round") === "round"; key: "ring" }
    }
    Pick {
      visible: page.piece === "music"
      title: page.words.t("option.nowPlaying")
      answers: page.answers("nowPlaying", ["full", "hidden"])
      current: page.own.detail || "full"
      onPicked: function(value) { page.put("detail", value) }
    }
    Pick {
      visible: page.piece === "progress"
      title: page.words.t("part.of")
      answers: page.answers("of", Model.PARTS.progress.of.values)
      current: page.main.of
      onPicked: function(value) { page.put("of", value) }
    }
    Switch {
      visible: page.piece === "calendar"
      width: parent.width
      label: page.words.t("part.card")
        checked: page.main.card === true
      onClicked: page.put("card", !checked)
    }

    Column {
      visible: page.piece === "box"
      width: parent.width
      spacing: page.spacing
      Pick {
        title: page.words.t("part.mark")
        answers: Model.PARTS.box.mark.values.map(function(m) { return { value: m, label: m === "none" ? page.words.t("mark.none") : m } })
        current: page.own.mark || "●"
        hint: page.own.mark === "none" ? page.words.t("hint.mark.none") : ""
        onPicked: function(value) { page.put("mark", value) }
      }
      Column {
        width: parent.width
        spacing: Style.space(6)
        Pick { title: page.words.t("part.words") }
        TextField {
          width: parent.width
          maximumLength: 40
          placeholderText: Commons.I18n.t("lock.enterPassword")
          text: page.piece === "box" ? page.own.words || "" : ""
          onTextEdited: page.put("words", text === "" ? undefined : text)
        }
      }
    }

    Flag { visible: page.app.pictured && page.piece !== "box" && page.piece !== "cards" && page.main.style !== "cutout" && page.main.style !== "liquid"; key: "pin" }
    Amount { visible: page.piece !== "cards"; objectName: "size"; title: page.words.t("part.scale"); least: 30; most: 300; value: Math.round((page.own.scale || 1) * 100); onPicked: function(v) { page.put("scale", v / 100) } }
    Amount { visible: page.piece === "box" || page.piece === "quote"; title: page.words.t("part.wide"); least: 60; most: 200; value: Math.round((page.own.wide || 1) * 100); onPicked: function(v) { page.put("wide", v / 100) } }
    Colors {
      visible: page.piece !== "photo"
      app: page.app
      title: page.words.t(page.piece === "box" ? "part.color.box" : "part.color")
      current: page.own.color || ""
      onPicked: function(value) { page.put("color", value || undefined) }
    }
    Colors {
      visible: page.piece === "clock" && ["neon", "tubes", "dots", "binary"].indexOf(page.main.style) === -1
      app: page.app
      title: page.words.t("part.second")
      current: page.own.second || ""
      onPicked: function(value) { page.put("second", value || undefined) }
    }
    Fonts { visible: page.writes; value: page.own.font || ""; onChosen: function(value) { page.put("font", value || undefined) } }
    Amount { visible: page.writes; title: page.words.t("part.weight"); least: 100; most: 900; step: 100; unit: ""; value: page.main.weight || 400; onPicked: function(v) { page.put("weight", v) } }

    Column {
      visible: page.piece !== "cards"
      width: parent.width
      spacing: Style.space(6)
      Pick { title: page.words.t("part.place"); hint: "" }
      Row {
        spacing: Style.space(12)
        Grid {
          columns: 3
          spacing: Style.space(3)
          Repeater {
            model: Model.POSITIONS.slice(1)
            Button {
              required property string modelData
              objectName: "place-" + modelData
              width: Style.space(38)
              text: page.words.t("position." + modelData)
              bordered: true
              focusable: true
              selected: page.own.at === modelData
              onClicked: {
                var v = modelData.split("-")
                page.app.setPart(page.piece, { at: modelData, x: v[1] === "left" ? 8 : v[1] === "right" ? -8 : 0, y: v[0] === "top" ? 8 : v[0] === "bottom" ? -8 : 0 })
              }
            }
          }
        }
        Hint { width: page.width - Style.space(150); text: page.words.t("hint.place") }
      }
      Button { visible: page.own.at !== undefined; text: page.words.t("place.reset"); bordered: true; focusable: true; onClicked: page.app.setPart(page.piece, { at: undefined, x: undefined, y: undefined }) }
    }
  }

  // ---- Less often needed ----

  Button {
    objectName: "more"
    visible: page.piece === "background" || (page.isPart && page.on && page.piece !== "cards")
    width: parent.width
    text: page.words.t(page.more ? "details.less" : "details.more")
    iconText: page.more ? "󰅀" : "󰅂"
    bordered: true
    focusable: true
    onClicked: page.more = !page.more
  }
  Column {
    visible: page.more && page.piece === "background"
    width: parent.width
    spacing: page.spacing
    Level { option: "vivid" }
    Level { visible: page.app.pictured; option: "contrast" }
    Level { option: "tint" }
    Level { option: "vignette" }
    Pick {
      title: page.words.t("option.shade")
      answers: page.answers("shade", Model.OPTIONS.shade.values.slice(1))
      current: page.app.design.shade
      onPicked: function(value) { page.app.set("shade", value) }
    }
  }
  Column {
    visible: page.isPart && page.on && (page.more || page.piece === "cards")
    width: parent.width
    spacing: page.spacing
    Flag { visible: page.writes; key: "italic" }
    Flag { visible: page.writes; key: "caps" }
    Amount { visible: page.writes; title: page.words.t("part.spacing"); least: -10; most: 50; step: 1; value: page.main.spacing || 0; onPicked: function(v) { page.put("spacing", v) } }
    Pick {
      visible: page.piece === "quote" || page.piece === "message" || page.piece === "box"
      title: page.words.t("part.align")
      answers: page.answers("align", page.piece === "box" ? ["left", "center"] : Model.PARTS.quote.align.values)
      current: page.piece === "box" ? page.own.align || (["underline", "terminal"].indexOf(page.app.design.box.style) !== -1 ? "left" : "center") : page.main.align
      onPicked: function(value) { page.put("align", value) }
    }
    Amount { visible: page.piece !== "box" && page.piece !== "cards"; title: page.words.t("part.shadow"); value: page.main.shadow || 0; onPicked: function(v) { page.put("shadow", v) } }
    Amount { visible: page.piece !== "cards"; title: page.words.t("part.opacity"); least: 10; value: page.own.opacity || page.main.opacity || 100; onPicked: function(v) { page.put("opacity", v) } }
    Amount { visible: page.piece === "cards"; title: page.words.t("part.strength"); value: page.own.opacity !== undefined ? page.own.opacity : 44; onPicked: function(v) { page.put("opacity", v) } }
    Amount { visible: page.piece === "cards"; title: page.words.t("part.round"); most: 12; step: 1; unit: ""; value: page.own.round !== undefined ? page.own.round : 2; onPicked: function(v) { page.put("round", v) } }
    Amount { visible: page.piece === "box"; title: page.words.t("part.round"); most: 50; value: page.own.round !== undefined ? page.own.round : ({ pill: 50, glass: 30, frame: 10, solid: 15 })[page.app.design.box.style] || 0; onPicked: function(v) { page.put("round", v) } }
    Amount { visible: page.piece === "box" && page.app.design.box.style !== "glass"; title: page.words.t("part.fill"); value: page.own.fill !== undefined ? page.own.fill : ({ pill: 42, frame: 55, solid: 100, stock: 80 })[page.app.design.box.style] || 0; onPicked: function(v) { page.put("fill", v) } }
    Amount { visible: page.piece === "box"; title: page.words.t("part.line"); most: 10; step: 1; unit: ""; value: page.own.line !== undefined ? page.own.line : ({ dots: 0, hidden: 0, terminal: 0, solid: 0, underline: 2, stock: 2 })[page.app.design.box.style] !== undefined ? ({ dots: 0, hidden: 0, terminal: 0, solid: 0, underline: 2, stock: 2 })[page.app.design.box.style] : 1; onPicked: function(v) { page.put("line", v) } }
  }
  Button {
    objectName: "reset-part"
    visible: page.isPart && Object.keys(page.own).length > 0
    text: page.words.t("part.reset")
    iconText: "󰑐"
    bordered: true
    focusable: true
    onClicked: page.app.resetPart(page.piece)
  }

  // ---- For the whole screen ----

  Column {
    visible: page.piece === "colors"
    width: parent.width
    spacing: page.spacing
    Colors {
      app: page.app
      title: page.words.t("option.accent")
      names: ["accent", "foreground"].concat(Model.HUES, ["#ffffff"])
      current: page.values.accent
      onPicked: function(value) { page.app.set("accent", value) }
    }
    Hint { text: page.words.t("hint.accent") }
    Fonts { value: page.values.font; onChosen: function(value) { page.app.set("font", value) } }
    Hint { text: page.words.t("hint.font") }
  }
  Column {
    visible: page.piece === "typing"
    width: parent.width
    spacing: page.spacing
    Ask { option: "typing" }
    Ask { option: "unlock" }
    Hint { text: page.words.t("hint.typing") }
  }
  Ask { visible: page.piece === "off"; option: "screenOff"; hint: page.words.t("hint.screenOff") }
  Pick {
    visible: page.piece === "scope"
    title: page.words.t("scope.question")
    answers: [{ value: "everywhere", label: page.words.t("scope.pick.everywhere") },
      { value: "theme", label: page.words.t("scope.pick.theme").arg((page.app.entryFor(page.app.theme) || { label: "" }).label) },
      { value: "wallpaper", label: page.words.t("scope.pick.wallpaper") }]
    current: page.app.scope
    hint: page.app.others > 0 ? page.words.tn("scope.replaces", page.app.others).arg(page.app.others) : ""
    onPicked: function(value) { page.app.setScope(value) }
  }
}
