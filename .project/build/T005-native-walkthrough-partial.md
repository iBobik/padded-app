# T005 parent native walkthrough — partial

Status: incomplete; NOT finder-launch-v1 approval, AC1/SC5 pass or task acceptance.

Canonical app: `/Users/padded/padded-app/build/Product/Padded.app`.
Source base: `41cb504e86dafe1b12940c6e169da10623ffb4c5`.
Observed process: `io.padded.product`, PID 19944.
Prior launch/build/source binding: [canonical check](T005-canonical-launch-check.md).

## Actual independently observed actions

All times below are returned MCP timestamps on 2026-11-18, offset +01:00.
Only app-scoped text refs/state were inspected; no screenshots were requested.
All entered target values were deliberately nonpersonal offline fixture values.
No credentials, target discovery, network, real surface proof or physical remote
input delivery were attempted.

| Time | Action and checked result |
|---|---|
| 12:48:13 | Existing ordinary process shows Add editor with Save/Cancel. |
| 12:48:26–12:48:30 | Saved demo target; overview shows it and explicitly says not connected, selection/editing never autoconnect. |
| 12:48:37–12:48:53 | Reopened Edit, changed fixture label, cancelled. Original saved label remains. |
| 12:48:59–12:49:17 | Added second identically labelled demo; overview shows two rows with distinct short IDs. |
| 12:49:34–12:49:56 | Expanded advanced details, cleared host, pressed Save; specific nonempty-host validation appears and editor remains. |
| 12:50:06–12:50:12 | Restored fixture host, set port zero, pressed Save; explicit integer 1…65535 error appears. |
| 12:50:30–12:50:35 | Restored port, cleared profile, pressed Save; explicit profile/digest validation appears. |
| 12:50:44–12:51:02 | Cancelled invalid edits and double-clicked Open demo. One ordinary session window is returned with explicit offline/synthetic labels and local controls. This does NOT prove a pending-state cancellation race was independently caught. |
| 12:51:35–12:51:56 | Inspected session bounds, checked viewport layout against reviewed source, focused session and clicked its viewport. Actual status changes to engaged. |
| 12:52:05–12:52:10 | Sent nontext basic input and clicked Disengage. Status becomes disengaged with adapter acknowledgement explicitly labelled not physical proof. |
| 12:52:17–12:52:22 | Fullscreen control changes actual window bounds to 1470×956 at origin. |
| 12:52:36–12:52:42 | Exit fullscreen returns ordinary local window controls. |
| 12:52:48–12:52:53 | Reconnect returns same ordinary session title and synthetic-open status. |
| 12:53:05–12:53:22 | Disconnect and Connections return to overview without hanging. |
| 12:53:29–12:54:11 | Selected intentional error fixture through actual popup, saved and opened. Session displays explicit intentional connection failure and local controls. |
| 12:54:33–12:54:39 | Connections returns from error to overview. |
| 12:54:46–12:54:51 | Reopened editor and located connection-type popup for next unavailable-existing-server check. |

## Tool boundary

Next popup click did not execute. Macuse returned:

```text
Daily usage limit reached (100/100). Resets at 2026-11-19T00:00:00+00:00.
```

No license activation/purchase, limit bypass or alternative automation was used.
No default Verify ran and no live observation record/pin was authored.

## Uncovered parent observations

- Initial empty state is supported by earlier sparse ordinary refs/user report;
  complete independent empty-overview observation still needs renewed checking.
- Actual demo pixels were not visually inspected in this MCP walkthrough.
  App text indicating demo is not evidence of rendered pattern. Coder's separate
  real shared-view raster tests and user report remain separate evidence.
- Pending double-connect/cancel race was not independently caught before the
  short demo handshake completed. Double-open/single window and later ordinary
  disconnect were observed, not that exact transient state.
- Explicit existing-server selection/unavailable state inspection remains
  unfinished. Overview system-action limitations were independently visible.
- Application-menu Quit and subsequent canonical Finder relaunch/empty state
  remain unperformed by parent in this walkthrough.
- Exact full current inventories and nonadministrator process identity must be
  rechecked before any final trusted record, not inferred forever from old checks.

Next: after native control is available, finish these actual observations in
canonical ordinary composition, without new test hooks or launch workarounds.
Only complete genuine evidence may produce a finder-launch-v1 record/pin and
unlock authoritative isolated default Verify. T007 remains technically blocked;
none of this grants T012/T008 dispatch or real VNC acceptance.

## Continuation — 2026-11-18, 15:05–15:07 +01:00

- User requested continuation. MCP calls were no longer rejected with the daily-limit message; cause of changed availability is unknown.
- Padded PID 19944 remained running, but refs-only snapshots, including noninteractive/menu-bar variants, returned zero elements. Activating that already-running process did not change the result. Window-focus tool reported no windows after asking the app to reopen. This is not enough to diagnose a product defect because subsequent Finder inspection also returned no UI elements.
- Actual application-menu operation `["Padded", "Quit Padded"]` succeeded at `2026-11-18T15:06:23.756899+01:00`. Local process check then independently verified Padded absent. This closes the menu-quit event only, not Finder relaunch or full walkthrough.
- Finder snapshots returned zero elements before/after its Go to Folder shortcut; explicit search for sheet text fields found none.
- A narrowly role-guarded input attempt refused BEFORE writing: expected `AXTextField`, actual `AXApplication`. No path was typed, no unknown field overwritten and no successful navigation/relaunch was inferred from the dispatched shortcut.
- New blocker is missing inspectable UI through MCP across both applications. No blind typing/clicking, screenshot fallback, OS permission/trust change, forced quit, Terminal-launch substitute or live observation/pin/default Verify was used.
- Next: restore working Macuse UI inspection/Accessibility access, then inspect first and perform the remaining canonical Finder relaunch and uncovered observations. Existing product evidence/source freeze is preserved; no old event timestamp is fabricated or user report promoted.

## Inspection restored and canonical Finder relaunch observed

- On the user's next retry, Finder refs returned real controls at `2026-11-18T17:30:31.126042+01:00`, including its Go to Folder text field. This is consistent with the user's locked-session explanation; no independent lock-state probe established causality and no permissions were changed by the agent.
- Parent entered the exact canonical containing folder into that inspected text field with an `AXTextField` role precondition. Fresh refs then showed its sole Padded app. Finder selection/Open completed at `2026-11-18T17:30:57.827984+01:00`.
- At `2026-11-18T17:31:02.711957+01:00`, the fresh ordinary Padded PID 7691 displayed a Connections window with an empty table, `No connections yet`, Add connection and Try offline demo. No session or automatic connection appeared. This independently closes the canonical Finder relaunch/empty-overview observation after the earlier verified menu Quit.
- `ps -p 7691 -o uid=,comm=` independently confirmed UID 505 and exact `/Users/padded/padded-app/build/Product/Padded.app/Contents/MacOS/Padded`.
- Earlier missing-relaunch statements above are historical and superseded only for this observed event. The independent pattern inspection, precise pending-state cancel observation, unavailable-existing-server check and final current inventories still require completion. No blanket parent walkthrough approval, live finder-launch-v1 record/pin, default Verify, SC5 acceptance or VNC graduation is claimed.

## Continued ordinary controls — 2026-11-18, 22:29–22:31 +01:00

- Parent used inspected explicit Try offline demo control. At `22:29:46.079292+01:00`, a fresh ordinary snapshot independently showed Opening offline demo, its opening placeholder and disengaged input. The short pending phase is now directly observed, rather than inferred from a later connected session.
- A bounded immediate action/inspect sequence at `22:30:00.639182+01:00` double-clicked Reconnect, then independently captured Opening offline demo at `22:30:00.750994+01:00`. Parent then invoked the inspected Disconnect control and observed closed-session/no-input state at `22:30:01.279651+01:00`. This is observed pending→cancel action→closed behavior, not a claim of submillisecond event ordering or remote delivery.
- Parent returned to overview, inspected the connection-type menu and selected Existing VNC server — unavailable. After confirming the menu selection, the editor at `22:30:37.165066+01:00` explicitly said unavailable in this build/no server contacted/references confer no trust or surface authority. Host was cleared; no target or secret was supplied and no real connection was attempted. Parent cancelled that edit, retaining the offline fixture.
- A later double Open demo at `22:31:24.599874+01:00` returned one session window with synthetic-open status. Its follow-up was already connected, so the script correctly declined to claim another pending cancellation; that attempted observation adds no passing race evidence.
- No image was captured, no source changed, no live finder-launch-v1 record/pin/default Verify or acceptance was claimed.

## Proposed narrowly scoped parent visual evidence ruling

Review target: only the current canonical ordinary Padded **offline synthetic
demo Session window**, positively identified by process/path and current demo
state. ExistingServer remains refusing and must not be selected for capture.

The task currently permits image capture only through a composition-specific
test capability. Parent therefore requests an explicit exception solely for
independent ordinary-launch visual observation, not a product capture feature,
normal-app bypass, source change, success-criterion waiver or live VNC approval.

Proposed effect: one window-only synthetic-demo screenshot in approved parent
temporary evidence storage, never a whole-display screenshot. Verify the target
window/process immediately before capture; no other app, desktop/sidebar,
personal target label, real remote content or secure-entry descendant may be
included. If the available capture path cannot constrain the capture to that
exact window, stop before capture. No credential, screen-lock bypass, install,
permission reset or signing/trust change. Image inspection is evidence, not an
automatic pass; genuine observation and exact final inventories must still
precede any trusted record/default Verify.

Alternatives: retain current partial parent evidence without accepting SC5, or
request another legal observation method.

Owner ruling: `Povolit přesné okno (Recommended)`, in response to the exact
one-window synthetic-demo capture proposal above. This authorizes only that
parent evidence operation, not a product capture bypass, full-display capture,
another app, real VNC, credentials or acceptance. Parent will use a positively
identified window-only capture; unavailable exact scoping stops the operation.
No screenshot has been taken at the time this ruling is recorded.

## Completed visual observation and trusted record

- Parent helper diagnostics: `/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-parent-demo-window-tmd8xchp`. Exact-title enumeration was unavailable to that process; target PID window bounds were checked but `CGPreflightScreenCaptureAccess()` ultimately refused capture. No helper screenshot or permission request occurred.
- Parent instead used the already authorized Macuse app-scoped window capture after independently listing windows and confirming index0 `Padded — Session`, PID7691, bounds `[160,64,1000,732]`. One visual snapshot targeted `/AXApplication/AXWindow[1]`, no menu bar, at `2026-11-19T00:10:07.953248+01:00`.
- Returned screenshot metadata confirms captured frame `[160,64,1000,732]`, image1568×1148. Parent inspected the actual returned window-only image: readable Offline demo/synthetic disclaimer, generated colour pattern with black letterboxing, six local buttons and readable limitations. No desktop, other application, personal target, account secret or real remote content is present. The one-image authorization is consumed. The image is the tool's attached evidence; no unreturned local screenshot path or hash is invented.
- Tooling reference checked for capture behavior: https://macuse.app/docs/toolboxes/ui-automation . No protocol/backend research or dependency adoption occurred.
- Parent rechecked all27 owned UI source members against freeze candidate, all4 canonical application members and deployed marker/source binding, current UID505 and absence of administrator group80.
- Published exact finder-launch-v1 record at `/Users/padded/padded-app/.git/gsd-path/observations/T005/finder-launch.json`, observationID `734058ba-d772-4931-94b2-d220ce93c91e`, SHA256 `2f23ece47cf6c523a4946a175ff82b86bf8e2259326de754522eaeb4cdcb4a2f`, observedAt `2026-11-18T23:11:50Z`, actual parent session `ses_e23c55930ffekwTyov0aF703WL`.
- Record uses actual collected event/case timestamps normalized to UTC seconds; stable case-ID order does not invent chronological actions. Cases observed after relaunch fall in the second permitted observation interval. All prior limitations above are historical where expressly superseded by later actual evidence.
- Parent collected the exact 55089-byte append-only coder Log delta (SHA256 `a34fd92d3151f8a54dffb319ce6a57093541f6f72322d7c030aaf05f785bfb70`) without changing primary task metadata, then added the genuine parent observation/pin to primary and isolate. No coder authored the pin.
- Next: authoritative isolated default Verify and normal landing workflow. Observation alone is not a passing Verify, wave review, SC5 acceptance or VNC graduation.
