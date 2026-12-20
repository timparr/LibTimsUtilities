# LibTimsUtilities

A standalone ESO utility library in development. Shared debug-panel work is
separate; no consumer has acquired a new dependency.

## Current state

The utility implementation is under development and has not been accepted
in-game or published. Version `0.1.0` is the agreed first-release candidate.

- [Specification](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Current Plans/UtilityLibrary/001 UtilityLibrary - Specification.md>)
- [Implementation plan](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Current Plans/UtilityLibrary/002 UtilityLibrary - Implementation Plan.md>)
- [Post-implementation record](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Current Plans/UtilityLibrary/003 UtilityLibrary - Post-Implementation Wash-Up.md>)
- [Contributor rules](AGENTS.md)
- [Workspace setup and release-readiness checklist](WorkspaceChecklist.md)

## Development layout

Keep this repository beside `InventoryCompanion` and `AutoNomNom`.
Open [the multi-root workspace](<C:/git/InventoryCompanion-Libraries.code-workspace>)
to work with all three. AutoNomNom is included for compatibility planning;
its migration is a separately approved consumer task.

Consumers register a friendly name and a debug-setting getter with
`RegisterAddon`, then pass the returned token to messaging calls. All
consumers share one message limiter; debug settings remain consumer-owned.
`GetRateLimitHitCount(token)` returns that registration's runtime count of
messages affected by the shared limiter. Synthetic captures do not increment it.
Formatting, geometry and markup helpers are called directly. The icon picker
takes a caller-provided anchor and title; timing contexts are independent.

The release suite includes synthetic duplicate, burst and destination checks.
The private tester can also run guided checks of actual chat and screen output;
those visual checks require a person's observations.

The library has no InventoryCompanion dependency. IC migration and a shared
debug panel are separate features. Release and consumer minimum-version
dependencies remain subject to their own approval and verification gates.
