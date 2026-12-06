--[=[
MIT License

Copyright (c) 2026 AllTheThings WoW Addon

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]=]
-- Selected loot mappings from the reviewed PartyPlanner Forever JSON.
-- AtlasLoot Classic Forever 1.6.0 was consulted to corroborate drop facts.
-- ATT = AllTheThings (MIT). EG = Efficient Games / EG Link (CC BY 4.0).
-- Source notices and revisions are in README.md. Only factual fields are included.
local _, PP = ...
PP.additionalLoot = {
    ["Blackrock Depths"] = {
        ["Emperor Dagran Thaurissan"] = {
            {12033, "Thaurissan Family Jewels", "Other"}, -- ATT
        },
        ["Fineous Darkvire"] = {
            {11840, "Master Builder's Shirt", "Shirt"}, -- ATT
        },
        ["High Interrogator Gerstahn"] = {
            {11140, "Prison Cell Key", "Other"}, -- ATT
        },
        ["Lord Incendius"] = {
            {19268, "Ace of Elementals", "Quest Item"}, -- ATT
        },
        ["Trash Drops"] = {
            {15770, "Pattern: Black Dragonscale Shoulders", "Recipe"}, -- ATT
            {15781, "Pattern: Black Dragonscale Leggings", "Recipe"}, -- ATT
            {251467, "Plans: Thorium Poleaxe", "Recipe"}, -- ATT
        },
    },
    ["Dire Maul: East"] = {
        ["Hydrospawn"] = {
            {19268, "Ace of Elementals", "Quest Item"}, -- ATT
        },
        ["Pusillin"] = {
            {18249, "Crescent Key", "Other"}, -- ATT
        },
        ["Trash Drops"] = {
            {18332, "Libram of Rapidity", "Recipe"}, -- EG
            {18333, "Libram of Focus", "Recipe"}, -- EG
        },
    },
    ["Dire Maul: North"] = {
        ["Guard Mol'dar"] = {
            {18268, "Gordok Inner Door Key", "Other"}, -- ATT
        },
        ["King Gordok"] = {
            {18780, "Top Half of Advanced Armorsmithing: Volume I", "Quest Item"}, -- ATT
            {19258, "Ace of Warlords", "Quest Item"}, -- ATT
        },
    },
    ["Excavation Site: Wetlands"] = {
        ["Relic Guardian"] = {
            {270865, "Titan Relic", "Quest Item"}, -- ATT
        },
    },
    ["Gnomeregan"] = {
        ["Electrocutioner 6000"] = {
            {6893, "Workshop Key", "Other"}, -- ATT
        },
        ["Trash Drops"] = {
            {9279, "White Punch Card", "Quest Item"}, -- ATT
            {9280, "Yellow Punch Card", "Quest Item"}, -- ATT
            {9281, "Red Punch Card", "Quest Item"}, -- ATT
            {9282, "Blue Punch Card", "Quest Item"}, -- ATT
            {9308, "Grime-Encrusted Object", "Quest Item"}, -- EG
            {9316, "Prismatic Punch Card", "Quest Item"}, -- ATT
            {9326, "Grime-Encrusted Ring", "Quest Item"}, -- EG
        },
    },
    ["Lower Blackrock Spire"] = {
        ["Highlord Omokk"] = {
            {12534, "Omokk's Head", "Quest Item"}, -- ATT
        },
        ["Overlord Wyrmthalak"] = {
            {12780, "General Drakkisath's Command", "Quest Item"}, -- ATT
        },
        ["Quartermaster Zigris"] = {
            {13247, "Quartermaster Zigris' Footlocker", "Other"}, -- ATT
        },
        ["Trash Drops"] = {
            {9214, "Grimoire of Inferno", "Recipe"}, -- ATT
            {12219, "Unadorned Seal of Ascension", "Quest Item"}, -- ATT
            {13494, "Recipe: Greater Fire Protection Potion", "Recipe"}, -- ATT
            {15749, "Pattern: Volcanic Breastplate", "Recipe"}, -- ATT
            {16673, "Cord of Elements", "Waist, Mail"}, -- EG
        },
        ["Urok Doomhowl"] = {
            {18784, "Top Half of Advanced Armorsmithing: Volume III", "Quest Item"}, -- ATT
        },
    },
    ["Scarlet Monastery: Armory"] = {
        ["Trash Drops"] = {
            {23192, "Tabard of the Scarlet Crusade", "Tabard"}, -- ATT
        },
    },
    ["Scholomance"] = {
        ["Darkmaster Gandling"] = {
            {19276, "Ace of Portals", "Quest Item"}, -- ATT
        },
        ["Jandice Barov"] = {
            {13523, "Blood of Innocents", "Quest Item"}, -- ATT
        },
        ["Ras Frostwhisper"] = {
            {273125, "Lich's Index Finger", "Other"}, -- ATT
        },
        ["Rattlegore"] = {
            {13873, "Viewing Room Key", "Other"}, -- ATT
            {18782, "Top Half of Advanced Armorsmithing: Volume II", "Quest Item"}, -- ATT
        },
        ["Trash Drops"] = {
            {12840, "Minion's Scourgestone", "Quest Item"}, -- EG
            {12841, "Invader's Scourgestone", "Quest Item"}, -- EG
            {12843, "Corruptor's Scourgestone", "Quest Item"}, -- ATT
            {13920, "Healthy Dragon Scale", "Quest Item"}, -- EG
            {249523, "Formula: Enchant 2H Weapon - Strength", "Recipe"}, -- ATT
        },
        ["Vectus"] = {
            {273130, "Undeath Engine", "Other"}, -- ATT
        },
    },
    ["Shaper's Terrace"] = {
        ["Direhorn Matriarch"] = {
            {285951, "Direhorn Matriarch's Heart", "Quest Item"}, -- ATT
        },
        ["Nanaya"] = {
            {272028, "Freya's Sigil", "Quest Item"}, -- WOWHEAD
            {285952, "Stone Heart of the Watcher", "Quest Item"}, -- ATT
        },
    },
    ["Stratholme: Living"] = {
        ["Archivist Galford"] = {
            {12811, "Righteous Orb", "Crafting Reagent"}, -- EG
            {22897, "Tome of Conjure Food VII", "Recipe"}, -- ATT
        },
        ["Balnazzar"] = {
            {13250, "Head of Balnazzar", "Quest Item"}, -- ATT
        },
        ["Trash Drops"] = {
            {14495, "Pattern: Ghostweave Pants", "Recipe"}, -- ATT
        },
    },
    ["Stratholme: Undead"] = {
        ["Baroness Anastari"] = {
            {273131, "Bottled Screams", "Other"}, -- ATT
        },
        ["Magistrate Barthilas"] = {
            {12382, "Key to the City", "Other"}, -- ATT
        },
        ["Maleki the Pallid"] = {
            {13509, "Clutch of Foresight", "Other"}, -- ATT
        },
        ["Trash Drops"] = {
            {12841, "Invader's Scourgestone", "Quest Item"}, -- EG
        },
    },
    ["The Deadmines"] = {
        ["Cookie"] = {
            {8490, "Cat Carrier (Siamese)", "Other"}, -- ATT
        },
        ["Sneed"] = {
            {285292, "Dull Sawblade", "Thrown, Thrown"}, -- EG
        },
    },
    ["The Drowned City"] = {
        ["Captain Dreadrise"] = {
            {274603, "Dreadfrost Saber", "Main Hand, Sword"}, -- ATT
            {274604, "Frosty Blunderbuss", "Ranged, Gun"}, -- ATT
            {274605, "Briny Sash", "Waist, Cloth"}, -- ATT
        },
        ["Deathless Marrow"] = {
            {274606, "Bloodspine Staff", "Two-Hand, Staff"}, -- ATT
            {274607, "Viscera Spaulders", "Shoulder, Mail"}, -- ATT
            {274614, "Knucklebone Ring", "Finger"}, -- ATT
        },
        ["Min'loth the Serpent"] = {
            {274608, "Maw of Min'loth", "Off Hand, Shield"}, -- ATT
            {274609, "Serpentbane Crown", "Head, Mail"}, -- ATT
            {274610, "Ritual-Binder's Gloves", "Hands, Leather"}, -- ATT
        },
        ["Var'Taka"] = {
            {274601, "Harpoon of Command", "Two-Hand, Polearm"}, -- ATT
            {274602, "Brinebelly Leggings", "Legs, Leather"}, -- ATT
            {274613, "Priestess Cloak", "Back, Cloth"}, -- ATT
        },
        ["Zul'Alai"] = {
            {274598, "Bloodslash Axe", "One-Hand, Axe"}, -- ATT
            {274599, "Oathbound Bracers", "Wrist, Leather"}, -- ATT
            {274600, "Berserker Shackles", "Wrist, Mail"}, -- ATT
        },
    },
    ["Uldaman"] = {
        ["Grimlok"] = {
            {7670, "Shattered Necklace Sapphire", "Quest Item"}, -- ATT
        },
        ["Obsidian Sentinel"] = {
            {8053, "Obsidian Power Source", "Quest Item"}, -- ATT
        },
        ["Revelosh"] = {
            {7741, "The Shaft of Tsol", "Quest Item"}, -- ATT
        },
        ["Trash Drops"] = {
            {7666, "Shattered Necklace", "Quest Item"}, -- EG
        },
    },
    ["Upper Blackrock Spire"] = {
        ["Goraluk Anvilcrack"] = {
            {18779, "Bottom Half of Advanced Armorsmithing: Volume I", "Quest Item"}, -- ATT
        },
        ["Pyroguard Emberseer"] = {
            {23320, "Tablet of Flame Shock VI", "Recipe"}, -- ATT
        },
        ["The Beast"] = {
            {19227, "Ace of Beasts", "Quest Item"}, -- ATT
            {24101, "Book of Ferocious Bite V", "Recipe"}, -- ATT
        },
        ["Trash Drops"] = {
            {24102, "Manual of Eviscerate IX", "Recipe"}, -- ATT
        },
    },
    ["Zul'Farrak"] = {
        ["Chief Ukorz Sandscalp"] = {
            {274655, "Peacekeeper Wand", "Ranged, Wand"}, -- EG
        },
        ["Hydromancer Velratha"] = {
            {9234, "Tiara of the Deep", "Quest Item"}, -- ATT
            {10661, "Second Mosh'aru Tablet", "Quest Item"}, -- ATT
        },
        ["Nekrum Gutchewer"] = {
            {9471, "Nekrum's Medallion", "Quest Item"}, -- ATT
        },
        ["Theka the Martyr"] = {
            {10660, "First Mosh'aru Tablet", "Quest Item"}, -- ATT
        },
    },
}
