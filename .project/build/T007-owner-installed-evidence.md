# T007 — owner-supplied installed-component observations

Source: owner's research report for macOS 27.2.1 (`26B131`). Recorded as reported; build recovery did not repeat the inspection, open REA evidence, or contact the endpoint. This supplements the [public-source intake](T007-public-source-intake.md), which did not identify a matching public source manifest.

| Installed item | Reported observation and locator |
|---|---|
| Screen Sharing.app | `7.1` (`786.5`); executable SHA-256 `adde51d78f71fea558d17231c278b92683cdfb1214ba29bdbab66fd4e85bcc55`. Client plist evidence `ev_57557ce725ca6bd27707a30ee8f5c9339507078c44ced57d3e55c46fb7a82b5a`. |
| screensharingd.bundle / ScreensharingAgent.bundle | Both `3.9.8` (`766.12`); daemon executable SHA-256 `fd62b82fd907cf593c99399c3217529531fd890bfdfd32e25e5cdedbfc53724c`. Owner reports strict Apple anchor checks passed for the app, daemon and agent bundles. These checks identify installed artifacts, not a TCP peer. |
| Private frameworks | ScreenSharing `2.4.2` (`786.5`); ScreenSharingKit `2.1` (`126.12.5.2`); ScreenSharingServer `1.0` (`1`). Component SDK build fields are not the containing OS build. |
| English ScreenSharing resource | `/System/Library/PrivateFrameworks/ScreenSharing.framework/Resources/ScreenSharing.loctable`, SHA-256 `d0e3be18a648bfcb45a864a03e69733fe59aacffb620e358ed779a3c7142b293`. `authenticationHostKeyMismatchFormat` names a failure to verify authenticity; `authenticationHostKeyMismatchInfoFormat` asks “Would you like to connect to the server anyway?” Legacy authentication and SSH tunnel warnings use distinct keys. |

**Disposition: unknown for direct Standard TCP.** The reported resource supports a finding about available warning text, not reachability, first-contact trust, the identity expected for numeric loopback, or refusal before the first credential-derived write. It proves neither safe ordering nor disclosure. On-disk component identity does not supply a published source revision. No new evidence establishes selection-message integrity, an explicit alternate-session grant, destination binding for pixels/input, or timely invalidation. Keep T007 pending, C11 held, and SC6 unmet; the C12 observation is spent.
