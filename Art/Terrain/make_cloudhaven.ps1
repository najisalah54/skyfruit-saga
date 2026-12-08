# Builds Art/Terrain/cloudhaven_heights.bin (float32 world-space cm per landscape vertex).
# Then run make_cloudhaven_landscape.py in UEFN to create the landscape from it.
param([string]$Out = (Join-Path $PSScriptRoot 'cloudhaven_heights.bin'))
Add-Type -TypeDefinition (Get-Content -Raw (Join-Path $PSScriptRoot 'Cloudhaven.cs')) -Language CSharp
$sw = [Diagnostics.Stopwatch]::StartNew()
[Cloudhaven]::Generate($Out)
"wrote $Out in $($sw.Elapsed.TotalSeconds) s"
