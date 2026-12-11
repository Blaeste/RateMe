-- RateMe : LFG (1.8). Voir SPEC_1.8.md §5 A.
-- Notes RateMe dans l'outil de recherche de groupe :
--   * candidats à ton groupe : tête de mort / étoile + note devant le nom, lignes dans l'info-bulle ;
--   * groupes listés dans la recherche : même chose pour le chef du groupe.
-- Hooks posés seulement si les fonctions du jeu existent (PLAYER_LOGIN ou chargement de l'interface).
local ADDON, ns = ...
local L = ns.L
local R = ns.R

local SKULL = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:0|t"
local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t"

local function isSecret(v) return issecretvalue and issecretvalue(v) or false end

local function Enabled()
    return R.db and R.db.settings and R.db.settings.lfg ~= false
end

-- fiche RateMe d'un nom renvoyé par l'outil (ignore les valeurs secrètes)
local function PlayerFor(name)
    if not name or isSecret(name) or type(name) ~= "string" or name == "" then return nil end
    local key = R:FullName(name)
    if not key or R:IsMe(key) then return nil end
    local p = R.db.players[key]
    return p, key
end

-- petit préfixe : tête de mort si signalé, étoile + note si noté
local function Tag(p)
    if not p then return nil end
    local parts = {}
    if R:IsFlagged(p) then parts[#parts + 1] = SKULL end
    if (p.rating or 0) > 0 then
        parts[#parts + 1] = STAR .. "|cffffd100" .. string.format("%.1f", p.rating) .. "|r"
    end
    if #parts == 0 then return nil end
    return table.concat(parts, " ")
end

local function AddTooltipLines(tt, p)
    if not tt or not p then return end
    local added = false
    if p.avoid then tt:AddLine("|cffff3333" .. L["RateMe : À ÉVITER"] .. "|r"); added = true end
    if (p.rating or 0) > 0 then
        tt:AddLine(L["RateMe : %s"]:format(R:Stars(p.rating) .. " |cffffd100" .. p.rating .. "/5|r"))
        added = true
    end
    local flags = R.FlagsText and R:FlagsText(p) or ""
    if flags ~= "" then tt:AddLine(flags, 1, 1, 1, true); added = true end
    if p.note and not isSecret(p.note) then tt:AddLine(p.note, 1, 1, 1, true); added = true end
    if added then tt:Show() end   -- recalcule la taille de l'info-bulle
end

---------------------------------------------------------------------------
-- Candidats (LFGListApplicationViewer)
---------------------------------------------------------------------------
local function ApplicantName(appID, memberIdx)
    if not (C_LFGList and C_LFGList.GetApplicantMemberInfo) then return nil end
    local ok, a = pcall(C_LFGList.GetApplicantMemberInfo, appID, memberIdx)
    if not ok then return nil end
    if type(a) == "table" then a = a.name end   -- certaines versions renvoient une table
    return a
end

local function OnApplicantEnter(member)
    if not Enabled() or not member.RateMeKey then return end
    AddTooltipLines(GameTooltip, R.db.players[member.RateMeKey])
end

local function UpdateApplicantMember(member, appID, memberIdx)
    if not member then return end
    member.RateMeKey = nil
    if not Enabled() then return end
    local p, key = PlayerFor(ApplicantName(appID, memberIdx))
    if not p then return end
    member.RateMeKey = key
    if not member.RateMeHooked and member.HookScript then
        member:HookScript("OnEnter", OnApplicantEnter)
        member.RateMeHooked = true
    end
    local tag = Tag(p)
    local fs = member.Name
    if tag and fs and fs.GetText then
        local txt = fs:GetText()
        if txt and not isSecret(txt) then fs:SetText(tag .. " " .. txt) end
    end
end

---------------------------------------------------------------------------
-- Résultats de recherche (chef du groupe)
---------------------------------------------------------------------------
local function LeaderOf(resultID)
    if not resultID or not (C_LFGList and C_LFGList.GetSearchResultInfo) then return nil end
    local ok, info = pcall(C_LFGList.GetSearchResultInfo, resultID)
    if not ok or type(info) ~= "table" then return nil end
    return info.leaderName
end

local function UpdateSearchEntry(entry)
    if not entry then return end
    local p = Enabled() and PlayerFor(LeaderOf(entry.resultID)) or nil
    local tag = Tag(p)
    if not tag then
        if entry.RateMeTag then entry.RateMeTag:Hide() end
        return
    end
    if not entry.RateMeTag then
        local fs = entry:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        if entry.DataDisplay then
            fs:SetPoint("RIGHT", entry.DataDisplay, "LEFT", -4, 0)
        else
            fs:SetPoint("RIGHT", entry, "RIGHT", -120, 0)
        end
        entry.RateMeTag = fs
    end
    entry.RateMeTag:SetText(tag)
    entry.RateMeTag:Show()
end

local function SearchTooltip(tooltip, resultID)
    if not Enabled() then return end
    local p = PlayerFor(LeaderOf(resultID))
    AddTooltipLines(tooltip or GameTooltip, p)
end

---------------------------------------------------------------------------
-- Pose des hooks (une seule fois chacun, seulement si la fonction existe)
---------------------------------------------------------------------------
local HOOKS = {
    LFGListApplicationViewer_UpdateApplicantMember = UpdateApplicantMember,
    LFGListSearchEntry_Update = UpdateSearchEntry,
    LFGListUtil_SetSearchEntryTooltip = SearchTooltip,
}
local done = {}

local function Safe(fn)
    return function(...) pcall(fn, ...) end    -- une erreur ici ne doit jamais casser l'outil du jeu
end

local function TryHook()
    if not hooksecurefunc then return true end
    local all = true
    for name, fn in pairs(HOOKS) do
        if not done[name] then
            if type(_G[name]) == "function" then
                hooksecurefunc(name, Safe(fn))
                done[name] = true
            else
                all = false
            end
        end
    end
    return all
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(self, event)
    -- l'outil peut être dans une interface chargée à la demande (Blizzard_GroupFinder…) : on réessaie à chaque chargement
    if event == "PLAYER_LOGIN" or event == "ADDON_LOADED" then
        if TryHook() then self:UnregisterAllEvents() end
    end
end)
