# Writes T_CloudNoise.png: a tileable 512 px noise texture for the cloud sea.
# R = big puffs, G = medium detail, B = fine detail. Import into /Sky/Textures (masks, no sRGB).
param([string]$Out = (Join-Path $PSScriptRoot 'T_CloudNoise.png'))
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing;
public static class CloudNoise {
  static double Hash(int x, int y, int seed) { unchecked { uint h = (uint)(x * 374761393 + y * 668265263 + seed * 1442695041); h = (h ^ (h >> 13)) * 1274126177; h ^= h >> 16; return (h & 0xFFFFFF) / (double)0xFFFFFF; } }
  static double Grad(int x, int y, int p, int seed, double dx, double dy) { x = ((x % p) + p) % p; y = ((y % p) + p) % p; double a = Hash(x, y, seed) * Math.PI * 2; return Math.Cos(a) * dx + Math.Sin(a) * dy; }
  // Perlin noise that repeats every p cells.
  static double Noise(double x, double y, int p, int seed) {
    int xi = (int)Math.Floor(x), yi = (int)Math.Floor(y); double tx = x - xi, ty = y - yi;
    double u = tx * tx * tx * (tx * (tx * 6 - 15) + 10), v = ty * ty * ty * (ty * (ty * 6 - 15) + 10);
    double a = Grad(xi, yi, p, seed, tx, ty), b = Grad(xi + 1, yi, p, seed, tx - 1, ty), c = Grad(xi, yi + 1, p, seed, tx, ty - 1), d = Grad(xi + 1, yi + 1, p, seed, tx - 1, ty - 1);
    double ab = a + (b - a) * u, cd = c + (d - c) * u; return ab + (cd - ab) * v;
  }
  static double Fbm(double x, double y, int p, int oct, int seed) { double s = 0, amp = 0.5, n = 0; for (int o = 0; o < oct; o++) { s += amp * Noise(x, y, p, seed + o); n += amp; x *= 2; y *= 2; p *= 2; amp *= 0.5; } return 0.5 + 0.9 * s / n; }
  static int B(double v) { return (int)Math.Max(0, Math.Min(255, v * 255)); }
  public static void Make(string outp) {
    int n = 512; var bmp = new Bitmap(n, n);
    for (int j = 0; j < n; j++) for (int i = 0; i < n; i++) {
      double u = i / (double)n, v = j / (double)n;
      double r = Fbm(u * 4, v * 4, 4, 5, 1), g = Fbm(u * 8, v * 8, 8, 4, 11), b = Fbm(u * 16, v * 16, 16, 3, 21);
      bmp.SetPixel(i, j, Color.FromArgb(B(r), B(g), B(b)));
    }
    bmp.Save(outp);
  }
}
'@
[CloudNoise]::Make($Out); "wrote $Out"
