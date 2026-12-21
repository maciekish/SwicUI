local wow=dofile("tests/wow.lua")
local UI=wow.loadAddon("SwicUI","SwicUI")
local share=assert(UI.share)
local now,blocked,registered,status=0,false,0,0
local sent={}
function GetTime() return now end
function IsInGuild() return true end
function IsInGroup() return true end
function IsInRaid() return false end
C_ChatInfo={
    RegisterAddonMessagePrefix=function(key) assert(#key<=16);return registered end,
    SendAddonMessage=function(key,text,to) sent[#sent+1]={key,text,to};return status end,
    InChatMessagingLockdown=function() return blocked end,
    AreOutgoingAddonChatMessagesRestricted=function() return false end,
}
local function receiver(text,channel,who)
    assert(channel=="GUILD" and who=="Bob")
    sent.received=text
end
assert(not share.subscribe("bad key","role",receiver))
assert(share.subscribe("","role",function() error("bad subscriber") end))
assert(share.subscribe("","role",receiver))
registered=2
assert(not share.subscribe("NFG","role",receiver))
registered=1
local count=0
assert(share.subscribe("NFG","role",function() count=count+1 end))
assert(share.send("","role","GUILD","a"))
assert(not share.send("","role","GUILD","a"))
assert(share.send("NFG","role","PARTY","b"))
assert(#sent==2 and sent[1][1]~=sent[2][1])
local f=wow.find(function(r) return r:GetScript("OnEvent")~=nil end)
local function fire(i,to,payload)
    f:Fire("OnEvent","CHAT_MSG_ADDON",sent[i][1],payload or sent[i][2],to or sent[i][3],"Bob")
end
fire(1,"WHISPER")
fire(1,nil,"garbage")
assert(not sent.received)
fire(1)
assert(sent.received=="a" and count==0)
fire(2)
assert(count==1)
blocked=true
now=3
fire(2)
assert(count==1 and not share.send("NFG","role","PARTY","z"))
blocked=false
assert(not share.send("NFG","role","PARTY",string.rep("x",256)))
assert(not share.send("NFG","role","SAY","text"))
LE_PARTY_CATEGORY_INSTANCE=2
function IsInInstance() return true,"party" end
assert(share.send("NFG","role","INSTANCE_CHAT","c"))
fire(3)
assert(count==2)
function IsInInstance() return true,"pvp" end
fire(3)
assert(count==2 and not share.send("","role","INSTANCE_CHAT","x"))
status=3
assert(not share.send("NFG","role","PARTY","b"))
C_ChatInfo.SendAddonMessage=function() error("unavailable") end
assert(not share.send("NFG","role","PARTY","c"))
C_ChatInfo=nil
assert(not share.subscribe("Other","role",receiver))
print("PASS shared and scoped topics, invalid packets, failure isolation, throttle and lockdown")
