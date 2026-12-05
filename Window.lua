local _, PP = ...
local filters = { "All Loot", "Cloth", "Leather", "Mail", "Plate", "Weapons", "Accessories", "Other", "Wanted Only" }
local filter, selectedBoss, choosingDungeon = 1, nil, false
local main, entry, notes, preview
local noteDungeon, noteDrop, previewDungeon, previewBoss
local dirtyItems, lastChat = false, -10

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
        widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
        list.rows[index] = widget
    end
    widget:SetSize(list.width, height)
    widget:SetPoint("TOPLEFT", list.child, "TOPLEFT", 0, -y)
    widget.name:SetWidth(list.width - 40)
    widget.detail:SetWidth(list.width - 40)
    widget.icon:Hide()
    widget.star:Hide()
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
    widget.name:SetWidth(list.width - (browse and 130 or 40))
    widget.detail:SetWidth(list.width - (browse and 130 or 40))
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
        widget.star:SetText(PP.Mine(dungeon, drop) and "Wanted" or "I Want This")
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

local function bossHeading(list, index, y, boss)
    local header = row(list, index, y, 26)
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

local function refreshMain()
    if not main:IsShown() then return end
    local dungeon = PP.selected
    main.dungeon:SetText(dungeon and dungeon.name or "Choose dungeon")
    main.filter:SetText(filters[filter])
    main.status:SetText(dungeon and PP.Status(dungeon) or "No dungeon loot available")
    local leftCount, leftY, rightCount, y = 0, 0, 0, 0
    if choosingDungeon then
        local lastBracket
        for _, choice in ipairs(PP.dungeons) do
            local bracket = choice.bracket or "unknown"
            if bracket ~= lastBracket then
                leftCount = leftCount + 1
                local header = row(main.left, leftCount, leftY, 26)
                header.name:SetText(choice.bracket and ("Levels %d-%d"):format(bracket, bracket + 9) or "Level unknown")
                header.name:SetTextColor(0.99, 0.79, 0.42)
                leftY, lastBracket = leftY + 26, bracket
            end
            leftCount = leftCount + 1
            local widget = row(main.left, leftCount, leftY, 39)
            widget.name:SetText(choice.name)
            widget.detail:SetText(choice.level)
            widget:SetScript("OnClick", function()
                choosingDungeon, selectedBoss = false, nil
                main.left.scroll:SetVerticalScroll(0)
                main.right.scroll:SetVerticalScroll(0)
                PP.Select(choice)
            end)
            leftY = leftY + 39
        end
    elseif dungeon then
        for i = 1, #dungeon.bosses + 1 do
            local boss = dungeon.bosses[i - 1]
            local widget = row(main.left, i, (i - 1) * 28, 28)
            widget.name:SetText(boss and boss.name or "All bosses")
            if selectedBoss == boss then widget.name:SetTextColor(0.99, 0.79, 0.42) end
            widget:SetScript("OnClick", function()
                selectedBoss = boss
                main.right.scroll:SetVerticalScroll(0)
                PP.Refresh()
            end)
            leftCount = i
        end
        leftY = leftCount * 28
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
    main.dungeon = button(main, "Choose dungeon", 235, 15, -46, function()
        choosingDungeon = not choosingDungeon
        main.left.scroll:SetVerticalScroll(0)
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
    main.status = label(main, "GameFontHighlightSmall", 16, -502)
    local auto = CreateFrame("CheckButton", nil, main, "UICheckButtonTemplate")
    auto:SetPoint("TOPLEFT", 12, -518)
    auto:SetChecked(PP.db.autoOpen ~= false)
    auto:SetScript("OnClick", function(self) PP.db.autoOpen = self:GetChecked() and true or false end)
    local autoText = label(main, "GameFontHighlightSmall", 43, -529)
    autoText:SetText("Auto-open on dungeon entry")
    button(main, "Clear My Wishes", 120, 536, -520, function()
        local dungeon = PP.selected
        if dungeon then StaticPopup_Show("PARTYPLANNER_CLEAR", "your wishes", dungeon.name, { dungeon = dungeon }) end
    end)
    button(main, "Clear Manual Notes", 133, 661, -520, function()
        local dungeon = PP.selected
        if dungeon then StaticPopup_Show("PARTYPLANNER_CLEAR", "manual notes", dungeon.name, { dungeon = dungeon, notes = true }) end
    end)

    entry = window("PartyPlannerEntry", "Dungeon wishes", 620, 426)
    entry.status = label(entry, "GameFontHighlightSmall", 16, -44)
    entry.loot = scroller(entry, 14, -68, 572, 306)
    button(entry, "Browse Loot", 118, 16, -386, function()
        if PP.entered then
            selectedBoss, choosingDungeon = nil, false
            PP.Select(PP.entered)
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
            notes.status:SetText("Enter a character name or Name-Realm.")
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
        main:Show()
    elseif PP.entered then
        PP.OpenEntry()
    else
        main:Show()
    end
    PP.Refresh()
end
