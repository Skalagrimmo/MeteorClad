-- Headless UI contract: original touch rectangles, all states and text boxes.
local G={}
local current
local stack={}
local fontCount=0
local draws=0
local seen={}
local function font(size)
    local F={}
    function F:getHeight() return math.ceil(size*1.36) end
    function F:getWidth(str)
        -- UTF-8 leading bytes only; conservative approximate glyph widths.
        local _,n=str:gsub("[^\128-\191]","")
        return n*size*0.57
    end
    function F:getWrap(str,w)
        local lines,line={},""
        for word in str:gmatch("%S+") do
            local s=line=="" and word or line.." "..word
            if self:getWidth(s)>w and line~="" then lines[#lines+1]=line; line=word
            else line=s end
        end
        lines[#lines+1]=line
        return w,lines
    end
    return F
end
current=font(12)
function G.getFont() return current end
function G.setFont(f) assert(f); current=f end
function G.newFont(_,n) fontCount=fontCount+1; return font(n) end
function G.push() stack[#stack+1]=current end
function G.pop() assert(#stack>0); current=table.remove(stack) end
function G.printf(s,x,y,w,align)
    assert(type(s)=="string" and x>=0 and y>=0 and x+w<=800.1 and y<=600)
    draws=draws+1
    seen[s]=true
end
function G.print() end
for _,n in ipairs({"setColor","rectangle","polygon","line","circle","arc","translate","scale","rotate","setLineWidth"}) do G[n]=function() end end
love={graphics=G}
local Skin=require("astral_ui")
local Menu=require("menu")
local UI=require("ui")
local Input=require("input")
local Weapons=require("weapons")
local Relics=require("relics")
local Upgrades=require("upgrades")
local Masteries=require("masteries")
local Shop=require("shop")
Skin:load(); Menu:load()
local initial=fontCount
local original=Skin.text
Skin.text=function(str,x,y,w,h,size,c,a)
    assert(x>=0 and y>=0 and x+w<=800.1 and y+h<=600.1,"text bounds: "..tostring(str))
    local used=original(str,x,y,w,h,size,c,a)
    assert(used<=h,"text height: "..tostring(str).." "..used.."/"..h)
    return used
end
Menu:draw("menu"); Menu:draw("settings")
assert(Menu:action("menu",250,220)=="start" and Menu:action("menu",550,280)=="start")
assert(Menu:action("menu",400,294)=="settings" and Menu:action("menu",400,368)=="benchmark")
assert(Menu:action("menu",400,442)=="quit" and Menu:action("menu",400,288)==nil)
assert(Menu:action("settings",400,235)=="toggle" and Menu:action("settings",400,456)=="menu")
local p={hp=15,maxHp=999,level=99,xp=9999,xpToNext=99999,damage=99999,
    weaponRanks={},relicRanks={},upgradeRanks={},masteryRanks={},
    dashCooldownTimer=0.6,dashCooldown=1,whirlwindTimer=0,whirlwindCooldown=4.5,
    attackTimer=0.12,attackCooldown=0.35}
for _,w in ipairs(Weapons) do p.weaponRanks[w.id]=2 end
local g={state="playing",wave=9999,score=999999,shards=99999,waveTimer=1,shopRolls=2,rerolled=false}
UI:bind({player=p,game=g,utils=require("utils"),config=require("config"),enemies={list={}}})
Input.mobile=true
UI:draw(); Input:draw(p)
Input.mobile=false; UI:draw()
g.state="reward"; g.rewardOffers={}
for _,r in ipairs(Relics) do
    g.rewardOffers={{kind="weapon",item=Weapons[3]},{kind="relic",item=r},
        {kind="support",item={id="shards",name="Astral Cache",desc="+15 астральних уламків."}}}
    UI:draw()
end
g.rewardOffers={{kind="support",item={id="repair",name="Core Repair",desc="Відновити 30 HP."}}}
g.rerolled=true; UI:draw()
g.state="shop"; g.shards=0
for _,w in ipairs(Weapons) do
    g.shopOffers={[1]={item=w,rarity="rare",kind="weapon",price=18},
        [2]={item=Relics[7],rarity="anomaly",kind="relic",price=18},
        [3]={item=Relics[3],rarity="rare",kind="relic",price=18,sold=true},
        [4]= {item={id="shop_repair",name="Core Repair",desc="Відновити до 30 HP."},rarity="common",kind="support",price=6}}
    UI:draw()
    p.hp=p.maxHp; g.shards=999; UI:draw()
    p.hp=15; g.shards=0
end
assert(seen["БРАК УЛАМКІВ · 18"] and seen["HP ПОВНЕ · 6"] and seen["ПРИДБАНО"])
g.shopOffers=Shop.roll(p,4); UI:draw()
g.shopOffers={[4]=g.shopOffers[4]}; UI:draw()
g.state="levelup"
for _,u in ipairs(Upgrades) do g.choices={u,Upgrades[1],Upgrades[2]}; UI:draw() end
g.choiceType="mastery"; g.choices=Masteries; UI:draw()
g.state="gameover"; UI:draw()
assert(fontCount==initial and #stack==0 and draws>100,"fonts must be cached; drawing stack must balance")
print("Astral UI states, cached fonts, text bounds and menu input tests passed")
