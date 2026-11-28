# T007 — public documentation intake, 2026-11-28

**Disposition: unknown. First unsupported link: release → exact client revision.**

| Public lookup, in order | Observation |
|---|---|
| [Apple software release feed](https://gdmf.apple.com/v2/pmv) | TLS certificate validation failed; no response used, no validation override. |
| [Apple Developer release index](https://developer.apple.com/news/releases/) | The entry [macOS 27.2.1 (26B131)](https://developer.apple.com/news/releases/?id=11092026d) explicitly maps the requested build to the release. The permalink was listed in the index. |
| [Apple distribution manifest: `macos-27` tag prefix](https://api.github.com/repos/apple-oss-distributions/distribution-macOS/git/matching-refs/tags/macos-27) | Empty tag list. |
| [All tag refs for that manifest](https://api.github.com/repos/apple-oss-distributions/distribution-macOS/git/matching-refs/tags/) | 166 refs; none identified 27.2.1 or 26B131. The published `macos-26…` names refer to release tags and cannot be matched by the build's `26` prefix. |

Stopped after four public URL requests. No applicable manifest was identified in these sources, so no immutable Screen Sharing client revision, trust source, connection-specific check or refusal ordering could be cited. This is not evidence that the client lacks the check. T007 remains held before dispatch; no service contact, C12 replay or SC6 credit.
