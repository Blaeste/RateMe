-- RateMe : Level60 (1.8). Voir SPEC_1.8.md §5 F.
-- Date du passage au niveau 60, lue dans le haut fait « Master <classe> » des joueurs croisés
-- (« atteindre le niveau 60 pour la première fois »), par une comparaison de hauts faits.
-- Forever n'a pas les hauts faits « Niveau 60/70/80 » (11, 12, 13) du jeu classique.
-- Ces hauts faits sont liés au COMPTE : pour un 2e personnage de la même classe, la date est celle
-- du premier. R:Set60 refuse donc une date antérieure à un moment où on a vu le joueur sous 60.
--   * une seule demande à la fois, 2 s minimum entre deux, abandon au bout de 3 s ;
--   * jamais pendant que la fenêtre de hauts faits ou l'inspection du jeu sont ouvertes ;
--   * tout est protégé : le serveur peut ne pas fournir ces données, le module se tait alors.
-- Aucun texte affiché ici (l'affichage est fait par Core/UI via R:Since60Text).
local ADDON, ns = ...
local R = ns.R

local ACH_LEVEL = 60
local ACH_BY_CLASS = {
    WARRIOR = 61501, DRUID = 61504, HUNTER = 61993, MAGE = 61996, PALADIN = 61999,
    PRIEST = 62002, ROGUE = 62005, SHAMAN = 62008, WARLOCK = 62011,
}
local MIN_GAP = 2                  -- s entre deux demandes
local TIMEOUT = 3                  -- s d'attente de INSPECT_ACHIEVEMENT_READY
local RETRY_AFTER = 30 * 86400     -- on redemande au bout de 30 jours
local RETRY_SILENT = 86400         -- ... ou d'un jour si le serveur n'a pas répondu
local DATA_VERSION = 2             -- 2 = hauts faits par classe (1.8.2)
local QUEUE_MAX = 20
local DELAY = 0.5                  -- laisse Core créer la fiche avant de la lire

local M = { queue = {}, queued = {}, busy = nil, last = 0, scheduled = false }
ns.Level60 = M

local function isSecret(v) return issecretvalue and issecretvalue(v) or false end
local function clean(v) if v == nil or isSecret(v) then return nil end return v end

local function Enabled()
    return R.db and R.db.settings and R.db.settings.lvl60 ~= false
end

-- haut fait à lire pour cette unité, ou nil (classe inconnue, haut fait absent de ce client)
local function AchFor(unit)
    local id = ACH_BY_CLASS[clean(select(2, UnitClass(unit))) or ""]
    if not id then return nil end
    if C_AchievementInfo and C_AchievementInfo.IsValidAchievement then
        local ok, valid = pcall(C_AchievementInfo.IsValidAchievement, id)
        if ok and not valid then return nil end
    end
    return id
end

local function HasAPI()
    return (R.MAX_LEVEL or 60) == ACH_LEVEL
        and type(SetAchievementComparisonUnit) == "function"
        and type(GetAchievementComparisonInfo) == "function"
        and type(ClearAchievementComparisonUnit) == "function"
end

-- ne pas voler la comparaison aux fenêtres du jeu
local function BlizzardBusy()
    local ach = _G.AchievementFrame
    if ach and ach.IsShown and ach:IsShown() then return true end
    local insp = _G.InspectFrame
    if insp and insp.IsShown and insp:IsShown() then return true end
    return false
end

local function InCombat()
    return (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player"))
end

-- l'unité correspond-elle à un joueur à interroger ? (sans exiger la fiche : elle peut arriver juste après)
local function UnitOK(unit)
    if not unit or not UnitExists(unit) then return nil end
    local key = R:UnitKey(unit)
    if not key then return nil end
    local lvl = clean(UnitLevel(unit))
    if not lvl or lvl ~= (R.MAX_LEVEL or 60) then return nil end
    if R.UnitIsEnemyFaction and R:UnitIsEnemyFaction(unit) then return nil end
    if type(CanInspect) == "function" then
        local ok, can = pcall(CanInspect, unit)
        if not ok or not clean(can) then return nil end
    end
    if not AchFor(unit) then return nil end
    return key
end

-- la fiche existe et n'a pas été interrogée depuis 30 jours
local function Due(key)
    local p = R.db.players[key]
    if not p then return false end
    return not p.achAt or time() - p.achAt > RETRY_AFTER
end

-- retrouve une unité valide pour une clé (la cible ou le survol ont pu changer)
local function FindUnit(key)
    local list = { "target", "mouseover", "focus" }
    if IsInRaid and IsInRaid() then
        for i = 1, 40 do list[#list + 1] = "raid" .. i end
    else
        for i = 1, 4 do list[#list + 1] = "party" .. i end
    end
    for _, u in ipairs(list) do
        if UnitExists(u) and R:UnitKey(u) == key then return u end
    end
end

local Process

local function Schedule(delay)
    if M.scheduled then return end
    M.scheduled = true
    C_Timer.After(delay, function()
        M.scheduled = false
        if not pcall(Process) then M.busy = nil end   -- une erreur ne doit jamais bloquer la file
    end)
end

-- t = date lue ou nil ; silent = le serveur n'a pas répondu
local function Finish(key, t, silent)
    M.busy = nil
    M.last = GetTime()
    -- ne pas effacer une comparaison ouverte entre-temps par l'utilisateur
    if not BlizzardBusy() then pcall(ClearAchievementComparisonUnit) end
    local p = key and R.db.players[key]
    if p then
        p.achAt = time() - (silent and RETRY_AFTER - RETRY_SILENT or 0)
        if t then R:Set60(key, t, "ach") end      -- Set60 appelle lui-même R:Changed(true) si la date change
    end
    if #M.queue > 0 then Schedule(MIN_GAP) end
end

-- abandon sans rien enregistrer (la fenêtre du jeu a pris la main) : le joueur sera redemandé plus tard
local function Abort()
    M.busy = nil
    M.last = GetTime()
    if #M.queue > 0 then Schedule(5) end
end

-- lit la réponse du serveur
local function Read()
    local b = M.busy
    if not b then return end
    if BlizzardBusy() then Abort() return end   -- la réponse peut être celle de la fenêtre du jeu
    local t
    local ok, completed, month, day, year = pcall(GetAchievementComparisonInfo, b.ach)
    if ok then
        completed, month, day, year = clean(completed), tonumber(clean(month)), tonumber(clean(day)), tonumber(clean(year))
        if year and year >= 2000 then year = year - 2000 end
        if completed and month and day and year and month >= 1 and month <= 12 and day >= 1 and day <= 31 and year >= 4 then
            local okT, stamp = pcall(time, { year = 2000 + year, month = month, day = day, hour = 12 })
            -- refuse une date dans le futur (marge d'un jour pour les fuseaux horaires)
            if okT and stamp and stamp <= time() + 86400 then t = math.min(stamp, time()) end
        end
    end
    Finish(b.key, t)
end

function Process()
    if M.busy or #M.queue == 0 then return end
    if not Enabled() or not HasAPI() then
        wipe(M.queue); wipe(M.queued)
        return
    end
    local wait = MIN_GAP - (GetTime() - M.last)
    if wait > 0 then Schedule(wait) return end
    if InCombat() or BlizzardBusy() then Schedule(5) return end   -- on garde la file, on réessaie plus tard

    local key = table.remove(M.queue, 1)
    M.queued[key] = nil
    local unit = FindUnit(key)
    if not unit or UnitOK(unit) ~= key or not Due(key) then
        if #M.queue > 0 then Schedule(0.1) end
        return
    end
    local ok = pcall(SetAchievementComparisonUnit, unit)
    if not ok then
        Finish(key, nil, true)   -- refusé : on note quand même la tentative (pas de nouvel essai avant un jour)
        return
    end
    local b = { key = key, ach = AchFor(unit), guid = clean(UnitGUID and UnitGUID(unit)) }
    M.busy = b
    C_Timer.After(TIMEOUT, function()
        if M.busy == b then if not pcall(Finish, key, nil, true) then M.busy = nil end end   -- pas de réponse
    end)
end

local function Enqueue(unit)
    if not Enabled() or not HasAPI() then return end
    local key = UnitOK(unit)
    if not key or M.queued[key] or #M.queue >= QUEUE_MAX then return end
    if M.busy and M.busy.key == key then return end
    if R.db.players[key] and not Due(key) then return end
    M.queue[#M.queue + 1] = key
    M.queued[key] = true
    Schedule(DELAY)
end
M.Enqueue = Enqueue

---------------------------------------------------------------------------
-- Événements
---------------------------------------------------------------------------
local f = CreateFrame("Frame")
local rosterPending = false

local handlers = {}
-- avant la 1.8.2 on lisait un haut fait absent de Forever : tout le monde est à redemander
local function Migrate()
    if (R.db.settings.lvl60Version or 0) >= DATA_VERSION then return end
    for _, p in pairs(R.db.players) do p.achAt, p.achPts = nil, nil end
    R.db.settings.lvl60Version = DATA_VERSION
end

function handlers.PLAYER_LOGIN()
    Migrate()
    if not HasAPI() then return end              -- client sans comparaison de hauts faits : on ne fait rien
    f:RegisterEvent("PLAYER_TARGET_CHANGED")
    f:RegisterEvent("GROUP_ROSTER_UPDATE")
    f:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    f:RegisterEvent("INSPECT_ACHIEVEMENT_READY")
end
function handlers.PLAYER_TARGET_CHANGED() Enqueue("target") end
function handlers.UPDATE_MOUSEOVER_UNIT() Enqueue("mouseover") end
function handlers.GROUP_ROSTER_UPDATE()
    if rosterPending then return end
    rosterPending = true
    C_Timer.After(1, function()
        rosterPending = false
        if IsInRaid and IsInRaid() then
            for i = 1, 40 do Enqueue("raid" .. i) end
        else
            for i = 1, 4 do Enqueue("party" .. i) end
        end
    end)
end
function handlers.INSPECT_ACHIEVEMENT_READY(guid)
    local b = M.busy
    if not b then return end                     -- demande du jeu ou d'un autre addon
    guid = clean(guid)
    -- réponse pour un autre joueur : on l'ignore (sinon une fausse date « ach » deviendrait définitive)
    if guid and b.guid and guid ~= b.guid then return end
    if not b.guid then Abort() return end        -- impossible de vérifier : on n'enregistre rien
    Read()
end

f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event, ...)
    local h = handlers[event]
    if h then pcall(h, ...) end                  -- jamais d'erreur visible : le serveur peut ne pas suivre
end)
