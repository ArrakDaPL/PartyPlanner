local _, PP = ...

function PP.CreateMinimapButton()
    if not Minimap then return end

    local button = CreateFrame("Button", "PartyPlannerMinimapButton", Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetPoint("CENTER")
    background:SetSize(20, 20)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("CENTER")
    icon:SetSize(21, 21)
    PP.SetDungeonIcon(icon)

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT")

    local angle = tonumber(PP.db.minimapAngle) or math.rad(145)
    local function position()
        local x, y = math.cos(angle), math.sin(angle)
        if GetMinimapShape and GetMinimapShape() == "SQUARE" then
            local edge = math.max(math.abs(x), math.abs(y))
            x, y = x / edge, y / edge
        end
        local radiusX = Minimap:GetWidth() / 2 + 4
        local radiusY = Minimap:GetHeight() / 2 + 4
        button:ClearAllPoints()
        button:SetPoint("CENTER", Minimap, "CENTER", x * radiusX, y * radiusY)
    end
    local function drag()
        local mx, my = Minimap:GetCenter()
        if not mx or not my then return end
        local cursorX, cursorY = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        angle = math.atan2(cursorY / scale - my, cursorX / scale - mx)
        position()
    end
    local dragged
    button:SetScript("OnMouseDown", function() dragged = false end)
    button:SetScript("OnDragStart", function(self)
        dragged = true
        GameTooltip:Hide()
        self:SetScript("OnUpdate", drag)
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        drag()
        PP.db.minimapAngle = angle
    end)
    button:SetScript("OnClick", function(_, mouse)
        if not dragged then
            SlashCmdList.PARTYPLANNER(mouse == "RightButton" and "loot" or "")
        end
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("PartyPlanner")
        GameTooltip:AddLine("Left-click to open")
        GameTooltip:AddLine("Right-click to browse loot")
        GameTooltip:AddLine("Drag to move")
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    position()
end
