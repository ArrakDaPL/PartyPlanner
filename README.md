# PartyPlanner for WoW Forever

Enable PartyPlanner and type `/pp` to open it. Inside a recognized dungeon, `/pp` opens that dungeon's party wish summary, even if you disabled its automatic popup. Use `/pp loot` to open the loot browser from anywhere. Party members need PartyPlanner for automatic wish sync. The add-on includes its loot catalog and runs on its own.

The dungeon page groups cards by their starting level. Use the 10–30, 30–50, and 50–60 buttons to switch ranges. Each card shows its level range and an icon for each boss with known group wishes or manual requests. Hover over a boss to see the drops and requesters. Partial sync counts show how many party lists have arrived. Click a card to browse the dungeon's loot.

If party wishes do not appear, run `/pp sync` to print local diagnostics and request fresh lists. Run it again after a few seconds to see whether the send and receive counters changed. Both players should use the same build.

## Catalog provenance

`LootData.lua` contains the dungeon loot records from Forever Dungeon Journal 3.0.1. It includes shared items under each encounter that drops them, plus trash and recipe rows represented in the source. The import retains the original dungeon and encounter keys used for saved wishes.

To refresh the data, run this command from PartyPlanner using Lua 5.1 or newer. The source add-on can be disabled in WoW during this operation.

```sh
lua ImportLoot.lua "../ForeverDungeonJournal" > LootData.lua
```

Use a shell that writes UTF-8 when redirecting output. After regenerating, check the journal version in the generated header and update the importer if the source data layout changed.

The catalog follows the source's dungeon tables. It has no additional loot pools for difficulties the source combines. When shared instance IDs cannot be resolved using the client map or subzone, the affected wing is available in the manual browser.
