-- main.lua (Модульна точка входу - Stage C3)

local Config = require("config")
local Utils = require("utils")
local UpgradePool = require("upgrades")
local MasteryPool = require("masteries")
local Loot = require("loot")
local Projectiles = require("projectiles")
local Enemies = require("enemies")
local Player = require("player")
local Game = require("game")
local UI = require("ui")
local Benchmark = require("benchmark")
local VectorLab = require("vector_lab")
local CircleBatch = require("circle_batch")
local View = require("viewport")
local Input = require("input")
local Visual = require("visual")
local CombatFX = require("combat_fx")
local Menu = require("menu")
local Skin = require("astral_ui")
local Audio = require("audio")
local Balance=require("balance_log")
local Perf=require("performance_log")
local pendingDrawSample=nil
local Version = require("version")
local paused = false
local function setPaused(value)
    paused = value
    Input:reset()
end

local ctx = {
    config = Config,
    utils = Utils,
    upgrades = UpgradePool,
    masteries = MasteryPool,
    loot = Loot,
    projectiles = Projectiles,
    enemies = Enemies,
    player = Player,
    game = Game,
    ui = UI,
    benchmark = Benchmark,
    vectorLab = VectorLab,
    balanceEnabled = true,
    balanceMeta = function()
        local size=""
        if love.graphics and love.graphics.getDimensions then
            local w,h=love.graphics.getDimensions()
            size=" drawable="..w.."x"..h
        end
        return "graphics="..(Visual.detail and "standard" or "low")..
            " music="..math.floor(Audio.musicVolume*100+0.5).." sfx="..math.floor(Audio.sfxVolume*100+0.5)..size
    end
}

Loot:bind(ctx)
Projectiles:bind(ctx)
Enemies:bind(ctx)
Player:bind(ctx)
Game:bind(ctx)
UI:bind(ctx)
Benchmark:bind(ctx)
VectorLab:bind(ctx)

local function loadInterfaceFont()
    local fontPath = "fonts/NotoSans-Regular.ttf"

    if not love.filesystem.getInfo(fontPath, "file") then
        print("[MeteorClad] Ukrainian font is missing: " .. fontPath)
        print("[MeteorClad] Download Noto Sans Regular and place it at the path above.")
        return
    end

    local ok, fontOrError = pcall(love.graphics.newFont, fontPath, 12)
    if not ok then
        print("[MeteorClad] Could not load Noto Sans: " .. tostring(fontOrError))
        print("[MeteorClad] Falling back to the LÖVE default font.")
        return
    end

    love.graphics.setFont(fontOrError)
    print("[MeteorClad] Loaded bundled Noto Sans UI font.")
end

function love.load()
    love.window.setTitle("MeteorClad - Astral Exchange (v"..Version..")")
    Input.mobile = love.system.getOS() == "Android" or love.system.getOS() == "iOS"
    View.width, View.height = Config.arena.width, Config.arena.height
    if Input.mobile then
        love.window.setMode(0, 0, {fullscreen=true, fullscreentype="desktop", vsync=1})
    else
        love.window.setMode(Config.arena.width, Config.arena.height, {resizable=true, minwidth=400, minheight=300, vsync=1})
    end
    View:resize(love.graphics.getDimensions())
    CircleBatch:init()
    loadInterfaceFont()
    math.randomseed(os.time())
    Visual:load()
    CombatFX:load()
    Audio:load()
    Menu:load()
    Balance:load()
    Game:reset(true)
    Game.state="menu"
end

local function menuAction(action)
    if action=="start" then Game:reset()
    elseif action=="settings" or action=="menu" then Game.state=action
    elseif action=="copy_balance" then Balance:copy(Player,Game)
    elseif action=="toggle" then Visual:toggle()
    elseif action=="music_down" then Audio:adjust("music",-0.1)
    elseif action=="music_up" then Audio:adjust("music",0.1)
    elseif action=="sfx_down" then Audio:adjust("sfx",-0.1)
    elseif action=="sfx_up" then Audio:adjust("sfx",0.1)
    elseif action=="benchmark" then
        Benchmark.returnToMenu=true
        Benchmark:openMobilePanel()
    elseif action=="quit" then love.event.quit() end
    if action and action~="benchmark" and action~="quit" then Audio:emit(ctx,"select") end
    Input:reset()
end

function love.quit()
    if Balance.running then Balance:finish(ctx,Player,Game,"abandoned") end
end

function love.resize(w,h)
    View:resize(w,h)
    Input:reset()
end

function love.focus(focused)
    Audio:setFocus(focused)
    if not focused then
        Input:reset()
        if Input.mobile and not Benchmark.open and not VectorLab.radialOpen and Game.state == "playing" then
            setPaused(true)
        end
    end
end

function love.update(dt)
    pendingDrawSample=nil
    local sample
    if not paused and not Benchmark.open and not VectorLab.radialOpen and Game.state=="playing" then
        sample=Balance:performanceSample(ctx)
    end
    local clock=sample and love.timer.getTime
    local start=clock and clock()
    local afterFX,afterGame
    if Benchmark.open then
        Benchmark:update(dt)
    elseif VectorLab.radialOpen then
        -- The controlled radial test is stationary; pause the game simulation.
    elseif not paused then
        if Game.state == "playing" then CombatFX:update(dt) end
        if clock then afterFX=clock() end
        Game:update(dt)
        if Game.state ~= "playing" then Input:reset() end
        if clock then afterGame=clock() end
    end
    Audio:update(dt,Game.state,Game.wave,paused or Benchmark.open or VectorLab.radialOpen)
    -- Exclude transition frames (including synchronous checkpoints) from timing.
    if clock and Game.state=="playing" and Balance:performanceValid(ctx,sample) then
        local finish=clock()
        Perf.updateSample(sample,ctx,CombatFX,finish-start,afterGame-afterFX,afterFX-start,finish-afterGame)
        pendingDrawSample=sample
    end
end

function love.keypressed(key)
    if not Benchmark.open and (Game.state=="menu" or Game.state=="settings") then
        if key=="f6" then menuAction("benchmark")
        elseif key=="return" and Game.state=="menu" then menuAction("start")
        elseif key=="escape" and Game.state=="settings" then menuAction("menu") end
        return
    end
    if paused and key=="m" then Balance:finish(ctx,Player,Game,"abandoned"); setPaused(false); Game.state="menu"; return end
    if (paused or Game.state=="gameover") and key=="c" and not Benchmark.open then Balance:copy(Player,Game); return end
    if Game.state=="gameover" and key=="m" and not Benchmark.open then Game.state="menu"; return end
    if key == "escape" and not Benchmark.open and not VectorLab.radialOpen and not VectorLab.active and Game.state == "playing" then
        setPaused(not paused)
        return
    end
    if paused then return end
    -- F6 always closes VectorLab modes before opening the benchmark panel.
    if key == "f6" then
        Input:reset()
        if VectorLab.radialOpen then
            VectorLab:closeRadial()
        end
        if VectorLab.active then
            VectorLab:setActive(false)
        end
    end

    if Benchmark:keypressed(key) then return end
    if VectorLab:keypressed(key) then return end
    Game:keypressed(key)
end

local function restartHit(x,y)
    return x >= 290 and x <= 510 and y >= 305 and y <= 365
end

function love.mousepressed(x, y, button, istouch)
    if (istouch and Input.mobile) or Benchmark.open or VectorLab.radialOpen then return end
    x,y = View:toWorld(x,y)
    if not View:contains(x,y) then return end
    if paused then
        if button==1 and x>=290 and x<=510 and y>=450 and y<=492 then Balance:copy(Player,Game)
        elseif button==1 and restartHit(x,y) then setPaused(false)
        elseif button==1 and x>=290 and x<=510 and y>=380 and y<=440 then Balance:finish(ctx,Player,Game,"abandoned"); setPaused(false); Game.state="menu" end
    elseif Game.state=="menu" or Game.state=="settings" then
        if button==1 then menuAction(Menu:action(Game.state,x,y)) end
    elseif Game.state=="gameover" then
        if button==1 and x>=290 and x<=510 and y>=450 and y<=492 then Balance:copy(Player,Game)
        elseif button==1 and restartHit(x,y) then Game:reset()
        elseif button==1 and x>=290 and x<=510 and y>=380 and y<=440 then Game.state="menu" end
    else Game:mousepressed(x,y,button) end
end

function love.touchpressed(id, x, y, dx, dy, pressure)
    if not Input.mobile or VectorLab.radialOpen then return end
    x,y = View:toWorld(x,y)
    if not View:contains(x,y) then return end
    if paused then
        if x>=290 and x<=510 and y>=450 and y<=492 then Balance:copy(Player,Game)
        elseif restartHit(x,y) then setPaused(false)
        elseif x>=290 and x<=510 and y>=380 and y<=440 then Balance:finish(ctx,Player,Game,"abandoned"); setPaused(false); Game.state="menu" end
        return
    end
    if (Benchmark.open or Game.state == "playing") and Benchmark:touchpressed(x,y) then
        Input:reset()
        if Benchmark.open and VectorLab.active then VectorLab:setActive(false) end
        return
    end
    if Benchmark.open then return end
    if Game.state=="menu" or Game.state=="settings" then
        menuAction(Menu:action(Game.state,x,y))
    elseif Game.state == "levelup" or Game.state == "reward" or Game.state=="shop" then
        Game:mousepressed(x,y,1)
    elseif Game.state == "gameover" then
        if x>=290 and x<=510 and y>=450 and y<=492 then Balance:copy(Player,Game)
        elseif restartHit(x,y) then Game:reset()
        elseif x>=290 and x<=510 and y>=380 and y<=440 then Game.state="menu" end
    elseif Game.state == "playing" then
        if Input:pressed(id,x,y,Player) == "pause" then setPaused(true) end
    end
end

function love.touchmoved(id,x,y)
    if Benchmark.open or paused or Game.state ~= "playing" then return end
    x,y=View:toWorld(x,y)
    Input:moved(id,x,y)
end

function love.touchreleased(id,x,y)
    x,y=View:toWorld(x,y)
    Input:released(id,x,y,Player,Enemies,not Benchmark.open and not paused and Game.state=="playing")
end

local function drawProfiled(sectionName, system, profiling, sample, key)
    local startedAt = (profiling or sample) and love.timer.getTime() or nil

    system:draw()

    if profiling then
        Benchmark:recordProfile(sectionName, love.timer.getTime() - startedAt)
    elseif sample then
        Perf.record(sample,key,love.timer.getTime()-startedAt)
    end
end

function love.draw()
    local sample=pendingDrawSample
    pendingDrawSample=nil -- a sample is consumed at most once
    if paused or Game.state~="playing" or VectorLab.radialOpen or not Balance:performanceValid(ctx,sample) then sample=nil end
    local clock=sample and love.timer.getTime
    local drawStart=clock and clock()
    View:beginDraw()
    if not Benchmark.open and (Game.state=="menu" or Game.state=="settings") then
        Menu:draw(Game.state)
        View:endDraw()
        return
    end
    if VectorLab.radialOpen then
        VectorLab:draw()
        View:endDraw()
        return
    end

    local profiling = Benchmark:isCollectingProfile()
    local startedAt = profiling and love.timer.getTime() or nil

    local phase=clock and clock()
    if not Benchmark.open then Visual:background() end
    if clock then Perf.record(sample,"background",clock()-phase) end
    drawProfiled("loot_draw_cpu", Loot, profiling,sample,"loot")
    drawProfiled("player_draw_cpu", Player, profiling,sample,"player")
    drawProfiled("enemies_draw_cpu", Enemies, profiling,sample,"enemies")
    -- Combat telegraphs and particles stay under dangerous projectiles and HUD.
    phase=clock and clock()
    if not Benchmark.open then CombatFX:drawWorld() end
    if clock then Perf.record(sample,"world_fx",clock()-phase) end
    drawProfiled("projectiles_draw_cpu", Projectiles, profiling,sample,"projectiles")
    drawProfiled("ui_draw_cpu", UI, profiling,sample,"ui")
    drawProfiled("benchmark_draw_cpu", Benchmark, profiling)
    VectorLab:draw()

    if profiling then
        Benchmark:recordProfile("draw_total_cpu", love.timer.getTime() - startedAt)
    end

    if Input.mobile and not Benchmark.open and Game.state == "playing" and not paused then
        Input:draw(Player)
    end

    if Benchmark:isAndroid() and not Benchmark.open and not paused and Game.state == "playing" then
        love.graphics.push("all")
        love.graphics.setColor(0.12, 0.19, 0.29, 0.9)
        love.graphics.rectangle("fill", Config.arena.width - 112, Config.arena.height - 54, 100, 44, 7, 7)
        love.graphics.setColor(0.45, 0.72, 1, 1)
        love.graphics.rectangle("line", Config.arena.width - 112, Config.arena.height - 54, 100, 44, 7, 7)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf("TEST", Config.arena.width - 108, Config.arena.height - 40, 92, "center")
        love.graphics.pop()
    end
    if paused then
        love.graphics.push("all")
        Skin.overlay()
        Skin.panel(205,160,390,350,Skin.c.violet)
        Skin.seal(400,207,28,Skin.c.cyan)
        Skin.text("ПАУЗА",220,242,360,44,26,Skin.c.text)
        Skin.button(Input.mobile and "ПРОДОВЖИТИ" or "ESC — ПРОДОВЖИТИ",290,305,220,60,Skin.c.cyan,true,true)
        Skin.button(Input.mobile and "ГОЛОВНЕ МЕНЮ" or "ГОЛОВНЕ МЕНЮ [M]",290,380,220,60,Skin.c.violet,true,false)
        Skin.button(Balance:label(),290,450,220,42,Skin.c.gold,Balance:hasReport(),false)
        love.graphics.pop()
    end
    View:endDraw()
    if clock then
        Perf.record(sample,"draw",clock()-drawStart)
        Perf.drawStats(sample,love.graphics,UI)
    end
end
