-- V1.1A: original cached raster atlas + Cathedral Flesh Nexus.
local Art=require("astral_art")
local V={detail=true,canvas=nil,atlas=nil,quads={}}
local function bake(w,h,paint)
    local g=love.graphics
    local ok,c=pcall(g.newCanvas,w,h)
    if not ok or not c then return nil end
    local old=g.getCanvas()
    g.push("all")
    g.origin()
    g.setCanvas(c)
    g.setBlendMode("alpha","alphamultiply")
    g.clear(0,0,0,0)
    local painted,err=pcall(paint,g)
    if old then g.setCanvas(old) else g.setCanvas() end
    g.pop()
    if not painted then
        print("MeteorClad art fallback: "..tostring(err))
        return nil
    end
    return c
end
function V:load()
    local ok,setting=pcall(love.filesystem.read,"visual-detail.txt")
    self.detail=not (ok and setting=="low")
    self.canvas=bake(800,600,Art.paintFloor)
    self.atlas=bake(Art.width,Art.height,Art.paintAtlas)
    self.quads={}
    if self.atlas then
        self.atlas:setFilter("linear","linear")
        for name,index in pairs(Art.index) do
            self.quads[name]=love.graphics.newQuad(index*Art.cell,0,Art.cell,Art.cell,Art.width,Art.height)
        end
    end
end
function V:toggle()
    self.detail=not self.detail
    pcall(love.filesystem.write,"visual-detail.txt",self.detail and "standard" or "low")
end
function V:background()
    local g=love.graphics
    if self.canvas and self.detail then
        local mode,alpha=g.getBlendMode()
        g.setBlendMode("alpha","premultiplied")
        g.setColor(1,1,1,1)
        g.draw(self.canvas)
        g.setBlendMode(mode,alpha)
    else
        g.setColor(0.035,0.045,0.085)
        g.rectangle("fill",0,0,800,600)
    end
end
function V:hasSprites()
    return self.atlas~=nil
end
local function sprite(self,name,x,y,r,angle)
    local g=love.graphics
    local quad=self.quads[name]
    if not self.atlas or not quad then return false end
    local mode,alpha=g.getBlendMode()
    g.setBlendMode("alpha","premultiplied")
    g.setColor(1,1,1,1)
    local scale=r/43
    g.draw(self.atlas,quad,x,y,angle or 0,scale,scale,48,48)
    g.setBlendMode(mode,alpha)
    return true
end
function V:player(p,faceX,faceY)
    local g=love.graphics
    local angle=p.attackAngle or 0
    if p.isDashing then
        angle=math.atan2(p.dashDirY,p.dashDirX)
        g.setColor(0.34,0.84,1,0.45)
        g.circle("fill",p.x,p.y,p.radius+3)
    elseif p.invulnTimer>0 and math.floor(p.invulnTimer*20)%2==0 then
        g.setColor(1,0.3,0.3,0.65)
        g.circle("fill",p.x,p.y,p.radius+3)
    elseif not p.isAttacking and faceX and faceY and (faceX~=0 or faceY~=0) then
        angle=math.atan2(faceY,faceX)
    end
    return sprite(self,"player",p.x,p.y,p.radius,angle)
end
function V:enemy(e,px,py)
    local g=love.graphics
    local angle=0
    if e.type~="shooter" and px and py then
        local dx,dy=px-e.x,py-e.y
        if dx~=0 or dy~=0 then angle=math.atan2(dy,dx) end
    end
    if not sprite(self,e.type,e.x,e.y,e.radius,angle) then
        g.setColor(e.hitFlash>0 and {1,1,1} or e.color)
        g.circle("fill",e.x,e.y,e.radius)
    end
    if e.hitFlash>0 then
        g.setColor(1,0.88,0.82,0.8)
        local old=g.getLineWidth()
        g.setLineWidth(1.5)
        g.circle("line",e.x,e.y,e.radius)
        g.setLineWidth(old)
    end
end
return V
