-- Manual Meteor Edge plus stackable automatic astral modules.
local Weapons = {
    {id="meteor_edge", name="Meteor Edge", desc="+20% шкоди метеорного імпульсу.", maxRank=3,
        apply=function(p) p.damage=math.floor(p.damage*1.2) end},
    {id="orbit_needler", name="Orbit Needler", desc="Автоматичні іонні голки по найближчій цілі.", maxRank=3, interval=0.85, range=360, damage=9, speed=440},
    {id="nebula_bloom", name="Nebula Bloom", desc="Повільна туманність вибухає при зіткненні.", maxRank=3, interval=2.3, range=320, damage=17, speed=220, splash=65},
    {id="singularity_fang", name="Singularity Fang", desc="Гравітаційний імпульс притягує та ушкоджує ворогів.", maxRank=3, interval=3.0, range=170, damage=19, gravity=true}
}
return Weapons
