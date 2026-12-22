-- Balance B2: local-only aggregated run telemetry. No gameplay RNG or network.
-- Enabled only by the real game context; legacy benchmarks and ordinary tests
-- do not collect. No per-hit tables or per-frame disk writes.
local B={running=false,rows={},current=nil,lastText=nil,copyState=nil,
    schema=2,maxRows=64,maxActions=48}
local Version=require("version")
local Perf=require("performance_log")
local weaponOrder={"meteor_edge","halo_burst","reflection","orbit_needler","nebula_bloom","singularity_fang","false_eye","other"}
local enemyOrder={"grunt","rusher","tank","shooter","other"}
local function counter(keys)
    local t={}; for _,k in ipairs(keys) do t[k]=0 end; return t
end
local function weaponCounters()
    local t={}
    for _,k in ipairs(weaponOrder) do t[k]={uses=0,hits=0,damage=0,kills=0} end
    return t
end
local function ranks(t)
    local keys={}
    for k,v in pairs(t or {}) do if v>0 then keys[#keys+1]=k end end
    table.sort(keys)
    for i,k in ipairs(keys) do keys[i]=k..":"..t[k] end
    return #keys>0 and table.concat(keys,",") or "-"
end
local function snap(p,g)
    return {hp=p.hp,max=p.maxHp,level=p.level,shards=g.shards or 0,
        weapons=ranks(p.weaponRanks),relics=ranks(p.relicRanks),
        upgrades=ranks(p.upgradeRanks),masteries=ranks(p.masteryRanks)}
end
local function hp(s) return s.hp.."/"..s.max end
local function number(n) return string.format("%.1f",n or 0) end
function B:active(ctx)
    return self.running and self.context==ctx and self.current~=nil and
        not (ctx and ctx.benchmark and ctx.benchmark.open)
end
function B:load()
    if love and love.filesystem and love.filesystem.read then
        local ok,s=pcall(love.filesystem.read,"balance-last.txt")
        if ok and type(s)=="string" and #s>0 then self.lastText=s end
    end
end
function B:begin(ctx,p,g)
    if not ctx or not ctx.balanceEnabled or (ctx.benchmark and ctx.benchmark.open) then return end
    self.context=ctx; self.rows={}; self.current=nil; self.running=true
    self.dropped=0; self.outcome="active"; self.cause=nil; self.copyState=nil
    self.meta=type(ctx.balanceMeta)=="function" and ctx.balanceMeta() or "unspecified"
    self:beginWave(ctx,p,g)
end
function B:beginWave(ctx,p,g)
    if not self.running or self.context~=ctx or (ctx.benchmark and ctx.benchmark.open) then return end
    local row={wave=g.wave,start=snap(p,g),active=0,fight=0,frames=0,hist={},perf=Perf.new(),
        damageTaken=0,incoming={},healing={kill=0,upgrade=0,reward=0,shop=0},
        spawn=counter(enemyOrder),kills=counter(enemyOrder),weapons=weaponCounters(),
        killShards=0,bonus=0,rewardGain=0,spent=0,rerolls=0,buys=0,actions={},actionCount=0}
    for i=1,121 do row.hist[i]=0 end
    for _,e in ipairs(ctx.enemies.list or {}) do
        local key=row.spawn[e.type]~=nil and e.type or "other"
        row.spawn[key]=row.spawn[key]+1
    end
    self.current=row
end
function B:tick(ctx,dt,hasEnemies)
    if not self:active(ctx) then return end
    if dt<=0 or dt~=dt then return end
    local r=self.current
    r.active=r.active+dt
    if hasEnemies then r.fight=r.fight+dt end
    r.frames=r.frames+1
    local bin=math.min(121,math.max(1,math.ceil(dt*1000)))
    r.hist[bin]=r.hist[bin]+1
    Perf.frame(r.perf,dt)
end
-- Called before the next gameplay tick; no timing in benchmark or modal states.
function B:performanceSample(ctx)
    if not self:active(ctx) or not love or not love.timer or not love.timer.getTime then return nil end
    if self.current.frames%Perf.stride==0 then return self.current.perf end
end
function B:performanceValid(ctx,sample)
    return sample~=nil and self:active(ctx) and self.current.perf==sample
end
function B:use(ctx,key)
    if not self:active(ctx) then return end
    local w=self.current.weapons[key] or self.current.weapons.other
    w.uses=w.uses+1
end
function B:damage(ctx,key,before,damage)
    if not self:active(ctx) or before<=0 or damage<=0 then return end
    local w=self.current.weapons[key] or self.current.weapons.other
    w.hits=w.hits+1; w.damage=w.damage+math.min(before,damage)
    if damage>=before then w.kills=w.kills+1 end
end
function B:incoming(ctx,source,amount,lethal)
    if not self:active(ctx) then return end
    local r=self.current
    r.damageTaken=r.damageTaken+math.max(0,amount)
    source=source or "unknown"
    r.incoming[source]=(r.incoming[source] or 0)+math.max(0,amount)
    if lethal then self.cause=source end
end
function B:kill(ctx,enemyType,shards,healed)
    if not self:active(ctx) then return end
    local r=self.current
    local key=r.kills[enemyType]~=nil and enemyType or "other"
    r.kills[key]=r.kills[key]+1
    r.killShards=r.killShards+shards
    r.healing.kill=r.healing.kill+math.max(0,healed or 0)
end
function B:cleared(ctx,p,g)
    if not self:active(ctx) or self.current.clear then return end
    self.current.clear=snap(p,g)
end
function B:rewardOpen(ctx,p,g,bonus)
    if not self:active(ctx) then return end
    if not self.current.clear then self:cleared(ctx,p,g) end
    self.current.bonus=self.current.bonus+bonus
end
function B:action(ctx,kind,id,beforeHp,beforeShards,p,g,rank)
    if not self:active(ctx) then return end
    local r=self.current
    local hpDelta=p.hp-beforeHp
    local shardDelta=(g.shards or 0)-beforeShards
    if r.healing[kind]~=nil then r.healing[kind]=r.healing[kind]+math.max(0,hpDelta) end
    if kind=="reward" then r.rewardGain=r.rewardGain+math.max(0,shardDelta) end
    if shardDelta<0 then r.spent=r.spent-shardDelta end
    if kind=="shop" then r.buys=r.buys+1 end
    if kind=="reroll" then r.rerolls=r.rerolls+1 end
    r.actionCount=r.actionCount+1
    if #r.actions<self.maxActions then
        r.actions[#r.actions+1]=kind..":"..tostring(id or "-")..
            (rank and ("@"..rank) or "").."(HP"..string.format("%+d",hpDelta)..",S"..string.format("%+d",shardDelta)..")"
    end
end
local function p95(r)
    if r.frames==0 then return "-" end
    local need=math.ceil(r.frames*.95)
    local total=0
    for i,n in ipairs(r.hist) do
        total=total+n
        if total>=need then return i==121 and ">120" or tostring(i) end
    end
    return "-"
end
local function mapstr(t,order)
    local result={}
    if order then
        for _,k in ipairs(order) do if t[k] and t[k]>0 then result[#result+1]=k..":"..t[k] end end
    else
        for k,v in pairs(t) do if v>0 then result[#result+1]=k..":"..v end end
        table.sort(result)
    end
    return #result>0 and table.concat(result,",") or "-"
end
local function rowText(r,ending)
    local e=ending or r.ending or r.start
    local clear=r.clear and hp(r.clear) or "-"
    local lines={
        string.format("W%d %s | fight=%ss active=%ss FPS=%s P95bucketMs=%s | HP=%s -> %s -> %s Lv=%d | taken=%d heal(kill/upg/reward/shop)=%d/%d/%d/%d",
            r.wave,r.status or "active",number(r.fight),number(r.active),r.active>0 and number(r.frames/r.active) or "-",p95(r),
            hp(r.start),clear,hp(e),e.level,r.damageTaken,r.healing.kill,r.healing.upgrade,r.healing.reward,r.healing.shop),
        "  enemy spawn="..mapstr(r.spawn,enemyOrder).." kills="..mapstr(r.kills,enemyOrder).." incoming="..mapstr(r.incoming),
        string.format("  shards %d->%d | kill+%d bonus+%d reward+%d spent=%d buys=%d rerolls=%d",
            r.start.shards,e.shards,r.killShards,r.bonus,r.rewardGain,r.spent,r.buys,r.rerolls),
        "  gear start="..r.start.weapons.." | end="..e.weapons.." | relics="..e.relics.." | upgrades="..e.upgrades.." | mastery="..e.masteries
    }
    local weapons={}
    for _,key in ipairs(weaponOrder) do
        local w=r.weapons[key]
        if w.uses>0 or w.hits>0 then
            weapons[#weapons+1]=key..":"..w.uses.."/"..w.hits.."/"..w.damage.."/"..w.kills
        end
    end
    lines[#lines+1]="  weapon uses/hits/effective_damage/lethal_hits="..(#weapons>0 and table.concat(weapons,";") or "-")
    lines[#lines+1]="  actions="..(#r.actions>0 and table.concat(r.actions,";") or "-")..
        (r.actionCount>#r.actions and (";+"..(r.actionCount-#r.actions).." omitted") or "")
    for _,line in ipairs(Perf.lines(r.perf)) do lines[#lines+1]=line end
    return table.concat(lines,"\n")
end
function B:serialize(p,g)
    local lines={"MeteorClad "..Version.." BALANCE B2 schema="..self.schema,
        "Outcome="..(self.outcome or "active").." cause="..(self.cause or "-").." | "..(self.meta or "-"),
        "HP=start/clear/end (each current/max); P95ms from active gameplay dt, 1ms buckets; damage excludes overkill; random waves.",
        "Perf: frame stalls all active dt; detailed CPU wall timings/objects/memory sampled 1 in "..Perf.stride.." gameplay frames; transitions excluded. Draw timings are CPU submission, not GPU time. Lua heap and LÖVE tracked texture memory only; missing stats=-."}
    if (self.dropped or 0)>0 then lines[#lines+1]="Earlier waves omitted: "..self.dropped end
    for _,r in ipairs(self.rows) do lines[#lines+1]=rowText(r) end
    if self.current then lines[#lines+1]=rowText(self.current,p and g and snap(p,g) or self.current.start) end
    return table.concat(lines,"\n").."\n"
end
function B:save(p,g)
    if #self.rows==0 and (not self.current or self.current.frames==0) then return false end
    local text=self:serialize(p,g)
    if self.lastText~=text then self.copyState=nil end
    self.lastText=text
    if love and love.filesystem and love.filesystem.write then
        local ok,success=pcall(love.filesystem.write,"balance-last.txt",text)
        return ok and success~=false and success~=nil
    end
    return false
end
function B:seal(ctx,p,g,status)
    if not self.running or self.context~=ctx or not self.current then return end
    local r=self.current
    r.status=status; r.ending=snap(p,g)
    self.rows[#self.rows+1]=r; self.current=nil
    if #self.rows>self.maxRows then table.remove(self.rows,1); self.dropped=self.dropped+1 end
end
function B:finish(ctx,p,g,status)
    if not self.running or self.context~=ctx then return end
    self.outcome=status
    self:seal(ctx,p,g,status)
    self.running=false
    self:save(p,g)
end
function B:beforeReset(ctx,p,g)
    if self.running and self.context==ctx then
        -- Do not overwrite the previous real report with an untouched warmup.
        if #self.rows>0 or (self.current and self.current.frames>0) then
            self:finish(ctx,p,g,"abandoned")
        else
            self.running=false; self.current=nil
        end
    end
end
function B:hasReport()
    return self.lastText~=nil or (self.running and (#self.rows>0 or (self.current and self.current.frames>0)))
end
function B:copy(p,g)
    self.copyState=nil
    local saved=false
    if self.running then saved=self:save(p,g) end
    if not self.lastText then self.copyState="none"; return false end
    if love and love.system and love.system.setClipboardText then
        local ok,result=pcall(love.system.setClipboardText,self.lastText)
        if ok and result~=false then self.copyState="copied"; return true end
    end
    if not saved and love and love.filesystem and love.filesystem.write then
        local ok,result=pcall(love.filesystem.write,"balance-last.txt",self.lastText)
        saved=ok and result~=false and result~=nil
    end
    self.copyState=saved and "saved" or "error"; return false
end
function B:label()
    return self.copyState=="copied" and "ЗВІТ СКОПІЙОВАНО" or
        self.copyState=="saved" and "ЗВІТ ЗБЕРЕЖЕНО" or self.copyState=="error" and "НЕ ВДАЛОСЯ КОПІЮВАТИ" or
        self.copyState=="none" and "НЕМАЄ ЗВІТУ" or "КОПІЮВАТИ ЗВІТ"
end
return B
