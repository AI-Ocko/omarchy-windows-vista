// ocko.vista-polkit: omarchy.polkit for the Windows Vista themes (see omarchy/vista/bin/
// vista-mode). Lines 9-424 are /usr/share/omarchy/shell/plugins/polkit/PolkitAgent.qml
// (omarchy.polkit 4.6.0, sha256 91f5548197b14eb94a8c4a90bf0e936286568987da5b7aa5cc9dd6a664904638,
// lines 1-415: the whole polkit, PAM/fingerprint and drive-unlock flow) verbatim except
// two "Vista:" lines (the vista/qml import; agentMarkSource via OMARCHY_PATH). The rest
// is the Vista UAC window in place of stock's (416-702). PolkitModel.js is 4.6.0 verbatim.
// Re-diff against a newer Omarchy: diff <(sed -n 9,424p PolkitAgent.qml) <(sed -n 1,415p <stock>)
// (only the two "Vista:" lines differ).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Polkit
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "PolkitModel.js" as PolkitModel
import "../../vista/qml"  // Vista: VistaWindow, VistaButton, VistaTextField

Item {
  id: root

  property string fontFamily: Style.font.menuFamily
  // Bound to the central [polkit] section in shell.toml via Commons.Color.qml.
  property color accent: Commons.Color.polkit.accent
  property color background: Commons.Color.polkit.background
  property color foreground: Commons.Color.polkit.text
  property color border: Commons.Color.polkit.border
  property color borderError: Commons.Color.polkit.borderError
  property var borderSpec: Border.surfaceSpec("polkit", errorFlash ? "border-error" : "border", errorFlash ? borderError : border, Math.max(1, Style.space(2)), "border-alpha")
  property color scrim: Commons.Color.polkit.scrim
  readonly property int cornerRadius: Style.cornerRadius
  property int contentMargin: Style.spacing.panelPadding
  property int fieldHeight: Math.max(Style.space(42), Style.spacing.controlHeight)

  // Set immediately on polkit auth success or cancel so the overlay drops its
  // exclusive keyboard focus and pointer grab without waiting for polkitd to
  // finish tearing down the D-Bus flow.
  property bool dismissed: false
  property bool submitted: false
  property bool cancelRevealed: false
  property string currentMessage: ""
  // What a command asked its next prompt to say, as it knows what it's for
  // and pkexec names only the program: one prompt, for that program, within
  // a minute. Taken by the prompt it fits, which keeps it as currentLabel.
  property var expected: null
  property string currentLabel: ""
  // The coding agent a prompt comes from ({ mark, name, light }), whose icon
  // in the agents plugin takes the padlock's place. Looked up per prompt, and
  // the padlock waits for the answer so it doesn't flash before the mark.
  property var currentAgent: null
  property bool requesterPending: false
  property int requestSerial: 0
  readonly property url agentMarkSource: {
    if (!currentAgent) return ""
    var suffix = currentAgent.light && Util.luminance(background) >= 0.5 ? "-light.svg" : ".svg"
    return "file://" + Quickshell.env("OMARCHY_PATH") + "/shell/plugins/agents/assets/" + currentAgent.mark + suffix  // Vista: a clone has no ../agents
  }
  property string currentPrompt: ""
  property string currentSupplementary: ""
  property bool responseRequired: false
  property bool responseVisible: false
  property bool failed: false
  property bool errorFlash: false
  // pam_fprintd appears in the polkit PAM stack (a sensor is enrolled).
  property bool fingerprintConfigured: false
  // Lid shut right now — the reader is physically unreachable, so we fall back
  // to the password even when a sensor is enrolled. Refreshed per request.
  property bool laptopClosed: false
  property int shakeOffset: 0
  // The encrypted drive being asked for (omarchy-drive-unlock), not polkit:
  // the card unlocks it with the password itself, so a wrong one is asked again.
  property string driveDevice: ""
  property string driveLabel: ""
  // Drives waiting their turn, as { device, label }: one card at a time.
  property var driveQueue: []

  readonly property bool dialogVisible: (polkitAgent.isActive && !dismissed) || driveDevice !== ""

  onSubmittedChanged: if (submitted) hideCancel()

  PointerMoveGate {
    id: pointerGate
    threshold: 8
  }

  function hideCancel() {
    cancelRevealed = false
    pointerGate.reset()
  }
  // We show one method at a time. Fingerprint owns the dialog while PAM is
  // waiting on the reader (lid open, sensor enrolled); the moment PAM asks for
  // a password — including immediately when the lid is shut and the clamshell
  // gate skips pam_fprintd — we switch to the password field instead.
  readonly property bool fingerprintMode: fingerprintConfigured && !laptopClosed && dialogVisible && !responseRequired && !submitted && !errorFlash
  readonly property int cardHeight: panel.height > 0 ? Math.min(fieldHeight + contentMargin * 2, panel.height - Style.gapsOut * 2) : fieldHeight + contentMargin * 2
  // Password mode is a wide field; fingerprint mode collapses to a square that
  // just frames the centered sensor icon.
  readonly property int cardWidth: fingerprintMode ? cardHeight : Math.min(Style.space(312), Math.max(Style.space(260), panel.width - Style.gapsOut * 2))

  // A pkexec prompt always shows what it runs on a dimmer second line under
  // either the caller's reason or the default authorization heading.
  function authorizationLabel(message) {
    var label = PolkitModel.singleLine(currentLabel)
    if (label !== "") return label
    var text = message ? PolkitModel.authorizationLabel(message, I18n.t, currentAgent ? currentAgent.name : "") : ""
    return text !== "" ? text : I18n.t("polkit.authenticationNeeded")
  }

  // The command a pkexec prompt runs, shown on the second line under the heading.
  readonly property string labelProgram: PolkitModel.singleLine(PolkitModel.promptProgram(currentMessage))

  ShellIpc {
    target: "omarchy.polkit"
    function expect(program: string, label: string): string {
      root.expected = { program: program, label: label, until: Date.now() + 60000 }
      return "ok"
    }
    function unlockDrive(device: string, label: string): string {
      root.queueDrive(device, label)
      return "ok"
    }
  }

  function loadPamConfig(raw) {
    fingerprintConfigured = PolkitModel.fingerprintConfiguredFromPamConfig(raw)
  }

  function refreshLidState() {
    if (!laptopClosedProc.running) laptopClosedProc.running = true
  }

  function clearRequester() {
    currentAgent = null
    requesterPending = false
    requesterTimeout.stop()
    // A lookup still running is for a prompt that's gone, not for what comes
    // next, a drive's card included.
    requestSerial++
  }

  function resetSnapshot() {
    currentMessage = ""
    currentLabel = ""
    clearRequester()
    currentPrompt = ""
    currentSupplementary = ""
    responseRequired = false
    responseVisible = false
    failed = false
    errorFlash = false
    submitted = false
    hideCancel()
    passwordInput.text = ""
  }

  function syncFromFlow() {
    var flow = polkitAgent.flow
    if (!flow) return

    currentMessage = String(flow.message || "")
    currentPrompt = String(flow.inputPrompt || "")
    currentSupplementary = String(flow.supplementaryMessage || "")
    responseRequired = !!flow.isResponseRequired
    responseVisible = !!flow.responseVisible
    failed = !!flow.failed

    if (responseRequired) submitted = false
  }

  function queueDrive(device, label) {
    if (device === driveDevice || driveQueue.some(function(d) { return d.device === device })) return
    driveQueue = driveQueue.concat([{ device: device, label: label }])
    nextDrive()
  }

  function nextDrive() {
    if (driveDevice !== "" || (polkitAgent.isActive && !dismissed) || driveQueue.length === 0) return
    var next = driveQueue[0]
    driveQueue = driveQueue.slice(1)
    beginDrive(next.device, next.label)
  }

  function beginDrive(device, label) {
    resetSnapshot()
    driveDevice = device
    driveLabel = label
    currentLabel = I18n.t("polkit.unlockDrive").replace("%1", label)
    responseRequired = true
    Qt.callLater(refocus)
  }

  function driveChecked(device, exitCode, error) {
    if (exitCode === 0) driveQueue = driveQueue.filter(function(d) { return d.device !== device })
    // An answer for a drive no longer asked for (cancelled, or set aside for polkit).
    if (device !== driveDevice) return
    if (exitCode !== 0 && /Incorrect passphrase|No passphrase/.test(error)) {
      triggerFailureFeedback()
      return
    }
    if (exitCode !== 0) console.warn("omarchy drive unlock failed: " + error.trim())
    driveDevice = ""
    resetSnapshot()
    nextDrive()
  }

  function beginFlow() {
    // Polkit's own request takes the card; a drive being asked for waits first in line.
    if (driveDevice !== "") {
      driveQueue = [{ device: driveDevice, label: driveLabel }].concat(driveQueue)
      driveDevice = ""
    }
    // A new request starts fresh even if the previous flow is still tearing down.
    dismissed = false
    submitted = false
    hideCancel()
    passwordInput.text = ""
    refreshLidState()
    syncFromFlow()
    // Each request takes the label it was expected with, or none, so one
    // arriving while the last dialog closes doesn't keep the last label. It is
    // taken here and not in syncFromFlow, which runs first: Quickshell sets the
    // flow, and with it isActive, before it says the request started.
    currentLabel = PolkitModel.expectedLabel(currentMessage, expected, Date.now())
    if (currentLabel !== "") expected = null
    findRequester()
    Qt.callLater(refocus)
  }

  // Only a pkexec prompt names the command line its process can be found by.
  // A lookup that hangs gives the padlock back after a second.
  function findRequester() {
    clearRequester()
    requesterPending = PolkitModel.promptProgram(currentMessage) !== ""
    if (!requesterPending) return
    requesterTimeout.restart()
    lookUpRequester()
  }

  // One lookup runs at a time: a prompt that starts while the last one's
  // still runs gets its own when that ends.
  function lookUpRequester() {
    if (requesterProc.running) return
    requesterProc.forSerial = requestSerial
    requesterProc.command = ["python3", Quickshell.env("OMARCHY_PATH") + "/shell/plugins/polkit/requester.py", PolkitModel.promptProgram(currentMessage)]
    requesterProc.running = true
  }

  function dismissPolkit() {
    dismissed = true
    // A queued drive may already have taken the card if cancelRequest() ran first.
    if (driveDevice === "") {
      resetSnapshot()
      nextDrive()
    }
  }

  function refocus() {
    if (!dialogVisible) return
    // In fingerprint mode there is no field to type into — park focus on the
    // key catcher so Escape still cancels; otherwise focus the password field.
    if (fingerprintMode) keyCatcher.forceActiveFocus()
    else passwordInput.forceActiveFocus()
  }

  function submitResponse() {
    if (driveDevice !== "") {
      if (submitted) return
      submitted = true
      errorFlash = false
      driveUnlock.secret = passwordInput.text
      driveUnlock.device = driveDevice
      driveUnlock.command = ["udisksctl", "unlock", "--no-user-interaction", "--block-device", driveDevice, "--key-file", "/dev/stdin"]
      driveUnlock.stdinEnabled = true
      driveUnlock.running = true
      passwordInput.text = ""
      keyCatcher.forceActiveFocus()
      return
    }
    var flow = polkitAgent.flow
    if (!flow || !flow.isResponseRequired) return
    submitted = true
    errorFlash = false
    flow.submit(passwordInput.text)
    passwordInput.text = ""
    keyCatcher.forceActiveFocus()
  }

  function cancelRequest() {
    var flow = polkitAgent.flow
    var hadDrive = driveDevice !== ""
    driveDevice = ""
    if (!hadDrive && polkitAgent.isActive) dismissed = true
    resetSnapshot()
    if (!hadDrive && flow) flow.cancelAuthenticationRequest()
    nextDrive()
  }

  function triggerFailureFeedback() {
    submitted = false
    errorFlash = true
    passwordInput.text = ""
    errorTimer.restart()
    shakeAnimation.restart()
    Qt.callLater(refocus)
  }

  Timer {
    id: errorTimer
    interval: 1200
    repeat: false
    onTriggered: root.errorFlash = false
  }

  SequentialAnimation {
    id: shakeAnimation
    NumberAnimation { target: root; property: "shakeOffset"; to: -8; duration: Style.duration(35); easing.type: Easing.OutQuad }
    NumberAnimation { target: root; property: "shakeOffset"; to: 8; duration: Style.duration(50); easing.type: Easing.InOutQuad }
    NumberAnimation { target: root; property: "shakeOffset"; to: 0; duration: Style.duration(55); easing.type: Easing.OutQuad }
  }
  FileView {
    path: "/etc/pam.d/polkit-1"
    watchChanges: true
    printErrors: false
    onLoaded: root.loadPamConfig(text())
    onLoadFailed: root.fingerprintConfigured = false
    onFileChanged: reload()
  }

  Process {
    id: requesterProc
    property int forSerial: 0
    stdout: StdioCollector { id: requesterOut; waitForEnd: true }
    onExited: {
      if (forSerial === root.requestSerial) {
        requesterTimeout.stop()
        if (root.dialogVisible) root.currentAgent = PolkitModel.parseRequester(requesterOut.text)
        root.requesterPending = false
      } else if (root.requesterPending) {
        Qt.callLater(root.lookUpRequester)
      }
    }
  }

  Timer {
    id: requesterTimeout
    interval: 1000
    repeat: false
    onTriggered: {
      root.requestSerial++
      root.requesterPending = false
    }
  }

  Process {
    id: laptopClosedProc
    command: ["bash", "-c", "omarchy-hw-laptop-closed && echo closed || echo open"]
    stdout: StdioCollector { id: laptopClosedOut; waitForEnd: true }
    onExited: root.laptopClosed = String(laptopClosedOut.text || "").trim() === "closed"
  }

  // The password goes over stdin, never argv, and closing stdin ends it.
  Process {
    id: driveUnlock
    property string secret: ""
    property string device: ""
    stderr: StdioCollector { id: driveUnlockError; waitForEnd: true }
    onStarted: {
      write(secret)
      secret = ""
      stdinEnabled = false
    }
    onExited: function(exitCode) { root.driveChecked(device, exitCode, String(driveUnlockError.text || "")) }
  }

  PolkitAgent {
    id: polkitAgent
    path: "/org/omarchy/PolkitAgent"

    onAuthenticationRequestStarted: root.beginFlow()
    onIsActiveChanged: {
      if (isActive) root.syncFromFlow()
      else {
        root.dismissed = false
        if (root.driveDevice === "") {
          root.resetSnapshot()
          root.nextDrive()
        }
      }
    }
    onIsRegisteredChanged: {
      if (isRegistered) console.log("omarchy polkit agent registered")
      else console.warn("omarchy polkit agent is not registered; another agent may be running")
    }
  }

  Connections {
    target: polkitAgent.flow

    function onIsResponseRequiredChanged() {
      root.syncFromFlow()
      if (!polkitAgent.flow || !polkitAgent.flow.isResponseRequired) passwordInput.text = ""
      Qt.callLater(root.refocus)
    }

    function onInputPromptChanged() { root.syncFromFlow() }
    function onResponseVisibleChanged() { root.syncFromFlow() }
    function onSupplementaryMessageChanged() { root.syncFromFlow() }
    function onFailedChanged() { root.syncFromFlow() }

    function onAuthenticationFailed() {
      root.syncFromFlow()
      root.triggerFailureFeedback()
    }

    function onAuthenticationSucceeded() {
      root.dismissPolkit()
    }

    function onAuthenticationRequestCancelled() {
      root.dismissPolkit()
    }
  }

  // ===================================================== Vista User Account Control
  // Vista: everything above this line is omarchy.polkit 4.6.0 unchanged (flow
  // handling, PAM/fingerprint logic, drive unlock, cancel/submit). Only the
  // window is Vista's UAC credential prompt (consent.exe, measured on
  // ms-uac-credential-rtm.jpg): the secure desktop (the screen dimmed), the
  // teal "Windows needs your permission to continue" banner, the program row,
  // one account tile per polkit identity with the password box in the chosen
  // one, Details, OK/Cancel and the UAC footer. Security is the stock dialog's:
  // a full-screen Overlay surface with exclusive keyboard focus, the request's
  // exact message, the action id, the identity being authenticated, any PAM
  // info/error text, and a masked password field unless PAM asks otherwise.
  // An encrypted drive (omarchy-drive-unlock) gets one tile for the drive.
  readonly property var flowIdentities: polkitAgent.flow && polkitAgent.flow.identities ? polkitAgent.flow.identities : []
  readonly property string actionId: polkitAgent.flow ? String(polkitAgent.flow.actionId || "") : ""
  readonly property bool supplementaryIsError: polkitAgent.flow ? !!polkitAgent.flow.supplementaryIsError : false
  property bool detailsOpen: false
  readonly property string graphics: "file://" + Quickshell.env("HOME") + "/.config/omarchy/vista/assets/graphics/"

  function identityLabel(identity) {
    if (!identity) return ""
    var name = String(identity.displayName || identity.string || "")
    return identity.isGroup ? name + " (group)" : name
  }

  function selectIdentity(identity) {
    var flow = polkitAgent.flow
    if (!flow || !identity || flow.selectedIdentity === identity) return
    passwordInput.text = ""
    flow.selectedIdentity = identity
    Qt.callLater(root.refocus)
  }

  // The UAC sound, once per prompt (vista-sound gates it to Vista themes).
  // dialogVisible already excludes a dismissed flow, so it rises once per card.
  Process { id: uacSound; command: [Quickshell.env("HOME") + "/.config/omarchy/vista/bin/vista-sound", "uac"] }
  onDialogVisibleChanged: {
    detailsOpen = false
    if (dialogVisible) uacSound.running = true
  }

  PanelWindow {
    id: panel
    // Right-to-left languages read this window mirrored.
    Binding { target: panel.contentItem; property: "LayoutMirroring.enabled"; value: Commons.I18n.rightToLeft }
    Binding { target: panel.contentItem; property: "LayoutMirroring.childrenInherit"; value: true }

    visible: root.dialogVisible
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "omarchy-polkit"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    function s(n) { return Style.space(n) }

    // The secure desktop: Vista switched to a dimmed still of the desktop.
    Rectangle {
      anchors.fill: parent
      color: "#99000000"
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.refocus()
    }

    VistaWindow {
      id: card
      width: panel.s(439)
      height: card.captionHeight + body.implicitHeight + card.frameWidth
      anchors.centerIn: parent
      anchors.horizontalCenterOffset: root.shakeOffset
      title: "User Account Control"
      buttons: ["close"]
      face: "#FFFFFF"
      onCloseClicked: root.cancelRequest()

      MouseArea { anchors.fill: parent; onClicked: root.refocus() }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            root.cancelRequest()
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.responseRequired) root.submitResponse()
            event.accepted = true
          }
        }
      }

      component Label9: Text {
        textFormat: Text.PlainText
        color: "#000000"
        font.family: "Segoe UI"
        font.pixelSize: panel.s(12)
      }

      Column {
        id: body
        width: card.client.width
        spacing: 0

        // Banner: 40 px, the Windows-publisher teal, shield + headline.
        Rectangle {
          width: parent.width
          height: panel.s(40)
          gradient: Gradient {
            GradientStop { position: 0.0; color: "#1B5674" }
            GradientStop { position: 0.1; color: "#05618A" }
            GradientStop { position: 1.0; color: "#0B5C84" }
          }
          Image {
            x: panel.s(10)
            anchors.verticalCenter: parent.verticalCenter
            width: panel.s(32); height: panel.s(32)
            source: root.graphics + "imageres/32/78.png"
            smooth: true
          }
          Text {
            x: panel.s(50)
            anchors.verticalCenter: parent.verticalCenter
            text: "Windows needs your permission to continue"
            color: "white"
            font.family: "Segoe UI"
            font.pixelSize: panel.s(16)
          }
        }

        Item { width: 1; height: panel.s(12) }
        Label9 { x: panel.s(20); text: "If you started this action, continue." }
        Item { width: 1; height: panel.s(8) }

        // The program row: what is asking (stock's heading: the expected
        // label, the agent, or the message), the pkexec command line under it,
        // and the action id. The requesting agent's mark replaces the icon.
        Row {
          x: panel.s(36)
          spacing: panel.s(30)
          Item {
            width: panel.s(32); height: panel.s(32)
            Image {
              id: agentMark
              anchors.fill: parent
              source: root.agentMarkSource
              sourceSize.width: width * 2
              sourceSize.height: height * 2
              fillMode: Image.PreserveAspectFit
              visible: status === Image.Ready
            }
            Image {
              anchors.fill: parent
              visible: !agentMark.visible
              source: root.graphics + "consent/32/107.png"
              smooth: true
            }
          }
          Column {
            width: body.width - panel.s(36 + 32 + 30 + 20)
            Label9 {
              width: parent.width
              text: root.authorizationLabel(root.currentMessage)
              wrapMode: Text.Wrap
            }
            Label9 {
              visible: text !== ""
              width: parent.width
              text: root.labelProgram
              color: "#575757"
              wrapMode: Text.WrapAnywhere
            }
            Label9 {
              visible: root.actionId !== ""
              width: parent.width
              text: root.actionId
              wrapMode: Text.WrapAnywhere
            }
          }
        }

        Item { width: 1; height: panel.s(10) }
        Label9 {
          x: panel.s(20)
          width: body.width - panel.s(40)
          wrapMode: Text.Wrap
          text: root.fingerprintMode ? "To continue, touch the fingerprint reader."
            : root.driveDevice !== "" ? "To continue, type the password for this drive, and then click OK."
            : /^\s*password\s*:?\s*$/i.test(root.currentPrompt || "Password")
              ? "To continue, type an administrator password, and then click OK."
              : "To continue, type your " + root.currentPrompt.replace(/\s*:?\s*$/, "").toLowerCase() + ", and then click OK."
        }
        Item { width: 1; height: panel.s(12) }
        Rectangle { x: panel.s(12); width: body.width - panel.s(24); height: 1; color: "#DFDFDF" }
        Item { width: 1; height: panel.s(16) }

        // One tile per identity (one for the drive in drive mode); the chosen
        // one is highlighted and holds the password box (one field: the stock
        // flow addresses it as passwordInput).
        Item {
          id: tiles
          width: body.width
          height: tileCol.height
          readonly property int chosenIndex: {
            var f = polkitAgent.flow, ids = root.flowIdentities
            for (var i = 0; f && i < ids.length; i++) if (ids[i] === f.selectedIdentity) return i
            return 0
          }

          Column {
            id: tileCol
            width: parent.width
            Repeater {
              model: root.driveDevice !== "" ? 1 : root.flowIdentities.length
              Item {
                id: tile
                required property int index
                readonly property var identity: root.flowIdentities[index]
                readonly property bool chosen: index === tiles.chosenIndex
                x: panel.s(26)
                width: body.width - panel.s(52)
                height: panel.s(70)

                Rectangle {
                  anchors.fill: parent
                  visible: tile.chosen || tileMouse.containsMouse
                  radius: panel.s(3)
                  border.color: "#BED1D7"
                  gradient: Gradient {
                    GradientStop { position: 0.0; color: "#EDFFFF" }
                    GradientStop { position: 1.0; color: "#DBF0F5" }
                  }
                }
                MouseArea {
                  id: tileMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  onClicked: root.selectIdentity(tile.identity)
                }
                // The account picture in its 60 px frame.
                Rectangle {
                  x: panel.s(5); y: panel.s(5)
                  width: panel.s(60); height: panel.s(60)
                  radius: panel.s(3)
                  color: "white"
                  border.color: "#7A8692"
                  Image {
                    anchors.fill: parent
                    anchors.margins: panel.s(4)
                    source: root.graphics + (root.driveDevice !== "" ? "imageres/32/32.png" : "account-pictures/usertile7.png")
                    fillMode: root.driveDevice !== "" ? Image.Pad : Image.PreserveAspectCrop
                    smooth: true
                  }
                }
                Text {
                  x: panel.s(81)
                  y: tile.chosen && passwordField.visible ? panel.s(10) : (tile.height - height) / 2
                  text: root.driveDevice !== "" ? root.driveLabel : root.identityLabel(tile.identity)
                  textFormat: Text.PlainText
                  color: "#000000"
                  font.family: "Segoe UI"
                  font.pixelSize: panel.s(16)
                }
              }
            }
          }

          VistaTextField {
            id: passwordField
            visible: !root.fingerprintMode && (root.flowIdentities.length > 0 || root.driveDevice !== "")
            x: panel.s(26 + 81)
            y: tiles.chosenIndex * panel.s(70) + panel.s(37)
            width: panel.s(193); height: panel.s(21)
            readOnly: root.submitted || root.errorFlash
            enabled: root.dialogVisible
            placeholder: root.submitted ? "Checking..." : (root.currentPrompt ? root.currentPrompt.replace(/\s*:?\s*$/, "") : "Password")
            echoMode: root.responseVisible ? TextInput.Normal : TextInput.Password
            // Escape cancels from the field itself, as stock's does; Return,
            // which the TextInput passes up after accepted(), submits (stock's
            // onAccepted: the keyCatcher is not this field's ancestor).
            Keys.onPressed: function(event) {
              if (event.key === Qt.Key_Escape) {
                root.cancelRequest()
                event.accepted = true
              } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.submitResponse()
                event.accepted = true
              }
            }
          }
        }

        // PAM's own info or error line, then Vista's logon-failure text.
        Item { width: 1; height: panel.s(8) }
        Label9 {
          visible: text !== ""
          x: panel.s(26)
          width: body.width - panel.s(52)
          wrapMode: Text.Wrap
          text: root.errorFlash ? (root.driveDevice !== "" ? "The password is incorrect." : "The user name or password is incorrect.") : root.currentSupplementary
          color: root.errorFlash || root.supplementaryIsError ? "#CC0000" : "#000000"
        }

        // Details: the action id and identity in full.
        Column {
          visible: root.detailsOpen
          x: panel.s(26)
          width: body.width - panel.s(52)
          topPadding: panel.s(8)
          spacing: panel.s(2)
          Label9 { width: parent.width; wrapMode: Text.WrapAnywhere; text: "Action:  " + (root.actionId || "(none)") }
          Label9 {
            width: parent.width; wrapMode: Text.Wrap
            text: root.driveDevice !== "" ? "Drive:  " + root.driveDevice
              : "Authenticating as:  " + root.identityLabel(polkitAgent.flow ? polkitAgent.flow.selectedIdentity : null)
          }
        }

        Item { width: 1; height: panel.s(20) }

        // Details expander and the buttons.
        Item {
          width: body.width
          height: panel.s(23)
          Row {
            x: panel.s(14)
            anchors.verticalCenter: parent.verticalCenter
            spacing: panel.s(6)
            Rectangle {
              width: panel.s(19); height: panel.s(19)
              radius: width / 2
              anchors.verticalCenter: parent.verticalCenter
              border.color: detMouse.containsMouse ? "#3C7FB1" : "#8E8F8F"
              gradient: Gradient {
                GradientStop { position: 0.0; color: "#FFFFFF" }
                GradientStop { position: 1.0; color: detMouse.containsMouse ? "#D9F0FC" : "#E6E6E6" }
              }
              Text {
                anchors.centerIn: parent
                text: root.detailsOpen ? "⌃" : "⌄"
                color: "#2B2B2B"
                font.pixelSize: panel.s(11)
                font.bold: true
              }
            }
            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: (root.detailsOpen ? "Hide d" : "D") + "etails"
              color: "#000000"
              font.family: "Segoe UI"
              font.pixelSize: panel.s(12)
            }
          }
          MouseArea {
            id: detMouse
            width: panel.s(100); height: parent.height
            hoverEnabled: true
            onClicked: { root.detailsOpen = !root.detailsOpen; root.refocus() }
          }
          Row {
            anchors.right: parent.right
            anchors.rightMargin: panel.s(14)
            spacing: panel.s(8)
            VistaButton {
              text: root.fingerprintMode ? "Continue" : "OK"
              isDefault: true
              enabled: root.responseRequired && !root.submitted && !root.errorFlash
              onClicked: root.submitResponse()
            }
            VistaButton {
              text: "Cancel"
              onClicked: root.cancelRequest()
            }
          }
        }

        Item { width: 1; height: panel.s(12) }

        // Footer band.
        Rectangle {
          width: body.width
          height: panel.s(40)
          color: "#F0F0F0"
          Rectangle { width: parent.width; height: 1; color: "#DFDFDF" }
          Label9 {
            x: panel.s(14)
            anchors.verticalCenter: parent.verticalCenter
            text: "User Account Control helps stop unauthorized changes to your computer."
          }
        }
      }
    }
  }

  // The stock flow code above addresses the field as passwordInput.
  readonly property var passwordInput: passwordField.input
}
