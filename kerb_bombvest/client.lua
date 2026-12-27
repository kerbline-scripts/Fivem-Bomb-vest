-- Made by Kerbline | Discord: bigbojo4763
local rigs, pose = {}, nil
local dict, clip = 'cellphone@','cellphone_text_read_base'
local function stopPose()
    if pose and DoesEntityExist(pose) then StopAnimTask(pose,dict,clip,2.0) end
    pose=nil
    RemoveAnimDict(dict)
end
local function mine() return rigs[GetPlayerServerId(PlayerId())] or 0 end
local function input(action) TriggerServerEvent('canvasrig:input',action) end
local samplePed,previousHP,previousArmour,reported
local function sampleDamage()
    local ped=PlayerPedId()
    local hp,armour=GetEntityHealth(ped),(GetPedArmour and GetPedArmour(ped) or 0)
    if samplePed==ped and not reported and (hp<previousHP or armour<previousArmour) then
        reported=true
        TriggerServerEvent('canvasrig:hurt')
    end
    samplePed,previousHP,previousArmour=ped,hp,armour
end
local holding,pending=false,false
local endsAt=0
RegisterNetEvent('canvasrig:fuse',function(seconds)
    if source~=65535 then return end
    endsAt=GetGameTimer()+seconds*1000
    SendNUIMessage({action='release',volume=Config.ReleaseVolume})
end)
local function checkButton(n)
    if IsPauseMenuActive() or IsNuiFocused() then
        if holding or (n==4 and not pending) then
            holding,pending=false,true
            input('cancel')
        end
    elseif holding then
        if not IsDisabledControlPressed(0,24) then
            holding,pending=false,true
            input('release')
        end
    elseif not pending then
        if n==4 then input('cancel') pending=true
        elseif IsDisabledControlJustPressed(0,25) then input('flap')
        elseif n==3 and IsDisabledControlJustPressed(0,24) then
            holding=true
            input('hold')
        end
    end
end
RegisterNetEvent('canvasrig:update',function(id,n)
    if source~=65535 then return end
    if id==GetPlayerServerId(PlayerId()) then
        if n==0 then samplePed,reported=nil,false
        elseif not rigs[id] then sampleDamage() end
    end
    rigs[id]=n>0 and n or nil
    if id==GetPlayerServerId(PlayerId()) and n~=4 then holding,pending=false,false end
    if id==GetPlayerServerId(PlayerId()) then UpdateRigClothes(n>0) end
    if id==GetPlayerServerId(PlayerId()) and (n<2 or n==5) then stopPose() end
    if id==GetPlayerServerId(PlayerId()) and n~=5 and endsAt~=0 then
        endsAt=0
        SendNUIMessage({action='stopRelease'})
    end
end)
RegisterNetEvent('canvasrig:notice',function(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false,false)
end)
RegisterNetEvent('canvasrig:effect',function(p)
    if source~=65535 then return end
    local ped=PlayerPedId()
    AddExplosion(p.x,p.y,p.z+0.18,2,Config.AreaDamage and 1.0 or 0.0,true,false,0.0,not Config.AreaDamage)
    SetEntityHealth(ped,0)
end)
-- Only the controlling client explodes each network vehicle.
local function wave(p,visible)
    local radius=Config.VehicleRadius
    if radius<=0 then return end
    local cars={}
    if Config.AreaDamage then
        for _,car in ipairs(GetGamePool('CVehicle')) do
            local d=#(GetEntityCoords(car)-p)
            if d<=radius then cars[car]=d end
        end
    end
    local start=GetGameTimer()
    local ring=1
    while true do
        local fraction=math.min(1,(GetGameTimer()-start)/math.max(1,Config.WaveMs))
        for car,d in pairs(cars) do
            if d<=fraction*radius then
                cars[car]=nil
                if DoesEntityExist(car) and IsEntityAVehicle(car) and not IsEntityDead(car)
                    and #(GetEntityCoords(car)-p)<=radius then
                    if not NetworkGetEntityIsNetworked(car) then
                        ExplodeVehicle(car,true,false)
                    elseif NetworkHasControlOfEntity(car) then
                        NetworkExplodeVehicle(car,true,false,false)
                    end
                end
            end
        end
        if visible and ring<=3 and fraction>=ring/4 and HasNamedPtfxAssetLoaded('core') then
            local r=radius*ring/4
            for i=1,8 do
                local a=i*math.pi/4+ring*.39
                UseParticleFxAssetNextCall('core')
                StartParticleFxNonLoopedAtCoord('exp_grd_grenade',p.x+r*math.cos(a),
                    p.y+r*math.sin(a),p.z-.35,0.0,0.0,0.0,Config.BlastScale*(.46-.08*ring),false,false,false)
            end
            ring=ring+1
        end
        if fraction>=1 then break end
        Wait(0)
    end
end
RegisterNetEvent('canvasrig:blastFx',function(p)
    if source~=65535 then return end
    local distance = #(GetGameplayCamCoord()-p)
    CreateThread(function() wave(p,distance<Config.FxRadius and Config.BlastScale>0) end)
    if distance >= Config.FxRadius then return end
    if Config.BoomVolume>0 then
        SendNUIMessage({action='boom',volume=math.min(1.0,Config.BoomVolume*(1-distance/Config.FxRadius)^1.6)})
    end
    local start = GetGameTimer()
    if Config.SmokeScale>0 or Config.BlastScale>0 then RequestNamedPtfxAsset('core') end
    if distance<Config.ShakeRadius and Config.ShakeStrength>0 then
        local weight = (1-distance/Config.ShakeRadius)^2
        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE',Config.ShakeStrength*weight)
    end
    local fired=false
    repeat
        if not fired and Config.BlastScale>0 and HasNamedPtfxAssetLoaded('core') then
            UseParticleFxAssetNextCall('core')
            StartParticleFxNonLoopedAtCoord('exp_grd_grenade',p.x,p.y,p.z+0.2,
                0.0,0.0,0.0,Config.BlastScale,false,false,false)
            fired=true
        end
        if GetGameTimer()-start >= Config.FlashMs then break end
        local fade = 1-(GetGameTimer()-start)/Config.FlashMs
        DrawLightWithRange(p.x,p.y,p.z+0.25,255,math.floor(115+95*fade),
            math.floor(42+98*fade),23.0,9.0*fade*fade)
        Wait(0)
    until false
    if Config.SmokeScale<=0 then
        if Config.BlastScale>0 then SetTimeout(Config.WaveMs+100,function() RemoveNamedPtfxAsset('core') end) end
        return
    end
    while not HasNamedPtfxAssetLoaded('core') and GetGameTimer()-start<1000 do Wait(0) end
    if HasNamedPtfxAssetLoaded('core') then
        UseParticleFxAssetNextCall('core')
        StartParticleFxNonLoopedAtCoord('exp_grd_grenade_smoke',p.x,p.y,p.z+0.22,
            0.0,0.0,0.0,Config.SmokeScale,false,false,false)
    end
    SetTimeout(Config.WaveMs+100,function() RemoveNamedPtfxAsset('core') end)
end)
RegisterCommand('bombvest',function() input('wear') end,false)
RegisterCommand('rigremote',function() if mine()>0 then input('remote') end end,false)
RegisterKeyMapping('rigremote','Canvas rig | draw or stow phone','keyboard',Config.RemoteKey)
CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(200) end
    TriggerServerEvent('canvasrig:sync')
    TriggerEvent('chat:addSuggestion','/bombvest','Put the vest on or take it off')
    TriggerEvent('chat:addSuggestion','/rigremote','Draw or stow the phone')
    while true do
        local n,ped=mine(),PlayerPedId()
        UpdateRigClothes(n>0)
        if n>=2 and n<5 then
            if pose and pose~=ped then stopPose() end
            SetCurrentPedWeapon(ped,GetHashKey('WEAPON_UNARMED'),true)
            if not HasAnimDictLoaded(dict) then RequestAnimDict(dict)
            elseif not IsEntityPlayingAnim(ped,dict,clip,3) then
                TaskPlayAnim(ped,dict,clip,4.0,-4.0,-1,49,0.0,false,false,false)
                pose=ped
            end
        elseif pose then stopPose() end
        Wait(250)
    end
end)
local function hint(s)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(s)
    EndTextCommandDisplayHelp(0,false,true,-1)
end
CreateThread(function()
    while true do
        local n=mine()
        if n>0 then sampleDamage() end
        if n>=2 and n<5 then
            DisablePlayerFiring(PlayerId(),true)
            for _,k in ipairs({24,25,37,140,141,142}) do DisableControlAction(0,k,true) end
            checkButton(n)
            if holding then hint('~r~ARMED~s~  Keep holding ~INPUT_ATTACK~~n~Release to start fuse')
            elseif not pending then
                hint((n==3 and '~INPUT_ATTACK~ Hold to arm, release to start fuse~n~~INPUT_AIM~ Lock phone' or '~INPUT_AIM~ Unlock phone')..'~n~/rigremote  Stow')
            end
        elseif n==1 then hint('/rigremote  Draw phone') end
        if next(rigs) then
            local here=GetGameplayCamCoord()
            for id,state in pairs(rigs) do
                local player=GetPlayerFromServerId(id)
                if player~=-1 then
                    local ped=GetPlayerPed(player)
                    local dist=#(here-GetEntityCoords(ped))
                    if dist<Config.Range and IsEntityVisible(ped) and IsEntityOnScreen(ped) then
                        DrawRig(ped,state,dist)
                    end
                end
            end
            Wait(0)
        else Wait(150) end
    end
end)
AddEventHandler('onResourceStop',function(name)
    if name==GetCurrentResourceName() then
        RestoreRigClothes()
        stopPose()
        TriggerEvent('chat:removeSuggestion','/bombvest')
        TriggerEvent('chat:removeSuggestion','/rigremote')
    end
end)

-- Each client renders one local handset per nearby wearer. State comes from the server.
local phoneHash=GetHashKey('prop_v_m_phone_o1s')
local phones={}
local function removePhone(id)
    local obj=phones[id]
    if obj and DoesEntityExist(obj) then
        DetachEntity(obj,true,false)
        DeleteEntity(obj)
    end
    phones[id]=nil
end
local function updatePhones()
    local wanted={}
    local here=GetGameplayCamCoord()
    for id,state in pairs(rigs) do
        if state>=2 and state<5 then
            local player=GetPlayerFromServerId(id)
            if player~=-1 then
                local ped=GetPlayerPed(player)
                if DoesEntityExist(ped) and IsEntityVisible(ped) and not IsEntityDead(ped)
                    and (player==PlayerId() or #(here-GetEntityCoords(ped))<Config.Range) then
                    wanted[id]=ped
                end
            end
        end
    end
    for id,obj in pairs(phones) do
        if not wanted[id] or not DoesEntityExist(obj) or not IsEntityAttachedToEntity(obj,wanted[id]) then
            removePhone(id)
        end
    end
    for id,ped in pairs(wanted) do
        if not phones[id] then
            if not HasModelLoaded(phoneHash) then RequestModel(phoneHash)
            else
                local p=GetEntityCoords(ped)
                local obj=CreateObjectNoOffset(phoneHash,p.x,p.y,p.z,false,false,false)
                if obj~=0 then
                    SetEntityCollision(obj,false,false)
                    AttachEntityToEntity(obj,ped,GetPedBoneIndex(ped,28422),
                        0.0,0.0,0.0,0.0,0.0,0.0,false,false,false,true,2,true)
                    phones[id]=obj
                end
            end
        end
    end
    if not next(wanted) and HasModelLoaded(phoneHash) then SetModelAsNoLongerNeeded(phoneHash) end
end
CreateThread(function()
    while true do
        if next(rigs) or next(phones) then updatePhones() end
        Wait(100)
    end
end)
AddEventHandler('onResourceStop',function(name)
    if name~=GetCurrentResourceName() then return end
    for id in pairs(phones) do removePhone(id) end
    SetModelAsNoLongerNeeded(phoneHash)
end)

exports('NearestWireTarget',function()
    local here=GetEntityCoords(PlayerPedId())
    local best,dist=nil,3.0
    local function consider(id,pos)
        local d=#(here-pos)
        if d<dist then best,dist=id,d end
    end

    for id in pairs(rigs) do
        local player=GetPlayerFromServerId(id)
        if player~=-1 and player~=PlayerId() then
            local ped=GetPlayerPed(player)
            if DoesEntityExist(ped) then consider(id,GetEntityCoords(ped)) end
        end
    end

    if best then return {owner=best,distance=dist} end
end)
