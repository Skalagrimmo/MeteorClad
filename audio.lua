-- Cached streaming soundtrack and bounded static SFX pool (LÖVE 11.5).
-- All audio files generated offline by tools/synth_audio.py; no audio RNG.
local A={loaded=false,focus=true,blocked=false,musicVolume=0.70,sfxVolume=0.80,
    clock=0,music={},voices={},pools={},last={},previousState=nil}
local musicKeys={"ambient","battle","ascend"}
local cues={
    edge={gain=.48,priority=2,interval=.065,count=2},
    dash={gain=.58,priority=3,interval=.09,count=1},
    halo={gain=.61,priority=3,interval=.12,count=1},
    reflect={gain=.58,priority=3,interval=.06,count=2},
    needler={gain=.25,priority=1,interval=.10,count=2},
    bloom={gain=.33,priority=1,interval=.12,count=1},
    bloom_hit={gain=.52,priority=2,interval=.10,count=2},
    fang={gain=.55,priority=3,interval=.12,count=1},
    eye={gain=.32,priority=1,interval=.12,count=1},
    enemy={gain=.22,priority=1,interval=.13,count=2},
    impact={gain=.23,priority=1,interval=.075,count=2},
    hurt={gain=.60,priority=4,interval=.12,count=1},
    death={gain=.31,priority=1,interval=.085,count=2},
    pickup={gain=.29,priority=1,interval=.08,count=2},
    buy={gain=.55,priority=3,interval=.10,count=1},
    select={gain=.40,priority=2,interval=.08,count=1},
    reject={gain=.36,priority=2,interval=.13,count=1},
    reward={gain=.56,priority=3,interval=.3,count=1},
    gameover={gain=.66,priority=4,interval=.5,count=1}
}
local function clamped(v) return math.max(0,math.min(1,v)) end
local function method(source,name,...)
    if not source or not source[name] then return nil,false end
    local ok,value=pcall(source[name],source,...)
    if not ok then return nil,false end
    return value,true
end
local function source(path,kind)
    if not love or not love.audio or not love.audio.newSource then return nil end
    local ok,s=pcall(love.audio.newSource,path,kind)
    if ok and s then return s end
    return nil
end
local function stop(v)
    method(v.source,"stop"); v.status="stopped"
end
function A:load()
    for _,m in pairs(self.music) do stop(m) end
    self:stopVoices()
    self.music={}; self.voices={}; self.pools={}; self.last={}
    self.clock,self.previousState=0,nil
    self.loaded=true
    if love and love.filesystem then
        local ok,text=pcall(love.filesystem.read,"audio-settings.txt")
        if ok and type(text)=="string" then
            local m,s=tonumber(text:match("music=(%d+)")),tonumber(text:match("sfx=(%d+)"))
            if m then self.musicVolume=clamped(m/100) end
            if s then self.sfxVolume=clamped(s/100) end
        end
    end
    for _,key in ipairs(musicKeys) do
        local s=source("audio/"..key..".ogg","stream")
        if s then
            method(s,"setLooping",true); method(s,"setVolume",0)
            self.music[key]={source=s,status="stopped",gain=0}
        end
    end
    for key,spec in pairs(cues) do
        local s=source("audio/"..key..".wav","static")
        if s then
            local pool={}
            self.pools[key]=pool
            for i=1,spec.count do
                local voice=i==1 and s or method(s,"clone")
                if voice then
                    method(voice,"setVolume",0)
                    local v={source=voice,key=key,spec=spec,last=-100}
                    pool[#pool+1]=v; self.voices[#self.voices+1]=v
                end
            end
        end
    end
end
function A:save()
    if love and love.filesystem then
        pcall(love.filesystem.write,"audio-settings.txt",
             string.format("music=%d\nsfx=%d\n",math.floor(self.musicVolume*100+0.5),math.floor(self.sfxVolume*100+0.5)))
    end
end
-- Keep summed active static-source gain bounded; leave headroom for both stems.
local function mixVoices(self,newVoice)
    local total=0
    for _,v in ipairs(self.voices) do
        if v==newVoice or method(v.source,"isPlaying") then total=total+v.spec.gain end
    end
    local scale=self.sfxVolume*math.min(1,.40/math.max(.001,total))
    for _,v in ipairs(self.voices) do
        if v==newVoice or method(v.source,"isPlaying") then
            method(v.source,"setVolume",v.spec.gain*scale)
        end
    end
end
function A:adjust(kind,delta)
    local field=kind=="music" and "musicVolume" or kind=="sfx" and "sfxVolume"
    if not field then return end
    self[field]=clamped(math.floor((self[field]+delta)*100+0.5)/100)
    if kind=="sfx" then
        if self.sfxVolume==0 then self:stopVoices() else mixVoices(self) end
    end
    self:save()
end
function A:stopVoices()
    for _,v in ipairs(self.voices) do method(v.source,"stop") end
end
function A:pauseMusic()
    for _,m in pairs(self.music) do
        if m.status=="playing" then method(m.source,"pause"); m.status="paused" end
    end
end
function A:setFocus(focused)
    self.focus=focused
    if not focused then
        self.blocked=true; self:pauseMusic(); self:stopVoices()
    end
end
function A:emit(ctx,key)
    if not self.loaded or not self.focus or self.blocked or self.sfxVolume<=0 or
        (ctx and ctx.benchmark and ctx.benchmark.open) then return false end
    local spec,pool=cues[key],self.pools[key]
    if not spec or not pool then return false end
    if self.clock-(self.last[key] or -100)<spec.interval then return false end
    local free,oldest
    for _,v in ipairs(pool) do
        if not method(v.source,"isPlaying") then free=v; break end
        if not oldest or v.last<oldest.last then oldest=v end
    end
    if not free then
        if spec.priority<3 then return false end
        free=oldest; method(free.source,"stop")
    end
    local active,victim=0,nil
    for _,v in ipairs(self.voices) do
        if method(v.source,"isPlaying") then
            active=active+1
            if v.spec.priority<spec.priority and
                (not victim or v.spec.priority<victim.spec.priority or
                (v.spec.priority==victim.spec.priority and v.last<victim.last)) then victim=v end
        end
    end
    if active>=10 then
        if not victim then return false end
        method(victim.source,"stop")
    end
    mixVoices(self,free)
    local value,ok=method(free.source,"play")
    if ok and value~=false then
        free.last=self.clock; self.last[key]=self.clock; return true
    end
    return false
end
local function ensurePlaying(m)
    if m.status~="playing" then
        method(m.source,"setVolume",m.gain)
        local value,ok=method(m.source,"play")
        if ok and value~=false then m.status="playing"
        else m.status="failed" end
    end
end
function A:update(dt,state,wave,blocked)
    if not self.loaded then return end
    if blocked or not self.focus then
        if not self.blocked then self:pauseMusic(); self:stopVoices() end
        self.blocked=true; return
    end
    self.blocked=false
    self.clock=self.clock+dt
    if state=="gameover" and self.previousState~="gameover" then self:emit(nil,"gameover") end
    self.previousState=state
    if self.musicVolume<=0 then self:pauseMusic(); return end
    local run=(state=="playing" or state=="levelup" or state=="reward" or state=="shop")
    local fight=state=="playing"
    -- Combat stems run together for phase continuity; between waves the
    -- additional melody recedes and the rhythm is quieter. At most three
    -- streams briefly overlap while transitioning from/to the menu.
    local layer=(wave or 1)>=8 and .25 or (wave or 1)>=4 and .15 or 0
    if not fight then layer=0 end
    local desired={ambient=not run,battle=run,ascend=run}
    local target={ambient=not run and .65 or 0,battle=run and (fight and .65 or .24) or 0,ascend=layer}
    local step=math.min(1,math.max(0,dt)*3.5)
    -- Fixed key order: the two equal-length streams begin/resume together.
    for _,key in ipairs(musicKeys) do
        local m=self.music[key]
        if m and m.status~="failed" and (desired[key] or m.status~="stopped") then
            if desired[key] then
                if m.status=="stopped" then m.gain=0 end
                ensurePlaying(m)
            elseif m.status=="paused" then stop(m); m.gain=0 end
            local wanted=target[key]*self.musicVolume
            local old=m.gain
            m.gain=m.gain+(wanted-m.gain)*step
            if math.abs(m.gain-wanted)<.002 then m.gain=wanted end
            if m.gain~=old then method(m.source,"setVolume",clamped(m.gain)) end
            if not desired[key] and m.gain<=.002 and m.status=="playing" then stop(m); m.gain=0 end
        end
    end
end
return A
