import QtQuick
import QtQuick.Controls as QQC
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import ".." as Lock
import "../LookModel.js" as Model
import "../Designs.js" as Designs
import "Choices.js" as Choices

// The screensaver, laid out as the lock's page is: how it looks, playing; below
// it what there is to choose from; on the right what can be changed about it.
Item {
  id: page
  property var app: null
  readonly property var words: app.words
  readonly property var saver: app.saver
  readonly property bool ours: saver.kind === "look"
  readonly property var values: app.saverValues
  readonly property var design: Designs.compose(values)
  readonly property var piece: design.pieces.find(function(p) { return p.kind === "clock" }) || null
  readonly property bool pictured: design.scene === "wallpaper"
  readonly property bool touring: pictured && saver.album.length > 1
  // Below the preview: "ready", "picture", "style" or "mine".
  property string shelf: "ready"
  property string tab: "mood"
  // What can be changed about it: how it looks, and how it behaves.
  readonly property var looks: ours ? ["mood", "effect"].concat(lettered ? ["font"] : []).concat(["color"]) : []
  readonly property var ways: saver.kind === "stock" ? ["stock", "when"] : ours ? ["text"].concat(pictured ? ["movement"] : []).concat(["when"]) : ["when"]
  readonly property string at: looks.concat(ways).indexOf(tab) !== -1 ? tab : looks.concat(ways)[0]
  readonly property bool lettered: !!piece && ["dots", "binary", "analog"].indexOf(piece.style) === -1
  readonly property var choices: Choices.of(at, values, design, function(key) { return words.t(key) })
  function setPart(name, change) {
    var parts = Object.assign({}, saver.own.parts)
    parts[name] = Object.assign({}, parts[name], change)
    app.setOwn({ parts: parts }, name)
  }
  // The user's own logo, or the one Omarchy comes with.
  readonly property string logo: (ownLogo.loaded ? ownLogo.text() : stockLogo.text()).slice(0, 20000).replace(/\s+$/, "")
  FileView { id: ownLogo; path: Quickshell.env("HOME") + "/.config/omarchy/branding/screensaver.txt"; printErrors: false; watchChanges: true; onFileChanged: reload() }
  FileView { id: stockLogo; path: "/usr/share/omarchy/logo.txt"; printErrors: false; blockLoading: true }

  // The small pictures follow the draft, a moment after it has come to rest.
  property int beat: 0
  Timer { id: rest; interval: 350; onTriggered: page.beat += 1 }
  Connections { target: page.app; function onSaverValuesChanged() { rest.restart() } }
  property var rested: values
  onBeatChanged: rested = page.app.saverValues
  Component.onCompleted: rested = page.app.saverValues
  // Another one is seen from its beginning.
  readonly property string which: JSON.stringify([saver.id, saver.album.map(function(p) { return p.picture }), saver.each, saver.wallpaper, saver.own.picture])
  onWhichChanged: if (playing.item) playing.item.time = 0

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }
  component Tile: PictureTile { ratio: page.app.screenHeight / page.app.screenWidth }
  // Omarchy's, by its logo.
  component Logo: Rectangle {
    color: "black"
    Text {
      textFormat: Text.PlainText
      anchors.centerIn: parent
      text: page.logo
      color: Commons.Color.accent
      font.family: Style.font.family
      font.pixelSize: 20
      lineHeight: 0.9
      scale: Math.min(1, parent.width * 0.6 / Math.max(1, implicitWidth), parent.height * 0.6 / Math.max(1, implicitHeight))
    }
  }

  Item {
    id: left
    height: parent.height
    anchors.left: parent.left
    anchors.right: side.left
    anchors.rightMargin: Style.space(20)

    // Drawn at the monitor's real size, then shrunk.
    Item {
      id: frame
      objectName: "saver-preview"
      readonly property real ratio: Math.min(left.width / page.app.screenWidth, left.height * 0.55 / page.app.screenHeight)
      width: Math.round(page.app.screenWidth * ratio)
      height: Math.round(page.app.screenHeight * ratio)
      anchors.horizontalCenter: parent.horizontalCenter
      clip: true
      Rectangle { anchors.fill: parent; color: "black" }
      Logo { anchors.fill: parent; visible: page.saver.kind === "stock" }
      Label { anchors.centerIn: parent; visible: page.saver.kind === "none"; text: page.words.t("saver.preview.none"); color: "white"; opacity: 0.7 }
      Loader {
        id: playing
        width: page.app.screenWidth
        height: page.app.screenHeight
        transformOrigin: Item.TopLeft
        scale: frame.ratio
        active: page.visible && page.app.catalog.theme !== "" && page.ours
        sourceComponent: Lock.Saver {
          look: page.app.saverLook
          backgroundPath: page.app.saverPicture
          posterPath: page.app.saverStill
        }
      }
      Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Util.alpha(Commons.Color.foreground, 0.25) }
      MouseArea { anchors.fill: parent; hoverEnabled: true }
    }

    Filmstrip {
      id: film
      visible: page.ours && page.touring
      anchors.top: frame.bottom
      anchors.topMargin: Style.space(10)
      width: parent.width
      app: page.app
      every: page.words.t("saver.each." + page.saver.each)
      album: page.touring ? page.saver.album : []
      name: page.app.saverTour ? page.app.saverTour.name : page.words.t("tour.own")
      current: playing.item ? playing.item.slide : 0
      onGo: function(index) { if (playing.item) playing.item.time = index * page.saver.each + 0.01 }
      onDrop: function(index) { page.app.leaveOut(index) }
    }

    Shelves {
      id: shelves
      anchors.top: film.visible ? film.bottom : frame.bottom
      anchors.topMargin: Style.space(12)
      width: parent.width
      app: page.app
      prefix: "saver-"
      shelf: page.shelf
      kept: page.app.mineSavers.length
      about: page.words.t(page.touring && page.shelf !== "ready" && page.shelf !== "mine" ? "shelf.about." + page.shelf + ".tour" : "shelf.about." + page.shelf)
      onChosen: function(shelf) { page.shelf = shelf }
      SearchableDropdown {
        id: themes
        objectName: "saver-themes"
        visible: page.shelf === "picture"
        width: Style.space(230)
        showLabel: false
        options: [{ value: "*", label: page.words.t("picture.best") }].concat(page.app.catalog.themes.map(function(t) { return { value: t.value, label: t.value === page.app.catalog.theme ? page.words.t("theme.current").arg(t.label) : t.label } }))
        value: page.app.best.length ? "*" : page.app.catalog.theme
        onChanged: function(value) { this.value = value }
      }
      Button { visible: page.shelf === "picture"; text: page.words.t("saver.file"); bordered: true; focusable: true; onClicked: page.app.choosePicture("saver") }
      TextField { id: naming; objectName: "saver-naming"; visible: page.shelf === "mine" && page.ours; width: Style.space(170); maximumLength: 40; placeholderText: page.words.t("mine.name"); onAccepted: keep.clicked() }
      Button { id: keep; objectName: "saver-keep"; visible: page.shelf === "mine" && page.ours; text: page.words.t("mine.keep"); iconText: "󰐕"; bordered: true; focusable: true; onClicked: { page.app.keepSaver(naming.text); naming.text = "" } }
    }

    Flickable {
      id: rack
      anchors.top: shelves.bottom
      anchors.topMargin: Style.space(10)
      anchors.bottom: parent.bottom
      width: parent.width
      contentHeight: page.shelf === "picture" ? pictures.implicitHeight : page.shelf === "mine" ? kept.implicitHeight : page.shelf === "ready" ? made.implicitHeight : designs.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      QQC.ScrollBar.vertical: QQC.ScrollBar { policy: rack.contentHeight > rack.height ? QQC.ScrollBar.AlwaysOn : QQC.ScrollBar.AlwaysOff }
      readonly property int columns: Math.max(3, Math.min(8, Math.floor(width / Style.space(165))))
      readonly property real tileWidth: Math.floor((width - Style.space(14) - Style.space(10) * (columns - 1)) / columns)
      Connections { target: page; function onShelfChanged() { rack.contentY = 0 } }

      // One to choose. `entry` is of Savers.js, as Settings.qml prepared it.
      component Choice: Tile {
        id: one
        property var entry: null
        // Complete choices, for those kept under a name.
        property var given: null
        width: rack.tileWidth
        name: entry ? entry.name : ""
        readonly property var album: given ? given.album : entry && entry.album ? entry.album : []
        badge: album.length > 1 ? page.words.t("tour.count").arg(album.length) : ""
        selected: page.ours && !!entry && page.saver.id === entry.id
        inUse: !!entry && page.app.savedSaver.kind === "look" && page.app.savedSaver.id === entry.id
        onChosen: if (given) page.app.setSaver(given); else page.app.takeSaver(entry)
        readonly property alias near: small.near
        Thumb {
          id: small
          app: page.app; card: one.given || one.entry ? one : null; scroller: rack; shown: page.visible; lively: one.lively; beat: page.beat
          reader: function() { return one.given || one.entry ? Model.saverValues(one.given || page.app.saverFrom(one.entry)) : {} }
        }
        // Some of what else a tour has, so that it looks like more than one picture.
        Column {
          visible: one.album.length > 3
          anchors.right: parent.right
          width: Math.round(parent.width * 0.27)
          Repeater {
            model: one.album.length > 3 ? 3 : 0
            Item {
              required property int index
              width: parent.width
              height: Math.ceil(one.width * one.ratio / 3)
              Rectangle { anchors.fill: parent; color: Commons.Color.background }
              LightPicture {
                anchors.leftMargin: 2
                anchors.topMargin: index ? 2 : 0
                app: page.app
                path: one.near ? one.album[Math.round((index + 1) * (one.album.length - 1) / 3)].picture : ""
                pixels: 160
              }
            }
          }
        }
      }

      Column {
        id: made
        visible: page.shelf === "ready"
        width: parent.width
        spacing: Style.space(16)
        property bool used: false
        Component.onCompleted: if (visible) used = true
        onVisibleChanged: if (visible) used = true
        Repeater {
          model: !made.used ? [] : [["yours", page.app.ownSavers], ["tours", page.app.saverTours], ["alive", page.app.saverAlive], ["made", page.app.saverMade], ["drawn", page.app.saverDrawn]].filter(function(g) { return g[1].length > 0 })
          Section {
            id: group
            required property var modelData
            columns: rack.columns
            title: page.words.t("ready." + modelData[0])
            about: page.words.t("ready." + modelData[0] + ".about")
            Repeater {
              model: group.modelData[1]
              Choice { required property var modelData; objectName: "saver-" + modelData.id; entry: modelData }
            }
          }
        }
        More { app: page.app; name: "saver-more-looks"; count: page.app.moreSavers }
        MakeYourOwn { app: page.app; name: "saver-make-looks" }
      }
      Section {
        id: designs
        visible: page.shelf === "style"
        columns: rack.columns
        property bool used: false
        onVisibleChanged: if (visible) used = true
        Repeater {
          model: designs.used ? page.app.saverCards : []
          Choice { required property var modelData; objectName: "saver-" + modelData.id; entry: modelData }
        }
      }
      Column {
        id: kept
        visible: page.shelf === "mine"
        width: parent.width
        spacing: Style.space(10)
        Hint { visible: page.app.mineSavers.length === 0; text: page.words.t("saver.mine.none") }
        Grid {
          columns: rack.columns
          spacing: Style.space(10)
          Choice { visible: entry !== null; objectName: "saver-match"; entry: page.app.likeLock }
          Repeater {
            model: page.app.mineSavers
            Choice {
              id: own
              required property var modelData
              objectName: "saver-mine-" + modelData.name
              name: modelData.name
              given: modelData.saver
              selected: page.ours && JSON.stringify(modelData.saver.own) === JSON.stringify(page.saver.own) && JSON.stringify(modelData.saver.album) === JSON.stringify(page.saver.album)
              Button {
                property bool sure: false
                objectName: "saver-drop-" + own.modelData.name
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 4
                visible: own.lively || hot || sure
                text: sure ? page.words.t("mine.sure") : "✕"
                background: Commons.Color.background
                bordered: true
                onClicked: if (sure) page.app.dropSaver(own.modelData.name); else sure = true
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
            objectName: "saver-picture-" + (modelData.value === "" ? "desktop" : modelData.label)
            width: rack.tileWidth
            name: modelData.value === "" ? modelData.label : Choices.title(modelData.value)
            badge: page.app.clipOf(modelData.value || page.app.catalog.wallpaper) !== "" ? page.words.t("picture.moves") : ""
            selected: page.ours && page.pictured && !page.touring && page.saver.wallpaper === "" && (page.saver.own.picture || "") === modelData.value
            onChosen: page.app.setSaverPicture(modelData.value, page.app.entryFor(modelData.theme || themes.value))
            LightPicture { app: page.app; path: photo.modelData.value || (Util.isVideoPath(page.app.catalog.wallpaper) ? page.app.saverStill : page.app.catalog.wallpaper); pixels: 480 }
          }
        }
      }
    }
  }

  Item {
    id: side
    anchors.right: parent.right
    height: parent.height
    width: Math.min(Style.space(380), parent.width * 0.36)

    Column {
      id: heading
      width: parent.width
      spacing: Style.space(4)
      Row {
        spacing: Style.space(6)
        bottomPadding: Style.space(8)
        Button { objectName: "saver-own"; text: page.words.t("kind.own"); bordered: true; focusable: true; selected: page.ours; onClicked: page.app.setSaver({ kind: "look" }) }
        Button { objectName: "saver-stock"; text: page.words.t("kind.stock"); bordered: true; focusable: true; selected: page.saver.kind === "stock"; onClicked: page.app.setSaver({ kind: "stock" }) }
        Button { objectName: "saver-none"; text: page.words.t("kind.none"); bordered: true; focusable: true; selected: page.saver.kind === "none"; onClicked: page.app.setSaver({ kind: "none" }) }
      }
      Label {
        width: parent.width
        elide: Text.ElideRight
        text: page.ours ? page.app.saverEntry ? page.app.saverEntry.name : page.words.t("saver.kind.look") : page.words.t("saver.kind." + page.saver.kind)
        font.pixelSize: Style.font.title * 1.15
        font.bold: true
      }
      Hint { text: page.ours ? page.app.saverEntry && page.app.saverEntry.about ? page.app.saverEntry.about.replace(/[.!?]$/, "") + "." : "" : page.words.t("saver.hint." + page.saver.kind) }
      Hint { visible: page.app.saversOff; text: page.words.t("saver.toggledOff") }
    }

    Flickable {
      id: options
      objectName: "saver-options"
      anchors.top: heading.bottom
      anchors.topMargin: Style.space(10)
      anchors.bottom: setup.visible ? setup.top : actions.top
      anchors.bottomMargin: Style.space(12)
      width: parent.width
      contentHeight: list.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      QQC.ScrollBar.vertical: QQC.ScrollBar { policy: options.contentHeight > options.height ? QQC.ScrollBar.AlwaysOn : QQC.ScrollBar.AlwaysOff }

      Column {
        id: list
        width: parent.width - Style.space(14)
        spacing: Style.space(8)

        component Ask: Pick {
          property string option: ""
          title: page.words.t("saver.option." + option)
          answers: Model.SAVER[option].values.map(function(v) { return { value: v, label: page.words.t("saver." + option + "." + v) } })
          current: page.saver[option]
          onPicked: function(value) { var change = {}; change[option] = value; page.app.setSaver(change, option) }
        }

        // What changes it the most, each shown on the screensaver itself.
        Repeater {
          model: [page.looks, page.ways]
          Row {
            id: tabs
            required property var modelData
            visible: modelData.length > 0
            spacing: Style.space(6)
            Repeater {
              model: tabs.modelData
              Button {
                required property string modelData
                objectName: "saver-tab-" + modelData
                text: page.words.t("tab." + modelData)
                bordered: true
                focusable: true
                selected: page.at === modelData
                onClicked: { page.tab = modelData; options.contentY = 0 }
              }
            }
          }
        }
        Offers {
          visible: page.looks.indexOf(page.at) !== -1 && page.at !== "color"
          prefix: "saver-"
          app: page.app; tab: page.at; choices: page.choices; shown: page.visible && page.ours; beat: page.beat
          given: page.rested
          // One that is chosen stays, also where several took turns before.
          onChosen: function(look) { page.app.setSaver({ kind: "look", vary: page.at === "effect" ? 0 : page.saver.vary, own: Object.assign({}, page.saver.own, look) }) }
        }
        Column {
          visible: page.at === "color"
          width: parent.width
          spacing: Style.space(14)
          Colors {
            prefix: "saver-clock-color-"
            visible: page.piece !== null
            names: ["", "accent"].concat(Model.HUES, ["white", "black"])
            app: page.app; source: page.app.saverLook
            title: page.words.t(page.piece && page.piece.style === "cutout" ? "group.color.sheet" : "group.color.clock")
            current: (page.values.parts.clock || {}).color || ""
            onPicked: function(value) { page.setPart("clock", { color: value || undefined }) }
          }
          Colors {
            prefix: "saver-color-"
            app: page.app; source: page.app.saverLook
            title: page.words.t("group.color")
            names: ["accent", "foreground"].concat(Model.HUES, ["#ffffff"])
            current: page.values.accent
            onPicked: function(value) { page.app.setOwn({ accent: value }, "accent") }
          }
        }
        Column {
          objectName: "saver-group-when"
          visible: page.at === "when"
          width: parent.width
          spacing: Style.space(16)
          Pick {
            visible: page.saver.kind !== "none"
            title: page.words.t("saver.start")
            answers: Model.STARTS.map(function(s) { return { value: s, label: page.app.duration(s) } })
            current: page.app.times.start
            onPicked: function(value) { page.app.setTimes(value, page.app.times.lock) }
          }
          Pick {
            title: page.words.t("saver.lock")
            answers: Model.LOCKS.filter(function(s) { return s > page.app.times.start }).map(function(s) { return { value: s, label: page.app.duration(s) } })
            current: page.app.times.lock
            hint: page.words.t(page.app.times.lock > 0 ? "saver.times" : "saver.times.noLock")
            onPicked: function(value) { page.app.setTimes(page.app.times.start, value) }
          }
        }

        Column {
          visible: page.at === "mood"
          width: parent.width
          spacing: Style.space(16)
          Amount { visible: page.pictured; title: page.words.t("option.blur"); value: page.values.blur; onPicked: function(v) { page.app.setOwn({ blur: v }, "blur") } }
          Ask { option: "brightness" }
        }
        Movement {
          visible: page.at === "movement"
          prefix: "saver-"
          app: page.app; from: page.app.saverLook; clip: page.app.saverClip; touring: page.touring; each: page.saver.each
          onPicked: function(key, value) { var change = {}; change[key] = value; page.app.setOwn(change) }
          onEachPicked: function(value) { page.app.setSaver({ each: value }, "each") }
          onAgain: page.app.saverLook.still()
        }
        Column {
          objectName: "saver-group-text"
          visible: page.at === "text"
          width: parent.width
          spacing: Style.space(10)
          Switch { objectName: "saver-clock"; width: parent.width; label: page.words.t("piece.clock"); checked: page.piece !== null; onClicked: page.setPart("clock", { show: !checked }) }
          Switch { objectName: "saver-date"; width: parent.width; label: page.words.t("option.date"); checked: page.app.saverShown.date === true; onClicked: page.setPart("date", { show: !checked }) }
          Switch {
            objectName: "saver-quote"
            width: parent.width; label: page.words.t("saver.quote")
            checked: page.app.saverShown.quote === true && page.values.quotes !== "off"
            onClicked: { var on = !checked, parts = Object.assign({}, page.saver.own.parts); parts.quote = Object.assign({}, parts.quote, { show: on }); page.app.setOwn({ parts: parts, quotes: on ? "lock" : "off" }) }
          }
          Pick {
            visible: page.piece !== null
            title: page.words.t("option.hours")
            answers: ["12", "24"].map(function(v) { return { value: v, label: page.words.t("hours." + v) } })
            current: page.values.hours
            onPicked: function(value) { page.app.setOwn({ hours: value }, "hours") }
          }
        }

        Column {
          objectName: "saver-group-stock"
          visible: page.at === "stock"
          width: parent.width
          spacing: Style.space(16)
          Column {
            width: parent.width
            spacing: Style.space(6)
            Pick { title: page.words.t("option.effect") }
            SearchableDropdown {
              width: parent.width
              showLabel: false
              options: [{ value: "", label: page.words.t("saver.random") }].concat(Model.STOCK_EFFECTS.map(function(e) { return { value: e, label: page.words.t("stock." + e) } }))
              value: page.saver.stockEffect
              onChanged: function(value) { page.app.setSaver({ stockEffect: value }) }
            }
          }
          Column {
            width: parent.width
            spacing: Style.space(6)
            Pick { title: page.words.t("saver.branding"); hint: page.words.t("saver.branding.hint") }
            Flow {
              width: parent.width
              spacing: Style.space(4)
              Repeater {
                model: ["text", "image"]
                Button {
                  required property string modelData
                  text: page.words.t("saver.branding." + modelData)
                  bordered: true
                  focusable: true
                  onClicked: Quickshell.execDetached(["omarchy-branding-screensaver", modelData])
                }
              }
            }
          }
        }
      }
    }

    Column {
      id: setup
      visible: page.app.saverMissing && page.saver.kind !== "stock"
      anchors.bottom: actions.top
      anchors.bottomMargin: Style.space(14)
      width: parent.width
      spacing: Style.space(8)
      Hint { opacity: 1; text: page.words.t("saver.setup") }
      Button { objectName: "saver-setup"; enabled: !page.app.saverSettingUp; text: page.words.t(page.app.saverSettingUp ? "saver.setup.busy" : "saver.setup.do"); bordered: true; focusable: true; onClicked: page.app.setUpSaver() }
    }

    Actions {
      id: actions
      anchors.bottom: parent.bottom
      width: parent.width
      words: page.words
      name: "saver"
      changed: page.app.saverChanged
      notice: page.app.saverNotice
      canTry: page.saver.kind !== "none"
      canGoBack: !!page.app.previous.saver
      onUse: page.app.saveSaver()
      onTest: page.app.tryFullScreen()
      onUndo: page.app.undoSaver()
      onGoBack: page.app.previousSaver()
    }
  }
}
