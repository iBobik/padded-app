# T005 — static review of the retention refusal

**Verdict: blocked.** The candidate failed closed before deletion. The recorded
failure does not identify its exact cause, and the candidate has not established
safe cleanup or a passing full Verify.

## What the evidence establishes

- The [focused result](/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-retention-tests-7mb31ooj/retention-repair-result.json)
  records one intentionally failing XCTest fixture, then exit 1. The
  `compiler-retention/actual-fixture/cleanup.json` receipt says `refused` with
  `deleted: []`; `post-state.json` confirms both cache directories remained.
  There is no `pre.json` or `links.txt` in that fixture's proof directory.
- Retained `Product/Verification/ui.py` (SHA256
  `91c67ddc3fbff829c3545a46fe7a245765ac7e1a627cb43aa583e9145cb5adf2`):
  `clean()` calls `_idle()` at line 495, before manifests and link proof, and
  again at 508. The first call is the supported failure point. Lines 442–465
  collapse four possibilities into one message: nonempty stderr or stdout
  above 4,000,000 bytes, from either `ps` or `lsof`. The receipt stores only
  the resulting message (524–538). The evidence establishes neither an
  active process nor harmless noise; it cannot discriminate the four branches.
- Recount of the [historical authoritative inventory](/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-product-ui-185z7iqk/result.json):
  the exact two named cache subtrees across 24 `test-*` roots account for
  1,603,766,264 bytes (`SDKExplicitPrecompiledModules`) and 367,980,288 bytes
  (`SDKStatCaches.noindex`). Subtracting only those recorded bytes yields
  1,583,569,039 bytes, leaving 416,430,961 bytes below 2,000,000,000 **before**
  new receipts or run-to-run changes. This is a historical projection, not an
  observed cleanup, peak measure, or pass. It supports the narrow cache scope
  without justifying any broader deletion.

## Remaining design gaps

1. The output guard is applied after `subprocess.run` has captured the streams.
   It is a rejection threshold, not a capture bound. Whole-host command lines
   and open-file listings should not be retained to compensate for the lack
   of useful diagnostics. A typed receipt can identify the probe, outcome,
   exit category, and bounded byte counts without storing raw host data.
2. `ps` path matching and `lsof` are point-in-time observations. Even the
   second scan precedes manifest hashing and deletion (508–515); it does not
   prove that an owned compiler descendant cannot still access or reopen the
   root. A future design needs a positive lifecycle/ownership argument for
   the exact private output roots. Where that proof is unavailable, refuse;
   do not treat an ambiguous scan as idle or simply drop a probe.
3. Deletion is incremental, not atomic (513–515, 541–569). A mid-tree error
   could remove members before a whole cache is appended to `deleted`.
   The observed refusal was earlier and did not have that problem. The
   unexecuted deletion path still needs accurate partial-failure accounting
   and a test that distinguishes untouched, partial, and complete removal.
   The focused entry point runs the real fixture before defining its unit
   checks (725–740), so this first refusal prevented all remaining checks.

## Handoff

If separately authorized, start with privacy-preserving refusal evidence and
deterministic focused tests for ambiguous, active, bounded and partial
outcomes. Follow with a fresh fixture proving the scoped process-lifecycle
and deletion properties, then the normal authoritative Verify with current
binding. Preserve the 2 GB limit, all required cases, historical evidence,
and the unchanged Product. Do not reclassify any prior run.

Only retained code and artifacts were read for this assessment. No process
probe, test, build, Verify, implementation, cleanup, or GUI action ran.

## Owner ruling for one bounded follow-up

> Povoluji další omezený pokus o opravu diagnostického úklidu T005 podle statického rozboru, se zachováním limitu 2 GB, všech kontrol a historických důkazů.

This authorizes one clean repair and its focused checks and authoritative
Verify, only within the handoff above. No historical deletion, Product change,
test removal or weaker idle/ownership proof. Another failure stops this grant.
The rejected draft and exact path inventory are preserved in
[T005-retention-retry-preservation.json](T005-retention-retry-preservation.json).

## Bounded follow-up outcome

Blocked before implementation: the installed Xcode SDK `sys/event.h`,
lines 253–255 and 356–357, documents that `NOTE_FORK` does not deliver the
child PID in the event and that the automatic tracking flags are unsupported.
The parent corroborated both statements directly in the installed header.
Constant definitions alone are not a supported lifecycle guarantee.
No equivalent scoped mechanism was established. This rules out that API as
the evidence basis, not every possible macOS approach.

The parent matched all 27 recovered Product files against the preservation
manifest and collected the exact 3,672-byte append-only task Log
(`d36d1777df1e64f48ed781778c3cbcf1684489c22e211a73e0470b488963bc7d`).
The draft remains unchanged and unaccepted. No new test, Verify, deletion,
or runtime failure occurred. The isolate was deactivated and retained.

[Follow-up evidence](/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-t005-lifecycle-gap-qeuxj0n2/blocked-result.json).
Resume implementation only with a supported, scoped lifecycle design. A
separately scoped design to avoid generating redundant caches in the first
place could remove the deletion prerequisite, but must still demonstrate
independent mutant builds, full evidence retention, and the unchanged 2 GB
limit. Neither design has been proven or executed here.

## Owner ruling: prevent redundant cache generation

> Povoluji jeden omezený pokus zabránit vzniku nadbytečných cache v T005, bez mazání, se zachováním limitu 2 GB, samostatného sestavení každé mutace, všech kontrol a historických důkazů.

One bounded clean verifier-only attempt. Start from the preserved candidate
before the rejected deletion draft; no cache deletion, hidden accounting,
or cross-mutant reuse of Product/test outputs. Focused evidence must show
independent actual mutant compilation and intended normal test failure,
preserved proof, and reduced creation of cache bytes; only then run full
authoritative Verify. The rejected checkout's exact changes were preserved
in [the retry inventory and archive](T005-cache-prevention-preservation.json)
before ordinary task-isolate retirement; historical build/diagnostic artifacts
are not cleanup targets.
