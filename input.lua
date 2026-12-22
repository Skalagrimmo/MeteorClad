-- Unified keyboard and multitouch input. All positions are logical arena coordinates.
local View = require("viewport")
local Skin = require("astral_ui")
local Input = { mobile = false, moveX = 0, moveY = 0, faceX = 1, faceY = 0 }
local controls = {
    move = {x = 110, y = 475, r = 76},
    attack = {x = 700, y = 449, r = 54},
    dash = {x = 578, y = 500, r = 42},
    whirl = {x = 705, y = 329, r = 42},
    pause = {x = 758, y = 116, r = 24}
}
local function length(x, y) return math.sqrt(x*x + y*y) end
local function hit(c, x, y) return length(x-c.x, y-c.y) <= c.r end

function Input:reset()
    self.moveId, self.attackId = nil, nil
    self.moveX, self.moveY = 0, 0
    self.aimX, self.aimY = nil, nil
    self.attackDragging = false
end

function Input:getMove()
    if self.mobile and self.moveId ~= nil then
        return self.moveX, self.moveY
    end
    local x, y = 0, 0
    if love.keyboard.isDown("w", "up") then y = y - 1 end
    if love.keyboard.isDown("s", "down") then y = y + 1 end
    if love.keyboard.isDown("a", "left") then x = x - 1 end
    if love.keyboard.isDown("d", "right") then x = x + 1 end
    local n = length(x,y)
    if n > 0 then return x/n, y/n end
    return 0,0
end

function Input:rememberDirection(x,y)
    local n = length(x,y)
    if n > 0 then self.faceX, self.faceY = x/n, y/n end
end

function Input:dashDirection(px, py)
    local x,y = self:getMove()
    if x ~= 0 or y ~= 0 then return x,y end
    if self.mobile then return self.faceX,self.faceY end
    local mx,my = love.mouse.getPosition()
    mx,my = View:toWorld(mx,my)
    local n = length(mx-px,my-py)
    if n > 0 then return (mx-px)/n,(my-py)/n end
    return self.faceX,self.faceY
end

function Input:setMove(x,y)
    local c = controls.move
    local dx,dy = x-c.x,y-c.y
    local n = length(dx,dy)
    if n < 10 then self.moveX,self.moveY = 0,0; return end
    local magnitude = math.min(1,(n-10)/(c.r-10))
    self.moveX,self.moveY = dx/n*magnitude,dy/n*magnitude
    self:rememberDirection(dx,dy)
end

function Input:setAim(x,y)
    local c = controls.attack
    local dx,dy = x-c.x,y-c.y
    local n = length(dx,dy)
    if n > 16 then
        self.aimX,self.aimY = dx/n,dy/n
        self.attackDragging = true
    else
        self.aimX,self.aimY = nil,nil
    end
end

function Input:attack(player, enemies)
    local dx,dy = self.aimX,self.aimY
    if not dx then
        local best = math.huge
        for _,e in ipairs(enemies.list) do
            local x,y = e.x-player.x,e.y-player.y
            local d = x*x+y*y
            if d > 0 and d < best then best,dx,dy = d,x,y end
        end
    end
    dx,dy = dx or self.faceX,dy or self.faceY
    self:rememberDirection(dx,dy)
    player:attack(player.x+dx,player.y+dy)
end

function Input:pressed(id,x,y,player)
    if hit(controls.pause,x,y) then return "pause" end
    if hit(controls.move,x,y) then
        if self.moveId == nil then self.moveId=id; self:setMove(x,y) end
    elseif hit(controls.attack,x,y) then
        if self.attackId == nil then
            self.attackId=id
            self.attackDragging=false
            self.aimX,self.aimY=nil,nil
        end
    elseif hit(controls.dash,x,y) then
        player:dash()
    elseif hit(controls.whirl,x,y) then
        player:whirlwind()
    else
        return false
    end
    return true
end

function Input:moved(id,x,y)
    if id == self.moveId then self:setMove(x,y) end
    if id == self.attackId then self:setAim(x,y) end
end

function Input:released(id,x,y,player,enemies,playing)
    if id == self.moveId then self.moveId=nil; self.moveX,self.moveY=0,0 end
    if id == self.attackId then
        if playing then
            if self.attackDragging then self:setAim(x,y) end
            self:attack(player,enemies)
        end
        self.attackId,self.aimX,self.aimY=nil,nil,nil
        self.attackDragging=false
    end
end

-- Draw-only redesign: controls and hit tests above are unchanged.
local function drawButton(c,label,ready,accent)
    local g=love.graphics
    local C=Skin.c
    Skin.color(C.inset,0.69); g.circle("fill",c.x,c.y,c.r)
    Skin.color(accent,0.65); g.setLineWidth(1.5); g.circle("line",c.x,c.y,c.r)
    Skin.color(accent,0.25); g.circle("line",c.x,c.y,c.r-6)
    if ready~=nil then
        local a=math.max(0,math.min(1,ready))
        Skin.color(accent,0.95); g.setLineWidth(3)
        if a>=0.999 then g.circle("line",c.x,c.y,c.r-4)
        elseif a>0 then g.arc("line","open",c.x,c.y,c.r-4,-math.pi/2,-math.pi/2+2*math.pi*a,32) end
    end
    Skin.text(label,c.x-c.r+3,c.y-12,2*c.r-6,24,15,C.text)
end

function Input:draw(p)
    local g=love.graphics
    local C=Skin.c
    g.push("all")
    local c=controls.move
    Skin.color(C.inset,0.56); g.circle("fill",c.x,c.y,c.r)
    Skin.color(C.cyan,0.40); g.setLineWidth(1.5); g.circle("line",c.x,c.y,c.r)
    g.circle("line",c.x,c.y,c.r*0.70)
    for i=0,3 do
        local a=i*math.pi/2
        local dx,dy=math.cos(a),math.sin(a)
        g.line(c.x+dx*(c.r-12),c.y+dy*(c.r-12),c.x+dx*(c.r-3),c.y+dy*(c.r-3))
    end
    local x,y=c.x+self.moveX*c.r*0.7,c.y+self.moveY*c.r*0.7
    Skin.color(C.panel,0.9); g.circle("fill",x,y,27)
    Skin.color(C.cyan,0.75); g.circle("line",x,y,27)
    Skin.color(C.gold,0.65); g.circle("fill",x,y,7)
    drawButton(controls.attack,"УДАР",1-p.attackTimer/math.max(0.01,p.attackCooldown),C.cyan)
    drawButton(controls.dash,"PHASE",1-p.dashCooldownTimer/math.max(0.01,p.dashCooldown),C.cyan)
    drawButton(controls.whirl,"HALO",1-p.whirlwindTimer/math.max(0.01,p.whirlwindCooldown),C.violet)
    drawButton(controls.pause,"II",nil,C.gold)
    if self.attackId ~= nil and self.aimX then
        love.graphics.setColor(1,0.85,0.4,0.9)
        love.graphics.setLineWidth(3)
        love.graphics.line(p.x,p.y,p.x+self.aimX*p.attackRange,p.y+self.aimY*p.attackRange)
    end
    love.graphics.pop()
end

return Input
