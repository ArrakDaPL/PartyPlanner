local _, PP = ...
local filters = { "All Loot", "Cloth", "Leather", "Mail", "Plate", "Weapons", "Accessories", "Other", "Wanted Only" }
local filter, selectedBoss, choosingDungeon = 1, nil, true
local levelBands = {
    { label = "10-30", low = 10, high = 29 },
    { label = "30-50", low = 30, high = 49 },
    { label = "50-60", low = 50, high = 60 },
}
local selectedBand = levelBands[1]
local main, entry, notes, preview
local noteDungeon, noteDrop, previewDungeon, previewBoss
local dirtyItems, lastChat = false, -10
local drawBossIcon

local function button(parent, text, width, x, y, callback)
    local widget = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    widget:SetSize(width, 24)
    widget:SetPoint("TOPLEFT", x, y)
    widget:SetText(text)
    widget:SetScript("OnClick", callback)
    return widget
end

local function label(parent, template, x, y)
    local widget = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
    widget:SetPoint("TOPLEFT", x, y)
    widget:SetJustifyH("LEFT")
    return widget
end

local function window(name, title, width, height, level)
    local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    frame:SetSize(width, height)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata(level or "DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    frame:SetBackdropColor(0.035, 0.045, 0.065, 0.98)
    frame:SetBackdropBorderColor(0.56, 0.45, 0.28, 1)
    frame.title = label(frame, "GameFontNormalLarge", 16, -15)
    frame.title:SetText(title)
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() frame:Hide() end)
    tinsert(UISpecialFrames, name)
    frame:Hide()
    return frame
end

local function scroller(parent, x, y, width, height)
    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetSize(width, height)
    scroll:SetPoint("TOPLEFT", x, y)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(width, 1)
    scroll:SetScrollChild(child)
    return { child = child, rows = {}, scroll = scroll, width = width, collapsed = {} }
end

local function row(list, index, y, height)
    local widget = list.rows[index]
    if not widget then
        widget = CreateFrame("Button", nil, list.child)
        widget:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        widget:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        widget.name = label(widget, "GameFontHighlight", 36, -5)
        widget.detail = label(widget, "GameFontDisableSmall", 36, -23)
        widget.icon = widget:CreateTexture(nil, "ARTWORK")
        widget.icon:SetSize(27, 27)
        widget.icon:SetPoint("TOPLEFT", 3, -6)
        widget.star = button(widget, "I Want This", 87, 0, 0)
        widget.star:ClearAllPoints()
        widget.star:SetPoint("RIGHT", -2, 0)
        widget.wantedMark = widget:CreateTexture(nil, "ARTWORK")
        widget.wantedMark:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        widget.wantedMark:SetSize(19, 19)
        widget.wantedMark:SetPoint("RIGHT", widget.star, "LEFT", -4, 0)
        widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
        list.rows[index] = widget
    end
    widget:SetSize(list.width, height)
    widget:SetPoint("TOPLEFT", list.child, "TOPLEFT", 0, -y)
    widget.name:SetWidth(list.width - 40)
    widget.detail:SetWidth(list.width - 40)
    widget.icon:Hide()
    widget.star:Hide()
    widget.wantedMark:Hide()
    if widget.bossPortrait then widget.bossPortrait:Hide() end
    widget.detail:SetText("")
    widget.name:SetTextColor(1, 1, 1)
    widget:SetScript("OnClick", nil)
    widget:SetScript("OnEnter", nil)
    widget:Show()
    return widget
end

local function endList(list, used, height)
    for i = used + 1, #list.rows do list.rows[i]:Hide() end
    list.child:SetHeight(math.max(1, height))
    list.scroll:SetVerticalScroll(math.min(list.scroll:GetVerticalScroll(), list.scroll:GetVerticalScrollRange()))
end

local function openNote(dungeon, drop)
    noteDungeon, noteDrop = dungeon, drop
    notes.input:SetText("")
    notes:Show()
    PP.Refresh()
end

local function itemRow(list, index, y, dungeon, drop, requesters, browse)
    local widget = row(list, index, y, 56)
    local name, link, icon = PP.Item(drop)
    widget.icon:SetTexture(icon)
    widget.icon:Show()
    widget.name:SetWidth(list.width - (browse and 153 or 40))
    widget.detail:SetWidth(list.width - (browse and 153 or 40))
    widget.detail:SetMaxLines(2)
    widget.name:SetText((name:gsub("|", "||")))
    local detail = browse and drop.slot or ""
    if #requesters > 0 then
        if detail ~= "" then detail = detail .. "  /  " end
        detail = detail .. table.concat(requesters, ", ")
    end
    widget.detail:SetText(detail)
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:" .. drop.id)
        if #requesters > 0 then
            GameTooltip:AddLine(table.concat(requesters, ", "), 0.88, 0.78, 0.56, true)
        end
        if browse then GameTooltip:AddLine("Right-click to edit manual requests", 0.75, 0.75, 0.75) end
        GameTooltip:Show()
    end)
    widget:SetScript("OnClick", function(_, mouse)
        if mouse == "LeftButton" and IsShiftKeyDown() then
            local _, cachedLink = PP.Item(drop)
            if (cachedLink or link) and ChatEdit_InsertLink then ChatEdit_InsertLink(cachedLink or link) end
        elseif mouse == "RightButton" and browse then
            openNote(dungeon, drop)
        end
    end)
    if browse then
        local wanted = PP.Mine(dungeon, drop)
        widget.star:SetText(wanted and "Wanted" or "I Want This")
        widget.star:SetNormalFontObject(wanted and GameFontGreen or GameFontNormal)
        widget.wantedMark:SetShown(not not wanted)
        widget.star:SetScript("OnClick", function() PP.Toggle(dungeon, drop) end)
        widget.star:Show()
    end
end

local function eachWanted(dungeon, onlyBoss, heading, item)
    for _, boss in ipairs(dungeon.bosses) do
        if not onlyBoss or boss == onlyBoss then
            local started = false
            for _, drop in ipairs(boss.drops) do
                local names = PP.Requesters(dungeon, drop)
                if #names > 0 then
                    if not started then heading(boss); started = true end
                    item(boss, drop, names)
                end
            end
        end
    end
end

local function showRowBossPortrait(widget, boss, size)
    if not widget.bossPortrait then
        widget.bossPortrait = widget:CreateTexture(nil, "ARTWORK")
        widget.bossPortrait:SetPoint("LEFT", 5, 0)
    end
    widget.bossPortrait:SetSize(size, size)
    drawBossIcon(widget.bossPortrait, boss)
    widget.bossPortrait:Show()
end

local function bossHeading(list, index, y, boss)
    local header = row(list, index, y, 26)
    showRowBossPortrait(header, boss, 21)
    header.name:SetText((list.collapsed[boss] and "+  " or "-  ") .. boss.name)
    header.name:SetTextColor(0.99, 0.79, 0.42)
    header:SetScript("OnClick", function(_, mouse)
        if mouse ~= "LeftButton" then return end
        list.collapsed[boss] = not list.collapsed[boss] or nil
        PP.Refresh()
    end)
end

local function summary(list, dungeon)
    local count, y = 0, 0
    eachWanted(dungeon, nil, function(boss)
        count = count + 1
        bossHeading(list, count, y, boss)
        y = y + 26
    end, function(boss, drop, names)
        if list.collapsed[boss] then return end
        count = count + 1
        itemRow(list, count, y, dungeon, drop, names)
        y = y + 56
    end)
    if count == 0 then
        count, y = 1, 32
        row(list, 1, 0, y).name:SetText("No wishes received for this dungeon yet.")
    end
    endList(list, count, y)
end

local function truncate(text, limit)
    if #text <= limit then return text end
    local cut = limit - 3
    while text:byte(cut + 1) >= 128 and text:byte(cut + 1) < 192 do cut = cut - 1 end
    return text:sub(1, cut) .. "..."
end

local function chatLines(dungeon, onlyBoss)
    local plain, linked = {}, {}
    eachWanted(dungeon, onlyBoss, function() end, function(boss, drop, names)
        local name, link = PP.Item(drop)
        name = truncate(name:gsub("|", ""), 65)
        if not link or #link > 140 then link = name end
        local heading = truncate(boss.name:gsub("|", ""), 56) .. " - "
        local start = heading .. link
        local suffix = table.concat(names, ", ")
        plain[#plain + 1] = heading .. name .. " - " .. suffix
        local line = start
        local separator = " - "
        for _, requester in ipairs(names) do
            if #line + #separator + #requester > 240 then
                linked[#linked + 1] = line
                line, separator = "  " .. name, " - "
            end
            line = line .. separator .. requester
            separator = ", "
        end
        linked[#linked + 1] = line
    end)
    return plain, linked
end

local function openPreview(dungeon, boss)
    previewDungeon, previewBoss = dungeon, boss
    local plain, linked = chatLines(dungeon, boss)
    preview.messages, preview.nextLine = linked, 1
    preview.title:SetText(boss and (boss.name .. " wishes") or (dungeon.name .. " wishes"))
    preview.input:SetText(#plain > 0 and table.concat(plain, "\n") or "No wishes to share.")
    preview.scroll:SetVerticalScroll(0)
    preview.status:SetText(#linked > 0 and (#linked .. " chat lines ready") or "No chat lines ready")
    preview.send:SetEnabled(#linked > 0)
    preview:Show()
end

local function openDungeon(dungeon, boss)
    choosingDungeon, selectedBoss = false, boss
    PP.SetOverview(false)
    main.left.scroll:SetVerticalScroll(0)
    main.right.scroll:SetVerticalScroll(0)
    PP.Select(dungeon)
end

local portraitModel, portraitRequest
local portraitQueue, portraits = {}, {}

local function loadNextPortrait()
    if portraitRequest or not portraitQueue[1] then return end
    local npcID = table.remove(portraitQueue, 1)
    if not portraitModel then
        portraitModel = CreateFrame("PlayerModel", nil, UIParent)
        portraitModel:SetSize(1, 1)
        portraitModel:SetPoint("CENTER")
        portraitModel:SetAlpha(0)
    end
    local request = {}
    portraitRequest = request
    local function finish(display)
        if portraitRequest ~= request then return end
        portraitModel:SetScript("OnModelLoaded", nil)
        portraitRequest = nil
        portraits[npcID] = display or false
        PP.Refresh()
        C_Timer.After(0, loadNextPortrait)
    end
    portraitModel:ClearModel()
    portraitModel:SetScript("OnModelLoaded", function(model)
        local display = model:GetDisplayInfo()
        if type(display) == "number" and display > 0 then finish(display) end
    end)
    if not pcall(portraitModel.SetCreature, portraitModel, npcID) then finish() end
    C_Timer.After(1.5, finish)
end

drawBossIcon = function(texture, boss)
    if texture.boss ~= boss then
        local fallback = boss.nonBoss and "Interface\\Icons\\INV_Box_01"
            or "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01"
        texture:SetTexture(fallback)
        texture.boss, texture.display = boss, nil
    end
    local npcID = boss.npcID
    if boss.nonBoss then return end
    if type(npcID) ~= "number" or npcID <= 0 or not SetPortraitTextureFromCreatureDisplayID then return end
    local display = portraits[npcID]
    if type(display) == "number" and texture.display ~= display then
        pcall(SetPortraitTextureFromCreatureDisplayID, texture, display)
        texture.display = display
    elseif display == nil then
        portraits[npcID] = true
        portraitQueue[#portraitQueue + 1] = npcID
        C_Timer.After(0, loadNextPortrait)
    end
end

local function bossIcon(card, dungeon, boss)
    local icon = card.icons[boss]
    if not icon then
        icon = CreateFrame("Button", nil, card)
        icon:SetSize(24, 24)
        icon:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
        icon.portrait = icon:CreateTexture(nil, "ARTWORK")
        icon.portrait:SetAllPoints()
        icon:SetScript("OnClick", function() openDungeon(dungeon, boss) end)
        icon:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(boss.name)
            for _, drop in ipairs(boss.drops) do
                local requesters = PP.Requesters(dungeon, drop)
                if #requesters > 0 then
                    local name = PP.Item(drop)
                    GameTooltip:AddLine(name .. " - " .. table.concat(requesters, ", "), 1, 1, 1, true)
                end
            end
            GameTooltip:Show()
        end)
        local function hideTooltip(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end
        icon:SetScript("OnLeave", hideTooltip)
        icon:SetScript("OnHide", hideTooltip)
        card.icons[boss] = icon
    end
    drawBossIcon(icon.portrait, boss)
    return icon
end

local function buildDungeonCards(list)
    local width = (list.width - 20) / 3
    local atlas = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("Dungeon")
    list.cards, list.headings = {}, {}
    for _, dungeon in ipairs(PP.dungeons) do
        local bracket = dungeon.bracket or "unknown"
        if not list.headings[bracket] then
            local title = label(list.child, "GameFontNormal", 0, 0)
            title:SetText(bracket == 60 and "Level 60" or
                dungeon.bracket and ("Levels %d-%d"):format(bracket, bracket + 9) or "Level unknown")
            list.headings[bracket] = title
        end
        local card = CreateFrame("Button", nil, list.child, "BackdropTemplate")
        card:SetWidth(width)
        card.icons = {}
        card:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        card:SetBackdropColor(0.07, 0.10, 0.15, 1)
        card:SetBackdropBorderColor(0.20, 0.29, 0.39, 1)
        local icon = card:CreateTexture(nil, "ARTWORK")
        icon:SetSize(31, 31)
        icon:SetPoint("TOPLEFT", 12, -13)
        if atlas then icon:SetAtlas("Dungeon") else icon:SetTexture("Interface\\Icons\\INV_Misc_Rune_01") end
        local title = label(card, "GameFontHighlight", 51, -11)
        title:SetWidth(width - 59)
        title:SetMaxLines(2)
        title:SetText(dungeon.name)
        local level = label(card, "GameFontDisableSmall", 51, -41)
        level:SetText(dungeon.level)
        card.sync = label(card, "GameFontDisableSmall", 0, 0)
        card.sync:ClearAllPoints()
        card.sync:SetPoint("BOTTOMRIGHT", -10, 8)
        card:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(0.75, 0.59, 0.34, 1) end)
        card:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0.20, 0.29, 0.39, 1) end)
        card:SetScript("OnClick", function() openDungeon(dungeon) end)
        list.cards[dungeon] = card
    end
end

local function layoutDungeonCards(list)
    local gap, width = 10, (list.width - 20) / 3
    local y, column, rowHeight, lastBracket = 0, 0, 0, nil
    for key, heading in pairs(list.headings) do
        heading:SetShown(key == "unknown" and selectedBand == levelBands[3] or
            type(key) == "number" and key >= selectedBand.low and key <= selectedBand.high)
    end
    for _, dungeon in ipairs(PP.dungeons) do
        local card = list.cards[dungeon]
        local minimum = dungeon.minimum
        local shown = minimum and minimum >= selectedBand.low and minimum <= selectedBand.high
            or not minimum and selectedBand == levelBands[3]
        card:SetShown(shown)
        if shown then
            local bracket = dungeon.bracket or "unknown"
            if bracket ~= lastBracket then
                if column > 0 then y = y + rowHeight + gap end
                local heading = list.headings[bracket]
                heading:ClearAllPoints()
                heading:SetPoint("TOPLEFT", 0, -y)
                y, column, rowHeight, lastBracket = y + 24, 0, 0, bracket
            end
            local needed, replied, count = PP.DungeonProgress(dungeon)
            for boss, icon in pairs(card.icons) do
                if not needed[boss] then icon:Hide() end
            end
            local icons = 0
            for _, boss in ipairs(dungeon.bosses) do
                if needed[boss] then
                    local icon = bossIcon(card, dungeon, boss)
                    icon:ClearAllPoints()
                    icon:SetPoint("TOPLEFT", 12 + (icons % 8) * 28, -59 - math.floor(icons / 8) * 28)
                    icon:Show()
                    icons = icons + 1
                end
            end
            local lines = math.max(2, math.ceil(icons / 8))
            local pending = replied < count
            local height = 75 + lines * 28
            card.sync:SetText(pending and ("%d/%d synced"):format(replied, count) or "")
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", column * (width + gap), -y)
            card:SetHeight(height)
            rowHeight = math.max(rowHeight, height)
            column = (column + 1) % 3
            if column == 0 then y, rowHeight = y + rowHeight + gap, 0 end
        end
    end
    list.child:SetHeight(math.max(1, y + rowHeight))
    list.scroll:SetVerticalScroll(math.min(list.scroll:GetVerticalScroll(), list.scroll:GetVerticalScrollRange()))
end

local function refreshMain()
    if not main:IsShown() then return end
    local dungeon = PP.selected
    main.title:SetText(choosingDungeon and "PartyPlanner - Dungeons" or (dungeon and dungeon.name or "PartyPlanner"))
    main.overview.scroll:SetShown(choosingDungeon)
    main.left.scroll:SetShown(not choosingDungeon)
    main.right.scroll:SetShown(not choosingDungeon)
    for _, control in ipairs(main.lootControls) do control:SetShown(not choosingDungeon) end
    for _, tab in ipairs(main.overviewTabs) do tab:SetShown(choosingDungeon) end
    if choosingDungeon then
        for i, band in ipairs(levelBands) do
            if band == selectedBand then main.overviewTabs[i]:LockHighlight()
            else main.overviewTabs[i]:UnlockHighlight() end
        end
        layoutDungeonCards(main.overview)
        return
    end
    main.filter:SetText(filters[filter])
    main.status:SetText(dungeon and PP.Status(dungeon) or "No dungeon loot available")
    local leftCount, leftY, rightCount, y = 0, 0, 0, 0
    if dungeon then
        for i = 1, #dungeon.bosses + 1 do
            local boss = dungeon.bosses[i - 1]
            local widget = row(main.left, i, (i - 1) * 32, 32)
            widget.name:SetText(boss and boss.name or "All bosses")
            if boss then showRowBossPortrait(widget, boss, 24) end
            if selectedBoss == boss then widget.name:SetTextColor(0.99, 0.79, 0.42) end
            widget:SetScript("OnClick", function()
                selectedBoss = boss
                main.right.scroll:SetVerticalScroll(0)
                PP.Refresh()
            end)
            leftCount = i
        end
        leftY = leftCount * 32
    end
    if dungeon then
        for _, boss in ipairs(dungeon.bosses) do
            if not selectedBoss or boss == selectedBoss then
                local started = false
                for _, drop in ipairs(boss.drops) do
                    local names = PP.Requesters(dungeon, drop)
                    local matches = filter == 1 or (filter == #filters and #names > 0)
                    if filter > 1 and filter < #filters then
                        local _, _, _, group = PP.Item(drop)
                        matches = group == filters[filter]
                    end
                    if matches then
                        if not started then
                            rightCount = rightCount + 1
                            bossHeading(main.right, rightCount, y, boss)
                            y = y + 26
                            started = true
                        end
                        if not main.right.collapsed[boss] then
                            rightCount = rightCount + 1
                            itemRow(main.right, rightCount, y, dungeon, drop, names, true)
                            y = y + 56
                        end
                    end
                end
            end
        end
        if rightCount == 0 then
            rightCount, y = 1, 30
            row(main.right, 1, 0, y).name:SetText("No drops match this filter.")
        end
    end
    main.bossPreview:SetEnabled(selectedBoss ~= nil)
    main.dungeonPreview:SetEnabled(dungeon ~= nil)
    endList(main.left, leftCount, leftY)
    endList(main.right, rightCount, y)
end

function PP.Refresh()
    if not main then return end
    refreshMain()
    if entry:IsShown() and PP.entered then
        entry.title:SetText(PP.entered.name .. " wishes")
        local difficulty = PP.entryDifficulty
        entry.status:SetText((difficulty and difficulty ~= "" and (difficulty .. "  /  ") or "") .. PP.Status(PP.entered))
        summary(entry.loot, PP.entered)
    end
    if notes:IsShown() then
        local name = PP.Item(noteDrop)
        notes.title:SetText("Requests for " .. name)
        local dungeonNotes = PP.db.notes[noteDungeon.id]
        local saved = dungeonNotes and dungeonNotes[noteDrop.key] or {}
        local names = {}
        for _, player in pairs(saved) do names[#names + 1] = player end
        table.sort(names)
        for i, player in ipairs(names) do
            local widget = row(notes.list, i, (i - 1) * 26, 26)
            widget.name:SetText(player .. " (manual)")
            widget:SetScript("OnClick", function() notes.input:SetText(player) end)
        end
        endList(notes.list, #names, #names * 26)
    end
end

function PP.RefreshItems()
    if dirtyItems or not main or not (main:IsShown() or entry:IsShown()) then return end
    dirtyItems = true
    C_Timer.After(0.25, function()
        dirtyItems = false
        PP.Refresh()
    end)
end

StaticPopupDialogs.PARTYPLANNER_CLEAR = {
    text = "Clear %s for %s?",
    button1 = YES, button2 = NO, timeout = 0, whileDead = true, hideOnEscape = true,
    OnAccept = function(_, data) PP.Clear(data.dungeon, data.notes) end,
}

local function setup()
    if main then return end
    main = window("PartyPlannerWindow", "PartyPlanner", 810, 555)
    main.dungeon = button(main, "< Dungeons", 120, 15, -46, function()
        choosingDungeon = true
        PP.SetOverview(true)
        PP.Refresh()
    end)
    main.filter = button(main, "All Loot", 120, 282, -46, function()
        filter = filter % #filters + 1
        main.right.scroll:SetVerticalScroll(0)
        PP.Refresh()
    end)
    main.bossPreview = button(main, "Boss Summary", 125, 410, -46, function()
        if selectedBoss then openPreview(PP.selected, selectedBoss) end
    end)
    main.dungeonPreview = button(main, "Dungeon Summary", 145, 542, -46, function()
        if PP.selected then openPreview(PP.selected) end
    end)
    main.left = scroller(main, 12, -86, 238, 400)
    main.right = scroller(main, 268, -86, 510, 400)
    main.overview = scroller(main, 16, -85, 760, 417)
    main.overviewTabs = {}
    for i, band in ipairs(levelBands) do
        local tab = button(main, band.label, 92, 16 + (i - 1) * 98, -46, function()
            selectedBand = band
            main.overview.scroll:SetVerticalScroll(0)
            PP.Refresh()
        end)
        main.overviewTabs[i] = tab
    end
    local raids = button(main, "Raids", 92, 310, -46)
    raids:Disable()
    main.overviewTabs[4] = raids
    buildDungeonCards(main.overview)
    main:SetScript("OnShow", function() PP.SetOverview(choosingDungeon) end)
    main:SetScript("OnHide", function() PP.SetOverview(false) end)
    main.status = label(main, "GameFontHighlightSmall", 16, -502)
    local auto = CreateFrame("CheckButton", nil, main, "UICheckButtonTemplate")
    auto:SetPoint("TOPLEFT", 12, -518)
    auto:SetChecked(PP.db.autoOpen ~= false)
    auto:SetScript("OnClick", function(self) PP.db.autoOpen = self:GetChecked() and true or false end)
    local autoText = label(main, "GameFontHighlightSmall", 43, -529)
    autoText:SetText("Auto-open on dungeon entry")
    local clearWishes = button(main, "Clear My Wishes", 120, 536, -520, function()
        local dungeon = PP.selected
        if dungeon then StaticPopup_Show("PARTYPLANNER_CLEAR", "your wishes", dungeon.name, { dungeon = dungeon }) end
    end)
    local clearNotes = button(main, "Clear Manual Notes", 133, 661, -520, function()
        local dungeon = PP.selected
        if dungeon then StaticPopup_Show("PARTYPLANNER_CLEAR", "manual notes", dungeon.name, { dungeon = dungeon, notes = true }) end
    end)
    main.lootControls = { main.dungeon, main.filter, main.bossPreview, main.dungeonPreview,
        main.status, clearWishes, clearNotes }

    entry = window("PartyPlannerEntry", "Dungeon wishes", 620, 426)
    entry.status = label(entry, "GameFontHighlightSmall", 16, -44)
    entry.loot = scroller(entry, 14, -68, 572, 306)
    button(entry, "Browse Loot", 118, 16, -386, function()
        if PP.entered then
            openDungeon(PP.entered)
            main:Show()
            entry:Hide()
            PP.Refresh()
        end
    end)
    button(entry, "Chat Preview", 118, 142, -386, function()
        if PP.entered then openPreview(PP.entered) end
    end)

    notes = window("PartyPlannerNotes", "Manual requests", 470, 262, "FULLSCREEN_DIALOG")
    notes.list = scroller(notes, 12, -47, 425, 128)
    notes.input = CreateFrame("EditBox", nil, notes, "InputBoxTemplate")
    notes.input:SetSize(425, 24)
    notes.input:SetPoint("TOPLEFT", 21, -183)
    notes.input:SetAutoFocus(false)
    notes.input:SetMaxLetters(80)
    notes.input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    notes.input:SetScript("OnTextChanged", function() notes.status:SetText("") end)
    notes.status = label(notes, "GameFontDisableSmall", 17, -209)
    local function editNote(remove)
        if not PP.Note(noteDungeon, noteDrop, notes.input:GetText(), remove) then
            notes.status:SetText("Enter the character's full name.")
        else
            notes.input:SetText("")
        end
    end
    button(notes, "Add Name", 98, 15, -227, function() editNote(false) end)
    button(notes, "Remove Name", 112, 118, -227, function() editNote(true) end)
    button(notes, "Add Current Party", 144, 238, -227, function() PP.NoteParty(noteDungeon, noteDrop) end)

    preview = window("PartyPlannerPreview", "Chat Preview", 575, 340, "FULLSCREEN_DIALOG")
    local textArea = scroller(preview, 20, -48, 510, 222)
    preview.input = CreateFrame("EditBox", nil, textArea.child)
    preview.input:SetPoint("TOPLEFT")
    preview.input:SetWidth(510)
    preview.input:SetMultiLine(true)
    preview.input:SetAutoFocus(false)
    preview.input:SetFontObject("ChatFontNormal")
    preview.input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    preview.input:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            local plain = chatLines(previewDungeon, previewBoss)
            self:SetText(#plain > 0 and table.concat(plain, "\n") or "No wishes to share.")
        end
        textArea.child:SetHeight(math.max(222, self:GetHeight()))
    end)
    preview.scroll = textArea.scroll
    preview.status = label(preview, "GameFontHighlightSmall", 154, -293)
    button(preview, "Select Text", 120, 19, -282, function()
        preview.input:SetFocus()
        preview.input:HighlightText()
    end)
    preview.send = button(preview, "Send Next Line", 118, 433, -282, function()
        local line = preview.messages[preview.nextLine]
        if not line then return end
        local distribution = IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and not IsInRaid(LE_PARTY_CATEGORY_INSTANCE)
            and "INSTANCE_CHAT" or IsInGroup() and not IsInRaid() and "PARTY"
        if not distribution then
            preview.status:SetText("Join a party to send.")
            return
        end
        if GetTime() - lastChat < 1.5 then
            preview.status:SetText("Wait a moment before sending again.")
            return
        end
        local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
        send(line, distribution)
        lastChat = GetTime()
        preview.nextLine = preview.nextLine + 1
        preview.status:SetText((preview.nextLine - 1) .. "/" .. #preview.messages .. " lines sent")
        preview.send:SetEnabled(preview.nextLine <= #preview.messages)
    end)
end

function PP.OpenEntry()
    setup()
    entry.loot.scroll:SetVerticalScroll(0)
    entry:Show()
    entry:Raise()
    PP.Refresh()
end

function PP.CloseEntry()
    if entry then entry:Hide() end
end

function PP.ClosePreview()
    if preview then preview:Hide() end
end

SLASH_PARTYPLANNER1 = "/partyplanner"
SLASH_PARTYPLANNER2 = "/pp"
SlashCmdList.PARTYPLANNER = function(arg)
    if not PP.db then return end
    if arg:lower():match("^%s*sync%s*$") then
        PP.SyncDiagnostics()
        return
    end
    setup()
    if arg:lower():match("^%s*loot%s*$") then
        if PP.selected and choosingDungeon then openDungeon(PP.selected) end
        PP.CloseEntry()
        main:Show()
        main:Raise()
    elseif not PP.OpenCurrentDungeonSummary() then
        main:Show()
    end
    PP.Refresh()
end
