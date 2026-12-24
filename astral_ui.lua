-- Astral UI primitives. All coordinates are logical 800x600 pixels.
-- No new images, shaders or per-frame font allocations.
local S={}
S.c={
    bg={0.026,0.033,0.067}, panel={0.062,0.075,0.126},
    inset={0.035,0.044,0.083}, edge={0.21,0.30,0.41},
    cyan={0.40,0.88,0.96}, violet={0.71,0.51,0.98},
    gold={0.98,0.83,0.51}, coral={1,0.43,0.48},
    green={0.43,0.93,0.68}, text={0.93,0.94,0.98}, muted={0.64,0.71,0.81},
    dim={0.45,0.49,0.61}
}
local C=S.c
local sizes={48,34,26,20,17,15,13,12,11,10}
local fonts={}
function S:load()
    if fonts[12] then return end
    local g=love.graphics
    local fallback=g.getFont()
    for _,n in ipairs(sizes) do
        local ok,f=pcall(g.newFont,"fonts/NotoSans-Regular.ttf",n)
        fonts[n]=(ok and f) or fallback
    end
end
local function color(c,a)
    love.graphics.setColor(c[1],c[2],c[3],a or 1)
end
S.color=color
function S.layoutText(str,w,h,size)
    local g=love.graphics
    str=tostring(str)
    local best=g.getFont()
    local lines=1
    -- Bounded text boxes, shrink only as needed for the longest localized labels.
    for _,n in ipairs(sizes) do
        if n<=size and fonts[n] then
            best=fonts[n]
            if best:getWidth(str)<=w then lines=1
            else local _,wrapped=best:getWrap(str,w); lines=math.max(1,#wrapped) end
            if lines*best:getHeight()<=h then break end
        end
    end
    return best,lines*best:getHeight()
end
function S.text(str,x,y,w,h,size,c,align)
    local g=love.graphics
    str=tostring(str)
    local old=g.getFont()
    local best,height=S.layoutText(str,w,h,size)
    g.setFont(best)
    color(c or C.text)
    g.printf(str,x,y+math.max(0,(h-height)*0.5),w,align or "center")
    g.setFont(old)
    return height
end
function S.chamfer(x,y,w,h,k)
    return {x+k,y,x+w-k,y,x+w,y+k,x+w,y+h-k,x+w-k,y+h,x+k,y+h,x,y+h-k,x,y+k}
end
function S.panel(x,y,w,h,accent,disabled)
    local g=love.graphics
    local k=math.min(10,w/5,h/5)
    color(disabled and C.inset or C.panel,0.96)
    g.polygon("fill",S.chamfer(x,y,w,h,k))
    color(disabled and C.edge or (accent or C.edge),disabled and 0.42 or 0.76)
    g.polygon("line",S.chamfer(x,y,w,h,k))
    color(accent or C.edge,disabled and 0.20 or 0.85)
    g.line(x+k+4,y+1,x+w-k-4,y+1)
    g.line(x+k+4,y+h-1,x+k+17,y+h-1)
    g.line(x+w-k-17,y+h-1,x+w-k-4,y+h-1)
end
function S.button(label,x,y,w,h,accent,enabled,primary)
    local g=love.graphics
    accent=accent or C.cyan
    S.panel(x,y,w,h,accent,not enabled)
    if primary and enabled then
        color(accent,0.13)
        g.polygon("fill",S.chamfer(x+3,y+3,w-6,h-6,7))
    end
    color(accent,enabled and 0.95 or 0.25)
    g.line(x+6,y+h*0.35,x+6,y+h*0.65)
    S.text(label,x+12,y+3,w-24,h-6,15,enabled and C.text or C.muted)
end
function S.bar(x,y,w,h,ratio,accent)
    local g=love.graphics
    ratio=math.max(0,math.min(1,ratio))
    color(C.inset); g.rectangle("fill",x,y,w,h,2,2)
    if ratio>0 then
        color(accent); g.rectangle("fill",x,y,w*ratio,h,2,2)
    end
    color(C.edge,0.9); g.rectangle("line",x,y,w,h,2,2)
end
local pi=math.pi
local function circle(c,x,y,r,fill,a)
    color(c,a); love.graphics.circle(fill and "fill" or "line",x,y,r,36)
end
local function poly(c,pts,fill,a)
    color(c,a); love.graphics.polygon(fill and "fill" or "line",pts)
end
local function line(c,pts,a)
    color(c,a); love.graphics.line(pts)
end
local function diamond(c,x,y,rx,ry,fill)
    poly(c,{x-rx,y,x,y-ry,x+rx,y,x,y+ry},fill)
end
local function ray(c,a,r1,r2)
    line(c,{r1*math.cos(a),r1*math.sin(a),r2*math.cos(a),r2*math.sin(a)})
end
local function sector(c,start,finish,r)
    color(c); love.graphics.arc("line","open",0,0,r,start,finish,24)
end
local aliases={
    repair="star_resin",shop_repair="star_resin",sharp_blade="meteor_edge",
    battle_trance="ion_vein",wide_swing="meteor_edge",shadow_step="phase",
    vampirism="static_blood",titan_heart="star_resin",whirlwind_master="halo",
    kinetic_deflect="reflect",mastery_sharp_steel="meteor_edge",
    mastery_second_wind="star_resin",mastery_light_step="phase"
}
-- Original symbols for every module/support item. Radius is a presentation size only.
function S.icon(id,x,y,r,accent)
    local g=love.graphics
    id=aliases[id] or id; accent=accent or C.cyan
    g.push("all"); g.translate(x,y); g.scale(r/24,r/24); g.setLineWidth(1.6)
    circle(C.inset,0,0,23,true)
    circle(accent,0,0,22,false,0.42)
    for i=0,3 do ray(accent,i*pi/2,20,23) end
    if id=="meteor_edge" then
        sector(accent,-1.2,1.3,16); sector(C.text,-0.95,0.95,11)
        line(accent,{-13,0,-2,-6,9,0,-2,6,-13,0})
        diamond(C.gold,1,0,4,4,true)
    elseif id=="orbit_needler" then
        for i=0,2 do
            local a=i*2*pi/3
            g.push(); g.rotate(a); diamond(accent,8,0,9,3,true); g.pop()
        end
        circle(C.text,0,0,3,true)
    elseif id=="nebula_bloom" or id=="halo" then
        for i=0,5 do
            local a=i*pi/3
            circle(accent,8*math.cos(a),8*math.sin(a),7,id=="nebula_bloom",0.72)
        end
        circle(C.inset,0,0,6,true); circle(C.text,0,0,3.5,true)
    elseif id=="singularity_fang" or id=="pocket_eclipse" then
        sector(accent,0.4,2*pi-0.4,15)
        sector(C.gold,-1.1,1.1,11)
        circle(C.inset,0,0,9,true)
        circle(accent,-3,0,9,false,0.9); circle(C.text,0,0,3,false)
    elseif id=="star_resin" then
        diamond(accent,0,0,10,16,true)
        diamond(C.inset,0,0,6,11,true)
        line(C.text,{-5,0,5,0}); line(C.text,{0,-5,0,5})
    elseif id=="ion_vein" or id=="phase" then
        poly(accent,{-4,-16,-12,3,-2,3,-6,16,14,-5,4,-5,7,-16},false)
        diamond(C.text,0,0,3,3,true)
    elseif id=="static_blood" then
        poly(accent,{0,-15,9,-4,11,4,5,11,-5,11,-11,4,-9,-4},true)
        line(C.text,{-8,2,-3,2,0,-5,3,6,7,1})
    elseif id=="astral_hooks" then
        sector(accent,-0.4,2.7,14); sector(C.text,2.75,5.8,8)
        diamond(accent,0,0,3,3,true)
    elseif id=="false_eye" then
        poly(accent,{-16,0,-7,-8,7,-8,16,0,7,8,-7,8},false)
        circle(C.gold,0,0,6,true); circle(C.inset,0,0,3,true)
    elseif id=="fractured_core" then
        poly(accent,{-12,-8,-1,-16,-2,-3,-9,6,-14,3},false)
        poly(C.gold,{3,-12,12,-7,14,6,1,16,0,3,7,-3},false)
        line(C.text,{-2,-15,1,-3,-5,3,1,15})
    elseif id=="shards" or id=="reflect" then
        diamond(accent,0,0,12,15,false); diamond(C.text,0,0,5,9,true)
        diamond(accent,-12,9,4,6,true); diamond(accent,13,-7,3,5,true)
    else
        diamond(accent,0,0,13,13,false); circle(C.text,0,0,4,true)
    end
    g.pop()
end
function S.seal(x,y,r,accent)
    local g=love.graphics
    g.push("all"); g.translate(x,y); g.setLineWidth(1.4)
    circle(accent,0,0,r,false,0.47)
    circle(accent,0,0,r*0.85,false,0.3)
    for i=0,7 do
        local a=i*pi/4
        ray(accent,a,r*0.87,r*1.05)
        circle(accent,r*0.48*math.cos(a),r*0.48*math.sin(a),r*0.39,false,0.35)
    end
    diamond(C.gold,0,0,r*0.24,r*0.31,false)
    circle(C.gold,0,0,r*0.11,true)
    g.pop()
end
function S.overlay()
    local g=love.graphics
    color(C.bg,0.94); g.rectangle("fill",0,0,800,600)
    color(C.edge,0.72); g.polygon("line",S.chamfer(9,9,782,582,18))
    S.seal(400,300,268,C.violet)
    color(C.bg,0.60); g.rectangle("fill",18,60,764,480)
end
function S.header(title,subtitle,accent,y)
    y=y or 88
    S.text(title,28,y,744,38,26,accent or C.cyan)
    if subtitle and #subtitle>0 then S.text(subtitle,28,y+40,744,27,15,C.muted) end
    color(accent or C.cyan,0.56)
    love.graphics.line(255,y+72,545,y+72)
end
return S
