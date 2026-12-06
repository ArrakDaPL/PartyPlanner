# PartyPlanner data sources

## Catalog provenance

`LootData.lua` contains the dungeon loot records from Forever Dungeon Journal 3.0.1 by Exehn ([project page](https://www.curseforge.com/wow/addons/dungeonjournal)). It includes shared items under each encounter that drops them, plus trash and recipe rows represented in the source. The import retains the original dungeon and encounter keys used for saved wishes.

To refresh the data, run this command from PartyPlanner using Lua 5.1 or newer. The source add-on can be disabled in WoW during this operation.

```sh
lua ImportLoot.lua "../ForeverDungeonJournal" > LootData.lua
```

Use a shell that writes UTF-8 when redirecting output. After regenerating, check the journal version in the generated header and update the importer if the source data layout changed.

The catalog follows the source's dungeon tables. It has no additional loot pools for difficulties the source combines. When shared instance IDs cannot be resolved using the client map or subzone, the affected wing is available in the manual browser.

### Supplementary loot

`AdditionalLoot.lua` contains selected drop mappings from the reviewed Forever JSON. The added records use PartyPlanner's existing dungeon and encounter names and use only item IDs, names, and slot/category labels. Most additions were checked against the same source encounter in the installed AtlasLoot Classic Forever 1.6.0. AtlasLoot was a comparison reference. The three Shaper's Terrace quest drops were checked against independent item or dungeon listings.

- **AllTheThings WoW Addon** supplies rows marked `ATT` under the [MIT license](https://github.com/ATTWoWAddon/AllTheThings/blob/master/LICENSE). The copyright and permission notice are included in `AdditionalLoot.lua`. [Forever dungeon data](https://github.com/ATTWoWAddon/AllTheThings/blob/5de8aad520d4d6308f5ca9991743b171395df7bd/db/Camelot/Categories/Instances.lua)
- **Efficient Games / EG Link** supplies observed drops marked `EG` under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Selected observations were deduplicated, matched to PartyPlanner encounters, and converted to Lua. [EG Link WoW Forever data](https://github.com/JIVESCORP/eg-link-output-wowf/tree/0b2a341c4e28f2a8a1e1bced558f52327f9ed82c/data/wowf)
- **Wowhead** corroborates the individual item and source for [Freya's Sigil](https://www.wowhead.com/forever/item=272028/freyas-sigil).

