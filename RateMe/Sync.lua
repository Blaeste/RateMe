-- RateMe : Sync (1.8). Voir SPEC_1.8.md.
-- Partage automatique de MES avis avec mes amis (et ma guilde si activé). Opt-in : settings.sync.
--
-- Protocole (préfixe "RateMe1", toujours en chuchotement, messages ≤ 255 octets) :
--   "H"                    bonjour : « j'ai le partage activé, envoie-moi tes avis »
--   "R"                    réponse à H : « moi aussi » -> celui qui a dit bonjour m'envoie ses avis
--   "S\t<stamp>\t<n>"      début d'un envoi en n morceaux
--   "D\t<i>\t<morceau>"    morceau i (base64 du corps, ≤ 240 caractères)
--   "E\t<checksum>"        fin : on vérifie le tout, puis on REMPLACE les avis de l'expéditeur
-- Corps = lignes R:BuildShareLine séparées par "\n" (même format que les codes d'import).
-- L'auteur enregistré est toujours l'expéditeur réel (CHAT_MSG_ADDON), jamais un champ du message.
-- Tout message mal formé est ignoré sans erreur.
local ADDON, ns = ...
local R = ns.R
local S = {}
ns.Sync = S

local PREFIX = "RateMe1"
local SEND_INTERVAL = 0.2      -- un message toutes les 0,2 s
local RESEND_DELAY = 600       -- envoi complet au plus une fois par 10 min et par destinataire
local LOGIN_DELAY = 15
local CHANGE_DELAY = 30        -- regroupe les changements d'avis
local MAX_RECORDS = 300        -- fiches max par envoi (et par réception)
local MAX_LINE = 1024          -- ligne plus longue : pas envoyée / ignorée
local CHUNK = 240
local MAX_CHUNKS = 1800        -- 300 lignes de 1024 octets en base64 tiennent dedans
local INBOX_TIMEOUT = 300      -- un envoi doit se terminer en 5 min
local REPLY_DELAY = 60         -- au plus une réponse à « H » par expéditeur toutes les 60 s
local MAX_HELLO = 60           -- bonjours max par tour
local MAX_QUEUE = 6000

local floor = math.floor
local function isSecret(v) return issecretvalue and issecretvalue(v) or false end
local function Settings() return R.db and R.db.settings end
local function Enabled() local s = Settings() return s and s.sync and true or false end

local RegisterPrefix = (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix
local SendAddon = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
if RegisterPrefix then pcall(RegisterPrefix, PREFIX) end

-- "Nom-Royaume" normalisé (royaume sans espace / tiret / apostrophe), comme les clés de RateMeDB
local function Key(name, realm)
    if type(name) ~= "string" or isSecret(name) or name == "" then return nil end
    if realm ~= nil and (type(realm) ~= "string" or isSecret(realm) or realm == "") then realm = nil end
    if realm then realm = realm:gsub("[%s%-']", "") end
    return R:FullName(name, realm)
end

---------------------------------------------------------------------------
-- Qui a le droit : amis (jeu + Battle.net si dispo), guilde si syncGuild
---------------------------------------------------------------------------
local function Collect(onlineOnly)
    local out = {}
    local s = Settings()
    -- amis du jeu
    if C_FriendList and C_FriendList.GetNumFriends then
        for i = 1, C_FriendList.GetNumFriends() or 0 do
            local info = C_FriendList.GetFriendInfoByIndex(i)
            if info and info.name and (not onlineOnly or info.connected) then
                local k = Key(info.name)
                if k then out[k] = "friend" end
            end
        end
    elseif GetNumFriends and GetFriendInfo then
        for i = 1, GetNumFriends() or 0 do
            local name, _, _, _, connected = GetFriendInfo(i)
            if name and (not onlineOnly or connected) then
                local k = Key(name)
                if k then out[k] = "friend" end
            end
        end
    end
    -- amis Battle.net connectés sur WoW, de ma faction (sinon pas de chuchotement possible)
    if BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendNumGameAccounts and C_BattleNet.GetFriendGameAccountInfo then
        local myFaction = R:MyFaction()
        for i = 1, BNGetNumFriends() or 0 do
            for j = 1, C_BattleNet.GetFriendNumGameAccounts(i) or 0 do
                local g = C_BattleNet.GetFriendGameAccountInfo(i, j)
                if g and g.clientProgram == (BNET_CLIENT_WOW or "WoW") and g.characterName and g.realmName
                    and (not onlineOnly or g.isOnline) and (not g.factionName or g.factionName == myFaction) then
                    local k = Key(g.characterName, g.realmName)
                    if k then out[k] = out[k] or "friend" end
                end
            end
        end
    end
    -- guilde
    if s and s.syncGuild and IsInGuild and IsInGuild() and GetNumGuildMembers and GetGuildRosterInfo then
        for i = 1, GetNumGuildMembers() or 0 do
            local name, _, _, _, _, _, _, _, online = GetGuildRosterInfo(i)
            if name and (not onlineOnly or online) then
                local k = Key(name)
                if k then out[k] = out[k] or "guild" end
            end
        end
    end
    local me = R:FullName(UnitName("player"))
    if me then out[me] = nil end
    return out
end

local function SafeCollect(onlineOnly)
    local ok, res = pcall(Collect, onlineOnly)
    return ok and res or {}
end

local cache, cacheAt = nil, -100
local function Acceptable(key)
    if not cache or GetTime() - cacheAt > 30 then
        cache, cacheAt = SafeCollect(false), GetTime()
    end
    local kind = cache[key]
    if kind == "guild" then return Settings().syncGuild and true or false end
    return kind == "friend"
end

local function IsOnline(key)
    return SafeCollect(true)[key] ~= nil
end

---------------------------------------------------------------------------
-- File d'envoi (pas de ChatThrottleLib : un message toutes les 0,2 s)
---------------------------------------------------------------------------
local queue, qhead, qtail = {}, 1, 0
local ticker

local function Pump()
    if qhead > qtail or not Enabled() then      -- partage coupé : on jette ce qui restait
        queue, qhead, qtail = {}, 1, 0
        if ticker then ticker:Cancel() ticker = nil end
        return
    end
    local m = queue[qhead]
    queue[qhead] = nil
    qhead = qhead + 1
    if SendAddon then pcall(SendAddon, PREFIX, m[1], "WHISPER", m[2]) end
end

local function Queue(msg, target)
    if qtail - qhead + 1 >= MAX_QUEUE then return false end
    qtail = qtail + 1
    queue[qtail] = { msg, target }
    if not ticker then ticker = C_Timer.NewTicker(SEND_INTERVAL, Pump) end
    return true
end

---------------------------------------------------------------------------
-- Envoi complet de mes avis à un destinataire
---------------------------------------------------------------------------
local lastSent, lastSum, waiting = {}, {}, {}   -- par destinataire : heure, checksum du dernier envoi complet

local function BuildBody()
    local db = R.db.players
    local keys = {}
    for key, p in pairs(db) do
        if R:HasOwnOpinion(p) then keys[#keys + 1] = key end
    end
    -- les plus utiles d'abord : signalés, puis les plus récemment vus
    local function bad(p) return (p.avoid or R:HasBadFlag(p)) and 1 or 0 end
    table.sort(keys, function(a, b)
        local pa, pb = db[a], db[b]
        local ba, bb = bad(pa), bad(pb)
        if ba ~= bb then return ba > bb end
        local la, lb = pa.last or 0, pb.last or 0
        if la ~= lb then return la > lb end
        return a < b
    end)
    local lines = {}
    for _, key in ipairs(keys) do
        if #lines >= MAX_RECORDS then break end
        local line = R:BuildShareLine(key, db[key])
        if #line <= MAX_LINE then lines[#lines + 1] = line end
    end
    return table.concat(lines, "\n")
end

function S:SendTo(target)
    if not Enabled() or not R.db or not target then return end
    local body = BuildBody()
    local sum = R._checksum(body)
    if lastSum[target] == sum then return end    -- il a déjà exactement ces avis
    local now = time()
    local wait = (lastSent[target] or 0) + RESEND_DELAY - now
    if wait > 0 then
        -- trop tôt : on réessaie quand la fenêtre de 10 min sera passée (une seule attente par destinataire)
        if not waiting[target] then
            waiting[target] = true
            C_Timer.After(wait + 1, function()
                waiting[target] = nil
                if IsOnline(target) then S:SendTo(target) end
            end)
        end
        return
    end
    local enc = R._b64enc(body)
    local n = math.ceil(#enc / CHUNK)
    if n > MAX_CHUNKS then return end
    if (MAX_QUEUE - (qtail - qhead + 1)) < n + 2 then return end   -- file pleine : on réessaiera plus tard
    lastSent[target], lastSum[target] = now, sum
    Queue("S\t" .. now .. "\t" .. n, target)
    for i = 1, n do
        Queue("D\t" .. i .. "\t" .. enc:sub((i - 1) * CHUNK + 1, i * CHUNK), target)
    end
    Queue("E\t" .. sum, target)
end

---------------------------------------------------------------------------
-- Réception
---------------------------------------------------------------------------
local inbox, lastReply = {}, {}

local function Apply(author, stamp, body)
    R:ClearSharedFrom(author)
    local count = 0
    if body ~= "" then
        for line in (body .. "\n"):gmatch("(.-)\n") do
            if count >= MAX_RECORDS then break end
            if #line <= MAX_LINE and R:ApplyShareLine(author, stamp, line) then count = count + 1 end
        end
    end
    R.db.friends = R.db.friends or {}
    R.db.friends[author] = { date = stamp, imported = time(), count = count, sync = true }
    R:Changed(true)
end

local function OnMessage(text, channel, sender)
    if channel ~= "WHISPER" or not Enabled() or not R.db then return end
    if type(text) ~= "string" or isSecret(text) or #text > 255 then return end
    local author = Key(sender)
    if not author or R:IsMe(author) or not Acceptable(author) then return end
    local cmd, a, b = strsplit("\t", text, 3)

    if cmd == "H" then
        local now = time()
        if now - (lastReply[author] or 0) < REPLY_DELAY then return end
        lastReply[author] = now
        Queue("R", author)
        S:SendTo(author)
    elseif cmd == "R" then
        S:SendTo(author)
    elseif cmd == "S" then
        local stamp, n = tonumber(a), tonumber(b)
        if not stamp or not n or n < 0 or n > MAX_CHUNKS or n ~= floor(n) then
            inbox[author] = nil
            return
        end
        if stamp < 0 or stamp > time() + 86400 then stamp = time() end
        inbox[author] = { stamp = stamp, n = n, got = 0, parts = {}, t = time() }
    elseif cmd == "D" then
        local box = inbox[author]
        if not box then return end
        local i = tonumber(a)
        if not i or i < 1 or i > box.n or i ~= floor(i) or box.parts[i] then return end
        if type(b) ~= "string" or b == "" or #b > CHUNK or b:find("[^%w%+/=]") then
            inbox[author] = nil
            return
        end
        box.parts[i] = b
        box.got = box.got + 1
    elseif cmd == "E" then
        local box = inbox[author]
        inbox[author] = nil
        if not box or box.got ~= box.n or time() - box.t > INBOX_TIMEOUT then return end
        local enc = table.concat(box.parts, "", 1, box.n)
        local body = R._b64dec(enc)
        if not body or tostring(R._checksum(body)) ~= a then return end
        Apply(author, box.stamp, body)
    end
end

---------------------------------------------------------------------------
-- Déclencheurs : connexion (+15 s), changement d'un de mes avis (+30 s, regroupé)
---------------------------------------------------------------------------
local lastBroadcast = 0

function S:Broadcast()
    if not Enabled() or not R.db then return end
    lastBroadcast = time()
    if C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster)
    elseif GuildRoster then pcall(GuildRoster) end
    local n = 0
    for key in pairs(SafeCollect(true)) do
        if n >= MAX_HELLO then break end
        if Acceptable(key) then
            Queue("H", key)
            n = n + 1
        end
    end
end

-- À appeler quand settings.sync / syncGuild change (page Options, /rate sync) :
-- ON -> bonjour tout de suite ; OFF -> on jette la file d'envoi et les réceptions en cours
local wasEnabled = false
function S:OnSettingChanged()
    cache = nil                     -- syncGuild a pu changer
    local on = Enabled()
    if on then
        S:Broadcast()
    else
        queue, qhead, qtail = {}, 1, 0
        if ticker then ticker:Cancel() ticker = nil end
        inbox = {}
    end
    wasEnabled = on
end

local changePending = false
function S:OnOwnChange()
    if not Enabled() or changePending then return end
    changePending = true
    C_Timer.After(CHANGE_DELAY, function()
        changePending = false
        S:Broadcast()
    end)
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("CHAT_MSG_ADDON")
f:SetScript("OnEvent", function(_, event, ...)
    if event == "CHAT_MSG_ADDON" then
        local prefix, text, channel, sender = ...
        if prefix ~= PREFIX then return end
        pcall(OnMessage, text, channel, sender)
    elseif event == "PLAYER_LOGIN" then
        wasEnabled = Enabled()
        C_Timer.After(LOGIN_DELAY, function() S:Broadcast() end)
        -- filet de sécurité si OnSettingChanged n'a pas été appelé : partage (ré)activé -> bonjour
        C_Timer.NewTicker(20, function()
            local on = Enabled()
            if on and not wasEnabled then S:Broadcast() end
            wasEnabled = on
        end)
        -- envois commencés mais jamais terminés : on libère la mémoire
        C_Timer.NewTicker(120, function()
            local now = time()
            for k, box in pairs(inbox) do
                if now - box.t > INBOX_TIMEOUT then inbox[k] = nil end
            end
        end)
    end
end)
