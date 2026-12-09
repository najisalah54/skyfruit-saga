using { /Fortnite.com/UI }
using { /Fortnite.com/Playspaces }
using { /Verse.org/Simulation }

# Hides Fortnite's own weapon bar (bottom-right) for one player, so the ability bar
# can take its place. Health, shield, the minimap and the rest stay.
HideWeaponBar(Playspace:fort_playspace, Player:player):void =
    Playspace.GetHUDController().HideElementsForPlayer(Player, array{creative_hud_identifier_equipment{}})
