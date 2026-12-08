// Generates the Cloudhaven heightmap: one float32 height (world cm) per landscape vertex,
// row by row (index = Y * ResX + X, the layout LandscapeEditorSubsystem.SetHeightmapData expects).
// Features are placed in the pixel space of the Cloudhaven map sketch
// (https://claude.ai/artifact/LwSc4oL7VLvRPCmNidfPrF): px grows east, py grows south.
// Run with Art/Terrain/make_cloudhaven.ps1.
using System;
using System.Collections.Generic;
using System.IO;

public static class Cloudhaven
{
    // Landscape layout (must match make_cloudhaven_landscape.py).
    public const int ResX = 13 * 126 + 1;    // along world X (north)
    public const int ResY = 15 * 126 + 1;    // along world Y (east)
    public const double Quad = 1.5;         // metres per quad
    public const double PlainZ = 200.0;     // metres: height of the island's low ground
    public const double FloorZ = -100.0;    // metres: bottom of the cliffs, under the cloud sea and the ocean
    public const double MetresPerPx = 2.96; // map scale
    public const double LakeLevel = -19.5;  // metres above PlainZ: the mountain lake's water surface
    public const double LakePx = 425, LakePy = 372; // lake centre on the map, on Cloudpeak's lower south slope

    static readonly double[,] Outline = {
        {82,428},{70,330},{100,230},{160,160},{236,132},{330,95},{422,122},{500,102},{598,78},
        {696,108},{772,170},{840,230},{880,340},{868,468},{848,574},{810,670},{722,728},
        {640,780},{558,758},{478,798},{392,838},{276,818},{198,750},{122,684},{96,556}
    };
    static readonly double[,] RiverWest = { {LakePx,LakePy},{418,400},{405,425},{335,452},{260,468},{180,463},{120,460},{60,470} };
    static readonly double[,] RiverEast = { {690,300},{760,316},{830,342},{905,368} };
    static readonly double[,] DryDock = { {695,352},{788,342},{801,428},{705,441} };
    // Zone outlines (map px), each a soft blob.
    static readonly double[,] CliffsZone = { {115,215},{165,150},{240,125},{300,135},{335,205},{315,300},{240,345},{160,335},{118,290} };
    static readonly double[,] TownZone = { {380,635},{470,615},{565,628},{605,690},{560,770},{470,800},{390,775},{360,705} };
    static readonly double[,] YardZone = { {645,330},{740,305},{825,312},{855,400},{840,475},{740,500},{675,490},{640,410} };
    static readonly double[,] FieldsZone = { {130,505},{250,485},{370,520},{395,610},{340,665},{220,670},{135,630} };
    static readonly double[,] ForestZone = { {405,180},{500,160},{620,170},{650,240},{610,300},{500,305},{420,280} };

    static List<double[]> coast, dock, cliffsZ, townZ, yardZ, fieldsZ, forestZ, river, riverE;

    public static void Generate(string path)
    {
        coast = Smooth(Outline, 12, true);
        dock = Smooth(DryDock, 1, true);
        cliffsZ = Smooth(CliffsZone, 8, true);
        townZ = Smooth(TownZone, 8, true);
        yardZ = Smooth(YardZone, 8, true);
        fieldsZ = Smooth(FieldsZone, 8, true);
        forestZ = Smooth(ForestZone, 8, true);
        river = Smooth(RiverWest, 10, false);
        riverE = Smooth(RiverEast, 10, false);
        var data = new float[ResX * ResY];
        double halfX = (ResX - 1) * Quad / 2, halfY = (ResY - 1) * Quad / 2;
        System.Threading.Tasks.Parallel.For(0, ResY, iy =>
        {
            for (int ix = 0; ix < ResX; ix++)
            {
                double xm = ix * Quad - halfX, ym = iy * Quad - halfY; // metres from centre
                double px = 475 + ym / MetresPerPx, py = 450 - xm / MetresPerPx;
                data[iy * ResX + ix] = (float)(Height(px, py, xm, ym) * 100.0);
            }
        });
        using (var w = new BinaryWriter(File.Create(path)))
            foreach (var f in data) w.Write(f);
    }

    // Writes one line per rock placement along the cliff edge: world X, Y (cm), rim height (cm),
    // yaw of the outward direction (degrees, world). Used by Art/Terrain/place_cliff_rocks.py.
    public static void EdgePlacements(string path, double spacingM)
    {
        Generate(Path.Combine(Path.GetTempPath(), "cloudhaven_tmp.bin"));
        var lines = new List<string>();
        double along = 0, next = 0;
        for (int i = 0; i + 1 < coast.Count; i++)
        {
            double ax = coast[i][0], ay = coast[i][1], bx = coast[i + 1][0], by = coast[i + 1][1];
            double seg = Dist(ax, ay, bx, by) * MetresPerPx;
            while (next <= along + seg && seg > 0)
            {
                double t = (next - along) / seg;
                double px = ax + (bx - ax) * t, py = ay + (by - ay) * t;
                double tx = (bx - ax) / (seg / MetresPerPx), ty = (by - ay) / (seg / MetresPerPx);
                double nx = ty, ny = -tx;  // a normal in px space; flip it to point outward
                if (Inside(coast, px + nx * 3, py + ny * 3)) { nx = -nx; ny = -ny; }
                // Walk outward until the ground falls away: that is the real (wobbly) rim.
                double rim = double.NaN, edgeOff = 0;
                for (double o = -45; o <= 45; o += 1.5)
                {
                    double qx = px + nx * o / MetresPerPx, qy = py + ny * o / MetresPerPx;
                    double h = HeightAt(qx, qy);
                    if (double.IsNaN(rim)) rim = h;
                    if (h < rim - 12) { edgeOff = o - 1.5; break; }
                    rim = Math.Max(rim, h); edgeOff = o;
                }
                double ex = px + nx * edgeOff / MetresPerPx, ey = py + ny * edgeOff / MetresPerPx;
                double top = HeightAt(px + nx * (edgeOff - 4) / MetresPerPx, py + ny * (edgeOff - 4) / MetresPerPx);
                double wx = (450 - ey) * MetresPerPx * 100, wy = (ex - 475) * MetresPerPx * 100;
                double yaw = Math.Atan2(nx, -ny) * 180 / Math.PI; // world dir = (-ny, nx)
                lines.Add(string.Format(System.Globalization.CultureInfo.InvariantCulture, "{0:F0},{1:F0},{2:F0},{3:F1}", wx, wy, top * 100, yaw));
                next += spacingM;
            }
            along += seg;
        }
        File.WriteAllLines(path, lines);
    }
    // Writes the water courses for Art/Terrain/place_water.py, one line per point:
    // name, world X, Y (cm from the island centre), water surface Z (cm). The surface follows the lowest
    // ground near the bed and never rises downstream. "lake" is one line: centre X, Y, surface Z.
    public static void WaterPaths(string path)
    {
        Generate(Path.Combine(Path.GetTempPath(), "cloudhaven_tmp.bin"));
        var lines = new List<string>();
        var ci = System.Globalization.CultureInfo.InvariantCulture;
        foreach (var course in new[] { Tuple.Create("west", river), Tuple.Create("east", riverE) })
        {
            double last = double.MaxValue, along = 0, next = 0; bool done = false; double lastLow = double.MaxValue;
            var l = course.Item2;
            for (int i = 0; i + 1 < l.Count && !done; i++)
            {
                double seg = Dist(l[i][0], l[i][1], l[i + 1][0], l[i + 1][1]) * MetresPerPx;
                while (next <= along + seg && seg > 0 && !done)
                {
                    double t = (next - along) / seg;
                    double px = l[i][0] + (l[i + 1][0] - l[i][0]) * t, py = l[i][1] + (l[i + 1][1] - l[i][1]) * t;
                    double low = double.MaxValue;
                    for (int a = 0; a < 12; a++)
                        for (double r = 0; r <= 6; r += 3)
                            low = Math.Min(low, HeightAt(px + Math.Cos(a * Math.PI / 6) * r / MetresPerPx, py + Math.Sin(a * Math.PI / 6) * r / MetresPerPx));
                    double surf = Math.Min(last, low + 1.2);
                    if (course.Item1 == "west" && Dist(px, py, LakePx, LakePy) < 17 * 1.35) surf = PlainZ + LakeLevel; // whole basin, incl. its deep floor
                    bool inLake = course.Item1 == "west" && Dist(px, py, LakePx, LakePy) < 17 * 1.6;
                    if (!inLake && lastLow < double.MaxValue && low < lastLow - 10)
                    {
                        // The ground falls away: this is the waterfall over the island's edge.
                        lines.Add(string.Format(ci, "fall_{0},{1:F0},{2:F0},{3:F0}", course.Item1, (450 - py) * MetresPerPx * 100, (px - 475) * MetresPerPx * 100, last * 100));
                        done = true; break;
                    }
                    last = surf; if (!inLake) lastLow = low;
                    lines.Add(string.Format(ci, "{0},{1:F0},{2:F0},{3:F0}", course.Item1, (450 - py) * MetresPerPx * 100, (px - 475) * MetresPerPx * 100, surf * 100));
                    next += 12;
                }
                along += seg;
            }
        }
        lines.Add(string.Format(ci, "lake,{0:F0},{1:F0},{2:F0}", (450 - LakePy) * MetresPerPx * 100, (LakePx - 475) * MetresPerPx * 100, (PlainZ + LakeLevel) * 100));
        File.WriteAllLines(path, lines);
    }

    static double HeightAt(double px, double py)
    {
        double ym = (px - 475) * MetresPerPx, xm = (450 - py) * MetresPerPx;
        return Height(px, py, xm, ym);
    }

    // Soft mask of a zone: 1 well inside, 0 outside, with a wobbly border softPx wide.
    static double Zone(List<double[]> poly, double px, double py, double xm, double ym, double softPx, int seed)
    {
        double sd = DistToPolyline(poly, px, py, true) * (Inside(poly, px, py) ? 1 : -1);
        sd += 14 * (Fbm(xm / 110, ym / 110, 3, seed) - 0.5);
        return SmoothStep(-softPx, softPx, sd);
    }

    static double Height(double px, double py, double xm, double ym)
    {
        // Signed distance to the coast in metres (positive inside), with a wobble so the cliff line is not a clean curve.
        double d = DistToPolyline(coast, px, py, true) * (Inside(coast, px, py) ? 1 : -1) * MetresPerPx;
        d += 22 * (Fbm(xm / 120, ym / 120, 4, 11) - 0.5);

        // Base ground: broad hills and valleys, plus small bumps.
        double h = 60 * (Fbm(xm / 500, ym / 500, 4, 1) - 0.35) + 26 * (Ridged(xm / 320, ym / 320, 3, 16) - 0.35) + 4 * Fbm(xm / 70, ym / 70, 3, 2);
        // Rise gently towards the north, so the mountain side stands above the harbour.
        h += 30 * SmoothStep(700, 150, py);

        // Windmill Fields: long soft rolling hills.
        double fields = Zone(fieldsZ, px, py, xm, ym, 35, 21);
        h = Lerp(h, 6 + 14 * Fbm(xm / 260, ym / 260, 3, 3), fields * 0.8);
        // Whisperwood: bumpier forest hills.
        double forest = Zone(forestZ, px, py, xm, ym, 30, 22);
        h += forest * 16 * (Fbm(xm / 110, ym / 110, 4, 4) - 0.3);
        // Cliff Caves: a raised plateau of stepped cliffs.
        double cliffs = Zone(cliffsZ, px, py, xm, ym, 14, 23);
        if (cliffs > 0)
        {
            double raw = 52 + 30 * Fbm(xm / 160, ym / 160, 4, 5);
            double step = 12;
            double frac = (raw % step) / step;
            double terr = Math.Floor(raw / step) * step + step * SmoothStep(0.72, 1.0, frac);
            h = Lerp(h, Math.Max(h, terr), cliffs);
        }
        // Cloudpeak: a ridged mountain with a main peak and two shoulders.
        double wx = xm + 60 * (Fbm(xm / 300, ym / 300, 3, 12) - 0.5), wy = ym + 60 * (Fbm(xm / 300, ym / 300, 3, 13) - 0.5);
        double wpx = 475 + wy / MetresPerPx, wpy = 450 - wx / MetresPerPx;
        double mr = Dist(wpx, wpy, 380, 240) / 185.0;
        double mmask = Math.Pow(SmoothStep(1.0, 0.0, mr), 1.35);
        if (mmask > 0)
        {
            double ridged = Ridged(xm / 260, ym / 260, 5, 6);
            double rock = mmask * (0.35 + 0.75 * ridged) * 470 + 6 * mmask * (Fbm(xm / 30, ym / 30, 3, 7) - 0.5);
            h = Math.Max(h, h * (1 - mmask) + rock);
        }        // Waterfall cliff and lake at the mountain's south foot.
        // The basin sits at the gorge's head, so its water level (LakeLevel) feeds the river.
        double lr = Dist(px, py, LakePx, LakePy) / 17.0;
        // A sharp blend gives the basin near-vertical cliff walls, so the Cloudpeak waterfall drops straight in.
        // Shallow shelf near the shore, deepening towards the middle, so the water reads clear turquoise.
        if (lr < 1.3) h = Lerp(h, LakeLevel - 2.5 - 7.5 * SmoothStep(1.0, 0.3, lr), SmoothStep(1.3, 1.1, lr));
        // Cascade Gorge: a deep gorge with the river at the bottom, deepest towards the edge.
        double gr = DistToPolyline(river, px, py, false) * MetresPerPx;
        double depth = 18 + 22 * SmoothStep(400, 120, px);
        double wall = 1 - SmoothStep(16, 16 + 30 + 20 * Fbm(xm / 60, ym / 60, 2, 14), gr);
        h = Lerp(h, Math.Min(h, -depth), wall);
        double bed = 1 - SmoothStep(5, 13, gr);
        h = Lerp(h, Math.Min(h, -depth - 3), bed);
        // Rust Shipyard: a levelled yard with a sunken dry dock.
        double yard = Zone(yardZ, px, py, xm, ym, 22, 24);
        h = Lerp(h, 7 + 1.2 * Fbm(xm / 50, ym / 50, 2, 8), yard);
        if (Inside(dock, px, py)) h -= 13 * SmoothStep(0, 6, DistToPolyline(dock, px, py, true) * MetresPerPx);
        // East stream down to a small waterfall over the east edge.
        double er = DistToPolyline(riverE, px, py, false) * MetresPerPx;
        h -= 5 * (1 - SmoothStep(3, 12, er));
        // Harbour Town: terraces stepping down to the south dock, with curved, uneven step lines.
        double town = Zone(townZ, px, py, xm, ym, 26, 25);
        if (town > 0)
        {
            double slope = (790 - py + 18 * (Fbm(xm / 150, ym / 150, 2, 15) - 0.5)) / 160.0 * 18.0;
            double step = 4.5;
            double terr = Math.Floor(slope / step) * step + step * SmoothStep(0.8, 1.0, (slope % step) / step);
            h = Lerp(h, 2 + terr, town);
        }
        // Dojo terrace on a round hill above the town.
        double dr = Dist(px, py, 640, 632) / 34.0;
        h = Lerp(h, 22 - 4 * SmoothStep(0.7, 1.0, dr), SmoothStep(1.35, 0.95, dr));

        // Edge: a low rim, then cliffs down into the clouds with ledges.
        double top = PlainZ + h;
        if (d >= 0) return top + 2.5 * (1 - SmoothStep(0, 30, d));
        double drop = SmoothStep(0, 26, -d);
        double ledges = 10 * Fbm(xm / 40, ym / 40, 3, 9) * Math.Sin(drop * Math.PI);
        return Lerp(top, FloorZ, drop) + ledges;
    }

    static double Peak(double px, double py, double cx, double cy, double radiusPx, double height)
    {
        double r = Dist(px, py, cx, cy) / radiusPx;
        if (r >= 1) return 0;
        return height * Math.Pow(1 - r, 1.55);
    }
    // --- helpers ---------------------------------------------------------------------------------

    static double Blend(double px, double py, double x0, double x1, double y0, double y1, double soft)
    {
        double a = SmoothStep(x0 - soft, x0 + soft, px) * (1 - SmoothStep(x1 - soft, x1 + soft, px));
        double b = SmoothStep(y0 - soft, y0 + soft, py) * (1 - SmoothStep(y1 - soft, y1 + soft, py));
        return a * b;
    }
    static double Blend1(double px, double x0, double x1, double soft)
    {
        return SmoothStep(x0 - soft, x0 + soft, px) * (1 - SmoothStep(x1 - soft, x1 + soft, px));
    }
    static double Dist(double ax, double ay, double bx, double by) { return Math.Sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by)); }
    static double Lerp(double a, double b, double t) { return a + (b - a) * t; }
    static double SmoothStep(double e0, double e1, double x)
    {
        double t = Math.Max(0, Math.Min(1, (x - e0) / (e1 - e0)));
        return t * t * (3 - 2 * t);
    }

    static List<double[]> Smooth(double[,] pts, int steps, bool closed)
    {
        int n = pts.GetLength(0);
        var o = new List<double[]>();
        int segs = closed ? n : n - 1;
        for (int i = 0; i < segs; i++)
        {
            int i0 = closed ? (i - 1 + n) % n : Math.Max(i - 1, 0);
            int i2 = closed ? (i + 1) % n : Math.Min(i + 1, n - 1);
            int i3 = closed ? (i + 2) % n : Math.Min(i + 2, n - 1);
            for (int s = 0; s < steps; s++)
            {
                double t = s / (double)steps, t2 = t * t, t3 = t2 * t;
                double[] r = new double[2];
                for (int k = 0; k < 2; k++)
                {
                    double p0 = pts[i0, k], p1 = pts[i, k], p2 = pts[i2, k], p3 = pts[i3, k];
                    r[k] = 0.5 * (2 * p1 + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3);
                }
                o.Add(r);
            }
        }
        if (!closed) o.Add(new[] { pts[n - 1, 0], pts[n - 1, 1] });
        else o.Add(o[0]);
        return o;
    }

    static double DistToPolyline(List<double[]> l, double x, double y, bool closed)
    {
        double best = double.MaxValue;
        for (int i = 0; i + 1 < l.Count; i++)
        {
            double ax = l[i][0], ay = l[i][1], bx = l[i + 1][0], by = l[i + 1][1];
            double vx = bx - ax, vy = by - ay, wx = x - ax, wy = y - ay;
            double t = Math.Max(0, Math.Min(1, (wx * vx + wy * vy) / (vx * vx + vy * vy + 1e-9)));
            double dx = wx - t * vx, dy = wy - t * vy;
            double dd = dx * dx + dy * dy;
            if (dd < best) best = dd;
        }
        return Math.Sqrt(best);
    }

    static bool Inside(List<double[]> l, double x, double y)
    {
        bool c = false;
        for (int i = 0, j = l.Count - 1; i < l.Count; j = i++)
        {
            if (((l[i][1] > y) != (l[j][1] > y)) && (x < (l[j][0] - l[i][0]) * (y - l[i][1]) / (l[j][1] - l[i][1] + 1e-12) + l[i][0]))
                c = !c;
        }
        return c;
    }

    static double Hash(int x, int y, int seed)
    {
        unchecked
        {
            uint h = (uint)(x * 374761393 + y * 668265263 + seed * 1442695041);
            h = (h ^ (h >> 13)) * 1274126177;
            h ^= h >> 16;
            return (h & 0xFFFFFF) / (double)0xFFFFFF;
        }
    }
    // Gradient (Perlin) noise remapped to about 0..1, so there are no grid-aligned blocks.
    static double ValueNoise(double x, double y, int seed)
    {
        int xi = (int)Math.Floor(x), yi = (int)Math.Floor(y);
        double tx = x - xi, ty = y - yi;
        double u = tx * tx * tx * (tx * (tx * 6 - 15) + 10), v = ty * ty * ty * (ty * (ty * 6 - 15) + 10);
        double a = Grad(xi, yi, seed, tx, ty), b = Grad(xi + 1, yi, seed, tx - 1, ty);
        double c = Grad(xi, yi + 1, seed, tx, ty - 1), d = Grad(xi + 1, yi + 1, seed, tx - 1, ty - 1);
        double n = Lerp(Lerp(a, b, u), Lerp(c, d, u), v); // about -0.7..0.7
        return Math.Max(0, Math.Min(1, 0.5 + n * 0.75));
    }
    static double Grad(int x, int y, int seed, double dx, double dy)
    {
        double ang = Hash(x, y, seed) * Math.PI * 2;
        return Math.Cos(ang) * dx + Math.Sin(ang) * dy;
    }    // Ridged multifractal noise in about 0..1: sharp crests and soft valleys.
    static double Ridged(double x, double y, int octaves, int seed)
    {
        double sum = 0, amp = 0.5, f = 1, weight = 1, norm = 0;
        for (int o = 0; o < octaves; o++)
        {
            double n = 1 - Math.Abs(2 * ValueNoise(x * f + 5.7 * o, y * f - 3.3 * o, seed * 31 + o) - 1);
            n *= n;
            n *= weight;
            weight = Math.Max(0, Math.Min(1, n * 1.6));
            sum += n * amp; norm += amp;
            amp *= 0.5; f *= 2.1;
        }
        return sum / norm;
    }
    // Fractal noise in 0..1.
    static double Fbm(double x, double y, int octaves, int seed)
    {
        double sum = 0, amp = 0.5, norm = 0, f = 1;
        for (int o = 0; o < octaves; o++)
        {
            sum += amp * ValueNoise(x * f + 17.3 * o, y * f - 9.1 * o, seed * 31 + o);
            norm += amp; amp *= 0.5; f *= 2.03;
        }
        return sum / norm;
    }
}







