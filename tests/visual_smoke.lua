-- Headless contract test for the cached atlas; this is not a GPU/rendering test.
local stack,draws,allocations,shapes=0,0,0,0
local active=nil
local mode,alpha="alpha","alphamultiply"
local currentLineWidth=1
local setting="standard"
local failCanvas=false
local g={}
local function shape() shapes=shapes+1 end
g.newCanvas=function(w,h)
    allocations=allocations+1
    if failCanvas then error("mock allocation failure") end
    return {w=w,h=h,setFilter=function() end}
end
g.newQuad=function(x,y,w,h,aw,ah)
    assert(x>=0 and y>=0 and x+w<=aw and y+h<=ah)
    return {x=x,y=y,w=w,h=h}
end
g.push=function() stack=stack+1 end
g.pop=function() stack=stack-1; assert(stack>=0) end
g.origin=function() end
g.getCanvas=function() return active end
g.setCanvas=function(c) active=c end
g.setBlendMode=function(m,a) mode,alpha=m,a end
g.getBlendMode=function() return mode,alpha end
g.getLineWidth=function() return currentLineWidth end
g.setLineWidth=function(w) currentLineWidth=w end
g.clear=function() end
g.setColor=function() end
g.translate=function() end
g.rotate=function() end
g.polygon=shape
g.ellipse=shape
g.circle=shape
g.line=shape
g.rectangle=shape
g.draw=function() draws=draws+1; assert(mode=="alpha" and alpha=="premultiplied") end
love={graphics=g,math={triangulate=function(pts) return {pts} end},
    filesystem={read=function() return setting end,
        write=function(_,s) setting=s end}}
local Visual=require("visual")
Visual:load()
assert(Visual:hasSprites() and Visual.canvas and stack==0 and active==nil)
assert(allocations==2 and shapes>100)
local count=0
for _ in pairs(Visual.quads) do count=count+1 end
assert(count==5)
local bakedShapes=shapes
Visual:background()
assert(draws==1 and alpha=="alphamultiply")
Visual:player({x=100,y=100,radius=18,attackAngle=0,invulnTimer=0},1,0)
for _,id in ipairs({"grunt","rusher","tank","shooter"}) do
    Visual:enemy({type=id,x=30,y=30,radius=15,hitFlash=0,color={1,0,0}},100,100)
end
assert(shapes==bakedShapes and draws==6 and allocations==2,"ordinary sprites should use one cached draw each")
Visual:toggle()
assert(setting=="low" and not Visual.detail)
Visual:background()
assert(draws==6)
Visual:enemy({type="rusher",x=30,y=30,radius=12,hitFlash=0,color={1,0,0}},100,100)
assert(draws==7,"low mode retains distinct sprites")
Visual:load()
assert(not Visual.detail and Visual:hasSprites())
failCanvas=true
Visual:load()
assert(not Visual:hasSprites() and not Visual.canvas and stack==0 and active==nil)
Visual:background()
Visual:enemy({type="unknown",x=1,y=1,radius=12,hitFlash=0,color={1,0,0}},100,100)
print("Astral atlas, low mode, and allocation fallback smoke tests passed")
