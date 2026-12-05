// ocko.vista-power: omarchy.power for the Vista notification area (Windows Vista
// theme only; see omarchy/vista/bin/vista-mode). Lines 9-476 are
// /usr/share/omarchy/shell/plugins/panels/power/Panel.qml (omarchy.power 4.6.0,
// sha256 bae84e7cbfec3bdfcb43d7ef087ed6689717df6252f5a323c2c7ff3ff9d59bb1,
// lines 1-467): the logic and the bar button, with three lines marked "Vista:"
// (the phrase fade's target). The card below them is rebuilt as Vista's battery
// meter flyout (VistaPower.qml). Model.js is stock 4.6.0 verbatim.
// Re-diff the logic against a newer Omarchy: diff <(sed -n 9,476p Panel.qml) <(sed -n 1,467p <stock>)
import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

Panel {
  id: root
  moduleName: "omarchy.power"
  ipcTarget: "omarchy.power"
  // manageIpc: false so this panel can own the single IpcHandler the target
  // permits — needed for the togglePercentage method below.
  manageIpc: false
  property var batteryInfo: ({})
  property var profiles: []
  property string activeProfile: ""
  property int profileIndex: 0
  property string activeChargeLimit: ""
  property string focusRow: "profile"
  property string chargeLimitError: ""
  property bool cursorActive: false
  readonly property var batteryService: bar && bar.shell && typeof bar.shell.firstPartyServiceFor === "function"
    ? bar.shell.firstPartyServiceFor("omarchy.battery") : null
  readonly property bool showPercentage: setting("showPercentage", false) === true
  // With the percentage shown the button paints a text block wider than an
  // icon, so the open-panel mark takes the painted width instead of the
  // icon-sized fraction of the slot the fallback assumes.
  readonly property real openPanelIndicatorWidth: showPercentage && !button.vertical ? button.paintedContentWidth : 0
  readonly property bool batteryPresent: {
    var device = UPower.displayDevice
    return !!(device && device.isPresent)
  }
  readonly property bool chargeLimitSupported: root.batteryInfo.limit_supported === "1"
  readonly property bool chargeLimitEnabled: root.activeChargeLimit === "on" || root.activeChargeLimit === "once"
  readonly property real chargeLimitFraction: Model.chargeLimitFraction(root.batteryInfo)
  readonly property string chargeLimitLabel: Model.chargeLimitLabel(root.batteryInfo, Commons.I18n.t, Commons.I18n.formatNumber)
  readonly property bool showTopUpButton: root.chargeLimitSupported && root.chargeLimitEnabled
  readonly property bool toppingUpOnce: root.chargeLimitSupported && root.activeChargeLimit === "once"
  readonly property string sleepShort: Model.formatSleepShort(root.batteryInfo, Commons.I18n.formatNumber)
  readonly property string sleepTooltip: Model.formatSleepTooltip(root.batteryInfo, Commons.I18n.formatNumber)
  readonly property bool sleepLowS0ix: Model.isLowS0ix(root.batteryInfo)

  function upowerStates() {
    return {
      Charging: UPowerDeviceState.Charging,
      Discharging: UPowerDeviceState.Discharging,
      FullyCharged: UPowerDeviceState.FullyCharged,
      PendingCharge: UPowerDeviceState.PendingCharge
    }
  }

  function moveCursor(dx, dy) {
    var next = Model.moveFocus(
      focusRow,
      profileIndex,
      dx,
      dy,
      chargeLimitSupported,
      showTopUpButton,
      profiles.length
    )
    focusRow = next.focusRow
    profileIndex = next.profileIndex
  }

  function activateCursor() {
    if (focusRow === "limit" && chargeLimitSupported) {
      toggleChargeLimit()
      return
    }
    if (focusRow === "topup" && showTopUpButton) {
      toggleTopUpOnce()
      return
    }
    if (profileIndex < 0 || profileIndex >= profiles.length) return
    setProfile(profiles[profileIndex])
  }

  function batteryIcon() {
    var device = UPower.displayDevice
    return Model.batteryIcon(device, root.discharging, upowerStates(), root.chargeRateFresh, root.activeChargeLimit)
  }

  function modeLabel() {
    var device = UPower.displayDevice
    return Model.modeLabel(device, root.discharging, upowerStates(), Commons.I18n.t, root.chargeRateFresh, root.activeChargeLimit)
  }

  function profileIcon(name) {
    return Model.profileIcon(name)
  }

  readonly property bool fullyCharged: {
    var device = UPower.displayDevice
    return device && device.isPresent && device.state === UPowerDeviceState.FullyCharged && !root.chargeThresholdActive
  }
  readonly property bool discharging: {
    var device = UPower.displayDevice
    return !!(device && device.isPresent && UPower.onBattery)
  }
  // False from the moment external power arrives until the battery has had
  // time to report a charge rate measured with it. Some batteries refresh
  // the rate only every half minute, and until then it reads 0 W.
  property bool chargeRateFresh: true
  onDischargingChanged: {
    chargeRateFresh = discharging
    if (discharging) chargeRateSettle.stop()
    else chargeRateSettle.restart()
  }
  Timer {
    id: chargeRateSettle
    interval: 90000
    onTriggered: root.chargeRateFresh = true
  }
  readonly property bool chargeThresholdActive: {
    var device = UPower.displayDevice
    return Model.chargeThresholdActive(device, root.discharging, upowerStates(), root.chargeRateFresh, root.activeChargeLimit)
  }
  readonly property bool batteryFull: fullyCharged || (!root.discharging && batteryFraction >= 1)
  readonly property bool batteryFlowIdle: batteryFull || chargeThresholdActive

  // 0..1 charge level, used by the visual progress bar.
  readonly property real batteryFraction: {
    var d = UPower.displayDevice
    return Model.batteryFraction(d)
  }

  readonly property bool charging: {
    var d = UPower.displayDevice
    return d && d.isPresent && !UPower.onBattery && !root.batteryFlowIdle
  }

  readonly property color batteryFillColor: {
    return root.bar ? root.bar.foreground : Commons.Color.foreground
  }

  // Cute agent-flavored phrases shown in the hero status line, rotated on a
  // timer so the panel feels alive when current is flowing (either direction).
  readonly property var chargingPhrases: [
    Commons.I18n.t("power.chargingPhrase1"),
    Commons.I18n.t("power.chargingPhrase2"),
    Commons.I18n.t("power.chargingPhrase3"),
    Commons.I18n.t("power.chargingPhrase4"),
    Commons.I18n.t("power.chargingPhrase5"),
    Commons.I18n.t("power.chargingPhrase6"),
    Commons.I18n.t("power.chargingPhrase7"),
    Commons.I18n.t("power.chargingPhrase8"),
    Commons.I18n.t("power.chargingPhrase9")
  ]
  readonly property var onBatteryPhrases: [
    Commons.I18n.t("power.dischargingPhrase1"),
    Commons.I18n.t("power.dischargingPhrase2"),
    Commons.I18n.t("power.dischargingPhrase3"),
    Commons.I18n.t("power.dischargingPhrase4"),
    Commons.I18n.t("power.dischargingPhrase5"),
    Commons.I18n.t("power.dischargingPhrase6"),
    Commons.I18n.t("power.dischargingPhrase7"),
    Commons.I18n.t("power.dischargingPhrase8"),
    Commons.I18n.t("power.dischargingPhrase9")
  ]
  property int phraseIndex: 0

  // Whichever list is "active" given the current power state.
  readonly property var activePhrases: {
    if (fullyCharged) return []
    if (charging) return chargingPhrases
    if (discharging) return onBatteryPhrases
    return []
  }
  readonly property bool rotatingPhrases: activePhrases.length > 0

  // The battery script's readings in the current language's digits; the
  // time field already comes translated, so it is shown as it arrives.
  function reading(raw) {
    return Model.localizeReading(raw, Commons.I18n.formatNumber)
  }

  readonly property string heroStatusText: {
    if (chargeThresholdActive && batteryInfo.threshold)
      return Commons.I18n.t("power.holdingAt").arg(root.reading(batteryInfo.threshold))
    if (fullyCharged) return Commons.I18n.t("power.fullyCharged")
    if (rotatingPhrases) return activePhrases[phraseIndex % activePhrases.length]
    return modeLabel()
  }

  // The battery history chart, rebuilt from the battery service's tallies
  // only while the panel is open.
  property var usage: Model.usageChart(null, 0)

  function usageDuration(seconds) {
    var minutes = Math.round(seconds / 60)
    var h = Commons.I18n.formatNumber(Math.floor(minutes / 60))
    var m = Commons.I18n.formatNumber(minutes % 60)
    if (minutes < 60) return Commons.I18n.t("power.durationMinutes").arg(m)
    if (minutes % 60 === 0) return Commons.I18n.t("power.durationHours").arg(h)
    return Commons.I18n.t("power.durationHoursMinutes").arg(h).arg(m)
  }

  function usageTime(seconds) {
    return Qt.locale(Commons.I18n.formatLocale).toString(new Date(seconds * 1000), "HH:mm")
  }

  function profileName(profile) {
    switch (profile) {
      case PowerProfile.PowerSaver: return "power-saver"
      case PowerProfile.Performance: return "performance"
      default: return "balanced"
    }
  }

  property string deferredProfile: ""

  function syncActiveProfile(name, force) {
    if (!name) return
    if (!force && actionProc.running) {
      deferredProfile = name
      return
    }
    activeProfile = name
    if (opened && !cursorActive) {
      var idx = profiles.indexOf(activeProfile)
      if (idx >= 0) profileIndex = idx
    }
  }

  property bool batteryRefreshPending: false

  function refreshBatteryInfo() {
    if (!batteryPresent) return
    if (batteryProc.running) {
      batteryRefreshPending = true
      return
    }
    batteryRefreshPending = false
    batteryProc.running = true
  }

  function refresh() {
    if (!batteryPresent) return

    refreshBatteryInfo()
    usage = Model.usageChart(batteryService ? batteryService.usage : null, Math.floor(Date.now() / 1000))
    if (profiles.length === 0 && !profilesProc.running) profilesProc.running = true
  }

  function updateBatteryInfo(raw) {
    var next = Model.parseKeyValue(raw)
    // Keep last known good data if a refresh briefly returns nothing — happens
    // around AC plug/unplug events. Avoids the section collapsing mid-transition.
    if (Object.keys(next).length === 0) return
    batteryInfo = next
    if (!limitProc.running && next.limit_state) {
      activeChargeLimit = next.limit_state
    }
    if (next.limit_supported !== "1" && focusRow !== "profile") {
      focusRow = "profile"
    } else if (focusRow === "topup" && !chargeLimitEnabled) {
      focusRow = "limit"
    }
  }

  function updateProfiles(raw) {
    var parsed = Model.parseProfiles(raw, profileIndex)
    // Same guard as battery: preserve the last known profile list across
    // transient empty payloads so the buttons don't blink out.
    if (parsed.profiles.length === 0) return
    profiles = parsed.profiles
    activeProfile = parsed.activeProfile
    profileIndex = parsed.profileIndex
    if (opened && !cursorActive) {
      var idx = profiles.indexOf(activeProfile)
      if (idx >= 0) profileIndex = idx
    }
  }

  function setProfile(profile) {
    if (!profile || actionProc.running) return
    // Reflect the chosen profile immediately; on failure or daemon change, the
    // exit/reactive handlers reconcile back to the true active profile.
    deferredProfile = ""
    activeProfile = profile
    var idx = profiles.indexOf(profile)
    if (idx >= 0) profileIndex = idx
    actionProc.command = ["omarchy-powerprofiles-set", root.discharging ? "battery" : "ac", profile]
    actionProc.running = true
  }

  function setChargeLimit(mode) {
    if (!mode || limitProc.running || !chargeLimitSupported) return
    chargeLimitError = ""
    activeChargeLimit = mode
    if (mode === "off" && focusRow === "topup") focusRow = "limit"
    limitProc.command = ["omarchy-battery-limit", mode]
    limitProc.running = true
  }

  function toggleChargeLimit() {
    setChargeLimit(chargeLimitEnabled ? "off" : "on")
  }

  function toggleTopUpOnce() {
    setChargeLimit(toppingUpOnce ? "on" : "once")
  }

  function togglePercentage() {
    root.settings = Object.assign({}, root.settings, { showPercentage: !root.showPercentage })
    if (root.bar && root.bar.shell) root.bar.shell.updateEntryInline(root.moduleName, root.settings)
  }

  ShellIpc {
    target: "omarchy.power"

    function open() { root.open() }
    function close() { root.close() }
    function show() { root.open() }
    function hide() { root.close() }
    function toggle() { root.toggle() }
    function togglePercentage() { root.togglePercentage() }
  }

  onOpenedChanged: {
    if (opened) {
      if (!batteryPresent) {
        // Deferred: closing here writes the very property whose change
        // is being notified, which QML reports as a binding loop for
        // Panel.opened on every open attempt without a battery.
        Qt.callLater(function() { root.close() })
        return
      }

      if (batteryService && batteryService.activePowerProfile)
        syncActiveProfile(batteryService.activePowerProfile)
      chargeLimitError = ""
      refresh()
      var idx = profiles.indexOf(activeProfile)
      profileIndex = idx >= 0 ? idx : 0
      focusRow = "profile"
      cursorActive = false
    }
  }

  onBatteryPresentChanged: if (!batteryPresent) close()

  visible: batteryPresent
  implicitWidth: batteryPresent ? button.implicitWidth : 0
  implicitHeight: batteryPresent ? button.implicitHeight : 0

  Connections {
    target: PowerProfiles
    function onProfileChanged() { root.syncActiveProfile(root.profileName(PowerProfiles.profile)) }
  }

  Connections {
    target: root.batteryService
    function onActivePowerProfileChanged() {
      if (root.batteryService) root.syncActiveProfile(root.batteryService.activePowerProfile)
    }
    function onChargeLimitSignalsChanged() {
      if (root.opened) root.refresh()
      else root.refreshBatteryInfo()
    }
  }

  Process {
    id: batteryProc
    command: ["omarchy-battery-status", "--shell"]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.updateBatteryInfo(text) }
    onExited: {
      if (root.batteryRefreshPending) Qt.callLater(root.refreshBatteryInfo)
    }
  }

  Process {
    id: profilesProc
    command: ["omarchy-powerprofiles-list", "--active-state"]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.updateProfiles(text) }
  }

  Process {
    id: actionProc
    onExited: function(exitCode) {
      var deferred = root.deferredProfile
      root.deferredProfile = ""
      if (exitCode !== 0) {
        if (root.batteryService && root.batteryService.activePowerProfile)
          root.syncActiveProfile(root.batteryService.activePowerProfile, true)
        if (!profilesProc.running) profilesProc.running = true
      } else {
        if (deferred !== "") root.syncActiveProfile(deferred, true)
        if (root.batteryService) root.batteryService.refreshPowerProfile()
        else if (!profilesProc.running) profilesProc.running = true
      }
    }
  }

  Process {
    id: limitProc
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.chargeLimitError = Commons.I18n.t("power.chargeLimitFailed")
      } else {
        root.chargeLimitError = ""
      }
      root.refreshBatteryInfo()
    }
  }

  Timer { interval: 5000; running: root.opened; repeat: true; onTriggered: root.refresh() }

  // Rotate the status phrase while the panel is open and we're in a
  // rotating state (charging or on battery). The text swap is wrapped in a
  // fade so the changeover reads as one organism rather than a hard cut.
  Timer {
    id: phraseTimer
    interval: 2800
    running: root.opened && root.rotatingPhrases
    repeat: true
    triggeredOnStart: false
    onTriggered: phraseSwap.restart()
  }

  SequentialAnimation {
    id: phraseSwap
    PropertyAnimation {
      target: panel.loadedContent ? panel.loadedContent.heroStatus : heroStatus; property: "opacity"  // Vista: was : null (our eager card leaves loadedContent null)
      to: 0.0; duration: Style.duration(150); easing.type: Easing.OutCubic
    }
    ScriptAction {
      script: {
        var n = root.activePhrases.length
        if (n > 0) root.phraseIndex = (root.phraseIndex + 1) % n
      }
    }
    PropertyAnimation {
      target: panel.loadedContent ? panel.loadedContent.heroStatus : heroStatus; property: "opacity"  // Vista: was : null (our eager card leaves loadedContent null)
      to: 1.0; duration: Style.duration(200); easing.type: Easing.OutCubic
    }
  }

  // If we leave a rotating state mid-swap, halt the animation and snap back
  // to full opacity so "FULLY CHARGED" is legible immediately rather than
  // appearing dimmed.
  Connections {
    target: root
    function onRotatingPhrasesChanged() {
      if (!root.rotatingPhrases) {
        phraseSwap.stop()
        if (panel.loadedContent) panel.loadedContent.heroStatus.opacity = 1.0
        else heroStatus.opacity = 1.0  // Vista: the root stub below
      }
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.batteryIcon()
    labelText: root.showPercentage && !vertical ? Commons.I18n.formatNumber(Math.round(root.batteryFraction * 100)) + "%" : ""
    tooltipText: ""
    onPressed: function(b) {
      if (!root.batteryPresent) return
      if (b === Qt.RightButton) root.togglePercentage()
      else root.toggle()
    }
  }

  // =========================================================================
  // Vista UI (ocko.vista-power). Everything above is stock (see the header)
  // apart from the lines marked "Vista:".
  // Everything below replaces stock's card and its InfoPair components.
  // =========================================================================

  // Opened from the tray, Vista showed the Power Meter page.
  property int vistaTab: 1

  // The notification-area battery as a batmeter.dll frame (assets
  // graphics/taskbar/battery/<n>.png); 30 (no battery) without one. ocko.vista-taskbar
  // reads it off the button's parent in preference to the glyph, because
  // the glyph cannot tell "on AC, held at the charge threshold" (stock shows
  // the on-battery glyphs then) or "charging at 90%+" (the full glyph) apart.
  // On AC Vista showed the plug, with the battery beside it while charging.
  readonly property int vistaBatteryFrame: {
    var d = UPower.displayDevice
    if (!d || !d.isPresent) return 30
    var s = upowerStates()
    // batmeter.dll BITMAP 306 (bin/vista-art): 0-9 on battery and 19-28
    // charging, in 10% steps; 42 on AC, full or held at the charge threshold.
    var level = Math.max(0, Math.min(9, Math.ceil(root.batteryFraction * 10) - 1))
    if (!root.discharging) {
      if (d.state === s.Charging && !root.chargeThresholdActive) return 19 + level
      return 42
    }
    return level
  }


  // Vista's battery tooltip.
  function vistaDuration(seconds) {
    var m = Math.round(seconds / 60), h = Math.floor(m / 60)
    m = m % 60
    return (h > 0 ? h + " hr " : "") + m + " min"
  }
  readonly property string vistaTooltip: {
    var d = UPower.displayDevice
    if (!d || !d.isPresent) return ""
    var pct = Math.round(root.batteryFraction * 100)
    if (root.discharging)
      return (d.timeToEmpty > 0 ? vistaDuration(d.timeToEmpty) + " (" + pct + "%)" : pct + "%") + " remaining"
    if (vistaBatteryFrame >= 19 && vistaBatteryFrame <= 28) return pct + "% remaining (charging)"
    return pct >= 99 ? "Fully charged (100%)" : pct + "% remaining (plugged in)"
  }
  Binding { target: button; property: "tooltipText"; value: root.vistaTooltip }

  function vistaBareCard(item) {
    var card = item && item.parent ? item.parent.parent : null
    if (card && "radius" in card) {
      card.color = "transparent"
      card.radius = 0
    }
  }

  // Stock owns onOpenedChanged; a second handler on root would not load.
  Connections {
    target: root
    function onOpenedChanged() {
      if (root.opened) root.vistaTab = 1
      else sheet.closeCombo()
    }
  }

  // Stock's phrase swap animates this id's opacity (retargeted by the
  // "Vista:" lines above, since loadedContent is null for this eager card);
  // the view's status line follows it.
  Item { id: heroStatus; visible: false }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened && root.batteryPresent
    focusTarget: keyCatcher
    padding: 0
    borderSpec: Border.none()
    contentWidth: sheet.width
    contentHeight: sheet.height

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      Component.onCompleted: root.vistaBareCard(keyCatcher)
      // Stock's cursor model, unchanged: the plans, then the charge-limit
      // and top-up check boxes when stock offers them.
      onMoveRequested: function(dx, dy) {
        if (!root.cursorActive) { root.cursorActive = true; return }
        root.moveCursor(dx, dy)
      }
      onActivateRequested: if (root.cursorActive) root.activateCursor()
      onCloseRequested: {
        if (sheet.comboOpen) sheet.closeCombo()
        else root.close()
      }
      onTabRequested: function(direction) { root.switchPanel(direction) }

      VistaPower {
        id: sheet
        host: root
        statusOpacity: heroStatus.opacity
      }
    }
  }
}
