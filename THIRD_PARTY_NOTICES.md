# Padded licensing and notices

The Padded application and its build scripts are distributed under the GNU
General Public License, version 3 or (at your option) any later version. See
`LICENSE`. The terms below apply to the bundled third-party components.

| Component | Origin and license |
|---|---|
| Agent Desktop session bridge | [Agent Desktop `52d5f3f`](https://github.com/kyle-meinhardt/agent-desktop/tree/52d5f3f4779ecbfb18407dbe7fd0715dc88dc2b1), GPL-3.0-or-later for the combined program. The inherited Terminal Mac portions retain their MIT notice. See `Agent-Desktop-Notices.md` and `TerminalMac-MIT.txt` in the bundle. |
| LibVNCClient | [LibVNCServer `9b54b1e`](https://github.com/LibVNC/libvncserver/tree/9b54b1ec32731bd23158ca014dc18014db4194c3), GPL-2.0-or-later. See `LibVNCServer-COPYING.txt`. Padded uses Agent Desktop's virtual-session patches and applies additional Padded patches at build time. GPL version 3 is used for the combined binary. |
| OpenSSL | [OpenSSL 4.1.1](https://github.com/openssl/openssl/releases/tag/openssl-4.1.1), Apache License 2.0. OpenSSL is compiled into the session library. See `OpenSSL-LICENSE.txt`; additional component notices are in the matching OpenSSL source archive. |

The license texts and notices are under `Padded.app/Contents/Resources/Licenses`
in binaries. The [GitHub release](https://github.com/iBobik/padded-app/releases)
that supplies each binary ZIP also supplies `Padded-<commit>-source.tar.gz`
with the exact Padded sources, build scripts, patches, and dependency archives.
