# T007 — selected-session agent port shared by display, frame and input RPCs

**Disposition: T007 remains held before dispatch or Verify.** This is an additive,
read-only static trace on the exact installed images. It closes the earlier
"receiver of the connection-local Mach port" question as a strong same-object
lead, but it does not prove protected login/record integrity, the explicit
alternate grant, the current GUI/display/stream authority, Standard TCP
publication on port 5900, or invalidation. No code, contract or gate changed.

## Exact inputs

- Installed OS `macOS 27.2.1 (26B131)`; daemon SHA256
  `fd62b82fd907cf593c99399c3217529531fd890bfdfd32e25e5cdedbfc53724c`;
  agent SHA256 `a556f7c46a2c8d0114dcd9924d7ad8c7c4f0e144ff03771c4d80762edaebfe61`;
  client image UUID `DEB32EAA-96FA-3E60-A23A-472E70F41A99` (from
  [26B131 inventory](T007-macos-26B131-offline-check.md)).
- Only `lipo -thin arm64e`, `xcrun dyld_info -arch arm64e -disassemble`, and
  read-only byte/string cross-checks in external scratch. Addresses below are
  image virtual addresses in that thin arm64e slice. No binary other than
  offline inspection tools ran; no service, account, credential, socket,
  capture, permission, Product build or Verify was touched.

## Trace

| Link | Static observation | Bound |
| --- | --- | --- |
| Authenticated identity → connection UID field | `0x100014DEC` calls resolver `0x1000186a8` with `x4 = &connection+0xdb4` and a supplied username string; nearby os_log text includes `HandleSRPAuthenticationMessage`, `userid: %s`, `dsAttrTypeStandard:UniqueID`. `0x1000148EC` initializes `+0xdb4` to `-2`. | A UID is derived from a username into the connection field after auth-related handling. The exact credential-exposure order, server-proof timing and protected-record policy are not established by these addresses. |
| UID → agent port on the protected connection | `0x1000369C4` loads `uid = [conn+0xdb4]`, `wantConsole = 0`, `createLoginWindow = byte [conn+0xf76]`, `waitflag = 1`, plus buffer/timeout fields, calls `SSAgentInfo_PortTimed` (`0x10000dc74`; own diagnostic string at `0x10008fed1`; session-table lookup at `0x10000C90C–0x10000C930`) and stores the returned port at `conn+0xf64`. The console branch at `0x10003683C` instead passes `wantConsole = 1`. Other writers of the same field are `0x10005DC50` (`SessionSelect_HandleCommand`, "connect to console"), `0x10005DDCC` ("set agent port %d for auth uid %u"), `0x10005E2C0` ("connect virtual display") and `0x10005E87C` (`SessionSelect_ProcessGuestAccessResponse`). | `wantConsole = 0` is a concrete non-console selection lead on this build. It is not proof of a positive, unambiguous alternate-session grant, of which GUI session/display the agent represents, or that every authorized path uses this branch. |
| Port → display initialization | `0x100020424` reads `w0 = [conn+0xf64]` and passes it to MIG/`mach_msg` stub `0x10006F800`; its own diagnostic uses `InitalizeDisplayAndSharedMemory` at `0x100093A76`. | Confirms the earlier connection-local handoff lead; no proof of the RPC's full effect or of who validated the selected session. |
| Port → framebuffer source | `SSAgent_ReadScreenDataIntoSharedMemory_rpc` wrapper at `0x10001DE94` reads `w0 = [conn+0xf64]` and calls `0x10006FDDC`; its failure diagnostic string is at `0x1000840DE`. | The same connection field that received the UID-derived agent port is the destination of screen-data-into-shared-memory on this build. The subsequent Standard TCP layout/framebuffer publisher and its encoding of those bytes remain untraced; shared memory is not port 5900 proof. |
| Port → keyboard and pointer destination | `SSAgent_PostKeyEvent_rpc` path at `0x10003DCF8` reads `[conn+0xf64]` and calls `0x10006EA3C`; `SSAgent_PostMouseEvent_rpc` path at `0x1000241F0` reads the same field and calls `0x10006EB84`. Their diagnostic strings are at `0x100086EE2` and `0x100085056`. | Keyboard and pointer RPCs target the same stored agent port as frame reads on the same connection object. No proof of a current focus/surface check before dispatch or of per-event revocation. |
| Change/revocation lead | `daemon_SSDaemon_LoginwindowLoginNotification_rpc_block_invoke` at `0x1000033E0` stores a supplied new port into `[conn+0xf64]` with diagnostic `switch connection from agent port %d to port %d` (`0x1000818B9`). The frame/input wrappers reload `+0xf64` on each call. | A login-window change rebinds the port used by later frame/input calls. This is a rebind lead, not proof that logout, detach, display termination or agent replacement invalidates already queued frames/input before the next operation, nor that a failed RPC emits a terminal surface invalidation. |

## Gate result

The trace materially narrows the earlier boundary: on the pinned `26B131`
daemon, the UID-derived, non-console agent port is read by display
initialization, `SSAgent_ReadScreenDataIntoSharedMemory_rpc`,
`SSAgent_PostKeyEvent_rpc` and `SSAgent_PostMouseEvent_rpc` on the same
connection object. It still does not establish any of the independently
required P23–P26/P28 items: exact protected login/transcript/server proof and
credential exposure order; authenticated record integrity; an explicit
unambiguous positive alternate-session grant on the same protected
connection/generation; a current approved account/GUI/display/authenticated
stream producer with continuous invalidation; or a bounded Standard TCP frame
source on numeric loopback TCP 5900. Consent/account substitution, live
contact, guessed wire behavior and first-frame eye checks remain invalid
substitutes. T007 stays blocked/pending/null; T012 and T008 stay stopped.
