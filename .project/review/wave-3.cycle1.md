# Review — wave 3, cycle 1

Wave verdict: pass
Cycle: 1
Depth: full
Tasks reviewed: 5

Immutable-patch review. Product evidence comes from the landing objects and recorded isolated Verify logs only. T006, T013, T014 and T017 land directly on their supplied bases. T005's landing parent is 460350f; its Product tree is identical to bab62bc, so the landing patch produces identical Product blobs on the recorded base. All five patches stay within the declared product paths and assigned task metadata/logs.

## T005 — Deliver the ordinary product app and generation-owned shared frontend: pass

- ✅ T005/AC1, T005/AC3 — Final isolated ui.py exit 0 (`padded-product-ui-3kdoelvv`). At cb2d665 the default verifier requires the parent-pinned source and deployed artifact inventories, complete observed walkthrough, and ordered Finder launch, application-menu Quit and Finder relaunch. The task Log pins observation `86151f65-d182-4c45-8f74-7e1dd5791bb3`. OwnView exercises the rendered controls, focus, local fullscreen and exit.
- ✅ T005/AC2, T005/IF1, T005/IF2, T005/IF3 — Controller, Wire, InputLease and DemoTransport bind requests, events and input leases to the selected target revision and generation. The passing inventory includes invalid targets, duplicate Connect, cancellation, late callbacks, revoked surfaces and bounded frame/input handling.
- ✅ T005/AC4, T005/AC5, T005/IF4 — CredentialScope and shared view capture denial are covered by the default verifier's credential/privacy, source/link and rendered-view controls. ui.py requires the named inventories and intended mutant failures; earlier failed runs are not counted.

## T006 — Implement and attack the actual bounded incremental RFB parser: pass

- ✅ T006/AC1, T006/IF1 — At d2e8926 the RestrictedRFB package and actual decoder/encoder tests check wire bytes, frame pixels, incremental boundaries, immutable frames, shared initialization and demand. Recorded baseline: 20 cases passed.
- ✅ T006/AC2, T006/AC3 — The same inventory checks every truncated prefix, invalid geometry/arithmetic, phase, encoding, ancillary messages, queue exhaustion and clock limits. Isolated offline.py exit 0 records 20 cases each for encoding, bounds and pixel mutants with intended assertion failures and a retained receipt. No Apple profile inference.

## T013 — Implement the C10 listener preflight and fail-closed Product attempt ordering offline: pass

- ✅ T013/AC1, T013/AC4, T013/IF2 — At d313dfe the versioned evaluator and injected beforeOpen gate run through the shared Product composition. Recorded c10_preflight.py exit 0: 29 diagnostic and 19 pre-observation refusals; positive observation ordered before one inert, pinned open.
- ✅ T013/AC2, T013/AC3, T013/IF1 — Checks.swift traces synchronous origin invalidation before async cancellation, late results, edit/switch, reconnect with a fresh binding, and contradiction after open. SharedViews presents redacted refusals. Focused checks retain separate demo behavior and show no frame/input authority after preflight. This covers the changed composition; the Finder observation applies only to T005's build.

## T014 — Prepare and verify the standalone C12 greeting reader offline: pass

- ✅ T014/AC1, T014/AC2 — At 2d50691 greeting.py gates its sole numeric IPv4 connect behind manual mode, terminal and confirmation; the README requires separate consent. It uses only bounded receives and returns the declared version or stop category. verify_offline.py exercises the same adapter with whole, single-byte and uneven delivery and mismatches at every position.
- ✅ T014/AC3, T014/AC4 — The recorded isolated exit 0 covers EOF, connect/read error, cancellation, partial and late completion against one deadline. The trace oracle rejects resetting the timeout and reading again after mismatch; the audit guard precedes reader loading. No live observation used or repeated.

## T017 — Build a separate fixture-only C15 observation walkthrough: pass

- ✅ T017/AC1 — At `35ad0e3`, `C15Observation/run.py` compiles only `Observation.swift`. The normal window labels the passage synthetic, shows the independent reference and first-frame warning, and requires separate judgement and key authorization. Stop clears both tile data and image, disables controls and keeps the three verdicts and reason visible.
- ✅ T017/AC2 — `Walkthrough.start()` begins the A timeline before C10. It checks enrollment or the stored pin before M1, current M2 before modeled login, and a protected separate-B grant before presenting the frame. `verify.py` compares each refusal's exact trace, retained pin, write count, visible controls and key count; failed preflight never reaches open.
- ✅ T017/AC3 — Frame scenes vary independently of the reference. The isolated Log records mixed and wrong-content frames as failed, missing and unclear as indeterminate. Withholding stops before the key. The one plain modeled key has separate A/B field witnesses: both receiving fails, and echo without witnesses is indeterminate. Repeated button actions are checked after every stop.
- ✅ T017/AC4 — `LocalTimeline.atDisconnect()` checks instance identity and login across baseline, passage and disconnect. In the recorded results, replacement and logout fail continuity alone; a gap or missing endpoint leaves it indeterminate, while image and delivery remain confirmed. Wrong-recipient leaves continuity confirmed.
- ✅ T017/AC5 — The driver and normal entry use the same `present` function and button handlers. The recorded isolated Verify passed 44 fixture passages and checked 388 window states against independently specified gate traces, controls, verdicts, frame disposal and modeled key counts. All observations are synthetic; no live witness, authentication, delivery or SC6 credit.

## Intent coverage

### SC5 — Product overview and connection editor je skutečná nativní aplikace běžící bez admin práv, VM nebo hostitelského helperu, se zdokumentovaným sestavením/spuštěním ze stabilní lokální cesty. Uživatel projde přehled, vytvoření/úpravu explicitního VNC cíle, jeho výběr, připojování, chybu a návrat z relace. Prázdný či neplatný cíl ukáže konkrétní chybu a nevyvolá spojení; stejné zobrazované názvy nezamění cíle; opakované kliknutí nevytváří nechtěné duplicitní relace. Stejné produktové obrazovky se připojí k reálnému adaptéru SC6, nikoli druhý testovací renderer nebo launcher externí aplikace. Demo režim a nedostupné systémové funkce jsou zjevné; výsledek má být použitelný pro UX feedback, ne sada technických testovacích tlačítek. V deklarovaném produktovém build/source/linked graphu a záznamu UI průchodu se ověří nulové volání administrátorského helperu, změn účtů/služeb/ACL, VM konstrukcí a nevyžádaných spojení; nejde o tvrzení o celém OS.: pass
- ✅ T005's pinned canonical walkthrough and final isolated default Verify cover the ordinary launch, explicit target creation/edit/selection, validation with zero starts, pending/cancel, labeled demo session, error/return, Quit and relaunch. Shared views and the bound transport seam support later integration; N5 scope is the declared product graph and walkthrough. T013's focused existing-server refusal uses the same controls. No real-adapter or SC6 acceptance is claimed.

## Summary for orchestrator

- Blocked findings: none.
- Repeat offenders: none.
- Warnings: none. The T007 hold remains in force; C12 is spent.
