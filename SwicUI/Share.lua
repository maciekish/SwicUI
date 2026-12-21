local _,UI=...
local share={}
UI.share=share
local listeners,sent={},{}
local frame

-- Empty scope is the shared bus. Each host may also reserve its own
-- short scope. The client owns sender identity and delivery restrictions.
local function prefix(scope,topic)
    if type(scope)=="string" and scope:match("^%w*$") and #scope<=8 and
        type(topic)=="string" and topic:match("^%w+$") and #topic<=24 then
        return "SwicUI1:"..scope
    end
end

local function available(channel)
    if not C_ChatInfo or C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return false end
    if channel=="GUILD" then return IsInGuild() end
    if channel=="INSTANCE_CHAT" and LE_PARTY_CATEGORY_INSTANCE then
        return IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and not IsInRaid(LE_PARTY_CATEGORY_INSTANCE)
            and select(2,IsInInstance())=="party"
    end
    return channel=="PARTY" and IsInGroup(LE_PARTY_CATEGORY_HOME) and not IsInRaid(LE_PARTY_CATEGORY_HOME)
end

local function receive(_,_,key,text,channel,sender)
    if issecretvalue and (issecretvalue(key) or issecretvalue(text) or issecretvalue(channel) or issecretvalue(sender)) then return end
    local topics=listeners[key]
    if not topics or type(text)~="string" or #text>230 or type(sender)~="string" or not available(channel) then return end
    local topic,data=text:match("^(%w+):([^%c]+)$")
    if not topics[topic] then return end
    for callback in pairs(topics[topic]) do pcall(callback,data,channel,sender) end
end

function share.subscribe(scope,topic,callback)
    local key=prefix(scope,topic)
    if not key or type(callback)~="function" or not C_ChatInfo then return false end
    if not listeners[key] then
        local ok,result=pcall(C_ChatInfo.RegisterAddonMessagePrefix,key)
        if not ok or result~=true and result~=0 and result~=1 then return false end
        listeners[key]={}
        if not frame then
            frame=CreateFrame("Frame")
            frame:RegisterEvent("CHAT_MSG_ADDON")
            frame:SetScript("OnEvent",receive)
        end
    end
    local topics=listeners[key]
    topics[topic]=topics[topic] or {}
    topics[topic][callback]=true
    return true
end

function share.send(scope,topic,channel,data)
    local key=prefix(scope,topic)
    if not key or type(data)~="string" or data=="" or #topic+#data+1>230 or data:find("%c") then return false end
    if not available(channel) then return false,11 end
    if C_ChatInfo.AreOutgoingAddonChatMessagesRestricted and
        C_ChatInfo.AreOutgoingAddonChatMessagesRestricted() then return false,11 end
    local bucket=key..":"..channel
    local now=GetTime()
    if sent[bucket] and now-sent[bucket]<1 then return false,3 end
    local ok,result=pcall(C_ChatInfo.SendAddonMessage,key,topic..":"..data,channel)
    if not ok or result~=true and result~=0 then return false,ok and result or -1 end
    sent[bucket]=now
    return true
end
