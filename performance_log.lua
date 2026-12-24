-- B2: bounded, sampled normal-run profiling; no GPU synchronization.
local P={stride=8}
local keys={"update","game","fx_update","audio","draw","background","loot","player","enemies","world_fx","projectiles","ui"}
local function stat() return {n=0,sum=0,max=0} end
function P.new()
    local r={timing={},slow33=0,slow50=0,slow100=0,maxDt=0,
        heap=stat(),texture=stat(),drawcalls=stat(),batched=stat(),
        switches=stat(),hudCanvas=0,hudText=0,hudTotal=0,objects={enemies=0,projectiles=0,loot=0,particles=0,rings=0}}
    for _,key in ipairs(keys) do r.timing[key]=stat() end
    return r
end
local function add(s,v)
    if type(v)~="number" or v~=v or v<0 or v==math.huge then return end
    if s.n==0 then s.first=v end
    s.last=v; s.n=s.n+1; s.sum=s.sum+v
    s.max=math.max(s.max,v)
end
function P.frame(r,dt)
    r.maxDt=math.max(r.maxDt,dt)
    if dt>1/30 then r.slow33=r.slow33+1 end
    if dt>.05 then r.slow50=r.slow50+1 end
    if dt>.1 then r.slow100=r.slow100+1 end
end
function P.record(r,key,seconds)
    if r and r.timing[key] then add(r.timing[key],seconds*1000) end
end
local function live(list)
    local n=0
    for _,item in ipairs(list or {}) do if item.life>0 then n=n+1 end end
    return n
end
function P.updateSample(r,ctx,fx,total,game,fxTime,audio)
    P.record(r,"update",total)
    P.record(r,"game",game)
    P.record(r,"fx_update",fxTime)
    P.record(r,"audio",audio)
    add(r.heap,collectgarbage("count")/1024)
    local o=r.objects
    o.enemies=math.max(o.enemies,#ctx.enemies.list)
    o.projectiles=math.max(o.projectiles,#ctx.projectiles.list)
    o.loot=math.max(o.loot,#ctx.loot.orbs)
    o.particles=math.max(o.particles,live(fx.particles))
    o.rings=math.max(o.rings,live(fx.rings))
end
function P.drawStats(r,g,ui)
    if ui and ui.hudCanvas~=nil then
        r.hudTotal=r.hudTotal+1
        if ui.hudCanvas then r.hudCanvas=r.hudCanvas+1 end
        if ui.hudText then r.hudText=r.hudText+1 end
    end
    if not g or not g.getStats then return end
    -- A fresh small stats table only on sampled frames. No flush/readback.
    local ok,s=pcall(g.getStats)
    if not ok or type(s)~="table" then return end
    add(r.drawcalls,s.drawcalls); add(r.batched,s.drawcallsbatched)
    add(r.switches,s.canvasswitches)
    if type(s.texturememory)=="number" then add(r.texture,s.texturememory/1048576) end
end
local function fmt(n) return string.format("%.2f",n) end
local function avgMax(s)
    return s.n>0 and (fmt(s.sum/s.n).."/"..fmt(s.max)) or "-"
end
local function firstLastPeak(s)
    return s.n>0 and (fmt(s.first).."/"..fmt(s.last).."/"..fmt(s.max)) or "-"
end
function P.lines(r)
    local t=r.timing
    return {
        string.format("  perf samples(update/draw/stats)=%d/%d/%d | maxFrameMs=%s | frames>33.3/50/100ms=%d/%d/%d",t.update.n,t.draw.n,r.drawcalls.n,fmt(r.maxDt*1000),r.slow33,r.slow50,r.slow100),
        "  cpuMs avg/peak update="..avgMax(t.update).." game="..avgMax(t.game).." fxUpdate="..avgMax(t.fx_update).." audioUpdate="..avgMax(t.audio).." draw="..avgMax(t.draw),
        "  drawCpuMs avg/peak background="..avgMax(t.background).." enemies="..avgMax(t.enemies).." player="..avgMax(t.player).." worldFX="..avgMax(t.world_fx).." projectiles="..avgMax(t.projectiles).." loot="..avgMax(t.loot).." ui="..avgMax(t.ui),
        "  memMiB first/last/peak lua="..firstLastPeak(r.heap).." textures="..firstLastPeak(r.texture).." | drawCalls avg/peak="..avgMax(r.drawcalls).." batched="..avgMax(r.batched).." canvasSwitches="..avgMax(r.switches),
        "  objects sampledPeak(enemy/proj/xp/particle/ring)="..(t.update.n>0 and string.format("%d/%d/%d/%d/%d",r.objects.enemies,r.objects.projectiles,r.objects.loot,r.objects.particles,r.objects.rings) or "-")..
            " | hudCacheSamples(canvas/text/total)="..(r.hudTotal>0 and string.format("%d/%d/%d",r.hudCanvas,r.hudText,r.hudTotal) or "-")
    }
end
return P
