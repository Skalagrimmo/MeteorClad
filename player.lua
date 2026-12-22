-- player.lua
local Player = {}

local ctx
local Input = require("input")
local Arsenal = require("arsenal")
local Visual = require("visual")
local CombatFX = require("combat_fx")
local Audio=require("audio")
local Balance=require("balance_log")

function Player:bind(gameCtx)
    ctx = gameCtx
end

function Player:init()
    local arena = ctx.config.arena
    self.x = arena.width / 2
    self.y = arena.height / 2
    self.radius = 18
    self.speed = 220
    self.hp = 100
    self.maxHp = 100
    self.invulnTimer = 0

    -- RPG стати
    self.level = 1
    self.xp = 0
    self.xpToNext = 50
    self.pickupRadius = 100
    self.lifesteal = 0
    self.upgradeRanks = {}
    self.masteryRanks = {}
    self.weaponRanks={meteor_edge=1}
    self.relicRanks={}
    self.weaponTimers={}
    self.eclipseTimer,self.eclipseCooldown,self.eyeTimer,self.gravityFX=0,0,0,0

    -- Основна атака (ЛКМ)
    self.attackCooldown = 0.35
    self.attackTimer = 0
    self.isAttacking = false
    self.attackDuration = 0.15
    self.attackAnimTimer = 0
    self.attackRange = 75
    self.attackArc = 0.85
    self.attackAngle = 0
    self.damage = 25
    self.deflectMult = 2.0

    -- Спец-атака: Вихровий удар (ПКМ)
    self.whirlwindCooldown = 4.5
    self.whirlwindTimer = 0
    self.isWhirlwinding = false
    self.whirlwindDuration = 0.22
    self.whirlwindAnimTimer = 0
    self.whirlwindRange = 125
    self.whirlwindDamageMult = 1.4

    -- Ривок (Dash - Пробіл)
    self.isDashing = false
    self.dashSpeed = 680
    self.dashDuration = 0.16
    self.dashTimer = 0
    self.dashCooldown = 1.0
    self.dashCooldownTimer = 0
    self.dashDirX, self.dashDirY = 0, 0
    Input:reset()
    Input.faceX, Input.faceY = 1, 0
end

function Player:scaleCooldown(fieldCooldown, fieldTimer, factor)
    local oldCd = self[fieldCooldown]
    local newCd = oldCd * factor
    self[fieldCooldown] = newCd
    if self[fieldTimer] > 0 and oldCd > 0 then
        self[fieldTimer] = self[fieldTimer] * (newCd / oldCd)
    end
end

function Player:takeDamage(amount,source)
    if self.isDashing or self.invulnTimer > 0 then return false end
    local oldHp=self.hp
    self.hp = self.hp - amount
    Balance:incoming(ctx,source,math.min(oldHp,amount),self.hp<=0)
    self.invulnTimer = 0.6
    CombatFX:emit(ctx,"hurt",self.x,self.y,self.radius+8)
    Audio:emit(ctx,"hurt")
    if self.hp <= 0 then
        self.hp = 0
        ctx.game.state = "gameover"
    end
    return true
end

function Player:dash()
    if self.isDashing or self.dashCooldownTimer > 0 then return end
    local dx, dy = Input:dashDirection(self.x, self.y)
    local len = math.sqrt(dx*dx + dy*dy)
    if len == 0 then return end
    dx, dy = dx/len, dy/len

    self.isDashing = true
    self.dashTimer = self.dashDuration
    self.dashCooldownTimer = self.dashCooldown
    self.dashDirX, self.dashDirY = dx, dy
    Audio:emit(ctx,"dash")
end

function Player:attack(targetX, targetY)
    if self.attackTimer > 0 then return end
    self.attackTimer = self.attackCooldown
    self.isAttacking = true
    self.attackAnimTimer = self.attackDuration
    self.attackAngle = math.atan2(targetY - self.y, targetX - self.x)
    Audio:emit(ctx,"edge")

    Balance:use(ctx,"meteor_edge")
    ctx.enemies:checkMeleeHit(self.x, self.y, self.attackRange, self.attackAngle, self.attackArc, self.damage, 32,"meteor_edge")
    ctx.projectiles:tryDeflect(self.x, self.y, self.attackRange + 15, self.attackAngle, self.attackArc, self.deflectMult)
end

function Player:whirlwind()
    if self.whirlwindTimer > 0 then return end
    self.whirlwindTimer = self.whirlwindCooldown
    self.isWhirlwinding = true
    self.whirlwindAnimTimer = self.whirlwindDuration
    Audio:emit(ctx,"halo")

    local dmg = math.floor(self.damage * self.whirlwindDamageMult)
    Balance:use(ctx,"halo_burst")
    ctx.enemies:checkMeleeHit(self.x, self.y, self.whirlwindRange, 0, math.pi, dmg, 60,"halo_burst")
    ctx.projectiles:tryDeflect(self.x, self.y, self.whirlwindRange + 15, 0, math.pi, self.deflectMult)
end

function Player:update(dt)
    local arena = ctx.config.arena
    local Utils = ctx.utils

    if self.invulnTimer > 0 then self.invulnTimer = math.max(0, self.invulnTimer - dt) end
    if self.attackTimer > 0 then self.attackTimer = math.max(0, self.attackTimer - dt) end
    if self.whirlwindTimer > 0 then self.whirlwindTimer = math.max(0, self.whirlwindTimer - dt) end
    if self.dashCooldownTimer > 0 then self.dashCooldownTimer = math.max(0, self.dashCooldownTimer - dt) end

    if self.isAttacking then
        self.attackAnimTimer = self.attackAnimTimer - dt
        if self.attackAnimTimer <= 0 then self.isAttacking = false end
    end

    if self.isWhirlwinding then
        self.whirlwindAnimTimer = self.whirlwindAnimTimer - dt
        if self.whirlwindAnimTimer <= 0 then self.isWhirlwinding = false end
    end

    if self.isDashing then
        self.dashTimer = self.dashTimer - dt
        self.x = self.x + self.dashDirX * self.dashSpeed * dt
        self.y = self.y + self.dashDirY * self.dashSpeed * dt
        if self.dashTimer <= 0 then self.isDashing = false end
    else
        local dx, dy = Input:getMove()
        self.x = self.x + dx * self.speed * dt
        self.y = self.y + dy * self.speed * dt
        Input:rememberDirection(dx, dy)
    end

    self.x = Utils.clamp(self.x, self.radius, arena.width - self.radius)
    self.y = Utils.clamp(self.y, self.radius, arena.height - self.radius)
    if not (ctx.benchmark and ctx.benchmark.open) then Arsenal.update(self,ctx,dt) end
end

function Player:draw()
    local astral=CombatFX:active(ctx)
    if astral then CombatFX:drawPlayerBack(self) else Arsenal.draw(self) end
    if self.isWhirlwinding and not astral then
        local progress = 1 - (self.whirlwindAnimTimer / self.whirlwindDuration)
        love.graphics.setColor(0.3, 0.85, 1, 0.35 * (1 - progress))
        love.graphics.circle("fill", self.x, self.y, self.whirlwindRange)
        love.graphics.setColor(0.6, 0.95, 1, 0.9)
        love.graphics.circle("line", self.x, self.y, self.whirlwindRange * (0.6 + 0.4 * progress))
    end

    if self.isDashing then
        love.graphics.setColor(0.4, 0.8, 1, 0.5)
    elseif self.invulnTimer > 0 and math.floor(self.invulnTimer * 20) % 2 == 0 then
        love.graphics.setColor(1, 0.3, 0.3, 0.7)
    else
        love.graphics.setColor(0.2, 0.6, 1)
    end
    if Visual:hasSprites() and not (ctx.benchmark and ctx.benchmark.open) then
        Visual:player(self,Input.faceX,Input.faceY)
    else love.graphics.circle("fill", self.x, self.y, self.radius) end

    if astral then
        CombatFX:drawModules(self)
        CombatFX:drawAttack(self)
    elseif self.isAttacking then
        love.graphics.setColor(0.65, 0.8, 1, 0.6)
        love.graphics.arc("fill", self.x, self.y, self.attackRange, self.attackAngle - self.attackArc, self.attackAngle + self.attackArc)
    end
end

return Player