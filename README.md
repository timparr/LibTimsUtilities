# LibTimsUtilities

A standalone ESO utility and debug-panel library in development.
Initial consumers: **InventoryCompanion** and **AutoNomNom**.

## Current state

Project scaffolding and specification/planning only. No library runtime or ESO
manifest exists yet, and neither consumer has acquired a new dependency.
Do not install or publish this folder as a working library.

- [Specification](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Current Plans/SharedUtilities/001 SharedUtilities - Specification.md>)
- [Implementation plan](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Current Plans/SharedUtilities/002 SharedUtilities - Implementation Plan.md>)
- [Post-implementation record](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Current Plans/SharedUtilities/003 SharedUtilities - Post-Implementation Wash-Up.md>)
- [Contributor rules](AGENTS.md)
- [Workspace setup and release-readiness checklist](WorkspaceChecklist.md)

## Development layout

Keep this repository beside `InventoryCompanion_DEV` and `AutoNomNom`.
Open [the multi-root workspace](<C:/git/InventoryCompanion-Libraries.code-workspace>)
to work with all three. AutoNomNom is included for compatibility planning;
its migration is a separately approved consumer task.

Planned ownership:

| Library | Consumer addon |
|---|---|
| Existing generic utility functions, with per-consumer state | Addon identity and standard debug flag |
| Panel layout, messages and action/guide presentation | Registered labels, callbacks, eligibility and warnings |
| Confirmation and action lifecycle mechanics | Real test execution, fixtures and cleanup |
| Optional history/settings interfaces | Saved-data validation, snapshots and recovery policies |

The proposed registration API is not implemented or stable. Existing test runners
can register as actions; consumers need not rewrite their tests into a new framework.

The intended distribution is one separately versioned library addon and separate
consumer addons with explicit minimum-version dependencies. No remote repository,
license, release version or publication has been created by this setup.
