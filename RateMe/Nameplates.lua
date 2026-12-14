-- Résumé RateMe sur les nameplates des joueurs
-- Mode (settings.plates) : "all" étoiles + flags ; "bad" seulement les signalés ; "off" rien
-- Réglages fins (settings.np) : ancre, décalage, taille, opacité, contenu, quand afficher
local ADDON, ns = ...
local L = ns.L
local R = ns.R
local P = {}
ns.Plates = P

local SKULL = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:14|t"
local FONT = "Fonts\\ARIALN.TTF"

-- ancre choisie -> { point du résumé, point de la nameplate, décalage de base x, y }
P.ANCHORS = {
    TOP    = { "BOTTOM", "TOP", 0, 2 },
    BOTTOM = { "TOP", "BOTTOM", 0, -2 },
    LEFT   = { "RIGHT", "LEFT", -4, 0 },
    RIGHT  = { "LEFT", "RIGHT", 4, 0 },
    CENTER = { "CENTER", "CENTER", 0, 0 },
}

local function NP() return R.db.settings.np end

local function GetTag(plate)
    local t = plate.RateMeTag
    if not t then
        t = CreateFrame("Frame", nil, plate)
        t:SetSize(1, 1)
        t:SetFrameStrata("HIGH")
        t.text = t:CreateFontString(nil, "OVERLAY")
        t.text:SetFont(FONT, 11, "")            -- une police AVANT tout SetText (sinon erreur WoW)
        t.text:SetTextColor(0.92, 0.92, 0.96)
        t.text:SetShadowOffset(1, -1)
        -- fond sombre derrière le texte + barre de couleur à gauche
        t.bg = t:CreateTexture(nil, "BACKGROUND")
        t.bg:SetColorTexture(0.05, 0.045, 0.04, 0.85)
        t.bg:SetAllPoints()
        t.edge = ns.Kit.Border(t, { 0.27, 0.26, 0.24 }, 1, "BACKGROUND")   -- fin bord gris, avec le fond
        t.bar = t:CreateTexture(nil, "ARTWORK")
        t.bar:SetPoint("TOPLEFT")
        t.bar:SetPoint("BOTTOMLEFT")
        t.bar:SetWidth(2)
        plate.RateMeTag = t
    end
    return t
end

-- Applique ancre / taille / style au résumé (après SetText : la taille suit le texte)
function P:Style(t, plate)
    local np = NP()
    local a = self.ANCHORS[np.anchor] or self.ANCHORS.TOP
    t.text:SetFont(FONT, np.size, "")
    t.text:ClearAllPoints()
    t.text:SetPoint("CENTER", t, "CENTER", np.bar and 1 or 0, 0)
    local w = (t.text:GetStringWidth() or 0) + (np.bar and 13 or 10)
    local h = (t.text:GetStringHeight() or np.size) + 6
    t:SetSize(math.max(w, 12), math.max(h, np.size + 6))
    t:ClearAllPoints()
    t:SetPoint(a[1], plate, a[2], a[3] + np.x, a[4] + np.y)
    t.bg:SetShown(np.bg)
    t.edge:SetShown(np.bg and true or false)
    t.bar:SetShown(np.bar)
    t:SetAlpha(np.alpha)
end

local function RatingText(p, np)
    local r = p.rating or 0
    if r <= 0 then return nil end
    local parts = {}
    if np.stars then parts[#parts + 1] = R:Stars(r, np.size - 1) end
    if np.number then parts[#parts + 1] = "|cffffd100" .. string.format("%.1f", r) .. "|r" end
    if #parts == 0 then return nil end
    return table.concat(parts, " ")
end

-- Étiquette verte « Nouveau » (niveau max atteint récemment), si activée dans les réglages
local function NewText(p, np)
    if np.new == false or not R.IsNew or not R:IsNew(p) then return nil end
    return "|cff33ff99" .. L["Nouveau"] .. "|r"
end

-- Texte à afficher pour un joueur (nil = rien)
function P:TextFor(p)
    local mode = R.db.settings.plates
    if mode == "off" then return nil end
    local np = NP()

    if R:IsFlagged(p) then
        local s
        if np.bad then
            local labels = {}
            if p.avoid then labels[#labels + 1] = L["À éviter"] end
            for _, f in ipairs(R.FLAGS) do
                if f.bad and p.flags and p.flags[f.key] and #labels < 3 then labels[#labels + 1] = R:FlagLabel(f) end
            end
            for _, l in ipairs(R:SharedBadLabels(p)) do
                if #labels < 3 then labels[#labels + 1] = l end
            end
            s = SKULL .. " |cffff3030" .. table.concat(labels, ", ") .. "|r"
        else
            s = SKULL .. " |cffff3030" .. L["Signalé"] .. "|r"
        end
        if np.reporters and not (p.avoid or R:HasBadFlag(p)) then
            -- signalé uniquement par des amis : on dit par qui
            s = s .. " |cffd8c8a8(" .. table.concat(R:SharedReporters(p), ", ") .. ")|r"
        end
        local rt = RatingText(p, np)
        if rt then s = s .. " " .. rt end
        local nt = NewText(p, np)
        if nt then s = s .. " " .. nt end
        return s
    end

    if mode == "bad" then return nil end
    local parts = {}
    local rt = RatingText(p, np)
    if rt then parts[#parts + 1] = rt end
    if np.good and p.flags then
        for _, f in ipairs(R.FLAGS) do
            if not f.bad and p.flags[f.key] then parts[#parts + 1] = "|cff55ff55" .. R:FlagLabel(f) .. "|r" break end
        end
    end
    local nt = NewText(p, np)
    if nt then parts[#parts + 1] = nt end
    if #parts == 0 then return nil end
    return table.concat(parts, " ")
end

-- Le moment est-il bon pour afficher ? (combat, instance / monde)
function P:Allowed()
    local np = NP()
    if not np.combat and (P.inCombat or InCombatLockdown()) then return false end
    if np.where ~= "all" then
        local inInstance, kind = IsInInstance()
        local inside = inInstance and kind ~= "none"
        if np.where == "instance" and not inside then return false end
        if np.where == "world" and inside then return false end
    end
    return true
end

-- Dessine le résumé de `p` sur `plate` (sert aussi à l'aperçu de l'onglet Nameplates)
function P:Render(plate, p, force)
    local text = p and (force or self:Allowed()) and self:TextFor(p)
    if text then
        local t = GetTag(plate)
        t.text:SetFont(FONT, NP().size or 11, "")
        t.text:SetText(text)
        if R:IsFlagged(p) then
            t.bar:SetColorTexture(1, 0.33, 0.33, 1)
        else
            t.bar:SetColorTexture(1, 0.82, 0.35, 1)
        end
        self:Style(t, plate)
        t:Show()
        return true
    elseif plate.RateMeTag then
        plate.RateMeTag:Hide()
    end
    return false
end

function P:UpdateUnit(unit)
    if not C_NamePlate or not R.db then return end
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate or (plate.IsForbidden and plate:IsForbidden()) then return end
    local key = R:UnitKey(unit)
    local p = key and R.db.players[key]
    self:Render(plate, (p and not R:IsEnemy(p)) and p or nil)
end

function P:RefreshAll()
    if ns.UI and ns.UI.RefreshPlatePreview then ns.UI:RefreshPlatePreview() end
    if not C_NamePlate or not C_NamePlate.GetNamePlates or not R.db then return end
    for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
        local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
        if unit then
            self:UpdateUnit(unit)
        elseif plate.RateMeTag then
            plate.RateMeTag:Hide()
        end
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("NAME_PLATE_UNIT_ADDED")
f:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
f:RegisterEvent("PLAYER_REGEN_DISABLED")     -- entrée / sortie de combat (option « en combat »)
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:RegisterEvent("PLAYER_ENTERING_WORLD")     -- changement instance / monde
f:SetScript("OnEvent", function(_, event, unit)
    if not R.db then return end
    if event == "NAME_PLATE_UNIT_ADDED" then
        P:UpdateUnit(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate and plate.RateMeTag then plate.RateMeTag:Hide() end
    else
        -- REGEN_DISABLED arrive juste AVANT que InCombatLockdown() passe à true : on suit l'état nous-mêmes
        if event == "PLAYER_REGEN_DISABLED" then P.inCombat = true
        elseif event == "PLAYER_REGEN_ENABLED" then P.inCombat = false end
        P:RefreshAll()
    end
end)
