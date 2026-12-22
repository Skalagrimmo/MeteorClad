-- Mock graphics test: batching, event caps, visual-only deterministic RNG and fallback.
local G={}
local allocations,draws,stack=0,0,0
local mode,alpha="alpha","alphamultiply"
local active=nil
local lw=1
local fail=false
G.newCanvas=function(w,h)
    allocations=allocations+1
    if fail then error("mock no canvas") end
    return {w=w,h=h,setFilter=function() end}
end
G.newQuad=function(x,y,w,h,aw,ah)
    assert(x>=0 and y>=0 and x+w<=aw and y+h<=ah)
    return {x=x,y=y,w=w,h=h}
end
G.newSpriteBatch=function(_,capacity,usage)
    assert(capacity>=1 and usage=="stream")
    local b={count=0}
    function b:clear() self.count=0 end
    function b:setColor(...) end
    function b:add(q,...) assert(q and q.w); self.count=self.count+1 end
    function b:getCount() return self.count end
    return b
end
local saved={}
G.push=function()
    stack=stack+1; saved[stack]={lw=lw,mode=mode,alpha=alpha}
end
G.pop=function()
    assert(stack>0); local s=saved[stack]
    lw,mode,alpha=s.lw,s.mode,s.alpha
    saved[stack]=nil; stack=stack-1
end
G.origin=function() end
G.getCanvas=function() return active end
G.setCanvas=function(c) active=c end
G.setBlendMode=function(m,a) mode,alpha=m,a end
G.getBlendMode=function() return mode,alpha end
G.getLineWidth=function() return lw end
G.setLineWidth=function(w) lw=w end
for _,name in ipairs({"setColor","clear","circle","polygon","line","arc"}) do G[name]=function() end end
G.draw=function() draws=draws+1; assert(mode=="alpha" and alpha=="premultiplied") end
love={graphics=G}
local V=require("visual")
local F=require("combat_fx")
local ctx={benchmark={open=false}}
F:load()
assert(F:active(ctx) and F.atlas and allocations==1 and stack==0 and active==nil)
local n=0; for _ in pairs(F.quads) do n=n+1 end; assert(n==7)
assert(F:drawProjectiles(ctx,{
    {owner="enemy",x=1,y=2,radius=6,vx=1,vy=0},
    {owner="player",reflected=true,x=3,y=4,radius=8,vx=0,vy=1},
    {owner="player",style="nebula_bloom",x=4,y=5,radius=6,vx=1,vy=0}
}))
assert(F.batches.projectiles:getCount()==3 and draws==1 and alpha=="alphamultiply")
assert(F:drawLoot(ctx,{{x=1,y=1,radius=5}}) and draws==2)
local function live(list) local n=0; for _,p in ipairs(list) do if p.life>0 then n=n+1 end end; return n end
math.randomseed(12345); local expected=math.random()
math.randomseed(12345)
for i=1,500 do F:emit(ctx,"bloom",0,0,65) end
assert(math.random()==expected,"must not affect gameplay random stream")
assert(#F.particles==128 and #F.rings==12 and live(F.particles)==128 and live(F.rings)==12)
F:drawWorld()
assert(F.batches.particles:getCount()==128 and alpha=="alphamultiply")
F:update(1)
assert(live(F.particles)==0 and live(F.rings)==0)
V.detail=false; F:clear()
for i=1,100 do F:emit(ctx,"death",0,0,20) end
assert(live(F.particles)==32 and live(F.rings)==4)
F:drawWorld(); assert(F.batches.particles:getCount()==32)
F:clear(); ctx.benchmark.open=true
F:emit(ctx,"reflect",1,2,22)
assert(live(F.particles)==0 and live(F.rings)==0 and not F:drawProjectiles(ctx,{}))
ctx.benchmark.open=false
V.detail=true
local player={x=50,y=60,radius=18,weaponRanks={orbit_needler=3,nebula_bloom=1,singularity_fang=2},
    eclipseTimer=1,gravityFX=0.2,gravityX=20,gravityY=10,isWhirlwinding=true,whirlwindRange=125,
    whirlwindAnimTimer=0.1,whirlwindDuration=0.22,isDashing=true,dashDirX=1,dashDirY=0,
    dashDuration=0.16,dashTimer=0.13,dashSpeed=680,isAttacking=true,attackRange=75,
    attackAngle=0,attackArc=0.85,attackAnimTimer=0.08,attackDuration=0.15}
F:drawPlayerBack(player); F:drawModules(player); F:drawAttack(player)
assert(lw==1 and stack==0)
-- Regression: cosmetic reflection must not change its damage, radius or splash.
local P=require("projectiles")
ctx.utils=require("utils")
ctx.config=require("config")
ctx.player={x=0,y=0,radius=18,damage=25}
local enemy={x=20,y=0,radius=16,hp=100}
ctx.enemies={list={enemy},damageArea=function(self,x,y,r,d)
    self.lastRadius,self.lastDamage=r,d
end}
P:bind(ctx); P:clear()
P:spawn(10,0,0,240,12,"enemy")
P:tryDeflect(0,0,90,0,0.85,2)
local shot=P.list[1]
assert(shot.owner=="player" and shot.reflected and shot.damage==36 and shot.radius==8)
assert(math.abs(shot.speed-396)<0.001)
P:update(0.01)
assert(#P.list==0 and ctx.enemies.lastRadius==45 and ctx.enemies.lastDamage==36)
P:spawn(20,0,0,220,17,"player",65,"nebula_bloom")
P:update(0)
assert(#P.list==0 and ctx.enemies.lastRadius==65 and ctx.enemies.lastDamage==17)
fail=true; F:load(); assert(not F.atlas and not F:drawProjectiles(ctx,{}) and not F:drawLoot(ctx,{}))
F:emit(ctx,"hurt",10,10,20); F:drawWorld() -- still a cheap ring fallback
F:clear(); assert(live(F.rings)==0)
print("Combat FX atlas, batching, bounded pools, benchmark and RNG tests passed")
