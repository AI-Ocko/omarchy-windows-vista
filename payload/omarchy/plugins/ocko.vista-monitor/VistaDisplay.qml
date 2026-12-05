import QtQuick
import qs.Commons
import "../../vista/qml"
import "Model.js" as Model

// Vista's Display Settings (Monitor tab) over the stock monitor panel's
// per-display model (omarchy.monitor 4.6). `host` is the panel
// (ocko.vista-monitor Panel.qml); nothing here runs a command itself.
//
// Geometry is themeui.dll's own templates (Vista SP3), converted from dialog
// units at Tahoma 8 / 96 dpi (1 DLU = 1.5 px across, 13/8 px down):
//   1008  Settings with several monitors (arrangement, Display combo,
//         Screen resolution / Color quality groups, Extend checkbox,
//         Identify / Troubleshoot / Advanced), 252 x 218
//   1007  Settings with one monitor (the monitor bitmap, 126, instead)
//   1014  the "Font size" group (237 x 30), for stock's text size
// Screen resolution's Less/More trackbar holds the shown display's
// brightness, Color quality's combo its scale; a second row of groups holds
// its resolution and refresh rate (Vista kept the rate under Advanced).
// Extend, unchecked, is stock's Mirror.
//
// host reads:  segments, current, currentIndex, currentBrightness,
//   shownRects, mirrorAvailable, mirrorEnabled, textSizeStops,
//   focusSection, selectedIndex, cursorActive
// host calls:  selectDisplay, previewBrightness, vistaBrightnessReleased,
//   setScale, setResolution, setMirror, currentTextIndex, adjustTextSize,
//   close
VistaPropertySheet {
  id: sheet

  required property var host

  readonly property var segments: host.segments || []
  readonly property bool multi: segments.length > 1
  readonly property var cur: host.current
  readonly property int sel: host.currentIndex
  readonly property bool brightnessAvailable: host.currentBrightness >= 0

  function du(x) { return Style.space(Math.round(x * 1.5)) }
  function dv(y) { return Style.space(Math.round(y * 13 / 8)) }

  function displayLabel(d, i) {
    if (!d) return ""
    var s = (i + 1) + ". " + d.name
    if (d.builtIn) s += " (built-in)"
    if (d.width > 0 && d.height > 0) s += " on " + d.width + " x " + d.height
    return s
  }

  function segmentIndex(name) {
    for (var i = 0; i < segments.length; i++) if (segments[i].name === name) return i
    return -1
  }

  function pixels(resolution) {
    var m = /^(\d+)x(\d+)$/.exec(String(resolution))
    return m ? m[1] + " by " + m[2] + " pixels" : String(resolution)
  }

  function cursorHere(section) {
    return host.cursorActive && host.focusSection === section
  }

  function cursorTo(section, index) {
    host.cursorActive = true
    host.focusSection = section
    host.selectedIndex = index
  }

  function pick(i) {
    if (i < 0 || i >= segments.length) return
    host.selectDisplay(segments[i].name)
    cursorTo("displays", i)
  }

  // Esc closes an open drop list first; true when it did.
  function dismiss() {
    var combos = [displayCombo, scaleCombo, resCombo, rateCombo, textCombo]
    for (var i = 0; i < combos.length; i++) if (combos[i].open) { combos[i].open = false; return true }
    return false
  }

  // Template y positions (DLU). The resolution / refresh row and the
  // text-size group are inserted under the two groups and push Extend and
  // the buttons down.
  readonly property int groupsY: multi ? 128 : 151
  readonly property int modeY: groupsY + 46
  readonly property int textY: modeY + 33
  readonly property int extendY: textY + 33
  readonly property int buttonsY: host.mirrorAvailable ? extendY + 17 : textY + 35

  title: "Display Settings"
  titleIcon: VistaScheme.graphics + "/desk/16/100.png"
  buttons: ["close"]
  onCloseClicked: host.close()
  titles: ["Monitor"]
  tab: 0
  pageWidth: du(252)
  pageHeight: dv(buttonsY + 14 + 4)
  buttonLabels: ["<u>C</u>lose"]
  onButtonClicked: host.close()

  // One monitor in the arrangement: the desktop colour with its number,
  // Vista's selection frame round the shown one.
  component MonitorBox: Rectangle {
    id: box
    required property var display
    required property int index
    readonly property bool picked: index === sheet.sel
    color: "#3A6EA5"
    border.width: 1
    border.color: "#000000"
    Rectangle {
      anchors.fill: parent
      anchors.margins: -Style.space(2)
      visible: box.picked
      color: "transparent"
      border.width: Style.space(2)
      border.color: VistaScheme.sc.highlight
    }
    Text {
      anchors.centerIn: parent
      anchors.horizontalCenterOffset: Style.space(1)
      anchors.verticalCenterOffset: Style.space(1)
      text: box.index + 1
      color: "#000000"
      font.family: "Segoe UI"
      font.bold: true
      font.pixelSize: Math.min(box.height * 0.6, Style.space(28))
    }
    Text {
      anchors.centerIn: parent
      text: box.index + 1
      color: "#FFFFFF"
      font.family: "Segoe UI"
      font.bold: true
      font.pixelSize: Math.min(box.height * 0.6, Style.space(28))
    }
    MouseArea {
      anchors.fill: parent
      onClicked: sheet.pick(box.index)
    }
    VistaToolTip {
      visible: tipHover.hovered
      y: box.height + Style.space(2)
      text: sheet.displayLabel(box.display, box.index)
    }
    HoverHandler { id: tipHover }
  }

  Item {
    parent: sheet.page
    anchors.fill: parent

    // ---- arrangement (1008: 1819, 1801) or the monitor bitmap (1007: 1812)
    VistaLabel {
      visible: sheet.multi
      x: sheet.du(7)
      y: sheet.dv(7)
      width: sheet.du(238)
      wrapMode: Text.WordWrap
      text: "Click a monitor icon to pick the display to change."
    }

    Rectangle {
      id: arrangement
      visible: sheet.multi
      x: sheet.du(7)
      y: sheet.dv(18)
      width: sheet.du(238)
      height: sheet.dv(82)
      color: VistaScheme.sc.face
      border.width: 1
      border.color: "#000000"

      // Stock's layout (logical rects, a placed one held until the next
      // read), scaled to fit and centred.
      readonly property var rects: sheet.host.shownRects || []
      readonly property var bounds: {
        var b = { x: 0, y: 0, r: 1, b: 1 }
        for (var i = 0; i < rects.length; i++) {
          var r = rects[i]
          if (i === 0 || r.x < b.x) b.x = r.x
          if (i === 0 || r.y < b.y) b.y = r.y
          if (i === 0 || r.x + r.w > b.r) b.r = r.x + r.w
          if (i === 0 || r.y + r.h > b.b) b.b = r.y + r.h
        }
        return b
      }
      readonly property real k: Math.min((width - Style.space(24)) / Math.max(1, bounds.r - bounds.x),
                                         (height - Style.space(20)) / Math.max(1, bounds.b - bounds.y))
      readonly property real offX: (width - (bounds.r - bounds.x) * k) / 2
      readonly property real offY: (height - (bounds.b - bounds.y) * k) / 2

      Repeater {
        model: arrangement.rects
        Item {
          id: slot
          required property var modelData
          readonly property int seg: sheet.segmentIndex(modelData.name)
          x: arrangement.offX + (modelData.x - arrangement.bounds.x) * arrangement.k + Style.space(1)
          y: arrangement.offY + (modelData.y - arrangement.bounds.y) * arrangement.k + Style.space(1)
          width: Math.max(4, modelData.w * arrangement.k - Style.space(2))
          height: Math.max(4, modelData.h * arrangement.k - Style.space(2))
          MonitorBox {
            anchors.fill: parent
            index: slot.seg
            display: sheet.segments[slot.seg] || ({ name: slot.modelData.name })
          }
        }
      }

      // Stock's "layout" stop: ctrl+arrows place the shown display.
      Rectangle {
        anchors.fill: parent
        anchors.margins: Style.space(2)
        visible: sheet.cursorHere("layout")
        color: "transparent"
        border.width: 1
        border.color: "#000000"
        opacity: 0.45
      }
    }

    // Vista's Display Settings drew each monitor as a blue rounded panel
    // with its number, in the screen's proportions.
    Rectangle {
      visible: !sheet.multi
      readonly property var d: sheet.cur || ({})
      readonly property real aspect: (d.width || 16) / Math.max(1, d.height || 9)
      height: sheet.dv(80)
      width: Math.min(sheet.du(150), height * aspect)
      x: (parent.width - width) / 2
      y: sheet.dv(7) + (sheet.dv(107) - height) / 2
      radius: Style.space(3)
      border.width: 2
      border.color: "#3A6EA5"
      gradient: Gradient {
        GradientStop { position: 0; color: "#8DB8E8" }
        GradientStop { position: 1; color: "#3D7BC4" }
      }
      Text {
        anchors.centerIn: parent
        text: "1"
        color: "#FFFFFF"
        font.family: "Segoe UI"
        font.pixelSize: Style.space(44)
        style: Text.Raised; styleColor: "#40000000"
      }
    }

    // ---- Display: (1820) and its combo (1800) / static (1811) ----------
    VistaLabel {
      x: sheet.du(7)
      y: sheet.dv(sheet.multi ? 102 : 124)
      text: "<u>D</u>isplay:"
    }
    VistaLabel {
      visible: !sheet.multi
      x: sheet.du(7)
      y: sheet.dv(134)
      width: sheet.du(238)
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: sheet.cur ? sheet.displayLabel(sheet.cur, 0) : "(no display)"
    }

    // ---- Screen resolution (1818) holds brightness ---------------------
    VistaGroupBox {
      x: sheet.du(7)
      y: sheet.dv(sheet.groupsY)
      width: sheet.du(115)
      height: sheet.dv(43)
      caption: "Brightness"
      enabled: sheet.brightnessAvailable
    }
    VistaLabel {
      x: sheet.du(13)
      y: sheet.dv(sheet.groupsY + 10) + (sheet.dv(17) - height) / 2
      text: "Less"
      enabled: sheet.brightnessAvailable
    }
    VistaTrackbar {
      id: brightTrack
      x: sheet.du(32)
      y: sheet.dv(sheet.groupsY + 10)
      width: sheet.du(62)
      height: sheet.dv(17)
      from: 1
      to: 100
      stepSize: 1
      pageSize: 10
      tickCount: 11
      enabled: sheet.brightnessAvailable
      focused: sheet.cursorHere("brightness")
      value: Math.max(1, sheet.host.currentBrightness)
      onMoved: function(v) {
        if (!sheet.cur) return
        sheet.cursorTo("brightness", -1)
        sheet.host.previewBrightness(sheet.cur.name, v)
      }
      onPressedChanged: if (!pressed) sheet.host.vistaBrightnessReleased(dragValue)
    }
    VistaLabel {
      x: sheet.du(97)
      y: sheet.dv(sheet.groupsY + 10) + (sheet.dv(17) - height) / 2
      text: "More"
      enabled: sheet.brightnessAvailable
    }
    VistaLabel {
      x: sheet.du(14)
      y: sheet.dv(sheet.groupsY + 30)
      width: sheet.du(100)
      horizontalAlignment: Text.AlignHCenter
      enabled: sheet.brightnessAvailable
      text: sheet.brightnessAvailable ? Math.round(brightTrack.shown) + "%" : "Fixed brightness"
    }

    // ---- Color quality (1817) holds scale -------------------------------
    VistaGroupBox {
      x: sheet.du(129)
      y: sheet.dv(sheet.groupsY)
      width: sheet.du(116)
      height: sheet.dv(43)
      caption: "Scale"
    }
    VistaLabel {
      visible: sheet.multi && !!sheet.cur
      x: sheet.du(135)
      y: sheet.dv(sheet.groupsY + 28)
      width: sheet.du(103)
      horizontalAlignment: Text.AlignHCenter
      textFormat: Text.PlainText
      text: sheet.cur ? "Applies to " + sheet.cur.name : ""
    }

    // ---- Resolution and refresh rate, stock's option lists --------------
    VistaGroupBox {
      x: sheet.du(7)
      y: sheet.dv(sheet.modeY)
      width: sheet.du(115)
      height: sheet.dv(30)
      caption: "Resolution"
    }
    VistaGroupBox {
      x: sheet.du(129)
      y: sheet.dv(sheet.modeY)
      width: sheet.du(116)
      height: sheet.dv(30)
      caption: "Refresh rate"
    }

    // ---- Font size (1014: 1216) holds text size -------------------------
    VistaGroupBox {
      x: sheet.du(7)
      y: sheet.dv(sheet.textY)
      width: sheet.du(238)
      height: sheet.dv(30)
      caption: "Text size"
    }
    VistaLabel {
      x: sheet.du(177)
      y: sheet.dv(sheet.textY + 12) + (sheet.dv(12) - height) / 2
      width: sheet.du(62)
      textFormat: Text.PlainText
      text: "Shell and GTK"
    }

    // ---- Extend (1008: 1805): unchecked is stock's Mirror ---------------
    VistaCheckBox {
      visible: sheet.host.mirrorAvailable
      x: sheet.du(7)
      y: sheet.dv(sheet.extendY)
      text: "<u>E</u>xtend my desktop onto this monitor."
      checked: !sheet.host.mirrorEnabled
      focused: sheet.cursorHere("mirror")
      onToggled: sheet.host.setMirror(!sheet.host.mirrorEnabled)
    }

    // ---- Identify / Troubleshoot / Advanced: nothing behind them here ---
    Row {
      x: sheet.du(sheet.multi ? 68 : 126)
      y: sheet.dv(sheet.buttonsY)
      spacing: sheet.du(4) - Style.space(3)
      VistaButton { visible: sheet.multi; text: "<u>I</u>dentify"; enabled: false; width: sheet.du(56) }
      VistaButton { text: "<u>T</u>roubleshoot..."; enabled: false; width: sheet.du(59) }
      VistaButton { text: "Ad<u>v</u>anced"; enabled: false; width: sheet.du(56) }
    }

    // The drop-down combos last, lowest first, so an open list sits over
    // everything below it. Vista moves a closed list's selection with the
    // arrows; stock applies the cursor's choice on Enter, so a combo with
    // the cursor shows the cursor's.
    VistaComboBox {
      id: textCombo
      z: 3
      x: sheet.du(13)
      y: sheet.dv(sheet.textY + 12)
      width: sheet.du(160)
      model: (sheet.host.textSizeStops || []).map(function(px) { return px + " px" })
      currentIndex: sheet.host.currentTextIndex()
      focused: sheet.cursorHere("textsize")
      visibleRows: model.length
      onActivated: function(i) {
        sheet.cursorTo("textsize", -1)
        var d = i - sheet.host.currentTextIndex()
        if (d !== 0) sheet.host.adjustTextSize(d)
      }
    }
    VistaComboBox {
      id: rateCombo
      z: 4
      x: sheet.du(135)
      y: sheet.dv(sheet.modeY + 11)
      width: sheet.du(103)
      readonly property var rates: sheet.cur ? sheet.cur.refreshes : []
      enabled: rates.length > 0
      model: rates.length > 0 ? rates.map(function(r) { return r.label + " Hertz" })
                              : [sheet.cur ? Math.round(sheet.cur.refreshRate) + " Hertz" : ""]
      currentIndex: {
        if (sheet.cursorHere("refresh")) return sheet.host.selectedIndex
        for (var i = 0; i < rates.length; i++)
          if (Number(rates[i].label) === Math.round(sheet.cur.refreshRate)) return i
        return rates.length > 0 ? -1 : 0
      }
      focused: sheet.cursorHere("refresh")
      visibleRows: model.length
      onActivated: function(i) {
        sheet.cursorTo("refresh", i)
        sheet.host.setResolution(sheet.cur.name, sheet.cur.current + "@" + rates[i].rate)
      }
    }
    VistaComboBox {
      id: resCombo
      z: 5
      x: sheet.du(13)
      y: sheet.dv(sheet.modeY + 11)
      width: sheet.du(103)
      readonly property var sizes: sheet.cur ? sheet.cur.resolutions : []
      enabled: sizes.length > 0
      model: sizes.length > 0 ? sizes.map(sheet.pixels) : [sheet.cur ? sheet.pixels(sheet.cur.current) : ""]
      currentIndex: sheet.cursorHere("resolution") ? sheet.host.selectedIndex
                    : sizes.length > 0 ? sizes.indexOf(sheet.cur.current) : 0
      focused: sheet.cursorHere("resolution")
      visibleRows: model.length
      onActivated: function(i) {
        sheet.cursorTo("resolution", i)
        sheet.host.setResolution(sheet.cur.name, sizes[i])
      }
    }
    VistaComboBox {
      id: scaleCombo
      z: 6
      x: sheet.du(135)
      y: sheet.dv(sheet.groupsY + 11)
      width: sheet.du(103)
      readonly property var scales: sheet.cur ? sheet.cur.scales : []
      model: scales.map(function(v) { return Model.cleanScale(v, sheet.cur.width, sheet.cur.height) + "x" })
      currentIndex: sheet.cursorHere("scale") ? sheet.host.selectedIndex : (sheet.cur ? sheet.cur.scaleIndex : -1)
      focused: sheet.cursorHere("scale")
      visibleRows: model.length
      onActivated: function(i) {
        sheet.cursorTo("scale", i)
        sheet.host.setScale(sheet.cur.name, scales[i])
      }
    }
    VistaComboBox {
      id: displayCombo
      visible: sheet.multi
      z: 7
      x: sheet.du(7)
      y: sheet.dv(111)
      width: sheet.du(238)
      model: sheet.segments.map(function(d, i) { return sheet.displayLabel(d, i) })
      currentIndex: sheet.sel
      focused: sheet.cursorHere("displays")
      visibleRows: model.length
      onActivated: function(i) { sheet.pick(i) }
    }
  }
}
