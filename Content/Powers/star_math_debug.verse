using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }

# Debug device: checks the pure star math on game start and prints PASS or FAIL per check.
star_math_debug_device<public> := class(creative_device):
    var Failures:int = 0
    var Checks:int = 0

    OnBegin<override>()<suspends>:void =
        CheckInt("cost to 2 stars", StarUpgradeCost[2] or -1, 10)
        CheckInt("cost to 3 stars", StarUpgradeCost[3] or -1, 25)
        CheckInt("cost to 4 stars", StarUpgradeCost[4] or -1, 50)
        CheckInt("cost to 5 stars", StarUpgradeCost[5] or -1, 100)
        CheckInt("no cost to 6 stars", StarUpgradeCost[6] or -1, -1)
        CheckInt("no cost to 1 star", StarUpgradeCost[1] or -1, -1)
        CheckInt("total cost 1 to 5", (StarUpgradeCost[2] or 0) + (StarUpgradeCost[3] or 0) + (StarUpgradeCost[4] or 0) + (StarUpgradeCost[5] or 0), 185)
        CheckInt("common duplicate", DuplicateEssence(fruit_rarity.common), 5)
        CheckInt("uncommon duplicate", DuplicateEssence(fruit_rarity.uncommon), 10)
        CheckInt("rare duplicate", DuplicateEssence(fruit_rarity.rare), 20)
        CheckInt("legendary duplicate", DuplicateEssence(fruit_rarity.legendary), 35)
        CheckInt("mythic duplicate", DuplicateEssence(fruit_rarity.mythic), 50)
        CheckFloat("power at 1 star", StarPowerMultiplier(1), 1.0)
        CheckFloat("power at 2 stars", StarPowerMultiplier(2), 1.2)
        CheckFloat("cooldown at 3 stars", StarCooldownMultiplier(3), 1.0)
        CheckFloat("cooldown at 4 stars", StarCooldownMultiplier(4), 0.75)
        CheckFloat("Tickberry cooldown at 4 stars", 20.0 * StarCooldownMultiplier(4), 15.0)
        CheckLogic("no Ascension at 2 stars", HasAscension(2), false)
        CheckLogic("Ascension at 3 stars", HasAscension(3), true)
        CheckLogic("super move at 5 stars", HasSuperMove(5), true)
        CheckString("star text 3", StarText(3), "★★★☆☆")
        Print("[StarMathDebug] {Checks - Failures}/{Checks} checks passed")

    Record(Name:string, Passed:logic, Detail:string):void =
        set Checks += 1
        if (Passed?):
            Print("[StarMathDebug] PASS {Name}")
        else:
            set Failures += 1
            Print("[StarMathDebug] FAIL {Name}: {Detail}")

    CheckInt(Name:string, Got:int, Want:int):void =
        Record(Name, if (Got = Want) then true else false, "got {Got}, want {Want}")

    CheckFloat(Name:string, Got:float, Want:float):void =
        Record(Name, if (Got - Want < 0.001, Want - Got < 0.001) then true else false, "got {Got}, want {Want}")

    CheckLogic(Name:string, Got:logic, Want:logic):void =
        Record(Name, if (Got = Want) then true else false, "")

    CheckString(Name:string, Got:string, Want:string):void =
        Record(Name, if (Got = Want) then true else false, "got {Got}, want {Want}")
