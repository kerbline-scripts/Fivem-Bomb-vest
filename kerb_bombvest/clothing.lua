-- Made by Kerbline | Discord: bigbojo4763
local male = GetHashKey('mp_m_freemode_01')
local saved, index
local function resolve(ped)
    if GetEntityModel(ped)~=male then return nil end
    if index~=nil then return index end
    for i=0,GetPedCollectionsCount(ped)-1 do
        local name=GetPedCollectionName(ped,i)
        local lower=(name or ''):lower()
        if lower=='male_apt01' or lower=='mp_m_freemode_01_male_apt01' then
            local id=GetPedDrawableGlobalIndexFromCollection(ped,9,name,0)
            if id and id>=0 and IsPedComponentVariationValid(ped,9,id,0) then
                index=id
                return id
            end
        end
    end
    index=false
    print('[kerb_bombvest] male_apt01 vest unavailable. Using drawn fallback.')
end

function WearingRigMesh(ped)
    local id=resolve(ped)
    return id and GetPedDrawableVariation(ped,9)==id and GetPedTextureVariation(ped,9)==0
end

function RestoreRigClothes()
    if saved and DoesEntityExist(saved.ped) and WearingRigMesh(saved.ped) then
        SetPedComponentVariation(saved.ped,9,saved.drawable,saved.texture,saved.palette)
    end
    saved=nil
end

function UpdateRigClothes(active)
    local ped=PlayerPedId()
    if saved and (not active or saved.ped~=ped or GetEntityModel(ped)~=male) then RestoreRigClothes() end
    if not active then return end
    local id=resolve(ped)
    if not id or WearingRigMesh(ped) then return end
    -- Track armour changes made by outfit menus while equipped.
    saved={ped=ped,drawable=GetPedDrawableVariation(ped,9),
        texture=GetPedTextureVariation(ped,9),palette=GetPedPaletteVariation(ped,9)}
    SetPedComponentVariation(ped,9,id,0,0)
end
