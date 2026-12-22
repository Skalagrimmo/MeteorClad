local Weapons=require("weapons")
local Audio=require("audio")
local Balance=require("balance_log")
local Arsenal={}
local function target(p,enemies,range)
    local best,dist=nil,range*range
    for _,e in ipairs(enemies.list) do
        if e.hp>0 then
            local dx,dy=e.x-p.x,e.y-p.y
            local d=dx*dx+dy*dy
            if d<=dist then best,dist=e,d end
        end
    end
    return best
end
function Arsenal.update(p,ctx,dt)
    local eclipse=p.relicRanks.pocket_eclipse or 0
    if eclipse>0 then
        p.eclipseTimer=math.max(0,p.eclipseTimer-dt)
        p.eclipseCooldown=p.eclipseCooldown-dt
        if p.eclipseCooldown<=0 then
            p.eclipseCooldown=6
            p.eclipseTimer=2
        end
    end
    p.gravityFX=math.max(0,p.gravityFX-dt)
    for _,w in ipairs(Weapons) do
        local rank=p.weaponRanks[w.id] or 0
        if w.interval and rank>0 then
            local timer=math.max(0,(p.weaponTimers[w.id] or 0)-dt)
            if timer==0 then
                local e=target(p,ctx.enemies,w.range)
                if e then
                    local damage=math.floor(w.damage*(1+0.35*(rank-1)))
                    if w.gravity then
                        Balance:use(ctx,w.id)
                        local cx,cy=e.x,e.y
                        for _,other in ipairs(ctx.enemies.list) do
                            local dx,dy=cx-other.x,cy-other.y
                            local d=math.sqrt(dx*dx+dy*dy)
                            if other.hp>0 and d<=85+other.radius then
                                Balance:damage(ctx,w.id,other.hp,damage)
                                other.hp=other.hp-damage
                                other.hitFlash=0.12
                                if d>0 then
                                    local pull=math.min(d,32*other.knockbackResist)
                                    other.x=other.x+dx/d*pull
                                    other.y=other.y+dy/d*pull
                                end
                            end
                        end
                        p.gravityX,p.gravityY,p.gravityFX=cx,cy,0.28
                        Audio:emit(ctx,"fang")
                    else
                        ctx.projectiles:spawn(p.x,p.y,math.atan2(e.y-p.y,e.x-p.x),w.speed,damage,"player",w.splash or 0,w.id)
                    end
                    timer=w.interval/(1+0.12*(rank-1))
                end
            end
            p.weaponTimers[w.id]=timer
        end
    end
    local eye=p.relicRanks.false_eye or 0
    if eye>0 then
        p.eyeTimer=math.max(0,p.eyeTimer-dt)
        if p.eyeTimer==0 then
            local e=target(p,ctx.enemies,380)
            if e then
                ctx.projectiles:spawn(p.x,p.y,math.atan2(e.y-p.y,e.x-p.x),340,6+4*eye,"player",0,"false_eye")
                p.eyeTimer=3
            end
        end
    end
end
function Arsenal.draw(p)
    if p.eclipseTimer>0 then
        love.graphics.setColor(0.48,0.28,0.85,0.24)
        love.graphics.circle("fill",p.x,p.y,140)
        love.graphics.setColor(0.65,0.5,1,0.65)
        love.graphics.circle("line",p.x,p.y,140)
    end
    if p.gravityFX>0 then
        love.graphics.setColor(0.7,0.3,1,p.gravityFX/0.28)
        love.graphics.circle("line",p.gravityX,p.gravityY,85)
        love.graphics.circle("line",p.gravityX,p.gravityY,45)
    end
end
return Arsenal
