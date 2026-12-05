# Changelog

All notable changes to this widget. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

Changes that come from someone else (a merged pull request, or an issue or report that led to
the change) are credited at the end of their line as `(#N, thanks @handle)`.

## [Unreleased]

Needs obsbot4linux 1.5.0 (the release, not a release candidate) for the start settings and the
camera name (with an older daemon the card and the name field stay hidden).

### Added

- A "Start settings" card (Picture tab, closed by default): the picture the camera applies each
  time it is powered on (`power_on.settings.*`): tracking profile, focus and focus region,
  exposure, metering and backlight compensation, white balance and colour temperature, contrast,
  saturation, sharpness and hue. Each shows "Not set" while the camera stores none and offers it
  where the description allows a null write (`writable_null`); values the daemon refuses (manual
  focus and exposure, automatic white balance, which it only reads) show but cannot be picked. A
  setting that needs another one (`requires`) sets that one first in the same request while it is
  not set, and is greyed out with the reason while it holds another value. Its switch in the
  settings is `cardStart` (#205).
- The camera name (`usb.name`) in the Camera card: the current name, a field with "Rename" and a
  "Factory name" button. Names obsbot4linux refuses cannot be sent (the field says why). A rename
  restarts the camera, so it is confirmed in place first; the preview stops, and the header and
  the card show the camera as restarting until it is back (#205).
- "Upper Body" is the name of the new start mode `upper_body` of obsbot4linux 1.5.0 (#205).

### Changed

- The start white balance can only be cleared: obsbot4linux 1.5.0 reads it but takes only "Not
  set" (null) as a write, and the temperature is read-only. The row says "read-only, can only be
  cleared", offers only "Not set" and never sends Fixed or a temperature; the temperature slider
  is greyed out as read-only (#205).
- A set that names a leaf with `warning: restart` together with another leaf is no longer sent
  (obsbot4linux 1.5.0 refuses it); the widget reports it instead (#205).
- The test fixtures and the e2e daemon are synced to obsbot4linux 1.5.0 (#205).

## [1.3.0] - 2026-12-04

Works with obsbot4linux 1.3.0 (no new daemon feature needed). Verified live: a click near the
right edge and near the top or bottom edge of the popout preview put the point in the centre.

### Added

- A click on the running preview centres the picture on that point with one `gimbal.move`
  (the camera's own centre-on-point command does not work on firmware 6.2.8.1, obsbot4linux#83).
  The angle follows the measured field of view (64.2° x 40.1° at zoom 1, scaled with the zoom;
  checked on the camera, also with invert on) and flips with mirror; the preview's hover hint
  says so (#197). Clicks work only while the pose is live (not on the desktop preview, which does
  not subscribe it) and the field of view is Wide; Medium and Narrow crop the picture and need a
  live measurement first.

## [1.2.0] - 2026-12-04

Pairs with obsbot4linux 1.3.0: the firmware-update state of a leased camera needs it (verified live:
the bar pill showed "Updating" with the update icon during a real firmware flash).

### Added

- A camera that obsbot4linux 1.3.0 holds for a firmware update (`leased_by`) shows the update
  instead of "Offline" / "unplugged": "Updating" in the bar pill and the desktop title, "Firmware
  update in progress (<client>)" where a line fits, and its own icon. Its controls stay blocked
  as before (#198).

### Changed

- The test fixtures are synced to obsbot4linux 1.3.0 (white balance temperature no longer
  `live: auto`; speed and time leaves on the gimbal), and CI builds the daemon for the end-to-end
  test from v1.3.0.

## [1.1.0] - 2026-12-03

Pairs with obsbot4linux 1.1.0: the "–" for unread values and the focus controls need it
(hellwand/obsbot4linux#366, #377, #99).

### Added

- Picture card: Focus (AF mode) and Focus position, shown only when the camera's description says
  the focus has an effect (a camera whose position has no effect gets no mode chips either, so
  nobody picks Manual and ends up without a position). From the obsbot4linux that measured manual
  focus on the Tiny 2 Lite (Refs hellwand/obsbot4linux#99) the position moves the lens; it stays
  greyed out, with the reason, until the focus is Manual. The focus point (click to focus) is not
  offered.

### Fixed

- A leaf that obsbot4linux lists in `unread` shows no value ("–") instead of the last one the
  state keeps: exposure time and gain while the exposure is automatic (hellwand/obsbot4linux#366),
  and the Framing card's pan and tilt readout while the camera sleeps (hellwand/obsbot4linux#377).
  While the pose is not read the gimbal arrows stay disabled, as they were before the first read.
  This includes leaves whose last read failed (protocol-2.md section 7): they show "–" now, not
  the kept value.

## [1.0.1] - 2026-11-26

Pairs with obsbot4linux 1.0.1: the target frame fix (#190) needs it.

### Fixed

- Chip rows (such as the tracking mode) highlight the value the camera reports after every change:
  in the desktop widget and in the popout they kept the previous value highlighted (#189).
- The preview's target frame goes when obsbot4linux lists the box in `unread`, which it does in
  Static from obsbot4linux 1.0.1 on (hellwand/obsbot4linux#375; the target is not read then);
  before, the frame stayed where the target was last seen (#190).

## [1.0.0] - 2026-11-26

Needs obsbot4linux 1.0 (protocol 2). Update the widget together with the tool, enable the daemon's
socket once (`systemctl --user enable --now obsbot4linux.socket`) and restart the shell.

### Added

- Tests for the widget's JavaScript modules (`lib/*.mjs`), run in node and in the QML engine by
  `scripts/check-js.sh` and by CI; the QML check also compiles and lints the modules (#154).
- Protocol 2 of obsbot4linux 1.0 for the widget: its request lines, the parsing of the daemon's lines
  and the connection with its reconnect backoff, as tested modules (#156).
- The rules the 1.0 widget follows, as tested modules: which controls a device's description
  offers and with which values and bounds, what a control shows (its own value until the reply,
  then the camera's value or its pending one), the device list and the device shown, presets and
  views, and the gimbal arrows (#157).
- One link object ties the widget's modules together: every control sends exactly one request and
  nothing before or after it (#160).
- The widget connects to the obsbot4linux 1.0 daemon on its Unix socket (protocol 2) instead of
  running `obsbot4linux watch`; controls are bound to a path of the camera's description and show a
  pending value as "pending" (#162).
- CI tests the widget's link against the obsbot4linux daemon in fake mode (two fake cameras of
  different shape and one unsupported device), built from obsbot4linux's 1.0 branch (#163).
- A camera picker in the popout header when obsbot4linux lists more than one camera, with the marks "untested" and "unsupported"; for an unsupported camera the widget shows no controls and says how to report it (`obsbot4linux devices --report`). Without a running daemon the header shows the command that starts it (#168).

### Changed
- Test fixtures synced to obsbot4linux 1.0.0-rc.1 (camera session 1); the start mode offers only the
  values the camera's description names (#183).

- The bar pill, the Control Center tile and the popout read the camera from obsbot4linux 1.0's
  daemon. Values the widget sends show at once and stay until the daemon answers; there is no 3 s
  hold any more (#89). The pill says "Unsupported" for a camera obsbot4linux does not support, and
  "Pick camera" while a usable camera is listed and none is picked (#166).
- Tracking card: every control follows the camera's description, so a camera with other tracking
  modes shows its own; the hand area sliders send one end at a time; "Hand moves the gimbal" shows
  "not known" until it is set, as obsbot4linux cannot read it (#169).
- Framing card: the gimbal arrows send only the move; they no longer switch the tracking to Static
  first (use the tracking mode for that). The zoom slider and the zone area take their bounds from
  the camera's description (#170).
- Presets card: as many slots as the camera has; "Save current pose" sends no name, and a preset
  without a name shows "(unnamed)" here only. The list comes with the camera's state, so "Reading
  presets…" and its time-out are gone (#171).
- Picture card: Exposure (Auto / Manual) and Metering (Face / Global) are two rows; exposure time stays greyed out, with the reason, until the exposure is manual. Image card: "Reset to defaults" sends the camera's own defaults of its sliders in one request (#176).
- Device tab: auto-sleep is a switch plus its time; the status LED brightness is a slider with
  the camera's own range; "Blink status LED" shows "not known" until it is set (#177).
- Desktop widget: its own link to the obsbot4linux 1.0 daemon, a camera picker, as many preset
  buttons as the camera has; the preview frame says when the daemon is not running and how to start
  it, and when a camera is not supported (#180).
- Needs obsbot4linux 1.0 or newer: the startup check refuses older versions and accepts a 1.0
  release candidate. Enable the daemon's socket once with
  `systemctl --user enable --now obsbot4linux.socket`. The README describes the 1.0 setup (#183).

### Removed

- The `obsbot4linux watch` process and the 3 s hold of values (`CameraWatch.qml`,
  `OptimisticState.qml`) (#180).

### Fixed

- The test fixtures follow the tool's 1.0.0 descriptions: the gain now requires `exposure.mode`
  manual, so the widget blocks it with the reason like the exposure time; `led.blink` is ignored
  while the camera sleeps, so the widget blocks it then with the reason.
- The desktop widget shows the camera's presets again: the preset slots read the anchor line
  `bottom` instead of the bottom row, so they had no link. The QML check now fails on an id that
  has the name of a member (#185).
- Start-up check: a late answer of its version command, after the check is gone, no longer logs
  "Cannot call method 'join' of undefined" (#152).

## [0.29.2] - 2026-11-13

### Added

- A GitHub Actions workflow runs `scripts/check-qml.sh` and shellcheck on every pull request into
  `develop` (#132, #143).
- A tag `vX.Y.Z` now creates the GitHub release by workflow. It first checks that the tag equals
  the `plugin.json` version, that the commit is on `develop` or a `release/*` branch and was green as a pull request, and that
  `CHANGELOG.md` has a section for the version; the release notes are that section (#138). A dry run says when the
  tag or release already exists. CI checks that the `plugin.json` version has a CHANGELOG section
  (#140).

### Changed

- README: the contributing note says that CI runs the QML check and that a change lands on `develop`
  only after its `required` check is green (#136, #143).
- Work lands on `develop`; `main`, which `dms plugins update` installs, only moves to released
  versions: GitHub accepts a push to `main` only for a commit the release workflow marked
  `released`. Renovate opens its pull requests against `develop` (#143).
- `plugin.json` states the upper bound the startup check enforces since 0.28.0: obsbot4linux 0.7.3
  or newer, before 1.0. obsbot4linux 1.0 needs widget 1.0 (#145).

## [0.29.1] - 2026-11-12

### Fixed

- Popout: the Tracking, Picture and Device tabs are greyed out and can no longer be switched while
  no camera is connected, as the cards behind them are unusable then. They work as before while
  the camera sleeps and in arrange mode (#128, #130).

## [0.29.0] - 2026-11-12

### Changed

- Layout: the 2 px gaps and borders use the shell's Theme tokens (`spacingXXS`, `outlineWidthFocused`)
  instead of fixed numbers, with the same size at the default Theme. The popout widths are now
  named properties; they and the desktop picture bounds have no matching Theme token (#123).
- README: a line near the top points to the obsbot4linux project page,
  https://hellwand.github.io/obsbot4linux/, for the tool's install commands (#126).

### Fixed

- Desktop widget: on a narrow or short screen (narrower than about 900 logical px, for example
  1280 px at scale 1.5) the picture now shrinks, 16:9 and down to 320 px wide, so that the card
  fits. The shell refused the fixed 640 px size without a message and the side column was cut off.
  The size is asked for again when the screen changes (#114).
- Desktop widget: its options sheet no longer shows the bar and popout toggles, which wrote into
  the desktop instance's own config and had no effect. It shows one line pointing to
  Settings → Plugins instead (#115).
- Watcher: "Control tool not found" goes away as soon as obsbot4linux sends its first state after it is
  back. A Retry (or a popout opened) during the restart backoff no longer leaves the restart timer
  armed, so the next exit waits the backoff again (#116).
- Preview: when another app holds the camera, or Qt finds no video device for it, the picture now
  says "Camera is in use by another app" or "Camera not found" with a Stop preview button instead of
  staying black under "Preview is on". While the preview is off and another app reads the camera,
  the hint says so. The Stop preview button of "Preview unavailable" is hidden while the preview is
  off (#117).
- Desktop widget: on the lock screen it is inert. It starts no watcher, shows no picture and its
  controls are off, and a watcher that was switched off no longer comes back by itself. The widget
  used to be fully live there (#118).

## [0.28.0] - 2026-11-12

### Changed

- README: the install command clones into `~/.config/dms/plugins`; the removed "tracking mode when the
  camera wakes" setting and the "pill is hidden without a camera" sentence are gone (the pill stays,
  dimmed, by default); the popout width states its 720 px minimum; the Framing card's Start mode
  chips are listed. Dead code and a stale comment removed; the Audio card's comment corrected (#102).

### Fixed

- Desktop widget: preset and zone view names that start with `-` can be saved and renamed. They were
  read as an option, so nothing was stored (#103).
- Popout cards: a start mode the widget cannot set (such as hand) no longer shows "Not set"; no
  chip is selected. The stored start pose no longer reads "pan NaN°" while only the mode is known.
  The popout header's status line stays on one line and is elided instead of running under the
  buttons. The hand axis switches stay hidden when the camera's answer has no axis data (#104).
- The startup check now needs obsbot4linux 0.7.3 or newer (0.7.1 and 0.7.2 end zone tracking in Static,
  so "Follow new targets" fails) and refuses obsbot4linux 1.0 and newer, which need widget 1.0 or
  newer. `plugin.json` requires DMS 2.0.0 or newer, the first version with the modules this widget
  imports. This corrects the minimums stated in 0.19.1 (obsbot4linux 0.7.1) and 0.15.0 (DMS 1.5.0) (#105).
- Presets card and desktop bottom row: without a camera they no longer say "Reading presets…", and
  with obsbot4linux 0.13 an unanswered list shows "Could not read the presets". "Save current
  pose" is enabled only while the camera is live (#106).
- The zone and hand "Return here" buttons and "Save current pose as view" are off while the camera
  sleeps, because the command fails with the pose the camera reports then (#107).

## [0.27.1] - 2026-11-12

### Added

- `scripts/check-qml.sh` compiles and lints every QML file with the Qt 6 tools, so errors such as a
  property-change handler defined twice show up before a release (#96).

### Changed

- The repository moved to github.com/hellwand/obsbot4linux-dux; the README and the releases link
  in the startup check point at the new addresses. Existing installs keep working through
  GitHub's redirect; a reinstall picks up the new address (#94).

### Fixed

- Desktop widget: the Retry buttons (picture hint and bottom row) work again. Since 0.24.0 they
  threw an error and did nothing, so the watcher only restarted after its backoff of up to 30 s
  (#97).
- A preview started while the camera sleeps no longer switches itself off after 3 s (or when an
  asleep event arrives during that time). The stop rule "camera fell asleep while the preview ran"
  now counts only the camera's own awake report, not the optimistic value (#98).

## [0.27.0] - 2026-10-31

### Fixed

- Desktop widget: Sleep / Wake, the tracking mode and speed chips and zoom react at once instead of
  after the next state event (1-3 s with obsbot4linux 0.13.2). It now uses the same optimistic
  values as the popout, held until an event confirms them or 3 s have passed; the mechanism is
  shared (`OptimisticState.qml`) (#91).
- Preview hint while the camera sleeps: the button is "Start preview" instead of "Wake camera".
  Opening the stream wakes the camera, so one click is enough; the hint shows "Waking camera…"
  until the first frame (at most 8 s), and the controls switch on at once (#93).

## [0.26.0] - 2026-10-31

### Fixed

- Switches, choices and sliders no longer jump back to the old value for a moment after a change.
  The optimistic value stays until a state event shows it (or 3 s have passed, then the camera's
  value shows); before, any event dropped it, and obsbot4linux up to 0.13.1 sends one with the old
  zone, hand, image and zoom values right after each command (obsbot4linux#107) (#89).

## [0.25.0] - 2026-10-31

### Added

- Zone card: zone views (obsbot4linux 0.12, `zone_views`): the camera's named poses with Go, Rename
  and Delete (two-click confirmation) and "Save current pose as view"; a note that in a tracking
  mode Go only applies the zoom (#84).
- Tracking card, while Hand is the tracking mode: the hand tracking area (four sliders and "Default
  area"), switches for whether the hand moves pan and tilt, the return time in seconds and a gimbal
  switch, each with its own capability (obsbot4linux 0.12; `hand_area`, `hand_axes`,
  `hand_return_after`, `hand_gimbal`). The camera does not report the gimbal switch: it shows the
  last value set from the widget (#85).

### Changed

- Sleep card: "Zoom at power-on" is gone: the camera applies it neither at power-on nor on wake
  (obsbot4linux#102). "Tracking mode at power-on" stays; the stored wake-up zoom is listed in the
  Camera card (#87).

### Fixed

- Desktop widget: the zoom slider and value followed the camera only until the first drag or
  replug, then stayed stale; they follow every state event now, and show two decimals like the
  popout (#87).

## [0.24.0] - 2026-10-31

### Added

- Desktop widget: one fixed card like the popout's: a large picture area (640 × 360; dark with the
  "Preview is off" hint and Start button, live picture with Stop on hover), to its right the status
  with on-air dot, tracking mode and speed chips, below it zoom with − / +, the camera's saved
  presets (recall) and Sleep / Wake. Stopping the preview frees the camera (#83).

- Presets: with obsbot4linux 0.13 (`preset_state`) the popout's Presets card and the desktop widget take
  the preset list from the state events and no longer send `preset list`; older versions keep the
  request (#83).

### Removed

- The "Tracking mode on wake" setting and the code that applied a mode whenever the camera woke from
  sleep: the widget no longer overrides the camera. A stored `wakeTrackingMode` value stays unused in
  the settings file (#75).

### Changed

- Sleep card: "Wake-up zoom" and "Start mode on wake" are now "Zoom at power-on" and "Tracking mode at
  power-on", with a hint that the camera applies them at power-on only, not when it wakes from sleep
  (measured on a Tiny 2 Lite) (#75).

- Gestures card: Direction change is disabled (still showing the camera's value) while Dynamic zoom is
  off, since it only reverses Dynamic zoom's direction, and has a description saying so (#81).

## [0.23.0] - 2026-10-31

### Changed

- Framing card: the pose readout, a 5°/1° step switch (replacing the Fine steps row) and the Zoom
  slider now sit beside the d-pad; on a popout too narrow for both they go below it. The start
  pose is one compact row with "Use current" and "Go" and the stored pose (#33).

### Added

- Framing card: "Start mode" for the tracking mode stored in the camera's initial state (Not set,
  Static, Normal, Upper Body, Headless, Group), shown with `startup_ai` (obsbot4linux 0.11.1). It
  is only written when picked; the widget applies nothing itself (#80).
- Tracking card: hand tracking return position. While Hand is the tracking mode, "Return here",
  "Go to return position" and "Clear" set, use and delete the position the camera returns to after
  the hand left, with the stored position and the hand area shown. Needs `hand_return` (obsbot4linux
  0.6.0) (#34).
- Tracking card: Headroom speed chip (more room above the head), shown with `speed_headroom`
  (obsbot4linux 0.11.0). Before, the camera's value showed as an empty label (#78).

## [0.22.0] - 2026-10-31

### Added

- Presets card (Tracking tab, switch `cardPresets`): the camera's three preset slots with name and
  pose, Recall, Save current pose, Rename and Delete (with a confirmation). While zone tracking
  follows new targets the card says that a recall makes the next zone return end in Static.
  A failed or lost read shows "Could not read the presets" with a retry (#65).
- Framing card: "Use current pose as start pose" and "Go to start pose" for the pose the camera
  takes at power-on, with the stored start pose shown when obsbot4linux reports it (#66).
- Camera card: read-only info line with firmware, anti-flicker, frame rate, digital zoom and
  wake-up zoom; a value the installed obsbot4linux does not report is left out (#67).
- Audio card: microphone volume slider; Camera card: status LED blink switch (the camera cannot
  report it, so it shows the last value set from the widget). Each shows only with obsbot4linux
  0.10 or newer (#74).
- Sleep card: wake-up zoom and start mode on wake, set in the camera. With `wake_mode` the
  widget no longer applies the "Tracking mode on wake" setting itself; older obsbot4linux keeps
  the old behaviour. Whether the camera applies the start mode on wake, on power-on or both is
  not tested yet, so the old setting stays for now (#75).

## [0.21.0] - 2026-10-31

### Added

- "Show target box in preview" in the Tracking card: draws the box of the person the camera
  tracks over the preview, in the popout and in the desktop widget; green while the camera has
  the target, warning colour while it searches. Off by default. The box follows at most once a
  second (#63).

### Fixed

- The zone hint and the README no longer say that the camera may go Static after the target
  leaves the area: obsbot4linux 0.7.3 fixed that (it came from its pose polling,
  nofuturekid/obsbot4linux#67).

## [0.20.1] - 2026-10-31

### Fixed

- Quick presses of the arrow keys fell short (four presses from 0 ended at 14.9 instead of 20):
  each press added the step to the live pose, which since obsbot4linux 0.7.3 is the gimbal's real
  position on the way to the previous target. While an own move is under way (2 s after the last
  press) the arrows now build on the target that was sent (#61).

## [0.20.0] - 2026-10-31

### Changed

- With obsbot4linux 0.8.0 or newer the widget asks for the live gimbal pose only while the popout
  with the Framing card is open (`live-pose on` / `off` over the watch connection, again after the
  watch restarts), so the daemon stops polling the camera otherwise. The desktop widget never asks.
  Older obsbot4linux versions are unaffected. (#58)

### Fixed

- The Framing card's left and right arrows follow the picture: with mirror on they pan the other
  way, so left shows more of the picture's left edge. "Invert view and gimbal" needs no extra
  flip (measured: the reported pan equals the commanded one with invert on and off). (#59)

## [0.19.1] - 2026-10-28

### Fixed

- plugin.json now states the obsbot4linux version the widget actually requires, 0.7.1 (the startup
  check already refused older ones; plugin.json still said 0.5.0).

## [0.19.0] - 2026-10-28

### Changed

- **Breaking:** the repository is renamed from `dms-obsbot-control` to `obsbot4linux-dux`, next to
  obsbot4linux, and the plugin id from `obsbotControl` to `obsbot4linuxDux` (install folder,
  settings key, bar widget). The widget keeps its name, OBSBOT Control. To move an installed copy:
  remove the `obsbotControl` plugin, install `obsbot4linuxDux`, add the widget to the bar again
  (its settings start fresh). GitHub redirects the old repository URL.

## [0.18.1] - 2026-10-27

### Changed

- The pan/tilt buttons, the zone sliders and the zoom take their ranges from obsbot4linux's
  `limits` instead of their own (#53). Requires obsbot4linux 0.7.1.
- Tilt stops at -70 instead of -89: below -75 the Tiny 2 Lite goes to sleep, and woken there it
  sleeps again. The zone area reaches pan ±150 and tilt -70..90 instead of ±100 / ±30 (#53).

## [0.18.0] - 2026-10-27

### Added

- Errors from obsbot4linux show as a DMS toast, also with the popout closed and from the
  desktop widget. Before, they were only logged and the control snapped back (#42).
- Each instance logs once what it is and on which screen ("started as bar widget on screen
  DP-1", "desktop widget …", "Control Center tile or detail page"), and when its video node
  is found or lost (#37).
- `watch` logs its stderr and exit code (#45).

### Changed

- The pan/tilt buttons reach obsbot4linux 0.7.0's gimbal range, pan ±150 and tilt -89..90,
  instead of ±130 / ±90. A step down to -90 was rejected by 0.7.0 (and flipped the camera to
  +90 with 0.6.0) (#41).
- A failed request rolls back only its own change; other changes in flight stay (#42).
- `watch` restarts back off from 2 s to 30 s while it keeps failing (#45).
- The preview's camera exists only while the preview runs, so "Stop" frees the device for a
  call while the popout stays open. Without a matching device no preview is built instead
  of falling back to another camera, e.g. a laptop's (#44).
- The "Follow new targets" texts state what was measured: with the zone return position at
  0/0/1.0 the camera went Static after the target left the zone (#47).

### Fixed

- The "Direction change" gesture switch sent `direction`, which obsbot4linux does not accept,
  so it could never be changed (#40).
- With one bar per screen, every instance sent the wake tracking mode; now one does (#43).
- The throw-away instance DMS creates for the Control Center icon no longer starts a `watch`
  (#45).
- Zone sliders no longer jump back while dragged or right after sending, and a cancelled drag
  can no longer leave them ignoring the camera (#46).
- "On air: preview" no longer stays on when the camera goes to sleep with the popout open
  (#44).

## [0.17.1] - 2026-10-26

### Fixed

- With the bar widget (or the desktop preview) on several screens, the preview stayed at
  "Waiting for the camera" on all screens but one. All instances resolved the camera's
  video device with the same `Proc` id, and `Proc` keeps only the last callback per id.
  Each instance now gets its own.

## [0.17.0] - 2026-10-25

### Changed

- The popout keeps Preview and Framing in the left column, always visible, so the picture
  can be watched while changing settings. The right column is a tab bar: Tracking
  (Tracking, Zone), Picture (Picture, Image) and Device (Camera, Sleep, Audio, Gestures,
  Factory reset). The tab area is as high as the tallest tab, so the popout does not jump
  when switching. The last selected tab is remembered (`lastTab`). A tab without cards
  (switched off or unsupported) drops out of the tab bar.
- Arrange mode reorders cards within a tab and moves them to another tab by dropping them
  on its tab button. Preview and Framing are fixed. The order is saved per tab as
  `cardTabs`; "Reset layout" restores the default.
- The popout is 920 px wide instead of 760, the left column takes 55 % of it: a larger
  preview.
- Collapsible cards: one open per tab; switching tabs closes it. When the screen is too
  low, only the tab content scrolls; Preview and Framing stay in place (the preview gets
  flatter if needed).
- A saved `cardOrderLeft` / `cardOrderRight` order becomes the tab order: every card goes
  to its default tab, ordered by its place in its old column. Cards missing there join
  their default tab at the end. The old keys are ignored and removed by "Reset layout".

## [0.16.0] - 2026-10-25

### Added

- Zone card: "Go to return position" moves the camera to the zone return position, and
  a line shows that position (pan, tilt, zoom) as the camera reports it.

### Changed

- The Zone card shows the area the camera reports (obsbot4linux 0.5.0) instead of the
  last one the widget set; the plugin setting `zoneArea` is no longer used.
- Needs obsbot4linux 0.5.0 or newer.

### Fixed

- "Return here" moved the camera to its start pose instead of setting the zone return
  position (#29). With obsbot4linux 0.5.0 it stores the current pose.

## [0.15.0] - 2026-10-25

### Added

- Desktop widget with the camera preview (a second surface of the plugin, which is
  now a composite plugin and needs DMS 1.5.0 or newer). Same overlay as the popout:
  preview off shows the hint with Start preview / Wake camera / Retry, preview on
  shows the live picture and hovering offers "Stop preview". 16:9 picture fitted in
  a freely placed and resizable widget (minimum 240 × 135 px). It never starts by
  itself and stops when the camera sleeps or is unplugged, or when DMS unloads the
  widget (switched off, removed, desktop being edited); a small red dot marks a
  running preview. It runs its own `obsbot4linux watch`.
- One preview at a time: starting the preview on the desktop switches the popout's off
  and the other way round. The bar icon's on-air dot and the header's "On air:
  preview" count the desktop preview.

### Changed

- The preview frame (picture, hint, hover overlay) moved from `PreviewPane` into
  `PreviewFrame`, shared by the popout card and the desktop widget; the popout looks
  and behaves as before.

## [0.14.0] - 2026-10-25

### Added

- Zone card (left column, last; only for cameras with zone tracking): a switch for
  "Zone tracking" (read back from the camera), the area as pan from/to (-100 to
  100°) and tilt from/to (-30 to 30°) sliders that send `zone area` once released,
  "Full area", and "Return here" (the current pose becomes the position zone
  tracking returns to). A hint explains what happens when the target leaves the
  area: without "Follow new targets" tracking switches to Static and the camera
  returns to the return position; with it, the camera keeps tracking and takes the
  next person who enters the area (both measured on a Tiny 2 Lite). The camera
  cannot report the area, so the widget shows the last one it set (plugin setting
  `zoneArea`). Card switch `cardZone`.
- Tracking card: "Follow new targets" (it works with and without zone tracking:
  the camera keeps tracking and waits for a new target instead of switching to
  Static; the switch shows the value obsbot4linux remembers).
- Status line, tooltip and Control Center tile say "searching" while the camera
  tracks but has lost its target (obsbot4linux 0.4.0 reports it; with older
  versions the word just does not appear).

## [0.13.0] - 2026-10-25

### Added

- Arrange cards: an edit (pencil) button in the popout header switches to arrange mode
  (the button then shows a check mark). The cards fold up and get a drag handle
  in their title row; drag one within its column or into the other column, a
  line shows the insert position. Outside arrange mode nothing is draggable. Both
  columns stay visible while arranging, so an empty one can take a card. "Reset
  layout" restores the default order. The order is saved per column in the plugin
  settings (`cardOrderLeft`, `cardOrderRight`, lists of card ids); hidden and
  unsupported cards keep their slot, new cards join their default column.

### Changed

- "Hide the bar icon without a camera" no longer polls: the icon follows the
  state of the running `obsbot4linux watch` process (no `obsbot4linux detect`
  every 5 seconds any more), and comes back as soon as the camera is plugged in
  again.

### Fixed

- The "Binding loop detected for property height" warning in the journal when the
  popout opens (title row of the cards).

## [0.12.0] - 2026-10-25

### Added

- Settings page, "Popout cards": one switch per popout card (Preview, Framing,
  Camera, Sleep, Tracking, Picture, Image, Audio, Gestures, Factory reset), all
  on by default. Hidden cards leave the popout only; the bar icon actions and the
  Control Center tile are unaffected, and a card the connected camera does not
  support stays hidden whatever the switch says. The cards below a hidden one move
  up; when a whole column is empty the popout shrinks to the remaining column
  (380 px instead of 760 px). Changes apply at once.
- Settings page, "Status text in the bar" (off by default): "Static" or
  "Tracking" next to the bar icon while the camera is awake, "Asleep" while the
  lens is stowed, "Offline" (dimmed) without a camera. The text sits in a fixed
  slot as wide as the longest text, so the pill never changes width. Horizontal
  bars only; a vertical bar keeps the icon alone. Size and colour follow the bar's
  theme.

## [0.11.1] - 2026-10-25

### Fixed

- The on-air dot shows for every app again, also Chrome (through PipeWire) and
  the widget's own preview: it needs obsbot4linux 0.3.1, which detects
  streaming in the kernel driver instead of by process. Apps it cannot name
  show as "On air" without a name.

## [0.11.0] - 2026-10-25

### Added

- A red on-air dot on the bar icon whenever any application streams from the
  camera, the widget's own preview included (it replaces the white preview dot).
  The tooltip and popout header append "On air: <apps>" (qs shows as "preview",
  Chrome, Firefox and OBS by name), the Control Center tile "On air".
- Requires obsbot4linux 0.3.0 or newer, which reports `streaming` and
  `streaming_apps`; the startup check refuses older versions.

## [0.10.0] - 2026-10-25

### Changed

- The bar icon stays visible while no camera is plugged in, dimmed with usb_off
  (asleep keeps videocam_off, so the two are not confused); a click opens the
  popout with "Camera not connected". The settings page can hide it instead, as
  before ("Hide the bar icon without a camera").

## [0.9.0] - 2026-10-25

### Changed

- The widget no longer assumes a camera model. The name in the popout header,
  the bar tooltip and the Control Center tile, and the video device the
  preview opens, come from obsbot4linux; "OBSBOT camera" is shown until it
  reports a model.
- The bar icon is shown while `obsbot4linux detect` finds a supported camera,
  instead of looking for the Tiny 2 Lite's device file.
- The "Camera not connected" hint no longer names a model.
- Requires obsbot4linux 0.2.0 or newer. The startup check refuses older
  versions and points to the releases page.

## [0.8.0] - 2026-10-25

### Added

- Startup check: the plugin only activates when `obsbot4linux` is on PATH,
  otherwise DMS shows "obsbot4linux is required" with an install hint and the
  releases link. The camera itself is not required.
- Right click on the bar icon wakes or sleeps the camera, the same as the
  Awake switch. Left click still opens the popout.
- Hovering the bar icon shows a tooltip with the camera state, the line from
  the popout header: "Tiny 2 Lite · Awake · Static".
- Mouse wheel on the bar icon zooms by 0.1 per notch (1.0 to 4.0, while the
  camera is awake); middle click switches tracking between Static and the last
  other mode (Normal Tracking until one was used). Both can be switched off on
  the settings page.
- Control Center tile: the icon wakes or sleeps the camera, the subtitle shows
  the state. A 4 × 4 tile shows the tracking modes and speed, the detail page
  the whole Tracking card (also the tracked hand). Control Center runs its own
  instance of the widget, so it starts its own `obsbot4linux watch` while open.

### Changed

- The preview dot on the bar icon also shows in vertical bars.

## [0.7.1] - 2026-10-25

### Changed

- The popout header shows the plugin's name, OBSBOT Control, and puts the
  camera model in front of its state: "Tiny 2 Lite · Awake · Static".

## [0.7.0] - 2026-10-25

### Changed

- Camera access goes through `obsbot4linux` only: one `obsbot4linux watch`
  delivers every state change at once, also changes made from the CLI or by the
  camera itself. `tiny4linux-cli` and `v4l2-ctl` are no longer used.
- The cards are stacked in two independent columns, each as high as its
  content. Collapsible cards start closed, only one is open per column, and a
  closed card lists all its settings under the title.
- Selected chips are marked by colour only, so they keep their width.
- Settings can be changed while the camera sleeps; it applies them when it
  wakes. Only framing, zoom and field of view need it awake.
- The tracked hand (left / right) moved into the Tracking card, greyed out
  outside hand tracking.
- The zoom shows two decimals, so the field of view levels read 1.15× and 1.47×.
- The preview starts from the button in its frame; hovering the running video
  offers to stop it. The switch above the frame is gone.

### Added

- Camera, Sleep, Audio and Gestures cards for the Tiny 2 Lite settings: field
  of view, status LED, mirror, invert, auto-sleep, sleep background, noise
  reduction, pickup distance, automatic gain, microphone while asleep, gesture
  switches and zoom gesture ratio.
- Factory reset with an in-place two-click confirmation.
- Custom (manual) exposure with exposure time and gain.
- Live gimbal pose in the Framing card, also while AI tracking moves it; the
  arrows step from there. Fine steps of 1°.
- The popout scrolls once it outgrows the screen.

### Removed

- Desk and Whiteboard tracking (the Tiny 2 Lite has neither).
- The zone tracking switch, until the zone can be set up from the widget.

### Fixed

- HDR switch, exposure mode and gimbal centring now show and do what the camera
  does.

## [0.6.1] - 2026-10-23

### Changed

- Registry review: theme colours and tokens only, Qt Multimedia optional (the
  preview says so when it is missing), `qt6-multimedia` listed as a dependency.

## [0.6.0] - 2026-10-23

### Added

- First release: OBSBOT Tiny 2 Lite bar widget for DankMaterialShell with
  sleep / wake, AI tracking mode and speed, HDR, exposure, image adjustments,
  gimbal and zoom, and a live preview.
