# T005 — product UI feedback and recovery boundary

## Status

2026-11-15: blocked; no SC5 acceptance, Finder observation pin, authoritative Verify or landing.

## Owner feedback — verbatim

- "Aplikaco jsem spustil, ale není tam zatím nic z reálného UI."
- Clarification selected by the owner: "Jen technickou ukázku".

The report is user feedback, not independently observed GUI evidence. The exact application the owner launched has not been established.

## Checked evidence

- Canonical bundle: `/Users/padded/padded-app/build/Product/Padded.app`.
- Read-only comparison of its `.padded-build.json` against the retained T005 source and deployed files: 10 recorded source members matched, all 3 artifact members matched, and the artifact inventory was exact. No tracked files exist under this bundle path. This identifies the deployed build, not the user's launched process.
- Retained source: `/Users/padded/.gsd-path/projects/524389d5962fb1bb24f9803bfb06dd6c8a15019b6a8caa8e0bd712e393eef24d/23973938a37de3ffcb9ed594011016bea4d14c663e2f0a6c1c36e0f19926b87b/task/T005/Product/App/SharedViews.swift`.
- Source lines 66–87 place a connection table and always-visible technical form side by side. Lines 75–80 expose Profile ID, Profile SHA256, Trust reference, Closure reference and Approval reference as ordinary editor fields. Lines 138–139 interpolate internal state/operation descriptions into primary status. This supports investigating the owner's complaint as a product presentation problem, not merely requesting launch evidence.
- INTENT SC5 requires usable product UX, explicitly not technical test buttons. T005 AC1/AC3 and PLAN Product overview/editor walkthrough require actual product views. Existing-server transport being unavailable is deliberate until T007; it neither authorizes live contact nor excuses an unusable overview/editor.
- Prior preparation succeeded; receipt: `T005-launch-readiness-retry.json`. No need to repeat that build merely to restate success.

## Bounded repair direction under the unchanged contract

Repair the existing T005 overview/editor/session presentation for ordinary use: a clear connection overview and empty state, a focused create/edit flow, understandable status/errors, and deliberate demo entry. Keep low-level transport/trust/closure approval references out of the primary everyday flow (advanced details may remain explicit where needed). Never fabricate approved profile/trust, remove validation, enable unavailable transport, or weaken generation/input/privacy boundaries. Reuse the same controller, views and renderer; preserve interface seams and all T006/landed work. No new intent criterion, task inventory or live/native authorization is proposed.

The retained draft is not landed. Any continuation must use the supported task recovery/dispatch workflow and record this feedback in the coder brief; no parent product edits or invented passing observation.

## Checkpoint blocker requiring a narrow ruling

The canonical build is generated output created by the parent preparation. The repository ignores M001 outputs but has no rule for this Product bundle. The `.project/`-only checkpoint refused these four untracked files:

```text
build/Product/Padded.app/.padded-build.json
build/Product/Padded.app/Contents/Info.plist
build/Product/Padded.app/Contents/MacOS/Padded
build/Product/Padded.app/Contents/PkgInfo
```

Do not broaden the checkpoint allowlist, commit the binary, delete/move the launched app, or hide Product source.

Proposed narrow ruling: permit the single repository-local Git exclude rule `/build/Product/Padded.app/` for this verified generated bundle only. Preserve its bytes and canonical path; preserve existing exclude content; do not ignore `/build/` generally or any `Product/` source. After that ruling, checkpoint the existing preparation receipt, this feedback and STATE together, then resume the legal T005 repair workflow. A parent-observed normal launch/walkthrough remains required after the repaired build.

Alternatives: investigate a screenshot/exact launched path before any UI repair, or leave the build paused.

## Disposition

Owner selected verbatim: "Povolit opravu (recommended)". Applied only `/build/Product/Padded.app/` to the existing repository-local `.git/info/exclude`, preserving its prior content and the canonical bundle. Product repair and actual post-repair observation remain outstanding; no approval of SC5 or live/native effects.

## Repair available for feedback — 2026-11-16

The retained coder delivered a separate overview/empty state, selected connection summary, focused Add/Edit flow, advanced details disclosure, direct offline demo entry and readable session states. Parent inspected three synthetic shared-own-view images (empty, editor, compact selected state), checked the complete declared-path set including untracked Product files and append-only task body, and rebuilt the normal canonical app successfully. Exact current build-source/artifact hashes match the deployed marker. The previous generated app was hash-checked and preserved outside the checkout; [rebuild receipt](T005-ui-rebuild.json) maps its exact retained location without widening the approved ignore rule.

Focused coder evidence records ten shared-own-view cases and four runtime mutation controls, plus a separate normal-composition typecheck. These are not the authoritative task Verify or actual Finder observation. No SC5 pass, task landing or wave verdict is claimed.

For current UX feedback, quit the old Padded process through its application menu and open `/Users/padded/padded-app/build/Product/Padded.app` in Finder. The new empty screen reads **Your desktops, together.** and offers **Add connection** and **Try offline demo**. Technical references are under **Show advanced details** in the editor. Existing-server connectivity remains unavailable by the unchanged transport gate.

Independent actual standard-user launch/walkthrough/Quit/relaunch evidence remains missing; this host has no native desktop observation tool. The user seeing or reporting a better screen is valuable feedback, not permission to manufacture the trusted observation record. Retained task dispatch is deactivated; coder assignment released; resume only through the owning workflow when genuine evidence is available.
