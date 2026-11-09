# Plan — Padded M001 synthetic-walkthrough-and-proof-contracts

Project verify: `bash scripts/verify-project.sh`

## Config

- max_review_cycles: 3
- wave_budget: none
- review_panel: off
- finding_skeptics: off

## Wave 1 — risk burn-down

Goal: Prove the installed Xcode/Swift SDK can compile and execute a permission-free, actually rendered AppKit/SwiftUI probe in a fresh verification sidecar; establish typed fixture, generation, geometry and input contracts; execute a bounded no-credential protocol proof package with exact-code receipts. A missing GUI session/toolchain, unsafe dependency, unavailable rendered evidence or ambiguous format is a blocker, not a simulated pass. T001 and T002 have disjoint files and no dependency edge.
Review depth: full

Risk inventory: Xcode onboarding/SDK/build readiness; WindowServer availability and own-view bitmap rendering without AX/TCC; duplicate-key preservation in XML and binary plists before Foundation dictionary conversion; stale/replayed generation authority and release races; overflow/bounds and unsolicited encodings; mistaken expansion of local model tests into upstream crypto/decoder acceptance; reproducibility without excluded local sources. Native capture/physical GUI attestation are deliberately not wave-1 acceptance claims.

## Wave 2 — walking skeleton

Goal: Deliver the single runnable native synthetic app slice, all three real human surfaces, actual rendered walkthrough evidence, diagnostics displaying newly executed proof receipts, and the bounded no-effects check. This is the final M001 wave; no lifecycle features or polish-only wave follows.
Review depth: full

## Surface contract

### Synthetic domain overview — T003

Criteria: SC1
Entry: Launch the built PaddedSynthetic.app; initial SwiftUI management window, Synthetic domain overview.
States: Empty shows “No synthetic domains” with Connect disabled; loading shows fixture-loading progress and no selectable stale records; error shows the precise fixture/import failure and no connect action; success shows synthetic banners, GUID-disambiguated rows and independent account/connection/operation values. Fake gates and all results are explicitly synthetic.
Walkthrough:
1. Open the actual native app with the committed demo fixtures; inspect synthetic labels and three state axes. Switch to the empty and malformed fixture scenarios and observe disabled connection/error states, then restore the valid scenario.
2. Select each of two equal-display-name rows by its distinct GUID. Click Connect through the real rendered button; observe fake endpoint/auth/GUI progress then only that GUID's synthetic session. Repeated Connect during/after the operation must not create another connection.

### Synthetic session viewport — T003

Criteria: SC2
Entry: Overview Connect opens the AppKit-owned Synthetic session viewport window for the selected GUID.
States: Empty/disconnected hides trusted content and offers reconnect; loading shows synthetic gate/profile progress, never an early framebuffer; error shows refused dimensions/profile or verification cause; success shows a synthetic framebuffer, saved profile, current generation and an explicit non-physical-evidence notice. Local controls are overlays, not remote-resolution changes.
Walkthrough:
1. Connect using a previously chosen in-memory saved profile; confirm the actual view's first presented frame already uses that profile. Toggle overlays and compare framebuffer dimensions/content bounds/transform and own-view bitmap evidence.
2. Exercise corner and negative-monitor-origin scenario controls and an out-of-content point; inspect mapped values and explicit refusal outside content. Select zero/invalid dimensions and observe refusal without presentation.
3. Change synthetic work using the app's demo control, disconnect and reconnect twice. Observe preserved work, fresh generations, all three gates repeated, and the same session/window identity without accumulating windows. Exercise the local fullscreen control and exit; label this observation virtual/synthetic, not physical display support.

### Synthetic safety diagnostics — T003

Criteria: SC3, SC5
Entry: Overview Diagnostics opens Synthetic safety diagnostics, including safety scenarios and isolated harness runs.
States: Empty says no executed receipts, never green; loading says a receipt/scenario is pending and disables trust; error distinguishes malformed/missing receipt from an actual recorded failed case and preserves both; success displays concrete refusal reasons, exact run/code/artifact/case provenance and open native/candidate blockers, not a blanket safety badge.
Walkthrough:
1. Run wrong endpoint, rejected auth, unknown GUI, replayed GUI, GUID replacement, stale/out-of-order generation scenarios. Observe exact blocked gates, hidden trusted frame, disabled input and no inappropriate fake token release.
2. Use synthetic held-input controls, then focus/capture/modeled-permission loss and disconnect/reconnect races. Observe local state cleared and releases delivered only to the original still-verified generation; otherwise show undelivered.
3. Open two newly executed isolated harness runs and their distinct IDs, exact code hashes/revisions, input/case and artifact references. Inspect truncated/oversized/unsolicited/auth/server-proof/downgrade/fallback outcomes, the local model/slice label, the pinned candidate audit and unexecuted upstream blockers. Invalid receipts and a deliberately failing local harness case must remain visibly unsuccessful, never be replaced by a static “pass” resource.

## Wave 3 — fix wave 1 cycle 1 review findings

Goal: Repair the blocking findings of the wave 1 cycle 1 review without changing source task contracts.
Review depth: full

| Task | Title | Deps | Files |
|------|-------|------|-------|
| T004 | Fix wave 1 cycle 1 review findings in T002 | T002 | ProtocolProof/Fixtures, ProtocolProof/Package.swift, ProtocolProof/Sources, ProtocolProof/Tests, ProtocolProof/receipt-schema.json, ProtocolProof/verify.sh, docs/candidate-audit.md, docs/native-proof-gates.md, docs/proof-provenance.json |

## Intent coverage

| Criterion | Task | Acceptance |
|-----------|------|------------|
| SC1 | T003 | AC1 |
| SC2 | T003 | AC2 |
| SC3 | T003 | AC3 |
| SC4 | T001 | AC2 |
| SC5 | T003 | AC4 |
| SC6 | T003 | AC5 |

All E1–E14 and N1–N6 are criterion dispositions, covered by the owning AC; there are no held-out or judgment rows. T001/T002 supply primitives and evidence; neither claims the final human surfaces on T003's behalf.

## Dependency notes

- T001 → T003: T003 consumes the `SyntheticRuntime` command/snapshot interface and `scripts/native-environment.sh` contract defined identically in both tasks. It also requires T001's landed native-rendering receipt as prerequisite evidence that this environment supports the permission-free method. Reviewer checks the recorded native probe output plus the consuming app imports. T003 reruns T001 Verify because project Verify depends on its delivered script, but does not edit T001 files.
- T002 → T003: T003 consumes `ProtocolProof/verify.sh` and the version-1 receipt schema defined identically in both tasks. Diagnostics loads newly produced receipt files, not upstream claims or handwritten passing fixtures. Reviewer traces run IDs and content hashes from recorded harness output to rendered diagnostics. No file overlap or additional implicit dependency.

## Execution and evidence boundaries

- Three tasks, two waves, ordinary full review only. All product paths in tasks are new planner-owned designs, not claims of existing implementation. No product command ran during planning. Parent owns discussion checks, structural gates, approval and state; this child writes only these plan/task files.
- Task Verify runs only in orchestrator-prepared fresh isolated verification worktrees with base plus owned patch. Provision all build directories, bundle resources and proof outputs there; no primary build cache, original source input or preexisting receipt is required. Use only installed Apple SDK/Swift and system shell/Python 3.9+; check availability before use, do not install, fetch candidate dependencies, accept licenses, change developer selection, use a signing credential or request permissions. Writable outputs stay in an explicitly created sidecar-local output root. No tracked generated build products.
- Native evidence method: run a compiled app/probe process using NSApplication on the main thread, real NSWindow, NSHostingView management and the actual AppKit framebuffer view. Operate real app-owned NSButton controls by hit-testing their rendered hierarchy and `performClick`, not AX/XCUITest, event injection or global key capture. SwiftUI embeds those app-owned controls where walkthrough automation needs actions; there is no second test-only surface/state implementation. Pump the normal run loop, observe completed drawing and window/fullscreen notifications, and capture only those views using AppKit own-view bitmap caching. Retain image files plus actual control/view/window geometry and assertion receipts. Check nonblank/nonuniform rendering and expected visible state; text/model assertions alone cannot pass. Human review walks the same windows and reads those artifacts. This proves rendered wiring and synthetic behavior, not human physical input delivery.
- T001 must execute the method before wave 2. If WindowServer, own-view capture, native fullscreen completion or safe automation is unavailable, exit nonzero with `NATIVE-EVIDENCE-BLOCKED`, exact failed step and available artifacts. No permission prompt, TCC edit, installation, skipped assertion, headless model substitution or pre-generated screenshot may turn this into success. If later T003 cannot obtain its rendered walkthrough evidence, SC1/SC2/SC3/SC5 are unverifiable and shipment blocks. This is an honest environment gate, not evidence already obtained or authorization for new research.
- Project verify is implemented by T003 and runs once at ship through the parent runtime. It checks the clean-source/toolchain boundary, provisions fresh scratch outputs, runs the two bounded foundation/protocol verifies and all app build/walkthrough/no-effects checks, failing on any missing evidence. Task verifies remain narrower and use distinct entry scripts. Each script retains code hashes, command versions, exact test selections, output paths and exit statuses. A review consumes recorded evidence rather than rerunning it.
- Original INIT_PLAN.md/padded.sh are not required by any Verify. Use committed research for extracted format/source facts; neither commit, execute nor copy the originals. Any genuinely required future original inspection must stop for an explicit orchestrator-supplied read-only input and verify the SHA-256 in INTENT Constraints before reading; absence is not a license to infer contents. No hidden full copy in docs/fixtures.
- D01/D03/D04/D05/D06 are exercised only synthetically. D02/D09 are bounded audit/provenance plus executed local minimal-code checks, never candidate acceptance. D07 is limited to imported journal/cleanup distinctions, not operation implementation. D08 receives proof specifications and stop conditions only. Future M002/M003/M004 gates remain intact; no native crypto, credential-bearing execution, VM, broker, live migration, physical certification, template or public-release work is planned.

## Planning correction authorization and metadata evidence

- 2026-11-08 — Owner extra-round authorization, verbatim: “Povolit opravu (recommended)”. Authorization is limited to interface formatting and dynamic output-path clarification; it is not build approval or a waiver of any scope, privacy or evidence gate. Interface shapes are individual identical bullets only in their producer/consumer task pairs. Generated protocol receipts remain untracked runtime outputs under the supplied output root and unique run identifier, with all existing path/hash validation requirements preserved.

Full metadata gate receipt, correction-round pass 1, command `python3 -B /Users/padded/.config/opencode/skills/gsd-path/scripts/workflow_run.py gate-plan --repo /Users/padded/padded-app`. This is metadata validation only, not product execution, plan approval or native evidence. The returned receipt is preserved below; no product build, test, toolchain readiness check or native walkthrough ran.

```json
{"status": "complete", "steps": [{"command": ["/Applications/Xcode.app/Contents/Developer/usr/bin/python3", "-B", "/Users/padded/.gsd-path/runtimes/e05c5aad5982108a3f3615d16754ab136883c6c461f7fb1eb3c1d869b9d5df31/discussion_records.py", "pending", "--repo", "/Users/padded/padded-app"], "exit_code": 0, "result": {"pending": []}, "script": "discussion_records.py", "stderr": "", "stdout": "{\"pending\": []}\n"}, {"command": ["/Applications/Xcode.app/Contents/Developer/usr/bin/python3", "-B", "/Users/padded/.gsd-path/runtimes/e05c5aad5982108a3f3615d16754ab136883c6c461f7fb1eb3c1d869b9d5df31/check_handoffs.py", "plan", "--repo", "/Users/padded/padded-app", "--project-dir", ".project"], "exit_code": 0, "result": {"criteria": ["SC1", "SC2", "SC3", "SC4", "SC5", "SC6"], "held_out": {}, "phase": "plan", "rows": 6, "surfaces": {"Synthetic domain overview": "T003", "Synthetic safety diagnostics": "T003", "Synthetic session viewport": "T003"}, "tasks": 3, "waves": [1, 2]}, "script": "check_handoffs.py", "stderr": "", "stdout": "{\"criteria\": [\"SC1\", \"SC2\", \"SC3\", \"SC4\", \"SC5\", \"SC6\"], \"held_out\": {}, \"phase\": \"plan\", \"rows\": 6, \"surfaces\": {\"Synthetic domain overview\": \"T003\", \"Synthetic safety diagnostics\": \"T003\", \"Synthetic session viewport\": \"T003\"}, \"tasks\": 3, \"waves\": [1, 2]}\n"}, {"command": ["/Applications/Xcode.app/Contents/Developer/usr/bin/python3", "-B", "/Users/padded/.gsd-path/runtimes/e05c5aad5982108a3f3615d16754ab136883c6c461f7fb1eb3c1d869b9d5df31/check_task_briefs.py", "--repo", "/Users/padded/padded-app", "--base", "e1cd33a7271513fe0709a0e79c49f3b99fbef054", "--tasks-dir", ".project/tasks", "--project-dir", ".project"], "exit_code": 0, "result": {"base": "e1cd33a7271513fe0709a0e79c49f3b99fbef054", "checked": 45, "elapsed_seconds": 0.021, "tasks": 3}, "script": "check_task_briefs.py", "stderr": "", "stdout": "{\"base\": \"e1cd33a7271513fe0709a0e79c49f3b99fbef054\", \"checked\": 45, \"elapsed_seconds\": 0.021, \"tasks\": 3}\n"}, {"command": ["/Applications/Xcode.app/Contents/Developer/usr/bin/python3", "-B", "/Users/padded/.gsd-path/runtimes/e05c5aad5982108a3f3615d16754ab136883c6c461f7fb1eb3c1d869b9d5df31/review_panel.py", "validate-plan", "--plan", "/Users/padded/padded-app/.project/plan/PLAN.md", "--intent", "/Users/padded/padded-app/.project/intent/INTENT.md", "--charter", "/Users/padded/padded-app/.project/CHARTER.md"], "exit_code": 0, "result": {"families": [], "mode": "off", "source": "plan"}, "script": "review_panel.py", "stderr": "", "stdout": "{\n  \"families\": [],\n  \"mode\": \"off\",\n  \"source\": \"plan\"\n}\n"}]}
```
