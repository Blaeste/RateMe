-- Bouton sur la minimap : clic gauche = ouvrir, glisser = déplacer autour de la minimap
local ADDON, ns = ...
local L = ns.L
local R = ns.R
local M = {}
ns.Minimap = M

local function Position(b)
    local angle = math.rad(R.db.settings.minimapAngle or 200)
    local radius = (Minimap:GetWidth() / 2) + 10
    b:ClearAllPoints()
    b:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

function M:Create()
    if self.button then return end
    local b = CreateFrame("Button", "RateMeMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ns.UI.LOGO_ROUND)
    icon:SetSize(21, 21)
    icon:SetPoint("TOPLEFT", 6, -5)
    b.icon = icon

    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    b:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" then
            SlashCmdList.RATEME("note")      -- clic droit : fiche de ta cible
        else
            ns.UI:Toggle()
        end
    end)

    b:SetScript("OnDragStart", function(s)
        s:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            R.db.settings.minimapAngle = math.deg(math.atan2(cy - my, cx - mx))
            Position(s)
        end)
    end)
    b:SetScript("OnDragStop", function(s) s:SetScript("OnUpdate", nil) end)

    b:SetScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_LEFT")
        GameTooltip:AddLine("|T" .. ns.UI.LOGO .. ":16|t RateMe")
        GameTooltip:AddLine(L["Clic gauche : ouvrir la liste"], 1, 1, 1)
        GameTooltip:AddLine(L["Clic droit : noter ma cible"], 1, 1, 1)
        GameTooltip:AddLine(L["Glisser : déplacer le bouton"], 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    self.button = b
end

function M:Update()
    self:Create()
    if R.db.settings.minimap then
        Position(self.button)
        self.button:Show()
    else
        self.button:Hide()
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function() M:Update() end)
