-- Made by Kerbline | Discord: bigbojo4763
local states, cooldown, last = {}, {}, {}
local serial,instances=0,{}
local deadlines={}
local samples={}
local function lostHealth(id)
    local ped=GetPlayerPed(id)
    if ped==0 then return false end
    local hp,armour=GetEntityHealth(ped),(GetPedArmour and GetPedArmour(ped) or 0)
    local prev=samples[id]
    samples[id]={ped=ped,hp=hp,armour=armour}
    return prev and prev.ped==ped and (hp<prev.hp or armour<prev.armour)
end
local function set(id, n)
    if n==0 then instances[id]=nil
    elseif not states[id] then serial=serial+1 instances[id]=serial end
    if n==0 then samples[id]=nil elseif not states[id] then lostHealth(id) end
    if n~=5 then deadlines[id]=nil end
    states[id] = n > 0 and n or nil
    TriggerClientEvent('canvasrig:update', -1, id, n)
end
local function alive(id)
    local ped = GetPlayerPed(id)
    return ped ~= 0 and GetEntityHealth(ped) > 0 and GetVehiclePedIsIn(ped,false) == 0
end
RegisterNetEvent('canvasrig:sync',function()
    local id = source
    for who,n in pairs(states) do TriggerClientEvent('canvasrig:update',id,who,n) end
end)
-- 0 absent, 1 worn, 2 remote out, 3 flap open, 4 held, 5 countdown
local transitions = {
    [0]={wear=1}, [1]={wear=0,remote=2},
    [2]={wear=0,remote=1,flap=3}, [3]={wear=0,remote=1,flap=2,hold=4},
    [4]={release=5,cancel=2}, [5]={}
}
local function detonate(id)
    if not states[id] or GetPlayerPed(id)==0 then return end
        cooldown[id]=GetGameTimer()+Config.CooldownSeconds*1000
        set(id,0)
        local pos = GetEntityCoords(GetPlayerPed(id))
        TriggerClientEvent('canvasrig:effect',id,pos)
        local bucket = GetPlayerRoutingBucket(id)
        for _,player in ipairs(GetPlayers()) do
            local target = tonumber(player)
            local ped = GetPlayerPed(target)
            if ped ~= 0 and GetPlayerRoutingBucket(target)==bucket
                and #(GetEntityCoords(ped)-pos)<math.max(Config.FxRadius,Config.VehicleRadius+50) then
                TriggerClientEvent('canvasrig:blastFx',target,pos)
            end
        end
end
-- Client can report damage only for its own equipped vest.
RegisterNetEvent('canvasrig:hurt',function()
    local id=source
    if states[id] then detonate(id) end
end)
local function check(id)
    local ped=GetPlayerPed(id)
    if ped==0 then return end
    if GetEntityHealth(ped)<=0 or lostHealth(id) or (deadlines[id] and GetGameTimer()>=deadlines[id]) then
        detonate(id)
    elseif not deadlines[id] and GetVehiclePedIsIn(ped,false)~=0 then
        set(id,0)
    end
end
RegisterNetEvent('canvasrig:input',function(action)
    local id, now = source, GetGameTimer()
    if states[id] and GetPlayerPed(id)~=0 and (GetEntityHealth(GetPlayerPed(id))<=0 or lostHealth(id)) then return detonate(id) end
    local n = states[id] or 0
    local nextState = transitions[n][action]
    if not nextState then return end
    if n~=4 and action~='hold' and last[id] and now-last[id]<180 then return end
    last[id]=now
    if nextState==0 or not alive(id) then return set(id,0) end
    if Config.Ace and not IsPlayerAceAllowed(id,Config.Ace) then
        set(id,0)
        return TriggerClientEvent('canvasrig:notice',id,'Canvas rig access denied.')
    end
    if cooldown[id] and now<cooldown[id] then
        return TriggerClientEvent('canvasrig:notice',id,'Rig cooldown: '..math.ceil((cooldown[id]-now)/1000)..'s')
    end
    if nextState==5 then
        deadlines[id]=now+Config.FuseSeconds*1000
        set(id,5)
        TriggerClientEvent('canvasrig:fuse',id,Config.FuseSeconds)
    else set(id,nextState) end
end)
AddEventHandler('playerDropped',function()
    local id=source
    if states[id] then set(id,0) end
    last[id],cooldown[id]=nil,nil
end)
CreateThread(function()
    while true do
        Wait(50)
        for id in pairs(states) do check(id) end
    end
end)

exports('WireTarget',function(id)
    local ped=GetPlayerPed(id)
    if instances[id] and ped~=0 then return {token=instances[id],pos=GetEntityCoords(ped)} end
end)
exports('WireFinish',function(id,token,ok)
    if not instances[id] or instances[id]~=token then return false end
    check(id)
    if not states[id] then return false end
    if ok then
        set(id,0)
        TriggerClientEvent('canvasrig:notice',id,'Vest disarmed.')
    else detonate(id) end
    return true
end)
