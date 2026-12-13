local _, PP = ...
local prefix = "PartyPlanner"
local version = "2"
local maxParts = 64
local ubrs = "Upper Blackrock Spire"
local peer, incoming, jobs, roster = {}, {}, {}, {}
local channel, sent, active, ownName, ownKey
local raidGroup, groupSize
local clock = GetTime
local replyUntil = 0
local worldReady = false
local registration, sendCount, receiveCount, completeCount, lastSend, lastReject
local retryAt = 0
local overview = false

local function identity(name)
    local key = name:match("^[^-]+")
    if not key then return nil end
    key = key:match("^%s*(.-)%s*$"):gsub("%s+", " "):lower()
    if key ~= "" then return key end
end

local function readableName(value)
    return not (issecretvalue and issecretvalue(value)) and type(value) == "string" and value ~= ""
end

local function unitName(unit)
    -- Forever's unit name is Firstname Surname. UnitFullName splits those
    -- across its first two returns, which other clients use for name and realm.
    local full = GetUnitName and GetUnitName(unit, true)
    if readableName(full) and full:find(" ", 1, true) then return full end
    local first, surname = UnitFullName(unit)
    if not readableName(first) then return end
    if not first:find(" ", 1, true) and readableName(surname) then
        return first .. " " .. surname
    end
    return first
end

local function rosterSender(sender)
    local key = identity(sender)
    if not key then return end
    if key == ownKey or roster[key] then return key end
end

local function refresh()
    if PP.Refresh then PP.Refresh() end
end

local function canSync(dungeon)
    return channel and dungeon and (dungeon.raidSize or not raidGroup or (groupSize <= 10 and dungeon.name == ubrs))
end

local function queue(command, dungeon, overviewOnly)
    if not canSync(dungeon) then return end
    local key = command .. dungeon.id
    if not jobs[key] then
        jobs[key] = { command, dungeon, clock(), overviewOnly }
    elseif not overviewOnly then
        jobs[key][4] = nil
    end
end

function PP.Sync(dungeon)
    queue("Q", dungeon)
    queue("S", dungeon)
end

local function refreshRoster()
    local members = {}
    local inInstanceGroup = LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
    local category = inInstanceGroup and LE_PARTY_CATEGORY_INSTANCE or LE_PARTY_CATEGORY_HOME
    local nextChannel, nextRaidGroup, unitCount
    if IsInGroup(category) then
        nextRaidGroup = IsInRaid(category)
        if nextRaidGroup then
            unitCount = GetNumGroupMembers(category)
            if unitCount > 0 and unitCount <= 40 then
                nextChannel = inInstanceGroup and "INSTANCE_CHAT" or "RAID"
            end
        else
            unitCount = 4
            nextChannel = inInstanceGroup and "INSTANCE_CHAT" or "PARTY"
        end
    end
    if nextChannel then
        for i = 1, unitCount do
            local unit = (nextRaidGroup and "raid" or "party") .. i
            local name, guid = unitName(unit), UnitGUID(unit)
            local key = name and identity(name)
            if key and key ~= ownKey and readableName(guid) then
                members[key] = { name = name, guid = guid }
            end
        end
    end
    local transportChanged = channel ~= nextChannel or raidGroup ~= nextRaidGroup
    local changed = transportChanged or groupSize ~= unitCount
    local retained = false
    for key, previous in pairs(roster) do
        local current = members[key]
        if current and current.guid == previous.guid then
            retained = true
            if not transportChanged then current.responded = previous.responded end
        else
            peer[key], incoming[key] = nil, nil
            changed = true
        end
    end
    for key in pairs(members) do
        if not roster[key] then changed = true end
    end
    if transportChanged or (changed and not retained) then
        peer, incoming, jobs, sent, active = {}, {}, {}, {}, nil
    end
    channel, roster, raidGroup, groupSize = nextChannel, members, nextRaidGroup, unitCount
    return changed
end

local function partyReplies(dungeon)
    if not canSync(dungeon) then return 0, 0 end
    local count, replied = 0, 0
    for who in pairs(roster) do
        count = count + 1
        if peer[who] and peer[who][dungeon.id] then replied = replied + 1 end
    end
    return replied, count
end

local function requestOverview()
    if not overview or not next(roster) then return end
    for _, dungeon in ipairs(overview == "raid" and PP.raids or PP.dungeons) do
        local replied, count = partyReplies(dungeon)
        if replied < count then queue("Q", dungeon, true) end
    end
end

function PP.SetOverview(shown)
    if shown == overview then return end
    overview = shown
    for key, job in pairs(jobs) do
        if job[4] then jobs[key] = nil end
    end
    requestOverview()
end

local function scopes()
    PP.Sync(PP.entered)
    if PP.selected ~= PP.entered then PP.Sync(PP.selected) end
    requestOverview()
end

function PP.SyncDiagnostics()
    local dungeon = PP.entered or PP.selected
    print(("PartyPlanner sync: %s, prefix %s, %s"):format(
        channel or "no party channel", tostring(registration), dungeon and dungeon.name or "no dungeon"))
    local members = {}
    for _, member in pairs(roster) do members[#members + 1] = member.name end
    table.sort(members)
    if #members > 0 then print("PartyPlanner sync roster: " .. table.concat(members, ", ")) end
    print(("PartyPlanner sync: %d sends accepted, %d packets received, %d lists applied. Last send: %s. Last rejection: %s."):format(
        sendCount, receiveCount, completeCount, lastSend or "none", lastReject or "none"))
    if dungeon then print("PartyPlanner sync: " .. PP.Status(dungeon)) end
    if C_ChatInfo and C_ChatInfo.AreOutgoingAddonChatMessagesRestricted then
        local ok, restricted = pcall(C_ChatInfo.AreOutgoingAddonChatMessagesRestricted)
        if ok then print("PartyPlanner sync: client reports outgoing restrictions = " .. tostring(restricted)) end
    end
    scopes()
end

local function snapshot(dungeon)
    local keys = {}
    for key in pairs(PP.db.wishes[dungeon.id] or {}) do
        if dungeon.drops[key] then keys[#keys + 1] = key end
    end
    table.sort(keys)
    local parts, body = {}, ""
    for _, key in ipairs(keys) do
        if #body + #key + 1 > 185 then
            parts[#parts + 1], body = body, ""
        end
        body = body == "" and key or body .. "," .. key
    end
    parts[#parts + 1] = body
    if #parts > maxParts then return end
    PP.db.sequence = PP.db.sequence + 1
    local messages = {}
    for i, part in ipairs(parts) do
        messages[i] = table.concat({version, "S", dungeon.id, PP.db.sequence, i, #parts, part == "" and "-" or part}, ":")
    end
    return messages
end

local function sendNext()
    if not channel or not C_ChatInfo or not C_ChatInfo.SendAddonMessage then return end
    if clock() < retryAt then return end
    if active and not canSync(active.dungeon) then active = nil end
    if not active then
        local nextKey, nextJob
        for key, job in pairs(jobs) do
            local eligible = canSync(job[2]) and (not sent[key] or clock() - sent[key] >= 1.5)
            if eligible and (not nextJob or job[3] < nextJob[3] or
                (job[3] == nextJob[3] and key < nextKey)) then
                nextKey, nextJob = key, job
            end
        end
        if not nextJob then return end
        jobs[nextKey], sent[nextKey] = nil, clock()
        local command, dungeon = nextJob[1], nextJob[2]
        local packets = command == "Q" and { version .. ":Q:" .. dungeon.id } or snapshot(dungeon)
        if not packets then return end
        active = { dungeon = dungeon, packets = packets, index = 1 }
    end
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, prefix, active.packets[active.index], channel)
    local codes = Enum and Enum.SendAddonMessageResult
    local throttle = codes and codes.AddonMessageThrottle
    if ok and throttle ~= nil and result == throttle then
        lastSend = "throttled; retrying"
        retryAt = clock() + 1
        return
    end
    if ok and (result == nil or result == true or result == (codes and codes.Success or 0)) then
        sendCount = sendCount + 1
        lastSend = "accepted by client"
    else
        lastSend = ok and ("client result " .. tostring(result)) or "addon-message API raised an error"
    end
    active.index = active.index + 1
    if active.index > #active.packets then active = nil end
end

local function receive(message, distribution, sender)
    if distribution ~= channel or not channel then
        lastReject = "unexpected channel " .. tostring(distribution)
        return
    end
    if type(message) ~= "string" or #message > 240 then
        lastReject = "invalid message size"
        return
    end
    local who = rosterSender(sender)
    if who and who == ownKey then return end
    receiveCount = receiveCount + 1
    if not who then
        lastReject = "sender could not be matched to the party (" .. sender:gsub("|", "||"):sub(1, 100) .. ")"
        return
    end
    -- Alpha 1 used pipes and an empty final field for an empty list.
    if message:sub(2, 2) == "|" then message = message:gsub("|", ":") end
    local request = message:match("^" .. version .. ":Q:(%d+)$")
    local requestedDungeon = PP.byID[request]
    if requestedDungeon then
        if canSync(requestedDungeon) then
            if raidGroup and requestedDungeon.raidSize then
                local key = "Q" .. request
                if jobs[key] and jobs[key][4] then jobs[key] = nil end
            end
            queue("S", requestedDungeon)
            if not roster[who].responded then
                roster[who].responded = true
                refresh()
            end
        end
        return
    end

    local id, seqText, indexText, totalText, body =
        message:match("^" .. version .. ":S:(%d+):(%d+):(%d+):(%d+):([%d.,%-]*)$")
    local dungeon = PP.byID[id]
    if not dungeon or #seqText > 12 or #body > 185 then
        lastReject = "unrecognized protocol or dungeon"
        return
    end
    if not canSync(dungeon) then return end
    if body == "-" then body = "" end
    local seq, index, total = tonumber(seqText), tonumber(indexText), tonumber(totalText)
    if index < 1 or total < index or total > maxParts or (body == "" and total ~= 1) then return end
    local parsed = {}
    if body ~= "" then
        if body:sub(1, 1) == "," or body:sub(-1) == "," or body:find(",,", 1, true) then return end
        for key in body:gmatch("[^,]+") do
            if not key:match("^%d+%.%d+$") then return end
            if dungeon.drops[key] then parsed[key] = true end
        end
    end
    local previous = peer[who] and peer[who][id]
    if previous and seq <= previous.seq then return end
    incoming[who] = incoming[who] or {}
    local assembly = incoming[who][id]
    if not assembly or clock() > assembly.expires or seq > assembly.seq then
        assembly = { seq = seq, total = total, chunks = {}, count = 0, expires = clock() + 25 }
        incoming[who][id] = assembly
    end
    if assembly.seq ~= seq or assembly.total ~= total or assembly.chunks[index] then return end
    local firstResponse = not roster[who].responded
    roster[who].responded = true
    assembly.chunks[index], assembly.count = parsed, assembly.count + 1
    if assembly.count ~= total then
        if firstResponse then refresh() end
        return
    end
    local items = {}
    for _, chunk in ipairs(assembly.chunks) do
        for key in pairs(chunk) do items[key] = true end
    end
    peer[who] = peer[who] or {}
    peer[who][id] = { seq = seq, items = items }
    completeCount = completeCount + 1
    incoming[who][id] = nil
    refresh()
end

function PP.Status(dungeon)
    if raidGroup and not channel then return "Raid sync supports up to 40 players" end
    if raidGroup and not canSync(dungeon) then return "Dungeon sync in a raid group is available for UBRS with up to 10 players" end
    local replied, count = partyReplies(dungeon)
    if count == 0 then return "No party members to sync" end
    local status = replied .. "/" .. count .. " party lists received"
    if replied == count then return status end
    return (clock() < replyUntil and "Waiting for replies  /  " or "Partial results  /  ") .. status
end

function PP.SyncRoster(dungeon, raids)
    local members, replied = {}, 0
    local scope = dungeon and dungeon.name or (raids and "All raids" or (raidGroup and ubrs or "All dungeons"))
    local choices = dungeon and { dungeon } or (raids and PP.raids or PP.dungeons)
    local eligible = {}
    for _, choice in ipairs(choices) do
        if canSync(choice) then eligible[#eligible + 1] = choice end
    end
    if #eligible == 0 then return members, 0, 0, scope end
    for who, member in pairs(roster) do
        local lists = peer[who]
        local synced = lists ~= nil
        for _, choice in ipairs(eligible) do
            if not lists or not lists[choice.id] then
                synced = false
                break
            end
        end
        if synced then replied = replied + 1 end
        members[#members + 1] = { name = member.name, synced = synced, responded = member.responded }
    end
    table.sort(members, function(a, b) return a.name < b.name end)
    local count = #members
    if count > 0 and ownName then
        table.insert(members, 1, { name = ownName .. " (you)", synced = true })
    end
    return members, replied, count, scope
end

function PP.DungeonProgress(dungeon)
    local bosses = {}
    local function include(items)
        for key in pairs(items or {}) do
            local drop = dungeon.drops[key]
            if drop and not drop.boss.nonBoss then
                bosses[drop.boss] = true
            end
        end
    end
    include(PP.db.wishes[dungeon.id])
    include(PP.db.notes[dungeon.id])
    for who in pairs(roster) do
        local list = peer[who] and peer[who][dungeon.id]
        if list then include(list.items) end
    end
    return bosses
end

function PP.Mine(dungeon, drop)
    local wishes = PP.db.wishes[dungeon.id]
    return wishes and wishes[drop.key]
end

function PP.Toggle(dungeon, drop)
    local wishes = PP.db.wishes[dungeon.id] or {}
    PP.db.wishes[dungeon.id] = wishes
    if wishes[drop.key] then wishes[drop.key] = nil else wishes[drop.key] = true end
    queue("S", dungeon)
    refresh()
end

function PP.Requesters(dungeon, drop)
    local names = {}
    if PP.Mine(dungeon, drop) and ownKey then names[ownKey] = ownName end
    for who, member in pairs(roster) do
        local list = peer[who] and peer[who][dungeon.id]
        if list and list.items[drop.key] then names[who] = member.name end
    end
    local notes = PP.db.notes[dungeon.id]
    for _, name in pairs(notes and notes[drop.key] or {}) do
        local key = identity((name:gsub("-", " ", 1)))
        if key and not names[key] then names[key] = name .. " (manual)" end
    end
    local display = {}
    for _, name in pairs(names) do display[#display + 1] = name end
    table.sort(display)
    return display
end

function PP.Note(dungeon, drop, name, remove)
    name = name:gsub("-", " ", 1):match("^ *(.-) *$"):gsub(" +", " ")
    if #name == 0 or #name > 80 or name:find("[%z%c|%d%-]") then
        return false
    end
    local notes = PP.db.notes[dungeon.id] or {}
    local entry = notes[drop.key] or {}
    local key = identity(name)
    for savedKey, savedName in pairs(entry) do
        if identity((savedName:gsub("-", " ", 1))) == key then entry[savedKey] = nil end
    end
    if remove then entry[key] = nil else entry[key] = name end
    notes[drop.key] = next(entry) and entry or nil
    PP.db.notes[dungeon.id] = notes
    refresh()
    return true
end

function PP.NoteParty(dungeon, drop)
    if not canSync(dungeon) then return end
    for _, member in pairs(roster) do PP.Note(dungeon, drop, member.name) end
end

function PP.Clear(dungeon, notes, boss)
    if notes then
        PP.db.notes[dungeon.id] = nil
    else
        local wishes = PP.db.wishes[dungeon.id]
        if boss and wishes then
            for _, drop in ipairs(boss.drops) do wishes[drop.key] = nil end
        end
        if not boss or (wishes and not next(wishes)) then
            PP.db.wishes[dungeon.id] = nil
        end
        queue("S", dungeon)
    end
    refresh()
end

function PP.Select(dungeon)
    PP.selected = dungeon
    PP.db.selected = dungeon.id
    replyUntil = clock() + 4
    PP.Sync(dungeon)
    C_Timer.After(4, refresh)
    refresh()
end

local function checkInstance(openSummary)
    local inside, kind = IsInInstance()
    local name, _, difficulty, difficultyName, _, _, _, instanceID = GetInstanceInfo()
    if not inside or (kind ~= "party" and kind ~= "raid") then
        PP.db.visit = nil
        PP.entered = nil
        if PP.CloseEntry then PP.CloseEntry() end
        return false
    end
    local visit = tostring(instanceID or name) .. ":" .. tostring(difficulty)
    if not PP.db.visit or PP.db.visit.key ~= visit then
        PP.db.visit = { key = visit }
        PP.entered = nil
        if PP.CloseEntry then PP.CloseEntry() end
    end
    local dungeon = PP.CurrentDungeon(instanceID, name) or PP.byID[PP.db.visit.dungeon]
    if not dungeon and instanceID == 229 and (kind == "raid" or (raidGroup and channel)) then
        dungeon = PP.byName[ubrs]
    end
    if not dungeon then return false, true end
    local changed = PP.entered ~= dungeon
    PP.entered = dungeon
    PP.db.visit.dungeon = dungeon.id
    PP.entryDifficulty = difficultyName
    if changed or openSummary then
        replyUntil = clock() + 4
        PP.Sync(dungeon)
        C_Timer.After(4, refresh)
    end
    if openSummary or (PP.db.autoOpen ~= false and not PP.db.visit.opened) then
        PP.db.visit.opened = true
        PP.OpenEntry()
    end
    return true
end

function PP.OpenCurrentDungeonSummary()
    local opened, inside = checkInstance(true)
    if not opened and inside then
        print("PartyPlanner: the current instance could not be identified. Choose it from the Dungeons or Raids tab.")
    end
    return opened
end

local function updateWorld()
    ownName = unitName("player")
    ownKey = ownName and identity(ownName)
    local changed = refreshRoster()
    if worldReady then checkInstance() end
    if changed then
        replyUntil = clock() + 4
        if PP.ClosePreview then PP.ClosePreview() end
        scopes()
    end
    refresh()
end

local function migrateLegacyDrops()
    for dungeonID, aliases in pairs(PP.legacyDropKeys) do
        local wishes, notes = PP.db.wishes[dungeonID], PP.db.notes[dungeonID]
        for oldKey, newKey in pairs(aliases) do
            if wishes and wishes[oldKey] then
                wishes[newKey], wishes[oldKey] = true, nil
            end
            if notes and notes[oldKey] then
                notes[newKey] = notes[newKey] or {}
                for key, name in pairs(notes[oldKey]) do
                    notes[newKey][key] = notes[newKey][key] or name
                end
                notes[oldKey] = nil
            end
        end
    end
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE",
    "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "CHAT_MSG_ADDON", "GET_ITEM_INFO_RECEIVED" }) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then
        PartyPlannerDB = PartyPlannerDB or {}
        PP.db = PartyPlannerDB
        PP.db.wishes = PP.db.wishes or {}
        PP.db.notes = PP.db.notes or {}
        PP.db.sequence = PP.db.sequence or 0
        sent = {}
        sendCount, receiveCount, completeCount = 0, 0, 0
        PP.LoadCatalog()
        migrateLegacyDrops()
        PP.selected = PP.byID[PP.db.selected] or PP.dungeons[1]
        if PP.CreateMinimapButton then PP.CreateMinimapButton() end
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
            local ok, result = pcall(C_ChatInfo.RegisterAddonMessagePrefix, prefix)
            registration = ok and tostring(result) or "failed"
        else
            registration = "API unavailable"
        end
        updateWorld()
        scopes()
        C_Timer.NewTicker(0.16, sendNext)
        C_Timer.NewTicker(30, scopes)
    elseif PP.db then
        if event == "CHAT_MSG_ADDON" then
            local tag, message, distribution, sender = ...
            if tag == prefix and readableName(sender) and readableName(message) then
                receive(message, distribution, sender)
            end
        elseif event == "GET_ITEM_INFO_RECEIVED" then
            PP.RefreshItems()
        else
            if event == "PLAYER_ENTERING_WORLD" then worldReady = true end
            updateWorld()
            if event == "PLAYER_ENTERING_WORLD" then
                C_Timer.After(0.5, updateWorld)
                C_Timer.After(4, refresh)
            elseif event == "GROUP_ROSTER_UPDATE" then
                C_Timer.After(2, scopes)
                C_Timer.After(4, refresh)
            end
        end
    end
end)
