local Reward=require("reward_pool")
local Arsenal=require("arsenal")
local Game=require("game")
local p={weaponRanks={meteor_edge=1},relicRanks={},weaponTimers={},damage=25,hp=50,maxHp=100,
    x=0,y=0,eclipseTimer=0,eclipseCooldown=0,eyeTimer=0,gravityFX=0}
local g={shards=0}
local offers=Reward.roll(p)
assert(#offers==3 and offers[1].kind=="weapon" and offers[2].kind=="relic" and offers[3].kind=="support")
assert(Reward.apply(offers[1],p,g))
local id=offers[1].item.id
assert(p.weaponRanks[id]==(id=="meteor_edge" and 2 or 1))
local spawned=0
local enemy={x=60,y=0,hp=100,radius=10,knockbackResist=1}
p.weaponRanks={meteor_edge=1,orbit_needler=1,nebula_bloom=1,singularity_fang=1}
p.relicRanks={false_eye=1,pocket_eclipse=1}
-- Lua 5.1 provides math.atan2; LuaJIT uses the same API.
local ctx={player=p,enemies={list={enemy},spawnWave=function(self,w) self.spawned=w end},
    projectiles={spawn=function() spawned=spawned+1 end,clear=function() end}}
Arsenal.update(p,ctx,0.1)
assert(spawned==3 and enemy.hp<100 and p.eclipseTimer>0)
Arsenal.update(p,ctx,0.1)
assert(spawned==3)
Game:bind(ctx)
Game.state="playing"; Game.wave=1; Game.shards=10
Game:openReward()
assert(Game.state=="reward" and Game.shards==16)
assert(Game:rerollReward() and Game.shards==6)
assert(not Game:rerollReward())
assert(Game:selectReward(0))
assert(Game.state=="shop" and Game.wave==1)
assert(Game:leaveShop())
assert(Game.state=="playing" and Game.wave==2 and ctx.enemies.spawned==2)
assert(not Game:selectReward(1))
for _,w in ipairs(require("weapons")) do p.weaponRanks[w.id]=w.maxRank end
for _,r in ipairs(require("relics")) do p.relicRanks[r.id]=r.maxRank end
offers=Reward.roll(p)
assert(#offers==1 and offers[1].kind=="support")
print("Cosmic arsenal and wave reward tests passed")
