-- Made by Kerbline | Discord: bigbojo4763
local ace=false -- Set to 'kerb.disarm' for restricted access
local sessions,locks,last={},{},{}
local kinds={kerb_bombvest='Vest',kerb_IED='IED'}
local seq=0
local function finish(id,message)
    local s=sessions[id]
    if s then sessions[id]=nil locks[s.key]=nil end
    TriggerClientEvent('wire:close',id,message)
end
local function target(id,kind,owner)
    if not kinds[kind] or type(owner)~='number' or not (owner>0 and owner<=65535 and owner%1==0)
        or (kind=='kerb_bombvest' and owner==id) or GetResourceState(kind)~='started' then return end
    if ace and not IsPlayerAceAllowed(id,ace) then return end
    local ped=GetPlayerPed(id)
    if ped==0 or GetPlayerPed(owner)==0 or GetPlayerRoutingBucket(id)~=GetPlayerRoutingBucket(owner)
        or GetEntityHealth(ped)<=0 or GetVehiclePedIsIn(ped,false)~=0 then return end
    local r=exports[kind]:WireTarget(owner)
    if r and #(GetEntityCoords(ped)-r.pos)<=2.0 then return r.token end
end
local function valid(id,s)
    return GetGameTimer()<s.untilTime and target(id,s.kind,s.owner)==s.token
end
RegisterNetEvent('wire:begin',function(kind,owner)
    local id,now=source,GetGameTimer()
    if sessions[id] or (last[id] and now-last[id]<400) then return end
    last[id]=now
    local token=target(id,kind,owner)
    if not token then return finish(id,'Move closer or check access.') end
    local key=kind..':'..owner
    if locks[key] then return finish(id,'Someone is already working on this.') end
    local codes={'◆','▲','●','✚','★','■'}
    local order={1,2,3,4,5,6}
    for _,list in ipairs({codes,order}) do
        for i=#list,2,-1 do local j=math.random(i) list[i],list[j]=list[j],list[i] end
    end
    local clue={}
    for i=1,4 do clue[i]=codes[order[i]] end
    local preview=1600
    seq=seq+1
    sessions[id]={kind=kind,owner=owner,token=token,key=key,order=order,step=1,serial=seq,
        ready=now+preview,untilTime=now+15000}
    locks[key]=id
    local pos=exports[kind]:WireTarget(owner).pos
    TriggerClientEvent('wire:open',id,seq,kinds[kind],codes,clue,preview,pos)
end)
RegisterNetEvent('wire:cut',function(serial,step,choice)
    local id=source
    local s=sessions[id]
    if not s or s.serial~=serial or s.step~=step or type(choice)~='number' or not (choice>=1 and choice<=6 and choice%1==0) then return end
    if not valid(id,s) then return finish(id,'Interaction ended.') end
    if GetGameTimer()<s.ready then return end
    local correct=s.order[step]==choice
    if correct and step<4 then
        s.step=step+1
        return TriggerClientEvent('wire:next',id,serial,choice)
    end
    local done=exports[s.kind]:WireFinish(s.owner,s.token,correct,id)
    finish(id,done and (correct and 'Disarmed.' or 'Wrong wire!') or 'Target no longer active.')
end)
RegisterNetEvent('wire:leave',function(serial)
    local id=source
    if sessions[id] and sessions[id].serial==serial then finish(id) end
end)
AddEventHandler('playerDropped',function()
    local id=source
    last[id]=nil
    for who,s in pairs(sessions) do if who==id or s.owner==id then finish(who) end end
end)
AddEventHandler('onResourceStop',function(res)
    for id,s in pairs(sessions) do if s.kind==res then finish(id) end end
end)
CreateThread(function()
    while true do
        Wait(125)
        for id,s in pairs(sessions) do if not valid(id,s) then finish(id,'Interaction ended.') end end
    end
end)
