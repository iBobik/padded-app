# T007 — offline check of the installed macOS 26B131 build

**Result: exact local build identified; T007 still blocked.** Executed only
read-only OS metadata and static binary inspection. No Screen Sharing
executable or service was run or contacted, no account/configuration or
permission was inspected or changed, and no credentials, packet capture,
screen capture, or Product test was used. SC6 and the built-in Apple-only
target remain unchanged.

## Inputs and executed checks

`/usr/bin/sw_vers` reported **macOS 27.2.1 (26B131)**. This supersedes
27.0.1 (26A434) as the current local OS observation, not as evidence about
historical runs or the active service. From the installed bundle plists and
on-disk executable bytes:

| Component | Installed version | Executable SHA256 |
| --- | --- | --- |
| `com.apple.screensharing.daemon` | 3.9.8 / 766.12; bundle platform build 26B113 | `fd62b82fd907cf593c99399c3217529531fd890bfdfd32e25e5cdedbfc53724c` |
| `com.apple.screensharing.agent` | 3.9.8 / 766.12 | `a556f7c46a2c8d0114dcd9924d7ad8c7c4f0e144ff03771c4d80762edaebfe61` |
| `com.apple.ScreenSharing` | 7.1 / 786.5; bundle platform build 26B109 | `adde51d78f71fea558d17231c278b92683cdfb1214ba29bdbab66fd4e85bcc55` |

Input paths were `/System/Library/CoreServices/RemoteManagement/` for the
daemon and agent bundles and `/System/Applications/Utilities/Screen Sharing.app`
for the first-party client. A platform build in a plist is not the OS build.
The installed private ScreenSharing framework's plist reports 2.4.2 / 786.5;
the executable was not a separate file at the checked bundle paths, and was
not extracted or analyzed.

- Installed Xcode `nm -u` and `otool -L` each exited 0 reading the daemon
  file. `nm` found imports for server SRP including
  `ccsrp_server_verify_session`, and `chacha20_poly1305_init_64x64`.
  These are actual imports on this build. They do **not** identify the
  negotiated profile, prove what the client must verify, show independent
  endpoint identity, or establish coverage of every accepted record.
- A narrow printable-string scan of the installed images found daemon
  `SessionSelect_HandleCommand`, `SessionSelect_SessionInfo` and an internal
  selection-result diagnostic, and first-party client
  `sessionSelectionResult:`. That corroborates the existence of distinct
  selection code on this build, not its packet format, authentication, or
  its relationship to subsequent frame/input routing. No absence claim
  follows from a scan of these images.
- Compared these observations with the [pinned public comparisons](T007-session-result-crosscheck.md)
  and enumerated the retained T007 checkout. Its seven AppleProtocol
  files are contract/provenance/README/static audit artifacts, not an
  implemented native client or independently produced transcript/stream
  fixture. The public comparisons were not promoted to 26B131 evidence.

## Exact outcome by obligation

| Obligation | Result |
| --- | --- |
| Versioned local starting point | **Observed**: OS and on-disk components pinned above. Not live availability, permission, or configured profile. |
| Independent peer trust before a sensitive response; server proof and authenticated records | **Not established**. Server crypto imports are not the client transcript, the pre-response trust origin, or a valid independent positive control. |
| Alternate-session acknowledgement and same-stream binding before display/input | **Not established**. Selection markers and existing parsers are not proof of the account/GUI/display routing, freshness or invalidation on 26B131. |
| Offline actual-code positive and negative cases | **Not run**: no candidate closure and no independent exact-build reference fixture. A fabricated positive or rerun of the refusal audit would not exercise these claims. |

## Resume condition

Use this precise OS/binary inventory to evaluate a **version-matched,
independently obtained non-account-secret reference** for the approved
Apple route. It must cover both peer/record proof and the relationship
between selection, actual current display stream and input destination.
Do not take an authentication result, an internal label, or the availability
of an installed file as authorization. Until this input exists, do not
dispatch T012/T008 or seek a live password test in lieu of the missing
offline proof. A new experiment that touches a running service or changes
scope requires its own user gate.
