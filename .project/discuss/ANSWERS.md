# GSD Path Discussion — Answers

<!-- Written by gsd-path-discuss. Append one record per turn; never rewrite prior answers. -->

## Answer A001 — 2026-11-09 — Administrator access and domain-readable imported files

- **Thread**: T001
- **Turn**: D001
- **Supersedes**: none
- **Question**: How should an administrator access domain files without creating files unreadable by domain processes?
- **Status**: final
- **Phase/status**: build/blocked
- **Conclusion**: Administrator directory access does not grant the domain identity access to administrator-created files; prefer domain-identity creation/import or scoped bilateral inheritable ACLs.
- **Reasoning / pushback**: Ownership/mode access and ACL membership differ. Inherit entries for both intended identities in an opt-in work folder; preserve existing home rights. User requirement verbatim: Admin should have access to the domain account files.
- **Evidence**: Installed macOS chmod(1), ACL MANIPULATION OPTIONS and MODES; .project/CHARTER.md:17,29; .project/SYNTHESIS.md:14,81; .project/ROADMAP.md:206-225; .project/intent/INTENT.md:62-75. No affected home inspected or permission changes executed.
- **Research**: Focused local source check: read installed chmod(1) for directory/file rights and file_inherit,directory_inherit; searched existing research and program ACL policy. No external research needed for documented mechanism; application-specific copy/move behavior remains untested.
- **Confidence**: medium
- **Unresolved**: Scope of administrator access (selected files/work folder versus whole home), effective process identity, existing modes/ACLs, and copy/move tool behavior remain unspecified; recommendation is not an approved implementation design.
- **Next owner**: gsd-path-define
- **Target artifact**: .project/CHARTER.md
- **Follow-up**: required

## Disposition X001 — 2026-11-10

- **Answer**: A001
- **Status**: applied
- **Owner**: gsd-path-define
- **Artifact**: .project/CHARTER.md
- **Evidence**: CHARTER.md Corrections: approved Doplnění A001 — pracovní soubory mezi účty; owner selected Pracovní složky (recommended), specified drag&drop copy or shared/link behavior, and approved Schválit doplnění (recommended). Records verbatim requests, two-account new-file readability/editability acceptance, unchanged home/secret protections and VM deferral. Symlink/ACL/shared-folder/mounted-volume mechanism remains RESEARCH; future roadmap assignment required at legal milestone boundary; M002 SC1-SC4 and INTENT remain unchanged; no host permission effects authorized.
