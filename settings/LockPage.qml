import QtQuick
import QtQuick.Controls as QQC
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import ".." as Lock
import "../LookModel.js" as Model
import "../Designs.js" as Designs
import "Choices.js" as Choices

// The lock screen, all on one page. In the middle it is drawn as it will be, and
// anything in it can be clicked and dragged. Below are the designs and pictures,
// on the right what can be changed about whatever is chosen.
Item {
  id: page
  property var app: null
  readonly property var words: app.words
  readonly property var values: app.values
  readonly property bool ours: app.lockKind === "own"
  // Below the preview: "ready", "picture", "style" or "mine".
  property string shelf: "ready"
  // What is being changed; empty is the list of everything.
  property string piece: ""
  // First what makes it look good; every single piece only when asked.
  property bool deep: false
  property string tab: "mood"
  // Every face, to choose from.
  FontLoader { source: Qt.resolvedUrl("../fonts/GoogleSansFlex.ttf") }
  FontLoader { source: Qt.resolvedUrl("../fonts/Unbounded.ttf") }
  FontLoader { source: Qt.resolvedUrl("../fonts/Bricolage.ttf") }
  FontLoader { source: Qt.resolvedUrl("../fonts/BodoniModa.ttf") }
  FontLoader { source: Qt.resolvedUrl("../fonts/Fraunces.ttf") }
  FontLoader { source: Qt.resolvedUrl("../fonts/Gloock.ttf") }
  FontLoader { source: Qt.resolvedUrl("../fonts/InstrumentSerif-Regular.ttf") }
  // Some clocks are drawn without a font.
  readonly property bool lettered: app.design.pieces.some(function(p) { return p.kind === "clock" && ["dots", "binary", "analog"].indexOf(p.style) === -1 })
  onLetteredChanged: if (!lettered && tab === "font") tab = "mood"
  // What a tab offers, each drawn on the look as it is.
  readonly property var choices: Choices.of(tab, values, app.design, function(key) { return words.t(key) })
  onPieceChanged: {
    options.contentY = 0
    if (piece === "background" && app.pictured) shelf = "picture"
  }
  onOursChanged: if (!ours) piece = ""

  function fontName(font) { return font.charAt(0) === "@" ? words.t("face." + font.slice(1)) : font }
  function spotFor(name) {
    var size = ({ clock: [60, 20], date: [36, 5], greeting: [36, 6], weather: [18, 10], quote: [70, 8], message: [30, 5], photo: [16, 16], music: [30, 9], calendar: [40, 40], progress: [70, 6] })[name]
    return size && view.scene ? view.scene.freeSpot(size[0], size[1]) : null
  }
  // The small pictures follow the draft, a moment after it has come to rest.
  property int beat: 0
  Timer { id: rest; interval: 350; onTriggered: page.beat += 1 }
  Connections { target: page.app; function onValuesChanged() { rest.restart() } }
  property var rested: values
  onBeatChanged: rested = page.app.values
  Component.onCompleted: rested = page.app.values

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }
  component Tile: PictureTile { ratio: page.app.screenHeight / page.app.screenWidth }

  Item {
    id: left
    height: parent.height
    anchors.left: parent.left
    anchors.right: side.left
    anchors.rightMargin: Style.space(20)

    // The lock's own view, drawn at the monitor's real size, then shrunk.
    Item {
      id: frame
      readonly property real ratio: Math.min(left.width / page.app.screenWidth, left.height * 0.55 / page.app.screenHeight)
      width: Math.round(page.app.screenWidth * ratio)
      height: Math.round(page.app.screenHeight * ratio)
      anchors.horizontalCenter: parent.horizontalCenter
      clip: true
      Lock.LockView {
        id: view
        objectName: "preview"
        width: page.app.screenWidth
        height: page.app.screenHeight
        transformOrigin: Item.TopLeft
        scale: frame.ratio
        inputEnabled: false
        displayAwake: page.visible
        preview: true
        look: page.ours ? page.app.lockLook : null
        backgroundPath: page.app.wallpaper
        backgroundVersion: page.app.stamp
        Binding { target: page.app; property: "turned"; value: view.scene ? view.scene.turned : false }
        videoPosterPath: page.app.poster
      }
      Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Util.alpha(Commons.Color.foreground, 0.25) }
      Handles { id: handles; objectName: "handles"; anchors.fill: parent; page: page; scene: view.scene; ratio: frame.ratio; visible: page.ours }
    }

    Shelves {
      id: shelves
      anchors.top: frame.bottom
      anchors.topMargin: Style.space(12)
      width: parent.width
      app: page.app
      shelf: page.shelf
      kept: page.app.mine.length
      about: page.words.t("shelf.about." + page.shelf)
      onChosen: function(shelf) { page.shelf = shelf }
      SearchableDropdown {
        id: themes
        objectName: "themes"
        visible: page.shelf === "picture"
        width: Style.space(230)
        showLabel: false
        options: [{ value: "*", label: page.words.t("picture.best") }].concat(page.app.catalog.themes.map(function(t) { return { value: t.value, label: t.value === page.app.catalog.theme ? page.words.t("theme.current").arg(t.label) : t.label } }))
        value: page.app.best.length ? "*" : page.app.catalog.theme
        onChanged: function(value) { this.value = value }
      }
      Button { visible: page.shelf === "picture"; text: page.words.t("picture.file"); bordered: true; focusable: true; onClicked: page.app.choosePicture("background") }
      TextField { id: naming; objectName: "naming"; visible: page.shelf === "mine" && page.ours; width: Style.space(170); maximumLength: 40; placeholderText: page.words.t("mine.name"); onAccepted: keep.clicked() }
      Button { id: keep; objectName: "keep"; visible: page.shelf === "mine" && page.ours; text: page.words.t("mine.keep"); iconText: "󰐕"; bordered: true; focusable: true; onClicked: { page.app.keepLook(naming.text); naming.text = "" } }
    }

    Flickable {
      id: rack
      anchors.top: shelves.bottom
      anchors.topMargin: Style.space(10)
      anchors.bottom: parent.bottom
      width: parent.width
      contentHeight: page.shelf === "ready" ? made.implicitHeight : page.shelf === "picture" ? pictures.implicitHeight : page.shelf === "mine" ? kept.implicitHeight : designs.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      QQC.ScrollBar.vertical: QQC.ScrollBar { policy: rack.contentHeight > rack.height ? QQC.ScrollBar.AlwaysOn : QQC.ScrollBar.AlwaysOff }
      readonly property int columns: Math.max(3, Math.min(8, Math.floor(width / Style.space(165))))
      readonly property real tileWidth: Math.floor((width - Style.space(14) - Style.space(10) * (columns - 1)) / columns)
      Connections { target: page; function onShelfChanged() { rack.contentY = 0 } }

      // A small lock screen of a design, or of a whole look.
      component Mini: Thumb {
        id: mini
        property string kind: ""        // a design's id, "stock", or "" with a look of its own
        property var given: null
        property var pick: null         // or one made for a wallpaper
        app: page.app; scroller: rack; shown: page.visible; beat: page.beat
        onPickChanged: look()
        reader: function() { return pick ? page.app.pickLook(pick) : given || (kind === page.app.values.design ? page.app.values : page.app.lookFor(kind)) }
      }

      // A design: a way to show the picture, or a scene drawn instead of one.
      component Design: Tile {
        id: card
        property var it: null
        objectName: "card-" + it.id
        width: rack.tileWidth
        name: it.name
        selected: page.ours && page.app.values.design === it.id
        inUse: page.app.inUse === it.id
        onChosen: page.app.pick(it.id)
        Mini { card: card; kind: card.it.id; lively: card.lively }
      }

      Section {
        id: designs
        visible: page.shelf === "style"
        columns: rack.columns
        property bool used: false
        onVisibleChanged: if (visible) used = true
        Repeater { model: designs.used ? page.app.cards : []; Design { required property var modelData; it: modelData } }
      }

      Column {
        id: made
        visible: page.shelf === "ready"
        width: parent.width
        spacing: Style.space(16)
        // One made for a picture, by OmaDusk, a theme or a person.
        component Made: Tile {
          id: ready
          required property var modelData
          objectName: "pick-" + modelData.name
          width: rack.tileWidth
          name: modelData.name
          selected: page.app.pickInUse !== null && page.app.pickInUse.id === modelData.id
          onChosen: page.app.takePick(modelData)
          Mini { card: ready; pick: ready.modelData; lively: ready.lively }
        }
        Section {
          visible: page.app.ownPicks.length > 0
          columns: rack.columns
          title: page.words.t("ready.yours")
          about: page.words.t("ready.yours.about")
          Repeater { model: page.app.ownPicks; Made { objectName: "own-" + modelData.name } }
        }
        Problems { app: page.app }
        Section {
          visible: page.app.picks.length > 0
          columns: rack.columns
          title: page.words.t("ready.made")
          about: page.words.t("ready.made.about")
          Repeater { model: page.app.picks; Made {} }
        }
        Section {
          columns: rack.columns
          title: page.words.t("ready.drawn")
          about: page.words.t("ready.drawn.about")
          Repeater { model: page.app.drawn; Design { required property var modelData; it: modelData } }
        }
        More { app: page.app; name: "more-looks"; count: page.app.morePicks }
        MakeYourOwn { app: page.app; name: "make-looks" }
      }

      Column {
        id: kept
        visible: page.shelf === "mine"
        width: parent.width
        spacing: Style.space(10)
        Hint { visible: page.app.mine.length === 0; text: page.words.t("mine.none") }
        Grid {
          columns: rack.columns
          spacing: Style.space(10)
          Repeater {
            model: page.app.mine
            Tile {
              id: own
              required property var modelData
              objectName: "mine-" + modelData.name
              width: rack.tileWidth
              name: modelData.name
              selected: page.ours && JSON.stringify(Model.fill(modelData.look)) === JSON.stringify(page.values)
              onChosen: page.app.takeLook(modelData)
              Mini { card: own; given: own.modelData.look; lively: own.lively }
              Button {
                property bool sure: false
                objectName: "drop-" + own.modelData.name
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 4
                visible: own.lively || hot || sure
                text: sure ? page.words.t("mine.sure") : "✕"
                background: Commons.Color.background
                bordered: true
                onClicked: if (sure) page.app.dropLook(own.modelData.name); else sure = true
                Timer { running: parent.sure; interval: 3000; onTriggered: parent.sure = false }
              }
            }
          }
        }
      }

      Grid {
        id: pictures
        visible: page.shelf === "picture"
        columns: rack.columns
        spacing: Style.space(10)
        property bool used: false
        onVisibleChanged: if (visible) used = true
        Repeater {
          model: !pictures.used ? [] : [{ value: "", label: page.words.t("picture.desktop") }]
            .concat(themes.value === "*" ? page.app.best : (page.app.entryFor(themes.value) || { wallpapers: [] }).wallpapers.filter(function(w) { return Model.localPicture(w.value) !== "" }))
          Tile {
            id: photo
            required property var modelData
            objectName: "picture-" + modelData.label
            width: rack.tileWidth
            name: modelData.value === "" ? modelData.label : Choices.title(modelData.value)
            badge: page.app.clipOf(modelData.value || page.app.wallpaper) !== "" ? page.words.t("picture.moves") : ""
            selected: page.app.pictured && page.values.picture === modelData.value
            onChosen: page.app.setPicture(modelData.value, page.app.entryFor(modelData.theme || themes.value))
            LightPicture { app: page.app; path: photo.modelData.value || (Util.isVideoPath(page.app.wallpaper) ? page.app.poster : page.app.wallpaper); pixels: 480 }
          }
        }
      }
    }
  }

  // One line of the list: what it is, how it is now, and for pieces that need
  // not be there, a switch.
  component Entry: Rectangle {
    id: entry
    property string name: ""
    property string says: ""
    property bool optional: false
    readonly property bool on: !optional || page.app.shown[name] === true
    objectName: "entry-" + name
    visible: page.deep && page.tab === "text"
    width: parent ? parent.width : 0
    height: Style.space(34)
    radius: Style.cornerRadius
    activeFocusOnTab: true
    color: Util.alpha(Commons.Color.foreground, over.containsMouse || activeFocus ? 0.12 : 0.05)
    border.width: activeFocus ? 1 : 0
    border.color: Commons.Color.accent
    function open() {
      if (!on) page.app.showPart(name, true, page.spotFor(name))
      page.piece = name
    }
    Keys.onReturnPressed: open()
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: entry.open() }
    Label { id: title; x: Style.space(12); anchors.verticalCenter: parent.verticalCenter; text: page.words.t("piece." + entry.name); opacity: entry.on ? 1 : 0.6 }
    Label {
      anchors.left: title.right; anchors.leftMargin: Style.space(12)
      anchors.right: tail.left; anchors.rightMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      horizontalAlignment: Text.AlignRight
      elide: Text.ElideRight
      text: entry.on ? entry.says : ""
      opacity: 0.6
      font.pixelSize: Style.font.caption
    }
    Item {
      id: tail
      anchors.right: parent.right
      width: entry.optional ? Style.space(48) : Style.space(26)
      height: parent.height
      Label { visible: !entry.optional; anchors.centerIn: parent; text: "󰅂"; opacity: 0.6 }
      Knob { visible: entry.optional; anchors.centerIn: parent; on: entry.on }
      MouseArea { objectName: "switch-" + entry.name; visible: entry.optional; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: page.app.showPart(entry.name, !entry.on, page.spotFor(entry.name)) }
    }
  }
  component Heading: Label { visible: page.deep && page.tab === "text"; topPadding: Style.space(8); font.pixelSize: Style.font.caption; opacity: 0.65 }

  Item {
    id: side
    anchors.right: parent.right
    height: parent.height
    width: Math.min(Style.space(380), parent.width * 0.36)

    // What this is, and the way back to the list.
    Item {
      id: top
      width: parent.width
      height: heading.height
      Column {
        id: heading
        width: parent.width
        spacing: Style.space(4)
        Row {
          visible: page.piece === ""
          spacing: Style.space(6)
          bottomPadding: Style.space(8)
          Button { objectName: "own-lock"; text: page.words.t("kind.own"); bordered: true; focusable: true; selected: page.ours; onClicked: page.app.pick(page.app.values.design) }
          Button { objectName: "plain-lock"; text: page.words.t("kind.stock"); bordered: true; focusable: true; selected: !page.ours; onClicked: page.app.pick("stock") }
        }
        Row {
          spacing: Style.space(10)
          Button { objectName: "back"; visible: page.piece !== ""; text: page.words.t("piece.back"); iconText: "󰅁"; bordered: true; focusable: true; onClicked: page.piece = "" }
          Label {
            anchors.verticalCenter: parent.verticalCenter
            text: page.piece ? page.words.t("piece." + page.piece) : page.ours ? page.app.pickInUse ? page.app.pickInUse.name : page.app.design.name : page.words.t("lock.kind.stock")
            font.pixelSize: Style.font.title * 1.15
            font.bold: true
          }
        }
        Hint { visible: page.piece === ""; text: page.ours ? page.words.t("hint.click") : page.words.t("lock.hint.stock") }
      }
    }

    Flickable {
      id: options
      anchors.top: top.bottom
      anchors.topMargin: Style.space(10)
      anchors.bottom: actions.top
      anchors.bottomMargin: Style.space(12)
      width: parent.width
      contentHeight: page.piece ? more.implicitHeight : entries.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      QQC.ScrollBar.vertical: QQC.ScrollBar { policy: options.contentHeight > options.height ? QQC.ScrollBar.AlwaysOn : QQC.ScrollBar.AlwaysOff }

      Column {
        id: entries
        visible: page.ours && page.piece === ""
        width: parent.width - Style.space(14)
        spacing: Style.space(3)
        readonly property var p: page.app.design
        function join(list) { return list.filter(Boolean).join(" · ") }
        // How it looks, then how it behaves.
        Repeater {
          model: [["mood", "effect"].concat(page.lettered ? ["font"] : []).concat(["color"]), ["text"].concat(page.app.pictured ? ["movement"] : []).concat(["locked"])]
          Row {
            id: tabs
            required property var modelData
            spacing: Style.space(6)
            bottomPadding: Style.space(3)
            Repeater {
              model: tabs.modelData
              Button {
                required property string modelData
                objectName: "tab-" + modelData
                text: page.words.t("tab." + modelData)
                bordered: true
                focusable: true
                selected: page.tab === modelData
                onClicked: { page.tab = modelData; options.contentY = 0 }
              }
            }
          }
        }
        Offers {
          visible: ["mood", "effect", "font"].indexOf(page.tab) !== -1
          app: page.app; tab: page.tab; choices: page.choices; shown: page.visible; beat: page.beat
          given: page.rested
          onChosen: function(look) { page.app.setMood(look) }
        }
        Amount { visible: page.tab === "mood" && page.app.pictured; title: page.words.t("option.blur"); value: page.values.blur; onPicked: function(v) { page.app.set("blur", v) } }
        Movement {
          visible: page.tab === "movement" && page.app.pictured
          app: page.app; from: page.app.lockLook; clip: page.app.clip; locks: true
          onPicked: function(key, value) { page.app.set(key, value) }
          onAgain: page.app.lockLook.still()
        }
        Column {
          visible: page.tab === "text"
          width: parent.width
          spacing: Style.space(10)
          Repeater {
            model: ["clock", "date", "quote", "weather"]
            Switch {
              required property string modelData
              objectName: "shows-" + modelData
              width: parent.width
              label: page.words.t("piece." + modelData)
              checked: page.app.shown[modelData] === true
              onClicked: page.app.showPart(modelData, !checked, page.spotFor(modelData))
            }
          }
          Pick {
            title: page.words.t("option.hours")
            answers: ["12", "24"].map(function(v) { return { value: v, label: page.words.t("hours." + v) } })
            current: page.values.hours
            onPicked: function(value) { page.app.set("hours", value) }
          }
          Pick {
            visible: page.app.clockSide !== ""
            objectName: "clock-side"
            title: page.words.t("option.mirror")
            answers: ["auto", "left", "right"].map(function(v) { return { value: v, label: page.words.t("mirror." + v) } })
            current: page.values.mirror === "auto" ? "auto" : (page.values.mirror === "yes") === (page.app.clockSide === "right") ? "left" : "right"
            onPicked: function(value) { page.app.set("mirror", value === "auto" ? "auto" : value === page.app.clockSide ? "no" : "yes") }
          }
        }
        Column {
          visible: page.tab === "color"
          width: parent.width
          spacing: Style.space(14)
          // The theme's palette both times: the clock itself, then what stands out.
          Colors {
            id: ofClock
            readonly property var clock: page.app.design.pieces.find(function(p) { return p.kind === "clock" }) || null
            objectName: "clock-colors"; prefix: "clock-color-"
            visible: clock !== null
            names: ["", "accent"].concat(Model.HUES, ["white", "black"])
            app: page.app; title: page.words.t(clock && clock.style === "cutout" ? "group.color.sheet" : "group.color.clock")
            current: (page.values.parts.clock || {}).color || ""
            onPicked: function(value) { page.app.setPart("clock", { color: value || undefined }) }
          }
          Colors {
            app: page.app; title: page.words.t("group.color")
            names: ["accent", "foreground"].concat(Model.HUES, ["#ffffff"])
            current: page.values.accent
            onPicked: function(value) { page.app.set("accent", value) }
          }
        }
        Item { width: 1; height: Style.space(6) }
        Button { objectName: "deeper"; visible: page.tab === "text"; width: parent.width; text: page.words.t(page.deep ? "deep.less" : "deep.more"); iconText: page.deep ? "󰅃" : "󰅀"; bordered: true; focusable: true; onClicked: page.deep = !page.deep }
        Item { width: 1; height: Style.space(4) }
        Entry { name: "background"; says: entries.join([page.words.t(page.app.pictured ? "motion." + page.values.motion : "scene." + entries.p.scene), page.values.effect !== "none" ? page.words.t("effect." + page.values.effect) : ""]) }
        Entry { name: "box"; says: page.words.t("box." + entries.p.box.style) }
        Entry { name: "colors"; says: page.values.font ? page.fontName(page.values.font) : page.words.t("font.design") }
        Heading { text: page.words.t("group.pieces") }
        Entry { name: "clock"; optional: true; says: { var c = entries.p.pieces.find(function(x) { return x.kind === "clock" }); return c ? page.words.t("clock." + c.style) + " · " + page.words.t("hours." + page.values.hours) : "" } }
        Repeater {
          model: ["date", "greeting", "message", "quote", "weather", "photo", "music", "calendar", "progress"]
          Entry { required property string modelData; name: modelData; optional: true }
        }
        Entry { name: "cards"; optional: true; visible: page.deep && page.tab === "text" && page.app.builtIn.cards === true }
        Entry { name: "typing"; visible: page.tab === "locked"; says: entries.join([page.values.typing !== "none" ? page.words.t("typing." + page.values.typing) : "", page.values.unlock !== "none" ? page.words.t("unlock." + page.values.unlock) : ""]) || page.words.t("summary.plain") }
        Entry { name: "off"; visible: page.tab === "locked"; says: page.words.t("screenOff." + page.values.screenOff) }
        Entry { name: "scope"; visible: page.tab === "locked"; says: page.words.t("scope.short." + page.app.scope) }
        Item { width: 1; height: Style.space(4) }
        Button { objectName: "reset-design"; visible: page.tab === "text" && page.app.reshaped; text: page.words.t("design.reset"); iconText: "󰑐"; bordered: true; focusable: true; onClicked: page.app.resetDesign() }
      }
      Details {
        id: more
        app: page.app
        spot: page.spotFor
        piece: page.piece
        visible: page.ours && page.piece !== ""
        width: parent.width - Style.space(14)
      }
    }

    Actions {
      id: actions
      anchors.bottom: parent.bottom
      width: parent.width
      words: page.words
      name: "lock"
      busy: page.app.switching
      changed: page.app.changed
      notice: page.app.lockNotice
      canGoBack: !!page.app.previous.lock && !page.app.switching
      onUse: page.app.saveLock()
      onTest: page.app.tryLock()
      onUndo: page.app.undoLock()
      onGoBack: page.app.previousLock()
    }
  }
}
