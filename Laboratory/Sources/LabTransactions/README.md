# SAFE transaction consumer guide

The public `LabTransactions` source documentation is normative for this bounded
synthetic implementation. Neither this package nor matching artifact hashes
authenticate native provenance. No VM APIs or persistent lab locations exist here.

Call `runModel` with UTF-8 JSON:

```json
{"schemaVersion":1,"operation":"capture","request":{},"interruptionPoint":null}
```

Replace `request` with a complete unchanged T001 request-v1. A bare request-v1,
unknown field, native/static class or enabled connectivity is refused **before
mutation**. The caller creates an exclusive mode-0700 root beneath the approved
OpenCode temporary directory. No path is accepted inside the command envelope.

Before capture, create `input/<cloneID>/<relativePath>` for every manifest
component. Each is strict JSON with exact keys `schemaVersion`, `role`, `cloneID`,
`value`; version is 1 and value is a nonsecret `synthetic-` token. Hash the actual
bytes and put their lengths/hashes and observed `stat.st_blocks * 512` allocated
byte counts in baseline-v1. All attached synthetic files
must be represented, including additional writable disks. Input files are small
ordinary files, not VM images. At most 64 clones, 128 runs/clone, 256 components,
64 KiB/component, 8 MiB/closure, 1 MiB JSON, 16 MiB referenced evidence are allowed.
No implicit cleanup, expiry, backup or real crash-durability promise is made.

Capture creates a full independent pinned baseline and active generation.
Modify any active-generation component to model divergence; restore ignores that
state and copies the entire baseline to a fresh generation. Existing generations
are preserved. Repeated restore requires separate calls with fresh run/challenge/
endpoint identities. After a completed restore renew enrollment and consent
revisions and prerequisite provenance references, including embedded bindings.
The pinned content/clone/hardware/configuration/key/GUIDs cannot change by restore.

Optional prior results are caller-created `inbox/<cloneID>/<runID>.json`, exact
`{"schemaVersion":1,"label":"fail","note":"synthetic-nonsecret-marker"}`.
Labels are pass/fail/interrupted. The note is replaced by `redacted` before
publication; undeclared fields or secret-like payloads refuse. No input contents
are included in diagnostics. Retention failure prevents active-pointer replacement.

Capture/restore accept stable interruption points: `started`, `retentionPrepared`,
`retained`, `staged`, `validated`, `published`. Each returns a retained incomplete
evidence-v1 snapshot. `recover` with the same interrupted embedded request and a
null interruptionPoint replays the original operation idempotently and retains
the old incomplete snapshot. It never steals a live lock. `discover` with an
existing run's request returns a read-only evidence closure of every prior run,
including failures and interruptions. `contention` uses a fresh run to exercise
real exclusive-lock refusal, not a Boolean simulator. All non-capture/restore
operations require null interruptionPoint. Inspect results after reloading by
the same public API; root/clone/run namespaces and journal codes are stable.

Files under `results/<cloneID>/<runID>` are append-only. `active.json` is the only
replaceable pointer; it is not an authority token. Consumers must label runModel
outcomes model-only. Required native cases are present but unobserved/unknown.
`validateEvidence` rejects missing cases, duplicate keys, forged class/binding,
unsafe paths, unsupported artifact payloads and incomplete green claims. Only a
complete all-pass **model** receipt can yield modelAllowed. A native envelope can
at most yield nativeUnverified; a SAFE hash check never authenticates a producer.

Provenance scope is a strict object with kind `synthetic`/`static`/`nativeClaim`,
connectivity `absent`/`enabled`, and operation. Units are bytes; samplingLimits is
respectively `boundedSyntheticFilesNotNativeDurability`, `boundedStaticObservations`,
or `claimedNativeObservationsNotAuthenticated`. These labels describe validator
limits, not workload sampling proof. A bounded observation artifact has exact
keys `schemaVersion`, `kind`, `binding`, `caseID`, `expected`, `observed`,
`measurement`, `unit`, `samplingLimit`. Version is 1; kind is
modelObservation/staticObservation/nativeObservation; caseID is from the fixed
inventory; measurement/samplingLimit are unsigned integers; unit is
bytes/count/nanoseconds; expected is pass/refuse and observed is
pass/refused/unobserved/interrupted/fail. Enabled-connectivity pass cases require
case-specific positive count observations with the exact binding/class and
positive sampling limit in controlReferences; an arbitrary journal file does
not stand in for reachable controls. Even a fully consistent native claim and
its observation files yield only nativeUnverified here. Actual provenance and
experiment interpretation remain the future authenticated producer's obligation.

Filesystem safety uses descriptor-relative no-follow traversal, regular-file
and single-link checks, exact case names, inode/time/size race detection and
cooperating advisory locks. It is not a sandbox against a malicious same-UID
process with arbitrary root access. Native durability and authenticated producer
integration remain future separately approved work.
