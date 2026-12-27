-- Made by Kerbline | Discord: bigbojo4763
-- Local axes: right, forward, up. Build indexed meshes once.
local v=vector3
local canvas,edge,steel,red,dark={174,141,86},{107,83,52},{213,204,177},{203,32,26},{48,45,41}
local function mesh()
    return {points={},faces={}}
end
local function point(m,p)
    local i=#m.points+1
    m.points[i]=p
    return i
end
local function face(m,a,b,c,color,f)
    local t=m.faces
    t[#t+1]={a,b,c,math.floor(color[1]*f),math.floor(color[2]*f),math.floor(color[3]*f)}
end
local function quad(m,a,b,c,d,color,f)
    face(m,a,b,c,color,f)
    face(m,a,c,d,color,f)
end
local function box(m,x,y,z,w,d,h,color,tilt)
    local k=#m.points
    for _,u in ipairs({-1,1}) do
        for _,s in ipairs({{-1,-1},{1,-1},{1,1},{-1,1}}) do
            point(m,v(x+s[1]*w/2+u*(tilt or 0)/2,y+s[2]*d/2,z+u*h/2))
        end
    end
    quad(m,k+4,k+3,k+2,k+1,color,.52)
    quad(m,k+5,k+6,k+7,k+8,color,1.1)
    for i=1,4 do
        local a,b=k+i,k+i%4+1
        quad(m,a,b,b+4,a+4,color,({.84,.67,1,.77})[i])
    end
end
local function tube(m,x,y,z,r,h,color,n)
    local k=#m.points
    for i=0,n-1 do
        local a=i*math.pi*2/n
        local p=v(x+r*math.cos(a),y+r*math.sin(a),z)
        point(m,p)
        point(m,p+v(0,0,h))
    end
    for i=0,n-1 do
        local a,b=k+1+2*i,k+1+2*((i+1)%n)
        quad(m,a,b,b+1,a+1,color,.79+.25*math.cos(i*math.pi*2/n-1.9))
        if i>0 and i<n-1 then
            face(m,k+2,a+1,b+1,color,1.09)
            face(m,k+1,b,a,color,.55)
        end
    end
end
local function vest(detail)
    local m=mesh()
    box(m,0,0,-.115,.37,.302,.052,edge)
    for _,s in ipairs({-1,1}) do
        box(m,s*.115,.132,.031,.047,.027,.285,canvas,-s*.025)
        box(m,s*.11,-.124,.027,.044,.026,.286,canvas,s*.025)
        box(m,s*.115,.005,.17,.047,.267,.022,canvas)
        box(m,0,-.146,.035,.036,.012,.19,edge,s*.245)
        box(m,s*.187,.009,-.107,.03,.136,.093,canvas)
    end
    box(m,0,-.17,-.12,.16,.046,.093,dark)
    box(m,0,-.196,-.127,.123,.012,.068,canvas)
    for i=-2,2 do
        local x,y=i*.086,.201-i*i*.016
        tube(m,x,y,-.185,.042,.201,canvas,detail and 12 or 6)
        if detail then
            tube(m,x,y,.016,.034,.016,steel,8)
            for _,z in ipairs({-.178,-.018}) do tube(m,x,y,z,.043,.009,edge,10) end
            box(m,x,y+.042,-.053,.022,.006,.052,edge)
            box(m,x,y+.047,-.068,.009,.004,.009,steel)
            if i<2 then
                for j=0,9 do
                    local t=j/10
                    box(m,x+t*.086,.201-(i+t)^2*.016,.033+.072*math.sin(t*math.pi),.009,.009,.024,red)
                end
            end
        end
    end
    return m
end
local full,lod=vest(true),vest(false)
local function render(m,o,r,f,u)
    local pts=m.world or {}
    m.world=pts
    for i,p in ipairs(m.points) do pts[i]=o+r*p.x+f*p.y+u*p.z end
    for _,t in ipairs(m.faces) do
        local a,b,c=pts[t[1]],pts[t[2]],pts[t[3]]
        DrawPoly(a.x,a.y,a.z,b.x,b.y,b.z,c.x,c.y,c.z,t[4],t[5],t[6],255)
        DrawPoly(a.x,a.y,a.z,c.x,c.y,c.z,b.x,b.y,b.z,t[4],t[5],t[6],255)
    end
end
function DrawRig(ped,state,dist)
    local function bone(id) return GetPedBoneCoords(ped,id,0.0,0.0,0.0) end
    local chest=bone(24818)
    local up=chest-bone(11816)
    local right=bone(40269)-bone(45509)
    if #up<.01 or #right<.01 then return end
    up=up/#up
    local front=cross(up,right)
    if #front<.01 then return end
    front=front/#front
    right=cross(front,up)
    local origin=chest+up*Config.ChestHeight+front*Config.ChestForward
    if not WearingRigMesh(ped) then render(dist<9 and full or lod,origin,right*Config.Width,front,up) end
end
