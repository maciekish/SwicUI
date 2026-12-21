local _, UI = ...
local inspect = {}
UI.inspect = inspect

local week = 7*86400
local slots = {1,2,3,5,6,7,8,9,10,11,12,13,14,15,16,17,18}
local callbacks, requests = {}, {}
local active, scheduled, started, nextRequest = nil, false, false, 0

local function plain(value)
    if not (issecretvalue and issecretvalue(value)) then return value end
end

function inspect.members()
    local group, owner = {}, plain(UnitGUID("player"))
    local realm = (GetNormalizedRealmName and GetNormalizedRealmName() or GetRealmName()):gsub("%s", "")
    local raid, count = IsInRaid(), GetNumGroupMembers()
    for i=0,count-(raid and 0 or 1) do
        local unit = i==0 and "player" or (raid and "raid" or "party")..i
        local guid = plain(UnitGUID(unit))
        local name, home = UnitName(unit)
        name, home = plain(name), plain(home)
        if guid and name and name~="" and (i==0 or guid~=owner) then
            home = home and home~="" and home:gsub("%s", "") or realm
            local role = UnitGroupRolesAssigned and plain(UnitGroupRolesAssigned(unit))
            group[name.."-"..home] = {guid=guid,unit=unit,class=plain(select(2,UnitClass(unit))),role=role~="NONE" and role or nil}
        end
    end
    -- GetNumGroupMembers is zero when solo, but the player is still a member.
    if count==0 and owner then
        local name, home = UnitName("player")
        name, home = plain(name), plain(home)
        if name and name~="" then
            home = home and home~="" and home:gsub("%s", "") or realm
            local role = UnitGroupRolesAssigned and plain(UnitGroupRolesAssigned("player"))
            group[name.."-"..home] = {guid=owner,unit="player",class=plain(select(2,UnitClass("player"))),role=role~="NONE" and role or nil}
        end
    end
    return group
end

function inspect.get(guid)
    local c = SwicUIInspectDB and SwicUIInspectDB[guid]
    local now = time()
    if type(c)=="table" and type(c.at)=="number" and c.at<=now and now-c.at<week and type(c.gear)=="table" then return c end
end

local function talents(self)
    local api = C_Traits
    if not api or not self and not api.HasValidInspectData() then return end
    local id
    if self then id=C_ClassTalents.GetActiveConfigID() else id=Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID end
    if not id then return end
    local tree = api.GetConfigInfo(id).treeIDs[1]
    local best, index, label = 0
    for i,g in ipairs(api.GetGroupDisplayInfoByTreeID(tree)) do
        local currency = api.GetGroupCurrencyInfo(id,{g.groupID})[1].currencyInfos[1]
        local flags = api.GetTraitCurrencyInfo(currency.traitCurrencyID)
        if flags==Enum.TraitCurrencyFlag.UseClassIcon or flags==Enum.TraitCurrencyFlag.UseSpecIcon then
            local n = plain(currency.spent)
            if not n then return end
            if n>best then best,index,label=n,i,plain(g.displayName)
            elseif n==best then index=nil end
        end
    end
    if index and index<=3 then return index,label end
end

local function busy()
    return InCombatLockdown() or InspectFrame and InspectFrame:IsShown() or Examiner and Examiner:IsShown()
end

local function equipment(m, tree, spec, attempt)
    if active~=m or busy() or plain(UnitGUID(m.unit))~=m.guid then if active==m then active=nil end; return end
    local gear = {}
    for _,slot in ipairs(slots) do
        local rawID = GetInventoryItemID(m.unit,slot)
        local id, link = plain(rawID), plain(GetInventoryItemLink(m.unit,slot))
        if issecretvalue and issecretvalue(rawID) or id and (type(link)~="string" or tonumber(link:match("item:(%d+)"))~=id) then
            if attempt<3 then C_Timer.After(.5,function() equipment(m,tree,spec,attempt+1) end)
            else active=nil end
            return
        end
        gear[slot] = link
    end
    local level = plain(UnitLevel(m.unit))
    if not next(gear) or type(level)~="number" or level<1 then active=nil; return end
    local record = {at=time(),checked=m.sent,class=m.class,role=m.role,tree=tree,spec=spec,gear=gear,level=level}
    SwicUIInspectDB[m.guid] = record
    active=nil
    for token,r in pairs(requests) do
        if r.guid==m.guid and r.due<=m.sent then requests[token]=nil end
    end
    for _,callback in ipairs(callbacks) do
        local ok, err = pcall(callback,m.guid,record)
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
end

local function read(m)
    if plain(UnitGUID(m.unit))~=m.guid then active=nil; return end
    local ok, tree, spec = pcall(talents,m.unit=="player")
    if not ok then tree,spec=nil,nil end
    equipment(m,tree,spec,1)
end

local function poll()
    local now = time()
    if active and now-active.sent>=5 then active=nil end
    if busy() or active or now<nextRequest then return end
    local deadlines, present = {}, {}
    local group = inspect.members()
    for _,m in pairs(group) do present[m.guid]=true end
    for token,r in pairs(requests) do
        if not present[r.guid] then requests[token]=nil
        elseif not deadlines[r.guid] or r.due<deadlines[r.guid] then deadlines[r.guid]=r.due end
    end
    local chosen, chosenDue, chosenLast
    for _,m in pairs(group) do
        local saved = SwicUIInspectDB.__checked[m.guid]
        local last = type(saved)=="number" and saved or 0
        local due = deadlines[m.guid]
        if (not due or now>=due) and now-last>=60 and
            (m.unit=="player" or UnitIsPlayer(m.unit) and UnitIsConnected(m.unit) and CanInspect(m.unit)
            and (not CheckInteractDistance or CheckInteractDistance(m.unit,1))) then
            if not chosen or due and not chosenDue or due and chosenDue and (due<chosenDue or due==chosenDue and
                    (last<chosenLast or last==chosenLast and m.guid<chosen.guid)) or
                not due and not chosenDue and (last<chosenLast or last==chosenLast and m.guid<chosen.guid) then
                chosen,chosenDue,chosenLast=m,due,last
            end
        end
    end
    if not chosen then return end
    chosen.sent=now
    SwicUIInspectDB.__checked[chosen.guid]=now
    active=chosen
    if chosen.unit=="player" then read(chosen)
    else nextRequest=now+3; NotifyInspect(chosen.unit) end
end

local function tick()
    if scheduled or GetNumGroupMembers()==0 then return end
    scheduled=true
    C_Timer.After(1,function()
        scheduled=false
        if GetNumGroupMembers()>0 then
            local ok,err=pcall(poll)
            if not ok and geterrorhandler then geterrorhandler()(err) end
            tick()
        end
    end)
end

function inspect.request(token,guid,due)
    assert(token~=nil and type(guid)=="string" and type(due)=="number", "invalid inspect request")
    requests[token]={guid=guid,due=due}
    if started then tick() end
end

function inspect.cancel(token)
    if token~=nil then requests[token]=nil end
end

function inspect.subscribe(callback)
    assert(type(callback)=="function", "callback must be a function")
    callbacks[#callbacks+1]=callback
    if started then return end
    started=true
    if type(SwicUIInspectDB)~="table" then SwicUIInspectDB={} end
    local now=time()
    if type(SwicUIInspectDB.__checked)~="table" then SwicUIInspectDB.__checked={} end
    for guid,last in pairs(SwicUIInspectDB.__checked) do
        if type(last)~="number" or now-last>=week then SwicUIInspectDB.__checked[guid]=nil end
    end
    for guid,c in pairs(SwicUIInspectDB) do
        if guid~="__checked" then
        if type(c)~="table" then SwicUIInspectDB[guid]=nil
        elseif type(c.at)=="number" and (c.at>now or now-c.at>=week) then
            if type(c.checked)=="number" and now-c.checked<60 then SwicUIInspectDB[guid]={checked=c.checked}
            else SwicUIInspectDB[guid]=nil end
        elseif not c.at and (type(c.checked)~="number" or now-c.checked>=week) then SwicUIInspectDB[guid]=nil end
        end
    end
    local frame=CreateFrame("Frame")
    frame:RegisterEvent("GROUP_ROSTER_UPDATE")
    frame:RegisterEvent("INSPECT_READY")
    frame:SetScript("OnEvent",function(_,event,guid)
        if event=="GROUP_ROSTER_UPDATE" then
            if GetNumGroupMembers()==0 then active=nil; requests={} else
                local present={}
                for _,m in pairs(inspect.members()) do present[m.guid]=true end
                for token,r in pairs(requests) do if not present[r.guid] then requests[token]=nil end end
                if active and not present[active.guid] then active=nil end
                tick()
            end
        elseif active and active.guid==plain(guid) and time()-active.sent<5 then
            if busy() then active=nil else
                local ok,err=pcall(read,active)
                if not ok then
                    active=nil
                    if geterrorhandler then geterrorhandler()(err) end
                end
            end
        end
    end)
    tick()
end
