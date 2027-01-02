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
The functions are in groups: `Messages`, `Text`, `Geometry`, `Interactions`,
`WorldMarkers` and `IconPicker`. `RegisterAddon`, `DisplayName`, `CreateTimer`, `ValuesEqual`,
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

### World markers

`WorldMarkers` draws markers at places in the world, and as pins on the map. They
show through walls, always face the camera, and hide in menus and at a bank.

```lua
local WorldMarkers = LibTimsUtilities.WorldMarkers
local set = WorldMarkers.CreateSet({
    visibleUpTo = 200, startFadingAt = 5, showTextWithin = 20, -- metres from the player
    growth = 50, textSize = 100, detailSize = 100,             -- percent
    showPins = true, minMapShare = 0.01,
})
local marker = set.AddMarker({
    look = WorldMarkers.Looks.Place,
    x = x, y = y, z = z, -- in cm, as GetUnitRawWorldPosition gives them
    color = { 1, 0.75, 0 }, hasPriority = true,
    text = "First line", detail = "Second line", -- either may be left out
})
```

- `Looks.Place` is a diamond, which can have text. `Looks.Dot` is a small dot, for
  when there are hundreds of them. It can't have text, and it doesn't grow.
- All options of a set are needed; `WorldMarkers.lua` says what each one does.
  `set.ChangeOptions(changes)` changes some of them, and `set.Show()`,
  `set.Hide()` and `set.Remove()` are for the whole set.
- `marker.Move(x, y, z)`, `marker.SetColor(color)`, `marker.SetText(text, detail)`,
  `marker.SetPriority(hasPriority)` and `marker.Remove()` change one marker.
- Where markers overlap, those with priority are on top, then place markers before
  dots, and then the nearer place marker.
- A marker belongs to the zone that the player was in when it was made. It isn't
  drawn elsewhere, and shows again when the player comes back. It can only be made
  once the player has arrived (`EVENT_PLAYER_ACTIVATED`), not while the game loads.
- Pins need LibMapPins, which is optional. `WorldMarkers.ArePinsPossible()` says
  whether it is there. Pins are switched on for a whole set, so use two sets if
  only some markers should have them.
- Without markers the library does nothing for this: no updates and no events.

The release suite includes synthetic duplicate, burst and destination checks.
The private tester can also run guided checks of actual chat and screen output;
those visual checks require a person's observations.

The library has no InventoryCompanion dependency. IC migration and a shared
debug panel are separate features. Release and consumer minimum-version
dependencies remain subject to their own approval and verification gates.
