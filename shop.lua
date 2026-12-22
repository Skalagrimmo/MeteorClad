local Weapons=require("weapons")
local Relics=require("relics")
local Reward=require("reward_pool")
local Shop={}
local rarity={
    meteor_edge="common",orbit_needler="common",nebula_bloom="rare",singularity_fang="rare",
    star_resin="common",ion_vein="common",static_blood="rare",astral_hooks="common",
    pocket_eclipse="rare",false_eye="rare",fractured_core="anomaly"
}
local costs={common=8,rare=13,anomaly=18}
local repair={id="shop_repair",name="Core Repair",desc="Відновити до 30 HP.",
    apply=function(p) p.hp=math.min(p.maxHp,p.hp+30) end}
function Shop.roll(p,wave)
    local candidates={}
    for _,group in ipairs({{Weapons,p.weaponRanks,"weapon"},{Relics,p.relicRanks,"relic"}}) do
        for _,item in ipairs(group[1]) do
            local rank=group[2][item.id] or 0
            if rank<item.maxRank then
                local tier=rarity[item.id] or "common"
                candidates[#candidates+1]={item=item,kind=group[3],rarity=tier,
                    price=costs[tier]+rank*4+math.floor((wave-1)/4)}
            end
        end
    end
    local offers={}
    for i=1,3 do
        if #candidates==0 then break end
        -- Common offers are more frequent; rare/anomalous items still appear.
        local total=0
        for _,o in ipairs(candidates) do total=total+(o.rarity=="common" and 5 or o.rarity=="rare" and 3 or 1) end
        local n=math.random(total)
        for j,o in ipairs(candidates) do
            n=n-(o.rarity=="common" and 5 or o.rarity=="rare" and 3 or 1)
            if n<=0 then offers[#offers+1]=table.remove(candidates,j); break end
        end
    end
    offers[4]={item=repair,kind="support",rarity="common",price=6}
    return offers
end
function Shop.buy(g,p,index)
    if g.state~="shop" then return false end
    local o=g.shopOffers[index]
    if not o or o.sold or g.shards<o.price then return false end
    if o.kind=="support" and p.hp>=p.maxHp then return false end
    if not Reward.apply(o,p,g) then return false end
    g.shards=g.shards-o.price
    o.sold=true
    return true
end
function Shop.rerollCost(g) return 5+3*(g.shopRolls or 0) end
function Shop.reroll(g,p)
    if g.state~="shop" or g.shards<Shop.rerollCost(g) then return false end
    g.shards=g.shards-Shop.rerollCost(g)
    g.shopRolls=g.shopRolls+1
    g.shopOffers=Shop.roll(p,g.wave)
    return true
end
return Shop
