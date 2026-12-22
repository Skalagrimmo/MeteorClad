-- MeteorClad / Cathedral Flesh Nexus. Original procedural art, rasterized once.
-- Coordinates in a 96x96 cell, origin at (48,48), forward is +X.
local A={cell=96, width=512, height=128}
local G, pi = nil, math.pi
local dark={0.045,0.052,0.080}
local ink={0.085,0.085,0.13}
local shell={0.25,0.23,0.32}
local bone={0.59,0.55,0.66}
local silver={0.83,0.79,0.84}
local teal={0.32,0.89,0.95}
local gold={0.99,0.87,0.58}
local red={1.0,0.39,0.39}
local amber={1.0,0.67,0.25}
local violet={0.77,0.47,1.0}
local function col(c,a) G.setColor(c[1],c[2],c[3],a or 1) end
local function poly(c,pts,a)
    col(c,a)
    -- LÖVE fill expects convex polygons; triangulate the articulated concave plates.
    local ok,tris=pcall(love.math.triangulate,pts)
    if ok and #tris>0 then
        for _,tri in ipairs(tris) do G.polygon("fill",tri) end
    else
        G.polygon("fill",pts)
    end
end
local function stroke(c,w,pts,a) col(c,a); G.setLineWidth(w); G.line(pts) end
local function oval(c,x,y,rx,ry,a) col(c,a); G.ellipse("fill",x,y,rx,ry,24) end
local function ring(c,x,y,rx,ry,w,a)
    col(c,a); G.setLineWidth(w); G.ellipse("line",x,y,rx,ry,32)
end
local function spot(c,x,y,r)
    oval(c,x,y,r*1.7,r*1.7,0.13)
    oval(c,x,y,r*1.25,r*1.25,0.3)
    oval(c,x,y,r,r)
    oval({1,0.96,0.91},x-r*0.22,y-r*0.22,r*0.38,r*0.38)
end
local function mirrored(pts,s)
    local out={}
    for i=1,#pts,2 do out[i]=pts[i]; out[i+1]=pts[i+1]*s end
    return out
end
local function plate(pts,highlight,tone)
    poly(ink,pts)
    -- Subtle nested facets; centroid shrink is independent of draw scale.
    local x,y,n=0,0,#pts/2
    for i=1,#pts,2 do x=x+pts[i]; y=y+pts[i+1] end
    x,y=x/n,y/n
    local inset={}
    for i=1,#pts,2 do
        inset[i]=x+(pts[i]-x)*0.84
        inset[i+1]=y+(pts[i+1]-y)*0.84
    end
    poly(tone or shell,inset)
    stroke(bone,1.7,highlight)
    local middle={}
    for i=1,#highlight,2 do
        middle[i]=x+(highlight[i]-x)*0.89
        middle[i+1]=y+(highlight[i+1]-y)*0.89
    end
    stroke(silver,0.85,middle,0.76)
end
local function tube(pts,accent,w)
    stroke(dark,w+5,pts); stroke(shell,w+2,pts)
    stroke(bone,w,pts); stroke(accent,1.5,pts,0.92)
end
local function teeth(c,x,y,s,n)
    for i=0,n-1 do
        local dx=i*4.3
        stroke(ink,3.7,{x+dx,y*s,(x+dx-2),(y+4)*s})
        stroke(c,1.65,{x+dx,y*s,(x+dx-2),(y+4)*s})
    end
end
local function carrier()
    -- Halo behind the body, interrupted at the flanks.
    ring(teal,0,0,40,37,2,0.36); ring(gold,0,0,35,32,1.3,0.50)
    for i=0,7 do
        local t=i*pi/4
        local x,y=39*math.cos(t),36*math.sin(t)
        oval(gold,x,y,2.0,2.0,0.82)
    end
    for _,s in ipairs({-1,1}) do
        tube(mirrored({-27,11,-16,26,0,30,13,22},s),teal,5)
        plate(mirrored({-24,8,-29,24,-16,31,-2,20,6,11},s),
              mirrored({-27,23,-16,29,-3,19},s))
        plate(mirrored({-11,9,-4,27,12,32,27,14,19,9},s),
              mirrored({-3,25,11,29,23,15},s),{0.32,0.32,0.42})
        -- A luminous nerve runs through the shoulder blade.
        stroke(teal,2.5,mirrored({-9,15,3,22,12,22,19,13},s))
        teeth(bone,-20,11,s,4)
        oval(gold,11,s*24,3.3,2.0,0.85)
    end
    plate({-37,0,-19,-11,5,-14,22,-9,35,0,22,9,5,14,-19,11},
          {-34,0,-18,-9,4,-12,20,-7,33,0},{0.22,0.25,0.32})
    -- Spine and open chest around the stellar heart.
    for i=0,3 do
        local x=-29+5*i
        stroke(bone,2.4,{x,-5,x+2,0,x,5})
    end
    oval(dark,-1,0,14,11); ring(teal,-1,0,12,9,2.2,0.85)
    spot(gold,-1,0,7.5)
    plate({12,-10,23,-12,37,0,23,12,12,10,18,0},
          {14,-9,23,-10,34,0},{0.34,0.35,0.44})
    poly(ink,{19,-6,31,0,19,6,23,0})
    stroke(teal,3,{20,-5,29,0,20,5})
    oval(gold,33,0,2.1,2.1,0.9)
end
local function drone()
    -- Ribbed carcass mask, narrow rear and hooked appendages.
    for _,s in ipairs({-1,1}) do
        tube(mirrored({-30,9,-17,18,-2,28,15,23,25,11},s),red,5)
        plate(mirrored({-18,6,-12,26,4,31,16,24,9,8},s),
              mirrored({-11,24,4,29,14,23},s),{0.38,0.20,0.25})
        teeth(bone,-18,10,s,5)
        stroke(red,2.3,mirrored({-9,18,2,24,12,20},s))
        plate(mirrored({15,10,33,15,41,4,26,7},s),
              mirrored({17,12,32,13,39,5},s),{0.44,0.29,0.32})
    end
    plate({-38,0,-25,-10,-5,-14,19,-18,34,-12,41,0,34,12,19,18,-5,14,-25,10},
          {-35,0,-24,-8,-5,-12,19,-16,32,-10,40,0},{0.34,0.19,0.24})
    oval(ink,6,0,17,11)
    for i=0,4 do
        local x=-24+7*i
        stroke(bone,2.4,{x,-8,x+4,0,x,8})
    end
    oval(dark,22,0,11,9); ring(red,22,0,10,7.4,2.2)
    spot(red,22,0,5)
    stroke(silver,1.8,{29,-10,36,-5,39,0,36,5,29,10})
end
local function jackal()
    -- Spear-headed low quadruped: angular limbs readable at 24px.
    for _,s in ipairs({-1,1}) do
        local rear=mirrored({-14,6,-20,20,-37,30,-30,14},s)
        local fore=mirrored({9,7,17,23,36,33,26,15},s)
        plate(rear,mirrored({-20,19,-35,28,-29,16},s),{0.34,0.25,0.20})
        plate(fore,mirrored({17,21,34,31,25,16},s),{0.36,0.27,0.20})
        tube(mirrored({-19,14,-25,21,-36,29},s),amber,3)
        tube(mirrored({12,11,20,21,33,29},s),amber,3)
        oval(amber,20,s*20,3,3,0.72)
    end
    plate({-41,0,-24,-8,-6,-13,16,-14,29,-8,42,0,29,8,16,14,-6,13,-24,8},
          {-38,0,-23,-7,-6,-11,16,-12,28,-7,39,0},{0.35,0.27,0.21})
    for i=0,4 do
        local x=-29+i*8
        poly(dark,{x,-7,x+5,0,x,7,x-3,0})
        stroke(amber,2.1,{x,-5,x+4,0,x,5})
    end
    poly(ink,{17,-9,35,-5,42,0,35,5,17,9,22,0})
    stroke(amber,3.3,{22,-7,34,-4,39,0,34,4,22,7})
    spot(amber,31,0,4.8)
end
local function cathedral()
    -- Massive living cathedral, buttresses and vaulted ribs.
    for _,s in ipairs({-1,1}) do
        plate(mirrored({-35,7,-40,24,-30,38,-17,31,-13,15},s),
              mirrored({-39,23,-30,36,-18,29},s),{0.37,0.19,0.25})
        plate(mirrored({1,8,4,34,24,39,39,26,34,13,19,11},s),
              mirrored({5,32,24,37,37,26},s),{0.41,0.21,0.28})
        tube(mirrored({-31,25,-13,28,4,28,22,31,32,19},s),red,5)
        for i=0,2 do
            oval(red,-31+i*27,s*(23+(i%2)*7),3.1,4.1,0.75)
        end
    end
    plate({-38,0,-27,-16,-10,-25,16,-25,34,-18,42,0,34,18,16,25,-10,25,-27,16},
          {-36,0,-25,-14,-10,-23,16,-23,32,-16,40,0},{0.28,0.16,0.24})
    oval(ink,3,0,25,18)
    for i=0,4 do
        local x=-18+i*9
        stroke(bone,4,{x,-19,x-5,-11,x-5,11,x,19})
        stroke({0.84,0.43,0.44},1.7,{x+1,-17,x-3,-10,x-3,10,x+1,17})
    end
    oval(ink,14,0,15,13); ring(red,14,0,12,10,3)
    spot(red,14,0,7.2)
    plate({29,-12,37,-8,43,0,37,8,29,12,32,0},
          {30,-10,37,-7,42,0},{0.43,0.23,0.28})
end
local function oracle()
    -- Radial petal corona, unlike all directional melee classes.
    ring(violet,0,0,39,39,2.2,0.55)
    for i=0,5 do
        G.push()
        G.rotate(i*pi/3)
        plate({9,-9,24,-15,38,-6,42,0,38,6,24,15,9,9,15,0},
              {12,-8,24,-13,37,-5,40,0},{0.32,0.20,0.45})
        stroke(violet,2.3,{15,-4,25,-7,35,0,25,7,15,4})
        oval(gold,32,0,2.6,2.6,0.86)
        G.pop()
    end
    oval(dark,0,0,20,20)
    ring(bone,0,0,19,19,3)
    ring(violet,0,0,15,15,2)
    poly(shell,{0,-14,14,0,0,14,-14,0})
    oval(ink,0,0,13,7.8)
    spot(violet,0,0,6.6)
    ring(gold,0,0,9,5,1.3,0.86)
    -- direction-independent floating halo
    ring(violet,0,0,27,27,1,0.66)
end
A.index={player=0,grunt=1,rusher=2,tank=3,shooter=4}
function A.paintAtlas(g)
    G=g
    local shapes={carrier,drone,jackal,cathedral,oracle}
    for i,shape in ipairs(shapes) do
        G.push()
        G.translate((i-0.5)*A.cell,A.cell/2)
        shape()
        G.pop()
    end
end

-- An unlit, open, organic ritual floor. No scenery is a physical obstacle.
local function petal(cx,cy,a,length,bend)
    local pts={}
    for i=0,64 do
        local t=i/64*2*pi
        local u=length*(1-math.cos(t))/2
        local v=bend*math.sin(t)*(0.58+0.42*math.sin(t/2))
        pts[#pts+1]=cx+math.cos(a)*u-math.sin(a)*v
        pts[#pts+1]=cy+math.sin(a)*u+math.cos(a)*v
    end
    return pts
end
function A.paintFloor(g)
    G=g
    G.clear(0.026,0.031,0.061,1)
    -- Muted radial tissue gradient, then rings of ritual geometry.
    for i=34,1,-1 do
        local n=i/34
        oval({0.042+0.022*(1-n),0.037+0.013*(1-n),0.075+0.027*(1-n)},400,300,n*525,n*355)
    end
    for i=0,11 do
        local a=i*pi/6
        stroke({0.20,0.14,0.33},2,petal(400,300,a,260,47),0.57)
        stroke({0.19,0.20,0.32},1.2,petal(400,300,a+pi/12,199,33),0.48)
    end
    for _,r in ipairs({55,82,124,186,258}) do
        ring({0.25,0.22,0.36},400,300,r,r,1.4,0.43)
    end
    for i=0,47 do
        local a=i*pi/24
        local r=i%4==0 and 251 or 254
        stroke({0.30,0.27,0.43},i%4==0 and 2.0 or 1.1,
            {400+math.cos(a)*r,300+math.sin(a)*r,400+math.cos(a)*263,300+math.sin(a)*263},0.54)
    end
    -- Edge ribs, patterned channels and small crystalline pores.
    for _,s in ipairs({-1,1}) do
        for i=0,10 do
            local y=22+i*56
            local reach=30+12*math.cos(i*1.2)
            local ex=400+s*395
            local pts={ex,y-28,ex-s*reach,y-15,ex-s*(reach+12),y,ex-s*reach,y+15,ex,y+28}
            stroke({0.080,0.067,0.13},14,pts)
            stroke({0.16,0.125,0.22},5,pts)
            stroke({0.26,0.2,0.32},1.6,pts,0.72)
            oval({0.40,0.20,0.38},ex-s*(reach+12),y,2.3,5,0.45)
        end
        for i=0,14 do
            local x=12+i*55
            local y=300+s*294
            local amp=14+7*math.cos(i*0.9)
            local pts={x-25,y,x-12,y-s*amp,x,y-s*(amp+6),x+12,y-s*amp,x+25,y}
            stroke({0.095,0.07,0.15},10,pts)
            stroke({0.19,0.14,0.27},2.2,pts,0.8)
        end
    end
    for i=1,110 do
        local x=(i*173+41)%782+9
        local y=(i*i*37+11)%582+9
        local strength=i%9==0 and 0.47 or 0.18
        oval({0.41,0.46,0.66},x,y,i%9==0 and 1.6 or 0.8,i%9==0 and 1.6 or 0.8,strength)
    end
    ring({0.45,0.33,0.52},400,300,22,22,1.2,0.44)
    G.setLineWidth(1)
end
return A
