# Workspace setup and release-readiness checklist

Updated: 2026-12-13
Projects: LibTimsUtilities, InventoryCompanion, AutoNomNom

This is the cross-project checklist, not approval to implement, stage or publish.
Checked items have been verified; unchecked items are outstanding, not failures.
Keep each project's specifications, plans, review evidence and release records in
its own repository. Link to them here rather than copying their requirements.

## Session handoff - 2026-12-13

### Start here

1. Open the [multi-root workspace](<C:/git/InventoryCompanion-Libraries.code-workspace>)
   and confirm the three expected roots and Source Control state. Opening it does
   not itself implement, publish or change the addons.
2. Read this handoff and checklist, then the
   [project processes](../InventoryCompanion_DEV/Project/Processes/README.md),
   [feature process](../InventoryCompanion_DEV/Project/Processes/FeatureDevelopment.md)
   and each affected project's applicable instructions. Recheck Git status and
   the actual workspace before acting; this is a dated snapshot.
3. Continue the Debug Panel implementation planning for LibTimsUtilities using
   the reviewed IC panel behavior as its UX baseline. Keep the shared-docs
   repository idea separate; it is not a prerequisite for the panel or TTC work.
   The intended final sequence is: implement the panel in the library, then use
   it to finish TTC acceptance recorded in the TTC wash-up. Preserve all
   independent review, approval, GO-to-code and in-game acceptance gates.

### Why the workspace exists

Tim wants a separately published reusable ESO library containing **both** the
actual generic utilities and a Debug Panel, with InventoryCompanion (IC) and
AutoNomNom as real consumers. He chose the name `LibTimsUtilities`.
The original copied [IC Utils.lua](../InventoryCompanion_DEV/Core/Utils.lua)
is intentionally portable by changing its single namespace-binding line;
all consuming addons have `accountWide.debugEnabled`. A comment-only header
was added to protect this contract. The future library instance binding replaces
copying/renaming the file, but must preserve utility behavior and isolation.

The library is to supply generic per-consumer utilities, window/log presentation,
registered buttons/dropdown actions, warning/confirmation and guide controls.
Consumers supply labels, information, callbacks, eligibility and actual tests;
warning actions show red information and require confirmation. Selection does
not execute, existing confirmation dialogs must not double-prompt, and existing
test runners should register as actions rather than be rewritten into a new
universal test framework. Per-consumer throttling, capture, messages, windows,
actions and guides must not leak between addons. Do not intercept global chat or
HUD functions, or put IC/TTC/food-specific logic in the generic library.

Each addon owns its settings schema, diagnostic history, test execution,
snapshot/restore validation and recovery policy. Exact registration, async
completion, guide and optional provider APIs are **proposals**, not approvals;
see the [library plan](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Current Plans/SharedUtilities/002 SharedUtilities - Implementation Plan.md>).
AutoNomNom is a second target consumer, not permission to migrate it now.
The proposed `ESOAddonDevelopment` project is a maintainer-side coordination
space with one master TODO list and Tim's release mechanisms. Detailed
specifications, plans, reviews and evidence stay in the projects receiving the
work. The central TODO may link outward to those project plans; addon
contributors do not need the central repository, its TODO list or its release
mechanisms. TODO IDs use affected-project prefixes and a global sequence, e.g.
`ICLIB001` followed by `LIB002`; AutoNomNom's prefix remains undecided.

Q1 selects owner `timparr`, public visibility and the MIT license for original
work across the project repositories. Preserve third-party terms. ESOUI does not
specify a required license type; ZOS Add-on Terms still restrict ESO add-on use
and distribution and require an add-on disclaimer. Repository creation and
license-file changes remain behind the feature approval and implementation
gates.

### Project and Git state at handoff

- **IC:** `InventoryCompanion_DEV`, checked-out branch `feature/debug-panel`,
  HEAD `3594eec8` (`Checkpoint TTC integration and pause acceptance for Debug
  Panel`). The `feature/ttc-integration` ref also points to this commit; the
  checkpoint descends from `main` at `d18f7faa`. Tim reports this work is on a
  branch-of-a-branch from `main`. Do not switch, rebase or otherwise alter the
  branch structure without approval.
  Worktree has uncommitted panel docs/TODO/template changes, a new workspace file,
  and the Utils portability comment. The utility's executable code was verified
  unchanged. Do not discard or commit these changes without authorization.
- **Library:** sibling `LibTimsUtilities`, separate local Git repository on
  `main`, no commits or configured remote; scaffold files are untracked. There is
  no runtime Lua, ESO manifest, published library, chosen license or verified
  public name availability yet. The folder was renamed from `LibAddonUtils`;
  current workspace/document references use the selected name.
- **AutoNomNom:** sibling installed addon folder, not currently a Git repository.
  Its manifest already loads its own shorter Utils copy and unit-test file; its
  main module has separate message helpers and `accountWide.debugEnabled`.
  Its test safety and release baseline have not been established. Do not modify
  or run tests against live state without the applicable approvals and safeguards.
- No remote was created, consumer manifest changed, addon code moved, library
  implementation written, release staged or publication performed in this setup.

### IC Debug Panel and review state

The [IC spec](<../InventoryCompanion_DEV/Project/DevDocs/Work In Progress/DebugPanel/001 DebugPanel - Specification.md>),
its [adapter plan](<../InventoryCompanion_DEV/Project/DevDocs/Work In Progress/DebugPanel/002 DebugPanel - Implementation Plan.md>)
and [wash-up](<../InventoryCompanion_DEV/Project/DevDocs/Work In Progress/DebugPanel/003 DebugPanel - Post-Implementation Wash-Up.md>)
are the authoritative feature documents. Tim confirms the settled Debug Panel
specification was reviewed and passed. The recorded R1 review is complete:
DP1 raw recovery ordering, DP2 `/ictransferstatus` and DP3 diagnostic output
routing were corrected and independently closed; DP4 remains a technical
compatibility verification gate. **Do not re-review unchanged R1.** The current
documents separately mark the R2 shared-library dependency, ownership and
multi-consumer isolation amendment as pending review/approval; reconcile that
record before treating R2 as approved. The adapter plan is at implementation
planning, but its independent plan review/approval and separate GO-to-code gate
remain distinct.
The [implementation-plan template](../InventoryCompanion_DEV/Project/Processes/Templates/ImplementationPlan.md)
records this no-routine-re-review rule.

Settled IC behavior includes a movable debug panel with four uses: guided
walkthroughs, quick setup, permanent test launchers and a log viewer. Debug Key
only opens/closes; Start/Next/Cancel control a guide. In compact mode, a one-line
instruction with Next/Expand/Close is retained and full text also goes to chat,
never HUD. Other mutable actions are hidden and blocked during a guide. Cancel
restores and leaves the panel open; Close waits for successful cleanup before
hiding. See the spec for full catalog, mockups and acceptance criteria.

Both manual and automatic snapshots cover all IC account/character settings
profiles through one capture helper, excluding diagnostic/runtime and snapshot
records; they remain independent. Warn that unrelated edits during a walkthrough
are rolled back. Persisted active walkthroughs must restore validated raw data
before normal settings preparation/migration/ZOS constructors, and never resume
the test automatically. Actual implementation, complete older-reader coverage,
real reload recovery and UAT are still pending.

Two **synthetic Lua 5.1 planning checks** passed: the unchanged schema-17 TTC
checkpoint reader preserved the proposed root metadata, and the actual
`v1.10.0` tagged schema-16 reader rejected a synthetic schema-17 tree without
mutation. These are limited reader checks, not proof of completed snapshot
implementation, full compatibility, UAT or real SavedVariables migration.

### TTC and release boundaries

TTC is checkpointed but not accepted. The
[TTC wash-up](<../InventoryCompanion_DEV/Project/DevDocs/Work In Progress/TTCIntegration/003 TTCIntegration - Post-Implementation Wash-Up.md>)
retains W9 (guided Craft Bag withdrawal detection/instructions) and W10
(diagnostic warning-count failure); do not quietly fix or mark them passed as
part of the library scaffold. A real older-schema SavedVariables migration test
remains an IC release requirement.

IC's existing [release process](../InventoryCompanion_DEV/Project/Processes/Release.md)
has separate discussion, UAT, staging and publication gates. The library must
be independently versioned and published before any consumer release requires
it. AutoNomNom needs its own approved release/baseline process. No release is
authorized by this handoff. Never run IC's identity-changing staging script on
either other project; never touch live SavedVariables or inventory in offline
tests. Use Lua 5.1 (`lupa.lua51`) for ESO offline tests.

### Evidence and immediate next steps

- The VS Code CLI accepted the request to open the multi-root workspace.
  Problems reported no diagnostics in the inspected files, but the three roots
  and Source Control repository separation have not been visually confirmed.
- No library runtime implementation, library test suite, GUI UAT, release package
  or publication has been performed. The shared project-guidance spec/plan drafted
  in this repository is a separate proposal, not a prerequisite or a replacement
  for the Debug Panel implementation plan. Tim selected `ESOAddonDevelopment` as
  its name and `C:\git\ESOAddonDevelopment` as its proposed local path; neither
  folder nor repository has been created.
- Next: continue the library Debug Panel implementation plan and its applicable
  reviews/approvals. After the panel is available and the required checks pass,
  use it as the final step to resume TTC acceptance, resolve/record wash-up W9/W10
  as appropriate, and obtain explicit TTC acceptance. Do not claim acceptance
  before actual approved checks.
- Communicate conversationally, avoid question panels, and do not infer a GO
  from a question or a request to discuss. Verify actual changes and preserve
  each repository's uncommitted work.

## 1. Workspace and repositories

- [x] Create the [multi-root VS Code workspace](<C:/git/InventoryCompanion-Libraries.code-workspace>)
  containing InventoryCompanion DEV, LibTimsUtilities and AutoNomNom.
- [x] Create the separate local LibTimsUtilities Git repository on `main`.
- [x] Add library contributor guidance and Lua 5.1 editor configuration.
- [x] Verify workspace folder paths, editor JSON and new document links.
- [ ] Confirm in VS Code that all three workspace roots appear, Lua
  diagnostics resolve the ESO APIs, and Source Control distinguishes repositories.
- [ ] Back up the current AutoNomNom source, then initialize its own repository
  and preserve an agreed baseline. It is currently a folder, not a Git repository.
  Do not assume its installed files exactly match its last published release.
- [x] Agree the library name: `LibTimsUtilities`; rename the local folder,
  workspace entry and planned API/manifest references consistently.
- [ ] Agree the library license and verify public name availability before
  creating public listings.
- [ ] Agree repository names/visibility and authorize creation/configuration of
  missing GitHub remotes. Do not change IC's existing remote implicitly.
- [ ] Review exclusions so SavedVariables, credentials, generated API stubs,
  private backups and local environments cannot enter commits or release ZIPs.
- [ ] Commit and, when authorized, push the setup/baselines separately in each
  repository. No cross-project atomic commit is possible.
- [ ] Make developer setup reproducible from fresh clones: document sibling paths,
  test prerequisites and ESO API stubs; remove any reliance on uncommitted local
  files. Give library/AutoNomNom durable project process documents or an explicit
  maintained shared-process source before their independent public releases.

## 2. Agree ownership, interfaces and approvals

- [x] Create the [library specification](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Current Plans/SharedUtilities/001 SharedUtilities - Specification.md>),
  [plan](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Current Plans/SharedUtilities/002 SharedUtilities - Implementation Plan.md>)
  and [wash-up](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Current Plans/SharedUtilities/003 SharedUtilities - Post-Implementation Wash-Up.md>).
- [x] Amend the [IC spec](<../InventoryCompanion_DEV/Project/DevDocs/Work In Progress/DebugPanel/001 DebugPanel - Specification.md>)
  and [IC plan](<../InventoryCompanion_DEV/Project/DevDocs/Work In Progress/DebugPanel/002 DebugPanel - Implementation Plan.md>)
  for shared-library ownership and dependencies.
- [x] Preserve the completed IC R1 review; explicitly reopen only R2 library
  ownership/dependency/isolation requirements.
- [ ] Settle the minimal instance API: utility binding; button/dropdown registration;
  information, warning and eligibility fields; output and completion callbacks;
  confirmation ownership; cancellation/stale callbacks; guide lifecycle.
- [ ] Settle optional history, window-state and settings-action provider contracts.
  Consumers own their saved-data validation, snapshots and recovery policies.
- [ ] Independently review the new library requirements and affected IC R2
  requirements, resolve findings and obtain explicit spec approval.
- [ ] Independently review the library and IC adapter plans, resolve findings,
  obtain plan approvals and separate GO-to-code approvals.
- [ ] Create/discuss AutoNomNom's own migration documents and obtain the applicable
  independent reviews, approvals and GO before changing its runtime.

## 3. Implement and verify the shared library

- [ ] Extract the actual generic utility implementation, preserving existing
  behavior and the `accountWide.debugEnabled` contract.
- [ ] Give every consumer its own cached identity, limiter, synthetic capture,
  messages, window state, action locks and walkthrough state.
- [ ] Implement the reusable panel and registration API without knowledge of IC
  rules, TTC, banking, food automation or either consumer's saved-data schema.
- [ ] Implement generic output callbacks; do not intercept global chat/HUD output
  or add panel-specific dependencies inside the utility module.
- [ ] Add the library manifest/version and correct XML/Lua load order only when
  runtime files exist. The current scaffold is not a loadable ESO addon.
- [ ] Test standalone load and two synthetic consumers, including overlapping
  action IDs, warnings/confirmation, asynchronous completion/cancellation,
  missing optional capabilities and failure reporting.
- [ ] Run Lua 5.1 utility regressions and document the repeatable test command.
- [ ] Complete independent code review/finding closure and approved in-game UI
  checks; retain actual evidence and explicit acceptance.
- [ ] Document the public API, compatibility policy, minimum supported runtime,
  consumer setup and a minimal registration example.

## 4. Migrate InventoryCompanion

- [ ] Add the tested minimum library dependency and instance binding; adapt the
  offline runner before retiring the local utility runtime copy.
- [ ] Register IC's existing permanent tests, dropdown tools, quick fixes and TTC
  guide; keep test execution and diagnostic storage in IC.
- [ ] Supply IC's settings/window/history providers and validated whole-settings
  snapshots/recovery. Prove raw interrupted recovery precedes normal preparation.
- [ ] Preserve DEV/release identities and saved globals without a runtime DEV flag
  or another casual schema bump.
- [ ] Verify the [IC AC1-AC11 and R2 requirements](<../InventoryCompanion_DEV/Project/DevDocs/Work In Progress/DebugPanel/001 DebugPanel - Specification.md>),
  existing utility behavior, unrelated gameplay messages and optional integrations.
- [ ] Complete code review, approved UAT and explicit Debug Panel acceptance;
  update user documents and close out its wash-up.
- [ ] Resume the separately paused [TTC work](<../InventoryCompanion_DEV/Project/DevDocs/Work In Progress/TTCIntegration/003 TTCIntegration - Post-Implementation Wash-Up.md>).
  Resolve its outstanding W9/W10 work and acceptance before claiming TTC is ready.
- [ ] Retain real older-schema migration testing as a release obligation;
  synthetic snapshot/reader checks do not replace it.

## 5. Migrate AutoNomNom

- [ ] Inspect its actual messaging, test entry points, fixtures, cleanup and
  saved-data lifecycle. Its copied utilities and test format differ from IC's.
- [ ] Establish safe synthetic tests before exposing any existing suite through
  the panel; do not assume current tests restore live state safely.
- [ ] Bind a library instance and declare its tested minimum dependency.
- [ ] Replace its utility copy and adapt its message helpers explicitly; preserve
  food/drink automation, warnings and account/character settings.
- [ ] Register the agreed tests/actions and implement only the optional providers
  AutoNomNom needs. Do not add IC-specific capabilities merely for symmetry.
- [ ] Complete focused regressions, independent review/finding closure, approved
  gameplay checks and explicit migration acceptance.
- [ ] Update AutoNomNom's README/changelog, dependency instructions and test access.

## 6. Establish release tooling for each project

Each project needs its own version, candidate identity, package and release
records. The library version is not tied to either consumer's version.

- [ ] **Library:** establish its manifest/version policy, BBCode publishing
  documents, candidate review, staging/package verification, ZIP archive/hash
  records, release tags and authorized ESOUI/GitHub publication targets.
- [ ] **InventoryCompanion:** follow the existing [release process](../InventoryCompanion_DEV/Project/Processes/Release.md).
  Verify its packager handles the new manifest dependency and binding, excludes
  workspace/library source and preserves DEV/release identity conversion.
- [ ] **AutoNomNom:** establish an approved project-specific release checklist
  and packaging/staging workflow; reconcile manifest/runtime version metadata
  against the agreed published baseline before recommending a release version.
- [ ] For library/AutoNomNom, adopt the reusable review standards and define
  project-appropriate backup, UAT, package, upload and closeout steps. Do not
  blindly run IC's identity-changing Stage script against another project.
- [ ] Define how the single installed library is tested alongside IC DEV/release
  and AutoNomNom without overwriting an unbacked-up published library.
- [ ] Define safe rollback to known-compatible library/consumer versions and
  settings. Back up/hash-verify real settings before approved migration tests;
  replace saved files only while safely logged out.
- [ ] Run an approved candidate matrix: library alone; IC plus library;
  AutoNomNom plus library; both consumers plus library; missing/too-old library;
  supported older consumer versions with the new library.
- [ ] Record tested library/consumer versions together, even though each project
  is released independently. A later breaking library change needs an explicit
  compatibility/deprecation plan.

## 7. Release order and completion

These are future approval gates, not actions authorized by creating this checklist.

- [ ] Agree each release scope/version from its actual changes and prepare/review
  publishing documents. Keep unperformed review criteria PENDING.
- [ ] Obtain each project's required UAT/staging approvals, verify backups, run
  actual approved checks and freeze verified candidate packages/hashes.
- [ ] Obtain final approval for each exact package and publication target.
- [ ] Publish the verified library first and confirm its intended version is
  accepted before publishing consumers that require it.
- [ ] Publish InventoryCompanion and AutoNomNom separately when each is ready;
  neither consumer must wait for the other once its library requirement is met.
- [ ] Complete each project's authorized publication closeout: final documents,
  retained exact ZIP/hash, release commit, annotated tag and approved push.
- [ ] Publish the exact ZIP on its matching GitHub Release when authorized and
  verify the downloaded asset's SHA-256. Track all three closeouts independently.
- [ ] Update this checklist with evidence links and archive completed planning
  according to each project's process.

## Current checkpoint

Local workspace/library scaffolding and draft planning exist. No library runtime
has been implemented or published; neither consumer has been migrated. AutoNomNom
is not yet a Git repository. This document does not start a release or authorize
remote creation, code migration, live-data mutation, staging or publication.
