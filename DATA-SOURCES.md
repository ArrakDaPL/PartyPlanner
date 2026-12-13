# PartyPlanner data sources

`LootData.lua` bundles dungeon item IDs adapted from Sliccer and contributors' [AtlasLoot Classic Forever](https://www.curseforge.com/wow/addons/atlasloot-forever), installed version 1.6.1, project 1422985. The source file is `AtlasLootClassic_DungeonsAndRaids/data.lua`. AtlasLoot distributes this project under [GPL version 2](https://www.curseforge.com/wow/addons/atlasloot-forever/license). A copy of those terms is in `LICENSE-AtlasLoot.txt`.

PartyPlanner uses AtlasLoot's normal dungeon tables and adapts them to its encounter layout. It splits Stratholme into Living and Undead, lists shared trash and plans on both pages, and keeps existing PartyPlanner dungeon labels. The client supplies localized item names, slots and armor classes. English names from AtlasLoot's row comments cover uncached items. Existing NPC identifiers are reused for portraits when AtlasLoot omits the NPC identifier for a matching encounter.

`LegacyDropKeys.lua` contains compatibility aliases for old saved wishes and manual requests when an item can be matched to a single destination. Unmatched entries remain in the character's saved data.

These credits describe the current source tree. The published `v1.3.0` ZIP predates the AtlasLoot migration. [Historical v1.3.0 data credits](https://github.com/ArrakDaPL/PartyPlanner/blob/v1.3.0/DATA-SOURCES.md)

`RaidLoot.lua` uses the Forever raid tables from AtlasLoot Classic Forever 1.6.8 under GPL version 2. PartyPlanner uses Blizzard's raid names and group sizes. Onyxia Hide Backpack and creature identifiers used for portraits were cross-checked with the MIT-licensed AllTheThings dungeon and raid data. [Blizzard's Forever raid overview](https://worldofwarcraft.blizzard.com/en-us/news/24303009) · [AllTheThings](https://github.com/ATTWoWAddon/AllTheThings)

The combined PartyPlanner distribution follows GPL version 2. PartyPlanner's original code and documentation are also available under the MIT terms in `LICENSE`.
