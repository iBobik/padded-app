# Evidence — capability-map

Dimension: capability-map
Questions assigned: Statická inspekce padded.sh 0.4.11, přesné formáty metadat/credentials a regresní fixture; starší verze neslibovat jako ověřené bez zdrojů nebo vzorků.

Scope: program research; logical task `research_capability_map`; 2026-11-08. Governing intent is `/Users/padded/padded-app/.project/CHARTER.md` (program flow, not a missing milestone INTENT). All script references below resolve to `/Users/padded/padded-app/padded.sh`. The complete file, lines 1–4079, was read through read-tool slices. No script, help, test, build, privilege, account, Keychain, service, VM, or GUI operation was executed. The supplied untracked script was not modified. Static code presence is not reproduced behavior or security acceptance. Only this evidence document was written.

Live web-reading confirmed: opened Apple's [About Property Lists](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/PropertyLists/AboutPropertyLists/AboutPropertyLists.html), including its type table and XML/binary discussion. The Keychain documentation URL was reachable but returned only its title; no Keychain behavioral claim below relies on that thin response.

## Finding: The available product implementation is a shell prototype, not the proposed native application

- **Claim**: The opened root inventory contains `padded.sh`, `INIT_PLAN.md`, `AGENTS.md`, and `WORKFLOW.md`, with no native application, Swift package, broker, renderer, or fixture source in that non-hidden inventory; the script declares version `0.4.11` and dispatches a finite CLI command set.
- **Source**: Root `glob **/*` inventory; `padded.sh:1–34,4007–4079` (`main`); `INIT_PLAN.md:5,119–141`; `.project/CHARTER.md:10,36`.
- **Confidence**: high
- **Why it matters here**: Charter scope cannot be treated as implemented just because equivalent account-management ideas exist in the prototype.

Capability boundaries (observations, not milestone assignments or roadmap decisions):

| Area | Static existing surface | New/unbuilt behavior and evidence boundary |
| --- | --- | --- |
| Prototype / transport gate | `connect_domain`, listener ownership checks, local SSH TCP forwarding, Apple client launch | No owned protocol authentication/framebuffer or proof of selected GUI identity; charter SC1/SC3 prototype gate remains open |
| App / DomainCore | CLI parsing, text list, doctor, setup guidance, manifest comparisons | Native overview/onboarding, independent account/connection/operation state model, capability model and nonprivileged backend absent |
| Domain lifecycle | Create, ready-credential resume, delete with preservation, external-removal forget, locks | General crash reconciliation/import and automated native transaction evidence absent; partial creates are not generally resumable |
| Credentials | Controller login Keychain generic items and short-name pending → GUID final promotion | App access policy, consent-respecting native migration and credential delivery directly to a verified transport/session are unbuilt |
| Broker | Sudo plus fingerprinted root-only shell copy; fixed internal CLI operations | SMAppService lifecycle, signed-client IPC validation, per-operation authorization, versioned XPC and request UUIDs absent |
| Session / image | Launch Apple Screen Sharing; manual fullscreen instruction; owned SSH socket stop | Owned session, quality profile before display, stable viewport/HiDPI, Space reuse, lock/disconnect/logout state and reconnect supervision absent |
| Input | No custom input pipeline | Focus/verified-session gate, Command Space policy, modifier release, permission-loss handling, Secure Input behavior and emergency escape unbuilt |
| Lab | None in opened product inventory | Synthetic backend, disposable guest runner, guest identity/network controls, isolated signatures and physical evidence unbuilt; VM work deferred by charter |
| Personal release | Single supplied script; no opened release project/configuration | Signed local app/helper, update/uninstall preserving domains, dependency/license audit and physical/security acceptance unbuilt; public notarization is not the current personal-release gate |
| Deferred templates | No template command in complete `main` or implementation in opened script | Consistent private draft, allowlist export, secrets blocking, pinned origin and new identity unbuilt; separately approved later stage, no public catalog or purge |

Sources for required boundaries: `.project/CHARTER.md:12–43,46–69`; `INIT_PLAN.md:17–34,56–94,119–163,181–203,217–277`; concrete implementation details follow.

## Finding: The manifest writer emits XML plists with identity fields but no explicit schema version

- **Claim**: `write_manifest` emits an XML property-list dictionary with eleven fields, while `ScriptVersion` is provenance rather than an enforced schema discriminator.
- **Source**: `padded.sh:559–574,768–882` (`manifest_path`, `write_manifest`, `set_manifest_status`, `manifest_record_matches`); Apple's [property-list type table](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/PropertyLists/AboutPropertyLists/AboutPropertyLists.html).
- **Confidence**: high
- **Why it matters here**: Charter SC6 needs an explicit migration contract rather than assuming a script version identifies all readable layouts.

| Base field | Writer plist type | Meaning |
| --- | --- | --- |
| Domain | string | Validated short name / filename stem |
| Controller | string | Controller account short name |
| ControllerUID | integer | Controller numeric identity |
| ControllerGeneratedUID | string | Controller GUID |
| GeneratedUID | string | Domain GUID |
| UniqueID | integer | Domain numeric UID |
| Home | string | `/Users/<domain>` |
| Shell | string | New accounts use `/bin/zsh` |
| CreatedAt | string | UTC `YYYY-MM-DDTHH:MM:SSZ`, not plist date |
| ScriptVersion | string | `0.4.11` at creation |
| Status | string | Initially `creating` |

Active location: `/private/var/db/padded/domains/<domain>.plist`. Root and domains directory are root:wheel 755, active plist root:wheel 644, ACL-free and non-symlink checked. This is readable metadata, not secret storage. Writer publication uses a same-directory temporary file and rename; no fsync/durability proof was observed. `manifest_value` extracts raw values with `plutil`; the matcher compares extracted identity values, not a complete typed schema, does not check CreatedAt/ScriptVersion/Status, and does not reject every unknown key. Preserve a distinction between writer types and actual reader acceptance; string-encoded integers, duplicate keys, binary plists and malformed types need parser evidence, not assumptions. Apple documents plist encodings/types, not this application's trust policy.

## Finding: Deletion and reconciliation extend the plist into different transaction receipts

- **Claim**: The status setter accepts five values, but reconciliation writes a sixth archive-only value directly, with distinct receipt fields and archive permissions.
- **Source**: `padded.sh:810–831,2198–2332,2565–2599,2842–2960,3009–3032`.
- **Confidence**: high
- **Why it matters here**: A native importer must preserve incomplete deletion/cleanup evidence instead of flattening all records into ready domains.

| Record phase | Status | Additional fields / destinations |
| --- | --- | --- |
| New / usable | `creating`, `ready` | Base fields |
| Active deletion | `deleting` | DeletionStartedAt string UTC; QuarantineHome string; HomeDevice and HomeInode integers |
| Deleted receipt | `deleted` | Above plus DeletedAt string UTC; `/private/var/db/padded/deleted/<domain>-<GUID>.plist` |
| Active external-removal reconciliation | `forgetting` | ReconciliationStartedAt string UTC; ReconciliationReason string exactly `external-account-and-home-removal`; HomePreserved Boolean false |
| Reconciled receipt | `externally-removed` | Above plus ReconciledAt string UTC; `/private/var/db/padded/reconciled/<domain>-<GUID>.plist` |

`externally-removed` is written in `archive_reconciled_manifest`, not accepted by `set_manifest_status`. Deleted/reconciled directories are root:wheel 700 and receipts root:wheel 600, ACL-free. Completed receipts coexist with the active transaction until controller Keychain cleanup and privileged finalization unlink the active record. There is no explicit CredentialCleanupComplete field; active-record retention is part of the transaction representation. A failed cleanup must not be mistaken for failure to preserve the home.

## Finding: Controller and domain identities are bound beyond short name, but guard strength varies by operation

- **Claim**: Managed-domain use compares both accounts' recorded identities, whereas list output is only a weaker inventory hint and administrative entry points retain active-console checks.
- **Source**: `padded.sh:233–302` (`require_root_controller`, `require_controller_user`, `require_controller_identity`, `require_controller_gui_session`); `443–501,833–882,3531–3579`.
- **Confidence**: high
- **Why it matters here**: Charter SC6 and the broker boundary require rejecting name/UID reuse without confusing foreground-console ownership with controller authorization.

`manifest_record_matches` compares Domain, GeneratedUID, UniqueID, Home, Shell and controller UID/GUID against local records; `require_managed_domain_for_controller` additionally requires ready, expected Controller name, managed membership, non-admin, disabled Secure Token, `/Users/<domain>`, non-symlink home, matching owner UID and owner rwx bits. Home modes 700/750/755 and added ACLs are intentionally allowed; this is not an effective-access or confidentiality audit. By contrast, `list_domains` enumerates direct GroupMembership and checks only manifest Domain/GUID before displaying Status, so it is neither complete nested-membership discovery nor import approval. Connect binds invoking real/effective UID, local record/HOME and caller GUI domain, not `/dev/console`. Create/delete/forget/settings retain foreground-console guards; native IPC identity handling remains unbuilt.

## Finding: Pending credentials are short-name keyed Keychain items, not pending plist secrets

- **Claim**: The script uses two generic-password services with different account keys, a fixed generated-password syntax, and promotion by write/readback rather than overwriting conflicts.
- **Source**: `padded.sh:29–30,994–1011,1038–1074,1285–1501,1913–1943`.
- **Confidence**: high
- **Why it matters here**: Charter SC6 migration fixtures must model pending/final collisions and preserve working passwords without reading real credentials.

| Item | Service | Account attribute | Label | Value |
| --- | --- | --- | --- | --- |
| Pending | `io.padded.account-password.pending.v1` | Domain short name | `Padded-pending-<domain>` | Generated password bytes |
| Final | `io.padded.account-password.v1` | Domain GeneratedUID | `Padded-<domain>` | Same generated password bytes |

Generated syntax: `Aa7-` plus 48 lowercase hexadecimal characters (24 random bytes; total 52 characters); hex input to `security -i` is 104 lowercase hex characters representing those 52 bytes, not the original 24 random bytes. Item description is `Padded-account-password`; writer trusts `/usr/bin/security` with `-T`, not `-A`, and deliberately omits update `-U`. A matching interrupted write can be accepted after readback; differing final/pending values are retained as conflicts. `recover_ready_domain_credential` authenticates a short-name pending value against the existing account before promotion. However, connect's missing-final branch calls `promote_pending_password` without that `dscl -authonly` step (`3484–3489`): identical authorization/prepromotion invariants cannot be inferred across entry points. No generic app credential access policy or GUI-session identity proof is implemented here.

## Finding: Keychain binding is to the selected login path and parent identity, not database-file inode

- **Claim**: Keychain operations resolve the controller's login Keychain, constrain its path/ownership, and revalidate its parent device/inode while allowing the database file itself to be replaced.
- **Source**: `padded.sh:1076–1275` (`resolve_login_keychain_path`, `keychain_binding_path_is_trusted`, `pin_login_keychain`, `validate_pinned_login_keychain`, `ensure_login_keychain_access`); `1013–1036,1285–1305`.
- **Confidence**: high
- **Why it matters here**: Migration cannot switch to a configurable default Keychain or treat denied consent as an absent item.

Resolver expects one quoted absolute path from `security login-keychain`, inside canonical `$HOME/Library/Keychains`, readable regular non-symlink and controller-owned. Binding rejects group/world-write bits along that subtree, pins canonical path and parent `%d:%i`, and does not strip users' real Keychain ACLs. Access probe vocabulary is `ready`, `locked`, `restricted`, `error:<rc>`, `unknown`; actual credential write/readback remains authoritative. Unlock requests interactive approval without `-p`; default-Keychain changes and bypasses are absent. Item lookup maps exit 44 to absent only without an earlier search-creation diagnostic; errors are distinct from absence. Static error mapping includes duplicate 45, interaction 36, authentication 51, unavailable 53, cancellation 128 and syntax 2. These are script assumptions to reproduce with synthetic backend results, not newly verified OS guarantees.

## Finding: Existing create recovery only covers a ready managed account's credential transaction

- **Claim**: Repeating create for an existing account first requires a ready managed manifest, so it does not generally resume every partially created account or `creating` manifest.
- **Source**: `padded.sh:1689–1855,1857–1954` (`create_domain_privileged`, `create_domain`); `1380–1413`; `164–204`.
- **Confidence**: high
- **Why it matters here**: Charter's general crash recovery is broader than the script's implemented ready-credential retry path.

New create reserves controller pending credentials before elevation's account creation; privileged code uses a PTY password prompt, changes cwd to `/`, creates a standard account, authenticates it, writes creating metadata, configures membership/home, then marks ready. A crash after account creation but before manifest writing leaves no ready manifest; a crash after writing creating also fails the ready guard on rerun. No automatic destructive rollback occurs. New home ACL stripping/mode 700 is a new-account step; ready reruns do not rewrite existing home rights or preferences. Setup Assistant writes are explicitly best-effort; idleTime=0 is current-host preference readback, not proof of runtime unlock behavior. `--keep-idle-screensaver` and `--no-onboarding-hints` are separate switches.

## Finding: Lock recovery combines kernel mutexes with legacy empty-directory locks

- **Claim**: Each operation uses a persistent `.mutex` file plus a compatibility directory, and stale-directory reclamation is conditional on kernel-lock acquisition and a process-name scan.
- **Source**: `padded.sh:164–218,576–699` (`other_padded_operation_running`, `acquire_compatible_lock`, operation/controller acquire/release functions).
- **Confidence**: high
- **Why it matters here**: Native concurrency and crash-recovery fixtures must not simplify stale-lock cleanup into unconditional directory deletion.

Administrative locks: `/private/var/db/padded/locks/<domain>` under root:wheel 700. Controller locks: `$HOME/Library/Caches/Padded/locks/<domain>` under caller-owned 700 directories. Adjacent `<domain>.mutex` must be regular, non-symlink, EUID-owned mode 600, ACL-free; `zsystem flock -t 0` acquires it. Existing lock directory must be EUID-owned 700, ACL-free, non-symlink and empty. Reclamation refuses any other detected `*padded*.sh*` process excluding ancestors, or unknown process scan. There is no persisted UUID/PID lease protocol, and name scanning is conservative evidence rather than signed process identity. EXIT handling avoids a subshell removing its parent's locks. Kernel mutex files remain after release.

## Finding: Delete preserves the identified home before removing only the directory-service account record

- **Claim**: The delete code orders verified same-filesystem inode preservation before `dscl -delete /Users/<domain>`, while forget requires both identity and data artifacts already absent.
- **Source**: `padded.sh:1976–2196,2334–2638,2768–3065`.
- **Confidence**: high
- **Why it matters here**: Charter SC7 needs native evidence of this ordering and refusal behavior, not merely a delete button.

Quarantine is `/Users/Deleted Users/Padded/<domain>-<YYYYMMDDTHHMMSSZ>-<GUID>` inside root:wheel 700 Padded container; parent Deleted Users must be root-owned, ACL-free and not group/world-writable. Home content's custom ACL is not rewritten. Recovery considers exactly quarantine, legacy `/Users/<domain> (Deleted)`, and original home; it requires exactly one existing, non-symlink directory with recorded device/inode. Different filesystem, duplicate/wrong inode, unknown processes or active GUI blocks. Exact `DELETE <domain>` confirmation precedes narrowly targeted `launchctl bootout user/<uid>` only for the checked distnoted-only case, followed by zero-process gates. No global loginwindow/WindowServer shutdown or irreversible purge is implemented. Direct group cleanup removes exact GroupMembership/GroupMembers entries, preserving NestedGroups and unrelated members. `forget` additionally searches for absence of name/GUID/UID, refuses recycled UID, existing home/quarantine/normal deletion receipt, and requires `FORGET <domain>`. Neither path constitutes a reproduced safety guarantee.

## Finding: Connection checks are prototype endpoint heuristics, not authenticated selected-session proof

- **Claim**: `connect_domain` checks local listener ownership and launches Apple Screen Sharing with a username-only VNC URL, without verifying the resulting GUI session or implementing a transport protocol.
- **Source**: `padded.sh:3067–3360,3380–3529,3581–3594,3962–4005`; `.project/CHARTER.md:14,26–29,48–55`.
- **Confidence**: high
- **Why it matters here**: Charter prototype gates and UX01/UX02/UX03/UX06 remain uncovered by an Apple-client launcher.

Default transport is SSH TCP `127.0.0.1:15900 → 127.0.0.1:5900`; direct loopback is explicitly an unverified compatibility mode. SSH uses caller identity, no inherited config, agent/X11 forwarding disabled, private cached known_hosts and `StrictHostKeyChecking=accept-new` (first-use trust, not pre-pinned host identity). Screen Sharing listener acceptance uses UID 0, tunnel acceptance caller UID plus basename `ssh`; these do not constitute signed executable, cryptographic endpoint, or GUI-session binding. Listener states are `closed`, `trusted`, `untrusted`, `unverified`. `tunnel-stop` controls an owned socket and does not log out the target GUI. No UDP transport/High Performance implementation is present. Host-wide private preferences `VNCOnlyLocalConnections=true` and `VNCLegacyConnectionsEnabled=false` are required but explicitly not network enforcement proof. The hardcoded OS baseline in `530–557` is not current independent security certification. Optional `--copy-password` writes the real general pasteboard with best-effort concealment/token watchdog clearing; that is incompatible with the new charter's no-password-clipboard requirement. Final URL is `vnc://<domain>@<loopback target>`; no password is placed in that URL. Fullscreen remains a manual Control-Command-F instruction; no native input, quality, geometry, lock, logout or reconnect state machine is present.

## Finding: Diagnostic text deliberately distinguishes unknowns but is not complete lifecycle reconciliation

- **Claim**: Setup/doctor expose stored values, effective membership and listener checks while expressly withholding certification of GUI access policy, external isolation, FDA and first-session readiness.
- **Source**: `padded.sh:3596–3960` (`print_connection_setup`, `doctor`, `open_sharing_settings`); `936–992`.
- **Confidence**: high
- **Why it matters here**: App onboarding can reuse the distinction between checked/missing/unknown, but must not convert these limited observations into green security acceptance.

`settings --check` avoids elevation requests/Keychain authorization and reports only detected gaps, though listener observation can use existing cached sudo for fixed lsof inspection. Doctor Keychain status is not a write test, home ACL presence is informational, and external access testing is explicitly NOT RUN. Missing local account can suggest forget only under limited path/state checks; that suggestion is not the stronger forget authorization. Text diagnostics do not inventory all archived/pending transactions or all inherited group members. A native read-only capability report and state reconciliation are still new implementation work.

## Finding: Safe schema regression inputs can be fully synthetic without importing any host state

- **Claim**: The observed writers and predicates are sufficient to define deterministic in-memory metadata/credential fixtures, but no pre-existing regression fixtures or historical script versions were found in the opened inventory.
- **Source**: Root inventory; `padded.sh:304–374,774–882,994–1011,1285–1501,1879–1905,2123–2168,2640–2766,2842–2959`; `INIT_PLAN.md:115,249–271`; `.project/CHARTER.md:40,53,65`.
- **Confidence**: high
- **Why it matters here**: Charter SC6 can gain precise nonprivileged regression coverage without touching real accounts, credentials, ACLs or services; native OS effects remain separate future evidence.

Fixture seed specification (proposed data, not executed tests or newly installed fixtures):

```text
Domain: fixture-a
Controller: fixture-controller
ControllerUID: integer 1501
ControllerGeneratedUID: 11111111-1111-4111-8111-111111111111
GeneratedUID: 22222222-2222-4222-8222-222222222222
UniqueID: integer 1502
Home: /Users/fixture-a
Shell: /bin/zsh
CreatedAt: string 2026-11-08T00:00:00Z
ScriptVersion: string 0.4.11
Status: string ready
Synthetic password expression: "Aa7-" + ("0" repeated 48 times)
Different synthetic password: "Aa7-" + ("1" repeated 48 times)
DeletionStartedAt: string 2026-11-08T00:01:00Z
QuarantineHome: /Users/Deleted Users/Padded/fixture-a-20261108T000100Z-22222222-2222-4222-8222-222222222222
HomeDevice: integer 42
HomeInode: integer 9001
```

These are sentinel names, paths and bytes only. Never create those users/paths or store the sentinel password in a real Keychain. Use mock directory records, filesystem attributes, process/listener output and an in-memory credential map. Real stat inode/ACL/Keychain authorization behavior cannot be established by these fixtures.

| Fixture family | Synthetic variations / expected contract to investigate |
| --- | --- |
| Plist types and identity | Base XML dictionary; missing each binding key; wrong Domain/GUID/UID/controller; string vs integer IDs, Boolean vs string HomePreserved, unknown/duplicate keys, malformed plist, binary equivalent. Reject identity conflicts; pin exact reader behavior where script raw extraction is looser than writer types |
| Statuses and receipts | All six observed statuses; unknown status; deleting with each journal field absent; deleted/reconciled archive plus active record; interrupted credential cleanup. Do not import an incomplete transaction as ready |
| Earlier compatibility | Version marker absent, changed to an older string, missing ControllerUID/GUID, legacy `(Deleted)` path. These are hypothetical negative/migration inputs, not authentic historical samples or proof of compatibility |
| Names and display strings | Empty, uppercase, leading digit, slash/control, length 31/32; display name Unicode `Žluťoučký 🧪`, empty/control, length 100/101. Short names are ASCII-restricted; display names need not be ASCII |
| Credentials | Pending-only, final-only, identical duplicates, different duplicates, invalid format, stale short-name pending after GUID change; auth success/failure; duplicate write followed by matching readback; cancellation/locked/restricted/lookup error distinct from absence. Compare create and connect promotion paths explicitly |
| Keychain selection | One quoted login path vs multiline/unquoted/outside subtree/symlink/wrong owner; stable parent with changed database inode vs changed parent identity; login/default divergence. Preserve consent and refuse ambiguous binding |
| Home vs internal metadata | Home mode 700/750/755 and ACL allowed, owner-rwx missing rejected; home symlink/wrong owner rejected. Internal ACL/mode/symlink must remain strict. Simulate effective-access failure separately from mode-bit predicate |
| Crash creates | Before pending write, after pending but before account, account before manifest, creating manifest before ready, ready before final Keychain, final before pending removal. Explicitly retain partial-create states the script does not resume |
| Locks | Busy kernel mutex, empty abandoned directory, nonempty/ACL/symlink/wrong-owner directory, unknown scan, unrelated matching process, child EXIT. Do not infer inode/process correctness from string fixtures |
| Preservation | Home at each of three reserved locations; none, duplicates, wrong device/inode, symlink, cross-filesystem move, move denied, account deletion failure; crash after move/before record removal and after archive/before credential cleanup |
| Groups / external removal | Wrapped dscl -url GroupMembership/GroupMembers, GUID case variants, unrelated encoded values, preserved NestedGroups; missing-vs-unreadable group. Name/GUID/UID reuse, orphan home/quarantine/archive must block forget |
| Adjacent historical/transport failures | PTY child status (`child_status`/`status_text`, not zsh read-only `status`); safe cwd `/`; no sysadminctl -keepHome/delete fallback; occupied loopback port, unknown/non-root listener, tunnel loss before/after Keychain dialog. Assert refusal intentions, not successful authentication/session security |

Historical limitations: the source contains compatibility comments and INIT_PLAN recollections, but no older source revisions or authentic old manifest/credential exports were supplied/opened. Current code understands a legacy home location only when the current deletion journal includes the required inode/controller fields. That does not prove all 0.4.10-or-earlier metadata is readable or safely adoptable. No reliable source found for an exhaustive earlier-version schema matrix. Real examples must later be independently supplied and sanitized; never obtain them by inspecting production secrets.

## Assigned questions — answers

- Statická inspekce padded.sh 0.4.11, přesné formáty metadat/credentials a regresní fixture; starší verze neslibovat jako ověřené bez zdrojů nebo vzorků. → Answered by the complete static read of `padded.sh:1–4079`: exact base/receipt fields and types, all observed statuses, controller/domain bindings, two Keychain services and pending/final keys, lock/quarantine formats, and synthetic fixture matrix above. Earlier compatibility is unverified without authentic sources/samples. The script has substantial account lifecycle intentions, but native app/broker/session/input/lab/release/template capabilities remain unbuilt; no runtime or security acceptance is claimed. Charter and INIT_PLAN supply requirements, not implementation evidence.

## Dead ends

- `/Users/padded/padded-app/.project/research/evidence-codebase.md` — not present (read returned File not found); no prior brownfield evidence was substituted or invented. Direct static inventory/source inspection supplied the bounded observations above.
- Apple Keychain services current/archive URLs — web response yielded only a documentation title, insufficient for detailed API/security claims. Apple's full property-list guide provided the required live primary-source reading and encoding/type evidence instead.
- Earlier padded.sh source/schema samples — absent from the opened inventory; recollections and compatibility comments do not establish historical interoperability.
- Runtime/help/build/tests, real Keychain/accounts, service changes and VM setup — deliberately not attempted under this assignment and charter constraints; all behavioral and platform acceptance remains unverified.
