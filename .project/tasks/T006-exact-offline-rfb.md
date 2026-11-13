---
id: T006
title: Implement and attack the actual bounded incremental RFB parser
wave: 3
deps: []
status: done
agent: build_t006
base: 9de5763e1ff9861871f93d88f5ddacf99f226ee2
worktree: null
task_branch: null
files:
  - Product/Protocol/Package.swift
  - Product/Protocol/Sources/RestrictedRFB
  - Product/Protocol/Tests/RestrictedRFBTests
  - Product/Protocol/Fixtures
  - Product/Protocol/README.md
  - Product/Protocol/Verification/offline.py
---

# T006 — Implement and attack the actual bounded incremental RFB parser

## Context

M2-D07 chooses an original bounded Swift RFB 3.8/Raw offline direction, not an engine for an unknown live server. ProtocolProof is an invented PM wire model and cannot establish these parser claims. Build and test the exact code that route A would consume without target, VM, sockets, accounts or crypto invention. This independent risk-burn-down may execute in parallel with T005 because file scopes do not overlap.

## Approach

- RFC 6143 sources/provenance and obligations are recorded in evidence-stack S20 and domain D19. Implement original wire parsing/serialization, not a translated upstream engine with omitted notices. No TLS/network/security/account API or automatic dependency fetching; no M001/Laboratory edits or historical Verify. Tests use in-memory fragmented bytes and virtual monotonic time only.
- Freeze explicit limits in code and README: dimensions 1...4096 each, pixels <=4,194,304, owned framebuffer <=16,777,216 bytes, rectangles/update <=1024, desktop/reason strings <=4096 bytes, buffered undecoded bytes <=16,842,752, total bytes/update <=16,842,752, one outstanding update request, frame delivery queue <=2. Bounds are defensive implementation limits, not accepted quality/capacity thresholds. Checked arithmetic before allocation/copy; account for old/new frame and input-buffer overlap. Work per consume is bounded by accepted bytes/rectangles, stalled partial reads time out at 10 seconds of injected monotonic time, handshake total at 30 seconds. No infinite empty-read retry.
- Exact 3.8 only; no 3.3 downgrade. Fixed little-endian 32-bpp/depth24 true-color, maxima255 and shifts16/8/0, Raw rectangles only and fixed initial geometry; output BGRA8 with alpha255. Validate ServerInit and actual rectangles, byte order/length/stride/name before allocation; SetPixelFormat/SetEncodings announce only that profile; ClientInit shared=1, demand-driven updates. No clipboard/file/audio/chat/redirect/resize/cursor/compressed-codec extension, outbound cut text or handler registry. Refuse unsolicited encoding/message before body allocation/dispatch. Bell may be ignored as a zero-body message; cut text is refused on its header without copying/logging body. Fail closes parser state rather than attempting desynchronized continuation.
- Security is a profile allowlist, not peer authentication: offline supports explicit inner None (type1) only when caller already holds authenticated encrypted-stream authority, and otherwise refuses; weak DES/type30/anonymous/Plain/VeNCrypt and unknown schemes are unsupported here. This does NOT accept anonymous transport or permit any live target. Servers requiring credentials or mid-handshake TLS need a separately selected/reviewed route at T007, not a fake success in this parser. Security failure/result/reason branches must be bounded and tested as applicable; no password primitive implemented.
- Exact parser tests include valid handshakes/Raw updates and request/input bytes, fragmentation/coalescing at every boundary, every truncated prefix finalized as EOF, zero/extreme dimensions and arithmetic edges, geometry overflow/out-of-frame, invalid pixel fields, large/negative-as-unsigned lengths, huge rectangle count, unknown/unrequested codecs/extensions and cut-text, timeout/queue exhaustion, wrong phase/duplicate messages/extra trailing bytes and generation reset. Assert retained frames are immutable after future consume. No symbolic PM counters as proof.
- offline.py provisions fresh isolated scratch/caches with bounded installed-tool readiness, compiles actual package and requires each named test/case count with zero skips and exact code/input/executable/output hashes. Implement small deliberate compiled mutations accepting unsupported encoding, bypassing bounds and corrupting a valid pixel; each must execute the same suite and fail on its intended assertion, not compile error/timeout. No listener/TLS-peer harness, network, install or VM effects.

## Interface contract

- Product/Protocol/Package.swift exports RestrictedRFB. Public `RestrictedRFBDecoder.init()`, `mutating func consume(_ bytes: Data, nowNanoseconds: UInt64) throws -> [RFBEvent]`, `mutating func finish() throws`, and `mutating func reset()` operate only on owned bytes/injected monotonic time; reset destroys prior connection state. `public enum RFBEvent { case send(Data); case ready(width: Int, height: Int); case frame(width: Int, height: Int, stride: Int, bgra: Data) }`. `public enum RestrictedRFBEncoder` has static throwing `key(keysym: UInt32, down: Bool) -> Data`, `pointer(x: UInt16, y: UInt16, buttons: UInt8) -> Data`, `update(width: UInt16, height: UInt16, incremental: Bool) -> Data`. Events/bytes are bounded owned values. This module provides no peer/credential/generation authority; a consumer may feed it only after current approved authenticated encrypted-stream verification and must bind all events/writes to its own connection. Its exact limits and accepted profile are defined by T006 Approach; unsupported paths throw sanitized typed errors before dispatch.

## Intent coverage

- None

## Acceptance criteria

1. Actual original RFB3.8/Raw incremental parser/encoder and packed BGRA conversion implement the declared restricted profile and exact limits, including shared ClientInit and demand-driven updates. Positive transcripts prove meaningful interoperability-shaped bytes and actual pixel values; README explicitly states no live engine/profile/crypto/domain acceptance.
2. Every declared malformed/fragment/truncated-prefix/overflow/work/queue/timeout/unsupported-phase/encoding/clipboard/extension case executes against this actual parser and refuses before unsafe allocation/dispatch; no fallback or reject-all success. Reset/owned-frame tests prove no parser state or borrowed memory leaks into the next connection.
3. offline.py runs all exact named cases with retained source/tool/build/input/output identity and purposeful compiled mutation controls failing the intended assertions. Removing parser/encoder implementation, skipping a family or replacing RFB with PM/model output causes nonzero. Zero network/listener/account/credential/VM effects in declared module/command/build/output inventory, not a whole-OS claim.

## Verify

```bash
python3 -B Product/Protocol/Verification/offline.py
```

Heavy: no

## Log

- 2026-11-13 — created by planner; independent actual in-memory parser work, no live server or engine acceptance and no commands executed.
- 2026-11-13 — build_t006 implementation: original dependency-free RestrictedRFB Swift package, bounded field-staging incremental exact-3.8/inner-None/Raw parser, owned BGRA8 frames and input/update encoder. Unsupported bodies are refused before copying; typed errors close state. Fixed limits, monotonic deadlines, checked geometry/update budgets, reset/immutable-frame behavior and consumer-authenticated-stream precondition documented. Consumer demand is the next consume call after frame delivery; no prefetch, one outstanding request, at most one frame/event call (stricter than queue ceiling 2). Only declared Product/Protocol paths created; authority/transport/credentials/account/engine selection remain outside and unaccepted. No questions.
- 2026-11-13 — coder Verify: `python3 -B Product/Protocol/Verification/offline.py` exited 0 against frozen final sources using installed Apple Swift 6.4.2 / arm64-apple-macosx27.0.0. Baseline: 20 exact XCTest families, zero failures/skips, 69 positive fragmentation/bytewise cases, 112 truncated prefixes, 17 malformed-encoding split boundaries. Three separately compiled mutations each ran the same 20 families with zero skips and exited 1 on the intended ENCODING_ASSERTION / BOUNDS_ASSERTION / PIXEL_ASSERTION. Fresh retained scratch receipt `/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/rfb-offline-sw7wyrrx/receipt.json`, SHA256 `1366ef412f61d910b03516633a89cd3af8887f7c32f1b50c9dcbe275200fd552`; receipt includes exact source/input/tool/compiler/build/executable/output hashes and linked inventories. Post-run source hashes match receipt. Declared command/module/output scope only; no live interoperability, crypto, peer/domain authority, whole-OS absence or acceptance claim. Parent owns isolated authoritative Verify and landing.
- 2026-11-13 — orchestrator Verify (isolate gsd-path-task/T006): pass, exit 0; output tail:
  ```
  baseline: executed 20 cases; pass
  encoding: executed 20 cases; intended assertion failed
  bounds: executed 20 cases; intended assertion failed
  pixel: executed 20 cases; intended assertion failed
  receipt: /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/rfb-offline-89uud798/receipt.json
  ```
