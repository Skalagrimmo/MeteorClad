-- Headless real love.update/love.draw hooks; timing and graphics counters are mocks.
local now,writes,statReads=0,0,0
local saved,clipboard
local noop=function() end
love={timer={getTime=function() now=now+.001; return now end},
    keyboard={isDown=function() return false end},mouse={getPosition=function() return 0,0 end},
    filesystem={write=function(_,s) writes=writes+1; saved=s; return true end},
    system={getOS=function() return "Linux" end,setClipboardText=function(s) clipboard=s end},
    graphics={getStats=function()
        statReads=statReads+1
        return {drawcalls=42,drawcallsbatched=12,canvasswitches=1,texturememory=2097152}
    end}}
require("main")
local Game=require("game")
local Balance=require("balance_log")
local Perf=require("performance_log")
-- Keep the actual update/game paths; draw functions need no GL context here.
for _,id in ipairs({"loot","player","enemies","projectiles","ui","benchmark","vector_lab"}) do
    require(id).draw=noop
end
local View=require("viewport"); View.beginDraw=noop; View.endDraw=noop
require("visual").background=noop
require("combat_fx").drawWorld=noop
Game:reset()
local row=Balance.current
local dts={.016,.034,.051,.101,.016,.016,.016,.016,.016}
for i,dt in ipairs(dts) do
    love.update(dt); love.draw()
end
assert(row.frames==9 and row.perf.slow33==3 and row.perf.slow50==2 and row.perf.slow100==1)
assert(row.perf.maxDt==.101 and row.perf.timing.update.n==2 and row.perf.timing.draw.n==2)
assert(row.perf.timing.enemies.n==2 and row.perf.timing.game.n==2 and row.perf.timing.audio.n==2)
assert(row.perf.drawcalls.sum==84 and row.perf.texture.last==2 and row.perf.batched.max==12)
assert(row.perf.heap.n==2 and row.perf.objects.enemies==6 and statReads==2)
love.draw(); assert(statReads==2) -- no second sample without an update
assert(writes==0,"no per-frame report writes")
-- Pause and modals do not sample. Resume takes no outstanding draw sample.
love.keypressed("escape")
love.update(.5)
assert(row.frames==9 and row.perf.timing.update.n==2)
love.keypressed("escape")
Game.state="levelup"; love.update(.5); love.draw()
assert(row.frames==9 and statReads==2)
Game.state="playing"
local Benchmark=require("benchmark")
Benchmark.open=true
local original=Benchmark.update; Benchmark.update=noop
love.update(.5); love.draw()
Benchmark.open=false; Benchmark.update=original
assert(row.frames==9 and statReads==2)
-- Missing/unavailable graphics stats are safe and distinctly unknown.
local fresh=Perf.new()
Perf.drawStats(fresh,{})
Perf.drawStats(fresh,{getStats=function() error("not available") end})
assert(fresh.drawcalls.n==0 and Perf.lines(fresh)[4]:find("textures=-",1,true))
-- CPUs report elapsed milliseconds; no unbounded per-frame storage.
Perf.record(fresh,"game",.006)
Perf.record(fresh,"game",.010)
assert(Perf.lines(fresh)[2]:find("game=8.00/10.00",1,true))
-- Checkpoint persists counters, then a new wave gets independent counters.
local Player=require("player")
Game.state="shop"
assert(Game:leaveShop())
assert(Balance.current~=row and Balance.current.perf.timing.update.n==0)
assert(writes==1 and saved:find("perf samples(update/draw/stats)=2/2/2",1,true))
assert(saved:find("frames>33.3/50/100ms=3/2/1",1,true))
assert(saved:find("drawCalls avg/peak=42.00/42.00",1,true))
assert(Balance:copy(Player,Game) and clipboard:find("BALANCE B2 schema=2",1,true))
assert(clipboard:find("draw timings",1,true) or clipboard:find("Draw timings",1,true))
-- A terminal sampled update cannot add a sample to already-sealed wave.
local r2=Balance.current
local originalUpdate=Player.update
Player.update=function(self) self:takeDamage(999,"test") end
love.update(.016); love.draw()
Player.update=originalUpdate
assert(not Balance.running and r2.frames==1 and r2.perf.timing.update.n==0)
assert(saved:find("W2 death",1,true) and saved:find("perf samples(update/draw/stats)=0/0/0",1,true))
print("B2 normal-run timing, stats, stalls, pause/modal/benchmark isolation and checkpoints passed")
