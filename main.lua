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
    vectorLab = VectorLab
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
    love.window.setTitle("MeteorClad - Hack'n'Slash RPG (v0.8-dev)")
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
    Game:reset()
end

function love.resize(w,h)
    View:resize(w,h)
    Input:reset()
end

function love.focus(focused)
    if not focused then
        Input:reset()
        if Input.mobile and not Benchmark.open and not VectorLab.radialOpen and Game.state == "playing" then
            setPaused(true)
        end
    end
end

function love.update(dt)
    if Benchmark.open then
        Benchmark:update(dt)
    elseif VectorLab.radialOpen then
        -- The controlled radial test is stationary; pause the game simulation.
        return
    elseif not paused then
        Game:update(dt)
        if Game.state ~= "playing" then Input:reset() end
    end
end

function love.keypressed(key)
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
    if (istouch and Input.mobile) or Benchmark.open or VectorLab.radialOpen or paused then return end
    x,y = View:toWorld(x,y)
    if View:contains(x,y) then Game:mousepressed(x,y,button) end
end

function love.touchpressed(id, x, y, dx, dy, pressure)
    if not Input.mobile or VectorLab.radialOpen then return end
    x,y = View:toWorld(x,y)
    if not View:contains(x,y) then return end
    if paused then
        if restartHit(x,y) then setPaused(false) end
        return
    end
    if (Benchmark.open or Game.state == "playing") and Benchmark:touchpressed(x,y) then
        Input:reset()
        if Benchmark.open and VectorLab.active then VectorLab:setActive(false) end
        return
    end
    if Benchmark.open then return end
    if Game.state == "levelup" or Game.state == "reward" then
        Game:mousepressed(x,y,1)
    elseif Game.state == "gameover" then
        if restartHit(x,y) then Game:reset() end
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

local function drawProfiled(sectionName, system, profiling)
    local startedAt = profiling and love.timer.getTime() or nil

    system:draw()

    if profiling then
        Benchmark:recordProfile(sectionName, love.timer.getTime() - startedAt)
    end
end

function love.draw()
    View:beginDraw()
    if VectorLab.radialOpen then
        VectorLab:draw()
        View:endDraw()
        return
    end

    local profiling = Benchmark:isCollectingProfile()
    local startedAt = profiling and love.timer.getTime() or nil

    drawProfiled("loot_draw_cpu", Loot, profiling)
    drawProfiled("player_draw_cpu", Player, profiling)
    drawProfiled("enemies_draw_cpu", Enemies, profiling)
    drawProfiled("projectiles_draw_cpu", Projectiles, profiling)
    drawProfiled("ui_draw_cpu", UI, profiling)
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
        love.graphics.setColor(0,0,0,0.8)
        love.graphics.rectangle("fill",0,0,View.width,View.height)
        love.graphics.setColor(1,1,1)
        love.graphics.printf("ПАУЗА",0,255,View.width,"center")
        love.graphics.setColor(0.15,0.3,0.45)
        love.graphics.rectangle("fill",290,305,220,60,8,8)
        love.graphics.setColor(1,1,1)
        love.graphics.printf(Input.mobile and "ПРОДОВЖИТИ" or "ESC — ПРОДОВЖИТИ",290,328,220,"center")
    end
    View:endDraw()
end
