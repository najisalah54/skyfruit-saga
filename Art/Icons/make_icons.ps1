# Draws the HUD icons for Skyfruit Saga (256 x 256, transparent) in the
# "Storybook cards" style: flat shapes, thick Night Plum outline, Starwhite highlight.
# Run: powershell -ExecutionPolicy Bypass -File make_icons.ps1
Add-Type -AssemblyName System.Drawing
$Out = Split-Path -Parent $MyInvocation.MyCommand.Path

function Hex($h, $a = 255) {
    $c = [System.Drawing.ColorTranslator]::FromHtml($h)
    return [System.Drawing.Color]::FromArgb($a, $c.R, $c.G, $c.B)
}
function New-Canvas {
    $bmp = New-Object System.Drawing.Bitmap 256, 256, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.PixelOffsetMode = 'HighQuality'
    $g.Clear([System.Drawing.Color]::Transparent)
    return @($bmp, $g)
}
function Save($bmp, $g, $name) {
    $g.Dispose()
    $bmp.Save((Join-Path $Out $name), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}
$Plum = Hex '#2A1E3A'
$White = Hex '#FFFBEA'
$Gold = Hex '#FFE066'

function Star4($cx, $cy, $r, $inner) {
    $pts = @()
    for ($i = 0; $i -lt 8; $i++) {
        $ang = [Math]::PI / 4 * $i - [Math]::PI / 2
        $rr = if ($i % 2 -eq 0) { $r } else { $inner }
        $pts += New-Object System.Drawing.PointF ([float]($cx + $rr * [Math]::Cos($ang))), ([float]($cy + $rr * [Math]::Sin($ang)))
    }
    return , $pts
}

# --- Tickberry: a round mint berry with a clock face and a leaf -------------
$bmp, $g = New-Canvas
$pen = New-Object System.Drawing.Pen $Plum, 12
$pen.LineJoin = 'Round'
# leaf and stem
$leaf = New-Object System.Drawing.Drawing2D.GraphicsPath
$leaf.AddBezier(128, 52, 150, 18, 196, 18, 210, 30)
$leaf.AddBezier(210, 30, 196, 62, 158, 70, 128, 52)
$g.FillPath((New-Object System.Drawing.SolidBrush (Hex '#5FCB8E')), $leaf)
$g.DrawPath($pen, $leaf)
$g.DrawLine($pen, 128, 60, 124, 36)
# berry body with a soft gradient
$body = New-Object System.Drawing.Rectangle 34, 54, 188, 188
$grad = New-Object System.Drawing.Drawing2D.LinearGradientBrush $body, (Hex '#C9FFEA'), (Hex '#4FD1A5'), 60.0
$g.FillEllipse($grad, $body)
$g.DrawEllipse($pen, $body)
# clock dial
$g.FillEllipse((New-Object System.Drawing.SolidBrush $White), 78, 98, 100, 100)
$thin = New-Object System.Drawing.Pen $Plum, 7
$g.DrawEllipse($thin, 78, 98, 100, 100)
for ($i = 0; $i -lt 12; $i += 3) {
    $a = [Math]::PI / 6 * $i
    $g.DrawLine($thin, [float](128 + 38 * [Math]::Sin($a)), [float](148 - 38 * [Math]::Cos($a)), [float](128 + 46 * [Math]::Sin($a)), [float](148 - 46 * [Math]::Cos($a)))
}
$hand = New-Object System.Drawing.Pen $Plum, 9
$hand.StartCap = 'Round'; $hand.EndCap = 'Round'
$g.DrawLine($hand, 128, 148, 128, 114)   # minute hand
$g.DrawLine($hand, 128, 148, 152, 160)   # hour hand
$g.FillEllipse((New-Object System.Drawing.SolidBrush $Plum), 120, 140, 16, 16)
# highlight
$g.FillEllipse((New-Object System.Drawing.SolidBrush (Hex '#FFFFFF' 200)), 58, 80, 30, 20)
Save $bmp $g 'T_Icon_Tickberry.png'

# --- Unknown fruit: a lilac berry with a question mark ------------------------
$bmp, $g = New-Canvas
$pen = New-Object System.Drawing.Pen $Plum, 12
$body = New-Object System.Drawing.Rectangle 34, 46, 188, 188
$grad = New-Object System.Drawing.Drawing2D.LinearGradientBrush $body, (Hex '#E4DAFF'), (Hex '#9B86D6'), 60.0
$g.FillEllipse($grad, $body)
$g.DrawEllipse($pen, $body)
$font = New-Object System.Drawing.Font 'Arial Black', 96, ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
$fmt = New-Object System.Drawing.StringFormat
$fmt.Alignment = 'Center'; $fmt.LineAlignment = 'Center'
$g.DrawString('?', $font, (New-Object System.Drawing.SolidBrush $White), (New-Object System.Drawing.RectangleF 34, 52, 188, 188), $fmt)
Save $bmp $g 'T_Icon_UnknownFruit.png'

# --- Star Essence: a gold four-point shard with a white core -------------------
$bmp, $g = New-Canvas
$pen = New-Object System.Drawing.Pen $Plum, 14
$pen.LineJoin = 'Round'
$outer = Star4 128 128 116 38
$g.FillPolygon((New-Object System.Drawing.SolidBrush $Gold), $outer)
$g.DrawPolygon($pen, $outer)
$core = Star4 128 128 52 18
$g.FillPolygon((New-Object System.Drawing.SolidBrush $White), $core)
Save $bmp $g 'T_Icon_Essence.png'

# --- No fruit: an empty dashed circle -----------------------------------------
$bmp, $g = New-Canvas
$dash = New-Object System.Drawing.Pen (Hex '#2A1E3A' 150), 12
$dash.DashStyle = 'Dash'
$g.DrawEllipse($dash, 40, 40, 176, 176)
Save $bmp $g 'T_Icon_NoFruit.png'

# --- Shard spark: the small four-point twinkle on every card ------------------
$bmp, $g = New-Canvas
$spark = Star4 128 128 120 26
$g.FillPolygon((New-Object System.Drawing.SolidBrush $White), $spark)
$g.FillPolygon((New-Object System.Drawing.SolidBrush $Gold), (Star4 128 128 60 14))
Save $bmp $g 'T_Icon_Spark.png'

# --- Warning: a crimson circle with a white exclamation mark ------------------
$bmp, $g = New-Canvas
$pen = New-Object System.Drawing.Pen $Plum, 12
$g.FillEllipse((New-Object System.Drawing.SolidBrush (Hex '#E8335A')), 30, 30, 196, 196)
$g.DrawEllipse($pen, 30, 30, 196, 196)
$bar = New-Object System.Drawing.Drawing2D.GraphicsPath
$bar.AddLine(114, 66, 142, 66); $bar.AddLine(136, 148, 120, 148); $bar.CloseFigure()
$g.FillPath((New-Object System.Drawing.SolidBrush $White), $bar)
$g.FillEllipse((New-Object System.Drawing.SolidBrush $White), 113, 162, 30, 30)
Save $bmp $g 'T_Icon_Warning.png'

# --- Theme art: Tickberry "Clockwork" ------------------------------------------
# Clock dial drawn behind the fruit icon on the card: 60 small ticks, 12 bold
# hour marks and a thin inner ring, in the theme's deep teal. Soft, so the icon
# stays the focus (the card also draws it at reduced tint).
$bmp, $g = New-Canvas
$Teal = Hex '#1D5E55'
$minor = New-Object System.Drawing.Pen (Hex '#1D5E55' 120), 3
$major = New-Object System.Drawing.Pen $Teal, 8
$major.StartCap = 'Round'; $major.EndCap = 'Round'
for ($i = 0; $i -lt 60; $i++) {
    $a = [Math]::PI / 30 * $i
    $isHour = ($i % 5 -eq 0)
    $r1 = if ($isHour) { 100 } else { 108 }
    $p = if ($isHour) { $major } else { $minor }
    $g.DrawLine($p, [float](128 + $r1 * [Math]::Sin($a)), [float](128 - $r1 * [Math]::Cos($a)), [float](128 + 120 * [Math]::Sin($a)), [float](128 - 120 * [Math]::Cos($a)))
}
$g.DrawEllipse((New-Object System.Drawing.Pen (Hex '#1D5E55' 90), 3), 30, 30, 196, 196)
Save $bmp $g 'T_Theme_ClockDial.png'

# Gear for the card's corner: a 10-tooth cog with a hole, mint with a teal outline.
# Drawn twice, the second turned by half a tooth: the card swaps them on every
# clock tick, so the gear seems to turn.
foreach ($variant in 'A', 'B') {
$bmp, $g = New-Canvas
$pts = @()
$teeth = 10
$turn = if ($variant -eq 'B') { [Math]::PI / $teeth / 2 } else { 0 }
for ($i = 0; $i -lt $teeth * 4; $i++) {
    $a = 2 * [Math]::PI * $i / ($teeth * 4) + $turn
    $r = if (($i % 4) -lt 2) { 112 } else { 88 }
    $pts += New-Object System.Drawing.PointF ([float](128 + $r * [Math]::Cos($a))), ([float](128 + $r * [Math]::Sin($a)))
}
$path = New-Object System.Drawing.Drawing2D.GraphicsPath
$path.AddPolygon($pts)
$path.AddEllipse(88, 88, 80, 80)
$g.FillPath((New-Object System.Drawing.SolidBrush (Hex '#9FF5D4')), $path)
$pen = New-Object System.Drawing.Pen $Teal, 10
$pen.LineJoin = 'Round'
$g.DrawPath($pen, $path)
Save $bmp $g ('T_Theme_Gear_' + $variant + '.png')
}

"done"