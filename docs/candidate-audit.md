# Bounded candidate comparison — inherited source review

**No candidate accepted. No upstream code executed. No new upstream closure audit.**
This document compares committed research inherited from initial context revision
`fdb9b760b36c63a385e55618d1cf735686259459`, unchanged at retry base
`863cb3dd00cabb933abd2b9dec6a0096131b6ec9`, principally
[stack S01–S09/S18/S20/S21](../.project/archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-stack.md).
Its claims inherit that report's 2026-11-08 static source review and confidence;
they are not fresh fetches, reproduced exploits or native runtime results.
[Provenance](proof-provenance.json) records source-document hashes separately
from implementation authorship. The excluded original `INIT_PLAN.md` and
`padded.sh` are not inputs to this task and were not read, copied or executed.

## Exact candidates, not selected dependencies

| Context candidate | Exact pin | Inherited evidence and unresolved boundary |
| --- | --- | --- |
| Chapoly1305/iShareScreen myMain | `91c0409f7a2dc12d1671e7018fa11cb5296a35f4` | S05–S09/S18/S21: protocol-knowledge lead, not a Swift SDK; unsafe proof/fallback/recorder paths and incomplete dependency closure |
| renegadelink/iShareScreen original main | `9ab40d3a3151524f954cff9d6239d891197c1705` | S05/S06/S20: distinguish from fork even though both say 0.1.0; skipped M2 is a blocker |
| Chapoly1305/libvncserver applevnchp-dev | `21307a4013bdcca569a9112b138d7d94ac3426a1` | S04: experimental C implementation; feature coverage and decoder patch status **unknown** |
| LibVNCServer/LibVNCClient 0.9.15 | `9b54b1ec32731bd23158ca014dc18014db4194c3` | S01–S03: ARD type 30/callback API does not prove independent GUI; documented client decoder vulnerabilities block acceptance |
| LibVNC PR 698 head | `b16271e95d53aae7a93c3d5bc9b86f6072ab3a56` | S04: open/unmerged at inherited inspection; issue 696/backport state is not completed HP support or security proof |

## Trace to pinned paths/symbols

Paths below are paths **in the named upstream revisions**, not vendored files.
Only their committed research descriptions were reviewed for this task.

* S01/S02: LibVNC `README.md`, `include/rfb/rfbclient.h`: ARD type 30,
  `GetCredential`, `MallocFrameBuffer`, `SetClientAuthSchemes`,
  `SendKeyEvent`, `SendPointerEvent` establish interfaces, not endpoint/GUI proof.
* S03: client Tight advisory
  [GHSA-v9pm-47h4-jcq8](https://github.com/LibVNC/libvncserver/security/advisories/GHSA-v9pm-47h4-jcq8)
  describes missing row-count bounds/heap overwrite; separate Tight Gradient
  [GHSA-jcc5-8wj4-7c58](https://github.com/LibVNC/libvncserver/security/advisories/GHSA-jcc5-8wj4-7c58)
  describes out-of-bounds writes. A gradient-width fix does not establish the
  row-count fix. Not advertising Tight does not establish rejection of unsolicited
  encodings. Later master/fork remediation remains unverified.
* S06: both iShareScreen pins, `src/isharescreen/proxy/protocol/auth.py`,
  `_read_srp_result`: reads/discards M2 and accepts result word. Fork
  `src/isharescreen/proxy/protocol/negotiation.py`, `_phase_auth`: retries
  non-SRP after SRP `AuthError`. No cryptographic correctness or exploit is claimed.
* S07: fork `src/isharescreen/proxy/protocol/negotiation.py`,
  `_build_ss_cmd2_body`, `_phase_session_select`, `connect_and_negotiate`:
  command 2 alternate-session login is distinct from command 0 console sharing;
  console default and callback-exception sharing fallback are forbidden.
  Nonempty acknowledgement is not account GUID/GUI/display/stream attestation.
* S08/S09: fork `docs/apple_vnc_rfc.md` §§3–8,13 and `negotiation.py`:
  authentication is distinct from HP/session class; fetched RSA key has no
  certificate chain. Local first-contact TOFU is not independent enrollment.
  RFC descriptor +0x96 rotation versus code +0x99 alt-user hint is a live
  contradiction, not a magic-field identity solution. Only type 33 had the
  report's byte-confirmed capture coverage; that is inherited evidence, not ours.
* S18: fork `src/isharescreen/proxy/session.py`, `_negotiate_and_burst`
  (research approximate lines 1359–1363) and negotiation recorder path:
  optional sibling `.key` export enables captured transport decryption.
  Masking a password does not make such diagnostics safe.
* S20/S21: LibVNC `COPYING`/header/README declare GPL-2.0-or-later;
  iShareScreen README/LICENSE/`pyproject.toml` declare AGPL-3.0-or-later.
  Python ranges for cryptography, pycryptodome, PyAV, wgpu, GLFW, pyperclip,
  PyObjC and browser-proxy components are not an exact artifact closure.

## Provenance, terms and stops

The Swift model, its synthetic PM binary format, fixture declarations and Python
evidence harness are **original local test code**, not a translation or copied
upstream slice. Protocol/security risk knowledge is inherited from the cited
research, not claimed as independent discovery. No candidate source, binary,
package, crypto implementation or codec is linked or installed. Were a later
change to copy/translate source, stop before execution until the exact reviewed
slice and source digest, notices/terms, modifications and minimal dependencies
are documented. Porting to Swift is not a license escape.

Personal use is not acceptance of GPL/AGPL closure. Actual private modification,
conveying and modified AGPL network-user interaction must be evaluated on the
chosen architecture; neither “every socket triggers public release” nor
“personal use clears everything” is this report's conclusion. Exact wheels/native
artifacts, transitive notices, FFmpeg/PyAV build options, codec terms and any
corresponding-source obligations remain unresolved. Public distribution requires
a new user licensing/model ruling. This is not legal advice.

All unsafe paths above remain blockers even if every local model case passes.
Before any candidate credential run (including synthetic system passwords), D02
requires remediated exact closure, audited real server proof/no downgrade,
no console/anonymous/error fallback, no key export, advisory remediation and
executed isolated decoder/unsolicited-input negatives. Before engine acceptance
or broad lifecycle work, [D03–D05 and D08 gates](native-proof-gates.md) must pass.
Failure blocks expansion/reopens the bounded technical decision; it does not
authorize a silent engine/session/quality fallback.

## Local execution contract and limits

Run only after source review and heavy-slot authorization:

```bash
bash ProtocolProof/verify.sh --output .verification/T002
```

`--output` is mandatory. Each invocation exclusively creates `run-<UUID>`; no
existing run is reused or overwritten. The driver snapshots only the declared
small local source set into `code/`, including its fixtures, schema and provenance.
Those are the task's tracked-source inputs when landed; an isolated pre-landing
patch is identified by exact hashes plus its base revision, not falsely described
as identical to Git HEAD. No arbitrary source/package argument is accepted.
The snapshot is compiled with the installed Apple toolchain, no third-party
dependencies, plugins, package installs or downloads. HOME, temporary, module,
SwiftPM cache/config/security and build paths are fresh per invocation. The SDK is
the readiness-checked installed macOS SDK. SwiftPM's supported `native` build
backend is selected explicitly: the installed toolchain deprecates it, but its
default `swiftbuild` backend reproducibly terminated with `SIGXFSZ` under the
256-MiB per-file bound before compiling this package. The earlier rejected run's
own exit signal was not recorded, so its exact historical cause remains unknown.
The bound is retained, not waived. Command metadata now retains arguments, sanitized
environment, exit status/signal, elapsed time, limits and cleaned process-group ID.
SwiftPM's `--show-bin-path` locates the actual product; same-named dSYM DWARF
debug data is not treated as another executable. One build
job, 300-second build/test/tool CPU bound, 300-second build/test wall bounds,
5-second fixture wall bound, 256-MiB child file bound, 16-MiB retained log bound,
no core dumps, and process-group cleanup bound execution. This is **not an OS
sandbox** or proof about arbitrary toolchain/network internals. The reviewed
original code has no network, account, Keychain, service, permission, VM, clipboard
or key-capture operations; compiler/Apple SDK dependencies are the installed local
development tools, not candidate security acceptance.

The invented PM wire format is not compatible RFB or Apple protocol coverage:
16-byte header, encoding 0 only, maximum 4096 input bytes, nonzero dimensions
at most 16, checked UInt32 pixel/byte products, at most 512 decoded RGBA bytes.
All row counts, row lengths, complete payload and trailing-output bounds are
validated before output allocation. There is no renderer or native trust grant.
Symbolic policy outcomes are not SRP/RSA, authentication or server-proof crypto.
Fixture padding is bounded to one byte above the input cap. Fixture JSON is
bounded to 32768 bytes. Every refused result asserts no output allocation,
rendering or trust. Valid one/two-row pixels and valid symbolic gate controls
prevent a reject-everything implementation from passing. XCTest also checks
every truncated-header prefix. `Fixtures/cases.json` and the independent required
ID set in `Tests/evidence.py` enumerate all security cases; absent/duplicate cases
are failures, not omitted passes.

Each invocation writes three immutable receipts: main security run, an
`expected-failure-<UUID>/receipt.json` with `status: fail` and an actually failed
assertion, then `repeat-<UUID>/receipt.json` for another full security run. The
negative control intentionally expects acceptance of an invalid symbolic proof;
the observed refusal must remain failed. It is not a successful security
assertion, and consumers must display it red, even when Verify's exit is zero.
Repeat/retention evidence hashes both prior receipts; a later invocation cannot
erase the failure. Nonzero/unexplained exits, timeouts, missing cases/evidence,
failed assertions or invalid receipts make Verify nonzero. Partial runs retain
a blocked/failing receipt and failure/tool logs; no synthetic execution result is
invented when build/readiness fails.

Each receipt names SHA-256 of exact source snapshots, compiled executable,
toolchain/SDK/OS/build/test logs, fixture JSON and per-case observations. Inputs
are identified by fixture ID/hash, not arbitrary raw-byte log dumps.
`receipt-schema.json` is a structural seam, not a hash verifier. Python `validate`
rejects unknown versions, malformed/duplicate JSON fields (via `load_json`),
traversal, absolute paths, symlink components, missing files and hash tampering;
the driver exercises these refusals, actual altered-file bytes, duplicate JSON
keys, empty green runs and false upstream claims in `validator-checks.json`. T003 must apply
the same file/hash and status checks rather than trust a green process exit.

### Evidence lifetime across verification-sidecar retirement

The required `--output` still holds the original unique invocation and unchanged
v1 receipts. Before a successful exit, Verify additionally copies the complete
receipt-linked evidence closure into a fresh `padded-protocol-proof-*` directory
under the OS-assigned Darwin user temporary directory's existing `opencode/`
scratch folder. It accepts no retention destination argument and does not trust
`TMPDIR` or `HOME` for this copy. Unsafe/symlinked scratch locations fail closed.
This copy is outside the disposable verification worktree; stdout prints its
`retention.json` manifest and all three retained receipt paths for the parent and
reviewer to collect before retiring the sidecar. This is scratch retention, not
a promise of backup or survival of OS/user scratch cleanup.

The copy preserves receipt bytes, relative paths and hashes: source snapshots,
toolchain/dependency/build/test/command records, executable, inputs, observations,
validator checks and repeat/negative-control evidence. It excludes unreferenced
build intermediates, temporary HOME and caches, not proof artifacts. Historical
absolute command/environment paths remain provenance of the original execution,
not instructions to rerun it. The separate manifest binds source and retained
invocations to a complete file/hash inventory; it is not a replacement receipt.
Both inventories and every retained receipt are revalidated after copying;
missing/changed bytes, lost red control, incomplete repeat or validator evidence
make Verify nonzero. Files are made read-only and each new invocation uses a new
exclusive retention directory. Never substitute a coder selfcheck for the
parent's authoritative isolated invocation. The old T002 authoritative artifacts
were lost; this mechanism retains replacement execution, not a reconstruction
or claim to have recovered those missing historical bytes.

**Execution status is in generated receipts only.** This source document records
no successful build/test/native result. Source audit and future specifications
are not passing runtime tests.
