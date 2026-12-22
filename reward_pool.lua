local Weapons=require("weapons")
local Relics=require("relics")
local Reward={}
local support={
    {id="repair",name="Core Repair",desc="Відновити 30 HP.",apply=function(p,g) p.hp=math.min(p.maxHp,p.hp+30) end},
    {id="shards",name="Astral Cache",desc="+15 астральних уламків.",apply=function(p,g) g.shards=g.shards+15 end}
}
local function pick(pool,ranks,kind)
    local available={}
    for _,item in ipairs(pool) do
        if not ranks or (ranks[item.id] or 0)<item.maxRank then available[#available+1]=item end
    end
    if #available==0 then return nil end
    return {item=available[math.random(#available)],kind=kind}
end
function Reward.roll(p)
    local offers={}
    local w=pick(Weapons,p.weaponRanks,"weapon")
    local r=pick(Relics,p.relicRanks,"relic")
    if w then offers[#offers+1]=w end
    if r then offers[#offers+1]=r end
    offers[#offers+1]=pick(support,nil,"support")
    return offers
end
function Reward.apply(offer,p,g)
    if not offer then return false end
    local item=offer.item
    local ranks=offer.kind=="weapon" and p.weaponRanks or offer.kind=="relic" and p.relicRanks
    if ranks then
        local rank=ranks[item.id] or 0
        if rank>=item.maxRank then return false end
        ranks[item.id]=rank+1
    end
    if item.apply then item.apply(p,g) end
    return true
end
return Reward
