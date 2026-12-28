// ITQ Revit reader: Revit (or any AIA-layer CAD) floor plans exported to DXF -> the ITQ plan layers ITQ Plan Build reads.
// Every storey is its own DXF (Revit exports each plan view to a file, all on the project's coordinates).
//   walls   : the two faces of a wall are parallel lines (A-WALL exterior, I-WALL interior): every pair of facing lines
//             makes a strip of wall; a face with no face across it stands as a 10 cm wall; their union is the storey's walls
//   doors   : blocks on A-DOOR (Revit names carry the size: "36_ x 84_" = 36" x 84"); windows on A-GLAZ;
//             curtain wall panels on A-GLAZ-CURT (glazing from the floor up)
//   columns : A-COLS outlines; floors: the outer ring of each storey, a slab under every storey and a roof on top
// Polygon booleans and offsets: Clipper2 (c) Angus Johnson, Boost Software License 1.0.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using Clipper2Lib;

namespace ITQRevit4
{
    public class Seg { public double X0, Y0, X1, Y1; public string Layer; public int Src; public Seg(double a, double b, double c, double d, string l, int src = 0) { X0 = a; Y0 = b; X1 = c; Y1 = d; Layer = l; Src = src; } }
    public class Ins { public string Name, Layer; public double X, Y, Sx = 1, Sy = 1, Rot; }
    public class Circ { public double X, Y, R; public string Layer; }
    public class Txt { public double X, Y; public string Text, Layer; }
    public class Block { public string Name; public double Bx, By; public List<Seg> Segs = new List<Seg>(); public List<Ins> Inserts = new List<Ins>(); public List<Circ> Circles = new List<Circ>(); }

    public class Dxf
    {
        public double K = 0.001;
        public List<Seg> Segs = new List<Seg>();
        public List<Ins> Inserts = new List<Ins>();
        public List<Circ> Circles = new List<Circ>();
        public List<Txt> Texts = new List<Txt>();
        public Dictionary<string, Block> Blocks = new Dictionary<string, Block>(StringComparer.OrdinalIgnoreCase);

        static double N(string s) { double v; return double.TryParse(s.Trim(), NumberStyles.Float, CultureInfo.InvariantCulture, out v) ? v : 0.0; }

        public static Dxf Read(string path)
        {
            var d = new Dxf();
            var lines = File.ReadAllLines(path, Encoding.Default);
            string section = "", ent = null;
            Block blk = null;
            var g = new Dictionary<int, string>(); var vx = new List<double>(); var vy = new List<double>();
            string lastVar = "";
            Action flush = () =>
            {
                if (ent == null) return;
                string lay; g.TryGetValue(8, out lay); lay = (lay ?? "").Trim();
                List<Seg> segs = blk != null ? blk.Segs : d.Segs;
                List<Ins> ins = blk != null ? blk.Inserts : d.Inserts;
                List<Circ> circ = blk != null ? blk.Circles : d.Circles;
                Func<int, double> G = c => { string s; return g.TryGetValue(c, out s) ? N(s) : 0.0; };
                if (ent == "LINE") segs.Add(new Seg(G(10), G(20), G(11), G(21), lay));
                else if (ent == "ARC")
                {
                    double cx = G(10), cy = G(20), r = G(40), a0 = G(50), a1 = G(51); if (a1 < a0) a1 += 360;
                    int n = Math.Max(2, (int)Math.Ceiling((a1 - a0) / 10.0));
                    for (int i = 0; i < n; i++)
                    {
                        double t0 = (a0 + (a1 - a0) * i / n) * Math.PI / 180, t1 = (a0 + (a1 - a0) * (i + 1) / n) * Math.PI / 180;
                        segs.Add(new Seg(cx + r * Math.Cos(t0), cy + r * Math.Sin(t0), cx + r * Math.Cos(t1), cy + r * Math.Sin(t1), lay, 1));
                    }
                }
                else if (ent == "CIRCLE") circ.Add(new Circ { X = G(10), Y = G(20), R = G(40), Layer = lay });
                else if ((ent == "TEXT" || ent == "MTEXT") && blk == null)
                {
                    string t; g.TryGetValue(1, out t); t = t ?? "";
                    int k = t.LastIndexOf(';'); if (k >= 0 && t.StartsWith("\\")) t = t.Substring(k + 1);
                    d.Texts.Add(new Txt { X = G(10), Y = G(20), Text = t.Replace("{", "").Replace("}", "").Trim(), Layer = lay });
                }
                else if (ent == "LWPOLYLINE")
                {
                    bool closed = (((int)G(70)) & 1) == 1;
                    for (int i = 0; i + 1 < vx.Count; i++) segs.Add(new Seg(vx[i], vy[i], vx[i + 1], vy[i + 1], lay, 2));
                    if (closed && vx.Count > 2) segs.Add(new Seg(vx[vx.Count - 1], vy[vx.Count - 1], vx[0], vy[0], lay, 2));
                }
                else if (ent == "INSERT")
                {
                    string nm; g.TryGetValue(2, out nm);
                    var I = new Ins { Name = (nm ?? "").Trim(), Layer = lay, X = G(10), Y = G(20), Rot = G(50) };
                    if (g.ContainsKey(41)) I.Sx = G(41); if (g.ContainsKey(42)) I.Sy = G(42);
                    ins.Add(I);
                }
                ent = null; g.Clear(); vx.Clear(); vy.Clear();
            };
            for (int i = 0; i + 1 < lines.Length; i += 2)
            {
                int code; if (!int.TryParse(lines[i].Trim(), out code)) continue;
                string val = lines[i + 1];
                if (code == 0)
                {
                    flush();
                    string v = val.Trim();
                    if (v == "SECTION") { section = ""; continue; }
                    if (v == "ENDSEC") { section = ""; continue; }
                    if (section == "BLOCKS")
                    {
                        if (v == "BLOCK") { blk = new Block(); ent = "BLOCK"; continue; }
                        if (v == "ENDBLK") { if (blk != null && blk.Name != null) d.Blocks[blk.Name] = blk; blk = null; continue; }
                    }
                    if (section == "ENTITIES" || (section == "BLOCKS" && blk != null)) ent = v; else ent = null;
                    continue;
                }
                if (code == 2 && section == "" && ent == null) { section = val.Trim(); continue; }
                if (section == "HEADER")
                {
                    if (code == 9) lastVar = val.Trim();
                    else if (lastVar == "$INSUNITS" && code == 70)
                    {
                        int u = (int)N(val);
                        d.K = u == 1 ? 0.0254 : u == 2 ? 0.3048 : u == 4 ? 0.001 : u == 5 ? 0.01 : u == 6 ? 1.0 : 0.001;
                    }
                    continue;
                }
                if (ent == "BLOCK" && blk != null)
                {
                    if (code == 2) blk.Name = val.Trim();
                    else if (code == 10) blk.Bx = N(val); else if (code == 20) blk.By = N(val);
                    continue;
                }
                if (ent == null) continue;
                if (ent == "LWPOLYLINE" && code == 10) { vx.Add(N(val)); continue; }
                if (ent == "LWPOLYLINE" && code == 20) { vy.Add(N(val)); continue; }
                if (!g.ContainsKey(code)) g[code] = val;
            }
            flush();
            return d;
        }

        // extents of a block's geometry in its own coordinates (nested blocks placed), like ezdxf bbox.extents
        public bool Extents(string name, out double x0, out double y0, out double x1, out double y1, int depth = 0)
        {
            x0 = y0 = double.MaxValue; x1 = y1 = double.MinValue;
            Block b; if (depth > 8 || !Blocks.TryGetValue(name, out b)) return false;
            foreach (var s in b.Segs) { Grow(ref x0, ref y0, ref x1, ref y1, s.X0, s.Y0); Grow(ref x0, ref y0, ref x1, ref y1, s.X1, s.Y1); }
            foreach (var c in b.Circles) { Grow(ref x0, ref y0, ref x1, ref y1, c.X - c.R, c.Y - c.R); Grow(ref x0, ref y0, ref x1, ref y1, c.X + c.R, c.Y + c.R); }
            foreach (var I in b.Inserts)
            {
                double a0, b0, a1, b1;
                if (!Extents(I.Name, out a0, out b0, out a1, out b1, depth + 1)) continue;
                Block nb = Blocks[I.Name];
                double ca = Math.Cos(I.Rot * Math.PI / 180), sa = Math.Sin(I.Rot * Math.PI / 180);
                foreach (var p in new[] { new[] { a0, b0 }, new[] { a1, b0 }, new[] { a1, b1 }, new[] { a0, b1 } })
                {
                    double lx = (p[0] - nb.Bx) * I.Sx, ly = (p[1] - nb.By) * I.Sy;
                    Grow(ref x0, ref y0, ref x1, ref y1, I.X + lx * ca - ly * sa, I.Y + lx * sa + ly * ca);
                }
            }
            return x1 >= x0;
        }
        static void Grow(ref double x0, ref double y0, ref double x1, ref double y1, double x, double y)
        { if (x < x0) x0 = x; if (y < y0) y0 = y; if (x > x1) x1 = x; if (y > y1) y1 = y; }
    }

    public class Opening
    {
        public double Cx, Cy, Ux, Uy, W, H, T0, T1; public string Kind, Name; public bool Curt; public List<int> Trim = new List<int>();
    }

    public static class Geo
    {
        public const int Prec = 4;
        public static PathsD Union(PathsD a) { return Clipper.BooleanOp(ClipType.Union, a, null, FillRule.Positive, Prec); }
        public static PathsD Union(PathsD a, PathsD b) { return Clipper.Union(a, b, FillRule.Positive, Prec); }
        public static PathsD Diff(PathsD a, PathsD b) { return Clipper.Difference(a, b, FillRule.Positive, Prec); }
        public static PathsD Off(PathsD a, double d) { return Clipper.InflatePaths(a, d, JoinType.Miter, EndType.Polygon, 5.0, Prec); }
        public static PathD Quad(double[] p) { var q = new PathD(); for (int i = 0; i < 8; i += 2) q.Add(new PointD(p[i], p[i + 1])); if (Clipper.Area(q) < 0) q.Reverse(); return q; }
        public static double Area(PathD p) { return Math.Abs(Clipper.Area(p)); }
        // point inside a set of paths (outer rings and holes, even-odd)
        public static bool Inside(PathsD W, double x, double y)
        {
            int n = 0;
            foreach (var p in W)
            {
                bool c = false; int m = p.Count;
                for (int i = 0, j = m - 1; i < m; j = i++)
                    if (((p[i].y > y) != (p[j].y > y)) && (x < (p[j].x - p[i].x) * (y - p[i].y) / (p[j].y - p[i].y) + p[i].x)) c = !c;
                if (c) n++;
            }
            return (n & 1) == 1;
        }
        // the pieces of segment a-b inside W, as [t0, t1] distances from a
        public static List<double[]> Inside(PathsD W, double ax, double ay, double bx, double by)
        {
            var ts = new List<double> { 0.0 };
            double dx = bx - ax, dy = by - ay, L = Math.Sqrt(dx * dx + dy * dy);
            foreach (var p in W)
                for (int i = 0, j = p.Count - 1; i < p.Count; j = i++)
                {
                    double ex = p[i].x - p[j].x, ey = p[i].y - p[j].y, den = dx * ey - dy * ex;
                    if (Math.Abs(den) < 1e-12) continue;
                    double fx = p[j].x - ax, fy = p[j].y - ay;
                    double t = (fx * ey - fy * ex) / den, s = (fx * dy - fy * dx) / den;
                    if (t > 0 && t < 1 && s >= 0 && s <= 1) ts.Add(t);
                }
            ts.Add(1.0); ts.Sort();
            var res = new List<double[]>();
            for (int i = 0; i + 1 < ts.Count; i++)
            {
                double tm = (ts[i] + ts[i + 1]) / 2; if (ts[i + 1] - ts[i] < 1e-9) continue;
                if (Inside(W, ax + dx * tm, ay + dy * tm))
                {
                    if (res.Count > 0 && Math.Abs(res[res.Count - 1][1] - ts[i] * L) < 1e-6) res[res.Count - 1][1] = ts[i + 1] * L;
                    else res.Add(new[] { ts[i] * L, ts[i + 1] * L });
                }
            }
            return res;
        }
        public static double DistToPaths(PathsD W, double x, double y)
        {
            double best = double.MaxValue;
            foreach (var p in W) for (int i = 0, j = p.Count - 1; i < p.Count; j = i++) best = Math.Min(best, SegDist(x, y, p[j].x, p[j].y, p[i].x, p[i].y));
            return best;
        }
        public static double SegDist(double x, double y, double ax, double ay, double bx, double by)
        {
            double dx = bx - ax, dy = by - ay, l2 = dx * dx + dy * dy, t = l2 > 0 ? ((x - ax) * dx + (y - ay) * dy) / l2 : 0;
            t = Math.Max(0, Math.Min(1, t)); double px = ax + dx * t - x, py = ay + dy * t - y; return Math.Sqrt(px * px + py * py);
        }
    }

    public class Flight { public double[][] Rect; public int K; public PathD LandingAfter; }
    public class Floor { public string Name; public double Z, H; public PathsD W; public List<Opening> Ops; public PathsD Cols; public List<List<Flight>> Stairs = new List<List<Flight>>(); }

    public static class Reader
    {
        static Regex RxIn = new Regex(@"(\d+(?:\.\d+)?)_?\s*[xX]\s*(\d+(?:\.\d+)?)_");
        static Regex RxMm = new Regex(@"(\d{3,4})\s*[xX]\s*(\d{3,4})");
        static bool SizeOf(string name, out double w, out double h)
        {
            var m = RxIn.Match(name);
            if (m.Success) { w = double.Parse(m.Groups[1].Value, CultureInfo.InvariantCulture) * 0.0254; h = double.Parse(m.Groups[2].Value, CultureInfo.InvariantCulture) * 0.0254; return true; }
            m = RxMm.Match(name);
            if (m.Success) { w = double.Parse(m.Groups[1].Value, CultureInfo.InvariantCulture) * 0.001; h = double.Parse(m.Groups[2].Value, CultureInfo.InvariantCulture) * 0.001; return true; }
            w = h = 0; return false;
        }

        // the wall faces: pairs of parallel facing lines 6..90 cm apart make strips of wall
        static PathsD Strips(List<Seg> L)
        {
            double dmin = 0.06, dmax = 0.9, cell = 1.0;
            var grid = new Dictionary<long, List<int>>();
            Func<int, int, long> key = (a, b) => ((long)a << 32) ^ (uint)b;
            for (int i = 0; i < L.Count; i++)
            {
                var s = L[i];
                int ix0 = (int)Math.Floor((Math.Min(s.X0, s.X1) - dmax) / cell), ix1 = (int)Math.Floor((Math.Max(s.X0, s.X1) + dmax) / cell);
                int iy0 = (int)Math.Floor((Math.Min(s.Y0, s.Y1) - dmax) / cell), iy1 = (int)Math.Floor((Math.Max(s.Y0, s.Y1) + dmax) / cell);
                for (int a = ix0; a <= ix1; a++) for (int b = iy0; b <= iy1; b++) { List<int> l; if (!grid.TryGetValue(key(a, b), out l)) grid[key(a, b)] = l = new List<int>(); l.Add(i); }
            }
            var res = new PathsD();
            for (int i = 0; i < L.Count; i++)
            {
                var l = L[i]; double dx = l.X1 - l.X0, dy = l.Y1 - l.Y0, ln = Math.Sqrt(dx * dx + dy * dy); double ux = dx / ln, uy = dy / ln, nx = -uy, ny = ux;
                var cand = new HashSet<int>();
                int ix0 = (int)Math.Floor(Math.Min(l.X0, l.X1) / cell), ix1 = (int)Math.Floor(Math.Max(l.X0, l.X1) / cell);
                int iy0 = (int)Math.Floor(Math.Min(l.Y0, l.Y1) / cell), iy1 = (int)Math.Floor(Math.Max(l.Y0, l.Y1) / cell);
                for (int a = ix0; a <= ix1; a++) for (int b = iy0; b <= iy1; b++) { List<int> c; if (grid.TryGetValue(key(a, b), out c)) foreach (var j in c) cand.Add(j); }
                double[] bp = null, bn = null;
                foreach (int j in cand)
                {
                    if (j == i) continue;
                    var m = L[j]; double mdx = m.X1 - m.X0, mdy = m.Y1 - m.Y0, mln = Math.Sqrt(mdx * mdx + mdy * mdy);
                    if (Math.Abs(ux * mdy - uy * mdx) / mln > 0.017) continue;
                    double d = (m.X0 - l.X0) * nx + (m.Y0 - l.Y0) * ny;
                    if (Math.Abs(d) < dmin || Math.Abs(d) > dmax) continue;
                    double t0 = (m.X0 - l.X0) * ux + (m.Y0 - l.Y0) * uy, t1 = (m.X1 - l.X0) * ux + (m.Y1 - l.Y0) * uy;
                    double a = Math.Max(0, Math.Min(t0, t1)), b = Math.Min(ln, Math.Max(t0, t1));
                    if (b - a < 0.05) continue;
                    if (d > 0) { if (bp == null || Math.Abs(d) < Math.Abs(bp[0])) bp = new[] { d, a, b }; }
                    else { if (bn == null || Math.Abs(d) < Math.Abs(bn[0])) bn = new[] { d, a, b }; }
                }
                if (bp == null && bn == null)
                {
                    // a wall face with no face across it (a wall the plan draws with one line): a 10 cm wall stands on it
                    if (ln > 0.3) res.Add(Geo.Quad(new[] { l.X0 + nx * 0.05, l.Y0 + ny * 0.05, l.X1 + nx * 0.05, l.Y1 + ny * 0.05, l.X1 - nx * 0.05, l.Y1 - ny * 0.05, l.X0 - nx * 0.05, l.Y0 - ny * 0.05 }));
                    continue;
                }
                foreach (var v in new[] { bp, bn })
                {
                    if (v == null) continue; double d = v[0], a = v[1], b = v[2];
                    res.Add(Geo.Quad(new[] { l.X0 + ux * a, l.Y0 + uy * a, l.X0 + ux * b, l.Y0 + uy * b, l.X0 + ux * b + nx * d, l.Y0 + uy * b + ny * d, l.X0 + ux * a + nx * d, l.Y0 + uy * a + ny * d }));
                }
            }
            return res;
        }


        // ---------- stairs: Revit draws a flight as its riser lines (S-STRS) crossed by the walking path (S-STRS-ANNO)
        // that starts at the UP text. Walking the path from UP gives the flights in order (the riser where the path enters
        // is the bottom edge) and the landings between them; DN stairs belong to the storey below and are skipped.
        static double[] Cross(double ax, double ay, double bx, double by, Seg l)
        {
            double dx = bx - ax, dy = by - ay, ex = l.X1 - l.X0, ey = l.Y1 - l.Y0, den = dx * ey - dy * ex;
            if (Math.Abs(den) < 1e-12) return null;
            double fx = l.X0 - ax, fy = l.Y0 - ay, t = (fx * ey - fy * ex) / den, s = (fx * dy - fy * dx) / den;
            if (t < -1e-6 || t > 1 + 1e-6 || s < -0.02 || s > 1.02) return null;
            return new[] { t, ax + dx * t, ay + dy * t };
        }
        static PathD Hull(List<double[]> pts)
        {
            var p = pts.OrderBy(q => q[0]).ThenBy(q => q[1]).ToList();
            if (p.Count < 3) return null;
            Func<double[], double[], double[], double> cr = (o, a, b) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]);
            var h = new List<double[]>();
            for (int pass = 0; pass < 2; pass++)
            {
                int st = h.Count;
                foreach (var q in p) { while (h.Count >= st + 2 && cr(h[h.Count - 2], h[h.Count - 1], q) <= 1e-9) h.RemoveAt(h.Count - 1); h.Add(q); }
                h.RemoveAt(h.Count - 1); p.Reverse();
            }
            var r = new PathD(); foreach (var q in h) r.Add(new PointD(q[0], q[1])); return r.Count >= 3 ? r : null;
        }
        static List<List<Flight>> ReadStairs(Dxf d, PathsD W)
        {
            double K = d.K; var res = new List<List<Flight>>();
            Func<Seg, Seg> sc = s => new Seg(s.X0 * K, s.Y0 * K, s.X1 * K, s.Y1 * K, s.Layer, s.Src);
            Func<Seg, double> len = s => Math.Sqrt((s.X1 - s.X0) * (s.X1 - s.X0) + (s.Y1 - s.Y0) * (s.Y1 - s.Y0));
            var treads = new List<Seg>();
            foreach (var s0 in d.Segs.Where(s => s.Layer == "S-STRS" && s.Src == 0))
            {
                var s = sc(s0); double l = len(s); if (l < 0.5 || l > 3.0) continue;
                double mx = (s.X0 + s.X1) / 2, my = (s.Y0 + s.Y1) / 2;
                // the nosing line drawn beside every riser is the same step
                if (treads.Any(t => Math.Abs(((t.X1 - t.X0) * (s.Y1 - s.Y0) - (t.Y1 - t.Y0) * (s.X1 - s.X0)) / (len(t) * l)) < 0.02 &&
                                    Geo.SegDist(mx, my, t.X0, t.Y0, t.X1, t.Y1) < 0.045)) continue;
                treads.Add(s);
            }
            var path = d.Segs.Where(s => s.Layer == "S-STRS-ANNO" && s.Src == 0).Select(sc).Where(s => len(s) > 0.05).ToList();
            foreach (var tx in d.Texts.Where(t => t.Layer.StartsWith("S-STRS") && t.Text.Trim().ToUpperInvariant() == "UP"))
            {
                double ux0 = tx.X * K, uy0 = tx.Y * K;
                // the path end nearest the UP text
                int bi = -1; bool rev = false; double bd = 1.2;
                for (int i = 0; i < path.Count; i++)
                {
                    double d0 = Math.Sqrt((path[i].X0 - ux0) * (path[i].X0 - ux0) + (path[i].Y0 - uy0) * (path[i].Y0 - uy0));
                    double d1 = Math.Sqrt((path[i].X1 - ux0) * (path[i].X1 - ux0) + (path[i].Y1 - uy0) * (path[i].Y1 - uy0));
                    if (d0 < bd) { bd = d0; bi = i; rev = false; }
                    if (d1 < bd) { bd = d1; bi = i; rev = true; }
                }
                if (bi < 0) continue;
                // follow the path piece by piece (Revit draws it in short pieces): the straightest way on, never back
                // (the arrow head at its end turns back); pieces in one line make one leg
                var used = new HashSet<int>(); var legs = new List<double[]>();
                int cur = bi; bool r = rev;
                while (cur >= 0)
                {
                    used.Add(cur); var s = path[cur];
                    double ax = r ? s.X1 : s.X0, ay = r ? s.Y1 : s.Y0, bx = r ? s.X0 : s.X1, by = r ? s.Y0 : s.Y1;
                    double dl = Math.Sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay)), dx = (bx - ax) / dl, dy = (by - ay) / dl;
                    if (legs.Count > 0)
                    {
                        var lg = legs[legs.Count - 1]; double px = lg[2] - lg[0], py = lg[3] - lg[1], pl = Math.Sqrt(px * px + py * py);
                        if (Math.Abs((px * dy - py * dx) / pl) < 0.03 && (px * dx + py * dy) > 0) { lg[2] = bx; lg[3] = by; }
                        else legs.Add(new[] { ax, ay, bx, by });
                    }
                    else legs.Add(new[] { ax, ay, bx, by });
                    cur = -1; double best = -0.1;
                    for (int i = 0; i < path.Count; i++)
                    {
                        if (used.Contains(i)) continue;
                        bool r2; double ox, oy;
                        if (Math.Abs(path[i].X0 - bx) < 0.03 && Math.Abs(path[i].Y0 - by) < 0.03) { r2 = false; ox = path[i].X1; oy = path[i].Y1; }
                        else if (Math.Abs(path[i].X1 - bx) < 0.03 && Math.Abs(path[i].Y1 - by) < 0.03) { r2 = true; ox = path[i].X0; oy = path[i].Y0; }
                        else continue;
                        double ol = Math.Sqrt((ox - bx) * (ox - bx) + (oy - by) * (oy - by)); if (ol < 1e-6) continue;
                        double dot = ((ox - bx) * dx + (oy - by) * dy) / ol;
                        if (dot > best) { best = dot; cur = i; r = r2; }
                    }
                    if (cur < 0)
                    {
                        // the path broken by the cut-plane mark: it goes on straight ahead after a short gap
                        double bestG = 1.0;
                        for (int i = 0; i < path.Count; i++)
                        {
                            if (used.Contains(i)) continue;
                            for (int e2 = 0; e2 < 2; e2++)
                            {
                                double qx = e2 == 0 ? path[i].X0 : path[i].X1, qy = e2 == 0 ? path[i].Y0 : path[i].Y1;
                                double ox = e2 == 0 ? path[i].X1 : path[i].X0, oy = e2 == 0 ? path[i].Y1 : path[i].Y0;
                                double along = (qx - bx) * dx + (qy - by) * dy, side = Math.Abs(-(qx - bx) * dy + (qy - by) * dx);
                                double odir = (ox - qx) * dx + (oy - qy) * dy;
                                if (along > 0.01 && along < bestG && side < 0.05 && odir > 0) { bestG = along; cur = i; r = e2 == 1; }
                            }
                        }
                    }
                }
                var flights = new List<Flight>();
                foreach (var g in legs)
                {
                    double lx = g[2] - g[0], ly = g[3] - g[1], ll = Math.Sqrt(lx * lx + ly * ly); double ux = lx / ll, uy = ly / ll;
                    var hits = new List<Tuple<double, double, double, Seg>>();
                    foreach (var t in treads)
                    {
                        double tl = len(t); if (Math.Abs(((t.X1 - t.X0) * ux + (t.Y1 - t.Y0) * uy) / tl) > 0.5) continue;   // across the path
                        var c = Cross(g[0], g[1], g[2], g[3], t); if (c == null) continue;
                        hits.Add(Tuple.Create(c[0] * ll, c[1], c[2], t));
                    }
                    hits = hits.OrderBy(h => h.Item1).ToList();
                    if (hits.Count < 2) continue;
                    // a gap much wider than a tread splits the leg into two flights with a landing between them
                    var spans = new List<double>(); for (int i = 1; i < hits.Count; i++) spans.Add(hits[i].Item1 - hits[i - 1].Item1);
                    var srt = spans.OrderBy(v => v).ToList(); double med = srt[srt.Count / 2];
                    int start = 0;
                    for (int i = 1; i <= hits.Count; i++)
                    {
                        if (i < hits.Count && hits[i].Item1 - hits[i - 1].Item1 < Math.Max(0.45, med * 2.2)) continue;
                        if (i - start >= 2)
                        {
                            var h0 = hits[start]; var hn = hits[i - 1]; var t0 = h0.Item4;
                            double vx = -uy, vy = ux;
                            double s0 = (t0.X0 - h0.Item2) * vx + (t0.Y0 - h0.Item3) * vy, s1 = (t0.X1 - h0.Item2) * vx + (t0.Y1 - h0.Item3) * vy;
                            double a = Math.Min(s0, s1), b = Math.Max(s0, s1);
                            flights.Add(new Flight { K = i - start, Rect = new[] {
                                new[] { h0.Item2 + vx * a, h0.Item3 + vy * a }, new[] { h0.Item2 + vx * b, h0.Item3 + vy * b },
                                new[] { hn.Item2 + vx * b, hn.Item3 + vy * b }, new[] { hn.Item2 + vx * a, hn.Item3 + vy * a } } });
                        }
                        start = i;
                    }
                }
                if (flights.Count == 0) continue;
                // landings: between two flights, from the end of one to the start of the next, out to the wall ahead
                for (int i = 0; i + 1 < flights.Count; i++)
                {
                    var f = flights[i].Rect; var n = flights[i + 1].Rect;
                    double ux = f[3][0] - f[0][0], uy = f[3][1] - f[0][1], ul = Math.Sqrt(ux * ux + uy * uy); ux /= ul; uy /= ul;
                    var pts = new List<double[]> { f[2], f[3], n[0], n[1] };
                    double nu = Math.Max((n[0][0] - f[3][0]) * ux + (n[0][1] - f[3][1]) * uy, (n[1][0] - f[3][0]) * ux + (n[1][1] - f[3][1]) * uy);
                    if (nu < 0.3)
                    {
                        // the next flight turns back beside this one (a U stair): the landing runs on to the wall ahead
                        double mx = (f[2][0] + f[3][0] + n[0][0] + n[1][0]) / 4, my = (f[2][1] + f[3][1] + n[0][1] + n[1][1]) / 4;
                        var hit = Geo.Inside(W, mx + ux * 0.02, my + uy * 0.02, mx + ux * 3.0, my + uy * 3.0);
                        double dd = hit.Count > 0 ? hit[0][0] + 0.02 : Math.Sqrt((f[1][0] - f[0][0]) * (f[1][0] - f[0][0]) + (f[1][1] - f[0][1]) * (f[1][1] - f[0][1]));
                        double dl = dd + (mx - f[3][0]) * ux + (my - f[3][1]) * uy;
                        foreach (var q in new[] { f[2], f[3], n[0], n[1] }) pts.Add(new[] { q[0] + ux * dl, q[1] + uy * dl });
                    }
                    flights[i].LandingAfter = Hull(pts);
                }
                res.Add(flights);
            }
            return res;
        }

        public static Floor ReadFloor(string path, StringBuilder log)
        {
            var d = Dxf.Read(path); double K = d.K;
            var ls = new List<Seg>();
            foreach (var s in d.Segs)
                if ((s.Layer == "A-WALL" || s.Layer == "I-WALL") && s.Src == 0)   // wall faces: lines (arcs here are swings and curves of other things)
                {
                    var q = new Seg(s.X0 * K, s.Y0 * K, s.X1 * K, s.Y1 * K, s.Layer);
                    if (Math.Sqrt((q.X1 - q.X0) * (q.X1 - q.X0) + (q.Y1 - q.Y0) * (q.Y1 - q.Y0)) > 0.02) ls.Add(q);
                }
            var W = Geo.Off(Geo.Union(Geo.Off(Strips(ls), 0.002)), -0.002);
            W = Geo.Union(new PathsD(W.Where(p => Clipper.Area(p) > 0 ? Geo.Area(p) > 0.02 : true)));
            var ops = new List<Opening>();
            foreach (var e in d.Inserts)
            {
                string ly = e.Layer, nm = e.Name;
                if (!(ly == "A-DOOR" || ly == "A-GLAZ" || ly == "A-GLAZ-CURT")) continue;
                if (ly == "A-GLAZ-CURT" && nm.IndexOf("Glazed", StringComparison.Ordinal) < 0 && nm.IndexOf("Door", StringComparison.Ordinal) < 0) continue;
                double bx0, by0, bx1, by1; if (!d.Extents(nm, out bx0, out by0, out bx1, out by1)) continue;
                double w, h, sx = Math.Abs(e.Sx), cx = 0;
                bool sz = SizeOf(nm, out w, out h);
                if (!sz) { w = (bx1 - bx0) * K * sx; h = ly != "A-GLAZ" ? 2.4 : 1.5; cx = (bx0 + bx1) / 2 * K * sx; }
                double a = e.Rot * Math.PI / 180, ux = Math.Cos(a), uy = Math.Sin(a);
                if (e.Sx < 0) cx = -cx;
                ops.Add(new Opening { Cx = e.X * K + ux * cx, Cy = e.Y * K + uy * cx, Ux = ux, Uy = uy, W = w, H = h, Kind = ly == "A-DOOR" ? "door" : "win", Name = nm, Curt = ly == "A-GLAZ-CURT" });
            }
            // columns: each closed group of A-COLS lines (or a circle) is a column
            var cl = new PathsD();
            foreach (var s in d.Segs) if (s.Layer == "A-COLS" && s.Src != 2)
                {
                    double x0 = s.X0 * K, y0 = s.Y0 * K, x1 = s.X1 * K, y1 = s.Y1 * K, dx = x1 - x0, dy = y1 - y0, l = Math.Sqrt(dx * dx + dy * dy);
                    if (l < 1e-6) continue; double nx = -dy / l * 0.002, ny = dx / l * 0.002;
                    cl.Add(Geo.Quad(new[] { x0 + nx, y0 + ny, x1 + nx, y1 + ny, x1 - nx, y1 - ny, x0 - nx, y0 - ny }));
                }
            var cols = new PathsD();
            foreach (var p in Geo.Union(cl)) if (Clipper.Area(p) > 0 && Geo.Area(p) > 0.01) cols.Add(p);
            foreach (var c in d.Circles) if (c.Layer == "A-COLS")
                {
                    var p = new PathD(); for (int i = 0; i < 32; i++) p.Add(new PointD(c.X * K + c.R * K * Math.Cos(i * Math.PI / 16), c.Y * K + c.R * K * Math.Sin(i * Math.PI / 16))); cols.Add(p);
                }
            cols = Geo.Union(cols);
            cols = new PathsD(cols.Where(p => Clipper.Area(p) > 0));
            log.AppendLine(Path.GetFileName(path) + ": " + ls.Count + " wall lines, " + ops.Count + " openings, " + cols.Count + " columns");
            var fl = new Floor { W = W, Ops = ops, Cols = cols };
            fl.Stairs = ReadStairs(d, W);
            log.AppendLine("   stairs " + fl.Stairs.Count + " (flights " + fl.Stairs.Sum(x => x.Count) + ")");
            return fl;
        }

        // across the wall at the opening: the wall pieces beside it give its depth; never wider than the gap it stands in
        static double[][] OpeningRect(Opening o, PathsD W)
        {
            double cx = o.Cx, cy = o.Cy, ux = o.Ux, uy = o.Uy, nx = -uy, ny = ux, hw = o.W / 2;
            var probe = new List<double[]>();
            foreach (int s in new[] { -1, 1 })
            {
                double px = cx + ux * s * (hw + 0.08), py = cy + uy * s * (hw + 0.08);
                foreach (var g in Geo.Inside(W, px - nx * 1.2, py - ny * 1.2, px + nx * 1.2, py + ny * 1.2))
                {
                    double len = g[1] - g[0]; if (len < 0.03 || len > 0.9) continue;   // longer = the ray runs along a wall
                    double ta = g[0] - 1.2, tb = g[1] - 1.2;
                    if (Math.Min(Math.Abs(ta), Math.Abs(tb)) < 0.7 || (ta <= 0 && 0 <= tb)) probe.Add(new[] { ta, tb });
                }
            }
            double t0, t1;
            if (probe.Count == 0) { t0 = -0.1; t1 = 0.1; }
            else
            {
                // the wall depth both sides share (a side that runs on along a crossing wall is deeper than the wall)
                t0 = probe.Max(p => p[0]); t1 = probe.Min(p => p[1]);
                if (t1 - t0 < 0.05)
                {
                    t0 = probe.Min(p => p[0]); t1 = probe.Max(p => p[1]);
                    if (t1 - t0 > 0.9) { var b = probe.OrderByDescending(p => p[1] - p[0]).First(); t0 = b[0]; t1 = b[1]; }
                }
            }
            double tm = (t0 + t1) / 2, mx = cx + nx * tm, my = cy + ny * tm;
            var Wi = Geo.Off(W, -0.005);
            if (!Geo.Inside(Wi, mx, my))
            {
                double[] span = new double[2]; bool ok = true;
                for (int k = 0; k < 2; k++)
                {
                    int s = k == 0 ? -1 : 1;
                    var hit = Geo.Inside(Wi, mx, my, mx + ux * s * (hw + 0.3), my + uy * s * (hw + 0.3));
                    if (hit.Count == 0) { ok = false; break; }
                    span[k] = hit[0][0];
                }
                if (ok && span[0] + span[1] + 0.01 < o.W && span[0] + span[1] > 0.25)
                {
                    o.W = span[0] + span[1]; double sh = (span[1] - span[0]) / 2;
                    cx = mx + ux * sh - nx * tm; cy = my + uy * sh - ny * tm; o.Cx = cx; o.Cy = cy; hw = o.W / 2;
                }
            }
            o.T0 = t0; o.T1 = t1;
            return Rect(cx, cy, ux, uy, hw, t0, t1);
        }
        static double[][] Rect(double cx, double cy, double ux, double uy, double hw, double t0, double t1)
        {
            double nx = -uy, ny = ux;
            return new[] { new[] { cx - ux * hw + nx * t0, cy - uy * hw + ny * t0 }, new[] { cx + ux * hw + nx * t0, cy + uy * hw + ny * t0 },
                           new[] { cx + ux * hw + nx * t1, cy + uy * hw + ny * t1 }, new[] { cx - ux * hw + nx * t1, cy - uy * hw + ny * t1 } };
        }
        static PathD Reversed(PathD p) { var q = new PathD(p); q.Reverse(); return q; }
        static PathD ToPath(double[][] r) { var p = new PathD(); foreach (var q in r) p.Add(new PointD(q[0], q[1])); return p; }

        // every written ring is a simple ring: no self-touching, no slivers, no near-duplicate vertices
        static PathsD Clean(PathsD g)
        {
            g = Geo.Off(Geo.Off(Geo.Union(g), 0.002), -0.002);
            g = Geo.Off(Geo.Off(g, -0.004), 0.004);
            return Clipper.SimplifyPaths(g, 0.005, true);
        }
        static List<PathD> SplitRing(PathD r)
        {
            var seen = new Dictionary<string, int>();
            for (int i = 0; i < r.Count; i++)
            {
                string k = Math.Round(r[i].x, 4).ToString(CultureInfo.InvariantCulture) + "," + Math.Round(r[i].y, 4).ToString(CultureInfo.InvariantCulture);
                int j;
                if (seen.TryGetValue(k, out j))
                {
                    var a = new PathD(r.GetRange(j, i - j)); var b = new PathD(r.GetRange(0, j)); b.AddRange(r.GetRange(i, r.Count - i));
                    var res = SplitRing(a); res.AddRange(SplitRing(b)); return res;
                }
                seen[k] = i;
            }
            return r.Count >= 3 && Geo.Area(r) > 1e-4 ? new List<PathD> { r } : new List<PathD>();
        }
        static List<PathD> Rings(PathsD g)
        {
            var res = new List<PathD>();
            foreach (var p in Clean(g)) { if (p.Count < 3 || Geo.Area(p) < 1e-3 && Clipper.Area(p) > 0) continue; res.AddRange(SplitRing(p)); }
            return res;
        }
        static PathsD Outers(PathsD g) { return new PathsD(g.Where(p => Clipper.Area(p) > 0)); }

        public static string Convert(string spec, string outPath)
        {
            // spec: one storey a line - "path|z|h" (z = floor level, h = storey height, meters)
            var log = new StringBuilder();
            var floors = new List<Floor>();
            foreach (var line in spec.Split(new[] { '\n', '\r' }, StringSplitOptions.RemoveEmptyEntries))
            {
                var a = line.Split(new[] { '|' }); if (a.Length < 3) continue;
                var f = ReadFloor(a[0].Trim(), log);
                f.Name = Path.GetFileNameWithoutExtension(a[0].Trim());
                f.Z = double.Parse(a[1], CultureInfo.InvariantCulture); f.H = double.Parse(a[2], CultureInfo.InvariantCulture);
                floors.Add(f);
            }
            var w = new DxfOut();
            PathsD prevSlab = null, prevVoid = null;
            int nOpen = 0, nJamb = 0, nFlight = 0, nPart = 0;
            foreach (var fl in floors)
            {
                double z = fl.Z, h = fl.H; var W = fl.W; var ops = fl.Ops;
                // openings in one line that overlap (panel blocks whose extents run past the panel) meet at the middle
                for (int i = 0; i < ops.Count; i++)
                    for (int j = i + 1; j < ops.Count; j++)
                    {
                        var a = ops[i]; var b = ops[j];
                        if (Math.Abs(a.Ux * b.Uy - a.Uy * b.Ux) > 0.02) continue;
                        double dx = b.Cx - a.Cx, dy = b.Cy - a.Cy, along = dx * a.Ux + dy * a.Uy, side = Math.Abs(-dx * a.Uy + dy * a.Ux);
                        if (side > 0.15) continue;
                        double ov = (a.W + b.W) / 2 - Math.Abs(along);
                        if (ov <= 0.001 || Math.Abs(along) < 0.05) continue;
                        int sg = along > 0 ? 1 : -1;
                        a.W -= ov / 2; a.Cx -= a.Ux * sg * ov / 4; a.Cy -= a.Uy * sg * ov / 4;
                        b.W -= ov / 2; b.Cx += a.Ux * sg * ov / 4; b.Cy += a.Uy * sg * ov / 4;
                    }
                // an opening end with no wall beside it (curtain panels side by side, a door in a gap the plan leaves)
                // gets a jamb / mullion: the opening gives 4 cm at that end and a piece of wall stands there (12 cm past
                // the end, cut back by any opening next to it, so two panels side by side keep an 8 cm mullion)
                var Wb = Geo.Off(W, 0.01);
                var jambs = new PathsD();
                foreach (var o in ops)
                {
                    OpeningRect(o, W);
                    double nx = -o.Uy, ny = o.Ux, hw = o.W / 2, tm = (o.T0 + o.T1) / 2;
                    foreach (int s in new[] { -1, 1 })
                    {
                        double ex = o.Cx + o.Ux * s * (hw + 0.04) + nx * tm, ey = o.Cy + o.Uy * s * (hw + 0.04) + ny * tm;
                        if (Geo.Inside(Wb, ex, ey)) continue;
                        double a0 = hw - 0.04, a1 = hw + 0.12;
                        jambs.Add(Geo.Quad(new[] { o.Cx + o.Ux * s * a0 + nx * o.T0, o.Cy + o.Uy * s * a0 + ny * o.T0, o.Cx + o.Ux * s * a1 + nx * o.T0, o.Cy + o.Uy * s * a1 + ny * o.T0,
                                                   o.Cx + o.Ux * s * a1 + nx * o.T1, o.Cy + o.Uy * s * a1 + ny * o.T1, o.Cx + o.Ux * s * a0 + nx * o.T1, o.Cy + o.Uy * s * a0 + ny * o.T1 }));
                        o.Trim.Add(s); nJamb++;
                    }
                }
                if (jambs.Count > 0) W = Geo.Union(W, jambs);
                var rects = new List<double[][]>();
                int k = 0;
                foreach (var o in ops)
                {
                    double[][] r;
                    if (o.Trim.Count > 0)
                    {
                        double ww = o.W - 0.04 * o.Trim.Count, dd = 0.02 * ((o.Trim.Contains(1) ? 1 : 0) - (o.Trim.Contains(-1) ? 1 : 0));
                        r = Rect(o.Cx - o.Ux * dd, o.Cy - o.Uy * dd, o.Ux, o.Uy, ww / 2, o.T0, o.T1);
                    }
                    else r = OpeningRect(o, W);
                    rects.Add(r);
                    double sill = (o.Kind == "door" || o.Curt) ? 0.0 : 0.9;
                    double hh = o.Curt ? h - 0.15 : Math.Min(o.H, h - 0.1 - sill);
                    w.Poly("ITQ-OPEN", ToPath(r), z + sill, hh);
                    k++;
                    string tag = (o.Kind == "door" ? "D" : "W") + k;
                    double tcx = r.Average(q => q[0]), tcy = r.Average(q => q[1]);
                    w.Text("ITQ-OPEN", tag + " " + o.Kind + " E=" + (o.Curt ? "+" : "0") + " D=" + (Math.Atan2(o.Uy, o.Ux) * 180 / Math.PI).ToString("0.00", CultureInfo.InvariantCulture), tcx, tcy, z + sill);
                    nOpen++;
                }
                // walls: gapped at every opening (the tool fills below the sill / over the head)
                var cut = Geo.Off(new PathsD(rects.Select(ToPath)), 0.003);
                var Wg = rects.Count > 0 ? Geo.Diff(W, cut) : W;
                foreach (var r in Rings(Wg)) w.Poly("ITQ-WALL", r, z, h);
                foreach (var c in fl.Cols) foreach (var r in Rings(new PathsD { c })) w.Poly("ITQ-PIER", r, z, h);
                // the storey's floor: the outer ring of its walls, every part (wings joined only through a gap stay apart)
                var all = new PathsD(W); foreach (var r in rects) all.Add(ToPath(r)); all.AddRange(fl.Cols);
                var whole = Geo.Off(Geo.Off(Geo.Union(all), 2.0), -2.0);
                var slab = Geo.Union(new PathsD(Outers(whole).Where(p => Geo.Area(p) > 4.0)));
                // the floor of this storey is also the roof of the part of the storey below that sticks out
                var under = prevSlab != null ? Geo.Union(prevSlab, slab) : slab;
                // the stairwell of the storey below goes through this floor
                if (prevVoid != null && prevVoid.Count > 0) under = Geo.Diff(under, prevVoid);
                foreach (var r in Rings(under)) w.Poly("ITQ-SLAB", r, z - 0.25, 0.25);
                prevSlab = slab;
                // stairs of this storey: the storey height shared by the flights as their risers, a landing between flights
                prevVoid = new PathsD();
                foreach (var st in fl.Stairs)
                {
                    // a stair whose risers reach the next floor shares the storey height among them; one cut by the plan's
                    // cut plane (the rest not drawn) keeps standard risers for the part drawn
                    int tot = st.Sum(f => f.K); double zc = z;
                    double rStd = h / Math.Max(1, Math.Round(h / 0.175));
                    bool full = tot * rStd >= h * 0.9;
                    if (!full) nPart++;
                    foreach (var f in st)
                    {
                        double rise = full ? h * f.K / tot : f.K * rStd;
                        w.Poly("ITQ-STAIR", ToPath(f.Rect), zc, rise);
                        prevVoid.Add(ToPath(f.Rect));
                        zc += rise;
                        if (f.LandingAfter != null) { w.Poly("ITQ-SLAB", f.LandingAfter, zc - 0.2, 0.2); prevVoid.Add(f.LandingAfter); }
                        nFlight++;
                    }
                }
                prevVoid = prevVoid.Count > 0 ? Geo.Off(Geo.Union(new PathsD(prevVoid.Select(q => Clipper.Area(q) < 0 ? Reversed(q) : q))), 0.02) : prevVoid;
                foreach (var p in Outers(slab)) foreach (var r in Rings(new PathsD { p })) w.Poly("ITQ-OUTLINE", r, z, h);
                log.AppendLine(fl.Name + ": z " + z.ToString(CultureInfo.InvariantCulture) + ", wall rings " + Rings(Wg).Count + ", openings " + ops.Count + ", slab " + Math.Round(slab.Sum(p => Clipper.Area(p)), 1).ToString(CultureInfo.InvariantCulture) + " m2");
            }
            if (floors.Count > 0 && prevSlab != null)
            {
                var top = floors[floors.Count - 1];
                foreach (var r in Rings(prevSlab)) w.Poly("ITQ-SLAB", r, top.Z + top.H, 0.3);
            }
            w.Save(outPath);
            log.AppendLine("openings " + nOpen + ", jambs / mullions added " + nJamb + ", stair flights " + nFlight + (nPart > 0 ? " (" + nPart + " stairs go on above the plan's cut plane: only the drawn part is built)" : ""));
            return log.ToString();
        }
    }

    public class DxfOut
    {
        StringBuilder sb = new StringBuilder();
        static string F(double v) { return v.ToString("0.######", CultureInfo.InvariantCulture); }
        void P(int c, string v) { sb.Append(c).Append("\r\n").Append(v).Append("\r\n"); }
        public void Poly(string layer, PathD r, double elev, double thick)
        {
            P(0, "LWPOLYLINE"); P(8, layer); P(90, r.Count.ToString()); P(70, "1"); P(38, F(elev)); P(39, F(thick));
            foreach (var q in r) { P(10, F(q.x)); P(20, F(q.y)); }
        }
        public void Text(string layer, string text, double x, double y, double z)
        { P(0, "TEXT"); P(8, layer); P(10, F(x)); P(20, F(y)); P(30, F(z)); P(40, "0.08"); P(1, text); }
        public void Save(string path)
        {
            var o = new StringBuilder();
            o.Append("0\r\nSECTION\r\n2\r\nENTITIES\r\n").Append(sb).Append("0\r\nENDSEC\r\n0\r\nEOF\r\n");
            File.WriteAllText(path, o.ToString(), Encoding.ASCII);
        }
    }
}
