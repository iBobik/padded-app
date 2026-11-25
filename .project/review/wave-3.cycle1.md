# Review — wave 3, cycle 1

Wave verdict: pass
Cycle: 1
Depth: full
Tasks reviewed: 4

Inspection mode: immutable patches. T006, T013 and T014 landing parents match `9de5763`, `d697a38` and `937c0ef`. T005's parent `460350f` differs from `bab62bc` only in pipeline records; their Product trees are identical, so applying the landing's Product patch to either yields the `cb2d665` blobs. Product judgments below use landing objects directly, including the earlier T005 versions of files later changed by T013. Each sidecar task file matches its landing blob. Landing patches stay within declared files and the assigned task record; task contract bodies are unchanged. Evidence below uses the recorded isolated Verify, without replay.

## T005 — Deliver the ordinary product app and generation-owned shared frontend: pass

- ✅ T005/AC1 — At `cb2d665`, the ordinary Xcode app target compiles `App/main.swift` and `SharedViews.swift` with the local Core/Demo products. The task Log records standard-user Finder launch, the shared-view walkthrough, menu Quit and Finder relaunch at the canonical app path. The final parent observation pin starts `749fa6fc`; `Verification/ui.py` requires the same validated observation before and after the run. The last isolated Verify exited 0; earlier failed attempts are not passes.
- ✅ T005/AC2, T005/IF1, T005/IF2 — `Wire.swift:3–10` exports the session and synchronous input-lease interfaces. `Controller.swift` binds work to target revision, instance and generation and revokes on retirement. The required Core inventory in `ui.py:36ff` includes invalid targets with zero starts, equal labels, duplicate Connect, actual worker cancellation, stale events and lease rechecks across suspension.
- ✅ T005/AC3, T005/IF3 — The same app views drive the own-window checks: `ui.py:30–35` requires actual BGRA rendering, responder/editor focus, fullscreen and local exit, and rejects revoked renderer backing. The strict v2 request/event cases exercise a positive demo and negative peer-only, forged and stale authority; a missing real surface verifier refuses. This is local rendering and input authority evidence.
- ✅ T005/AC4, T005/IF4 — `CredentialScope.swift` checks the request before and after asynchronous entry, bounds both byte fields and lends them to a synchronous consumer only under current authority. The normal composition provides no real account entry. The passing verifier checked source and link scope, forbidden-path controls, pre-write capture denial and the generated sentinel scan across retained output, within the declared inventory.
- ✅ T005/AC5 — `ui.py:644ff` checks exact Core and view inventories, runs compiled Core/view controls, and enforces source/link, Finder record and diagnostic-budget gates. The recorded passing invocation covers 37 Core cases, 24 Core controls, 11 own-view cases and six view controls; a build alone cannot produce its pass.

Warnings (non-blocking): none for the isolated T005 landing.

## T006 — Implement and attack the actual bounded incremental RFB parser: pass

- ✅ T006/AC1, T006/IF1 — `d2e8926` adds the separate RestrictedRFB package, decoder/encoder, byte fixtures and owned-frame checks. The recorded baseline executed all 20 families, including positive transcripts and pixel checks. The package README explicitly places authenticated-stream authority with the consumer.
- ✅ T006/AC2 — The recorded inventory covers fragmented and truncated inputs, malformed/unsupported records, resource and time limits, reset and frame ownership. The encoding, bounds and pixel variants each executed all 20 families and failed their intended assertion.
- ✅ T006/AC3 — `Verification/offline.py:84–184` binds sources to the receipt, checks the named case inventory and verifies the separately compiled controls. Isolated Verify exited 0 and reported `rfb-offline-89uud798/receipt.json`. The patch is confined to the offline package and task record.

Warnings (non-blocking): none.

## T013 — Implement the C10 listener preflight and fail-closed Product attempt ordering offline: pass

- ✅ T013/AC1, T013/IF2 — At `d313dfe`, `AppleListenerPreflight.swift` checks request/policy, bounds and evaluates runner output, and admits one attempt before checking the binding again at login. The recorded isolated result identifies 29 diagnostic and 19 pre-observation refusals. The fixture-only positive supplies no real listener evidence.
- ✅ T013/AC2 — The shared `standardProductController()` now selects the refusing listener transport for existing-server mode and the separate demo transport/verifier for demo. `SharedViews.swift` presents typed errors; `c10_preflight.py` compiles ordinary composition without the fixture flag and runs the shared composition with injection for the positive ordering check.
- ✅ T013/AC3, T013/IF1 — The controller invalidates the retiring origin synchronously. `Checks.swift:221–369` checks first/reconnect order, duplicate attempts, retirement and late callbacks, unaffected successors, expiry and pre-login contradiction. The connector is inert; no credential or surface authority follows an admitted open.
- ✅ T013/AC4 — The recorded focused Verify exited 0 on shared refusal presentation, per-attempt order and retirement. The comparisons at `Checks.swift:240–242,296–300` reject bypass, reuse and late-open traces. Its successful output is expressly synthetic.

Warnings (non-blocking): T005's source-scope check rejects a literal `launchctl` in ProductCore; T013 introduces that literal in its diagnostic command descriptor. This is not a diagnostic execution. The old T005 pass does not certify the T013 tree. Preserve the source-scope negative controls when reconciling this at the already-planned T012 regression gate.

## T014 — Prepare and verify the standalone C12 greeting reader offline: pass

- ✅ T014/AC1 — At `2d50691`, import defines functions only. Manual entry requires exact arguments, an interactive terminal and acknowledgement before calling the reader. `Observations/C12/README.md` requires separate prior single-use consent and ends the lane after any outcome. All three new files are standalone.
- ✅ T014/AC2 — `greeting.py:8–39` uses one numeric endpoint, one original deadline and reads only the remaining byte count. The in-memory verifier checks the complete operation sequence, remaining sizes, split and complete declarations, all 12 mismatch positions and preserved leading zeros. It provides no write operation on its fake.
- ✅ T014/AC3 — The verifier checks partial EOF, connect/read errors, expired connect, fragments and completion crossing the deadline, and cancellation at the interlock, connect and read. It checks each supplied timeout against the original deadline, acquired-handle close, exact result and empty captured output.
- ✅ T014/AC4 — The verifier installs its audit guard before loading the reader, checks refused entry paths and runs both broken controls in memory: a reset timeout and an extra read after mismatch. The recorded isolated Verify exited 0 with `PASS: offline C12 ordering, limits, stops and negative controls`.

Warnings (non-blocking): none.

## Intent coverage

### SC5 — Product overview and connection editor je skutečná nativní aplikace běžící bez admin práv, VM nebo hostitelského helperu, se zdokumentovaným sestavením/spuštěním ze stabilní lokální cesty. Uživatel projde přehled, vytvoření/úpravu explicitního VNC cíle, jeho výběr, připojování, chybu a návrat z relace. Prázdný či neplatný cíl ukáže konkrétní chybu a nevyvolá spojení; stejné zobrazované názvy nezamění cíle; opakované kliknutí nevytváří nechtěné duplicitní relace. Stejné produktové obrazovky se připojí k reálnému adaptéru SC6, nikoli druhý testovací renderer nebo launcher externí aplikace. Demo režim a nedostupné systémové funkce jsou zjevné; výsledek má být použitelný pro UX feedback, ne sada technických testovacích tlačítek. V deklarovaném produktovém build/source/linked graphu a záznamu UI průchodu se ověří nulové volání administrátorského helperu, změn účtů/služeb/ACL, VM konstrukcí a nevyžádaných spojení; nejde o tvrzení o celém OS.: pass

- ✅ The T005 Finder observation and its source-bound isolated Verify cover the ordinary overview/editor, target validation without a start (E11), distinct equal-label selections (E12), a single pending connection on double Connect (E13), synthetic pattern, error/back, explicit demo and unavailable features (N5), Quit and empty relaunch. The ordinary entry and own-view checks use the same Product views and transport interface. PLAN assigns actual SC6 adapter composition to T012; neither the recorded walkthrough nor this wave establishes a live session.

## Summary for orchestrator

- blocked findings: none.
- repeat offenders: none.
- warnings worth a human eye: T005's source-scope checker and T013's new command descriptor need reconciliation at the later regression gate. This review supplies no live-contact authorization or SC6 evidence.
