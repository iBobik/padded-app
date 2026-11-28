# T016 input: owner-reported security-type offer

The owner reports one direct TCP observation on macOS 27.2.1 (`26B131`) at `127.0.0.1:5900`: greeting `RFB 003.889`, four advertised types (`30, 33, 36, 35`). The observation ended at the offer. No type was selected, no credential was submitted, and the Apple client's Standard mode was not exercised. This is owner-supplied evidence, not an independently repeated measurement or the earlier C12 greeting observation.

Credit the offer of 33 for this endpoint and observation only. It does not identify the responding process or demonstrate selection, exact-build key presentation before M1, current-exchange M2 verification, acceptance or refusal, or session/display/input binding.

The owner separately cites [iShareScreen §4.2.4.1 at revision 9ab40d3](https://github.com/renegadelink/iShareScreen/blob/9ab40d3a3151524f954cff9d6239d891197c1705/docs/apple_vnc_rfc.md#4241-transcript-order). The described optional key retrieval and subsequent M2 are secondary documentation, not an observation of the selected exchange on this build. Reuse of a cached key alone does not establish that the current connection presented a matching key. Do not replay the probe or count the citation as new independent confirmation of the measured offer.
