-- Astral Exchange: presentation only, existing input rectangles and game actions unchanged.
local UI={}
local Input=require("input")
local Shop=require("shop")
local Weapons=require("weapons")
local S=require("astral_ui")
local Hud=require("hud_cache")
local Balance=require("balance_log")
local C=S.c
local ctx
local types={weapon="ЗБРОЯ",relic="РЕЛІКТ",support="РЕСУРС"}
local kinds={weapon=C.cyan,relic=C.violet,support=C.green}
local tiers={common=C.cyan,rare=C.violet,anomaly=C.gold}
local rarity={common="ЗВИЧАЙНИЙ",rare="РІДКІСНИЙ",anomaly="АНОМАЛІЯ"}
function UI:bind(gameCtx) ctx=gameCtx end

-- Keep the old measured HUD path when the legacy controlled benchmark is running.
function UI:drawLegacy()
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
    for _,item in ipairs(Weapons) do
        local rank=Player.weaponRanks[item.id]
        if rank then equipped[#equipped+1]=item.name.." "..rank end
    end
    love.graphics.print(table.concat(equipped," | "),15,95)

    if #ctx.enemies.list == 0 and Game.state == "playing" then
        love.graphics.printf("Наступна хвиля через " .. string.format("%.1f", ctx.config.arena.waveDelay - Game.waveTimer) .. " с...", 0, 90, w, "center")
    end

end

local function shortcut(s,key)
    return Input.mobile and s or (s.." ["..key.."]")
end
local function ratio(value,max) return math.max(0,math.min(1,value/math.max(0.01,max))) end
local function rankText(offer,p)
    local ranks=offer.kind=="weapon" and p.weaponRanks or offer.kind=="relic" and p.relicRanks
    if not ranks then return "" end
    local cur=ranks[offer.item.id] or 0
    local max=offer.item.maxRank
    if offer.sold then return "Ранг "..cur.."/"..max end
    return "Ранг "..cur.." → "..math.min(cur+1,max).."/"..max
end
local function purchase(o,p,g)
    if o.sold then return false,"ПРИДБАНО" end
    if o.kind=="support" and p.hp>=p.maxHp then return false,"HP ПОВНЕ · "..o.price end
    if g.shards<o.price then return false,"БРАК УЛАМКІВ · "..o.price end
    return true,"КУПИТИ · "..o.price
end

-- Layout and appearance are shared with the immediate fallback.
-- This layer is independent of HP/XP/score/cooldowns and only changes with gear.
local function hudStatic(p)
    S.panel(12,9,235,70,C.edge)
    S.panel(255,9,246,70,C.edge)
    S.panel(509,9,279,70,C.edge)
    S.icon("shards",531,28,12,C.gold)
    S.text("PHASE",521,42,120,17,12,C.cyan,"left")
    S.text("HALO",654,42,120,17,12,C.violet,"left")
    local n=0
    for _,item in ipairs(Weapons) do
        local rank=p.weaponRanks[item.id]
        if rank and rank>0 then
            local x=12+142*n
            S.panel(x,86,138,30,C.edge)
            S.icon(item.id,x+14,101,9,C.cyan)
            S.text(item.name,x+25,88,94,26,11,C.text,"left")
            S.text(rank,x+121,88,14,26,12,C.gold)
            n=n+1
        end
    end
end
local function hud(p,g)
    Hud:beginFrame()
    UI.hudCanvas=Hud:static(p,Weapons,hudStatic)
    if not UI.hudCanvas then hudStatic(p) end

    local hpColor=p.hp<=p.maxHp*0.25 and C.coral or C.green
    Hud:text("hpLabel","HP",22,14,45,18,13,hpColor,"left")
    Hud:text("hp",p.hp.."/"..p.maxHp,70,14,166,18,15,C.text,"right")
    S.bar(22,34,214,7,ratio(p.hp,p.maxHp),hpColor)
    Hud:text("level","Рівень "..p.level,22,46,92,17,12,C.violet,"left")
    Hud:text("xp",p.xp.."/"..p.xpToNext.." XP",112,46,124,17,12,C.muted,"right")
    S.bar(22,65,214,5,ratio(p.xp,p.xpToNext),C.violet)
    Hud:text("wave","ХВИЛЯ "..g.wave,264,12,228,30,20,C.text)
    Hud:text("score","Очки "..g.score,266,45,112,23,12,C.muted,"left")
    Hud:text("damage","Шкода "..p.damage,378,45,111,23,12,C.muted,"right")
    Hud:text("shards","УЛАМКИ  "..g.shards,548,14,227,26,17,C.gold,"left")
    local dash=1-ratio(p.dashCooldownTimer,p.dashCooldown)
    local halo=1-ratio(p.whirlwindTimer,p.whirlwindCooldown)
    S.bar(521,62,116,6,dash,C.cyan); S.bar(654,62,122,6,halo,C.violet)
    if #ctx.enemies.list==0 and g.state=="playing" then
        Hud:text("countdown","Наступна хвиля через "..string.format("%.1f",math.max(0,ctx.config.arena.waveDelay-g.waveTimer)).." с",
            200,121,400,27,15,C.gold)
    end
    UI.hudText=Hud.textTotal>0 and Hud.textCached==Hud.textTotal
end
local function reward(p,g)
    S.overlay()
    S.header("ХВИЛЯ "..g.wave.." ЗАВЕРШЕНА","Оберіть один дар  ·  Уламки: "..g.shards,C.gold,96)
    for i,o in ipairs(g.rewardOffers) do
        local x=110+(i-1)*200
        local accent=kinds[o.kind] or C.edge
        S.panel(x,185,180,220,accent)
        S.text(types[o.kind] or "",x+9,191,162,20,12,accent)
        S.icon(o.item.id,x+90,234,21,accent)
        S.text(o.item.name,x+9,259,162,29,17,C.text)
        S.text(rankText(o,p),x+9,289,162,20,12,C.gold)
        S.text(o.item.desc,x+12,313,156,54,15,C.muted)
        S.button(Input.mobile and "ОБРАТИ" or "ОБРАТИ ["..i.."]",x+12,371,156,25,accent,true,false)
    end
    local enabled=not g.rerolled and g.shards>=10
    local label=g.rerolled and "РЕРОЛ ВИКОРИСТАНО" or g.shards<10 and "БРАК УЛАМКІВ · 10" or shortcut("РЕРОЛ","Q").." · 10"
    S.button(label,110,435,280,50,C.violet,enabled,false)
    S.button(shortcut("ПРОПУСТИТИ","ENTER"),410,435,280,50,C.cyan,true,false)
end
local function shop(p,g)
    S.overlay()
    S.header("ASTRAL EXCHANGE","Хвиля "..g.wave.."  ·  HP "..p.hp.."/"..p.maxHp.."  ·  Уламки "..g.shards,C.cyan,75)
    for i=1,4 do
        local x=30+(i-1)*190
        local o=g.shopOffers[i]
        if o then
            local accent=tiers[o.rarity] or C.edge
            local enabled,label=purchase(o,p,g)
            S.panel(x,180,170,240,accent,o.sold)
            S.text(rarity[o.rarity] or "",x+6,186,158,20,12,accent)
            S.icon(o.item.id,x+85,229,21,kinds[o.kind] or accent)
            S.text(o.item.name,x+8,253,154,34,17,C.text)
            S.text(rankText(o,p),x+8,289,154,20,12,C.gold)
            S.text(o.item.desc,x+10,312,150,52,15,C.muted)
            if not Input.mobile and enabled then label="["..i.."] "..label end
            S.button(label,x+8,370,154,40,enabled and C.green or accent,enabled,enabled)
        else
            S.panel(x,180,170,240,C.edge,true)
            S.text("НЕМАЄ МОДУЛІВ",x+10,255,150,60,13,C.muted)
        end
    end
    local cost=Shop.rerollCost(g)
    S.button(shortcut("ОНОВИТИ","Q").." · "..cost,70,455,280,60,C.violet,g.shards>=cost,false)
    S.button(shortcut("НАСТУПНА ХВИЛЯ","ENTER"),450,455,280,60,C.green,true,true)
end
local function levelup(p,g)
    S.overlay()
    local title=g.choiceType=="mastery" and "МАЙСТЕРНІСТЬ ВЕТЕРАНА" or "НОВИЙ РІВЕНЬ "..p.level
    S.header(title,"Оберіть покращення",C.gold,100)
    for i,o in ipairs(g.choices) do
        local x=110+(i-1)*200
        local ranks=o.category=="mastery" and p.masteryRanks or p.upgradeRanks
        local n=(ranks[o.id] or 0)+1
        local accent=o.category=="mastery" and C.gold or C.cyan
        S.panel(x,200,180,220,accent)
        S.icon(o.id,x+90,236,23,accent)
        S.text(o.name,x+10,264,160,39,17,C.text)
        S.text("Ранг "..n.."/"..(o.maxRank or "∞"),x+10,304,160,19,12,C.gold)
        S.text(o.desc,x+12,324,156,55,15,C.muted)
        S.button(Input.mobile and "ОБРАТИ" or "ОБРАТИ ["..i.."]",x+12,383,156,27,accent,true,false)
    end
end
local function gameover(p,g)
    S.overlay()
    S.panel(205,100,390,410,C.coral)
    S.seal(400,158,34,C.coral)
    S.text("ВИ ЗАГИНУЛИ",220,200,360,48,26,C.coral)
    S.text("Рівень "..p.level.."  ·  Хвиля "..g.wave.."  ·  Очки "..g.score,220,255,360,32,15,C.text)
    S.button(shortcut("ГРАТИ ЗНОВУ","R"),290,305,220,60,C.cyan,true,true)
    S.button(shortcut("ГОЛОВНЕ МЕНЮ","M"),290,380,220,60,C.violet,true,false)
    S.button(Balance:label(),290,450,220,42,C.gold,Balance:hasReport(),false)
end
function UI:draw()
    self.hudCanvas,self.hudText=nil,nil
    if ctx.benchmark and ctx.benchmark.open then return self:drawLegacy() end
    local p,g=ctx.player,ctx.game
    love.graphics.push("all")
    if g.state=="reward" then reward(p,g)
    elseif g.state=="shop" then shop(p,g)
    elseif g.state=="levelup" then levelup(p,g)
    elseif g.state=="gameover" then gameover(p,g)
    else hud(p,g) end
    love.graphics.pop()
end
return UI
