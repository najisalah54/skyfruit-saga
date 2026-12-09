using { /Verse.org/Simulation }

# Every fruit in the game. Adding a fruit = write its class and add it here.
# The power manager reads this list and never needs to change.
MakeFruitRegistry<public>()<transacts>:[]fruit_power =
    array:
        tickberry{}
        emberapple{}
        granite_grapefruit{}
        frostkiwi{}
        galepear{}
        huntmelon{}
        rushmango{}
        hopplum{}
        seedstorm_pomegranate{}
        blink_guava{}
        bloomfig{}
        drainberry{}
        furylime{}
        hookgrape{}
        snarepeach{}
        tankerine{}
        reflect_feijoa{}
        shellnut{}
        slamelon{}
        echoquince{}
        hazeplum{}
        anchor_apricot{}
        kinetic_kumquat{}
        cloudberry{}
        lanternlychee{}
        orbit_olive{}
        cometcherry{}

# Placeholder returned when a player has no fruit. It never fires.
no_fruit<public> := class(fruit_power):
    FruitId<override>:string = ""
    DisplayName<override>:string = "No fruit"
    CooldownSeconds<override>:float = 0.0
    Activate<override>(Agent:agent)<suspends>:logic = false
