-- Headless tests; run from repository root with lua5.1 tests/mobile_smoke.lua.
local keys = {}
love = {keyboard={isDown=function(...)
    for _,k in ipairs({...}) do if keys[k] then return true end end
    return false
end},mouse={getPosition=function() return 800,300 end}}
local View=require("viewport")
local Input=require("input")
local function near(a,b) assert(math.abs(a-b)<1e-6, tostring(a).." != "..tostring(b)) end
View:resize(1600,900)
near(View.scale,1.5); near(View.x,200); near(View.y,0)
local x,y=View:toWorld(800,450); near(x,400); near(y,300)
assert(not View:contains(View:toWorld(0,0)))
View:resize(800,600)
keys.w=true; keys.d=true
x,y=Input:getMove(); near(x,1/math.sqrt(2)); near(y,-1/math.sqrt(2))
keys={}
Input.mobile=true
local p={x=400,y=300,attack=function(self,x,y) self.tx,self.ty=x,y end,
    dash=function(self) self.dx,self.dy=Input:dashDirection(self.x,self.y) end,
    whirlwind=function(self) self.whirled=true end}
local enemies={list={{x=460,y=300},{x=600,y=400}}}
assert(Input:pressed("left",110,475,p))
Input:moved("left",186,475)
x,y=Input:getMove(); near(x,1); near(y,0)
assert(Input:pressed("right",700,449,p))
Input:released("right",700,449,p,enemies,true)
near(p.tx,460); near(p.ty,300)
x,y=Input:getMove(); near(x,1); near(y,0)
Input:pressed("aim",700,449,p); Input:moved("aim",700,400)
Input:released("aim",700,400,p,enemies,true)
near(p.tx,400); near(p.ty,299)
Input:pressed("dash",578,500,p); near(p.dx,1); near(p.dy,0)
Input:pressed("whirl",705,329,p); assert(p.whirled)
Input:released("left",186,475,p,enemies,true)
x,y=Input:getMove(); near(x,0); near(y,0)
Input:pressed("cancel",700,449,p); Input:reset()
p.tx=nil; Input:released("cancel",700,449,p,enemies,true); assert(p.tx==nil)
assert(Input:pressed("pause",758,116,p)=="pause")
Input.mobile=false; x,y=Input:dashDirection(400,300); near(x,1); near(y,0)
print("Mobile viewport and input smoke tests passed")
