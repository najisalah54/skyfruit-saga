using { /Fortnite.com/Characters }
using { /Verse.org/SpatialMath }

# fort_character velocity uses the /Verse.org/SpatialMath vector3 (Left, Up, Forward).
# The rest of the Powers module uses the /UnrealEngine.com/Temporary/SpatialMath one
# (X, Y, Z). This file is the only place that touches the Verse.org type, and it
# speaks plain floats to the outside: X is forward, Y is right (Left = -Y), Z is up.

SetVelocityXYZ(Character:fort_character, X:float, Y:float, Z:float):void =
    Character.SetLinearVelocity(vector3{Left := -Y, Up := Z, Forward := X})

VelocityX(Character:fort_character):float = Character.GetLinearVelocity().Forward
VelocityY(Character:fort_character):float = -Character.GetLinearVelocity().Left
VelocityZ(Character:fort_character):float = Character.GetLinearVelocity().Up
