# PartyPlanner for WoW Forever

Enable PartyPlanner and type `/pp` to open it. Dungeon-entry summaries reopen with `/pp`, and `/pp loot` opens the browser from anywhere. Party members need PartyPlanner for automatic wish sync. The add-on includes its loot catalog and runs on its own.

Click the dungeon selector to browse by starting-level bracket. Each dungeon shows its full level range. Click a boss heading in the loot browser or dungeon-entry summary to collapse or expand its drops.

If party wishes do not appear, run `/pp sync` to print local diagnostics and request fresh lists. Run it again after a few seconds to see whether the send and receive counters changed. Both players should use the same alpha build.

## Catalog provenance

`LootData.lua` contains the dungeon loot records from Forever Dungeon Journal 3.0.1. It includes shared items under each encounter that drops them, plus trash and recipe rows represented in the source. The import retains the original dungeon and encounter keys used for saved wishes.

To refresh the data, run this command from PartyPlanner using Lua 5.1 or newer. The source add-on can be disabled in WoW during this operation.

```sh
lua ImportLoot.lua "../ForeverDungeonJournal" > LootData.lua
```

Use a shell that writes UTF-8 when redirecting output. After regenerating, check the journal version in the generated header and update the importer if the source data layout changed.

The catalog follows the source's dungeon tables. It has no additional loot pools for difficulties the source combines. When shared instance IDs cannot be resolved using the client map or subzone, the affected wing is available in the manual browser.
