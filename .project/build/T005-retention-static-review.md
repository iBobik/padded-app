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
