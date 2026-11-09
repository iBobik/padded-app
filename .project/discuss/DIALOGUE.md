# GSD Path Discussion — Dialogue

<!-- Written by gsd-path-discuss. Append turns; never rewrite prior turns. -->

## Turns

### D001 — 2026-11-09 — build/blocked — Administrator access and domain-readable imported files

- **Thread**: T001
- **Reply to**: none
- **User (verbatim)**:

> @gsd-path-discuss Admin should have access to the domain account files. How to do it? I added admin account to the ACL of the home directory, including the parents. IT allows me to add filed there form the admin account, but the domain proccesses cannot read that files, because it still have only admin in ACL. Is there some better solution?

- **Assistant**:

  **Yes. Giving the administrator access to a directory does not give the domain account access to files the administrator creates there.** Directory access, file ownership, and ACL inheritance are separate. Also, an account can have access through ownership/mode bits without appearing in the ACL.
  
  Assuming these are Padded’s local macOS domain accounts:
  
  ### Recommended: create/import files as the domain account
  
  Keep the domain account as the owner of its working files. An administrator-facing import/edit operation should perform the actual file creation under the verified domain identity, with separately authorized administrator access where wanted. That avoids repeatedly repairing administrator-owned files. This is a design recommendation, not functionality already implemented in Padded.
  
  ### Alternative: a deliberately shared working folder
  
  For ordinary Finder/editor access from both accounts:
  
  - Use a dedicated folder such as `~/SharedWork`, rather than changing the entire home.
  - Add explicit ACL entries for **both the particular administrator account and the domain account**. Grant only the required read/write and directory traversal/creation rights.
  - Make both entries inheritable using macOS `file_inherit,directory_inherit`, so newly created files and subdirectories receive them. An inheritable administrator entry alone still does not grant the domain account anything.
  - Repair existing affected files separately; adding inheritance is not a retroactive repair. Moved-in files and applications that preserve or replace permissions also need checking.
  
  A private group containing exactly those two accounts can replace the two user entries, but group membership alone does not establish usable file permissions. Avoid the global `admin` group unless you intend to grant every administrator access.
  
  **Do not recursively replace ACLs, change ownership across the whole home, or use `chmod 777`.** Keep Keychains, SSH material, and Padded’s internal metadata outside this sharing policy. Administrator write access also means the administrator can modify code the domain runs; this is not isolation from that administrator.
  
  To diagnose the current case without changing anything, substitute the actual paths and inspect:
  
  ```sh
  ls -ldeO@ /Users/DOMAIN /Users/DOMAIN/WORKFOLDER
  ls -leO@ /Users/DOMAIN/WORKFOLDER/PROBLEMFILE
  ```
  
  Check the owner, mode bits, inherited entries, and any deny entries—not just whether the domain username appears. If these look correct, macOS privacy controls or app sandboxing may independently block the process.
  
  **Evidence/confidence:** macOS’s installed `chmod(1)` documents the inheritance flags and separate directory/file rights. Confidence is high in the mechanism; the exact cause remains unverified without the affected permissions and process identity. Existing project policy preserves home ACLs ([CHARTER.md:17–29](/Users/padded/padded-app/.project/CHARTER.md)); no account permissions were changed.
  
  **Outcome:** Recorded your requirement, “Admin should have access to the domain account files,” and the ownership/inheritance distinction.
  
  **Review:** [Dialogue](/Users/padded/padded-app/.project/discuss/DIALOGUE.md) · [Answers](/Users/padded/padded-app/.project/discuss/ANSWERS.md).
  
  **Next:** For a product change, `gsd-path-define` owns clarifying the administrator-access/import requirement while preserving existing ACLs. Invoke the router to handle this pending follow-up; this discussion does not resume the blocked build.
  
  ```text
  /gsd-path
  ```

- **Evidence checked**: Installed macOS chmod(1), ACL MANIPULATION OPTIONS and MODES; .project/CHARTER.md:17,29; .project/SYNTHESIS.md:14,81; .project/ROADMAP.md:206-225; .project/intent/INTENT.md:62-75. No affected home inspected or permission changes executed.
- **Research**: Focused local source check: read installed chmod(1) for directory/file rights and file_inherit,directory_inherit; searched existing research and program ACL policy. No external research needed for documented mechanism; application-specific copy/move behavior remains untested.
- **Thread status**: final
