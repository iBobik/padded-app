# T005 C7 recovery-entry blocker — 2026-11-17

Status: RESOLVED — 2026-11-18. New tested preservation/runtime-checkpoint commands were deployed under owner continuation authority; the original draft was relocated without changing its base or file inventory. Subsequent `isolation.py recover` returns `verdict: ok`. Earlier blocked observations below are historical. No T005 acceptance or product Verify pass is implied.

## Completed approval

- Owner selected “Schválit a zahájit (recommended)”.
- Normal `pipeline_state.py approve --kind plan --expected-head 9ac430999d0944fb7340ccfb5a3faca7a98cff5e` returned approved checkpoint `c9f9330439dba27dee2149522283be40e5c33632`. C02 program amendment, corrected intent/research and complete replacement plan are persisted.
- Approval returned `review_again` for waves 1 and 2 because INTENT changed; no reviews restored. New reviews must consume original isolated task evidence/diffs without replaying Verify.
- Build entry bookkeeping commit: `8183b16bdd0432bbd04521176982c2aac033599f`.

## Runtime result

`isolation.py recover --repo /Users/padded/padded-app` returned overall `verdict: block`, with T005:

```text
retained task body does not extend the current task
```

T001–T004/T006 are proven recovered. T005's old dirty worktree/branch is still present; its source contract predates the approved v2 replacement. `build_state.py ready` independently lists T005/T007 and unreviewed waves 1/2, but does not override the recovery block.

Forensics diagnosis returned status ok with informational dirty-bookkeeping and retained-worktree findings. This proves state ownership, not permission to resume the incompatible draft.

## Checked recovery boundary

Selected runtime: `/Users/padded/.gsd-path/runtimes/e05c5aad5982108a3f3615d16754ab136883c6c461f7fb1eb3c1d869b9d5df31`.

- `isolation.py:3648–3662` requires retained immutable frontmatter to match current task and retained body to extend current body. The approved contract changed; old task evidence is not the new contract.
- `activate_task`, lines 2511–2535, requires worktree HEAD at its recorded base and refuses serial activation while the task's registered parallel worktree exists.
- `retire`, lines 5725–5738, requires proven landed/failed-task retirement ownership and permits dirty removal only through retry retirement. This valid dormant draft is neither a landed task nor a rejected implementation to relabel.
- No selected runtime command was found that directly migrates a valid retained task to a changed approved contract/current dispatch base while preserving its original worktree/base unchanged. No runtime change, hand-written base/ref/metadata repair, contract copying into the old isolate, forced retirement or blind source transfer was attempted.

## Preservation and next boundary

The original dormant branch `gsd-path-task/T005`, worktree and base `9de5763e1ff9861871f93d88f5ddacf99f226ee2` remain intact. External 18-member archive SHA256 `264b9860cfa41222e5d65544a98a633a89a3145599c05dd6219e5b5ffdb9ce4a` and exact paths are recorded in [preservation receipt](../plan/same-host-amendment.md#preparation-recovery-ruling-and-preservation-receipt).

Approved PLAN Recovery and source ownership explicitly requires stopping if the runtime cannot legally rebind this draft. That stop is now reached. A supported preservation/migration recovery must resolve it before dispatch. Do not request the plan or C02 approval again; neither repeating the router nor permitting live effects repairs this bookkeeping conflict. No additional recovery exception has been approved. Original work and existing canonical bundle are not deleted or overwritten.

## Resolution receipt — 2026-11-18

Owner continuation verbatim: “Pokračuj ve všem co bude potřeba pro funkční UI s VNC klientem na  lokální doménové účty”.

- Necessary administrative recovery was explained before execution: retain the complete original data/base, rename/move the dormant checkout rather than delete it, and leave credentials/service/account/live/VM gates unchanged. This supersedes original-location preservation for this one relocation, not source/history preservation.
- Isolated GSD Path v1.7.1 source repair: `/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/gsd-path-t005-migration`, branch `fix/preserve-task-draft`, base `e0ec74b5ea30b6c8e6d4106db377dbf23e05c3d9`.
- Final new focused tests: 18 pass; six original targeted CLI/checkpoint/pin-security tests pass. Original broad isolation suite: 193 pass / 1 fail; the single blocked-serial-recovery failure reproduces identically against the unmodified original v1.7.1 module. No blanket green-suite claim. Full evidence: source checkout `MIGRATION-RESULTS.md`.
- Runtime pin installed via normal explicit installer upgrade: `933d9745e755571e3a69c6127341269b4aa1e995f21d5110d425c72f50e4eaae`. Exact administrative checkpoint `b09d47bb0ef2b08392823dc535dd4856b55f9962`, [pin receipt](runtime-upgrade-933d9745e755571e3a69c6127341269b4aa1e995f21d5110d425c72f50e4eaae.json). Only isolation.py differs from the previous runtime; task landing/ordinary checkpoint restrictions are not relaxed.
- Actual `preserve-draft` preview bound clean HEAD `b09d47bb0ef2b08392823dc535dd4856b55f9962` and current approved task digest to snapshot `f162dde2208bd6d3fb820a5fa709eaa80ff4813a119c54bca16143db84af530a`. Entire original working tree, including ignored files/empty directories/modes, was inventoried. The independent original tar SHA256 and all 18 archived members were also rechecked against the actual draft before moving.
- Apply returned `status: preserved`, `acceptance: false`, `sourceTransfer: false`. Exact journal: `/Users/padded/padded-app/.git/gsd-path/preserved-drafts/T005-b09d47bb0ef2b08392823dc535dd4856b55f9962.json`.
- Preserved branch: `gsd-path-preserved/T005-f162dde2208bd6d3`.
- Preserved root: `/Users/padded/.gsd-path/projects/524389d5962fb1bb24f9803bfb06dd6c8a15019b6a8caa8e0bd712e393eef24d/23973938a37de3ffcb9ed594011016bea4d14c663e2f0a6c1c36e0f19926b87b/task/T005-preserved-f162dde2208bd6d3`.
- Preserved HEAD/base remains `9de5763e1ff9861871f93d88f5ddacf99f226ee2`; complete before/after inventory equality passed. No original source, task metadata, product output or archive contents were edited. The Git-owned `.git` registration pointer necessarily follows relocation.
- New selected-runtime recover returned `ok`: five landed tasks proven recovered; current T005 is pending with no retained active task isolate. Its historical started draft remains the read-only preserved reference, not magically unstarted or accepted.
- Continue normal build reviews, then create the fresh approved task isolate through existing helpers. Coder may compare/reuse only provenance-checked owned Product source from the preserved root; it must implement the approved v2 delta and obtain new authoritative acceptance. No task/source/evidence was copied into primary by this preservation command.
