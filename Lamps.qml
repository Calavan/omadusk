import QtQuick

// The time in small round lights: as digits, like a departure board, or as
// binary, one column for each digit with the ones at the bottom.
Canvas {
  id: root
  property string text: "00:00"
  property bool binary: false
  property real size: 100
  property color on: "white"
  property color off: "gray"
  readonly property var shapes: ({ "0": "01110100011000110001100011000101110", "1": "00100011000010000100001000010001110", "2": "01110100010000100010001000100011111",
    "3": "11111000100010000010000011000101110", "4": "00010001100101010010111110001000010", "5": "11111100001111000001000011000101110",
    "6": "00110010001000011110100011000101110", "7": "11111000010001000100010000100001000", "8": "01110100011000101110100011000101110",
    "9": "01110100011000101111000010001001100" })
  readonly property int rows: binary ? 4 : 7
  readonly property real step: size / rows
  readonly property real gap: binary ? step * 0.6 : step
  function wide(c) { return c === ":" ? (binary ? 0 : step) : binary ? step : 5 * step }
  width: Math.ceil(text.split("").reduce(function(sum, c) { return sum + wide(c) + gap }, -gap))
  height: Math.ceil(size)
  renderStrategy: Canvas.Cooperative
  onTextChanged: requestPaint()
  onOnChanged: requestPaint()
  onOffChanged: requestPaint()
  onSizeChanged: requestPaint()
  onBinaryChanged: requestPaint()
  onPaint: {
    var c = getContext("2d"), x = 0
    c.reset()
    function lamp(cx, cy, lit) {
      c.beginPath()
      c.arc(cx, cy, step * (binary ? 0.38 : 0.41), 0, Math.PI * 2)
      c.fillStyle = lit ? root.on : root.off
      c.fill()
    }
    text.split("").forEach(function(d) {
      if (d === ":") { if (!binary) { lamp(x + step / 2, step * 2.5, true); lamp(x + step / 2, step * 4.5, true) } }
      else if (binary) for (var b = 0; b < 4; b++) lamp(x + step / 2, size - step * (b + 0.5), (Number(d) >> b) & 1)
      else for (var i = 0; i < 35; i++) lamp(x + (i % 5 + 0.5) * step, (Math.floor(i / 5) + 0.5) * step, (shapes[d] || "").charAt(i) === "1")
      x += wide(d) + gap
    })
  }
}
