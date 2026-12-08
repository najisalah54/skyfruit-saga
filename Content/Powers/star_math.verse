using { /Verse.org/Simulation }

# Pure star and Star Essence math. Checked by star_math_debug_device.

fruit_rarity<public> := enum:
    common
    uncommon
    rare
    legendary
    mythic

MaxStars<public>:int = 5

# Star Essence needed to go from TargetStars - 1 to TargetStars. Fails outside 2..5.
StarUpgradeCost<public>(TargetStars:int)<decides><transacts>:int =
    TargetStars >= 2
    TargetStars <= MaxStars
    Costs := array{10, 25, 50, 100}
    Costs[TargetStars - 2]

# Star Essence given for eating a fruit you already own.
DuplicateEssence<public>(Rarity:fruit_rarity)<transacts>:int =
    case (Rarity):
        fruit_rarity.common => 5
        fruit_rarity.uncommon => 10
        fruit_rarity.rare => 20
        fruit_rarity.legendary => 35
        fruit_rarity.mythic => 50

# ★2 and up: +20% damage or range.
StarPowerMultiplier<public>(Stars:int)<transacts>:float =
    if (Stars >= 2) then 1.2 else 1.0

# ★3 and up: Ascension unlocked.
HasAscension<public>(Stars:int)<transacts>:logic =
    if (Stars >= 3) then true else false

# ★4 and up: -25% cooldown.
StarCooldownMultiplier<public>(Stars:int)<transacts>:float =
    if (Stars >= 4) then 0.75 else 1.0

# ★5: extra super move and gold aura edge.
HasSuperMove<public>(Stars:int)<transacts>:logic =
    if (Stars >= 5) then true else false

# "★★★☆☆" for the HUD.
StarText<public>(Stars:int)<transacts>:string =
    var Text:string = ""
    for (Index := 1..MaxStars):
        set Text += if (Index <= Stars) then "★" else "☆"
    Text
