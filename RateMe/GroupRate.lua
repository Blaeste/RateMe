-- RateMe : popup « Noter ton groupe » à la fin du groupe + toast quand un joueur part en cours de route
local ADDON, ns = ...
local L = ns.L
local R = ns.R
local UI = ns.UI
local G = {}
ns.GroupRate = G

-- Temps minimum passé AVEC CHAQUE joueur (pas juste la durée du groupe) :
-- un mage qui passe 1 min pour un portail ou un groupe d'échange ne compte pas.
-- Seuils réglables (Options) : settings.popupMinInstance (défaut 3 min si la session est passée
-- par une instance) et settings.popupMinWorld (défaut 5 min en monde ouvert : trade, TP, invocation...)
local MIN_RUN = 60              -- historique des groupes : au moins 1 min ensemble
local MAX_MEMBERS = 10          -- pas de popup géant en raid 40
local TICK = 20                 -- mise à jour des présences pendant qu'on est groupé

-- session en cours : pour chaque joueur, première et dernière fois vu dans le groupe
local session = { members = {}, order = {}, instance = nil, zone = nil }

local function ResetSession()
    session.members, session.order, session.instance, session.zone = {}, {}, nil, nil
end

local function TrackRoster()
    if not IsInGroup() then return end
    local now = time()
    if not session.zone then session.zone = GetRealZoneText() end   -- zone au début de la session
    if IsInInstance() then session.instance = GetRealZoneText() end
    for key in pairs(R.roster) do
        local m = session.members[key]
        if m then
            m.last = now
        else
            session.members[key] = { first = now, last = now }
            session.order[#session.order + 1] = key
        end
    end
end

local function LongEnough(m)
    local s = R.db.settings
    local min
    if session.instance then min = s.popupMinInstance or 180 else min = s.popupMinWorld or 300 end
    return m and (m.last - m.first) >= min
end

-- Historique (B) : une entrée par joueur et par session, s'il est resté au moins MIN_RUN s
local function LogRun(key)
    local m = session.members[key]
    if not m or m.logged or (m.last - m.first) < MIN_RUN or not R.AddGroupRun then return end
    m.logged = true
    local where = session.instance or session.zone
    if where == "" then where = nil end
    R:AddGroupRun(key, { t = m.first, d = m.last - m.first, where = where, inst = session.instance ~= nil })
end

-- joueurs restés assez longtemps avec toi (sauf ceux déjà notés via le toast de départ)
local function Qualified()
    local list = {}
    for _, key in ipairs(session.order) do
        local m = session.members[key]
        if LongEnough(m) and not m.rated then list[#list + 1] = key end
    end
    return list
end

-- un joueur quitte le groupe pendant que tu y restes : toast discret « Noter ? »
-- Attente de LEAVE_DELAY s : si un autre joueur part entre-temps, le groupe se défait
-- (fin de donjon) et le popup de fin de groupe s'en chargera.
local LEAVE_DELAY = 10
local lastLeave = 0

local function OfferLeaver(key, at)
    local m = session.members[key]
    if not m or m.offered or lastLeave ~= at or not IsInGroup() then return end
    m.offered = true
    local where = session.instance
    ns.Alerts:Toast(key, L["%s a quitté le groupe"]:format(R:ColorName(key)),
        L["Clic : noter  ·  clic droit : ignorer"], "info", function(now)     -- now : clé actuelle (nom corrigé entre-temps)
            m.rated = true   -- ne réapparaîtra pas dans le popup de fin de groupe
            G:Show({ now or key }, where, "a quitté le groupe")   -- clé : traduite dans G:Show
        end)
end

local function OnMemberLeft(key, at)
    local m = session.members[key]
    if not R.db.settings.popup or not LongEnough(m) or m.offered then return end
    if not ns.Alerts or not R.db.players[key] then return end
    if (GetNumGroupMembers() or 0) > MAX_MEMBERS then return end   -- pas en raid
    C_Timer.After(LEAVE_DELAY, function() OfferLeaver(key, at) end)
end

function G:Trigger()
    for _, key in ipairs(session.order) do LogRun(key) end
    if R.db.settings.popup then
        local list, where = Qualified(), session.instance
        if #list > 0 and #list <= MAX_MEMBERS then
            C_Timer.After(1.5, function() G:Show(list, where) end)   -- petit délai après le chargement
        end
    end
    ResetSession()
end

---------------------------------------------------------------------------
-- Fenêtre
---------------------------------------------------------------------------
local ROW_H = 30

function G:Create()
    if self.frame then return end
    local C, F = UI.C, UI.F
    local d = UI:MakeDialog("RateMeGroupFrame", 470, 100, L["Noter ton groupe"])
    d:ClearAllPoints()
    d:SetPoint("TOP", 0, -140)
    self.frame = d

    d.sub = UI.Text(d, F.s)
    d.sub:SetPoint("TOPLEFT", 14, -32)

    d.rows = {}
    for i = 1, MAX_MEMBERS do
        local row = CreateFrame("Frame", nil, d)
        row:SetSize(450, ROW_H)
        row:SetPoint("TOPLEFT", 10, -50 - (i - 1) * ROW_H)
        ns.Kit.Row(row)
        row:SetLights(i)
        row.class = ns.Kit.ClassIcon(row, 22)
        row.class:SetPoint("LEFT", 4, 0)
        row.name = UI.Text(row, F.n)
        row.name:SetPoint("LEFT", 33, 0)
        row.name:SetWidth(118)
        row.name:SetWordWrap(false)

        row.stars = {}
        for s = 1, 5 do
            local b = CreateFrame("Button", nil, row)
            b:SetSize(18, 18)
            b:SetPoint("LEFT", row, "LEFT", 158 + (s - 1) * 22, 0)
            b.tex = b:CreateTexture(nil, "ARTWORK")
            b.tex:SetAllPoints()
            b.tex:SetTexture(R.STAR)
            b:SetScript("OnClick", function()
                local p = R.db.players[row.key]
                local cur = p and math.floor((p.rating or 0) + 0.5) or 0
                R:QuickRate(row.key, cur == s and 0 or s)
                G:RefreshRow(row)
            end)
            b:SetScript("OnEnter", function()
                for j, sb in ipairs(row.stars) do
                    sb.tex:SetDesaturated(j > s)
                    sb.tex:SetAlpha(j <= s and 1 or 0.25)
                end
            end)
            b:SetScript("OnLeave", function() G:RefreshRow(row) end)
            row.stars[s] = b
        end

        row.skull = UI.Pill(row, 78, 18, "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:12|t " .. L["Éviter"], C.red)
        row.skull:SetPoint("LEFT", row, "LEFT", 280, 0)
        row.skull:SetScript("OnClick", function(s)
            R:SetAvoid(row.key, not s.on)
            G:RefreshRow(row)
        end)

        row.card = UI.Button(row, 72, 20, L["Fiche"])
        row.card:SetPoint("RIGHT", -6, 0)
        row.card:SetScript("OnClick", function() UI:Open(row.key) end)

        d.rows[i] = row
    end

    d.done = UI.Button(d, 120, 22, L["Terminé"], "accent")
    d.done:SetScript("OnClick", function() d:Hide() end)
    d.never = UI.Button(d, 150, 22, L["Ne plus proposer"])
    d.never:SetScript("OnClick", function()
        R.db.settings.popup = false
        R.Print(L["popup de fin de groupe désactivé (/rate popup pour le remettre)."])
        d:Hide()
    end)
end

function G:RefreshRow(row)
    local p = R.db.players[row.key]
    if not p then return end
    local r, g, b = R:ClassColor(p.class)
    row.class:SetClass(p.class)
    row.name:SetText(R.ShortName(row.key))
    row.name:SetTextColor(r, g, b)
    local v = math.floor((p.rating or 0) + 0.5)
    for s, btn in ipairs(row.stars) do
        btn.tex:SetDesaturated(s > v)
        btn.tex:SetAlpha(s <= v and 1 or 0.25)
    end
    row.skull:SetOn(p.avoid and true or false)
end

function G:Show(list, where, reason)
    self:Create()
    local d = self.frame
    local n = 0
    for i, row in ipairs(d.rows) do
        local key = list[i]
        if key and R.db.players[key] then
            n = n + 1
            row.key = key
            self:RefreshRow(row)
            row:Show()
        else
            row:Hide()
        end
    end
    if n == 0 then return end
    local head = reason and (L[reason] .. (where and (" (" .. where .. ")") or "") .. "  ·  ")
        or (where and (L["Fin de %s"]:format(where) .. "  ·  ") or "")
    d.sub:SetText(head .. L["Une étoile = note rapide (affine ensuite dans la fiche)"])
    d:SetHeight(50 + n * ROW_H + 42)
    d.done:ClearAllPoints()
    d.done:SetPoint("BOTTOMRIGHT", -16, 14)
    d.never:ClearAllPoints()
    d.never:SetPoint("BOTTOMLEFT", 16, 14)
    d:Show()
end

-- fiche renommée pendant que la fenêtre est ouverte : sinon une étoile recréerait l'ancien nom
function G:OnRenamed(from, to)
    if not self.frame then return end
    for _, row in ipairs(self.frame.rows) do
        if row.key == from then row.key = to end
        if row.key == to then self:RefreshRow(row) end
    end
end

-- test : /rate popup test
function G:ShowCurrent()
    TrackRoster()
    if #session.order == 0 then return R.Print(L["tu n'es pas en groupe."]) end
    self:Show(session.order, session.instance)
end

---------------------------------------------------------------------------
-- Détection : fin du groupe
-- On ne propose plus de noter en sortant d'une instance : après un wipe (on sort
-- en esprit) ou entre deux donjons, le groupe est encore là, rien à noter.
-- Le popup vient quand le groupe se termine (tu pars, ou il est dissous).
---------------------------------------------------------------------------
local present = {}   -- roster au scan précédent, pour repérer les départs
hooksecurefunc(R, "ScanGroup", function()
    if IsInGroup() then
        TrackRoster()
        -- Core garde les anciens membres pendant un écran de chargement : pas de faux départ
        local left = {}
        for key in pairs(present) do
            if not R.roster[key] then left[#left + 1] = key end
        end
        if #left > 0 then
            for _, key in ipairs(left) do LogRun(key) end
            lastLeave = GetTime()   -- tout départ (même court) annule les toasts en attente
            if #left == 1 then OnMemberLeft(left[1], lastLeave) end
        end
        present = {}
        for key in pairs(R.roster) do present[key] = true end
    else
        present = {}
        if #session.order > 0 then G:Trigger() end   -- on vient de quitter le groupe
    end
end)

-- les présences avancent même sans changement de roster
C_Timer.NewTicker(TICK, function()
    if IsInGroup() then TrackRoster() end
end)
