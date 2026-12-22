local Shop=require("shop")
local p={weaponRanks={meteor_edge=1},relicRanks={},hp=50,maxHp=100,damage=25}
local g={state="shop",wave=1,shards=30,shopRolls=0}
g.shopOffers=Shop.roll(p,1)
assert(g.shopOffers[4].item.id=="shop_repair")
assert(Shop.buy(g,p,4) and p.hp==80 and g.shards==24)
assert(not Shop.buy(g,p,4) and g.shards==24)
assert(Shop.reroll(g,p) and g.shards==19 and Shop.rerollCost(g)==8)
g.shards=0; assert(not Shop.buy(g,p,1) and not Shop.reroll(g,p))
g.state="playing"; g.shards=100; assert(not Shop.buy(g,p,1) and not Shop.reroll(g,p))
g.state="shop"; p.hp=100; g.shopOffers=Shop.roll(p,1); assert(not Shop.buy(g,p,4))
for _,w in ipairs(require("weapons")) do p.weaponRanks[w.id]=w.maxRank end
for _,r in ipairs(require("relics")) do p.relicRanks[r.id]=r.maxRank end
g.shopOffers=Shop.roll(p,10); assert(not g.shopOffers[1] and g.shopOffers[4])
print("Shop transactions and limits passed")
