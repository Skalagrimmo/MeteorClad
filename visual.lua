-- Cached static scenery, bounded decorative work, no shaders.
local V={detail=true,canvas=nil}
function V:load()
    local ok,setting=pcall(love.filesystem.read,"visual-detail.txt")
    if ok and setting=="low" then self.detail=false end
    local okCanvas,c=pcall(love.graphics.newCanvas,800,600)
    if not okCanvas then return end
    self.canvas=c
    love.graphics.push("all")
    love.graphics.setCanvas(c)
    love.graphics.clear(0.025,0.034,0.075,1)
    for i=1,10 do
        local k=11-i
        love.graphics.setColor(0.035+0.008*i,0.04+0.005*i,0.10+0.007*i,1)
        love.graphics.ellipse("fill",400,300,45*k,32*k)
    end
    for i=1,95 do
        local x=(i*173+41)%800
        local y=(i*i*37+11)%600
        love.graphics.setColor(0.35,0.55,0.82,i%5==0 and 0.72 or 0.30)
        love.graphics.circle("fill",x,y,i%7==0 and 1.8 or 0.8)
    end
    love.graphics.setColor(0.19,0.27,0.42,0.38)
    for x=0,800,80 do love.graphics.line(x,0,x,600) end
    for y=0,600,80 do love.graphics.line(0,y,800,y) end
    love.graphics.setColor(0.3,0.43,0.64,0.42)
    love.graphics.ellipse("line",400,300,300,220)
    love.graphics.ellipse("line",400,300,215,155)
    love.graphics.rectangle("line",7,7,786,586,12,12)
    love.graphics.setCanvas()
    love.graphics.pop()
end
function V:toggle()
    self.detail=not self.detail
    pcall(love.filesystem.write,"visual-detail.txt",self.detail and "standard" or "low")
end
function V:background()
    love.graphics.setColor(1,1,1)
    if self.canvas and self.detail then love.graphics.draw(self.canvas)
    else love.graphics.setColor(0.035,0.045,0.085); love.graphics.rectangle("fill",0,0,800,600) end
end
function V:player(p)
    local g=love.graphics
    g.push("all")
    g.translate(p.x,p.y)
    g.rotate(p.attackAngle or 0)
    g.setColor(0.22,0.65,1,0.3); g.circle("fill",0,0,24)
    g.setColor(0.52,0.8,1); g.polygon("fill",23,0,-11,-15,-6,0,-11,15)
    g.setColor(0.08,0.13,0.24); g.polygon("fill",12,0,-7,-8,-4,0,-7,8)
    g.setColor(0.78,0.94,1); g.circle("fill",0,0,5)
    g.pop()
end
function V:enemy(e)
    local g=love.graphics
    local x,y,r=e.x,e.y,e.radius
    g.setColor(e.hitFlash>0 and {1,1,1} or e.color)
    if e.type=="tank" then
        g.rectangle("fill",x-r*0.8,y-r*0.8,r*1.6,r*1.6,5,5)
    elseif e.type=="rusher" then
        g.polygon("fill",x,y-r,x+r,y,x,y+r,x-r,y)
    elseif e.type=="shooter" then
        g.circle("line",x,y,r,12); g.circle("fill",x,y,r*0.62,8)
    else
        g.circle("fill",x,y,r,6)
    end
    g.setColor(0.07,0.08,0.15); g.circle("fill",x,y,r*0.42,8)
    g.setColor(0.98,0.65,0.85); g.circle("fill",x,y,r*0.17,6)
end
return V
