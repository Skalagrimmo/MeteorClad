-- ui.lua
local UI = {}
local Input = require("input")
local Shop = require("shop")

local ctx

function UI:bind(gameCtx)
    ctx = gameCtx
end

function UI:draw()
    local Player = ctx.player
    local Game = ctx.game
    local Utils = ctx.utils
    local w = ctx.config.arena.width
    local h = ctx.config.arena.height

    -- HUD: HP
    local hpRatio = Utils.clamp(Player.hp / math.max(1, Player.maxHp), 0, 1)
    love.graphics.setColor(0.2, 0.2, 0.2)
    love.graphics.rectangle("fill", 15, 15, 200, 20)
    love.graphics.setColor(0.2, 0.8, 0.3)
    love.graphics.rectangle("fill", 15, 15, 200 * hpRatio, 20)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("HP: " .. Player.hp .. "/" .. Player.maxHp, 22, 18)

    -- HUD: XP
    local xpRatio = Utils.clamp(Player.xp / math.max(1, Player.xpToNext), 0, 1)
    love.graphics.setColor(0.2, 0.2, 0.2)
    love.graphics.rectangle("fill", 15, 40, 200, 12)
    love.graphics.setColor(0.6, 0.3, 1)
    love.graphics.rectangle("fill", 15, 40, 200 * xpRatio, 12)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Рівень " .. Player.level .. " (" .. Player.xp .. "/" .. Player.xpToNext .. ")", 222, 38)

    -- HUD: Dash (Space)
    local dashReady = Utils.clamp(1 - (Player.dashCooldownTimer / math.max(0.01, Player.dashCooldown)), 0, 1)
    love.graphics.setColor(0.2, 0.2, 0.2)
    love.graphics.rectangle("fill", 15, 58, 95, 8)
    love.graphics.setColor(0.3, 0.7, 1)
    love.graphics.rectangle("fill", 15, 58, 95 * dashReady, 8)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Dash", 115, 55)

    -- HUD: Whirlwind (ПКМ)
    local whirlReady = Utils.clamp(1 - (Player.whirlwindTimer / math.max(0.01, Player.whirlwindCooldown)), 0, 1)
    love.graphics.setColor(0.2, 0.2, 0.2)
    love.graphics.rectangle("fill", 15, 72, 95, 8)
    love.graphics.setColor(0.2, 0.95, 0.95)
    love.graphics.rectangle("fill", 15, 72, 95 * whirlReady, 8)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print(Input.mobile and "Halo Burst" or "Halo Burst (ПКМ)", 115, 69)

    -- HUD: Статистика
    love.graphics.print("Хвиля: " .. Game.wave, w - 100, 15)
    love.graphics.print("Очки: " .. Game.score, w - 100, 35)
    love.graphics.print("Шкода: " .. Player.damage, w - 100, 55)
    love.graphics.print("Уламки: "..Game.shards,w-135,75)
    local equipped={}
    for _,item in ipairs(require("weapons")) do
        local rank=Player.weaponRanks[item.id]
        if rank then equipped[#equipped+1]=item.name.." "..rank end
    end
    love.graphics.print(table.concat(equipped," | "),15,95)

    if #ctx.enemies.list == 0 and Game.state == "playing" then
        love.graphics.printf("Наступна хвиля через " .. string.format("%.1f", ctx.config.arena.waveDelay - Game.waveTimer) .. " с...", 0, 90, w, "center")
    end

    if Game.state=="reward" then
        love.graphics.setColor(0.03,0.04,0.11,0.97)
        love.graphics.rectangle("fill",0,0,w,h)
        love.graphics.setColor(0.75,0.85,1)
        love.graphics.printf("ХВИЛЯ "..Game.wave.." ЗАВЕРШЕНА",0,115,w,"center")
        love.graphics.printf("ОБЕРІТЬ ОДИН ДАР • УЛАМКИ: "..Game.shards,0,145,w,"center")
        local colors={weapon={0.32,0.8,1},relic={0.8,0.55,1},support={0.45,0.95,0.65}}
        local types={weapon="ЗБРОЯ",relic="РЕЛІКТ",support="РЕСУРС"}
        for i,offer in ipairs(Game.rewardOffers) do
            local x=110+(i-1)*200
            local item=offer.item
            love.graphics.setColor(0.12,0.15,0.25)
            love.graphics.rectangle("fill",x,185,180,220,8,8)
            love.graphics.setColor(colors[offer.kind])
            love.graphics.rectangle("line",x,185,180,220,8,8)
            love.graphics.printf(types[offer.kind],x+8,205,164,"center")
            love.graphics.printf("["..i.."] "..item.name,x+8,245,164,"center")
            local ranks=offer.kind=="weapon" and Player.weaponRanks or offer.kind=="relic" and Player.relicRanks
            if ranks then
                love.graphics.printf("Ранг "..((ranks[item.id] or 0)+1).."/"..item.maxRank,x+8,275,164,"center")
            end
            love.graphics.setColor(0.9,0.92,1)
            love.graphics.printf(item.desc,x+12,310,156,"center")
        end
        love.graphics.setColor((Game.rerolled or Game.shards<10) and {0.2,0.2,0.25} or {0.22,0.31,0.48})
        love.graphics.rectangle("fill",110,435,280,50,8,8)
        love.graphics.setColor(0.22,0.31,0.48)
        love.graphics.rectangle("fill",410,435,280,50,8,8)
        love.graphics.setColor(1,1,1)
        love.graphics.printf(Game.rerolled and "РЕРОЛ ВИКОРИСТАНО" or "РЕРОЛ [Q] — 10",110,452,280,"center")
        love.graphics.printf("ПРОПУСТИТИ [ENTER]",410,452,280,"center")
    end

    if Game.state=="shop" then
        love.graphics.setColor(0.035,0.045,0.1,0.98)
        love.graphics.rectangle("fill",0,0,w,h)
        love.graphics.setColor(0.55,0.85,1)
        love.graphics.printf("ASTRAL EXCHANGE // ХВИЛЯ "..Game.wave,0,85,w,"center")
        love.graphics.setColor(1,0.84,0.45)
        love.graphics.printf("УЛАМКИ: "..Game.shards.."   |   HP: "..Player.hp.."/"..Player.maxHp,0,120,w,"center")
        local tiers={common={0.55,0.75,0.85},rare={0.7,0.5,1},anomaly={1,0.45,0.45}}
        local labels={common="ЗВИЧАЙНИЙ",rare="РІДКІСНИЙ",anomaly="АНОМАЛІЯ"}
        for i=1,4 do
            local o=Game.shopOffers[i]
            local x=30+(i-1)*190
            love.graphics.setColor(0.10,0.15,0.23)
            love.graphics.rectangle("fill",x,180,170,240,8,8)
            if o then
                love.graphics.setColor(tiers[o.rarity])
                love.graphics.rectangle("line",x,180,170,240,8,8)
                love.graphics.printf(labels[o.rarity],x+6,195,158,"center")
                love.graphics.printf("["..i.."] "..o.item.name,x+8,224,154,"center")
                local ranks=o.kind=="weapon" and Player.weaponRanks or o.kind=="relic" and Player.relicRanks
                if ranks then love.graphics.printf("Ранг "..math.min(o.item.maxRank,(ranks[o.item.id] or 0)+(o.sold and 0 or 1)),x+8,256,154,"center") end
                love.graphics.setColor(0.9,0.94,1)
                love.graphics.printf(o.item.desc,x+10,282,150,"center")
                local available=not o.sold and Game.shards>=o.price and (o.kind~="support" or Player.hp<Player.maxHp)
                love.graphics.setColor(available and {0.18,0.42,0.34} or {0.18,0.19,0.25})
                love.graphics.rectangle("fill",x+8,370,154,40,6,6)
                love.graphics.setColor(1,1,1)
                love.graphics.printf(o.sold and "ПРИДБАНО" or (o.kind=="support" and Player.hp>=Player.maxHp) and "HP ПОВНЕ" or ("КУПИТИ · "..o.price),x+8,383,154,"center")
            end
        end
        love.graphics.setColor(0.19,0.25,0.42)
        love.graphics.rectangle("fill",70,455,280,60,8,8)
        love.graphics.setColor(0.13,0.35,0.32)
        love.graphics.rectangle("fill",450,455,280,60,8,8)
        love.graphics.setColor(1,1,1)
        love.graphics.printf("ОНОВИТИ [Q] · "..Shop.rerollCost(Game),70,478,280,"center")
        love.graphics.printf("НАСТУПНА ХВИЛЯ [ENTER]",450,478,280,"center")
    end

    -- Екран Level Up
    if Game.state == "levelup" then
        love.graphics.setColor(0, 0, 0, 0.8)
        love.graphics.rectangle("fill", 0, 0, w, h)
        love.graphics.setColor(1, 0.85, 0.2)
        local levelUpTitle
        if Game.choiceType == "mastery" then
            levelUpTitle = "МАЙСТЕРНІСТЬ ВЕТЕРАНА (" .. Player.level .. ") — ОБЕРІТЬ ПОКРАЩЕННЯ:"
        else
            levelUpTitle = "НОВИЙ РІВЕНЬ (" .. Player.level .. ")! ОБЕРІТЬ ПОКРАЩЕННЯ:"
        end
        love.graphics.printf(levelUpTitle, 0, 140, w, "center")

        for i, choice in ipairs(Game.choices) do
            local cardX = 110 + (i - 1) * 200
            local rankTable = choice.category == "mastery"
                and Player.masteryRanks
                or Player.upgradeRanks
            local nextRank = (rankTable[choice.id] or 0) + 1
            local rankLabel = choice.maxRank
                and (nextRank .. "/" .. choice.maxRank)
                or (nextRank .. "/∞")

            love.graphics.setColor(0.15, 0.18, 0.25)
            love.graphics.rectangle("fill", cardX, 200, 180, 220, 8, 8)
            love.graphics.setColor(0.4, 0.6, 1)
            love.graphics.rectangle("line", cardX, 200, 180, 220, 8, 8)

            love.graphics.setColor(1, 0.85, 0.2)
            love.graphics.printf("[" .. i .. "] " .. choice.name .. " (" .. rankLabel .. ")", cardX + 10, 220, 160, "center")
            love.graphics.setColor(0.9, 0.9, 0.9)
            love.graphics.printf(choice.desc, cardX + 15, 280, 150, "center")
        end
    end

    -- Екран Game Over
    if Game.state == "gameover" then
        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", 0, 0, w, h)
        love.graphics.setColor(1, 0.2, 0.2)
        love.graphics.printf("ВИ ЗАГИНУЛИ", 0, 240, w, "center")
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("Рівень: " .. Player.level .. " | Хвиля: " .. Game.wave .. " | Очки: " .. Game.score, 0, 270, w, "center")
        love.graphics.setColor(0.15,0.3,0.45)
        love.graphics.rectangle("fill",290,305,220,60,8,8)
        love.graphics.rectangle("fill",290,380,220,60,8,8)
        love.graphics.setColor(1,1,1)
        love.graphics.printf("ГРАТИ ЗНОВУ [R]",290,328,220,"center")
        love.graphics.printf("ГОЛОВНЕ МЕНЮ [M]",290,403,220,"center")
    end
end

return UI