-- B3 headless rendering contract: count operations, not hardware performance.
local G={}
local current,canvas,scissor,origin,mode,alpha
local stack={}
local counts={alloc=0,textAlloc=0,setf=0,shapes=0,printf=0,draw=0,bakes=0}
local strings,drawn={}
local failCanvas,failBake,failText=false,false,false
local function font(size)
    local f={}
    function f:getHeight() return math.ceil(size*1.36) end
    function f:getWidth(s) return #s*size*.4 end
    function f:getWrap(s,w) return w,{s} end
    return f
end
current=font(12)
mode,alpha="alpha","alphamultiply"
scissor="world-scissor"; origin="world-transform"
function G.getFont() return current end
function G.setFont(f) current=f end
function G.newFont(_,n) return font(n) end
function G.push()
    stack[#stack+1]={font=current,canvas=canvas,scissor=scissor,origin=origin,mode=mode,alpha=alpha}
end
function G.pop()
    local s=table.remove(stack); assert(s)
    current,canvas,scissor,origin,mode,alpha=s.font,s.canvas,s.scissor,s.origin,s.mode,s.alpha
end
function G.getCanvas() return canvas end
function G.setCanvas(c) canvas=c end
function G.setScissor(...) scissor=select("#",...)>0 and "world-scissor" or nil end
function G.origin() origin="logical" end
function G.getBlendMode() return mode,alpha end
function G.setBlendMode(m,a) mode,alpha=m,a end
function G.newCanvas(w,h)
    counts.alloc=counts.alloc+1
    assert(w==800 and h==120)
    if failCanvas then error("allocation failed") end
    return {kind="canvas",setFilter=function() end,labels={}}
end
function G.clear(...)
    assert(canvas and scissor==nil and origin=="logical" and alpha=="alphamultiply")
    counts.bakes=counts.bakes+1
    canvas.labels={}
    if failBake then error("paint failed") end
end
function G.newText(f)
    if failText then error("no Text support") end
    counts.textAlloc=counts.textAlloc+1
    local obj={kind="text",font=f}
    function obj:setFont(newFont) self.font=newFont end
    function obj:setf(s,w,a) self.value,self.w,self.align=s,w,a; counts.setf=counts.setf+1 end
    return obj
end
function G.draw(obj,x,y)
    counts.draw=counts.draw+1
    if obj.kind=="canvas" then
        assert(canvas==nil and alpha=="premultiplied" and origin=="world-transform")
        assert(x==0 and y==0)
        drawn.canvas=obj
    else
        assert(obj.kind=="text" and alpha=="alphamultiply" and x>=0 and y>=0)
        drawn[obj.value]=true
    end
end
function G.printf(s,x,y,w,a)
    counts.printf=counts.printf+1
    if canvas then canvas.labels[s]=true else strings[s]=true end
end
function G.setColor() end
local widths={}
function G.rectangle(kind,x,y,w,h)
    counts.shapes=counts.shapes+1
    if not canvas and kind=="fill" then widths[#widths+1]={x=x,y=y,w=w} end
end
for _,n in ipairs({"polygon","line","circle","arc"}) do
    G[n]=function() counts.shapes=counts.shapes+1 end
end
for _,n in ipairs({"translate","scale","rotate","setLineWidth","print"}) do G[n]=function() end end
love={graphics=G}
local S=require("astral_ui")
local UI=require("ui")
local H=require("hud_cache")
local Perf=require("performance_log")
S:load()
local p={hp=80,maxHp=100,level=2,xp=12,xpToNext=50,damage=25,
    weaponRanks={meteor_edge=1,orbit_needler=2,nebula_bloom=3,singularity_fang=1},
    dashCooldownTimer=.5,dashCooldown=1,whirlwindTimer=2,whirlwindCooldown=4}
local g={state="playing",wave=5,score=200,shards=18,waveTimer=0}
local ctx={player=p,game=g,utils=require("utils"),config=require("config"),enemies={list={{}}},benchmark={open=false}}
UI:bind(ctx)
-- Immediate baseline with the same layout.
H.canvasFailed,H.textFailed=true,true
drawn={}; UI:draw()
local immediate=counts.shapes
assert(immediate>40 and strings["80/100"] and strings["Meteor Edge"])
assert(UI.hudCanvas==false and UI.hudText==false)
-- Cached first frame, then steady frame. No per-frame canvas/font/text setup.
H.canvasFailed,H.textFailed=false,false
counts.shapes=0; counts.printf=0
drawn={}; UI:draw()
assert(UI.hudCanvas and UI.hudText and counts.alloc==1 and counts.bakes==1)
assert(drawn.canvas.labels["Meteor Edge"] and drawn.canvas.labels["Orbit Needler"] and drawn["80/100"])
local ntext,nset=counts.textAlloc,counts.setf
counts.shapes,counts.printf,counts.draw=0,0,0
drawn={}; widths={}
UI:draw()
assert(counts.alloc==1 and counts.bakes==1 and counts.textAlloc==ntext and counts.setf==nset)
assert(counts.printf==0 and counts.shapes==12 and counts.draw==9 and counts.shapes<immediate/2)
assert(drawn["80/100"] and drawn["Очки 200"] and drawn["УЛАМКИ  18"])
assert(#stack==0 and scissor=="world-scissor" and origin=="world-transform" and canvas==nil and alpha=="alphamultiply")
-- Live HP/score/cooldowns update without any static rebuild.
p.hp=20; g.score=201; p.dashCooldownTimer=.75
drawn={}; widths={}
UI:draw()
assert(drawn["20/100"] and drawn["Очки 201"] and not drawn["80/100"])
assert(counts.setf==nset+2 and counts.bakes==1 and counts.textAlloc==ntext)
local found=false
for _,r in ipairs(widths) do if r.x==521 and r.y==62 and math.abs(r.w-29)<.001 then found=true end end
assert(found,"dash bar updates at frame rate")
-- A rank change repaints the same canvas, not a new allocation.
p.weaponRanks.meteor_edge=3
drawn={}; UI:draw()
assert(counts.bakes==2 and counts.alloc==1 and drawn.canvas.labels["3"])
p.weaponRanks={meteor_edge=1}
drawn={}; UI:draw()
assert(counts.bakes==3 and not drawn.canvas.labels["Orbit Needler"])
ctx.enemies.list={}; g.waveTimer=.3
drawn={}; UI:draw()
assert(drawn["Наступна хвиля через 1.7 с"])
-- HUD cache mode explicitly appears in the B2/B3 report even without getStats.
local perf=Perf.new(); Perf.drawStats(perf,G,UI)
assert(table.concat(Perf.lines(perf),"\n"):find("hudCacheSamples(canvas/text/total)=1/1/1",1,true))
-- Modals and benchmark bypass the HUD cache and clear sampled modes.
g.state="gameover"; UI:draw()
assert(UI.hudCanvas==nil and UI.hudText==nil and counts.bakes==3)
-- Canvas allocation failure retains all labels and restores live values.
g.state="playing"; H.canvas=nil; H.canvasFailed=false; failCanvas=true
strings={}; drawn={}
UI:draw()
assert(not UI.hudCanvas and UI.hudText and strings["Meteor Edge"] and drawn["20/100"])
-- Paint failure restores the viewport state before immediate fallback.
failCanvas=false; failBake=true; H.canvasFailed=false; H.canvas=nil
UI:draw()
assert(not UI.hudCanvas and canvas==nil and scissor=="world-scissor" and origin=="world-transform" and #stack==0)
-- Text allocation failure uses original font/layout/printf, not blank labels.
H.textFailed=false; H.slots={}; failText=true; strings={}; UI:draw()
assert(not UI.hudText and strings["20/100"] and strings["Очки 201"])
assert(#stack==0)
print("HUD cache: static rebuild/key, live text/bars, fewer steady draws, scissor and fallbacks passed")
