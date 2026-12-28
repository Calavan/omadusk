import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "LookModel.js" as Look

Item {
  id: root

  property string backgroundPath: ""
  property string videoPosterPath: ""
  property int backgroundVersion: 0
  property string backgroundVersionPrefix: "v"
  property size wallpaperDecodeSize: Qt.size(0, 0)
  // OmaDusk: a preview in the app shows a lighter copy of the picture.
  property bool preview: false
  function shown(path) { return preview && look && look.lighter ? look.lighter(path) : path }
  property bool fingerprintConfigured: false
  property bool fingerprintUnavailable: false
  property bool authenticatingPassword: false
  property string failureMessage: ""
  property int failedAttempts: 0
  property bool inputEnabled: true
  property bool loadBackground: true
  property string passwordText: ""
  property bool syncingPasswordText: false
  property bool viewReady: false

  // OmaDusk: the chosen look, or null for the stock one.
  property var look: null
  property bool displayAwake: true
  // Set only once the layout has loaded whole. Until then, and if it fails,
  // every value below is Omarchy's own.
  readonly property var scene: sceneLoader.status === Loader.Ready ? sceneLoader.item : null
  readonly property real softness: scene ? scene.values.blur / 100 : 1

  // OmaDusk: the lock's own picture and colors, or the desktop's.
  readonly property var tones: look && look.tones ? look.tones : Commons.Color
  readonly property string picture: look && look.picture ? look.picture : backgroundPath
  readonly property bool ownPicture: picture !== backgroundPath
  // What an animation left behind, once it has gone away from the picture.
  readonly property bool elsewhere: !!look && !!look.standing && look.standing !== picture && !dawn.covering
  readonly property string standing: elsewhere ? look.standing : picture
  readonly property var pose: scene && look && look.pose ? look.pose : ({ zoom: 1, x: 0, y: 0 })
  readonly property bool moves: !!scene && !!look && look.moves === true
  // For the screensaver, which stays black until there is something to see.
  readonly property bool drawn: !!scene && (scene.design.scene !== "wallpaper" || (wallpaper.ready || wallpaper.failed) && !look.expecting && !(film.active && film.item && film.item.waiting))

  readonly property string placeholderText: Commons.I18n.t("lock.enterPassword")
  // OmaDusk: how a design wants the field drawn; null is Omarchy's own.
  readonly property var box: scene && scene.box ? scene.box : null
  readonly property int fieldWidth: scene ? Math.max(240, Math.min(box ? Math.max(240, width - 32) : 600, scene.fieldWidth || 381)) : 381
  readonly property int fieldHeight: box ? scene.fieldHeight : 67
  readonly property int outlineThickness: 3
  readonly property int fieldFontSize: box ? box.size : Math.round(Style.font.heading * 1.125)
  readonly property int passwordDotFontSize: box ? Math.round(box.size * 1.1) : Math.round(Style.font.heading * 1.33)
  readonly property int passwordDotLetterSpacing: Math.round((box ? box.size : Style.font.heading) * 0.19)
  // Space to keep clear on each side of the field for the fingerprint icon
  // (icon width plus a gap) so the centered dots never run under it.
  readonly property real fingerprintReserve: fingerprintConfigured ? Math.round(fingerprintIcon.implicitWidth + 12) : 0
  // Shrink the dots to fit once the password outgrows the field, so every
  // keystroke stays visible — otherwise long passwords clip with no feedback.
  readonly property real passwordDotScale: dotMetrics.advanceWidth > 0
    ? Math.min(1, (passwordInput.width - 4) / dotMetrics.advanceWidth)
    : 1
  readonly property bool showPasswordCursor: inputEnabled && !authenticatingPassword && failureMessage.length === 0
  readonly property bool errorState: failureMessage.length > 0
  readonly property var inputBorderSpec: errorState && !box && !ownPicture
    ? Border.surfaceSpec("lock", "border-error", root.tones.lock.borderError, root.outlineThickness, "border-alpha")
    : box ? { color: box.line, widths: { top: box.widths[0], right: box.widths[1], bottom: box.widths[2], left: box.widths[3] }, gradient: null }
    : scene && scene.values.accent !== "accent" ? { color: scene.accent, widths: stockBorderSpec.widths, gradient: null } : stockBorderSpec
  readonly property var stockBorderSpec: ownPicture ? { color: errorState ? tones.lock.borderError : tones.lock.borderActive, widths: themeBorderSpec.widths, gradient: null } : themeBorderSpec
  readonly property var themeBorderSpec: Border.surfaceSpec("lock", "border-active", root.tones.lock.borderActive, root.outlineThickness, "border-alpha")

  // A video wallpaper shows its still poster: nothing plays behind the lock.
  readonly property bool video: !ownPicture && Util.isVideoPath(root.backgroundPath)

  signal submitPassword(string password)
  signal passwordTextEdited(string password)
  signal clearFailureRequested()
  signal wakeRequested()

  function forcePasswordFocus() {
    passwordInput.forceActiveFocus()
  }

  function clearPassword() {
    passwordTextEdited("")
  }

  // Waking a DPMS-blanked display can stall the compositor for seconds while
  // the monitor modesets, so the wake key's release arrives late and client-side
  // key repeat floods the field with that character. A held key has no business
  // typing a password; only holding Backspace/Delete to clear stays useful.
  function dropsAutoRepeat(key) {
    return key !== Qt.Key_Backspace && key !== Qt.Key_Delete
  }

  function syncPasswordText() {
    if (passwordInput.text === passwordText) return
    syncingPasswordText = true
    passwordInput.text = passwordText
    syncingPasswordText = false
  }

  // The field loses focus while a password is checked (it is disabled then),
  // and forcing focus onto it would not stick until the check ends.
  function restorePasswordFocus() {
    if (inputEnabled && passwordInput.enabled && !passwordInput.activeFocus) forcePasswordFocus()
  }

  onPasswordTextChanged: syncPasswordText()
  // Shake on a wrong password, not on initial construction or reset to 0.
  onFailedAttemptsChanged: {
    if (!viewReady) return
    if (failedAttempts > 0 && !Style.reduceMotion) {
      shakeAnimation.restart()
    } else {
      shakeAnimation.stop()
      shakeTransform.x = 0
    }
  }
  onInputEnabledChanged: {
    if (inputEnabled) Qt.callLater(forcePasswordFocus)
  }

  // A VT switch, which the NVIDIA driver forces around every suspend, takes the
  // keyboard away and Qt drops the field's focus with it. Nothing gives it back
  // when the keyboard returns, so typing went nowhere until the field was clicked.
  Window.onActiveFocusItemChanged: Qt.callLater(restorePasswordFocus)
  Component.onCompleted: {
    viewReady = true
    syncPasswordText()
    if (inputEnabled) Qt.callLater(forcePasswordFocus)
  }

  // Measures the masked password at full size; passwordDotScale compares this
  // against the field width to decide how far the dots must shrink to fit.
  TextMetrics {
    id: dotMetrics
    font.family: Style.font.family
    font.pixelSize: root.passwordDotFontSize
    font.letterSpacing: root.passwordDotLetterSpacing
    text: passwordInput.passwordCharacter.repeat(passwordInput.text.length)
  }

  Rectangle {
    anchors.fill: parent
    color: root.tones.background

    // OmaDusk: the wallpaper as one picture, so that water can bend all of it.
    // Its contents keep Omarchy's indentation, to make updates easy to merge.
    Item {
    anchors.fill: parent
    // OmaDusk: more or less color and contrast.
    readonly property real vivid: root.scene ? root.scene.values.vivid : 100
    readonly property real contrast: root.scene ? root.scene.values.contrast : 100
    layer.enabled: vivid !== 100 || contrast !== 100
    layer.effect: MultiEffect { saturation: (root.scene.values.vivid - 100) / 100; contrast: (root.scene.values.contrast - 100) / 100 }
    Item {
    id: backdrop
    anchors.fill: parent
    readonly property bool water: !!root.scene && root.scene.values.effect === "water" && !Style.reduceMotion
    layer.enabled: water
    layer.effect: ShaderEffect {
      id: ripple
      property var source
      property real time: 0
      readonly property real aspect: width / Math.max(1, height)
      fragmentShader: Qt.resolvedUrl("shaders/water.frag.qsb")
      NumberAnimation on time { from: 0; to: 3600; duration: 3600000; loops: Animation.Infinite; paused: running && !root.displayAwake }
    }

    BackgroundMedia {
      id: wallpaper
      objectName: "lockWallpaper"
      anchors.fill: parent
      path: root.loadBackground ? (root.video ? root.videoPosterPath : root.shown(root.standing)) : ""
      version: root.ownPicture || root.elsewhere ? 0 : root.backgroundVersion
      versionPrefix: root.ownPicture || root.elsewhere ? "v" : root.backgroundVersionPrefix
      // Decode only once sized, at the lock's own size: an unsized first
      // request decoded the file at its native resolution, then again once
      // sized. That size is what the lock service keeps decoded ahead of the
      // lock, so the first frame has the wallpaper.
      cached: true
      constrainDecode: true
      decodeSize: !root.ownPicture && root.wallpaperDecodeSize.width > 0 && root.wallpaperDecodeSize.height > 0
        ? root.wallpaperDecodeSize
        : Qt.size(width, height)
    }

    MultiEffect {
      anchors.fill: wallpaper
      source: wallpaper
      autoPaddingEnabled: false
      blurEnabled: root.loadBackground && wallpaper.ready && root.softness > 0
      blur: root.softness
      blurMax: 128
      // The extra spread leaves a faint hatch pattern at partial strength.
      blurMultiplier: root.softness < 1 ? 0 : 1.25
      contrast: root.softness > 0 ? -0.08 : 0
      // OmaDusk: the picture moves as Look.qml says.
      scale: root.pose.zoom
      transform: Translate { x: backdrop.shiftX; y: backdrop.shiftY }
    }
    readonly property real shiftX: width * (root.pose.zoom - 1) / 2 * root.pose.x
    readonly property real shiftY: height * (root.pose.zoom - 1) / 2 * root.pose.y

    // The same picture in the detail that moving closer needs. Until it is
    // ready nothing moves, so the change cannot be seen.
    Image {
      id: sharp
      anchors.fill: parent
      readonly property bool wanted: !root.preview && root.moves && root.loadBackground && !root.video && root.softness < 0.2 && width > 0
      readonly property bool soft: root.softness > 0
      visible: status === Image.Ready && !soft
      source: wanted ? Util.fileUrl(root.standing) + "?sharp=" + (root.ownPicture || root.elsewhere ? 0 : root.backgroundVersion) : ""
      sourceSize: Qt.size(Math.round(width * 1.28), Math.round(height * 1.28))
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      smooth: true
      mipmap: true
      scale: root.pose.zoom
      transform: Translate { x: backdrop.shiftX; y: backdrop.shiftY }
    }
    readonly property real room: !root.moves || !root.loadBackground ? 0
      // As much as the wallpaper itself will have, which the light copy cannot tell.
      : root.preview && root.look.map && root.look.map.size && root.softness < 0.2 ? (wallpaper.ready ? Look.mostZoom(Math.min(root.look.map.size[0] / width, root.look.map.size[1] / height), 1) : 0)
      : sharp.wanted ? (sharp.status === Image.Ready ? Look.mostZoom(Math.min(sharp.implicitWidth / width, sharp.implicitHeight / height), 1) : sharp.status === Image.Error ? 1.12 : 0)
      : wallpaper.ready ? 1.28 : 0
    onRoomChanged: settle()
    Component.onCompleted: settle()
    function settle() { if (room > 0 && root.look && root.look.settled) root.look.settled(room) }
    Connections { target: root.moves ? root.look : null; ignoreUnknownSignals: true; function onMostChanged() { Qt.callLater(backdrop.settle) } }
    Binding { target: root.look; when: !!root.look && root.look.asleep !== undefined; property: "asleep"; value: !root.displayAwake }

    Loader {
      id: film
      anchors.fill: parent
      enabled: false
      // A video wallpaper plays itself; a still one can have a clip from its theme.
      readonly property string movie: !root.look ? "" : root.video ? root.backgroundPath : root.look.movie
      active: movie !== "" && root.loadBackground && root.displayAwake && !!root.scene && root.scene.values.video && (root.video || !root.look.played && !dawn.covering)
      source: "VideoLayer.qml"
      // Woken halfway, it begins again, so the picture it begins with is back too.
      onActiveChanged: if (active && root.look && !root.look.played && root.look.there) root.look.there = false
      onLoaded: {
        item.softness = Qt.binding(function() { return root.softness })
        item.rate = Qt.binding(function() { return root.video && root.scene ? Look.videoRate(root.scene.values) : 1 })
        item.once = !root.video && !root.look.repeats
        item.prompt = root.look.saver === true
        item.playing = Qt.binding(function() { return !dawn.active })
        item.source = Qt.binding(function() { return Util.fileUrl(movie) })
      }
      Connections { target: film.item; ignoreUnknownSignals: true; function onCovers() { if (root.look && root.look.ending) root.look.there = true } function onEnded() { if (root.look && root.look.played === false && !dawn.active) root.look.played = true } }
    }

    // A scene that has wound down winds up again when someone types. From the
    // number of characters, as all that is drawn.
    Connections {
      target: root.scene
      ignoreUnknownSignals: true
      function onPasswordLengthChanged() {
        if (root.scene.passwordLength > 0 && root.look && root.look.wake) root.look.wake(root.look.there || !!film.item && film.item.seen)
      }
    }
    Loader {
      id: dawn
      anchors.fill: parent
      enabled: false
      property bool covering: false
      property bool done: false
      readonly property bool woken: !!root.look && root.look.woken === true
      onWokenChanged: { covering = false; done = false }
      active: woken && root.look.rising && !done && root.displayAwake
      source: "VideoLayer.qml"
      scale: root.pose.zoom
      transform: Translate { x: backdrop.shiftX; y: backdrop.shiftY }
      onLoaded: {
        item.softness = Qt.binding(function() { return root.softness })
        item.once = true
        item.arrive = 400
        item.from = film.item ? 1 - film.item.share : 0
        item.source = Util.fileUrl(root.look.rise)
      }
      Connections {
        target: dawn.item
        ignoreUnknownSignals: true
        function onCovers() { dawn.covering = true }
        function onEnded() { dawn.done = true; if (root.look && root.look.rising) root.look.risen() }
      }
    }

    }
    }

    // Toward the theme's own background, so text stays readable on light themes too.
    Rectangle {
      anchors.fill: parent
      visible: !!root.scene
      color: root.scene ? root.scene.veilColor : root.tones.background
      opacity: root.scene ? root.scene.dimmed : 0
    }

    // Disabled items take no clicks or keys, so nothing here can get between
    // the user and the password field, which is also drawn above it.
    Loader {
      id: sceneLoader
      anchors.fill: parent
      enabled: false
      active: !!root.look
      // The first look it gets stays bound, so a change to it changes the scene in place.
      onActiveChanged: give()
      Component.onCompleted: give()
      function give() { if (active && source == "") setSource("Stage.qml", { look: Qt.binding(function() { return root.look }) }) }
      onLoaded: {
        if ("wallpaper" in item) {
          item.wallpaper = wallpaper
          item.pose = Qt.binding(function() { return root.pose })
        }
        item.passwordLength = Qt.binding(function() { return passwordInput.text.length })
        item.checking = Qt.binding(function() { return root.authenticatingPassword })
        item.failed = Qt.binding(function() { return root.errorState })
        item.awake = Qt.binding(function() { return root.displayAwake })
        item.noticeHeight = Qt.binding(function() { return root.fingerprintConfigured && root.fingerprintUnavailable ? 48 : 0 })
      }
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      onClicked: { root.wakeRequested(); root.forcePasswordFocus() }
      onPositionChanged: root.wakeRequested()
    }

    BorderSurface {
      id: inputField
      width: root.fieldWidth
      height: root.fieldHeight
      // Always whole and on screen, whatever the layout asks for.
      x: Look.place(root.scene ? root.scene.fieldX : NaN, width, root.width, Math.floor((root.width - width) / 2))
      y: Look.place(root.scene ? root.scene.fieldY : NaN, height, root.height, Math.floor((root.height - height) / 2))
      color: root.box ? root.box.fill : root.tones.lock.background
      borderSpec: root.inputBorderSpec
      radius: root.box ? root.box.radius : Style.cornerRadius
      opacity: root.box ? root.box.shown : 1
      clip: true

      transform: Translate {
        id: shakeTransform

        // A head shaking no: four swings that die down, 250ms in all.
        SequentialAnimation on x {
          id: shakeAnimation
          running: false
          NumberAnimation { to: -14; duration: Style.duration(45); easing.type: Easing.OutQuad }
          NumberAnimation { to: 12; duration: Style.duration(65); easing.type: Easing.InOutSine }
          NumberAnimation { to: -8; duration: Style.duration(55); easing.type: Easing.InOutSine }
          NumberAnimation { to: 4; duration: Style.duration(45); easing.type: Easing.InOutSine }
          NumberAnimation { to: 0; duration: Style.duration(40); easing.type: Easing.OutQuad }
        }
      }

      TextInput {
        id: passwordInput
        anchors.fill: parent
        anchors.topMargin: inputField.borderTop
        // Reserve the fingerprint icon's width on both sides so the centered
        // dots stay symmetric and never slide under the icon as they grow.
        anchors.rightMargin: inputField.borderRight + 18 + root.fingerprintReserve
        anchors.bottomMargin: inputField.borderBottom
        anchors.leftMargin: root.box && root.box.left ? 2 : inputField.borderLeft + 18 + root.fingerprintReserve
        verticalAlignment: TextInput.AlignVCenter
        horizontalAlignment: root.box && root.box.left ? TextInput.AlignLeft : TextInput.AlignHCenter
        activeFocusOnPress: true
        clip: true
        enabled: root.inputEnabled && !root.authenticatingPassword
        readOnly: root.authenticatingPassword
        echoMode: TextInput.Password
        passwordCharacter: root.box && root.box.mark !== "none" ? root.box.mark : "\u25CF"
        passwordMaskDelay: 0
        renderType: TextInput.NativeRendering
        color: root.box ? (root.box.mark === "none" ? "transparent" : root.box.ink) : root.tones.lock.text
        selectionColor: root.tones.lock.selection
        selectedTextColor: root.box ? root.box.ink : root.tones.lock.text
        font.family: Style.font.family
        font.pixelSize: text.length > 0 ? Math.max(1, Math.floor(root.passwordDotFontSize * root.passwordDotScale)) : root.fieldFontSize
        font.letterSpacing: text.length > 0 ? root.passwordDotLetterSpacing * root.passwordDotScale : 0
        // Marks that are not shown must not be counted by the cursor either.
        cursorVisible: activeFocus && root.showPasswordCursor && text.length > 0 && !(root.box && root.box.mark === "none")
        cursorDelegate: Rectangle {
          width: 2
          color: root.box ? root.box.ink : root.tones.lock.text
          visible: passwordInput.cursorVisible
        }

        onTextChanged: {
          if (!root.syncingPasswordText) root.passwordTextEdited(text)
          if (text.length > 0) {
            root.wakeRequested()
          }
          if (text.length > 0 && root.failureMessage.length > 0) root.clearFailureRequested()
        }

        onAccepted: {
          var submitted = root.passwordText
          root.passwordTextEdited("")
          if (submitted.length > 0) root.submitPassword(submitted)
        }

        Keys.onPressed: function(event) {
          root.wakeRequested()
          if (event.isAutoRepeat && root.dropsAutoRepeat(event.key)) {
            event.accepted = true
            return
          }
          if (event.key === Qt.Key_Escape || (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_U)) {
            root.passwordTextEdited("")
            event.accepted = true
          }
        }
      }

      Text {
        textFormat: Text.PlainText
        renderTypeQuality: Text.VeryHighRenderTypeQuality
        style: Text.Raised; styleColor: "transparent"
        anchors.fill: passwordInput
        text: root.authenticatingPassword ? Commons.I18n.t("lock.checking") : (root.failureMessage.length > 0 ? root.failureMessage : root.box && root.box.words !== null ? root.box.words : root.placeholderText)
        visible: passwordInput.text.length === 0
        color: root.authenticatingPassword ? root.tones.lock.text : (root.failureMessage.length > 0 ? root.tones.lock.textError : root.box ? Util.alpha(root.box.ink, 0.66) : root.tones.lock.placeholder)
        font.family: root.box ? root.box.font : Style.font.family
        font.variableAxes: root.box ? root.box.axes : ({})
        font.pixelSize: root.fieldFontSize
        font.italic: !root.authenticatingPassword && root.failureMessage.length > 0
        horizontalAlignment: root.box && root.box.left ? Text.AlignLeft : Text.AlignHCenter
        // A quiet field only shows its words once there is something to say.
        opacity: root.box && root.box.quiet && !root.authenticatingPassword && !root.errorState ? 0 : 1
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
      }

      // Fingerprint hint pinned inside the field's right edge when a sensor is
      // enrolled, so the user knows they can touch to unlock instead of typing.
      // Matches hyprlock, which draws its fingerprint icon in the same spot.
      // A reader the shell cannot reach crosses out rather than disappears, so
      // it stops inviting touches that can never unlock.
      Text {
        id: fingerprintIcon
        objectName: "fingerprintIndicator"
        textFormat: Text.PlainText
        renderTypeQuality: Text.VeryHighRenderTypeQuality
        style: Text.Raised; styleColor: "transparent"
        anchors.right: parent.right
        anchors.rightMargin: inputField.borderRight + 18
        anchors.verticalCenter: parent.verticalCenter
        visible: root.fingerprintConfigured
        text: root.fingerprintUnavailable ? "󰺱" : "󰈷"
        color: root.fingerprintUnavailable ? root.tones.lock.textError : root.tones.lock.placeholder
        font.family: Style.font.family
        font.pixelSize: Math.round(root.fieldFontSize * 1.1)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
      }
    }

    // The crossed-out icon has no meaning to a user who has never seen it — it
    // is not intuitive that it signals a broken reader — so the words carry the
    // explanation and the icon only reinforces it.
    Text {
      objectName: "fingerprintUnavailableNotice"
      textFormat: Text.PlainText
      renderTypeQuality: Text.VeryHighRenderTypeQuality
      style: Text.Raised; styleColor: "transparent"
      anchors.top: inputField.bottom
      anchors.topMargin: 18
      anchors.horizontalCenter: inputField.horizontalCenter
      visible: root.fingerprintConfigured && root.fingerprintUnavailable
      text: Commons.I18n.t("lock.fingerprintUnavailable")
      color: root.tones.lock.textError
      font.family: Style.font.family
      font.pixelSize: Style.font.heading
      font.italic: true
      horizontalAlignment: Text.AlignHCenter
    }
  }
}
