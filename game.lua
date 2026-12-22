-- game.lua
local Game = {
    state = "playing",
    wave = 1,
    waveTimer = 0,
    score = 0,
    choices = {},
    choiceType = nil
}

local ctx
local Reward = require("reward_pool")
local Shop = require("shop")
local CombatFX = require("combat_fx")
local Audio=require("audio")
local Balance=require("balance_log")

function Game:bind(gameCtx)
    ctx = gameCtx
end

function Game:reset(warmup)
    Balance:beforeReset(ctx,ctx.player,self)
    CombatFX:clear()
    self.state = "playing"
    self.wave = 1
    self.waveTimer = 0
    self.score = 0
    self.shards = 0
    self.rewardOffers = {}
    self.shopOffers = {}
    self.shopRolls = 0
    self.rerolled = false
    self.choices = {}
    self.choiceType = nil

    ctx.player:init()
    ctx.enemies:clear()
    ctx.projectiles:clear()
    ctx.loot:clear()
    ctx.enemies:spawnWave(self.wave)
    if not warmup then Balance:begin(ctx,ctx.player,self) end
end

function Game:triggerLevelUp()
    self.state = "levelup"
    local Player = ctx.player
    Player.level = Player.level + 1
    Player.xp = Player.xp - Player.xpToNext
    Player.xpToNext = math.floor(Player.xpToNext * 1.35)

    local available = {}
    for _, upg in ipairs(ctx.upgrades) do
        local currentRank = Player.upgradeRanks[upg.id] or 0
        if currentRank < upg.maxRank then
            table.insert(available, upg)
        end
    end

    -- Veteran Mastery is unlocked only after all regular perks reach maxRank.
    self.choiceType = "upgrade"
    if #available == 0 then
        self.choiceType = "mastery"
        for _, mastery in ipairs(ctx.masteries) do
            table.insert(available, mastery)
        end
    end

    self.choices = {}
    for i = 1, 3 do
        if #available > 0 then
            local idx = math.random(1, #available)
            table.insert(self.choices, available[idx])
            table.remove(available, idx)
        end
    end

    if #self.choices == 0 then
        self.state = "playing"
        self.choiceType = nil
    end
end

function Game:selectUpgrade(index)
    local choice = self.choices[index]
    if choice then
        local Player = ctx.player
        local oldHp,oldShards=Player.hp,self.shards or 0
        choice.apply(Player)
        Audio:emit(ctx,"select")

        local rankTable = choice.category == "mastery"
            and Player.masteryRanks
            or Player.upgradeRanks
        rankTable[choice.id] = (rankTable[choice.id] or 0) + 1
        Balance:action(ctx,"upgrade",choice.id,oldHp,oldShards,Player,self,rankTable[choice.id])

        if Player.xp >= Player.xpToNext then
            self:triggerLevelUp()
        else
            self.state = "playing"
            self.choiceType = nil
        end
    end
end

function Game:openReward()
    CombatFX:clear()
    self.shards=self.shards+5+self.wave
    Balance:rewardOpen(ctx,ctx.player,self,5+self.wave)
    self.rewardOffers=Reward.roll(ctx.player)
    self.rerolled=false
    self.state="reward"
    Audio:emit(ctx,"reward")
    ctx.projectiles:clear()
end

function Game:rerollReward()
    if self.state~="reward" or self.rerolled or self.shards<10 then Audio:emit(ctx,"reject"); return false end
    local oldHp,oldShards=ctx.player.hp,self.shards
    self.shards=self.shards-10
    Balance:action(ctx,"reroll","reward",oldHp,oldShards,ctx.player,self)
    self.rerolled=true
    self.rewardOffers=Reward.roll(ctx.player)
    Audio:emit(ctx,"select")
    return true
end

function Game:selectReward(index)
    if self.state~="reward" then return false end
    local offer=self.rewardOffers[index]
    local oldHp,oldShards=ctx.player.hp,self.shards
    if index~=0 and not Reward.apply(offer,ctx.player,self) then return false end
    local id=offer and offer.item.id or "skip"
    local ranks=offer and (offer.kind=="weapon" and ctx.player.weaponRanks or offer.kind=="relic" and ctx.player.relicRanks)
    Balance:action(ctx,"reward",id,oldHp,oldShards,ctx.player,self,ranks and ranks[id])
    self.rewardOffers={}
    self.shopOffers=Shop.roll(ctx.player,self.wave)
    self.shopRolls=0
    self.state="shop"
    Audio:emit(ctx,"select")
    return true
end

function Game:buyShop(index)
    local o=self.shopOffers and self.shopOffers[index]
    local oldHp,oldShards=ctx.player.hp,self.shards
    local ok=Shop.buy(self,ctx.player,index)
    if ok and o then
        local ranks=o.kind=="weapon" and ctx.player.weaponRanks or o.kind=="relic" and ctx.player.relicRanks
        Balance:action(ctx,"shop",o.item.id,oldHp,oldShards,ctx.player,self,ranks and ranks[o.item.id])
    end
    Audio:emit(ctx,ok and "buy" or "reject")
    return ok
end

function Game:rerollShop()
    local oldHp,oldShards=ctx.player.hp,self.shards
    local ok=Shop.reroll(self,ctx.player)
    if ok then Balance:action(ctx,"reroll","shop",oldHp,oldShards,ctx.player,self) end
    Audio:emit(ctx,ok and "select" or "reject")
    return ok
end

function Game:leaveShop()
    if self.state~="shop" then return false end
    Balance:seal(ctx,ctx.player,self,"complete")
    if Balance.running and Balance.context==ctx then Balance:save(ctx.player,self) end
    self.shopOffers={}
    CombatFX:clear()
    self.wave=self.wave+1
    self.waveTimer=0
    self.state="playing"
    ctx.enemies:spawnWave(self.wave)
    Balance:beginWave(ctx,ctx.player,self)
    Audio:emit(ctx,"select")
    return true
end

function Game:update(dt)
    if self.state ~= "playing" then
        if self.state=="gameover" then Balance:finish(ctx,ctx.player,self,"death") end
        return
    end
    Balance:tick(ctx,dt,#ctx.enemies.list>0)

    local profiler = ctx.benchmark
    local profiling = profiler and profiler:isCollectingProfile()
    local startedAt

    if profiling then startedAt = love.timer.getTime() end
    ctx.player:update(dt)
    if profiling then
        profiler:recordProfile("player_update", love.timer.getTime() - startedAt)
    end
    if self.state ~= "playing" then
        if self.state=="gameover" then Balance:finish(ctx,ctx.player,self,"death") end
        return
    end

    if profiling then startedAt = love.timer.getTime() end
    ctx.enemies:update(dt)
    if profiling then
        profiler:recordProfile("enemies_update", love.timer.getTime() - startedAt)
    end
    -- Enemy contact damage can end the run. Do not continue into projectile
    -- or loot updates after Game Over.
    if self.state ~= "playing" then
        if self.state=="gameover" then Balance:finish(ctx,ctx.player,self,"death") end
        return
    end

    if profiling then startedAt = love.timer.getTime() end
    ctx.projectiles:update(dt)
    if profiling then
        profiler:recordProfile("projectiles_update", love.timer.getTime() - startedAt)
    end
    -- A projectile can deal the lethal hit. In particular, do not let an XP
    -- pickup later in this same frame replace the "gameover" state with
    -- "levelup".
    if self.state ~= "playing" then
        if self.state=="gameover" then Balance:finish(ctx,ctx.player,self,"death") end
        return
    end

    if profiling then startedAt = love.timer.getTime() end
    ctx.loot:update(dt)
    if profiling then
        profiler:recordProfile("loot_update", love.timer.getTime() - startedAt)
    end
    -- Loot collection can trigger a level-up screen and pause the run.
    if self.state ~= "playing" then
        if self.state=="gameover" then Balance:finish(ctx,ctx.player,self,"death") end
        return
    end

    if #ctx.enemies.list == 0 then
        Balance:cleared(ctx,ctx.player,self)
        self.waveTimer = self.waveTimer + dt
        if self.waveTimer >= ctx.config.arena.waveDelay then
            if ctx.benchmark and ctx.benchmark.open then
                self.wave = self.wave + 1
                self.waveTimer = 0
                ctx.enemies:spawnWave(self.wave)
            else
                -- Settle all remaining XP before showing the wave reward.
                for _,orb in ipairs(ctx.loot.orbs) do
                    ctx.player.xp=ctx.player.xp+orb.value
                end
                ctx.loot:clear()
                ctx.projectiles:clear()
                if ctx.player.xp>=ctx.player.xpToNext then
                    self:triggerLevelUp()
                else
                    self:openReward()
                end
            end
        end
    end
end

function Game:keypressed(key)
    if key == "r" and self.state == "gameover" then
        self:reset()
    elseif self.state == "shop" then
        if key=="return" then self:leaveShop()
        elseif key=="q" then self:rerollShop()
        elseif tonumber(key) and tonumber(key)>=1 and tonumber(key)<=4 then self:buyShop(tonumber(key)) end
    elseif self.state == "reward" then
        if key=="1" or key=="2" or key=="3" then self:selectReward(tonumber(key))
        elseif key=="q" then self:rerollReward()
        elseif key=="return" then self:selectReward(0) end
    elseif self.state == "levelup" then
        if key == "1" then self:selectUpgrade(1)
        elseif key == "2" then self:selectUpgrade(2)
        elseif key == "3" then self:selectUpgrade(3) end
    elseif key == "space" and self.state == "playing" then
        ctx.player:dash()
    end
end

function Game:mousepressed(x, y, button)
    if self.state=="shop" and button==1 then
        for i=1,4 do
            local cx=30+(i-1)*190
            if x>=cx and x<=cx+170 and y>=180 and y<=420 then self:buyShop(i); return end
        end
        if y>=455 and y<=515 then
            if x>=70 and x<=350 then self:rerollShop()
            elseif x>=450 and x<=730 then self:leaveShop() end
        end
    elseif self.state == "reward" and button == 1 then
        for i=1,#self.rewardOffers do
            local cx=110+(i-1)*200
            if x>=cx and x<=cx+180 and y>=185 and y<=405 then self:selectReward(i); return end
        end
        if y>=435 and y<=485 then
            if x>=110 and x<=390 then self:rerollReward()
            elseif x>=410 and x<=690 then self:selectReward(0) end
        end
    elseif self.state == "levelup" and button == 1 then
        for i = 1, #self.choices do
            local cardX = 110 + (i - 1) * 200
            if x >= cardX and x <= cardX + 180 and y >= 200 and y <= 420 then
                self:selectUpgrade(i)
                return
            end
        end
    elseif self.state == "playing" then
        if button == 1 then
            ctx.player:attack(x, y)
        elseif button == 2 then
            ctx.player:whirlwind()
        end
    end
end

return Game
