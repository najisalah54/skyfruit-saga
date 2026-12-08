using { /Verse.org/Assets }
using { /Fortnite.com/UI }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org/Colors }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Icons }

# Shared effect devices the power manager hands to every fruit.
power_fx<public> := class:
    # Burst VFX moved to the player's chest during wind-up.
    WindupVFX<public>:vfx_spawner_device
    # Burst VFX moved to the player's feet when a power releases.
    ReleaseVFX<public>:vfx_spawner_device

    # Moves Device to Position and restarts its burst effect.
    PlayAt<public>(Device:vfx_spawner_device, Position:vector3):void =
        if (Device.TeleportTo[Position, IdentityRotation()]) {}
        Device.Enable()
        Device.Restart()

# The contract every Skyfruit implements.
# The power manager only talks to this class, so a new fruit is a new subclass
# plus one line in fruit_registry.verse, and the manager never changes.
fruit_power<public> := class<abstract>:
    # Stable id used for saves and lookups, for example "tickberry".
    FruitId<public>:string
    DisplayName<public>:string
    # Base cooldown in seconds, before star modifiers.
    CooldownSeconds<public>:float
    # Decides how much Star Essence a duplicate gives.
    Rarity<public>:fruit_rarity = fruit_rarity.common
    # HUD identity: the fruit icon (128 px flat icon) and its core colour, used for
    # the cooldown ring and later the Aura meter.
    Icon<public>:texture = T_Icon_UnknownFruit
    CoreColor<public>:color = SparkGold
    # What the power does in a few words, shown on the title card when eaten.
    Tagline<public>:string = ""
    # How the fruit card looks and moves for this fruit (hud_theme.verse).
    Theme<public>:fruit_theme = fruit_theme{}

    var Fx<protected>:?power_fx = false
    # Current star level per player, kept up to date by OnStarChanged.
    var StarLevels<protected>:[agent]int = map{}

    # Called once by the power manager when it registers the fruit.
    Init<public>(InFx:power_fx):void =
        set Fx = option{InFx}

    # Called when Agent equips this fruit. Start per-player tracking here.
    OnEquipped<public>(Agent:agent):void = {}

    # Called when Agent drops or swaps this fruit.
    OnUnequipped<public>(Agent:agent):void = {}

    # The fruit's main power. Returns true when it fired, which starts the cooldown.
    Activate<public>(Agent:agent)<suspends>:logic

    # Ascension move, unlocked at three stars. Returns true when it fired.
    ActivateAscension<public>(Agent:agent)<suspends>:logic = false

    # Called when the star level of this fruit changes for Agent, and on equip.
    # Subclasses that override it must call RememberStars first.
    OnStarChanged<public>(Agent:agent, Stars:int):void =
        RememberStars(Agent, Stars)

    RememberStars<protected>(Agent:agent, Stars:int):void =
        if (set StarLevels[Agent] = Stars) {}

    GetStarLevel<public>(Agent:agent)<transacts>:int =
        StarLevels[Agent] or 1

    # Cooldown after star modifiers: ★4 and up is 25% shorter.
    GetCooldown<public>(Agent:agent)<transacts>:float =
        CooldownSeconds * StarCooldownMultiplier(GetStarLevel(Agent))
