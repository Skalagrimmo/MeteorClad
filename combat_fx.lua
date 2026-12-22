-- V1.1B. Cosmetic combat signals only: no gameplay RNG, physics or damage.
local Visual=require("visual")
local F={loaded=false,atlas=nil,quads={},particles={},rings={},clock=0,particleHead=0,ringHead=0}
local pi=math.pi
local palette={
    death={0.91,0.47,0.65}, hurt={1,0.37,0.40}, reflect={0.97,0.86,0.48},
    bloom={0.52,0.65,1}, impact={0.48,0.92,1}, pickup={0.40,1,0.65}
}
local ids={enemy=0,orbit_needler=1,nebula_bloom=2,false_eye=3,reflect=4,xp=5,spark=6}
local function clamp(x) return math.max(0,math.min(1,x)) end
local function color(g,c,a) g.setColor(c[1],c[2],c[3],a or 1) end
local function disk(g,c,x,y,r,a) color(g,c,a); g.circle("fill",x,y,r,24) end
local function ring(g,c,x,y,r,w,a)
    color(g,c,a); g.setLineWidth(w); g.circle("line",x,y,r,48)
end
local function seal(g,c,x,y,r,angle,a)
    color(g,c,a); g.setLineWidth(1.4)
    local pts={}
    for n=0,6 do
        local t=angle+n*pi/3
        pts[#pts+1]=x+r*math.cos(t); pts[#pts+1]=y+r*math.sin(t)
    end
    g.line(pts)
end
local function diamond(g,c,x,y,rx,ry,a)
    color(g,c,a); g.polygon("fill",x-rx,y,x,y-ry,x+rx,y,x,y+ry)
end
local function paint(g)
    local white={1,0.97,0.91}
    local warm={1,0.28,0.51}
    local cyan={0.35,0.95,1}
    local violet={0.65,0.57,1}
    local gold={1,0.83,0.39}
    local green={0.35,1,0.68}
    local function at(id) return ids[id]*32+16,16 end
    local x,y=at("enemy")
    disk(g,warm,x,y,15,0.27)
    diamond(g,warm,x,y,13,13)
    diamond(g,{0.29,0.04,0.16},x,y,9,9)
    disk(g,warm,x,y,6); disk(g,white,x,y,3.4)
    x,y=at("orbit_needler")
    diamond(g,cyan,x,y,15,6,0.33)
    diamond(g,cyan,x,y,14,4.8)
    diamond(g,white,x+1,y,10,2.1)
    x,y=at("nebula_bloom")
    disk(g,violet,x,y,15,0.30)
    for i=0,5 do
        local t=pi*i/3
        disk(g,violet,x+7*math.cos(t),y+7*math.sin(t),5.9,0.85)
    end
    ring(g,cyan,x,y,10,1.6,0.92)
    disk(g,cyan,x,y,5); disk(g,white,x,y,2.6)
    x,y=at("false_eye")
    diamond(g,gold,x,y,14,9,0.95)
    disk(g,{0.22,0.12,0.20},x,y,7)
    disk(g,gold,x,y,4.8); disk(g,white,x,y,2)
    x,y=at("reflect")
    diamond(g,cyan,x,y,15,10,0.44)
    diamond(g,gold,x,y,12,10)
    diamond(g,cyan,x,y,8,6)
    disk(g,white,x,y,3.2)
    x,y=at("xp")
    diamond(g,green,x,y,10,14,0.22)
    diamond(g,green,x,y,8,12)
    color(g,{0.12,0.48,0.45}); g.polygon("fill",x,y-12,x+8,y,x,y+12)
    diamond(g,white,x,y,3,6,0.93)
    x,y=at("spark")
    disk(g,{1,1,1},x,y,14,0.12)
    disk(g,{1,1,1},x,y,9,0.33)
    disk(g,{1,1,1},x,y,4.5)
end
function F:load()
    self.loaded=true
    self.atlas=nil
    self.batches={}
    self.quads={}
    for i=1,128 do self.particles[i]={life=0} end
    for i=1,12 do self.rings[i]={life=0} end
    self:clear()
    local g=love.graphics
    local ok,c=pcall(g.newCanvas,256,32)
    if not ok or not c then return end
    local old=g.getCanvas()
    g.push("all")
    g.origin(); g.setCanvas(c); g.setBlendMode("alpha","alphamultiply"); g.clear(0,0,0,0)
    local painted,err=pcall(paint,g)
    if old then g.setCanvas(old) else g.setCanvas() end
    g.pop()
    if not painted then print("Combat atlas fallback: "..tostring(err)); return end
    local success,why=pcall(function()
        c:setFilter("linear","linear")
        for name,index in pairs(ids) do
            self.quads[name]=g.newQuad(index*32,0,32,32,256,32)
        end
        self.batches.projectiles=g.newSpriteBatch(c,128,"stream")
        self.batches.loot=g.newSpriteBatch(c,128,"stream")
        self.batches.particles=g.newSpriteBatch(c,128,"stream")
    end)
    if not success then
        self.batches={}; self.quads={}
        print("Combat batch fallback: "..tostring(why)); return
    end
    self.atlas=c
end
function F:active(ctx)
    return self.loaded and not (ctx and ctx.benchmark and ctx.benchmark.open)
end
function F:clear()
    for _,p in ipairs(self.particles) do p.life=0 end
    for _,r in ipairs(self.rings) do r.life=0 end
    self.clock,self.particleHead,self.ringHead=0,0,0
end
function F:limits()
    if Visual.detail then return 128,12 end
    return 32,4
end
function F:emit(ctx,kind,x,y,radius)
    if not self:active(ctx) then return end
    local c=palette[kind]
    if not c then return end
    local maxP,maxR=self:limits()
    local count=Visual.detail and 7 or 2
    if kind=="pickup" or kind=="impact" then count=Visual.detail and 3 or 1 end
    if kind=="bloom" then count=Visual.detail and 12 or 3 end
    local lifetime=kind=="bloom" and 0.34 or 0.22
    local pulseRadius=radius or (kind=="death" and 25 or 15)
    self.ringHead=self.ringHead%maxR+1
    local r=self.rings[self.ringHead]
    r.x,r.y,r.kind,r.c,r.radius,r.life,r.total=x,y,kind,c,pulseRadius,lifetime,lifetime
    -- Deterministic angles, never consume math.random used by wave/shop logic.
    for i=1,count do
        self.particleHead=self.particleHead%maxP+1
        local p=self.particles[self.particleHead]
        local a=(self.particleHead*2.399963+i*0.51)% (2*pi)
        local speed=55+(i%4)*23
        if kind=="bloom" then speed=math.min(150,pulseRadius*2) end
        p.x,p.y,p.vx,p.vy=x,y,math.cos(a)*speed,math.sin(a)*speed
        p.life,p.total,p.c,p.size=lifetime,lifetime,c,2.1+(i%3)*0.7
    end
end
function F:update(dt)
    if not self.loaded then return end
    self.clock=(self.clock+dt)%1000
    for _,p in ipairs(self.particles) do
        if p.life>0 then
            p.life=math.max(0,p.life-dt)
            p.x,p.y=p.x+p.vx*dt,p.y+p.vy*dt
        end
    end
    for _,r in ipairs(self.rings) do
        if r.life>0 then r.life=math.max(0,r.life-dt) end
    end
end
local function drawBatch(batch)
    local g=love.graphics
    if batch:getCount()==0 then return end
    local mode,alpha=g.getBlendMode()
    g.setBlendMode("alpha","premultiplied"); g.setColor(1,1,1,1); g.draw(batch)
    g.setBlendMode(mode,alpha)
end
function F:drawProjectiles(ctx,list)
    if not self:active(ctx) or not self.atlas then return false end
    local b=self.batches.projectiles
    b:clear(); b:setColor(1,1,1,1)
    for _,p in ipairs(list) do
        local key=p.owner=="enemy" and "enemy" or p.reflected and "reflect" or p.style or "reflect"
        local q=self.quads[key] or self.quads.reflect
        local angle=math.atan2(p.vy,p.vx)
        local scale=p.radius/13
        b:add(q,p.x,p.y,angle,scale,scale,16,16)
    end
    drawBatch(b)
    return true
end
function F:drawLoot(ctx,list)
    if not self:active(ctx) or not self.atlas then return false end
    local b=self.batches.loot
    b:clear(); b:setColor(1,1,1,1)
    for _,p in ipairs(list) do
        local scale=p.radius/10
        b:add(self.quads.xp,p.x,p.y,0,scale,scale,16,16)
    end
    drawBatch(b)
    return true
end
function F:drawWorld()
    if not self.loaded then return end
    local g=love.graphics
    local old=g.getLineWidth()
    local maxP,maxR=self:limits()
    for i=1,maxR do
        local r=self.rings[i]
        if r.life>0 then
            local a=clamp(r.life/r.total)
            local progress=1-a
            local size=math.max(2,r.radius*(0.25+0.75*progress))
            if r.kind=="bloom" then
                -- Full outer range remains visible at the strike centre.
                ring(g,r.c,r.x,r.y,r.radius,1.7,0.65*a)
                ring(g,r.c,r.x,r.y,size,2.5,0.75*a)
                if Visual.detail then
                    for n=0,5 do
                        local t=n*pi/3+self.clock
                        ring(g,r.c,r.x+size*0.48*math.cos(t),r.y+size*0.48*math.sin(t),size*0.36,1.3,a*0.47)
                    end
                end
            else
                ring(g,r.c,r.x,r.y,size,1.7,a*0.75)
                if r.kind=="reflect" then seal(g,r.c,r.x,r.y,size*0.75,self.clock*2,a*0.85) end
            end
        end
    end
    g.setLineWidth(old)
    if not self.atlas then return end
    local b=self.batches.particles; b:clear()
    for i=1,maxP do
        local p=self.particles[i]
        if p.life>0 then
            local a=clamp(p.life/p.total)
            b:setColor(p.c[1]*a,p.c[2]*a,p.c[3]*a,a)
            local scale=p.size/7
            b:add(self.quads.spark,p.x,p.y,0,scale,scale,16,16)
        end
    end
    drawBatch(b)
end
local cold={0.35,0.89,1}
local purple={0.65,0.49,1}
local pale={0.93,0.98,1}
local gold={0.98,0.83,0.48}
function F:drawPlayerBack(p)
    local g=love.graphics
    local old=g.getLineWidth()
    if p.eclipseTimer>0 then
        disk(g,purple,p.x,p.y,140,0.045)
        ring(g,purple,p.x,p.y,140,2,0.47)
        if Visual.detail then seal(g,purple,p.x,p.y,137,self.clock*0.3,0.29) end
    end
    if p.gravityFX>0 then
        local a=clamp(p.gravityFX/0.28)
        disk(g,{0.06,0.025,0.12},p.gravityX,p.gravityY,31,a*0.63)
        ring(g,purple,p.gravityX,p.gravityY,85,2,a*0.70)
        ring(g,purple,p.gravityX,p.gravityY,25+45*a,2.1,a)
        if Visual.detail then
            for i=0,4 do
                local t=i*2*pi/5+self.clock*3
                local x,y=p.gravityX+78*a*math.cos(t),p.gravityY+78*a*math.sin(t)
                color(g,purple,a*0.72); g.setLineWidth(1.7); g.line(x,y,p.gravityX,p.gravityY)
            end
        end
        ring(g,pale,p.gravityX,p.gravityY,16,1.4,a*0.8)
    end
    if p.isWhirlwinding then
        local a=clamp(p.whirlwindAnimTimer/p.whirlwindDuration)
        local range=p.whirlwindRange
        ring(g,cold,p.x,p.y,range,3,a*0.85)
        ring(g,pale,p.x,p.y,math.max(8,range*(1-0.7*a)),2,a*0.9)
        if Visual.detail then
            local petals=8
            local t=self.clock*1.2
            for i=0,petals-1 do
                local angle=t+i*2*pi/petals
                ring(g,cold,p.x+0.53*range*math.cos(angle),p.y+0.53*range*math.sin(angle),
                    0.42*range,1.4,a*0.5)
            end
            seal(g,gold,p.x,p.y,range*0.94,t,a*0.8)
        end
    end
    if p.isDashing then
        local len=math.min(43,math.max(8,(p.dashDuration-p.dashTimer)*p.dashSpeed))
        local dx,dy=p.dashDirX,p.dashDirY
        color(g,cold,0.48); g.setLineWidth(6)
        g.line(p.x,p.y,p.x-dx*len,p.y-dy*len)
        color(g,pale,0.85); g.setLineWidth(1.7)
        g.line(p.x,p.y,p.x-dx*len,p.y-dy*len)
        if Visual.detail then
            for i=1,3 do ring(g,cold,p.x-dx*len*i/3,p.y-dy*len*i/3,p.radius*(1-i*0.15),1.6,0.42/i) end
        end
    end
    g.setLineWidth(old)
end
function F:drawModules(p)
    local g=love.graphics
    local w=p.weaponRanks
    local old=g.getLineWidth()
    -- Distinct orbit seals identify equipped automatic modules; simulation is unchanged.
    local function node(id,c,angle,rank)
        if rank==0 then return end
        local x,y=p.x+26*math.cos(angle),p.y+26*math.sin(angle)
        if id=="nebula_bloom" then ring(g,c,x,y,4.8,1.45,0.95); disk(g,c,x,y,2.4)
        elseif id=="singularity_fang" then ring(g,c,x,y,4.5,1.9,0.93); disk(g,{0.08,0.05,0.15},x,y,2.8)
        else diamond(g,c,x,y,4.7,3.5) end
        if Visual.detail then
            for i=1,rank do disk(g,pale,x+(i-(rank+1)/2)*3,y+6,0.9) end
        end
    end
    local a=self.clock*0.8
    node("orbit_needler",cold,a,w.orbit_needler or 0)
    node("nebula_bloom",purple,a+2*pi/3,w.nebula_bloom or 0)
    node("singularity_fang",gold,a+4*pi/3,w.singularity_fang or 0)
    g.setLineWidth(old)
end
function F:drawAttack(p)
    if not p.isAttacking then return end
    local g=love.graphics
    local old=g.getLineWidth()
    local a=clamp(p.attackAnimTimer/p.attackDuration)
    local lo,hi=p.attackAngle-p.attackArc,p.attackAngle+p.attackArc
    -- Open arcs are at the true mechanical range; no replacement hitbox.
    color(g,cold,0.10*a); g.arc("fill",p.x,p.y,p.attackRange,lo,hi,24)
    color(g,cold,0.75*a); g.setLineWidth(5)
    g.arc("line","open",p.x,p.y,p.attackRange,lo,hi,24)
    color(g,pale,0.98*a); g.setLineWidth(1.8)
    g.arc("line","open",p.x,p.y,p.attackRange,lo,hi,24)
    if Visual.detail then
        color(g,purple,0.64*a); g.setLineWidth(2)
        g.arc("line","open",p.x,p.y,p.attackRange*0.79,lo+0.09,hi-0.09,18)
        local q=lo+(hi-lo)*(1-a)
        color(g,gold,0.9*a); g.setLineWidth(2)
        g.arc("line","open",p.x,p.y,p.attackRange,math.max(lo,q-0.18),math.min(hi,q+0.18),6)
    end
    g.setLineWidth(old)
end
return F
