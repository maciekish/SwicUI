local now, queue, frame, sent, errors = 1000, {}, nil, {}, {}
local roster = {
    player={guid="self",name="Me",class="MAGE",role="DAMAGER"},
    party1={guid="zother",name="Other",class="PRIEST",role="HEALER"},
}
local count, range, combat, shown, missing, tie = 2, true, false, false, false, false
local function advance(seconds)
    local target=now+seconds
    while true do
        local pos
        for i,e in ipairs(queue) do if e.at<=target and (not pos or e.at<queue[pos].at) then pos=i end end
        if not pos then break end
        local e=table.remove(queue,pos); now=e.at; e.fn()
    end
    now=target
end
function time() return math.floor(now) end
C_Timer={After=function(delay,fn) queue[#queue+1]={at=now+delay,fn=fn} end}
function CreateFrame()
    frame={events={}}
    function frame:RegisterEvent(e) self.events[e]=true end
    function frame:SetScript(_,fn) self.fn=fn end
    return frame
end
local function event(e,guid) frame.fn(frame,e,guid) end
function GetNumGroupMembers() return count end
function IsInRaid() return false end
function GetRealmName() return "Test Realm" end
function UnitGUID(u) return roster[u] and roster[u].guid end
function UnitName(u) local m=roster[u]; if m then return m.name,m.realm end end
function UnitClass(u) return "localized",roster[u] and roster[u].class end
function UnitGroupRolesAssigned(u) return roster[u] and roster[u].role end
function UnitLevel() return 60 end
function UnitIsPlayer(u) return roster[u]~=nil end
function UnitIsConnected() return true end
function CanInspect() return true end
function CheckInteractDistance() return range end
function InCombatLockdown() return combat end
InspectFrame={IsShown=function() return shown end}
function NotifyInspect(u) sent[#sent+1]={unit=u,at=time(),guid=UnitGUID(u)} end
function GetInventoryItemID(_,slot) if slot==1 then return 42 end end
function GetInventoryItemLink(_,slot) if slot==1 and not missing then return "|Hitem:42:0|h[item]|h" end end
function geterrorhandler() return function(e) errors[#errors+1]=e end end
C_ClassTalents={GetActiveConfigID=function() return 1 end}
Constants={TraitConsts={INSPECT_TRAIT_CONFIG_ID=2}}
Enum={TraitCurrencyFlag={UseClassIcon=1,UseSpecIcon=2}}
C_Traits={
    HasValidInspectData=function() return true end,
    GetConfigInfo=function() return {treeIDs={1}} end,
    GetGroupDisplayInfoByTreeID=function() return {{groupID=1,displayName="One"},{groupID=2,displayName="Two"},{groupID=3,displayName="Three"}} end,
    GetGroupCurrencyInfo=function(_,groups) return {{currencyInfos={{traitCurrencyID=groups[1],spent=groups[1]==1 and 10 or groups[1]==2 and (tie and 10 or 5) or 0}}}} end,
    GetTraitCurrencyInfo=function() return 1 end,
}
local UI={}
assert(loadfile("SwicUI/Inspect.lua"))("SwicUI",UI)
local inspect=UI.inspect
local a,b={},{}
assert(not pcall(inspect.subscribe,42))
inspect.subscribe(function() error("consumer failed") end)
inspect.subscribe(function(g,r) a[#a+1]={g,r} end)
inspect.subscribe(function(g,r) b[#b+1]={g,r} end)
assert(frame.events.INSPECT_READY and frame.events.GROUP_ROSTER_UPDATE)
local group=inspect.members()
assert(group["Me-TestRealm"].guid=="self" and group["Other-TestRealm"].role=="HEALER")
assert(inspect.get("none")==nil)
advance(1) -- self wins deterministic tie
assert(#a==1 and a[1][1]=="self" and a[1][2].tree==1 and a[1][2].spec=="One" and #errors==1)
advance(1)
assert(#sent==1 and sent[1].guid=="zother")
event("INSPECT_READY","wrong")
assert(#a==1)
missing=true; event("INSPECT_READY","zother"); advance(.5); missing=false; advance(.5)
assert(#a==2 and #b==2 and a[2][2].gear[1]:match("item:42") and a[2][2].checked==1002)
assert(inspect.get("zother")==a[2][2])
local token={}; inspect.request(token,"zother",1067)
advance(60) -- reserved: no early periodic inspection
assert(#sent==1)
advance(5)
assert(#sent==2 and sent[2].at==1067 and inspect.get("zother").checked==1002)
tie=true; event("INSPECT_READY","zother")
assert(a[#a][2].tree==nil and a[#a][2].spec==nil)
-- A deadline cannot override an inspection less than one minute ago.
inspect.request({},"zother",time()+45)
advance(45)
assert(#sent==2)
local cancel={}; inspect.request(cancel,"zother",1130); inspect.cancel(cancel)
range=false; advance(19); assert(#sent==2)
range=true; combat=true; advance(2); assert(#sent==2)
combat=false; shown=true; advance(2); assert(#sent==2)
shown=false; advance(1); assert(#sent==3)
-- Reassigned unit cannot be read, even with the matching ready event.
local previous=#a; roster.party1.guid="replacement"; event("INSPECT_READY","zother"); assert(#a==previous)
count=0; event("GROUP_ROSTER_UPDATE"); local n=#queue; advance(10); assert(#queue<=n and #sent==3)
assert(inspect.members()["Me-TestRealm"].guid=="self")
-- Cache expiry, including a persisted in-flight rate limit across a reload.
SwicUIInspectDB.old={at=time()-604800,checked=time()-604800,gear={}}
assert(not inspect.get("old"))
SwicUIInspectDB.__checked.replacement=time()
local UI2={}; assert(loadfile("SwicUI/Inspect.lua"))("SwicUI",UI2)
UI2.inspect.subscribe(function() end)
assert(not SwicUIInspectDB.old and SwicUIInspectDB.__checked.replacement==time())
count=2; event("GROUP_ROSTER_UPDATE"); range=true; advance(5)
for _,v in ipairs(sent) do assert(v.guid~="replacement") end
-- Unavailable links never publish a partial snapshot; a manual inspect cancels a retry.
queue={}; count=2; now=2000; SwicUIInspectDB={}; roster.party1.guid="zother"; missing=false
local UI3={}; assert(loadfile("SwicUI/Inspect.lua"))("SwicUI",UI3)
local results={}; UI3.inspect.subscribe(function(g,r) results[#results+1]={g,r} end)
advance(2); assert(#results==1 and sent[#sent].guid=="zother")
missing=true; event("INSPECT_READY","zother"); advance(2)
assert(#results==1 and not UI3.inspect.get("zother"))
advance(58); assert(sent[#sent].guid=="zother")
event("INSPECT_READY","zother"); shown=true; advance(.5); shown=false
assert(#results==1 and not UI3.inspect.get("zother"))
count=0; event("GROUP_ROSTER_UPDATE"); advance(10)
-- Equal deadlines have a stable tie break, and cancelling leaves normal polling.
queue={}; now=3000; count=3; sent={}; missing=false
roster.party2={guid="athird",name="Third",class="WARRIOR",role="TANK"}
SwicUIInspectDB={__checked={self=3000}}
local UI4={}; assert(loadfile("SwicUI/Inspect.lua"))("SwicUI",UI4)
local calls=0; UI4.inspect.subscribe(function() calls=calls+1 end)
local first,second={},{}
UI4.inspect.request(first,"zother",3003); UI4.inspect.request(second,"athird",3003)
advance(2); assert(#sent==0 and calls==0)
advance(1); assert(sent[1].guid=="athird")
event("INSPECT_READY","athird"); advance(3); assert(sent[2].guid=="zother")
event("INSPECT_READY","zother"); assert(calls==2)
count=0; event("GROUP_ROSTER_UPDATE"); advance(2)
print("PASS: shared inspection snapshots, scheduler and cache")

function IsInRaid() return true end
count=40
roster.raid8=roster.player
for i=1,count do
    if i~=8 then roster["raid"..i]={guid="raid"..i,name="Name"..i,realm="Far Away",class="PRIEST"} end
end
local members=UI2.inspect.members()
local n=0
for _ in pairs(members) do n=n+1 end
assert(n==40 and members["Name40-FarAway"].unit=="raid40" and members["Me-TestRealm"].unit=="player")

-- Forever can expose three tabs on one trait tree without usable group
-- currencies. Nodes have individual ranks; the role is not the spec.
function IsInRaid() return false end
count,now,queue,roster.party1.guid=2,4000,{},"zother"
SwicUIInspectDB={}
local primary,remote={4,21,3},{1,1,26}
local points={[1]=primary,[2]=remote}
C_Traits.GetGroupCurrencyInfo=function() return {} end
C_Traits.GetTreeNodes=function()
    return {103,2,201,1,202,203,104,204,102,3,4,101,1028}
end
local incomplete
C_Traits.GetNodeInfo=function(id,node)
    if node==1028 then return {posX=102800,currentRank=0} end
    if incomplete and node==101 then return end
    local group=math.floor(node/100)+1
    local column=node%100
    return {posX=node*100,currentRank=column==1 and points[id][group] or 0}
end
local UI5={};assert(loadfile("SwicUI/Inspect.lua"))("SwicUI",UI5)
local lookup=UI5.inspect
lookup.subscribe(function() end)
advance(2)
event("INSPECT_READY","zother")
assert(lookup.get("self").tree==2 and lookup.get("self").spec=="Two","single-tree player had no primary tree")
assert(lookup.get("zother").tree==3 and lookup.get("zother").spec=="Three","single-tree inspect lost ranks")
remote[2]=26
C_Traits.GetGroupCurrencyInfo=function() error("unavailable") end
advance(60)
event("INSPECT_READY","zother")
assert(not lookup.get("zother").tree and lookup.get("zother").talents:match("tie"))
assert(lookup.get("self").tree==2)
incomplete=true
advance(60)
assert(not lookup.get("self").tree and lookup.get("self").gear[1],"partial nodes should not pick a spec")
incomplete=false
C_Traits.GetGroupDisplayInfoByTreeID=nil
advance(60)
assert(lookup.get("self").tree==2 and lookup.get("self").talents:find("4/21/3",1,true))
C_Traits.GetTreeNodes=function() return {1,2,3,4,101} end
advance(60)
assert(not lookup.get("self").tree,"ambiguous layout picked a spec")
C_Traits.GetConfigInfo=function() return nil end
advance(60)
assert(not lookup.get("self").tree and lookup.get("self").talents)
print("PASS Forever single-tree rank fallback, hidden currency, bad data and ties")
C_Traits.GetConfigInfo=function() return {treeIDs={1}} end
C_Traits.GetGroupDisplayInfoByTreeID=function()
    return {{groupID=7},{groupID=8},{groupID=9}}
end
C_Traits.GetTreeNodes=function() return {7,8,9} end
C_Traits.GetNodeInfo=function(id,node)
    return {ranksPurchased=points[id][node-6],groupIDs={90,node}}
end
advance(60)
assert(lookup.get("self").tree==2 and lookup.get("self").talents=="nodes 4/21/3")
C_Traits.GetGroupCurrencyInfo=function(_,groups)
    return {{currencyInfos={{traitCurrencyID=22,spent=7},{traitCurrencyID=23,spent=groups[1]-7}}}}
end
C_Traits.GetTraitCurrencyInfo=function(id) return id==23 and 5 or 4 end
advance(60)
assert(lookup.get("self").tree==3 and lookup.get("self").talents=="groups 0/1/2")
