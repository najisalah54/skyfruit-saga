using { /Fortnite.com/Characters }
using { /Fortnite.com/Game }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

MirrorCore<public>:color = MakeColorFromSRGBValues(120, 214, 170)

# Reflect Feijoa (Uncommon, defense): a mirror skin that sends hits back.
#   Passive   none: the mirror is the whole fruit
#   Move 1    Mirror Guard: reflect every hit for 1.5 s
#   Move 2    Mirror Shard: a fast shard that bounces to a second enemy
#   Move 3    Rebound: push everyone near you away
#   Ultimate  Prism Burst: beams to the 5 nearest enemies
#   Ascension Mirror Dome: 5 s reflect for you and teammates within 10 m
#   Downside  Long cooldowns
#
# "Reflect" = the hit comes back to you as health and the attacker takes the same damage.
# It only works when Fortnite tells us who hit you, and a hit that kills you is not
# undone (Verse only hears about damage after it happened). Untested.
reflect_feijoa<public> := class(element_fruit):
    FruitId<override>:string = "reflect_feijoa"
    DisplayName<override>:string = "Reflect Feijoa"
    CooldownSeconds<override>:float = 14.0
    Rarity<override>:fruit_rarity = fruit_rarity.uncommon
    CoreColor<override>:color = MirrorCore
    Tagline<override>:string = "Every hit comes right back"
    # Mirror card: white to mint, dark teal outline, silver ring.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(250, 255, 252)
        PanelBottom := MakeColorFromSRGBValues(200, 240, 222)
        Stroke := MakeColorFromSRGBValues(16, 70, 56)
        Shadow := MakeColorFromSRGBValues(150, 200, 180)
        RingStart := MakeColorFromSRGBValues(230, 236, 240)
        RingFill := option{MirrorCore}
    MoveNames<override>:[]string = array{"Mirror Guard", "Mirror Shard", "Rebound", "Prism Burst"}
    MoveCooldowns<override>:[]float = array{14.0, 10.0, 16.0, 60.0}
    AscensionCooldown<override>:float = 90.0
    AscensionSeconds<override>:float = 5.0

    GuardSeconds:float = 1.5

    var Watching:[agent]logic = map{}
    var DamageSubscriptions:[agent]cancelable = map{}
    # Protected agent -> time their reflect ends (you, or teammates in Mirror Dome).
    var ReflectUntil:[agent]float = map{}
    # Protected agent -> the Feijoa player whose kit decides who is an enemy.
    var ReflectOwner:[agent]agent = map{}

    OnEquipped<override>(Agent:agent):void =
        if (Watching[Agent]?):
            return
        if (set Watching[Agent] = true) {}
        if (Character := Agent.GetFortCharacter[]):
            Subscription := Character.DamagedEvent().Subscribe(OnDamaged)
            if (set DamageSubscriptions[Agent] = Subscription) {}

    OnUnequipped<override>(Agent:agent):void =
        if (set Watching[Agent] = false) {}
        if (set ReflectUntil[Agent] = 0.0) {}
        if (Subscription := DamageSubscriptions[Agent]):
            Subscription.Cancel()
        var Kept:[agent]cancelable = map{}
        for (Owner -> Subscription : DamageSubscriptions, Owner <> Agent):
            if (set Kept[Owner] = Subscription) {}
        set DamageSubscriptions = Kept

    StartReflect(Protected:agent, Owner:agent, Seconds:float):void =
        if (set ReflectUntil[Protected] = GetSimulationElapsedTime() + Seconds) {}
        if (set ReflectOwner[Protected] = Owner) {}

    OnDamaged(Result:damage_result):void =
        if:
            Character := fort_character[Result.Target]
            Agent := Character.GetAgent[]
            Until := ReflectUntil[Agent]
            GetSimulationElapsedTime() < Until
            Character.IsActive[]
        then:
            RefundDamage(Character, Result.Amount)
            if (Attacker := AttackerOf(Result)?, Owner := ReflectOwner[Agent], K := Kit?):
                Enemies := K.GetEnemies(Owner)
                for (Enemy : Enemies, EnemyAgent := Enemy.GetAgent[], EnemyAgent = Attacker):
                    # Plain Damage without an instigator, so two mirrors never bounce forever.
                    Enemy.Damage(Result.Amount)
                    spawn{ K.FlyBeam(MirrorCore, Character.GetTransform().Translation, Enemy.GetTransform().Translation, 0.15, 120.0, 0.05) }

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return MirrorGuard(Ctx)
        if (Slot = MoveSlot2):
            return MirrorShard(Ctx)
        if (Slot = MoveSlot3):
            return Rebound(Ctx)
        PrismBurst(Ctx)

    # Move 1, Mirror Guard: reflect every hit for 1.5 s.
    #   A Guard         1.5 s
    #   B Last Mirror   at low health: 2.5 s
    #   C Mirror Pair   combo step 2+: also the nearest teammate within 8 m
    MirrorGuard(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, -1)
        K := Ctx.Kit
        Seconds := if (Variant = 1) then 2.5 else GuardSeconds
        StartReflect(Ctx.Agent, Ctx.Agent, Seconds)
        K.Ring(MirrorCore, Ctx.Feet, 120.0, 160.0, Seconds)
        if (Variant = 2 or Ctx.ComboStep >= 2):
            var Best:?agent = false
            var BestDistance:float = 800.0
            Group1 := K.GetAllies(Ctx.Agent)
            for (Friend : Group1, FriendAgent := Friend.GetAgent[], FriendAgent <> Ctx.Agent):
                Gap := Distance(Friend.GetTransform().Translation, Ctx.Origin)
                if (Gap < BestDistance):
                    set Best = option{FriendAgent}
                    set BestDistance = Gap
            if (Pair := Best?):
                ShieldFor(Ctx, Pair, Seconds)
        Print("[Reflect Feijoa] Mirror Guard version {Variant}")
        true

    # Watches a teammate's hits for Seconds (they are not subscribed otherwise).
    ShieldFor(Ctx:move_context, Friend:agent, Seconds:float):void =
        if (Character := Friend.GetFortCharacter[]):
            StartReflect(Friend, Ctx.Agent, Seconds)
            Ctx.Kit.Ring(MirrorCore, Character.GetTransform().Translation - vector3{Z := 77.0}, 120.0, 160.0, Seconds)
            if (not DamageSubscriptions[Friend]):
                Subscription := Character.DamagedEvent().Subscribe(OnDamaged)
                spawn{ CancelLater(Subscription, Seconds + 0.2) }

    CancelLater(Subscription:cancelable, Seconds:float)<suspends>:void =
        Sleep(Seconds)
        Subscription.Cancel()

    # Move 2, Mirror Shard: a 25 m shard, 30 damage, bounces to the next enemy within 8 m
    # for 15 damage.
    #   A Shard         one shard with a bounce
    #   B Split Shard   three shards in a 20° fan, no bounce
    #   C Long Shard    big version: 40 m, two bounces
    MirrorShard(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        Reach := 2500.0 * Ctx.Power
        if (Variant = 1):
            for (Side := -1..1):
                Dir := RotateYaw(Ctx.Aim, Side * 20.0)
                spawn{ ShardLine(Ctx, Ctx.Origin, Ctx.Origin + Dir * Reach, 30.0, 0, false) }
            Print("[Reflect Feijoa] Split Shard")
            return true
        Bounces := if (Variant = 2) then 2 else 1
        FarReach := if (Variant = 2) then 4000.0 * Ctx.Power else Reach
        ShardLine(Ctx, Ctx.Origin, Ctx.Origin + Ctx.Aim * FarReach, 30.0, Bounces, false)
        Print("[Reflect Feijoa] Mirror Shard version {Variant}")
        true

    ShardLine(Ctx:move_context, From:vector3, To:vector3, ShardDamage:float, Bounces:int, Skip:?agent)<suspends>:void =
        K := Ctx.Kit
        Victim := FirstAlong(Ctx, From, To, 120.0)
        End := if (Hit := Victim?) then Hit.GetTransform().Translation else To
        K.FlyOrb(MirrorCore, 0.5, From, End, 0.25, 0.0)
        if (Hit := Victim?):
            HitEnemy(Ctx, Hit, ShardDamage)
            if (Bounces > 0, HitAgent := Hit.GetAgent[]):
                var Next:?fort_character = false
                var NextDistance:float = 800.0
                Group2 := K.EnemiesInSphere(Ctx.Agent, End, 800.0)
                for (Other : Group2, OtherAgent := Other.GetAgent[], OtherAgent <> HitAgent):
                    Gap := Distance(Other.GetTransform().Translation, End)
                    if (Gap < NextDistance):
                        set Next = option{Other}
                        set NextDistance = Gap
                if (Bounce := Next?):
                    K.FlyOrb(MirrorCore, 0.4, End, Bounce.GetTransform().Translation, 0.2, 0.0)
                    HitEnemy(Ctx, Bounce, ShardDamage * 0.5)

    # Move 3, Rebound: enemies within 5 m are thrown 12 m/s away and take 15 damage.
    #   A Rebound       around you
    #   B Air Rebound   in the air: also bounces you 8 m/s up
    #   C Mirror Wave   big version: 8 m and 20 damage
    Rebound(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 1, -1, 2)
        K := Ctx.Kit
        Radius := if (Variant = 2) then 800.0 * Ctx.Power else 500.0 * Ctx.Power
        WaveDamage := if (Variant = 2) then 20.0 else 15.0
        K.Ring(MirrorCore, Ctx.Feet, 50.0, Radius, 0.35)
        Hit := LaunchAround(Ctx, Ctx.Feet, Radius, WaveDamage, 6.0, array{})
        if (Variant = 1):
            K.Launch(Ctx.Character, vector3{}, 8.0)
        Print("[Reflect Feijoa] Rebound version {Variant} hit {Hit.Length}")
        true

    # Ultimate, Prism Burst: beams to the 5 nearest enemies within 20 m, 35 damage each.
    #   A Prism         5 beams
    #   B Focus         combo step 2+: one beam, 90 damage, on the enemy you aim at
    #   C Mirror Prism  big version: 5 beams and you reflect for 3 s
    PrismBurst(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        if (Variant = 1 or Ctx.ComboStep >= 2):
            Nearest3 := NearestInFront(Ctx, 2500.0 * Ctx.Power, 15.0)
            if (Target := Nearest3?):
                K.FlyBeam(MirrorCore, Ctx.Origin, Target.GetTransform().Translation, 0.3, 300.0, 0.15)
                HitEnemy(Ctx, Target, 90.0)
                Print("[Reflect Feijoa] Prism Focus")
                return true
        Targets := NearestEnemies(Ctx, 2000.0 * Ctx.Power, 180.0, 5)
        K.Ring(MirrorCore, Ctx.Feet, 50.0, 400.0, 0.3)
        for (Target : Targets):
            spawn{ K.FlyBeam(MirrorCore, Ctx.Origin, Target.GetTransform().Translation, 0.25, 250.0, 0.08) }
            HitEnemy(Ctx, Target, 35.0)
        if (Variant = 2):
            StartReflect(Ctx.Agent, Ctx.Agent, 3.0)
        Print("[Reflect Feijoa] Prism Burst version {Variant} hit {Targets.Length}")
        true

    # Ascension, Mirror Dome: 5 s reflect for you and every teammate within 10 m.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Mirror Dome: hits come back")
        K := Ctx.Kit
        K.Ring(MirrorCore, Ctx.Feet, 1000.0, 1000.0, AscensionSeconds)
        StartReflect(Ctx.Agent, Ctx.Agent, AscensionSeconds)
        Group4 := K.GetAllies(Ctx.Agent)
        for (Friend : Group4, FriendAgent := Friend.GetAgent[], FriendAgent <> Ctx.Agent, Distance(Friend.GetTransform().Translation, Ctx.Origin) <= 1000.0):
            ShieldFor(Ctx, FriendAgent, AscensionSeconds)
        Sleep(AscensionSeconds)
        Print("[Reflect Feijoa] Mirror Dome ended")
