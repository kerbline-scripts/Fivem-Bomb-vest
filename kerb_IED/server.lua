-- Made by Kerbline | Discord: bigbojo4763
local placed,issued,readyAt,last={},{},{},{}
local serial=0
local inert,carried={},{}
local function allowed(id) return not Sticky.Ace or IsPlayerAceAllowed(id,Sticky.Ace) end
local function notify(id,msg) TriggerClientEvent('kr:msg',id,msg) end
local function locate(r)
    if r.net==0 then return r.pos end
    local ent=NetworkGetEntityFromNetworkId(r.net)
    if ent==0 or ent~=r.entity or not DoesEntityExist(ent) or GetEntityRoutingBucket(ent)~=r.bucket then return end
    return GetEntityCoords(ent)
end
local function send(id,owner,r)
    if r and GetPlayerRoutingBucket(id)==r.bucket then
        TriggerClientEvent('kr:update',id,owner,r)
    else TriggerClientEvent('kr:update',id,owner,false) end
end
-- Negative record keys are inert props, independent of the original owner.
local function showInert(key,r)
    inert[key]=r
    for _,s in ipairs(GetPlayers()) do send(tonumber(s),key,r) end
end
local function returnItem(id)
    local r=carried[id]
    if not r then return end
    carried[id]=nil
    if not locate(r) then
        r.net=0 r.pos=r.lastPos r.normal=vector3(0,0,1)
    end
    showInert(-r.token,r)
    TriggerClientEvent('kr:reset',id)
end
local function publish(owner,r)
    placed[owner]=r
    for _,s in ipairs(GetPlayers()) do send(tonumber(s),owner,r) end
end
local function clear(id)
    if placed[id] then publish(id,nil) end
    issued[id]=nil
    TriggerClientEvent('kr:reset',id)
end
local function active(id)
    local ped=GetPlayerPed(id)
    if ped~=0 and GetEntityHealth(ped)>0 and GetVehiclePedIsIn(ped,false)==0 then return GetEntityCoords(ped) end
end
RegisterCommand('IED',function(id)
    if id==0 then return end
    if carried[id] then return notify(id,'Use /dispose IED first.') end
    if not allowed(id) then return notify(id,'Access denied.') end
    if placed[id] then return notify(id,'Use /stickyphone or /stickyclear.') end
    if (readyAt[id] or 0)>GetGameTimer() then return notify(id,'Cooling down.') end
    if not active(id) then return notify(id,'Stand on foot first.') end
    issued[id]=true
    TriggerClientEvent('kr:equip',id)
end,false)
RegisterCommand('stickyclear',function(id)
    if carried[id] then return notify(id,'Use /dispose IED to remove the recovered item.') end
    if id>0 and not (placed[id] and placed[id].deadline) then clear(id) end
end,false)
RegisterNetEvent('kr:place',function(pos,normal,net,buried)
    local id=source
    if not issued[id] or placed[id] or not allowed(id) then return end
    local here=active(id)
    if not here or type(pos)~='vector3' or type(normal)~='vector3' or not (#(pos-here)<=Sticky.Reach+.6)
        or not (math.abs(#normal-1)<.1) or type(net)~='number' or not (net>=0 and net<=65535 and net%1==0) then return end
    if buried and (net~=0 or normal.z<.75) then return end
    serial=serial+1
    local r={token=serial,pos=pos,normal=normal,net=net,buried=buried==true,bucket=GetPlayerRoutingBucket(id),mode=1}
    if net~=0 then
        local ent=NetworkGetEntityFromNetworkId(net)
        if ent==0 or not DoesEntityExist(ent) or GetEntityType(ent)<2 or GetEntityRoutingBucket(ent)~=r.bucket then return end
        r.entity=ent
        r.offset=pos-GetEntityCoords(ent)
        if #r.offset>12 then return end
        r.heading=GetEntityHeading(ent)
    end
    issued[id]=nil
    publish(id,r)
end)
local moves={[1]={phone=2},[2]={phone=1,lock=3},[3]={phone=1,lock=2,hold=4},[4]={cancel=2,release=5},[5]={}}
RegisterNetEvent('kr:key',function(key)
    local id=source
    local r=placed[id]
    if not r or not allowed(id) then return end
    local mode=moves[r.mode][key]
    if not mode then return end
    local now=GetGameTimer()
    if mode~=4 and r.mode~=4 and last[id] and now-last[id]<150 then return end
    local p,here=locate(r),active(id)
    if not p or not here or #(p-here)>Sticky.RemoteRange or GetPlayerRoutingBucket(id)~=r.bucket then
        r.mode=1 publish(id,r) return notify(id,'Out of range or unavailable.')
    end
    last[id]=now
    r.mode=mode
    if mode==5 then r.deadline=now+Sticky.FuseMs end
    publish(id,r)
end)
RegisterNetEvent('kr:sync',function()
    local id=source
    if last[id] and GetGameTimer()-last[id]<500 then return end
    last[id]=GetGameTimer()
    for owner,r in pairs(placed) do send(id,owner,r) end
    for key,r in pairs(inert) do send(id,key,r) end
end)
AddEventHandler('playerDropped',function()
    local id=source
    returnItem(id)
    clear(id) last[id],readyAt[id]=nil,nil
end)
local function explode(id,r,p,now,failed)
                local closest,best=nil,180
                local viewers,fatal={},{}
                for _,s in ipairs(GetPlayers()) do
                    local who=tonumber(s)
                    local ped=GetPlayerPed(who)
                    if ped~=0 and GetPlayerRoutingBucket(who)==r.bucket then
                        local d=#(GetEntityCoords(ped)-p)
                        fatal[who]=(d<=Sticky.PlayerRadius or who==failed)
                        if d<180 or fatal[who] then viewers[#viewers+1]=who end
                        if d<best then closest,best=who,d end
                    end
                end
                for _,viewer in ipairs(viewers) do
                    TriggerClientEvent('kr:effect',viewer,id,p,viewer==closest,fatal[viewer])
                end
                readyAt[id]=now+Sticky.Cooldown*1000
                clear(id)
end
local function wirePosition(r)
    local pos=locate(r)
    if not pos or r.net==0 then return pos end
    local a=math.rad(GetEntityHeading(r.entity)-r.heading)
    local v=r.offset
    return pos+vector3(v.x*math.cos(a)-v.y*math.sin(a),v.x*math.sin(a)+v.y*math.cos(a),v.z)
end
RegisterNetEvent('kr:pickup',function(key)
    local id=source
    local r=inert[key]
    if not r or carried[id] then return end
    if placed[id] or issued[id] then return notify(id,'Clear your active sticky first.') end
    local here,pos=active(id),wirePosition(r)
    if not here or not pos or r.bucket~=GetPlayerRoutingBucket(id) or #(here-pos)>2.0 then return end
    r.lastPos=pos
    carried[id]=r
    showInert(key,nil)
    TriggerClientEvent('kr:recovered',id)
end)
RegisterCommand('dispose',function(id,args)
    if id==0 then return end
    if #args~=1 or args[1]:lower()~='ied' then return notify(id,'Use /dispose IED') end
    local r=carried[id]
    if not r then return notify(id,'Pick up a disarmed IED first.') end
    if not active(id) or GetPlayerRoutingBucket(id)~=r.bucket then return returnItem(id) end
    carried[id]=nil
    TriggerClientEvent('kr:reset',id)
    notify(id,'Disarmed IED disposed of.')
end,false)
exports('WireTarget',function(id)
    local r=placed[id]
    if not r or GetPlayerRoutingBucket(id)~=r.bucket then return end
    local pos=wirePosition(r)
    if pos then return {pos=pos,token=r.token} end
end)
exports('WireFinish',function(id,token,ok,disarmer)
    local r=placed[id]
    if not r or r.token~=token then return false end
    local pos=wirePosition(r)
    if not pos then return false end
    local now=GetGameTimer()
    local expired=r.deadline and now>=r.deadline
    if ok and not expired then
        clear(id)
        r.deadline=nil
        r.mode=0
        r.buried=false
        r.inert=true
        r.lastPos=pos
        showInert(-r.token,r)
        notify(id,'Placement disarmed. Ready for pickup.')
    else explode(id,r,pos,now,not ok and disarmer or nil) end
    return not expired
end)
CreateThread(function()
    local buckets={}
    while true do
        Wait(100)
        local now=GetGameTimer()
        for id,r in pairs(placed) do
            local p=wirePosition(r)
            if not p or GetPlayerRoutingBucket(id)~=r.bucket then clear(id)
            elseif r.deadline and now>=r.deadline then
                explode(id,r,p,now)
            elseif r.mode>1 and not r.deadline and not active(id) then r.mode=1 publish(id,r) end
        end
        for id,r in pairs(carried) do
            if not active(id) or GetPlayerRoutingBucket(id)~=r.bucket then returnItem(id) end
        end
        for key,r in pairs(inert) do
            if r.net~=0 then
                local pos=wirePosition(r)
                if pos then r.lastPos=pos
                else
                    r.pos=r.lastPos r.net=0 r.normal=vector3(0,0,1)
                    showInert(key,r)
                end
            end
        end
        if next(placed) or next(inert) then
            for _,s in ipairs(GetPlayers()) do
                local id=tonumber(s)
                local bucket=GetPlayerRoutingBucket(id)
                if buckets[id]~=bucket then
                    for owner,r in pairs(placed) do send(id,owner,r) end
    for key,r in pairs(inert) do send(id,key,r) end
                    buckets[id]=bucket
                end
            end
        else buckets={} end
    end
end)
