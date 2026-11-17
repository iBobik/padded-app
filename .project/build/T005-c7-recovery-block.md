# T005 C7 recovery-entry blocker — 2026-11-17

Status: build/blocked; no task/reviewer dispatched and no product command executed.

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
