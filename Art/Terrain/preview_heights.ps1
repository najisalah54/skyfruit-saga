# Renders a shaded top-down preview of a heights .bin (north up) to check the terrain before importing it.
param([string]$Bin = (Join-Path $PSScriptRoot 'cloudhaven_heights.bin'), [string]$Out = 'preview.png', [int]$ResX = 1576, [int]$ResY = 1828, [int]$Step = 2)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.IO; using System.Drawing;
public static class HPreview {
  public static void Render(string bin, string outp, int rx, int ry, int step) {
    var bytes = File.ReadAllBytes(bin); var h = new float[rx * ry];
    Buffer.BlockCopy(bytes, 0, h, 0, bytes.Length);
    int w = ry / step, hh = rx / step; var bmp = new Bitmap(w, hh);
    for (int j = 0; j < hh; j++) for (int i = 0; i < w; i++) {
      int iy = i * step, ix = rx - 1 - j * step;  // image right = east (+Y), image up = north (+X)
      float z = h[iy * rx + ix] / 100f;
      int ix2 = Math.Max(ix - step, 0), iy2 = Math.Min(iy + step, ry - 1);
      float dzx = (h[iy * rx + ix2] - h[iy * rx + ix]) / 100f, dzy = (h[iy2 * rx + ix] - h[iy * rx + ix]) / 100f;
      double shade = Math.Max(0.25, Math.Min(1.2, 0.85 + (dzx - dzy) / (1.5 * step) * 0.6));
      Color c;
      if (z < 30) c = Color.FromArgb(200, 225, 240);
      else if (z < 185) c = Color.FromArgb(140, 120, 100);
      else if (z > 380) c = Color.FromArgb(245, 245, 250);
      else if (z > 260) c = Color.FromArgb(150, 140, 150);
      else c = Color.FromArgb(130, 190, 100);
      bmp.SetPixel(i, j, Color.FromArgb(Clamp(c.R * shade), Clamp(c.G * shade), Clamp(c.B * shade)));
    }
    bmp.Save(outp);
  }
  static int Clamp(double v) { return (int)Math.Max(0, Math.Min(255, v)); }
}
'@
[HPreview]::Render($Bin, (Join-Path (Get-Location) $Out), $ResX, $ResY, $Step); 'ok'
