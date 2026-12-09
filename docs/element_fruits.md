# Moveset fruits: element fruits and the Cloudhaven slice

Status: **compiles clean in UEFN at commit `bfaf285` (0 errors), fruits and staging layer. Nothing is playtested.** No move has run in game yet: the devices still have to be placed. See "Risks" below.

Seven fruits have a full moveset from the game design: a passive, three moves, an ultimate, an Ascension and a downside. Every move has three versions, so it does not repeat itself.

- The three Rare element fruits: Emberapple, Granite Grapefruit, Frostkiwi.
- The four other fruits of the Cloudhaven vertical slice (issues #17 to #20): Galepear, Huntmelon, Rushmango, Hopplum.

They all build on `element_fruit` (the name stuck; it is the base for any fruit with a full moveset).

| File | What it holds |
|---|---|
| `Content/Powers/element_core.verse` | `element_fruit` base class, `element_kit_device`, prop pools, hit shapes, version picking, combos |
| `Content/Powers/emberapple.verse` | Fire |
| `Content/Powers/granite_grapefruit.verse` | Earth |
| `Content/Powers/frostkiwi.verse` | Ice |
| `Content/Powers/galepear.verse` | Wind (Legendary) |
| `Content/Powers/huntmelon.verse` | Hunter (Rare) |
| `Content/Powers/rushmango.verse` | Speed (Common) |
| `Content/Powers/hopplum.verse` | Jumps (Common) |
| `Content/Powers/fruit_registry.verse` | The seven fruits are registered next to Tickberry |

The power manager is **not** changed. Move 1 runs through it exactly like Tickberry (wind-up, cooldown ring on the fruit card).

## Movesets

| | Emberapple (fire) | Granite Grapefruit (earth) | Frostkiwi (ice) |
|---|---|---|---|
| Passive | Heat: +5% damage per hit in a row, up to +25% (chain breaks after 3 s) | Rooted: no knockback while standing still | Chill: hits slow, 3 hits within 3 s freeze for 1 s |
| Move 1 (6 / 10 / 5 s) | Flame Burst | Earth Wall (blocks shots 5 s) | Frost Shards |
| Move 2 (12 / 9 / 10 s) | Jet Flames (4 s flight) | Stone Surge (pillars launch) | Ice Slide |
| Move 3 (8 / 8 / 9 s) | Ember Volley (3 bouncing fireballs, 5 at ★5) | Boulder Toss | Glacier Spear (pins 1.5 s) |
| Ultimate (45 / 50 / 45 s) | Wildfire (15 m wave) | Tectonic Shift (15 m knock-up) | Frozen Garden (12 m, freeze 2 s) |
| Ascension (★3, 10 s, 60 s cooldown) | Ember Form: burning trail, free Jet Flames | Stone Armour: half damage back as health, tremor steps | Frost Form: icy trail, double shards |
| Downside | Overheat: 3 moves within 3 s lock moves for 3 s | Slow to cast: +0.35 s on every move | Ice Slide carries you along the path whatever you press |

Stars work like Tickberry: ★2 +20% damage and range, ★4 25% shorter cooldowns (all keys).

### Cloudhaven slice fruits

| | Galepear (wind) | Huntmelon (hunter) | Rushmango (speed) | Hopplum (jumps) |
|---|---|---|---|---|
| Passive | No fall damage (invulnerable while falling fast) | Hunter's Eye: +15% damage on marked enemies (replaces health bars) | 10% faster running | Spring Legs: jumps go ~50% higher (replaces double jump) |
| Move 1 | Updraft: 15 m jump, then glide | Mark: visible through walls 8 s | Super Speed: +80% 5 s, run-ins go flying | Super Jump: 20 m, landing shockwave |
| Move 2 | Gust: knock-back cone | Pounce: leap at a marked enemy | Rush Punch: dash hit | Stomp |
| Move 3 | Cyclone Spin: pull in and hit | Scout Ping: mark an area 5 s | Afterimage Dodge (0.4 s untouchable) | Bounce Pad for your team, 8 s |
| Ultimate | Skyfall Dive: 8 m shockwave | Predator: blink behind 3 enemies | Hyper Rush: zigzag through 6 enemies | Big Bounce: 40 m, 10 m shockwave |
| Ascension | Wind Wings 12 s: faster glide, landing shockwaves | All enemies within 60 m marked 10 s | 10 s super speed with afterimages | 8 s of air hops on the Move 2 key |
| Downside | Low damage | You show on the map while marking | Shield capped at 75% | 60% damage in the air |

| Move | A | B | C |
|---|---|---|---|
| Updraft | Spiral Rise | Leap forward (fast) | Air Lift (air) |
| Gust | Palm Push: narrow, 10 m | Spin Kick: all around (fast) | Sweep: wide (big) |
| Cyclone Spin | Vortex | Whirl: 3 pulls (fast) | Twister: pulls up (air) |
| Skyfall Dive | Straight | Strafe towards aim | Air Dive, double ring (air) |
| Mark | Crosshair: 1 target | Double Mark (fast) | Overwatch: wide, 60 m (air) |
| Pounce | Arc | Lunge (fast) | Drop (air) |
| Scout Ping | Ring around you | Far Ping at aim | Double Pulse (big) |
| Predator | Marked order | Closest first | Final Strike shockwave (big) |
| Super Speed | Dust Kick | Blur afterimages (fast) | Sonic Ring (big) |
| Rush Punch | Dash Punch | Back-fist spin (fast) | Flying Knee (air) |
| Afterimage Dodge | Left | Right | Back (fast) |
| Hyper Rush | Zigzag | Straight through | Finale shockwave (big) |
| Super Jump | Spring | Long Jump (fast) | Air Boost (air) |
| Stomp | Stomp | Triple Stomp (fast) | Crater (big) |
| Bounce Pad | At your feet | Thrown 6 m | Twin Pads (big) |
| Big Bounce | Skyward | Arc to aim | Meteor (big) |

### Versions per move

Rules (`element_fruit.PickVariant`): in the air the air version plays, below 30% health the fast version, on the 3rd hit of a combo the big version, otherwise a random version that is never the same as last time. A combo is two different moves hitting the same enemy within 2 s.

| Move | A | B | C |
|---|---|---|---|
| Flame Burst | Twin Blast: 70° cone, 6 m | Flame Spin: ring around you, 4 m (fast) | Dive Blast: down under you (air) |
| Jet Flames | Rocket Rise: up first | Comet Dash: forward dash first (fast) | Twin Jets: faster, fire ring at take-off (big) |
| Ember Volley | Fan | Chain: one after another (fast) | Meteor Drop: thrown down (air) |
| Wildfire | Rolling Wave: 5 m wide | Firestorm: ring all around (big) | Three Tongues: three lanes |
| Earth Wall | Bulwark: one wall | Crescent: three curved pieces | Uplift: rises under an enemy and throws them (big) |
| Stone Surge | Straight line | Zigzag | Cage: ring of pillars around the target (big) |
| Boulder Toss | Overhead arc to your aim | Rolling Rock: 20 m along the ground | Shatter: splits into 3 pieces (big) |
| Tectonic Shift | Ripple: rings at 5, 10, 15 m | Heave: rows roll forward | Spiral (big) |
| Frost Shards | Fan of 5 (big) | Lance Burst: 3 tight, harder (fast) | Hail: rain down (air) |
| Ice Slide | Straight Run | Curve | Ramp: throws you up at the end (big) |
| Glacier Spear | Javelin: first enemy on your aim | Spike Rise: from the ground under an enemy (big) | Sky Lance: drops from the sky (air) |
| Frozen Garden | Bloom from you | Far Garden: where you aim | Spiral Bloom (big) |

### All other fruits

Built in the design's order (Commons first, then Uncommons, then Rare, Legendary and Mythic). Each move has three versions like the fruits above; the versions are listed in the comment above each move in the fruit's `.verse` file.

| Fruit | Passive | Move 1 | Move 2 | Move 3 | Ultimate | Ascension | Downside |
|---|---|---|---|---|---|---|---|
| Seedstorm Pomegranate (Common) | Knockouts drop a healing seed (+25) | Seed Shot: shotgun burst | Seed Mine (3 at most) | Sprout Wall, 5 s | Seed Rain, 10 m area | Seeds pop twice, 12 s | Short range |
| Blink Guava (Common) | 0.5 s untouchable after a blink | Blink 10 m, 2 charges | Blink Strike | Blink Bomb | Blink Barrage: 5 blinks | 5 charges, blinks explode, 12 s | No check for what waits where you land |
| Bloomfig | 1 health per second | Bloom Circle: heals team 5 s | Thorn Vine: root 1 s | Pollen Burst: dusted enemies deal 20% less to you | Grove: root within 10 m, heal | Healing flowers where you walk, 12 s | Low damage |
| Drainberry | 5% lifesteal on fruit moves | Drain Bite: dash hit, heals 15 | Life Link: drain 3 s | Sap Share: give drained health to team | Drain Field | 50% lifesteal, 10 s | Health capped at 80% |
| Furylime | Up to +50% damage at low health | Rage Punch | Fury Dash | War Cry: team fruit moves +15%, 6 s | Berserk Slam | Double damage, 10 s | No healing during Fury |
| Hookgrape | Grappler item | Hook Pull | Swing | Chain Whip | Triple Hook | Hooks stun 1 s, 10 s | A missed Hook Pull locks it 8 s |
| Snarepeach | A caught enemy is revealed 5 s | Snare Trap (3 out) | Net Shot: slow 3 s | Trap Burst | Trap Field: 9 traps | Invisible traps, 12 s | Traps are visible |
| Tankerine | 30% less damage taken | Peel Bash | Rind Guard: +40 shield | Taunt Roar: pull and mark | Citadel Drop | Fortress: 60% less damage, no knockback, team shield | Slower movement |
| Shellnut (Rare) | +5 shield every 3 s | Shell Up: team shield | Hard Shell: untouchable 1.5 s | Nutcracker: push, no damage | Nut Dome: walls and shield | Team +100 shield | No move deals damage |
| Slamelon (Rare) | Untouchable while slamming | Ground Slam | Melon Hop: 10 m up (works on the ground) | Rind Roll | Crater | Meteor Slam: 12 m crater | Moves 1, 3 and Ultimate only in the air |
| Echoquince (Rare) | +10% damage on revealed enemies | Sonar: reveal 40 m, 6 s | Echo Pulse | Resonance: hits all revealed | Scream: 12 m ring, slow | Freeze within 10 m 1.5 s | Sonar reveals you too |
| Hazeplum (Rare) | +30% damage while invisible | Haze: invisible 2 s, decoy | Mist Strike: appear behind an enemy | Haze Cloud: slow and damage | Phantom Rush: 4 strikes | Invisible 5 s, 3 running decoys | No shield 2 s after reappearing |
| Anchor Apricot (Rare) | None | Drop Anchor: 10 s, slows within 6 m | Chain Yank: drag enemies onto it | Reel In: fly to it | Anchor Crash: it explodes | You and team within 15 m blink to it | An enemy walking onto the anchor breaks it |
| Kinetic Kumquat (Rare) | +10% damage on enemies you threw | Lift and Smash | Kinetic Push | Kinetic Pull | Orbit Crush: 3 enemies | Lift all within 8 m, smash | You stand still while lifting |
| Cloudberry (Legendary) | Cloud moves stop your fall | Cloud Step: platform under you | Cloud Stairs: 5 rising platforms | Puff: up 8 m, push enemies | Thunderhead: 3 lightning strikes | Ride a cloud: fly 15 s | Clouds vanish after 5 s |
| Lanternlychee (Legendary) | Lanterns heal you nearby | Spirit Lanterns: 2 for 12 s, they shoot | Lantern Flare | Spirit Step: blink to a lantern | Festival: rapid fire 3 s | 5 lanterns, 12 s | An enemy walking into a lantern puts it out |
| Orbit Olive (Legendary) | A small orb circles you (looks only) | Orbit: 3 orbs, 6 s | Orb Toss | Gravity Well | Supernova | 8 orbs fire outward | Nothing reaches past 12 m |
| Cometcherry (Mythic) | Stardust: hits charge the next beam, +10% each, 5 at most | Comet Beam: charge 1 s, 40 m | Comet Dash | Star Shards | Comet Crash: 10 m | Comet Rain: 5 impacts | You stand still while charging |
| Reflect Feijoa | None | Mirror Guard: reflect 1.5 s | Mirror Shard | Rebound | Prism Burst | Mirror Dome: 5 s reflect for you and team within 10 m | Long cooldowns (14 / 10 / 16 / 60 s, Ascension 90 s) |

## Staging: making moves feel like a fight scene

The feeling we are after is an anime fight: a build-up, a clear impact, and a transformation that looks like one. This is a shared layer in `element_core.verse`, so every fruit gets it without changes to the fruit files. The moves, names, colours and effects are Skyfruit Saga's own.

What the code does on its own (no assets needed):

| Moment | What happens |
|---|---|
| Any hit | A spark in the fruit's colour at the victim, sized to the damage |
| Heavy hit (35 damage or more) | Hit-stop: the victim hangs still for 0.09 s, then the knockback starts. A ground ring, and an impact flash on the attacker's screen |
| Ultimate | 0.45 s build-up: you are held in place, rings of the fruit's colour close in on you, the move's name appears, then it fires with a burst |
| Ascension | 0.7 s transformation: rings, a pillar of light, three shockwave rings, then an aura pulse at your feet for the whole form |

What needs assets placed on the Element Kit (all optional, empty is fine):

- **Animations.** `FruitAnimations`: one entry per fruit with its `FruitId`, then `Moves` (Move 1, Move 2, Move 3, Ultimate), `Charge` (Ultimate build-up) and `Ascension`. `CastAnimations`, `ChargeAnimations`, `AscensionAnimations` are shared fallbacks for fruits without their own. These are Animation Sequence assets for the Fortnite mannequin: they have to be made or imported in UEFN. Until they exist, players keep Fortnite's default pose during moves.
- **Screen effects.** `ImpactFrame`: a Post Process device, start strength 0, a bright high-contrast look, blend time about 0.05 s. `FocusFrame`: a Post Process device, start strength 0, darker and less colour, blend time about 0.2 s.
- **Sound.** `CastSounds`, `HitSounds`, `HeavyHitSounds`, `UltimateSounds`, `AscensionSounds`: lists of Audio Player devices, used in turn.
- **Tuning.** `HeavyHitDamage`, `HitStopSeconds` (0 turns hit-stop off), `UltimateBuildUp`, `AscensionBuildUp`.

Limits: Verse cannot shake or move a player's camera, so camera work is limited to the two screen effects. During hit-stop the victim cannot be damaged, so a second hit within that 0.09 s does nothing.

## Ability bar (bottom-right)

The moves of the eaten fruit sit where Fortnite's weapon bar normally is: five cells for Move 1, Move 2, Move 3, Ultimate and Ascension. Each cell shows the key, the move's name and either READY or the seconds left, with a bar in the fruit's colour that fills up again as the move comes back. Ascension shows LOCKED below ★3 and ACTIVE while the form runs. A fruit with one power (Tickberry) shows one cell; without a fruit the row is hidden.

Nothing has to be placed: the Element Kit builds it. Settings on the kit:

- `ShowAbilityBar`: on by default.
- `HideFortniteWeaponBar`: on by default. Hides Fortnite's own weapon bar for every player, so the two do not overlap. Turn it off if players should still see their weapons there; the ability bar then has to move (the offsets are in `hud_ability_bar.verse`).
- `AbilityKeys`: the five labels shown as keys. The defaults are the names of the input prompts (FRUIT POWER, MOVE 2, MOVE 3, ULTIMATE, ASCENSION); change them to the real keys or buttons.

The cells have text, no icons yet: there is no icon art per move.

## Building it in UEFN

1. **Build Verse.** It built clean at commit `7a4b1ac`.
2. Place one **Element Kit** device (`element_kit_device`) and set:
   - `PowerManager`: the existing power manager.
   - `FruitTrigger`: the **same** Input Trigger as the power manager's Fruit Power key. The kit only listens to it to hand itself to the fruit before Move 1 fires.
   - `Move2Trigger`, `Move3Trigger`, `UltimateTrigger`, `AscensionTrigger`: four new Input Triggers with Consume Input on. Suggested binding (fruit stance, see `docs/input.md`): Move 2 = Custom 9 (Technique 1), Move 3 = Custom 10 (Technique 2), Ultimate = Custom 11 (Technique 3), Ascension = Custom 15. Once Fighting Styles exist, a stance switch decides whether the technique keys fire fruit moves or style techniques.
   - `StarStrike`: the existing star strike device (its glow meshes are reused for fireballs, shards, spears and rings).
   - `FireBursts`, `DustBursts`, `IceBursts`: 3 or 4 VFX Spawners each (burst effects, not looping), used in turn so several can play at once.
   - Prop pools: props placed **under the island, out of sight, with collision on**. The code raises them from below and sinks them back. Suggested counts: `WallProps` 6 (a wide flat rock wall, its long side along the prop's Y axis), `PillarProps` 12, `BoulderProps` 2, `SlabProps` 18, `IceSlabProps` 24 (thin, flat, walkable), `CrystalProps` 18. If a pool is empty, the move still deals its damage, only the prop is missing.
   - `SlideModulator`: a Movement Modulator with a speed boost, 3 s (Ice Slide). The device does not accept less than 3 s.
   - `ChillModulator`: a Movement Modulator that slows to 90% for 3 s (Chill).
   - `RushModulator`: Movement Modulator, 180% speed for 5 s (Rushmango Super Speed).
   - `StrideModulator`: Movement Modulator, 110% speed for 5 s (Rushmango passive, renewed every 4 s).
   - `BouncePadProps`: 4 flat pad props, hidden under the island like the other pools (Hopplum).
   - `MarkIndicators`: 8 Map Indicator devices, off at start, with an icon that shows on the HUD through walls (Huntmelon's marks). `SelfIndicators`: 2 more, for the Huntmelon player (the downside).
   - `SproutProps`: 6 plant-wall props, hidden under the island like the other pools (Seedstorm Sprout Wall).
   - `GrapplerGranter`: an Item Granter holding a Grappler (Hookgrape passive, granted when the fruit is eaten).
   - `HeavyModulator`: Movement Modulator, about 85% speed for 5 s (Tankerine downside, renewed every 4 s).
   - `DecoyProps`: 4 figure props (a mannequin or statue), hidden under the island (Hazeplum decoys).
   - `CloudProps`: 8 flat cloud platforms, about 3 m wide, walkable, collision on, hidden under the island (Cloudberry). The prop's origin should be at its top surface.
   - **Prop pivots.** The kit has values for where each prop's origin is (`WallHeight`, `PillarHeight`, `CrystalHeight`, `SlabHeight`, `SproutHeight`, `SproutTurn`, `IceSlabPivot`, `CloudPivot`, `BouncePadPivot`, `DecoyPivot`). The defaults match the Fortnite props on the test island. Change them when a prop is swapped, otherwise it floats, sinks or sits off-centre.
3. Place fruit pickups with `FruitId` `emberapple`, `granite_grapefruit`, `frostkiwi`, `galepear`, `huntmelon`, `rushmango`, `hopplum`, `seedstorm_pomegranate`, `blink_guava`, `bloomfig`, `drainberry`, `furylime`, `hookgrape`, `snarepeach`, `tankerine`, `reflect_feijoa`, `shellnut`, `slamelon`, `echoquince`, `hazeplum`, `anchor_apricot`, `kinetic_kumquat`, `cloudberry`, `lanternlychee`, `orbit_olive` or `cometcherry`.

## What to test

The code compiles, but every line below is untested in game.

- [x] Verse builds without errors.
- [ ] Eating each fruit shows its card (theme colours) and title card.
- [ ] Move 1 of each fruit fires from the Fruit Power key, the ring counts down.
- [ ] Move 2, Move 3, Ultimate fire from their keys; pressing during the cooldown shows a crimson toast with the seconds left.
- [ ] Ascension refuses below ★3 and works at ★3.
- [ ] Damage reaches guards/AI and other players, not teammates.
- [ ] Jet Flames really lifts the player and can be steered with the camera.
- [ ] Earth Wall blocks bullets for 5 s, then sinks.
- [ ] Stone Surge, Tectonic Shift launch enemies upward.
- [ ] Ice Slide moves you along the path; Ramp throws you up.
- [ ] Glacier Spear and Frozen Garden freeze enemies and release them on time.
- [ ] Emberapple overheats after 3 moves within 3 s.
- [ ] Versions change between presses (Print log shows the version).
- [ ] Rooted (Granite) cancels knockback while standing still. This is the least certain part.
- [ ] Galepear: Updraft reaches about 15 m and the glide slows the fall; no fall damage after a long drop.
- [ ] Huntmelon: the mark follows the enemy and shows through walls; the Huntmelon player shows too.
- [ ] Rushmango: running is a bit faster with the fruit; shield never goes above 75%.
- [ ] Hopplum: Super Jump about 20 m, Big Bounce about 40 m; Bounce Pad throws teammates but not enemies.

- [ ] Blink Guava: blinks land where you aim, charges come back after 6 s.
- [ ] Seedstorm: mines pop under enemies only; Sprout Wall rises and sinks.
- [ ] Bloomfig, Tankerine, Reflect Feijoa: the health really comes back after a hit (watch the health bar), and the Feijoa attacker takes the damage.
- [ ] Drainberry: health never goes above 80%. Furylime: no healing during Fury.
- [ ] Hookgrape: the grappler is granted; a missed Hook Pull locks for 8 s.
- [ ] Snarepeach: traps catch enemies only, 3 at most, Trap Burst clears them.
- [ ] Tankerine: running is slower; Fortress holds you in place when hit.

- [ ] Staging: a heavy hit pauses the victim briefly and the knockback still happens after; the Ultimate build-up holds you and releases you; the Ascension aura follows you.

- [ ] Ability bar: shows bottom-right after eating a fruit, counts down for every move, Fortnite's weapon bar is gone.

## Risks and limits

- **Movement runs on our own mover, not on Fortnite physics.** The island's physics is off, so `SetLinearVelocity` does nothing. `mover.verse` moves a launched character a little every tick with `TeleportTo`: in the air on its own path with its own gravity (`MoverGravity`), on the ground sliding with friction (`MoverFriction`). Consequences: a launched player cannot steer with the stick until they land (flight and glide moves steer with the camera), and a fast move can pass through a thin wall or ceiling because Verse has no line traces. Jump heights follow speed² / (2 × `MoverGravity`).
- **You cannot be hit while flying or gliding.** Steered flight (Jet Flames, Galepear's glide, Cloud ride) holds the character in stasis so Fortnite's own fall does not shake the flight, and a character in stasis takes no damage.
- Other behaviour worth checking in game: `fort_playspace.GetParticipants` (falls back to `GetPlayers`), `fort_team_collection.GetTeamAttitude`, `DamagedEvent`, `PutInStasis`.
- Cooldowns belong to a fruit: eating another fruit makes every move ready.
- The code calls methods on `star_strike_device` (`MakeOrb`, `MakeBeam`, `MakeBand`, `Tween`, `FadeOutAndRemove`). Changing those signatures breaks the element fruits.
- **No line traces in Verse:** "the ground" is the height of the caster's feet, so effects on slopes and stairs can float or sink a little.
- Training dummies are not characters, so the moves do not damage them. Test on guards or a second player.
- AI is only found when its spawner is in the Element Kit's `GuardSpawners`, `CreatureSpawners` or `NpcSpawners` list: the playspace only lists players. AI that spawned before the kit started is missed. Turn on `LogEnemySearch` to print what every search finds.
- A character in stasis cannot be damaged, so freeze moves deal their damage first.
- The HUD only shows the Move 1 cooldown on the fruit card. Moves 2, 3, Ultimate and Ascension show a toast when pressed too early. A small row of move icons is a later HUD step.
- Fruit Mastery (unlocking Move 2 at 25, Move 3 at 75, Ultimate at 150) and the Aura bar do not exist yet, so all moves are available from the start and Ascension only needs ★3.
- **Changed from the design:** Verse cannot show other characters' health bars or read a jump press in mid-air, so Huntmelon's passive is Hunter's Eye (+15% damage on marked enemies) and Hopplum's is Spring Legs (jumps ~50% higher) (SALAH chose this replacement).
- **Damage reduction and reflect are after the fact.** Verse only hears about a hit after it landed, so Tankerine's armor, Bloomfig's Pollen and the Feijoa's reflect give the health back right after. If shield is left after the hit the refund goes to the shield, otherwise to health first. A hit that kills is not undone, and Pollen and reflect need Fortnite to report who the attacker was.
- Hazeplum's invisibility is `fort_character.Hide()`: players cannot see you, AI may still find you, and you can still be hit.
- Anchor Apricot's anchor cannot take damage in Verse; it breaks when an enemy walks onto it.
- Kinetic Kumquat holds enemies up by setting their speed 10 times a second; it may look jittery.
- Lanternlychee's lanterns cannot take damage in Verse; an enemy walking into one puts it out.
- Cloudberry's platforms need `CloudProps`; they are placed by teleporting a prop, so a player may clip for a frame.
- "Taunt bosses" (Tankerine) is a pull and a mark: Verse cannot make an AI pick a target.
- Tankerine's "no knockback" clamps horizontal speed to run speed during Fortress, so speed boosts do nothing then either.
- War Cry only buffs fruit moves: Verse cannot change weapon damage.
- Hookgrape's grappler is not taken away when you swap fruits.
- Galepear's "no fall damage" makes you invulnerable while falling fast, so hits during a fast fall do nothing either.
- Map Indicators are moved 10 times a second to follow a mark. If they lag behind, raise the rate or use a different marker.
- Jump heights depend on Fortnite's gravity; tune `SuperJumpSpeed`, `BigBounceSpeed`, `UpdraftSpeed` and `PadSpeed` in game.
- Custom player animations are not used yet. The versions differ in VFX, shape, reach and timing. Animation variants can be added per version later.
