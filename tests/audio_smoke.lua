-- Mock LÖVE audio: stream transitions, volume persistence, focus/benchmark, pool and fallbacks.
local files={}
local loadCount=0
local missing=false
local function makeSource(path,kind)
    local s={path=path,kind=kind,mode="stopped",volume=0,plays=0}
    function s:setLooping(v) self.looping=v end
    function s:setVolume(v) assert(v>=0 and v<=1); self.volume=v end
    function s:play() self.mode="playing"; self.plays=self.plays+1; return true end
    function s:pause() self.mode="paused" end
    function s:stop() self.mode="stopped" end
    function s:isPlaying() return self.mode=="playing" end
    function s:clone() return makeSource(self.path,self.kind) end
    return s
end
love={audio={newSource=function(path,kind)
    loadCount=loadCount+1
    if missing then error("missing file") end
    return makeSource(path,kind)
end},filesystem={
    read=function(path) return files[path] end,
    write=function(path,text) files[path]=text end
}}
local A=require("audio")
assert(not A:emit(nil,"hurt"),"safe before load")
A:load()
assert(#A.voices>=19 and #A.voices<=32 and loadCount==22)
assert(A.music.ambient.source.kind=="stream" and A.music.battle.source.looping and A.music.ascend.source.looping)
assert(A.pools.edge[1].source.kind=="static")
A:update(.4,"menu",1,false)
assert(A.music.ambient.status=="playing" and A.music.ambient.gain>0 and A.music.battle.status=="stopped")
A:update(.4,"playing",1,false)
assert(A.music.ambient.status=="stopped" and A.music.battle.status=="playing" and A.music.ascend.status=="playing")
assert(A.music.ascend.gain==0)
local first=A.music.battle.source.plays
A:update(.4,"playing",4,false)
assert(A.music.ascend.gain>0)
local layer=A.music.ascend.gain
A:update(.4,"playing",8,false)
assert(A.music.ascend.gain>layer and A.music.battle.source.plays==first)
local combat=A.music.battle.gain
A:update(.4,"shop",8,false)
assert(A.music.ascend.gain==0 and A.music.battle.gain<combat and A.music.battle.source.plays==first)
local ctx={benchmark={open=false}}
assert(A:emit(ctx,"edge"))
assert(not A:emit(ctx,"edge"),"throttle")
assert(A:emit(ctx,"hurt"))
assert(A:emit(ctx,"reflect"))
local function active()
    local count,gain=0,0
    for _,v in ipairs(A.voices) do if v.source:isPlaying() then count=count+1; gain=gain+v.source.volume end end
    return count,gain
end
for _,key in ipairs({"dash","halo","needler","bloom","bloom_hit","fang","eye","enemy","impact","death","pickup","buy","select","reject","reward","gameover"}) do
    A:emit(ctx,key)
end
local n,gain=active()
assert(n<=10 and gain<=.40*A.sfxVolume+1e-6)
A:setFocus(false)
assert(active()==0 and A.music.battle.status=="paused" and not A:emit(ctx,"edge"))
A:setFocus(true); A:update(.4,"playing",8,false)
assert(A.music.battle.status=="playing" and A.music.ascend.status=="playing")
ctx.benchmark.open=true
assert(not A:emit(ctx,"dash"))
A:update(.4,"playing",8,true)
assert(A.music.battle.status=="paused" and active()==0)
ctx.benchmark.open=false
A:update(.4,"playing",8,false)
assert(A.music.battle.status=="playing")
A:adjust("music",-.7); A:update(.1,"playing",8,false)
assert(A.musicVolume==0 and A.music.battle.status=="paused")
A:adjust("sfx",-.8); assert(A.sfxVolume==0 and not A:emit(ctx,"edge"))
A:adjust("music",.5); A:adjust("sfx",.3)
assert(files["audio-settings.txt"]=="music=50\nsfx=30\n")
A:load()
assert(A.musicVolume==.5 and A.sfxVolume==.3)
local Menu=require("menu")
assert(Menu:action("settings",250,308)=="music_down" and Menu:action("settings",550,346)=="music_up")
assert(Menu:action("settings",250,352)=="sfx_down" and Menu:action("settings",550,390)=="sfx_up")
assert(Menu:action("settings",400,330)==nil and Menu:action("settings",400,250)=="toggle")
missing=true; A:load()
assert(not next(A.music) and #A.voices==0 and not A:emit(ctx,"edge"))
A:update(.5,"playing",10,false)
print("Audio streams, progression, bounded voices, mute, persistence and missing-assets tests passed")
