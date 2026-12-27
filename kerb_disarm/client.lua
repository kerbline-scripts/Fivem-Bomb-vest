-- Made by Kerbline | Discord: bigbojo4763
local serial,near,stage
local function nearest()
    local best
    for _,res in ipairs({'kerb_bombvest','kerb_IED'}) do
        if GetResourceState(res)=='started' then
            local ok,t=pcall(function() return exports[res]:NearestWireTarget() end)
            if ok and t and t.distance<=2 and (not best or t.distance<best.distance) then
                t.kind=res best=t
            end
        end
    end
    return best
end
local kneel='amb@medic@standing@kneel@base'
local work='amb@medic@standing@tendtodead@idle_a'
local toolHash=GetHashKey('v_ind_cs_pliers')
local actor,tool,previous,cutTime
local function prepare()
    RequestAnimDict(kneel)
    RequestAnimDict(work)
    RequestModel(toolHash)
end
local function animate(n,pos)
    actor=PlayerPedId()
    previous=GetSelectedPedWeapon(actor)
    SetCurrentPedWeapon(actor,GetHashKey('WEAPON_UNARMED'),true)
    local delta=pos-GetEntityCoords(actor)
    if math.abs(delta.x)+math.abs(delta.y)>.05 then
        SetEntityHeading(actor,GetHeadingFromVector_2d(delta.x,delta.y))
    end
    prepare()
    CreateThread(function()
        local nextPlay=0
        while serial==n and actor==PlayerPedId() and not IsEntityDead(actor) do
            local now=GetGameTimer()
            if HasAnimDictLoaded(kneel) and now>=nextPlay then
                if not IsEntityPlayingAnim(actor,kneel,'base',3) then
                    TaskPlayAnim(actor,kneel,'base',5.0,-4.0,-1,1,0.0,false,false,false)
                end
                nextPlay=now+750
            end
            if not tool and HasModelLoaded(toolHash) then
                local p=GetEntityCoords(actor)
                local obj=CreateObjectNoOffset(toolHash,p.x,p.y,p.z,true,true,false)
                if obj==0 then obj=CreateObjectNoOffset(toolHash,p.x,p.y,p.z,false,false,false) end
                if obj~=0 then
                    tool=obj
                    SetEntityCollision(obj,false,false)
                    AttachEntityToEntity(obj,actor,GetPedBoneIndex(actor,57005),.09,.015,-.02,
                        -80.0,0.0,-85.0,false,false,false,true,2,true)
                end
            end
            if cutTime and HasAnimDictLoaded(work) then
                TaskPlayAnim(actor,work,'idle_a',8.0,-5.0,550,48,1.2,false,false,false)
                cutTime=nil
            end
            Wait(50)
        end
        if serial==n then TriggerServerEvent('wire:leave',n) end
    end)
end
local function cleanup()
    if tool and DoesEntityExist(tool) then
        DetachEntity(tool,true,false)
        DeleteEntity(tool)
    end
    if actor and DoesEntityExist(actor) then
        StopAnimTask(actor,work,'idle_a',4.0)
        StopAnimTask(actor,kneel,'base',4.0)
        if previous and not IsEntityDead(actor) and HasPedGotWeapon(actor,previous,false) then
            SetCurrentPedWeapon(actor,previous,true)
        end
    end
    actor,tool,previous,cutTime=nil,nil,nil,nil
    RemoveAnimDict(work)
    RemoveAnimDict(kneel)
    SetModelAsNoLongerNeeded(toolHash)
end
local function close()
    if serial then cleanup() end
    if serial then SetNuiFocus(false,false) SendNUIMessage({action='close'}) end
    serial=nil stage=nil
end
RegisterCommand('disarm',function()
    if serial or IsNuiFocused() or IsPauseMenuActive() then return end
    local t=nearest()
    if t then TriggerServerEvent('wire:begin',t.kind,t.owner) end
end,false)
RegisterKeyMapping('disarm','Disarm nearest vest or sticky','keyboard','K')
RegisterNetEvent('wire:open',function(n,title,codes,order,preview,pos)
    if source~=65535 then return end
    if IsNuiFocused() or IsPauseMenuActive() then TriggerServerEvent('wire:leave',n) return end
    serial,stage=n,1
    animate(n,pos)
    SetNuiFocus(true,true)
    SendNUIMessage({action='open',serial=n,title=title,codes=codes,order=order,preview=preview})
end)
RegisterNetEvent('wire:next',function(n,wire)
    if source~=65535 or n~=serial then return end
    stage=stage+1
    SendNUIMessage({action='next',wire=wire})
end)
RegisterNetEvent('wire:close',function(text)
    if source~=65535 then return end
    close()
    if text then
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName(text)
        EndTextCommandThefeedPostTicker(false,false)
    end
end)
RegisterNUICallback('cut',function(d,cb)
    if serial and d.serial==serial and d.step==stage then cutTime=true TriggerServerEvent('wire:cut',serial,stage,d.wire) end
    cb({})
end)
RegisterNUICallback('leave',function(_,cb)
    if serial then TriggerServerEvent('wire:leave',serial) close() end
    cb({})
end)
CreateThread(function()
    local scan=0
    while true do
        if serial then
            DisableAllControlActions(0)
            DisablePlayerFiring(PlayerId(),true)
            Wait(0)
        else
            if GetGameTimer()>=scan then
                scan=GetGameTimer()+200
                near=nearest()
            end
            if near and not IsPauseMenuActive() and not IsNuiFocused() and not IsPedInAnyVehicle(PlayerPedId(),false) and not IsEntityDead(PlayerPedId()) then
                SetTextFont(4) SetTextScale(0.0,.43) SetTextCentre(true) SetTextOutline()
                BeginTextCommandDisplayText('STRING')
                AddTextComponentSubstringPlayerName('~b~K~s~  /disarm  |  '..(near.kind=='kerb_bombvest' and 'Vest' or 'IED'))
                EndTextCommandDisplayText(.5,.79)
                Wait(0)
            else Wait(150) end
        end
    end
end)
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() then close() end end)
