-- RateMe : alertes « toast » (joueur signalé à proximité, chuchotement) + bandeau sur la fenêtre d'échange
local ADDON, ns = ...
local L = ns.L
local R = ns.R
local UI = ns.UI
local A = {}
ns.Alerts = A

local SKULL = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8"
local NEAR_COOLDOWN = 3600      -- 1 alerte proximité par joueur et par heure
local WHISPER_COOLDOWN = 600    -- 1 alerte chuchotement par joueur toutes les 10 min
local TOAST_TIME = 7
local MAX_TOASTS = 3

local alertedNear, alertedWhisper = {}, {}

local function CountAlert()
    R.db.stats = R.db.stats or {}
    R.db.stats.alerts = (R.db.stats.alerts or 0) + 1
end

-- Résumé des raisons : "Ninja loot, Toxique (Paul)"
function A:Reasons(p)
    local labels = {}
    if p.avoid then labels[#labels + 1] = L["À éviter"] end
    for _, f in ipairs(R.FLAGS) do
        if f.bad and p.flags and p.flags[f.key] then labels[#labels + 1] = R:FlagLabel(f) end
    end
    for _, l in ipairs(R:SharedBadLabels(p)) do labels[#labels + 1] = l end
    local s = table.concat(labels, ", ")
    local by = R:SharedReporters(p)
    if #by > 0 and not (p.avoid or R:HasBadFlag(p)) then s = s .. "  " .. L["(signalé par %s)"]:format(table.concat(by, ", ")) end
    return s
end

---------------------------------------------------------------------------
-- Toasts
---------------------------------------------------------------------------
local pool, active = {}, {}

local function Layout()
    for i, t in ipairs(active) do
        t:ClearAllPoints()
        t:SetPoint("TOP", UIParent, "TOP", 0, -110 - (i - 1) * 46)
    end
end

local function Release(t)
    for i, x in ipairs(active) do
        if x == t then table.remove(active, i) break end
    end
    t:Hide()
    pool[#pool + 1] = t
    Layout()
end

local function NewToast()
    local t = table.remove(pool)
    if t then return t end
    local C, F = UI.C, UI.F
    t = CreateFrame("Button", nil, UIParent)
    t:SetSize(320, 42)
    t:SetFrameStrata("DIALOG")
    -- pendant le jeu : pierre sombre et fin bord gris, pas de cadre ; un seul accent, le trait de couleur
    ns.Kit.Surface(t, 0.9)
    local bar = UI.Tex(t, "ARTWORK", unpack(C.red))
    bar:SetPoint("TOPLEFT", 3, -3); bar:SetPoint("BOTTOMLEFT", 3, 3); bar:SetWidth(2)
    t.bar = bar
    t.icon = t:CreateTexture(nil, "ARTWORK")
    t.icon:SetSize(26, 26)
    t.icon:SetPoint("LEFT", 11, 0)
    t.title = UI.Text(t, F.n)
    t.title:SetPoint("TOPLEFT", t.icon, "TOPRIGHT", 9, 0)
    t.title:SetWidth(264)
    t.title:SetWordWrap(false)
    t.sub = UI.Text(t, F.s)
    t.sub:SetPoint("BOTTOMLEFT", t.icon, "BOTTOMRIGHT", 9, 0)
    t.sub:SetWidth(264)
    t.sub:SetWordWrap(false)
    local hl = t:CreateTexture(nil, "HIGHLIGHT")
    hl:SetColorTexture(1, 1, 1, 0.05)
    hl:SetAllPoints()

    -- apparition / disparition en fondu
    local ag = t:CreateAnimationGroup()
    local fade = ag:CreateAnimation("Alpha")
    fade:SetFromAlpha(0); fade:SetToAlpha(1); fade:SetDuration(0.25)
    t.fadeIn = ag
    local out = t:CreateAnimationGroup()
    local fo = out:CreateAnimation("Alpha")
    fo:SetFromAlpha(1); fo:SetToAlpha(0); fo:SetDuration(0.4)
    out:SetScript("OnFinished", function() Release(t) end)
    t.fadeOut = out

    t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    t:SetScript("OnClick", function(self, btn)
        if btn == "LeftButton" then
            if self.onClick then self.onClick(self.key)
            elseif self.key then UI:Open(self.key) end
        end
        self.fadeOut:Stop()
        Release(self)
    end)
    return t
end

-- kind = "bad" (rouge) ou "info" (or) ; onClick (optionnel) remplace l'ouverture de la fiche
function A:Toast(key, title, sub, kind, onClick)
    if #active >= MAX_TOASTS then Release(active[1]) end
    local C = UI.C
    local t = NewToast()
    local col = kind == "bad" and C.red or C.gold
    t.bar:SetColorTexture(col[1], col[2], col[3], 1)
    t.icon:SetTexture(kind == "bad" and SKULL or UI.LOGO)
    t.key = key
    t.onClick = onClick   -- remis à nil pour les toasts recyclés
    t.title:SetText(title)
    t.sub:SetText(sub or "")
    t:SetAlpha(1)
    t:Show()
    t.fadeIn:Play()
    active[#active + 1] = t
    Layout()
    local token = {}
    t.token = token
    C_Timer.After(TOAST_TIME, function()
        if t.token == token and t:IsShown() then t.fadeOut:Play() end
    end)
end

function A:OnRenamed(from, to)      -- un clic doit ouvrir la fiche sous son nouveau nom
    for _, t in ipairs(active) do
        if t.key == from then t.key = to end
    end
end

---------------------------------------------------------------------------
-- Déclencheurs
---------------------------------------------------------------------------
function A:CheckNear(unit)
    if not R.db or not R.db.settings.alertNear then return end
    local key = R:UnitKey(unit)
    local p = key and R.db.players[key]
    if not p or not R:IsFlagged(p) or R:IsEnemy(p) then return end
    if R.roster[key] then return end                      -- déjà géré par l'alerte de groupe
    if time() - (alertedNear[key] or 0) < NEAR_COOLDOWN then return end
    alertedNear[key] = time()
    CountAlert()
    self:Toast(key, L["%s est dans le coin"]:format(R:ColorName(key)), self:Reasons(p), "bad")
    PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959)
end

function A:CheckWhisper(sender)
    if not R.db or not R.db.settings.alertWhisper then return end
    local key = R:FullName(sender)
    local p = key and R.db.players[key]
    if not p or not R:IsFlagged(p) then return end
    if time() - (alertedWhisper[key] or 0) < WHISPER_COOLDOWN then return end
    alertedWhisper[key] = time()
    CountAlert()
    local why = self:Reasons(p)
    if R:HidesChat("CHAT_MSG_WHISPER", sender) then why = L["Message masqué"] .. "  ·  " .. why end
    self:Toast(key, L["%s te chuchote"]:format(R:ColorName(key)), why, "bad")
end

---------------------------------------------------------------------------
-- Bandeau sur la fenêtre d'échange
---------------------------------------------------------------------------
function A:TradeBanner()
    if not TradeFrame or not R.db.settings.alertTrade then return end
    local key = R:UnitKey("NPC")
    local p = key and R.db.players[key]
    local b = self.banner
    if not b then
        local C, F = UI.C, UI.F
        b = CreateFrame("Frame", nil, TradeFrame)
        b:SetHeight(30)
        b:SetPoint("BOTTOMLEFT", TradeFrame, "TOPLEFT", 0, 4)
        b:SetPoint("BOTTOMRIGHT", TradeFrame, "TOPRIGHT", 0, 4)
        ns.Kit.Surface(b, 0.9)
        b.bar = UI.Tex(b, "ARTWORK", 1, 1, 1, 1)
        b.bar:SetPoint("TOPLEFT", 3, -3); b.bar:SetPoint("BOTTOMLEFT", 3, 3); b.bar:SetWidth(2)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(20, 20)
        b.icon:SetPoint("LEFT", 10, 0)
        b.text = UI.Text(b, F.n)
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 8, 0)
        b.text:SetPoint("RIGHT", -8, 0)
        b.text:SetWordWrap(false)
        self.banner = b
    end
    if not p then b:Hide() return end
    local C = UI.C
    if R:IsFlagged(p) then
        b.icon:SetTexture(SKULL)
        b.bar:SetColorTexture(unpack(C.red))
        b.text:SetText("|cffff5555" .. L["ATTENTION"] .. "|r  " .. self:Reasons(p))
        CountAlert()
        PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959)
    elseif (p.rating or 0) > 0 or p.note then
        b.icon:SetTexture(UI.LOGO)
        b.bar:SetColorTexture(unpack(C.gold))
        local s = (p.rating or 0) > 0 and (R:Stars(p.rating, 12) .. " " .. p.rating .. "/5") or ""
        if p.note then s = s .. "  " .. UI.hex(C.muted) .. p.note:gsub("\n", " ") .. "|r" end
        b.text:SetText(s)
    else
        b:Hide()
        return
    end
    b:Show()
end

---------------------------------------------------------------------------
-- Événements
---------------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("NAME_PLATE_UNIT_ADDED")
f:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
f:RegisterEvent("PLAYER_TARGET_CHANGED")
f:RegisterEvent("CHAT_MSG_WHISPER")
f:RegisterEvent("TRADE_SHOW")
f:RegisterEvent("TRADE_CLOSED")
f:SetScript("OnEvent", function(_, event, a1, a2)
    if not R.db then return end
    if event == "NAME_PLATE_UNIT_ADDED" then A:CheckNear(a1)
    elseif event == "UPDATE_MOUSEOVER_UNIT" then A:CheckNear("mouseover")
    elseif event == "PLAYER_TARGET_CHANGED" then A:CheckNear("target")
    elseif event == "CHAT_MSG_WHISPER" then A:CheckWhisper(a2)
    elseif event == "TRADE_SHOW" then A:TradeBanner()
    elseif event == "TRADE_CLOSED" and A.banner then A.banner:Hide() end
end)
