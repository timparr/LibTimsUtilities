# LibTimsUtilities

A standalone ESO utility library. Shared debug-panel work and consumer
migrations are separate.

## Current state

The first release, 0.1.0, is published on ESOUI. See `LibTimsUtilities.txt` for
the checkout's version; consumer migrations have their own approval and
verification gates.

- [Specification](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Archived Plans/UtilityLibrary/001 UtilityLibrary - Specification.md>)
- [Implementation plan](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Archived Plans/UtilityLibrary/002 UtilityLibrary - Implementation Plan.md>)
- [Post-implementation record](<C:/git/ESOAddonDevelopment/AddOns/LibTimsUtilities/Archived Plans/UtilityLibrary/003 UtilityLibrary - Post-Implementation Wash-Up.md>)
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
The functions are in groups: `Messages`, `Text`, `Geometry`, `Interactions` and
`IconPicker`. `RegisterAddon`, `DisplayName`, `CreateTimer`, `ValuesEqual`,
`RegisterConfirmation`, `CreateRefreshQueue` and `MoveSelected` have no group. The names from before the groups still work
for now; `OldNames.lua` lists them. The icon picker takes a caller-provided anchor
and title; timing contexts are independent.

- `Text.Clean(text)` removes outer spaces and control characters, and
  `Text.Shorten(text, characterCount)` never cuts inside a UTF-8 character.
- `ValuesEqual(left, right)` compares values, and tables by their contents.
- `RegisterConfirmation(name, options)` registers a confirmation window;
  `Dialogs.lua` lists the options. The addon opens it with the game's own call.
- `Interactions.GetActive()` returns `Interactions.Bank`, `.Store`, `.Fence`,
  `.Inventory` or nil. More answers can come later, so compare with known ones.
- `CreateRefreshQueue(delayMs)` combines refreshes that are asked for shortly
  after each other: `queue.Request(name, run, stillNeeded)` and `queue.DropUnneeded()`.
- `Text.PrepareWildcards(patterns)` prepares patterns with "*" once, and
  `Text.MatchesWildcards(text, prepared)` checks a text against them.
- `MoveSelected(entries, selected, movement)` returns a list with the selected
  entries moved, and whether anything changed.
- `Geometry.SnapPanel(dropped, options)` returns where a dropped panel should
  land; `Geometry.lua` lists the options.

The release suite includes synthetic duplicate, burst and destination checks.
The private tester can also run guided checks of actual chat and screen output;
those visual checks require a person's observations.

The library has no InventoryCompanion dependency. IC migration and a shared
debug panel are separate features. Release and consumer minimum-version
dependencies remain subject to their own approval and verification gates.
