-- Made by Kerbline | Discord: bigbojo4763
local model,phone=GetHashKey('w_ex_krsticky'),GetHashKey('prop_v_m_phone_o1s')
local dict,clip='cellphone@','cellphone_text_read_base'
local records,props,phones={},{},{}
local equipped,holding,pending,dig,hand=false,false,false,nil,nil
local recovered=false
local function me() return GetPlayerServerId(PlayerId()) end
local function mode() return records[me()] and records[me()].mode or 0 end
local function msg(s)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(s)
    EndTextCommandThefeedPostTicker(false,false)
end
local function hint(s)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(s)
    EndTextCommandDisplayHelp(0,false,false,-1)
end
local function drop(obj)
    if obj and DoesEntityExist(obj) then
        DetachEntity(obj,true,false)
        DeleteEntity(obj)
    end
end
local function spawn(hash,p)
    if not HasModelLoaded(hash) then RequestModel(hash) return end
    local obj=CreateObjectNoOffset(hash,p.x,p.y,p.z,false,false,false)
    if obj==0 then return end
    SetEntityCollision(obj,false,false)
    FreezeEntityPosition(obj,true)
    return obj
end
local function inHand(hash,ped)
    local obj=spawn(hash,GetEntityCoords(ped))
    if obj then
        FreezeEntityPosition(obj,false)
        AttachEntityToEntity(obj,ped,GetPedBoneIndex(ped,28422),0.0,0.0,0.0,0.0,0.0,0.0,false,false,false,true,2,true)
    end
    return obj
end
local carryDict='anim@heists@box_carry@'
local unarmed=GetHashKey('WEAPON_UNARMED')
local previousWeapon,carrier,nextAnim=nil,nil,0
-- The supplied drawable is longest on local Y. Centre its bounds, not its pivot.
local lo,hi,centre
local function alignCarry(obj,ped)
    if not centre then
        lo,hi=GetModelDimensions(model)
        centre=(lo+hi)*0.5
    end
    local function palm(handBone,knuckle)
        local a=GetPedBoneCoords(ped,handBone,0.0,0.0,0.0)
        local b=GetPedBoneCoords(ped,knuckle,0.0,0.0,0.0)
        if #(a-b)>.2 then return a end
        return a+(b-a)*.78
    end
    local left=palm(18905,26672)
    local right=palm(57005,58870)
    local span=right-left
    local length=#span
    if length<.09 or length>.95 then SetEntityVisible(obj,false,false) return end
    local along=span/length
    local across=cross(along,vector3(0,0,1))
    if #across<.1 then SetEntityVisible(obj,false,false) return end
    across=across/#across
    local up=cross(across,along)
    local cfg=Sticky.Carry
    local mid=(left+right)*.5+up*cfg.lift+GetEntityForwardVector(ped)*cfg.forward
    local scale=math.min(1.32,math.max(1.0,(length+cfg.overhang*2)/math.max(.01,hi.y-lo.y)))
    local f=along*scale
    local q=mid-across*centre.x-f*centre.y-up*centre.z
    SetEntityMatrix(obj,f.x,f.y,f.z,across.x,across.y,across.z,up.x,up.y,up.z,q.x,q.y,q.z)
    SetEntityVisible(obj,true,false)
end
local viewers={}
local function grip(obj,ped)
    if not obj or not DoesEntityExist(obj) then
        obj=spawn(model,GetEntityCoords(ped))
        if not obj then return end
    end
    alignCarry(obj,ped)
    return obj
end
-- Replicate the carry flag; each observer uses their local interpolated hand positions.
CreateThread(function()
    local scan=0
    while true do
        if GetGameTimer()>=scan then
            scan=GetGameTimer()+250
            local keep={}
            for _,pid in ipairs(GetActivePlayers()) do
                if pid~=PlayerId() and Player(GetPlayerServerId(pid)).state.krTwoHand then
                    local ped=GetPlayerPed(pid)
                    if DoesEntityExist(ped) and #(GetEntityCoords(ped)-GetGameplayCamCoord())<75 then
                        keep[pid]=viewers[pid] or {}
                    end
                end
            end
            for pid,v in pairs(viewers) do if not keep[pid] then drop(v.obj) end end
            viewers=keep
        end
        for pid,v in pairs(viewers) do
            local ped=GetPlayerPed(pid)
            if NetworkIsPlayerActive(pid) and DoesEntityExist(ped) and IsEntityVisible(ped) and not IsEntityDead(ped)
                and IsEntityPlayingAnim(ped,carryDict,'idle',3) then
                v.obj=grip(v.obj,ped)
            elseif v.obj then drop(v.obj) v.obj=nil end
        end
        Wait(next(viewers) and 0 or 200)
    end
end)
local function lower()
    if carrier and DoesEntityExist(carrier) then StopAnimTask(carrier,carryDict,'idle',2.0) end
    if carrier then LocalPlayer.state:set("krTwoHand",false,true) end
    drop(hand)
    carrier,hand,nextAnim=nil,nil,0
end
local function carry(ped,now)
    if carrier and carrier~=ped then lower() end
    carrier=ped
    if GetSelectedPedWeapon(ped)~=unarmed then SetCurrentPedWeapon(ped,unarmed,true) end
    if not HasAnimDictLoaded(carryDict) then RequestAnimDict(carryDict) return false end
    if now>=nextAnim and not IsEntityPlayingAnim(ped,carryDict,'idle',3) then
        TaskPlayAnim(ped,carryDict,'idle',6.0,-4.0,-1,49,0.0,false,false,false)
        nextAnim=now+450
    end
    if not IsEntityPlayingAnim(ped,carryDict,'idle',3) then
        if hand then SetEntityVisible(hand,false,false) end
        return false
    end
    local first=not hand
    hand=grip(hand,ped)
    if first and hand then LocalPlayer.state:set('krTwoHand',true,true) end
    return hand~=nil
end
local function reset()
    local ped=PlayerPedId()
    if dig then ClearPedTasks(ped) dig=nil end
    lower()
    if equipped and previousWeapon and not IsEntityDead(ped) and HasPedGotWeapon(ped,previousWeapon,false) then
        SetCurrentPedWeapon(ped,previousWeapon,true)
    end
    previousWeapon=nil
    recovered=false
    equipped=false holding=false pending=false
    StopAnimTask(ped,dict,clip,2.0)
    SendNUIMessage({play=false})
end
local vestMode=0
RegisterNetEvent('canvasrig:update',function(id,state)
    if source~=65535 or id~=me() then return end
    vestMode=state
    if state>=2 and not recovered and (equipped or (mode()>=2 and mode()<=4)) then
        ExecuteCommand('stickyclear')
        reset()
        msg('Sticky placement cleared. Stow the vest phone before using the sticky controller.')
    end
end)

local function key(k) TriggerServerEvent('kr:key',k) end
RegisterNetEvent('kr:msg',function(s) if source==65535 then msg(s) end end)
RegisterNetEvent('kr:reset',function() if source==65535 then reset() end end)
RegisterNetEvent('kr:equip',function()
    if source~=65535 or equipped then return end
    if vestMode>=2 then return msg('Stow your Canvas Rig phone first.') end
    if not IsModelValid(model) then return msg('Model unavailable. Check weaponarchetypes.meta and reconnect.') end
    local ped=PlayerPedId()
    equipped=true
    RequestModel(model)
    previousWeapon=GetSelectedPedWeapon(ped)
    SetCurrentPedWeapon(ped,unarmed,true)
    RequestAnimDict(carryDict)
end)
RegisterNetEvent('kr:recovered',function()
    if source~=65535 then return end
    local ped=PlayerPedId()
    equipped=true
    recovered=true
    previousWeapon=GetSelectedPedWeapon(ped)
    SetCurrentPedWeapon(ped,unarmed,true)
    RequestModel(model)
    RequestAnimDict(carryDict)
    msg('Recovered IED. Use /dispose IED to remove it.')
end)
RegisterNetEvent('kr:update',function(id,r)
    if source~=65535 then return end
    local old=records[id] and records[id].mode or 0
    records[id]=r or nil
    if r and r.mode==5 then RequestNamedPtfxAsset('core') end
    if not r then drop(props[id]) props[id]=nil end
    if id~=me() then return end
    local m=mode()
    if m==0 then reset() return end
    if equipped then reset() end
    if m~=4 then holding=false pending=false end
    if m==5 and old~=5 then SendNUIMessage({play=true,volume=Sticky.Volume}) end
    if m==1 or m==5 then StopAnimTask(PlayerPedId(),dict,clip,2.0) end
end)
-- Distance to the nearest point of an oriented model box, including long vehicles.
local function exposure(ent,p,radius)
    if radius<=0 or not DoesEntityExist(ent) or IsEntityDead(ent) then return 0 end
    if NetworkGetEntityIsNetworked(ent) and not NetworkHasControlOfEntity(ent) then return 0 end
    if not GetEntityCanBeDamaged(ent) then return 0 end
    local a,b=GetModelDimensions(GetEntityModel(ent))
    local pt=GetOffsetFromEntityGivenWorldCoords(ent,p.x,p.y,p.z)
    local function limit(x,lo,hi) return math.max(lo,math.min(hi,x)) end
    local hit=vector3(limit(pt.x,a.x,b.x),limit(pt.y,a.y,b.y),limit(pt.z,a.z,b.z))
    return math.max(0,1-#(pt-hit)/radius),hit
end
local function impact(p)
    for _,v in ipairs(GetGamePool('CVehicle')) do
        local k,h=exposure(v,p,Sticky.VehicleRadius)
        if k>0 and Sticky.DestroyVehicles then
            if NetworkGetEntityIsNetworked(v) then
                NetworkExplodeVehicle(v,true,false,false)
            else
                ExplodeVehicle(v,true,false)
            end
        elseif k>0 then
            local engine,body=GetVehicleEngineHealth(v),GetVehicleBodyHealth(v)
            SetVehicleDamage(v,h.x,h.y,h.z,400.0*k,120.0,true)
            SetVehicleBodyHealth(v,math.min(GetVehicleBodyHealth(v),math.max(0.0,body-Sticky.BodyDamage*k)))
            SetVehicleEngineHealth(v,math.min(GetVehicleEngineHealth(v),math.max(-4000.0,engine-Sticky.EngineDamage*k)))
        end
    end
    for _,obj in ipairs(GetGamePool('CObject')) do
        if DoesEntityExist(obj) and not IsEntityAttached(obj) and GetEntityModel(obj)~=model
            and #(GetEntityCoords(obj)-p)<Sticky.ObjectRadius+25 then
            local k=exposure(obj,p,Sticky.ObjectRadius)
            if k>0 then
                SetEntityHealth(obj,math.max(0,GetEntityHealth(obj)-math.floor(Sticky.ObjectDamage*k)))
            end
        end
    end
end
local function spectacle(p)
    local distance=#(GetGameplayCamCoord()-p)
    if distance<85 and Sticky.ShakeStrength>0 then
        ShakeGameplayCam('LARGE_EXPLOSION_SHAKE',Sticky.ShakeStrength*(1-distance/85)^2)
    end
    RequestNamedPtfxAsset('core')
    local started=GetGameTimer()
    local function burst(name,x,y,z,size)
        if size<=0 then return end
        UseParticleFxAssetNextCall('core')
        StartParticleFxNonLoopedAtCoord(name,p.x+x,p.y+y,p.z+z,0.0,0.0,0.0,size,false,false,false)
    end
    local stage=0
    while GetGameTimer()-started<1300 do
        local t=GetGameTimer()-started
        if t<320 and Sticky.FlashRange>0 then
            local glow=1-t/320
            DrawLightWithRange(p.x,p.y,p.z+2.0,255,math.floor(90+135*glow),math.floor(30+150*glow),
                Sticky.FlashRange,11.0*glow*glow)
        end
        if HasNamedPtfxAssetLoaded('core') then
            if stage==0 then
                burst('exp_grd_grenade',0,0,1.2,Sticky.FireballScale)
                stage=1
            elseif stage==1 and t>=100 then
                for i=1,8 do
                    local a=i*math.pi/4
                    burst('exp_grd_grenade',math.cos(a)*7,math.sin(a)*7,1.0,Sticky.FireballScale*.48)
                end
                stage=2
            elseif stage==2 and t>=225 then
                burst('exp_grd_grenade',0,0,7.5,Sticky.FireballScale*.78)
                burst('exp_grd_grenade_smoke',0,0,1.5,Sticky.SmokeScale)
                stage=3
            elseif stage==3 and t>=550 then
                burst('exp_grd_grenade_smoke',0,0,9.0,Sticky.SmokeScale*.8)
                break
            end
        end
        Wait(0)
    end
    RemoveNamedPtfxAsset('core')
end
RegisterNetEvent('kr:effect',function(id,fallback,primary,fatal)
    if source~=65535 then return end
    local p=fallback
    if primary then AddExplosion(p.x,p.y,p.z+.08,2,1.0,true,false,.45,false) end
    CreateThread(function() spectacle(p) end)
    if fatal then
        local ped=PlayerPedId()
        if not IsEntityDead(ped) then SetEntityHealth(ped,0) end
    end
    if Sticky.AffectNPCs then
        for _,ped in ipairs(GetGamePool('CPed')) do
            if DoesEntityExist(ped) and not IsPedAPlayer(ped) and not IsEntityDead(ped)
                and #(GetEntityCoords(ped)-p)<=Sticky.PlayerRadius
                and (not NetworkGetEntityIsNetworked(ped) or NetworkHasControlOfEntity(ped)) then
                SetEntityHealth(ped,0)
            end
        end
    end
    impact(p)
end)
RegisterCommand('stickyphone',function() if vestMode>=2 then return msg('Stow your Canvas Rig phone first.') end if mode()>0 and mode()<4 then key('phone') end end,false)
RegisterKeyMapping('stickyphone','Sticky | draw or stow phone','keyboard','J')
local function anchor(r)
    if r.net==0 then return r.pos,r.normal end
    if not NetworkDoesEntityExistWithNetworkId(r.net) then return end
    local ent=NetworkGetEntityFromNetworkId(r.net)
    if ent==0 then return end
    local a=math.rad(GetEntityHeading(ent)-r.heading)
    local function turn(v)
        return vector3(v.x*math.cos(a)-v.y*math.sin(a),v.x*math.sin(a)+v.y*math.cos(a),v.z)
    end
    return GetEntityCoords(ent)+turn(r.offset),turn(r.normal)
end
local function orient(obj,p,n,buried)
    local right=math.abs(n.z)>.98 and vector3(1,0,0) or cross(vector3(0,0,1),n)
    if math.abs(n.z)>.98 then right=right-n*n.x end
    right=right/#right
    local f=cross(n,right)
    local q=p+n*(buried and -Sticky.Depth or Sticky.PropOffset)
    SetEntityMatrix(obj,f.x,f.y,f.z,right.x,right.y,right.z,n.x,n.y,n.z,q.x,q.y,q.z)
    SetEntityVisible(obj,not buried,false)
end
CreateThread(function()
    AddTextEntry('WT_KRSTICKY','Kerbline IED')
    TriggerEvent('chat:addSuggestion','/IED','Equip the IED for placement')
    while not NetworkIsSessionStarted() do Wait(200) end
    TriggerServerEvent('kr:sync')
    while true do
        local here=GetEntityCoords(PlayerPedId())
        for id,r in pairs(records) do
            local p,n=anchor(r)
            if p and #(p-here)<160 then
                if not props[id] or not DoesEntityExist(props[id]) then props[id]=spawn(model,p) end
                if props[id] then orient(props[id],p,n,r.buried) end
            elseif props[id] then drop(props[id]) props[id]=nil end
            local player=id>0 and GetPlayerFromServerId(id) or -1
            if player~=-1 and r.mode>=2 and r.mode<=4 then
                local ped=GetPlayerPed(player)
                if not phones[id] or not IsEntityAttachedToEntity(phones[id],ped) then
                    drop(phones[id]) phones[id]=inHand(phone,ped)
                end
                if id==me() then
                    SetCurrentPedWeapon(ped,GetHashKey('WEAPON_UNARMED'),true)
                    if not HasAnimDictLoaded(dict) then RequestAnimDict(dict)
                    elseif not IsEntityPlayingAnim(ped,dict,clip,3) then
                        TaskPlayAnim(ped,dict,clip,4.0,-4.0,-1,49,0.0,false,false,false)
                    end
                end
            elseif phones[id] then drop(phones[id]) phones[id]=nil end
        end
        for id,obj in pairs(phones) do if not records[id] then drop(obj) phones[id]=nil end end
        Wait(100)
    end
end)
local function aim(ped)
    local p=GetGameplayCamCoord()
    local rot=GetGameplayCamRot(2)
    local a,b=math.rad(rot.z),math.rad(rot.x)
    local q=p+vector3(-math.sin(a)*math.cos(b),math.cos(a)*math.cos(b),math.sin(b))*14
    local test=StartExpensiveSynchronousShapeTestLosProbe(p.x,p.y,p.z,q.x,q.y,q.z,19,ped,7)
    local status,hit,point,n,ent=GetShapeTestResult(test)
    if status~=2 or not hit or #(point-GetEntityCoords(ped))>Sticky.Reach then return end
    local net=0
    if ent~=0 and DoesEntityExist(ent) then
        if IsEntityAPed(ent) then return end
        if NetworkGetEntityIsNetworked(ent) then net=NetworkGetNetworkIdFromEntity(ent)
        elseif IsEntityAVehicle(ent) then return end
    end
    return {p=point,n=n,net=net,ground=net==0 and n.z>=.75 and ent==0}
end
local function submit(t,buried)
    TriggerServerEvent('kr:place',t.p,t.n,t.net,buried)
end
local target,nextRay=nil,0
local function placement(ped)
    local now=GetGameTimer()
    if IsEntityDead(ped) or IsPedInAnyVehicle(ped,false) then reset() return end
    if dig then
        hint('Digging... ~INPUT_FRONTEND_CANCEL~ Cancel')
        if IsControlJustPressed(0,177) or #(GetEntityCoords(ped)-dig.start)>1.2 or now>=dig.finish then
            ClearPedTasks(ped)
            if now>=dig.finish and #(GetEntityCoords(ped)-dig.start)<=1.2 then submit(dig,true) end
            dig=nil
        end
        return
    end
    if not carry(ped,now) then hint('Loading carry model...') return end
    if recovered then hint("Disarmed IED   |   /dispose IED") return end
    if now>=nextRay then target=aim(ped) nextRay=now+45 end
    if not target then hint('Aim at a nearby surface  |  /stickyclear to cancel') return end
    local t=target
    DrawMarker(28,t.p.x,t.p.y,t.p.z,0.0,0.0,0.0,0.0,0.0,0.0,.045,.045,.045,78,244,186,210,false,false,2,false,nil,nil,false)
    hint('~INPUT_PICKUP~ Attach'..(t.ground and '   ~INPUT_DETONATE~ Dig' or '')..'   /stickyclear')
    if IsDisabledControlJustPressed(0,38) then submit(t,false)
    elseif t.ground and IsDisabledControlJustPressed(0,47) then
        lower()
        dig=t dig.start=GetEntityCoords(ped) dig.finish=now+Sticky.DigMs
        TaskStartScenarioInPlace(ped,'WORLD_HUMAN_GARDENER_PLANT',0,true)
    end
end
CreateThread(function()
    while true do
        local m=mode()
        if equipped or (m>=2 and m<=4) then
            if equipped then
                DisableControlAction(0,21,true)
                DisableControlAction(0,22,true)
                DisableControlAction(0,23,true)
                DisableControlAction(0,44,true)
            end
            DisablePlayerFiring(PlayerId(),true)
            for _,k in ipairs({24,25,37,38,47,140,141,142}) do DisableControlAction(0,k,true) end
            if IsPauseMenuActive() or IsNuiFocused() then
                if equipped and hand then alignCarry(hand,PlayerPedId()) end
                if holding then holding=false pending=true key('cancel') end
            elseif equipped then placement(PlayerPedId())
            elseif holding then
                hint('Holding  |  Release to start fuse')
                if not IsDisabledControlPressed(0,24) then holding=false pending=true key('release') end
            elseif not pending then
                hint(m==2 and '~INPUT_AIM~ Unlock phone' or '~INPUT_ATTACK~ Hold then release   ~INPUT_AIM~ Lock')
                if IsDisabledControlJustPressed(0,25) then key('lock')
                elseif m==3 and IsDisabledControlJustPressed(0,24) then holding=true key('hold') end
            end
            Wait(0)
        elseif m==1 and vestMode<2 then hint('/stickyphone  |  /stickyclear') Wait(0)
        else Wait(100) end
    end
end)
AddEventHandler('onResourceStop',function(name)
    if name=='kerb_bombvest' then vestMode=0 end
    if name~=GetCurrentResourceName() then return end
    TriggerEvent('chat:removeSuggestion','/IED')
    reset()
    for _,v in pairs(viewers) do drop(v.obj) end
    for _,obj in pairs(props) do drop(obj) end
    for _,obj in pairs(phones) do drop(obj) end
    RemoveAnimDict(carryDict)
    SetModelAsNoLongerNeeded(model) SetModelAsNoLongerNeeded(phone)
end)


exports('NearestWireTarget',function()
    local here=GetEntityCoords(PlayerPedId())
    local best,dist=nil,3.0
    local function consider(id,pos)
        local d=#(here-pos)
        if d<dist then best,dist=id,d end
    end

    for id,r in pairs(records) do
        local pos=anchor(r)
        if pos and not r.inert then consider(id,pos) end
    end

    if best then return {owner=best,distance=dist} end
end)

CreateThread(function()
    local nearby,nextScan=nil,0
    while true do
        local ped=PlayerPedId()
        if equipped or mode()~=0 or vestMode>=2 or IsPauseMenuActive() or IsNuiFocused()
            or IsPedInAnyVehicle(ped,false) or IsEntityDead(ped) then
            nearby=nil
        elseif GetGameTimer()>=nextScan then
            nextScan=GetGameTimer()+150
            nearby=nil
            local here,best=GetEntityCoords(ped),2.0
            for key,r in pairs(records) do
                if r.inert then
                    local pos=anchor(r)
                    if pos and #(here-pos)<=best then
                        nearby=key best=#(here-pos)
                    end
                end
            end
        end
        if nearby and records[nearby] then
            hint('~INPUT_PICKUP~ Pick up disarmed IED')
            if IsControlJustPressed(0,38) then
                TriggerServerEvent('kr:pickup',nearby)
                nearby=nil
            end
            Wait(0)
        else Wait(100) end
    end
end)
