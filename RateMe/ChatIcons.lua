-- RateMe : petite icône devant les messages des joueurs connus (💀 signalé, ⭐ + note sinon)
local ADDON, ns = ...
local R = ns.R

local SKULL = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:0|t"
local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t"

local function isSecret(v) return issecretvalue and issecretvalue(v) or false end

local function Prefix(author)
    if not R.db or not R.db.settings.chat then return nil end
    if not author or isSecret(author) or author == "" then return nil end
    local key = R:FullName(author)
    if not key or R:IsMe(key) then return nil end
    local p = R.db.players[key]
    if not p then return nil end
    if R:IsFlagged(p) then
        return SKULL
    elseif (p.rating or 0) > 0 then
        return STAR .. "|cffffd100" .. string.format("%.1f", p.rating) .. "|r"
    end
end

local function Filter(_, _, msg, author, ...)
    if not msg or isSecret(msg) then return false end
    local pre = Prefix(author)
    if pre then return false, pre .. " " .. msg, author, ... end
    return false
end

local AddFilter = ChatFrame_AddMessageEventFilter
    or (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter)
if AddFilter then
    for _, ev in ipairs({
        "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_WHISPER", "CHAT_MSG_CHANNEL",
        "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
        "CHAT_MSG_RAID_WARNING", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
        "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
    }) do
        AddFilter(ev, Filter)
    end
end
