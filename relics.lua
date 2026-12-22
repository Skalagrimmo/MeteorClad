return {
    {id="star_resin", name="Star Resin", desc="+20 макс. HP та лікування.", maxRank=3,
        apply=function(p) p.maxHp=p.maxHp+20; p.hp=math.min(p.maxHp,p.hp+20) end},
    {id="ion_vein", name="Ion Vein", desc="-12% інтервалу ручної атаки.", maxRank=3,
        apply=function(p) p:scaleCooldown("attackCooldown","attackTimer",0.88) end},
    {id="static_blood", name="Static Blood", desc="+2 HP за знищеного ворога.", maxRank=3,
        apply=function(p) p.lifesteal=p.lifesteal+2 end},
    {id="astral_hooks", name="Astral Hooks", desc="+35 до радіуса збору XP.", maxRank=3,
        apply=function(p) p.pickupRadius=p.pickupRadius+35 end},
    {id="pocket_eclipse", name="Pocket Eclipse", desc="Кожні 6 с: уповільнення ворогів на 2 с.", maxRank=3},
    {id="false_eye", name="False Eye", desc="Додатковий автоматичний постріл кожні 3 с.", maxRank=3},
    {id="fractured_core",name="Fractured Core",desc="+35% шкоди імпульсу, -15 макс. HP.",maxRank=1,
        apply=function(p) p.damage=math.floor(p.damage*1.35); p.maxHp=math.max(1,p.maxHp-15); p.hp=math.min(p.hp,p.maxHp) end}
}
