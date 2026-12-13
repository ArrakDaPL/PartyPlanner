local _, PP = ...

-- A deterministic wire ID based on the canonical key, independent of order or locale.
local function stableID(name)
    local value = 0
    for i = 1, #name do
        value = (value * 131.0 + name:byte(i)) % 2147483647
    end
    return string.format("%.0f", value)
end

PP.dungeons, PP.raids, PP.byName, PP.byID = {}, {}, {}, {}

local armor = { "Cloth", "Leather", "Mail", "Plate" }
local accessories = { INVTYPE_TRINKET = true, INVTYPE_FINGER = true, INVTYPE_NECK = true, INVTYPE_CLOAK = true }
local requestedItems = {}

function PP.LoadCatalog()
    for name, encounters in pairs(PP.lootData) do
        local level = encounters.level or ""
        local minimum = tonumber(level:match("^%d+"))
        local dungeon = {
            name = name, id = stableID(name), bosses = {}, drops = {},
            level = level, minimum = minimum, bracket = minimum and math.floor(minimum / 10) * 10,
            raidSize = encounters.raidSize,
        }
        for _, entry in ipairs(encounters) do
            local boss = { name = entry.name, npcID = entry.npcID, drops = {}, nonBoss = entry.nonBoss }
            local bossID = stableID(tostring(entry.npcID or "") .. "/" .. entry.name)
            for _, itemID in ipairs(entry.loot) do
                local key = bossID .. "." .. itemID
                if not dungeon.drops[key] then
                    local drop = { key = key, id = itemID, boss = boss }
                    dungeon.drops[key] = drop
                    boss.drops[#boss.drops + 1] = drop
                end
            end
            dungeon.bosses[#dungeon.bosses + 1] = boss
        end
        local catalog = dungeon.raidSize and PP.raids or PP.dungeons
        catalog[#catalog + 1] = dungeon
        PP.byName[name], PP.byID[dungeon.id] = dungeon, dungeon
    end
    table.sort(PP.dungeons, function(a, b)
        local first, second = a.minimum or math.huge, b.minimum or math.huge
        if first ~= second then return first < second end
        return a.name < b.name
    end)
    table.sort(PP.raids, function(a, b)
        return a.raidSize < b.raidSize or (a.raidSize == b.raidSize and a.name < b.name)
    end)
end

local instances = {
    [33] = "Shadowfang Keep", [34] = "The Stockade", [36] = "The Deadmines",
    [43] = "Wailing Caverns", [47] = "Razorfen Kraul", [48] = "Blackfathom Deeps",
    [70] = "Uldaman", [90] = "Gnomeregan", [109] = "Sunken Temple",
    [129] = "Razorfen Downs", [209] = "Zul'Farrak", [230] = "Blackrock Depths",
    [289] = "Scholomance", [349] = "Maraudon", [389] = "Ragefire Chasm",
    [2959] = "City of Dalaran", [2970] = "The Drowned City", [2974] = "Blackmaw Hold",
    [2994] = "Alcaz Prison", [2998] = "Excavation Site: Wetlands", [2999] = "Ruins of Lordaeron",
    [3001] = "Shaper's Terrace", [3039] = "Krol'dok Stronghold", [3065] = "Hall of Thanes",
}

local raidAliases = {
    ["The Barrow Deeps"] = "Barrow Deeps",
    ["Mount Hyjal"] = "Hyjal Summit",
    ["Onyxia’s Lair"] = "Onyxia's Lair",
}

local wingMaps = {
    [189] = {
        [302] = "Scarlet Monastery: Graveyard", [303] = "Scarlet Monastery: Library",
        [304] = "Scarlet Monastery: Armory", [305] = "Scarlet Monastery: Cathedral",
    },
    [329] = { [317] = "Stratholme: Living", [318] = "Stratholme: Undead" },
    [429] = {
        [235] = "Dire Maul: North", [236] = "Dire Maul: West", [237] = "Dire Maul: West",
        [238] = "Dire Maul: West", [239] = "Dire Maul: East", [240] = "Dire Maul: East",
    },
}

local spireZones = {
    ["Hordemar City"] = "Lower Blackrock Spire",
    ["Hall of Blackhand"] = "Upper Blackrock Spire",
    ["The Rookery"] = "Upper Blackrock Spire",
}

function PP.CurrentDungeon(instanceID, instanceName)
    local dungeon = PP.byName[instances[instanceID]] or PP.byName[instanceName] or PP.byName[raidAliases[instanceName]]
    if dungeon then return dungeon end
    local subzone = GetSubZoneText and GetSubZoneText()
    if instanceID == 229 then
        return PP.byName[spireZones[subzone]]
    end
    local wings = wingMaps[instanceID]
    if not wings then return end
    local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if mapID and wings[mapID] then return PP.byName[wings[mapID]] end
    for _, name in pairs(wings) do
        if subzone == name or (instanceID == 189 and subzone == name:match(": (.+)$")) then
            return PP.byName[name]
        end
    end
end

function PP.Item(drop)
    local getInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
    local name, link, _, _, _, _, subtype, _, equipLoc, icon, _, classID, subclassID = getInfo(drop.id)
    if not name and not requestedItems[drop.id] and C_Item and C_Item.RequestLoadItemDataByID then
        requestedItems[drop.id] = true
        C_Item.RequestLoadItemDataByID(drop.id)
    end
    if not classID then
        local getInstant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
        if getInstant then
            local _, _, instantSubtype, instantEquipLoc, instantIcon, instantClass, instantSubclass = getInstant(drop.id)
            subtype, equipLoc, icon, classID, subclassID = instantSubtype, instantEquipLoc, instantIcon, instantClass, instantSubclass
        end
    end
    local group = "Other"
    if classID == 2 then
        group = "Weapons"
    elseif accessories[equipLoc] then
        group = "Accessories"
    elseif classID == 4 then
        group = armor[subclassID] or group
    end
    local slot = equipLoc and _G[equipLoc] or subtype or ""
    if armor[subclassID] == group and slot ~= "" then slot = slot .. ", " .. group end
    return name or PP.itemNameFallbacks[drop.id] or ("Item #" .. drop.id), link, icon or 134400, group, slot
end
