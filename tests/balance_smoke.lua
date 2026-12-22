-- B1 regression: actual game modules, no renderer/audio, local report only.
local saved,clipboard={},nil
love={keyboard={isDown=function() return false end},mouse={getPosition=function() return 0,0 end},
    filesystem={read=function(path) return saved[path] end,write=function(path,s) saved[path]=s; return true end},
    system={setClipboardText=function(s) clipboard=s end}}
local Balance=require("balance_log")
local Game=require("game")
local Player=require("player")
local Enemies=require("enemies")
local Projectiles=require("projectiles")
local Loot=require("loot")
local ctx={config=require("config"),utils=require("utils"),upgrades=require("upgrades"),masteries=require("masteries"),
    player=Player,game=Game,enemies=Enemies,projectiles=Projectiles,loot=Loot,
    benchmark={open=false,isCollectingProfile=function() return false end},
    balanceEnabled=true,balanceMeta=function() return "test graphics=standard" end}
for _,module in ipairs({Game,Player,Enemies,Projectiles,Loot}) do module:bind(ctx) end
Game:reset(true); assert(not Balance.running)
math.randomseed(12345); Game:reset()
assert(Balance.running and Balance.current.wave==1 and Balance.current.spawn.grunt==6)
local original=Balance.current
ctx.benchmark.open=true
Balance:use(ctx,"meteor_edge"); Balance:tick(ctx,1,true)
assert(original.weapons.meteor_edge.uses==0 and original.frames==0)
ctx.benchmark.open=false
Enemies:clear()
Enemies:spawn("grunt",Player.x+35,Player.y,1)
local enemy=Enemies.list[1]
enemy.hp=10 -- fixture: overkill must be capped at remaining HP.
Player.lifesteal=2
assert(Player:takeDamage(15,"contact:grunt"))
Player:attack(Player.x+35,Player.y)
assert(original.weapons.meteor_edge.uses==1 and original.weapons.meteor_edge.hits==1 and
    original.weapons.meteor_edge.damage==10 and original.weapons.meteor_edge.kills==1)
Game:update(.016)
assert(original.kills.grunt==1 and original.killShards==1 and original.healing.kill==2)
assert(original.damageTaken==15 and original.incoming["contact:grunt"]==15)
assert(original.clear and original.clear.hp==87 and original.frames==1)
Game.waveTimer=2
Game:update(.016)
assert(Game.state=="reward" and original.bonus==6)
assert(Game:selectReward(0) and Game.state=="shop")
assert(Game:buyShop(4) and Player.hp==100)
assert(original.healing.shop==13 and original.spent==6 and original.buys==1)
assert(Game:leaveShop() and Game.wave==2 and Balance.current.wave==2)
assert(#Balance.rows==1 and Balance.rows[1].status=="complete")
assert(saved["balance-last.txt"]:find("meteor_edge:1/1/10/1",1,true))
assert(saved["balance-last.txt"]:find("shards 0->1",1,true))
-- Lethal cause and exact capped incoming damage.
Player.invulnTimer=0
Balance:tick(ctx,.020,true)
assert(Player:takeDamage(999,"projectile:shooter"))
Game:update(.016)
assert(not Balance.running and Balance.outcome=="death" and Balance.cause=="projectile:shooter")
assert(Balance.rows[2].damageTaken==100)
assert(Balance:copy(Player,Game) and clipboard:find("cause=projectile:shooter",1,true))
assert(clipboard==saved["balance-last.txt"])
local Menu=require("menu")
assert(Menu:action("menu",400,515)=="copy_balance")
-- Prove that report collection doesn't change random sequence or enemy spawn stats.
local function spawnSignature(enabled)
    ctx.balanceEnabled=enabled
    math.randomseed(98765)
    Game:reset()
    local a={}
    for _,e in ipairs(Enemies.list) do a[#a+1]=table.concat({e.type,e.x,e.y,e.speed,e.hp},",") end
    a[#a+1]=tostring(math.random())
    return table.concat(a,";")
end
assert(spawnSignature(false)==spawnSignature(true))
-- Multi-target attribution through the real projectile and gravity paths.
Enemies:clear()
Enemies:spawn("grunt",Player.x+30,Player.y,1)
Enemies:spawn("grunt",Player.x+40,Player.y,1)
Projectiles:spawn(Player.x+30,Player.y,0,220,17,"player",65,"nebula_bloom")
Projectiles:update(0)
local w=Balance.current.weapons
assert(w.nebula_bloom.uses==1 and w.nebula_bloom.hits==2 and w.nebula_bloom.damage==34)
Player.weaponRanks.singularity_fang=1
require("arsenal").update(Player,ctx,.1)
assert(w.singularity_fang.uses==1 and w.singularity_fang.hits==2 and w.singularity_fang.damage==38)
Projectiles:spawn(Player.x+30,Player.y,0,240,12,"enemy")
Projectiles:tryDeflect(Player.x,Player.y,90,0,.85,2)
Projectiles:update(0)
assert(w.reflection.uses==1 and w.reflection.hits==2 and w.reflection.damage==8 and w.reflection.kills==2)
local last=saved["balance-last.txt"]
ctx.benchmark.open=true; Game:reset()
assert(not Balance.running and saved["balance-last.txt"]==last)
-- Startup can read the last saved report without creating or replacing it.
Balance.lastText=nil; Balance:load()
assert(Balance.lastText==last)
-- Missing clipboard, local persistence fallback.
love.system.setClipboardText=function() error("not supported") end
assert(not Balance:copy(Player,Game) and Balance.copyState=="saved")
print("Balance telemetry actual combat, economy, death, RNG, benchmark and copy tests passed")
