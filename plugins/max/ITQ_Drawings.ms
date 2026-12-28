-- ITQAN Tools | 2D Elevations & Sections (hidden-line drawings from the 3D model)
-- Supported: 3ds Max 2016 - 2027
-- Elevation: the model seen from a side (front, back, left, right or any angle), hidden lines removed.
-- Section:   a vertical cut plane (picked line or a value); the cut parts outlined thick and hatched,
--            what lies beyond the plane drawn as lines, hidden lines removed.
-- Output: splines in the scene (laid flat beside the model, seen from the Top view) and / or a DXF file
--         (AutoCAD 2000) for the shop drawings: in a section the cut is one merged poche outlined on CUT (0.50 mm),
--         thin cut parts (metal, wood, glass) on CUT-THIN, what is seen beyond on BEYOND (gray, 0.00 mm), the
--         hatch on HATCH; an elevation keeps a layer per material. Furniture is left out unless asked for.
-- The heavy work (z-buffer, feature edges, plane cut, loops, hatch) runs in a small C# core compiled once
-- into the ITQAN scripts folder.

global ITQ_DrawingsOpen
global ITQ_DrwRoll
global ITQ_DrwCoreOK = false
global ITQ_DrwCoreErr = ""

global ITQ_DrwSrcL = #(
	"using System;",
	"using System.IO;",
	"using System.Text;",
	"using System.Globalization;",
	"using System.Collections.Generic;",
	"namespace ITQDrw7",
	"{",
	"\tpublic struct Q3 : IEquatable<Q3>",
	"\t{",
	"\t\tpublic long a, b, c;",
	"\t\tpublic Q3(long x, long y, long z) { a = x; b = y; c = z; }",
	"\t\tpublic bool Equals(Q3 o) { return a == o.a && b == o.b && c == o.c; }",
	"\t\tpublic override int GetHashCode() { unchecked { return (int)(a * 73856093L ^ b * 19349663L ^ c * 83492791L); } }",
	"\t}",
	"\tpublic class Core",
	"\t{",
	"\t\tstatic CultureInfo IC = CultureInfo.InvariantCulture;",
	"\t\t// an empty AutoCAD 2000 drawing (layers CUT 0.50, CUT-THIN 0.25, BEYOND / HATCH gray 0.00, ...), gzip + base64:",
	"\t\t// the DXF keeps the layer colours and line weights (an R12 file cannot carry line weights)",
	"\t\tconst string TPL = \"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\";",
	"\t\tstatic string Template()",
	"\t\t{",
	"\t\t\tvar raw = Convert.FromBase64String(TPL);",
	"\t\t\tusing (var ms = new MemoryStream(raw))",
	"\t\t\tusing (var gz = new System.IO.Compression.GZipStream(ms, System.IO.Compression.CompressionMode.Decompress))",
	"\t\t\tusing (var rd = new StreamReader(gz, Encoding.UTF8)) return rd.ReadToEnd();",
	"\t\t}",
	"\t\tstatic string F(double v) { return v.ToString(\"0.#####\", IC); }",
	"\t\t// raster helpers",
	"\t\tstatic int W, H; static double U0, V0, PX;",
	"\t\tstatic void Raster(float[] buf, double ax, double ay, double ad, double bx, double by, double bd, double cx, double cy, double cd)",
	"\t\t{",
	"\t\t\tdouble minx = Math.Min(ax, Math.Min(bx, cx)), maxx = Math.Max(ax, Math.Max(bx, cx));",
	"\t\t\tdouble miny = Math.Min(ay, Math.Min(by, cy)), maxy = Math.Max(ay, Math.Max(by, cy));",
	"\t\t\tint x0 = Math.Max(0, (int)Math.Floor(minx)), x1 = Math.Min(W - 1, (int)Math.Ceiling(maxx));",
	"\t\t\tint y0 = Math.Max(0, (int)Math.Floor(miny)), y1 = Math.Min(H - 1, (int)Math.Ceiling(maxy));",
	"\t\t\tdouble den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);",
	"\t\t\tif (Math.Abs(den) < 1e-12) return;",
	"\t\t\tfor (int y = y0; y <= y1; y++)",
	"\t\t\t{",
	"\t\t\t\tdouble py = y + 0.5;",
	"\t\t\t\tfor (int x = x0; x <= x1; x++)",
	"\t\t\t\t{",
	"\t\t\t\t\tdouble qx = x + 0.5;",
	"\t\t\t\t\tdouble l1 = ((by - cy) * (qx - cx) + (cx - bx) * (py - cy)) / den;",
	"\t\t\t\t\tdouble l2 = ((cy - ay) * (qx - cx) + (ax - cx) * (py - cy)) / den;",
	"\t\t\t\t\tdouble l3 = 1 - l1 - l2;",
	"\t\t\t\t\tif (l1 < -1e-6 || l2 < -1e-6 || l3 < -1e-6) continue;",
	"\t\t\t\t\tfloat d = (float)(l1 * ad + l2 * bd + l3 * cd);",
	"\t\t\t\t\tint k = y * W + x;",
	"\t\t\t\t\tif (d > buf[k]) buf[k] = d;",
	"\t\t\t\t}",
	"\t\t\t}",
	"\t\t}",
	"\t\t// a polygon face (possibly concave) into triangles: ear clipping in its own plane",
	"\t\tstatic List<int[]> Tri(int[] ix, List<double> X, List<double> Y, List<double> Z)",
	"\t\t{",
	"\t\t\tvar res = new List<int[]>();",
	"\t\t\tint n = ix.Length;",
	"\t\t\tif (n == 3) { res.Add(new[] { ix[0], ix[1], ix[2] }); return res; }",
	"\t\t\tdouble nx = 0, ny = 0, nz = 0;",
	"\t\t\tfor (int i = 0; i < n; i++)",
	"\t\t\t{",
	"\t\t\t\tint a = ix[i], b = ix[(i + 1) % n];",
	"\t\t\t\tnx += (Y[a] - Y[b]) * (Z[a] + Z[b]); ny += (Z[a] - Z[b]) * (X[a] + X[b]); nz += (X[a] - X[b]) * (Y[a] + Y[b]);",
	"\t\t\t}",
	"\t\t\tdouble ax = Math.Abs(nx), ay = Math.Abs(ny), az = Math.Abs(nz);",
	"\t\t\tvar px = new double[n]; var py = new double[n];",
	"\t\t\tfor (int i = 0; i < n; i++)",
	"\t\t\t{",
	"\t\t\t\tint v = ix[i];",
	"\t\t\t\tif (az >= ax && az >= ay) { px[i] = X[v]; py[i] = Y[v] * (nz >= 0 ? 1 : -1); }",
	"\t\t\t\telse if (ax >= ay) { px[i] = Y[v]; py[i] = Z[v] * (nx >= 0 ? 1 : -1); }",
	"\t\t\t\telse { px[i] = Z[v]; py[i] = X[v] * (ny >= 0 ? 1 : -1); }",
	"\t\t\t}",
	"\t\t\tvar idx = new List<int>(); for (int i = 0; i < n; i++) idx.Add(i);",
	"\t\t\tint guard = 0;",
	"\t\t\twhile (idx.Count > 3 && guard++ < 4 * n)",
	"\t\t\t{",
	"\t\t\t\tbool cut = false;",
	"\t\t\t\tfor (int k = 0; k < idx.Count; k++)",
	"\t\t\t\t{",
	"\t\t\t\t\tint i0 = idx[(k + idx.Count - 1) % idx.Count], i1 = idx[k], i2 = idx[(k + 1) % idx.Count];",
	"\t\t\t\t\tdouble cr = (px[i1] - px[i0]) * (py[i2] - py[i0]) - (py[i1] - py[i0]) * (px[i2] - px[i0]);",
	"\t\t\t\t\tif (cr <= 1e-14) continue;",
	"\t\t\t\t\tbool inside = false;",
	"\t\t\t\t\tforeach (int j in idx)",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tif (j == i0 || j == i1 || j == i2) continue;",
	"\t\t\t\t\t\tdouble d1 = (px[i1] - px[i0]) * (py[j] - py[i0]) - (py[i1] - py[i0]) * (px[j] - px[i0]);",
	"\t\t\t\t\t\tdouble d2 = (px[i2] - px[i1]) * (py[j] - py[i1]) - (py[i2] - py[i1]) * (px[j] - px[i1]);",
	"\t\t\t\t\t\tdouble d3 = (px[i0] - px[i2]) * (py[j] - py[i2]) - (py[i0] - py[i2]) * (px[j] - px[i2]);",
	"\t\t\t\t\t\tif (d1 > 0 && d2 > 0 && d3 > 0) { inside = true; break; }",
	"\t\t\t\t\t}",
	"\t\t\t\t\tif (inside) continue;",
	"\t\t\t\t\tres.Add(new[] { ix[i0], ix[i1], ix[i2] }); idx.RemoveAt(k); cut = true; break;",
	"\t\t\t\t}",
	"\t\t\t\tif (!cut) break;",
	"\t\t\t}",
	"\t\t\tfor (int k = 1; k + 1 < idx.Count; k++) res.Add(new[] { ix[idx[0]], ix[idx[k]], ix[idx[k + 1]] });",
	"\t\t\treturn res;",
	"\t\t}",
	"\t\t// even-odd scanlines of closed loops; f(u0, u1, v) for every inside run",
	"\t\tstatic List<double[]> Runs(List<double[]> segs, double step, double start, double end)",
	"\t\t{",
	"\t\t\tvar res = new List<double[]>();",
	"\t\t\tvar xs = new List<double>();",
	"\t\t\tfor (double v = start; v <= end; v += step)",
	"\t\t\t{",
	"\t\t\t\txs.Clear();",
	"\t\t\t\tforeach (var s in segs)",
	"\t\t\t\t{",
	"\t\t\t\t\tdouble ya = s[1], yb = s[3];",
	"\t\t\t\t\tif ((ya <= v) != (yb <= v))",
	"\t\t\t\t\t\txs.Add(s[0] + (s[2] - s[0]) * (v - ya) / (yb - ya));",
	"\t\t\t\t}",
	"\t\t\t\tif (xs.Count < 2) continue;",
	"\t\t\t\txs.Sort();",
	"\t\t\t\tfor (int i = 0; i + 1 < xs.Count; i += 2) res.Add(new double[] { xs[i], xs[i + 1], v });",
	"\t\t\t}",
	"\t\t\treturn res;",
	"\t\t}",
	"\t\t// in:  binary geometry (world, scene units); out: text records for MAXScript; dxf: R12 file (or empty)",
	"\t\t// dirx, diry: direction the viewer looks (horizontal); section 1: cut plane at distance cut along that direction",
	"\t\tpublic static string Run(string inPath, string outPath, string dxfPath, double dirx, double diry, int section, double cut,",
	"\t\t\tdouble px, double unitM, double hatchSp, double hatchAng, string matNames, string glassFlags, string levels, string title, double dxfScale)",
	"\t\t{",
	"\t\t\tvar log = new StringBuilder();",
	"\t\t\tvar VX = new List<double>(); var VY = new List<double>(); var VZ = new List<double>();",
	"\t\t\tvar T = new List<int>(); var TM = new List<int>(); var TO = new List<int>();",
	"\t\t\tif (inPath.EndsWith(\".obj\", StringComparison.OrdinalIgnoreCase))",
	"\t\t\t{",
	"\t\t\t\t// the model as Max's own OBJ exporter writes it (fast); glassFlags \"Y\" = written Y-up (x, z, -y)",
	"\t\t\t\tbool yUp = glassFlags == \"Y\";",
	"\t\t\t\tvar mats = new List<string>(); var mIdx = new Dictionary<string, int>();",
	"\t\t\t\tint curM = 0, curO = -1, nObjO = 0;",
	"\t\t\t\tmats.Add(\"0\"); mIdx[\"0\"] = 0;",
	"\t\t\t\tforeach (string raw in File.ReadLines(inPath))",
	"\t\t\t\t{",
	"\t\t\t\t\tif (raw.Length < 2) continue;",
	"\t\t\t\t\tchar c0 = raw[0];",
	"\t\t\t\t\tif (c0 == 'v' && raw[1] == ' ')",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tvar p = raw.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);",
	"\t\t\t\t\t\tdouble x = double.Parse(p[1], IC), y = double.Parse(p[2], IC), z = double.Parse(p[3], IC);",
	"\t\t\t\t\t\tif (yUp) { VX.Add(x); VY.Add(-z); VZ.Add(y); } else { VX.Add(x); VY.Add(y); VZ.Add(z); }",
	"\t\t\t\t\t}",
	"\t\t\t\t\telse if (c0 == 'f' && raw[1] == ' ')",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tvar p = raw.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);",
	"\t\t\t\t\t\tint nvx = VX.Count; var ix = new int[p.Length - 1];",
	"\t\t\t\t\t\tfor (int k = 1; k < p.Length; k++)",
	"\t\t\t\t\t\t{",
	"\t\t\t\t\t\t\tstring t0 = p[k]; int sl = t0.IndexOf('/'); if (sl >= 0) t0 = t0.Substring(0, sl);",
	"\t\t\t\t\t\t\tint v = int.Parse(t0, IC); ix[k - 1] = v < 0 ? nvx + v : v - 1;",
	"\t\t\t\t\t\t}",
	"\t\t\t\t\t\tif (curO < 0) { curO = nObjO++; }",
	"\t\t\t\t\t\tforeach (int[] tr in Tri(ix, VX, VY, VZ)) { T.Add(tr[0]); T.Add(tr[1]); T.Add(tr[2]); TM.Add(curM); TO.Add(curO); }",
	"\t\t\t\t\t}",
	"\t\t\t\t\telse if (raw.StartsWith(\"usemtl\"))",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tstring nm = raw.Length > 7 ? raw.Substring(7).Trim() : \"0\";",
	"\t\t\t\t\t\tif (!mIdx.TryGetValue(nm, out curM)) { curM = mats.Count; mIdx[nm] = curM; mats.Add(nm); }",
	"\t\t\t\t\t}",
	"\t\t\t\t\telse if ((c0 == 'o' || c0 == 'g') && raw[1] == ' ') curO = nObjO++;",
	"\t\t\t\t}",
	"\t\t\t\tvar fl = new StringBuilder();",
	"\t\t\t\tfor (int i = 0; i < mats.Count; i++)",
	"\t\t\t\t{",
	"\t\t\t\t\tstring l = mats[i].ToLowerInvariant();",
	"\t\t\t\t\tstring f = (l.Contains(\"glass\") || l.Contains(\"glazing\")) ? \"1\" : \"0\";",
	"\t\t\t\t\tif (f == \"0\") foreach (string w in new[] { \"metal\", \"iron\", \"steel\", \"alum\", \"wood\", \"walnut\", \"oak\", \"door\", \"frame\", \"rail\" }) if (l.Contains(w)) { f = \"2\"; break; }",
	"\t\t\t\t\tfl.Append(i > 0 ? \"|\" : \"\").Append(f);",
	"\t\t\t\t}",
	"\t\t\t\tmatNames = string.Join(\"|\", mats.ToArray()); glassFlags = fl.ToString();",
	"\t\t\t}",
	"\t\t\telse",
	"\t\t\t{",
	"\t\t\tvar r = new BinaryReader(File.OpenRead(inPath));",
	"\t\t\tint nObj = r.ReadInt32();",
	"\t\t\tfor (int o = 0; o < nObj; o++)",
	"\t\t\t{",
	"\t\t\t\tint nv = r.ReadInt32(); int b0 = VX.Count;",
	"\t\t\t\tfor (int i = 0; i < nv; i++) { VX.Add(r.ReadSingle()); VY.Add(r.ReadSingle()); VZ.Add(r.ReadSingle()); }",
	"\t\t\t\tint nf = r.ReadInt32();",
	"\t\t\t\tfor (int i = 0; i < nf; i++)",
	"\t\t\t\t{",
	"\t\t\t\t\tint a = r.ReadInt32(), b = r.ReadInt32(), c = r.ReadInt32(), m = r.ReadInt32();",
	"\t\t\t\t\tT.Add(b0 + a); T.Add(b0 + b); T.Add(b0 + c); TM.Add(m); TO.Add(o);",
	"\t\t\t\t}",
	"\t\t\t}",
	"\t\t\tr.Close();",
	"\t\t\t}",
	"\t\t\tstring[] mn = matNames.Split('|');",
	"\t\t\tstring[] gf = glassFlags.Split('|');",
	"\t\t\tbool[] isGlass = new bool[mn.Length + 1];",
	"\t\t\tbool[] isThin = new bool[mn.Length + 1];",
	"\t\t\tfor (int i = 0; i < gf.Length && i < isGlass.Length; i++) { isGlass[i] = gf[i] == \"1\"; isThin[i] = gf[i] == \"1\" || gf[i] == \"2\"; }",
	"\t\t\tdouble L = Math.Sqrt(dirx * dirx + diry * diry); dirx /= L; diry /= L;",
	"\t\t\tdouble rx = diry, ry = -dirx;            // right hand of the viewer",
	"\t\t\tint nv0 = VX.Count, nt = TM.Count;",
	"\t\t\tdouble[] U = new double[nv0], Vv = new double[nv0], D = new double[nv0], S = new double[nv0];",
	"\t\t\tfor (int i = 0; i < nv0; i++)",
	"\t\t\t{",
	"\t\t\t\tU[i] = VX[i] * rx + VY[i] * ry; Vv[i] = VZ[i];",
	"\t\t\t\tS[i] = VX[i] * dirx + VY[i] * diry;   // along the view",
	"\t\t\t\tD[i] = -S[i];                           // toward the viewer (bigger = nearer)",
	"\t\t\t}",
	"\t\t\tbool sec = section == 1;",
	"\t\t\t// kept triangles (clipped at the plane in a section) and the cut segments",
	"\t\t\tvar KT = new List<double[]>(); var KM = new List<int>(); var KO = new List<int>();",
	"\t\t\tvar CS = new List<double[]>(); var CM = new List<int>(); var CO = new List<int>();",
	"\t\t\tfor (int t = 0; t < nt; t++)",
	"\t\t\t{",
	"\t\t\t\tint[] id = { T[3 * t], T[3 * t + 1], T[3 * t + 2] };",
	"\t\t\t\tif (!sec) { KT.Add(new double[] { U[id[0]], Vv[id[0]], D[id[0]], U[id[1]], Vv[id[1]], D[id[1]], U[id[2]], Vv[id[2]], D[id[2]] }); KM.Add(TM[t]); KO.Add(TO[t]); continue; }",
	"\t\t\t\tdouble[] s = { S[id[0]] - cut, S[id[1]] - cut, S[id[2]] - cut };",
	"\t\t\t\tif (s[0] < 0 && s[1] < 0 && s[2] < 0) continue;",
	"\t\t\t\tvar poly = new List<double[]>(); var hit = new List<double[]>();",
	"\t\t\t\tfor (int k = 0; k < 3; k++)",
	"\t\t\t\t{",
	"\t\t\t\t\tint a = id[k], b = id[(k + 1) % 3]; double sa = s[k], sb = s[(k + 1) % 3];",
	"\t\t\t\t\tif (sa >= 0) poly.Add(new double[] { U[a], Vv[a], D[a] });",
	"\t\t\t\t\tif ((sa >= 0) != (sb >= 0))",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tdouble f = sa / (sa - sb);",
	"\t\t\t\t\t\tvar p = new double[] { U[a] + (U[b] - U[a]) * f, Vv[a] + (Vv[b] - Vv[a]) * f, D[a] + (D[b] - D[a]) * f };",
	"\t\t\t\t\t\tpoly.Add(p); hit.Add(p);",
	"\t\t\t\t\t}",
	"\t\t\t\t}",
	"\t\t\t\tfor (int k = 1; k + 1 < poly.Count; k++)",
	"\t\t\t\t{",
	"\t\t\t\t\tKT.Add(new double[] { poly[0][0], poly[0][1], poly[0][2], poly[k][0], poly[k][1], poly[k][2], poly[k + 1][0], poly[k + 1][1], poly[k + 1][2] });",
	"\t\t\t\t\tKM.Add(TM[t]); KO.Add(TO[t]);",
	"\t\t\t\t}",
	"\t\t\t\tif (hit.Count == 2 && (Math.Abs(hit[0][0] - hit[1][0]) + Math.Abs(hit[0][1] - hit[1][1])) > 1e-6)",
	"\t\t\t\t{ CS.Add(new double[] { hit[0][0], hit[0][1], hit[1][0], hit[1][1] }); CM.Add(TM[t]); CO.Add(TO[t]); }",
	"\t\t\t}",
	"\t\t\tif (KT.Count == 0) return \"nothing in view\";",
	"\t\t\t// raster",
	"\t\t\tdouble u0 = 1e30, u1 = -1e30, v0 = 1e30, v1 = -1e30;",
	"\t\t\tforeach (var k in KT) for (int j = 0; j < 9; j += 3) { u0 = Math.Min(u0, k[j]); u1 = Math.Max(u1, k[j]); v0 = Math.Min(v0, k[j + 1]); v1 = Math.Max(v1, k[j + 1]); }",
	"\t\t\tdouble pad = 0.2 * unitM; u0 -= pad; v0 -= pad; u1 += pad; v1 += pad;",
	"\t\t\tPX = px;",
	"\t\t\twhile (((u1 - u0) / PX + 1) * ((v1 - v0) / PX + 1) > 60e6) PX *= 1.25;",
	"\t\t\tW = (int)((u1 - u0) / PX) + 1; H = (int)((v1 - v0) / PX) + 1; U0 = u0; V0 = v0;",
	"\t\t\tvar Z = new float[W * H]; var G = new float[W * H];",
	"\t\t\tfor (int i = 0; i < Z.Length; i++) { Z[i] = float.NegativeInfinity; G[i] = float.NegativeInfinity; }",
	"\t\t\tfor (int t = 0; t < KT.Count; t++)",
	"\t\t\t{",
	"\t\t\t\tvar k = KT[t]; var buf = (KM[t] < isGlass.Length && isGlass[KM[t]]) ? G : Z;",
	"\t\t\t\tRaster(buf, (k[0] - u0) / PX, (k[1] - v0) / PX, k[2], (k[3] - u0) / PX, (k[4] - v0) / PX, k[5], (k[6] - u0) / PX, (k[7] - v0) / PX, k[8]);",
	"\t\t\t}",
	"\t\t\tlog.Append(\"raster \" + W + \"x\" + H + \"; \");",
	"\t\t\t// cut loops per object: the inside mask (hides the lines seen through the open cut) and the hatch",
	"\t\t\tbyte[] mask = new byte[W * H];",
	"\t\t\tbyte[] solid = new byte[W * H];          // the cut of the solid parts (walls, slabs, columns...) merged as one poche",
	"\t\t\tvar solidObj = new HashSet<int>();",
	"\t\t\tvar hatch = new List<double[]>();",
	"\t\t\tvar cutLoops = new List<List<double[]>>();",
	"\t\t\tif (sec && CS.Count > 0)",
	"\t\t\t{",
	"\t\t\t\tvar byObj = new Dictionary<int, List<double[]>>();",
	"\t\t\t\tvar hatchOK = new Dictionary<int, bool>();",
	"\t\t\t\tfor (int i = 0; i < CS.Count; i++)",
	"\t\t\t\t{",
	"\t\t\t\t\tList<double[]> lst;",
	"\t\t\t\t\tif (!byObj.TryGetValue(CO[i], out lst)) { lst = new List<double[]>(); byObj[CO[i]] = lst; hatchOK[CO[i]] = false; }",
	"\t\t\t\t\tlst.Add(CS[i]);",
	"\t\t\t\t\tif (!(CM[i] < isThin.Length && isThin[CM[i]])) hatchOK[CO[i]] = true;",
	"\t\t\t\t}",
	"\t\t\t\tdouble ca = Math.Cos(hatchAng * Math.PI / 180), sa = Math.Sin(hatchAng * Math.PI / 180);",
	"\t\t\t\tforeach (var kv in byObj)",
	"\t\t\t\t{",
	"\t\t\t\t\tvar segs = kv.Value;",
	"\t\t\t\t\t// pixel rows",
	"\t\t\t\t\tvar pseg = new List<double[]>();",
	"\t\t\t\t\tforeach (var s in segs) pseg.Add(new double[] { (s[0] - u0) / PX, (s[1] - v0) / PX, (s[2] - u0) / PX, (s[3] - v0) / PX });",
	"\t\t\t\t\tforeach (var run in Runs(pseg, 1.0, 0.5, H - 0.5))",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tint y = (int)run[2]; int xa = Math.Max(0, (int)Math.Ceiling(run[0] - 0.5)), xb = Math.Min(W - 1, (int)Math.Floor(run[1] - 0.5));",
	"\t\t\t\t\t\tfor (int x = xa; x <= xb; x++) { mask[y * W + x] = 1; if (hatchOK[kv.Key]) solid[y * W + x] = 1; }",
	"\t\t\t\t\t}",
	"\t\t\t\t\tif (!hatchOK[kv.Key]) continue;",
	"\t\t\t\t\tsolidObj.Add(kv.Key);",
	"\t\t\t\t\t// hatch: lines along hatchAng, spaced hatchSp (rotate so they run along x)",
	"\t\t\t\t\tvar rseg = new List<double[]>(); double lo = 1e30, hi = -1e30;",
	"\t\t\t\t\tforeach (var s in segs)",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tdouble ya = -s[0] * sa + s[1] * ca, yb = -s[2] * sa + s[3] * ca;",
	"\t\t\t\t\t\trseg.Add(new double[] { s[0] * ca + s[1] * sa, ya, s[2] * ca + s[3] * sa, yb });",
	"\t\t\t\t\t\tlo = Math.Min(lo, Math.Min(ya, yb)); hi = Math.Max(hi, Math.Max(ya, yb));",
	"\t\t\t\t\t}",
	"\t\t\t\t\tdouble st = Math.Floor(lo / hatchSp) * hatchSp + hatchSp * 0.5;",
	"\t\t\t\t\tforeach (var run in Runs(rseg, hatchSp, st, hi))",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tdouble xa = run[0], xb = run[1], y = run[2];",
	"\t\t\t\t\t\thatch.Add(new double[] { xa * ca - y * sa, xa * sa + y * ca, xb * ca - y * sa, xb * sa + y * ca });",
	"\t\t\t\t\t}",
	"\t\t\t\t}",
	"\t\t\t}",
	"\t\t\t// feature edges (welded vertices)",
	"\t\t\tdouble q = 1e-4 * unitM;",
	"\t\t\tvar weld = new Dictionary<Q3, int>(); int[] wid = new int[nv0];",
	"\t\t\tfor (int i = 0; i < nv0; i++)",
	"\t\t\t{",
	"\t\t\t\tvar key = new Q3((long)Math.Round(VX[i] / q), (long)Math.Round(VY[i] / q), (long)Math.Round(VZ[i] / q));",
	"\t\t\t\tint w; if (!weld.TryGetValue(key, out w)) { w = weld.Count; weld[key] = w; }",
	"\t\t\t\twid[i] = w;",
	"\t\t\t}",
	"\t\t\tdouble[] NX = new double[nt], NY = new double[nt], NZ = new double[nt], FAC = new double[nt];",
	"\t\t\tfor (int t = 0; t < nt; t++)",
	"\t\t\t{",
	"\t\t\t\tint a = T[3 * t], b = T[3 * t + 1], c = T[3 * t + 2];",
	"\t\t\t\tdouble ux = VX[b] - VX[a], uy = VY[b] - VY[a], uz = VZ[b] - VZ[a], wx = VX[c] - VX[a], wy = VY[c] - VY[a], wz = VZ[c] - VZ[a];",
	"\t\t\t\tdouble nx = uy * wz - uz * wy, ny = uz * wx - ux * wz, nz = ux * wy - uy * wx, nl = Math.Sqrt(nx * nx + ny * ny + nz * nz);",
	"\t\t\t\tif (nl < 1e-12) { NX[t] = 0; NY[t] = 0; NZ[t] = 0; FAC[t] = -1; continue; }",
	"\t\t\t\tNX[t] = nx / nl; NY[t] = ny / nl; NZ[t] = nz / nl; FAC[t] = -(NX[t] * dirx + NY[t] * diry);",
	"\t\t\t}",
	"\t\t\tvar emap = new Dictionary<long, int>(); var ef = new List<int[]>(); var ev = new List<int[]>();",
	"\t\t\tlong NW = weld.Count + 1;",
	"\t\t\tfor (int t = 0; t < nt; t++)",
	"\t\t\t{",
	"\t\t\t\tif (FAC[t] == -1 && NX[t] == 0 && NY[t] == 0 && NZ[t] == 0) continue;",
	"\t\t\t\tfor (int k = 0; k < 3; k++)",
	"\t\t\t\t{",
	"\t\t\t\t\tint a = T[3 * t + k], b = T[3 * t + (k + 1) % 3]; int wa = wid[a], wb = wid[b];",
	"\t\t\t\t\tif (wa == wb) continue;",
	"\t\t\t\t\tlong key = wa < wb ? wa * NW + wb : wb * NW + wa;",
	"\t\t\t\t\tint ei;",
	"\t\t\t\t\tif (!emap.TryGetValue(key, out ei)) { ei = ef.Count; emap[key] = ei; ef.Add(new int[] { t, -1, 1 }); ev.Add(new int[] { a, b }); }",
	"\t\t\t\t\telse { var e2 = ef[ei]; if (e2[2] == 1) e2[1] = t; e2[2]++; }",
	"\t\t\t\t}",
	"\t\t\t}",
	"\t\t\tdouble cos25 = Math.Cos(25 * Math.PI / 180);",
	"\t\t\tvar outSb = new StringBuilder();",
	"\t\t\tvar dxf = new StringBuilder();",
	"\t\t\tbool doDxf = dxfPath != null && dxfPath.Length > 0;",
	"\t\t\tlong hnd = 0x1000;",
	"\t\t\tvar knownLay = new HashSet<string>(new[] { \"0\", \"DEFPOINTS\", \"CUT\", \"CUT-THIN\", \"BEYOND\", \"HATCH\", \"GROUND\", \"LEVEL\", \"TEXT\", \"TITLE\" });",
	"\t\t\tvar newLay = new List<string>();",
	"\t\t\tFunc<string, string> useLay = delegate (string ly)",
	"\t\t\t{",
	"\t\t\t\tif (!knownLay.Contains(ly.ToUpperInvariant())) { knownLay.Add(ly.ToUpperInvariant()); newLay.Add(ly); }",
	"\t\t\t\treturn ly;",
	"\t\t\t};",
	"\t\t\tFunc<string, string> lay = delegate (string nm)",
	"\t\t\t{",
	"\t\t\t\tvar sb = new StringBuilder();",
	"\t\t\t\tforeach (char ch in nm.ToUpperInvariant()) sb.Append(char.IsLetterOrDigit(ch) || ch == '-' || ch == '_' ? ch : '_');",
	"\t\t\t\tstring x = sb.ToString(); return x.Length == 0 ? \"0\" : (x.Length > 60 ? x.Substring(0, 60) : x);",
	"\t\t\t};",
	"\t\t\tAction<string, double, double, double, double> dl = delegate (string ly, double a, double b, double c, double d)",
	"\t\t\t{",
	"\t\t\t\tif (!doDxf) return;",
	"\t\t\t\tdxf.Append(\"  0\\nLINE\\n  5\\n\" + (hnd++).ToString(\"X\") + \"\\n330\\n17\\n100\\nAcDbEntity\\n  8\\n\" + useLay(ly) + \"\\n100\\nAcDbLine\\n 10\\n\" + F((a - u0) * dxfScale) + \"\\n 20\\n\" + F(b * dxfScale) + \"\\n 30\\n0.0\\n 11\\n\" + F((c - u0) * dxfScale) + \"\\n 21\\n\" + F(d * dxfScale) + \"\\n 31\\n0.0\\n\");",
	"\t\t\t};",
	"\t\t\tAction<string, double, double, double, string, int> dt = delegate (string ly, double a, double b, double h, string s, int al)",
	"\t\t\t{",
	"\t\t\t\toutSb.Append(\"T\\t\" + F(a - u0) + \"\\t\" + F(b) + \"\\t\" + F(h) + \"\\t\" + al + \"\\t\" + s + \"\\n\");",
	"\t\t\t\tif (!doDxf) return;",
	"\t\t\t\tstring pos = \" 10\\n\" + F((a - u0) * dxfScale) + \"\\n 20\\n\" + F(b * dxfScale) + \"\\n 30\\n0.0\\n\";",
	"\t\t\t\tdxf.Append(\"  0\\nTEXT\\n  5\\n\" + (hnd++).ToString(\"X\") + \"\\n330\\n17\\n100\\nAcDbEntity\\n  8\\n\" + useLay(ly) + \"\\n100\\nAcDbText\\n\" + pos + \" 40\\n\" + F(h * dxfScale) + \"\\n  1\\n\" + s + \"\\n\");",
	"\t\t\t\tif (al != 0) dxf.Append(\" 72\\n\" + al + \"\\n 11\\n\" + F((a - u0) * dxfScale) + \"\\n 21\\n\" + F(b * dxfScale) + \"\\n 31\\n0.0\\n\");",
	"\t\t\t\tdxf.Append(\"100\\nAcDbText\\n\");",
	"\t\t\t};",
	"\t\t\tint nSeg = 0;",
	"\t\t\tdouble tol = 0.012 * unitM, gtol = 0.12 * unitM;",
	"\t\t\tfor (int ei = 0; ei < ef.Count; ei++)",
	"\t\t\t{",
	"\t\t\t\tvar e1 = ef[ei]; int fa = e1[0], fb = e1[1];",
	"\t\t\t\tdouble fmax = fb >= 0 ? Math.Max(FAC[fa], FAC[fb]) : FAC[fa];",
	"\t\t\t\tif (fmax < -0.02) continue;",
	"\t\t\t\tbool feat = fb < 0 || e1[2] > 2;",
	"\t\t\t\tif (!feat)",
	"\t\t\t\t{",
	"\t\t\t\t\tif (TM[fa] != TM[fb]) feat = true;",
	"\t\t\t\t\telse if (NX[fa] * NX[fb] + NY[fa] * NY[fb] + NZ[fa] * NZ[fb] < cos25) feat = true;",
	"\t\t\t\t\telse if (Math.Min(FAC[fa], FAC[fb]) < 0.02 && 0.02 < fmax) feat = true;",
	"\t\t\t\t}",
	"\t\t\t\tif (!feat) continue;",
	"\t\t\t\tint fbest = (fb >= 0 && FAC[fb] > FAC[fa]) ? fb : fa;",
	"\t\t\t\tint va = ev[ei][0], vb = ev[ei][1];",
	"\t\t\t\tdouble ua = U[va], vA = Vv[va], da = D[va], ub = U[vb], vB = Vv[vb], db = D[vb];",
	"\t\t\t\tif (sec)",
	"\t\t\t\t{",
	"\t\t\t\t\tdouble sa2 = S[va] - cut, sb2 = S[vb] - cut;",
	"\t\t\t\t\tif (sa2 < 0 && sb2 < 0) continue;",
	"\t\t\t\t\tif (sa2 < 0 || sb2 < 0)",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tdouble f = sa2 / (sa2 - sb2), cu = ua + (ub - ua) * f, cv = vA + (vB - vA) * f, cd = da + (db - da) * f;",
	"\t\t\t\t\t\tif (sa2 < 0) { ua = cu; vA = cv; da = cd; } else { ub = cu; vB = cv; db = cd; }",
	"\t\t\t\t\t}",
	"\t\t\t\t}",
	"\t\t\t\tdouble len = Math.Sqrt((ub - ua) * (ub - ua) + (vB - vA) * (vB - vA)) / PX;",
	"\t\t\t\tint n = Math.Max(2, (int)(len / 1.2) + 1);",
	"\t\t\t\t// (a sample is seen when it is in front at its pixel or at a pixel beside it across the line - an edge on the",
	"\t\t\t\t// border of a nearer face is not hidden by it; gaps up to 3 samples are closed; inside a cut solid is hidden)",
	"\t\t\t\tdouble ll = Math.Sqrt((ub - ua) * (ub - ua) + (vB - vA) * (vB - vA)); if (ll < 1e-12) continue;",
	"\t\t\t\tdouble pnx = -(vB - vA) / ll * 1.5 * PX, pny = (ub - ua) / ll * 1.5 * PX;",
	"\t\t\t\tbool[] vv = new bool[n];",
	"\t\t\t\tfor (int i = 0; i < n; i++)",
	"\t\t\t\t{",
	"\t\t\t\t\tdouble tt = (double)i / (n - 1);",
	"\t\t\t\t\tdouble us = ua + (ub - ua) * tt, vs = vA + (vB - vA) * tt, ds = da + (db - da) * tt;",
	"\t\t\t\t\tint cx0 = Math.Min(W - 1, Math.Max(0, (int)((us - u0) / PX))), cy0 = Math.Min(H - 1, Math.Max(0, (int)((vs - v0) / PX)));",
	"\t\t\t\t\tif (mask[cy0 * W + cx0] != 0) continue;",
	"\t\t\t\t\tfor (int o = -1; o <= 1 && !vv[i]; o++)",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tint ix = Math.Min(W - 1, Math.Max(0, (int)((us + pnx * o - u0) / PX))), iy = Math.Min(H - 1, Math.Max(0, (int)((vs + pny * o - v0) / PX)));",
	"\t\t\t\t\t\tint kk = iy * W + ix;",
	"\t\t\t\t\t\tif (ds >= Z[kk] - tol && ds >= G[kk] - gtol) vv[i] = true;",
	"\t\t\t\t\t}",
	"\t\t\t\t}",
	"\t\t\t\tint a0 = 0;",
	"\t\t\t\twhile (a0 < n)",
	"\t\t\t\t{",
	"\t\t\t\t\tif (!vv[a0]) { a0++; continue; }",
	"\t\t\t\t\tint j = a0;",
	"\t\t\t\t\twhile (true)",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\twhile (j + 1 < n && vv[j + 1]) j++;",
	"\t\t\t\t\t\tint kq = j + 1;",
	"\t\t\t\t\t\twhile (kq < n && !vv[kq] && kq - j <= 3) kq++;",
	"\t\t\t\t\t\tif (kq < n && vv[kq] && kq - j <= 3) { j = kq; continue; }",
	"\t\t\t\t\t\tbreak;",
	"\t\t\t\t\t}",
	"\t\t\t\t\tif (j > a0)",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tdouble t0 = (double)a0 / (n - 1), t1 = (double)j / (n - 1);",
	"\t\t\t\t\t\tdouble su0 = ua + (ub - ua) * t0, sv0 = vA + (vB - vA) * t0, su1 = ua + (ub - ua) * t1, sv1 = vA + (vB - vA) * t1;",
	"\t\t\t\t\t\tint m = TM[fbest];",
	"\t\t\t\t\t\toutSb.Append(\"L\\t0\\t\" + m + \"\\t\" + F(su0 - u0) + \"\\t\" + F(sv0) + \"\\t\" + F(su1 - u0) + \"\\t\" + F(sv1) + \"\\n\");",
	"\t\t\t\t\t\tdl(sec ? \"BEYOND\" : lay(m < mn.Length ? mn[m] : \"0\"), su0, sv0, su1, sv1); nSeg++;",
	"\t\t\t\t\t}",
	"\t\t\t\t\ta0 = j + 1;",
	"\t\t\t\t}",
	"\t\t\t}",
	"\t\t\t// cut outline (on top) and hatch",
	"\t\t\t// (the cut parts that touch or overlap - a wall and the slab, a column in a wall - are one poche: a cut line",
	"\t\t\t// is drawn only where it bounds that poche; a thin part (glass, metal, wood) inside the poche is not drawn)",
	"\t\t\tFunc<double, double, bool> inSolid = delegate (double uu, double vv2)",
	"\t\t\t{",
	"\t\t\t\tint ix = (int)((uu - u0) / PX), iy = (int)((vv2 - v0) / PX);",
	"\t\t\t\tif (ix < 0 || iy < 0 || ix >= W || iy >= H) return false;",
	"\t\t\t\treturn solid[iy * W + ix] != 0;",
	"\t\t\t};",
	"\t\t\tint nCut = 0;",
	"\t\t\tfor (int i = 0; i < CS.Count; i++)",
	"\t\t\t{",
	"\t\t\t\tvar s = CS[i];",
	"\t\t\t\tbool thin = !solidObj.Contains(CO[i]);",
	"\t\t\t\tdouble ll2 = Math.Sqrt((s[2] - s[0]) * (s[2] - s[0]) + (s[3] - s[1]) * (s[3] - s[1])); if (ll2 < 1e-12) continue;",
	"\t\t\t\tdouble nxo = -(s[3] - s[1]) / ll2 * 2.0 * PX, nyo = (s[2] - s[0]) / ll2 * 2.0 * PX;",
	"\t\t\t\tint n2 = Math.Max(2, (int)(ll2 / PX) + 1);",
	"\t\t\t\tbool[] keep = new bool[n2];",
	"\t\t\t\tfor (int k = 0; k < n2; k++)",
	"\t\t\t\t{",
	"\t\t\t\t\tdouble tt = (double)k / (n2 - 1), us = s[0] + (s[2] - s[0]) * tt, vs = s[1] + (s[3] - s[1]) * tt;",
	"\t\t\t\t\tbool a1 = inSolid(us + nxo, vs + nyo), a2 = inSolid(us - nxo, vs - nyo);",
	"\t\t\t\t\tkeep[k] = !(a1 && a2);",
	"\t\t\t\t}",
	"\t\t\t\tint k0 = 0;",
	"\t\t\t\twhile (k0 < n2)",
	"\t\t\t\t{",
	"\t\t\t\t\tif (!keep[k0]) { k0++; continue; }",
	"\t\t\t\t\tint j = k0;",
	"\t\t\t\t\twhile (true)",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\twhile (j + 1 < n2 && keep[j + 1]) j++;",
	"\t\t\t\t\t\tint kq = j + 1;",
	"\t\t\t\t\t\twhile (kq < n2 && !keep[kq] && kq - j <= 3) kq++;",
	"\t\t\t\t\t\tif (kq < n2 && keep[kq] && kq - j <= 3) { j = kq; continue; }",
	"\t\t\t\t\t\tbreak;",
	"\t\t\t\t\t}",
	"\t\t\t\t\tdouble t0 = (double)k0 / (n2 - 1), t1 = j == n2 - 1 ? 1.0 : (double)j / (n2 - 1);",
	"\t\t\t\t\tif (k0 == 0) t0 = 0.0;",
	"\t\t\t\t\tif (j > k0 || (k0 == 0 && j == n2 - 1))",
	"\t\t\t\t\t{",
	"\t\t\t\t\t\tdouble a0u = s[0] + (s[2] - s[0]) * t0, a0v = s[1] + (s[3] - s[1]) * t0, a1u = s[0] + (s[2] - s[0]) * t1, a1v = s[1] + (s[3] - s[1]) * t1;",
	"\t\t\t\t\t\toutSb.Append(\"L\\t1\\t\" + CM[i] + \"\\t\" + F(a0u - u0) + \"\\t\" + F(a0v) + \"\\t\" + F(a1u - u0) + \"\\t\" + F(a1v) + \"\\n\");",
	"\t\t\t\t\t\tdl(thin ? \"CUT-THIN\" : \"CUT\", a0u, a0v, a1u, a1v); nCut++;",
	"\t\t\t\t\t}",
	"\t\t\t\t\tk0 = j + 1;",
	"\t\t\t\t}",
	"\t\t\t}",
	"\t\t\tforeach (var s in hatch)",
	"\t\t\t{",
	"\t\t\t\toutSb.Append(\"L\\t2\\t-1\\t\" + F(s[0] - u0) + \"\\t\" + F(s[1]) + \"\\t\" + F(s[2] - u0) + \"\\t\" + F(s[3]) + \"\\n\");",
	"\t\t\t\tdl(\"HATCH\", s[0], s[1], s[2], s[3]);",
	"\t\t\t}",
	"\t\t\t// ground, levels, title (sizes in meters, scaled to scene units)",
	"\t\t\tdouble gz = v0 + pad;",
	"\t\t\toutSb.Append(\"L\\t3\\t-1\\t\" + F(-unitM) + \"\\t\" + F(gz) + \"\\t\" + F(u1 - u0 + unitM) + \"\\t\" + F(gz) + \"\\n\");",
	"\t\t\tdl(\"GROUND\", u0 - unitM, gz, u1 + unitM, gz);",
	"\t\t\tif (levels != null && levels.Trim().Length > 0)",
	"\t\t\t{",
	"\t\t\t\tforeach (string lv in levels.Split(';'))",
	"\t\t\t\t{",
	"\t\t\t\t\tstring[] p = lv.Split('=');",
	"\t\t\t\t\tdouble z; if (!double.TryParse(p[0].Trim(), NumberStyles.Float, IC, out z)) continue;",
	"\t\t\t\t\tz *= unitM; string txt = p.Length > 1 ? p[1].Trim() : (\"+\" + (z / unitM).ToString(\"0.00\", IC));",
	"\t\t\t\t\tdouble xa = u1 + 0.3 * unitM, xb = u1 + 1.1 * unitM, xl = u1 + 0.9 * unitM, hh = 0.2 * unitM, ww = 0.12 * unitM;",
	"\t\t\t\t\tdouble[][] ls = { new double[] { xa, z, xb, z }, new double[] { xl, z, xl - ww, z + hh }, new double[] { xl - ww, z + hh, xl + ww, z + hh }, new double[] { xl + ww, z + hh, xl, z } };",
	"\t\t\t\t\tforeach (var l2 in ls) { outSb.Append(\"L\\t4\\t-1\\t\" + F(l2[0] - u0) + \"\\t\" + F(l2[1]) + \"\\t\" + F(l2[2] - u0) + \"\\t\" + F(l2[3]) + \"\\n\"); dl(\"LEVEL\", l2[0], l2[1], l2[2], l2[3]); }",
	"\t\t\t\t\tdt(\"TEXT\", xl + 0.35 * unitM, z + 0.03 * unitM, 0.16 * unitM, txt, 0);",
	"\t\t\t\t}",
	"\t\t\t}",
	"\t\t\tif (title != null && title.Trim().Length > 0)",
	"\t\t\t{",
	"\t\t\t\tdt(\"TITLE\", (u0 + u1) / 2, gz - 1.2 * unitM, 0.4 * unitM, title.Trim(), 1);",
	"\t\t\t\tdt(\"TITLE\", (u0 + u1) / 2, gz - 1.8 * unitM, 0.25 * unitM, \"SCALE 1/100\", 1);",
	"\t\t\t}",
	"\t\t\toutSb.Insert(0, \"B\\t0\\t\" + F(v0) + \"\\t\" + F(u1 - u0) + \"\\t\" + F(v1) + \"\\n\");",
	"\t\t\tFile.WriteAllText(outPath, outSb.ToString(), new UTF8Encoding(false));",
	"\t\t\tif (doDxf)",
	"\t\t\t{",
	"\t\t\t\tstring tp = Template();",
	"\t\t\t\t// layers the drawing uses beyond the template's (the materials of an elevation)",
	"\t\t\t\tvar lsb = new StringBuilder();",
	"\t\t\t\tforeach (string ly in newLay)",
	"\t\t\t\t\tlsb.Append(\"  0\\nLAYER\\n  5\\n\" + (hnd++).ToString(\"X\") + \"\\n330\\n1\\n100\\nAcDbSymbolTableRecord\\n100\\nAcDbLayerTableRecord\\n  2\\n\" + ly + \"\\n 70\\n0\\n 62\\n7\\n  6\\nContinuous\\n370\\n-3\\n390\\n13\\n\");",
	"\t\t\t\tint lt = tp.IndexOf(\"\\n  2\\nLAYER\\n\");",
	"\t\t\t\tint lc = tp.IndexOf(\"\\n 70\\n\", lt) + 5;",
	"\t\t\t\tint lce = tp.IndexOf(\"\\n\", lc + 1);",
	"\t\t\t\tint cnt0 = int.Parse(tp.Substring(lc + 1, lce - lc - 1).Trim(), IC);",
	"\t\t\t\ttp = tp.Substring(0, lc + 1) + (cnt0 + newLay.Count) + tp.Substring(lce);",
	"\t\t\t\tint le = tp.IndexOf(\"  0\\nENDTAB\\n\", lt);",
	"\t\t\t\ttp = tp.Substring(0, le) + lsb.ToString() + tp.Substring(le);",
	"\t\t\t\tint en = tp.IndexOf(\"ENTITIES\\n\") + 9;",
	"\t\t\t\ttp = tp.Substring(0, en) + dxf.ToString() + tp.Substring(en);",
	"\t\t\t\tint hs = tp.IndexOf(\"$HANDSEED\\n  5\\n\") + 15; int hse = tp.IndexOf(\"\\n\", hs);",
	"\t\t\t\ttp = tp.Substring(0, hs) + hnd.ToString(\"X\") + tp.Substring(hse);",
	"\t\t\t\tFile.WriteAllText(dxfPath, tp, new UTF8Encoding(false));",
	"\t\t\t}",
	"\t\t\tlog.Append(\"lines \" + nSeg + \", cut \" + nCut + \", hatch \" + hatch.Count);",
	"\t\t\treturn log.ToString();",
	"\t\t}",
	"\t}",
	"}"
)

-- the core: compiled once into the ITQAN scripts folder, then loaded
fn ITQ_DrwLoadCore =
(
	local dir, dll, prov, prm, res, i, srcAll, msg = ""
	if ITQ_DrwCoreOK then return true
	dir = (getDir #userScripts) + "\\ITQAN\\"
	try (makeDir dir all:true) catch ()
	dll = dir + "ITQ_DrwCore_7.dll"
	if not (doesFileExist dll) then
	(
		try
		(
			prov = dotNetObject "Microsoft.CSharp.CSharpCodeProvider"
			prm = dotNetObject "System.CodeDom.Compiler.CompilerParameters"
			prm.ReferencedAssemblies.Add "System.dll"
			prm.ReferencedAssemblies.Add "System.Core.dll"
			prm.GenerateInMemory = false
			prm.OutputAssembly = dll
			prm.CompilerOptions = "/optimize+"
			srcAll = ""
			for i = 1 to ITQ_DrwSrcL.count do srcAll += ITQ_DrwSrcL[i] + "\n"
			res = prov.CompileAssemblyFromSource prm #(srcAll)
			if res.Errors.HasErrors then
			(
				for i = 0 to res.Errors.Count - 1 do msg += (res.Errors.Item[i].ToString()) + "\n"
			)
		)
		catch (msg = getCurrentException())
	)
	if msg == "" then
	(
		try (dotNet.loadAssembly dll; ITQ_DrwCoreOK = true) catch (msg = getCurrentException())
	)
	ITQ_DrwCoreErr = msg
	ITQ_DrwCoreOK
)

-- material name of a face (multi / sub materials), "" when the object has none
fn ITQ_DrwMatName obj mid =
(
	local mt = obj.material, k, nm = ""
	if mt == undefined then nm = "NoMaterial"
	else if classOf mt == Multimaterial then
	(
		k = findItem mt.materialIDList mid
		if k == 0 and mt.materialList.count > 0 then k = 1 + (mod (mid - 1) mt.materialList.count)
		nm = if k > 0 and mt.materialList[k] != undefined then mt.materialList[k].name else mt.name
	)
	else nm = mt.name
	nm
)
fn ITQ_DrwIsGlass nm = (matchPattern nm pattern:"*glass*" ignoreCase:true) or (matchPattern nm pattern:"*glazing*" ignoreCase:true) or (matchPattern nm pattern:"*زجاج*")
-- thin parts (metal, iron, wood, doors): outlined at the cut but not merged into the poche of the walls / slabs
fn ITQ_DrwIsThin nm =
(
	local w, r = false
	for w in #("*metal*", "*iron*", "*steel*", "*alum*", "*wood*", "*walnut*", "*oak*", "*door*", "*frame*", "*rail*", "*حديد*", "*خشب*", "*الومنيوم*") while not r do r = matchPattern nm pattern:w ignoreCase:true
	r
)
-- furniture (by object or layer name): left out of the drawings unless asked for
fn ITQ_DrwIsFurn obj =
(
	local w, r = false, ln = (try (obj.layer.name) catch ("")), onm = obj.name
	for w in #("*furn*", "*فرش*", "*أثاث*", "*sofa*", "*couch*", "*chair*", "*armchair*", "*bed*", "*table*", "*desk*", "*wardrobe*", "*cabinet*", "*buffet*", "*lamp*", "*plant*", "*rug*", "*carpet*", "*curtain*", "*decor*") while not r do r = matchPattern onm pattern:w ignoreCase:true or matchPattern ln pattern:w ignoreCase:true
	r
)

-- geometry to the binary file the core reads; returns #(material names, glass flags)
fn ITQ_DrwWriteGeo fpath objs =
(
	local f, obj, msh, nv, nf, i, fc, mid, nm, k, pv, mats = #(), gl = #(), cache, ck
	f = fopen fpath "wb"
	WriteLong f objs.count
	for obj in objs do
	(
		msh = try (snapshotAsMesh obj) catch (undefined)
		if msh == undefined then (WriteLong f 0; WriteLong f 0; continue)
		nv = getNumVerts msh; nf = getNumFaces msh
		WriteLong f nv
		for i = 1 to nv do (pv = getVert msh i; WriteFloat f pv.x; WriteFloat f pv.y; WriteFloat f pv.z)
		WriteLong f nf
		cache = #(); ck = #()
		for i = 1 to nf do
		(
			fc = getFace msh i
			mid = getFaceMatID msh i
			k = findItem ck mid
			if k == 0 then
			(
				nm = substituteString (ITQ_DrwMatName obj mid) "|" "/"
				k = findItem mats nm
				if k == 0 then (append mats nm; append gl (if ITQ_DrwIsGlass nm then "1" else if ITQ_DrwIsThin nm then "2" else "0"); k = mats.count)
				append ck mid; append cache k
				k = cache.count
			)
			WriteLong f ((fc.x as integer) - 1); WriteLong f ((fc.y as integer) - 1); WriteLong f ((fc.z as integer) - 1); WriteLong f (cache[k] - 1)
		)
		delete msh
	)
	fclose f
	#(mats, gl)
)

-- the model through Max's own OBJ exporter (seconds, even for a whole building); its settings are set for
-- the export and put back after. Returns true when the file was written (Y-up, polygons, no normals / uvs).
fn ITQ_DrwWriteObj fpath objs =
(
	local ini = "", keys = #(#("Geometry", "FlipZyAxis", "1"), #("Geometry", "FaceType", "2"), #("Geometry", "ObjScale", "1.0"), #("Geometry", "Normals", "0"), #("Geometry", "TextureCoords", "0"), #("Geometry", "Shapes", "0"), #("Material", "UseMaterial", "1"), #("Material", "CreateMatLibrary", "0")), old = #(), k, wOk = false, sel0 = selection as array
	try (ini = objExp.getIniName()) catch ()
	for k in keys do append old (if ini != "" then (getINISetting ini k[1] k[2]) else "")
	if ini != "" then for k in keys do setINISetting ini k[1] k[2] k[3]
	try (deleteFile fpath) catch ()
	try
	(
		clearSelection(); select objs
		exportFile fpath #noPrompt selectedOnly:true using:ObjExp
		wOk = doesFileExist fpath
	)
	catch (wOk = false)
	if ini != "" then for i = 1 to keys.count do setINISetting ini keys[i][1] keys[i][2] old[i]
	clearSelection(); try (select sel0) catch ()
	wOk and ini != ""
)

-- a quick signature of the objects (names, boxes, face counts, materials, transforms): when it has not changed
-- since the last drawing the model is not exported again (a second elevation / section takes seconds)
global ITQ_DrwLastSig = ""
fn ITQ_DrwSig objs =
(
	local ss = "", o, pc
	for o in objs do
	(
		pc = try (getPolygonCount o) catch (#(0, 0))
		local mnm = if o.material != undefined then o.material.name else ""
		ss += o.name + "|" + (o.min as string) + "|" + (o.max as string) + "|" + (pc as string) + "|" + mnm + ";"
	)
	ss
)

fn ITQ_DrwJoin arr sep = (local s = "", i; for i = 1 to arr.count do s += (if i > 1 then sep else "") + arr[i]; s)

-- reads the core's records and makes the splines (flat on the ground at org, u -> X, v -> Y)
fn ITQ_DrwBuild txtPath org nm =
(
	-- (a shape slows down as it grows: the lines go in shapes of at most 1500 splines each, kept under one dummy)
	local f, ln, p, kind, sh, shapes = #(), counts = #(), parts = #(1, 1, 1, 1, 1), cols, names, i, dm, tx, nL = 0, al, allSh = #()
	names = #("_Lines", "_Cut", "_Hatch", "_Ground", "_Levels")
	cols = #((color 150 150 150), (color 0 0 0), (color 120 120 120), (color 0 0 0), (color 0 140 60))
	for i = 1 to 5 do (sh = SplineShape name:(nm + names[i]) wirecolor:cols[i]; append shapes sh; append counts 0; append allSh sh)
	dm = Dummy name:(nm + "_2D") pos:org boxsize:[0.5, 0.5, 0.5]
	f = openFile txtPath mode:"r"
	with redraw off with undo off
	(
		while not (eof f) do
		(
			ln = readLine f
			p = filterString ln "\t" splitEmptyTokens:true
			if p.count < 2 then continue
			if p[1] == "L" then
			(
				kind = (p[2] as integer) + 1
				if counts[kind] >= 1500 then
				(
					parts[kind] += 1
					sh = SplineShape name:(nm + names[kind] + "_" + (parts[kind] as string)) wirecolor:cols[kind]
					shapes[kind] = sh; counts[kind] = 0; append allSh sh
				)
				sh = shapes[kind]
				i = addNewSpline sh
				addKnot sh i #corner #line (org + [p[4] as float, p[5] as float, 0])
				addKnot sh i #corner #line (org + [p[6] as float, p[7] as float, 0])
				counts[kind] += 1
				nL += 1
			)
			else if p[1] == "T" then
			(
				tx = text text:p[6] size:(p[4] as float) pos:(org + [p[2] as float, p[3] as float, 0]) wirecolor:(color 0 0 0)
				tx.name = nm + "_Text"
				al = p[5] as integer
				if al == 1 then try (tx.alignment = 2) catch ()
				tx.parent = dm
			)
		)
	)
	close f
	for sh in allSh do
	(
		if (numSplines sh) == 0 then delete sh
		else (updateShape sh; sh.parent = dm; try (sh.render_displayRenderMesh = false) catch ())
	)
	nL
)

fn ITQ_DrwShapeFilt o = superClassOf o == shape

-- the mark of a section or an elevation on the plan (flat on the model's floor, seen from the Top view):
-- a section: the cut line (dash - dot) across the building, a solid arrow at each end toward the side seen and a
-- bubble with its letter; an elevation: a bubble with its number and a solid arrow toward the facade it draws
fn ITQ_DrwMark objs isSec d cutV lbl um =
(
	local mn = objs[1].min, mx = objs[1].max, o, r = [d.y, -d.x, 0], ctr, z, ext, a, b, c, L, t, s, sh, i, pts, dm, tx
	for o in objs do (mn = [amin mn.x o.min.x, amin mn.y o.min.y, amin mn.z o.min.z]; mx = [amax mx.x o.max.x, amax mx.y o.max.y, amax mx.z o.max.z])
	z = mn.z; ctr = [(mn.x + mx.x) / 2.0, (mn.y + mx.y) / 2.0, z]
	ext = (length [mx.x - mn.x, mx.y - mn.y, 0]) / 2.0
	dm = Dummy name:(uniqueName ("ITQ_Mark_" + lbl + "_")) pos:ctr boxsize:([0.3, 0.3, 0.3] * um)
	sh = SplineShape name:(dm.name + "_Lines") wirecolor:(color 200 0 0)
	fn tri sh p q w =
	(
		local i = addNewSpline sh, n = normalize (q - p), m = [n.y, -n.x, 0]
		addKnot sh i #corner #line (q); addKnot sh i #corner #line (p + m * w); addKnot sh i #corner #line (p - m * w)
		close sh i
	)
	fn circ sh c rr =
	(
		local i = addNewSpline sh, k
		for k = 0 to 23 do addKnot sh i #corner #line (c + [cos (k * 15.0), sin (k * 15.0), 0] * rr)
		close sh i
	)
	if isSec then
	(
		-- the cut line across the whole building, 2 m beyond it at each end
		local p0 = ctr + d * (cutV - (dot d ctr))
		a = p0 - r * (ext + 2.0 * um); b = p0 + r * (ext + 2.0 * um)
		L = length (b - a); t = 0.0
		local pat = #(1.2, 0.2, 0.15, 0.2), k = 0
		while t < L do
		(
			s = amin L (t + pat[1 + ((mod k 4) as integer)] * um)
			if (mod k 2) == 0 then (i = addNewSpline sh; addKnot sh i #corner #line (a + (b - a) * (t / L)); addKnot sh i #corner #line (a + (b - a) * (s / L)))
			t = s; k += 1
		)
		for c in #(a, b) do
		(
			tri sh c (c + d * 0.9 * um) (0.25 * um)
			circ sh (c + d * 1.45 * um) (0.45 * um)
			tx = text text:lbl size:(0.4 * um) pos:(c + d * 1.45 * um - [0, 0.2 * um, 0]) wirecolor:(color 200 0 0)
			try (tx.alignment = 2) catch (); tx.parent = dm
		)
	)
	else
	(
		-- the bubble outside the facade the view looks at, its arrow toward it
		c = ctr - d * (ext + 3.0 * um)
		circ sh c (0.55 * um)
		tri sh (c + d * 0.45 * um) (c + d * 1.05 * um) (0.42 * um)
		tx = text text:lbl size:(0.45 * um) pos:(c - [0, 0.22 * um, 0]) wirecolor:(color 200 0 0)
		try (tx.alignment = 2) catch (); tx.parent = dm
	)
	updateShape sh; sh.parent = dm
	dm
)

rollout ITQ_DrwRoll "2D Elevations & Sections" width:260
(
	radioButtons rbKind "" labels:#("Elevation", "Section") columns:2
	dropDownList ddDir "Looking toward" items:#("+Y (Front view)", "-Y (Back view)", "+X (Left view)", "-X (Right view)", "Custom angle") selection:1
	spinner spAng "Angle (deg from +X)" range:[-360, 360, 90] type:#float enabled:false
	group "Section plane"
	(
		pickButton pbLine "Pick cut line (spline)" width:220 filter:ITQ_DrwShapeFilt tooltip:"A line drawn in plan: the cut runs along it, the view looks across it"
		checkBox chkFlip "Look to the other side" checked:false
		spinner spCut "Cut at (along the view, m)" range:[-100000, 100000, 0] type:#float
		label lCut "" align:#left
	)
	group "Objects"
	(
		radioButtons rbObj "" labels:#("Selection", "All visible") columns:2 default:2
		checkBox chkFurn "Include furniture (optional)" checked:false tooltip:"Furniture (by object / layer name) is left out by default; tick to draw it too"
	)
	group "Drawing"
	(
		spinner spPx "Precision (mm)" range:[1, 50, 4] type:#float tooltip:"Size of the hidden-line raster cell; smaller is finer and slower"
		spinner spHs "Hatch spacing (cm)" range:[1, 100, 8] type:#float
		spinner spHa "Hatch angle" range:[0, 180, 45] type:#float
		editText etLev "Levels (m)" text:"" tooltip:"Optional: 0.15=N.G.L +0.15; 0.60=G.F.L +0.60; 3.60"
		editText etTitle "Title" text:"SECTION A-A"
		checkBox chkSpl "Splines in the scene" checked:true
		checkBox chkDxf "Save DXF" checked:true
		dropDownList ddUnit "DXF units" items:#("meters", "centimeters", "millimeters") selection:1
		button bDxf "DXF file..." width:220
	)
	group "Mark on the plan"
	(
		editText etMark "Label" text:"A" tooltip:"A, B ... for sections; 1, 2 ... for elevations"
		button bMark "Draw the mark on the plan" width:220 tooltip:"The section line (or the elevation bubble) of the current settings, laid on the plan in the scene"
	)
	button bGo "Create drawing" width:220 height:30
	label lInfo "" align:#left
	local dxfFile = "", cutNode = undefined

	fn viewDir =
	(
		local d = [0, 1, 0], a
		case ddDir.selection of
		(
			1: d = [0, 1, 0]
			2: d = [0, -1, 0]
			3: d = [1, 0, 0]
			4: d = [-1, 0, 0]
			5: (a = spAng.value; d = [cos a, sin a, 0])
		)
		d
	)
	on ddDir selected i do spAng.enabled = (i == 5)
	on rbKind changed i do etTitle.text = (if i == 2 then "SECTION A-A" else "ELEVATION")
	on pbLine picked obj do
	(
		local p0, p1, dv, nv, um
		if superClassOf obj != shape then return ()
		cutNode = obj
		try
		(
			p0 = getKnotPoint obj 1 1
			p1 = getKnotPoint obj 1 (numKnots obj 1)
			dv = normalize [p1.x - p0.x, p1.y - p0.y, 0]
			nv = [dv.y, -dv.x, 0]
			if chkFlip.checked then nv = -nv
			um = units.decodeValue "1m"
			ddDir.selection = 5; spAng.enabled = true
			spAng.value = atan2 nv.y nv.x
			spCut.value = (dot nv p0) / um
			rbKind.state = 2
			pbLine.text = obj.name
			lCut.text = "cut along " + obj.name
		)
		catch (messageBox "Pick a spline with at least two points." title:"ITQAN Tools")
	)
	on chkFlip changed st do
	(
		if cutNode != undefined and isValidNode cutNode then
		(
			spAng.value = spAng.value + 180.0
			if spAng.value > 360 then spAng.value -= 360
			spCut.value = -spCut.value
		)
	)
	on bMark pressed do
	(
		local objs, um, dm
		objs = for obj in (if rbObj.state == 1 then (selection as array) else (objects as array)) where superClassOf obj == GeometryClass and not obj.isHidden and classOf obj != TargetObject and not (matchPattern obj.name pattern:"ITQ_Drw*") and (chkFurn.checked or not (ITQ_DrwIsFurn obj)) collect obj
		if objs.count == 0 then (messageBox "No geometry to mark." title:"ITQAN Tools"; return ())
		um = units.decodeValue "1m"
		undo "ITQ plan mark" on (dm = ITQ_DrwMark objs (rbKind.state == 2) (viewDir()) (spCut.value * um) etMark.text um)
		completeRedraw()
		lInfo.text = "mark drawn: " + dm.name
	)
	on bDxf pressed do
	(
		local fp = getSaveFileName caption:"DXF file" types:"DXF (*.dxf)|*.dxf"
		if fp != undefined then (dxfFile = fp; bDxf.text = filenameFromPath fp)
	)
	on bGo pressed do
	(
		local objs, um, tmp, info, res, d, mats, org, bb, bmin, nm, sc, t0, lv, nL, fp, gpath, gflags, sig, same, wrote
		if not (ITQ_DrwLoadCore()) then (messageBox ("The drawing core could not be loaded:\n" + ITQ_DrwCoreErr) title:"ITQAN Tools"; return ())
		objs = for obj in (if rbObj.state == 1 then (selection as array) else (objects as array)) where superClassOf obj == GeometryClass and not obj.isHidden and classOf obj != TargetObject and (chkFurn.checked or not (ITQ_DrwIsFurn obj)) collect obj
		if objs.count == 0 then (messageBox "No geometry to draw." title:"ITQAN Tools"; return ())
		if chkDxf.checked and dxfFile == "" then
		(
			fp = getSaveFileName caption:"DXF file" types:"DXF (*.dxf)|*.dxf"
			if fp == undefined then return ()
			dxfFile = fp; bDxf.text = filenameFromPath fp
		)
		t0 = timeStamp()
		um = units.decodeValue "1m"
		tmp = (getDir #temp) + "\\ITQ_drw_"
		lInfo.text = "reading the model ..."
		gpath = tmp + "geo.obj"; gflags = "Y"
		sig = ITQ_DrwSig objs; same = (sig == ITQ_DrwLastSig) and (doesFileExist gpath)
		if same then lInfo.text = "model unchanged: drawing ..."
		wrote = same or (ITQ_DrwWriteObj gpath objs)
		if wrote then ITQ_DrwLastSig = sig else ITQ_DrwLastSig = ""
		if not wrote then
		(
			gpath = tmp + "geo.bin"
			info = ITQ_DrwWriteGeo gpath objs
			mats = ITQ_DrwJoin info[1] "|"; gflags = ITQ_DrwJoin info[2] "|"
		)
		else mats = ""
		d = viewDir()
		sc = 1.0 / um
		if ddUnit.selection == 2 then sc = 100.0 / um
		if ddUnit.selection == 3 then sc = 1000.0 / um
		lv = substituteString etLev.text "," ";"
		lInfo.text = "drawing ..."
		res = try ((dotNetClass "ITQDrw7.Core").Run gpath (tmp + "out.txt") (if chkDxf.checked then dxfFile else "") (d.x as double) (d.y as double) (if rbKind.state == 2 then 1 else 0) ((spCut.value * um) as double) ((spPx.value / 1000.0 * um) as double) (um as double) ((spHs.value / 100.0 * um) as double) (spHa.value as double) mats gflags lv etTitle.text (sc as double)) catch ("error: " + (getCurrentException()))
		nL = 0
		if chkSpl.checked and not (matchPattern res pattern:"error*") and not (matchPattern res pattern:"nothing*") then
		(
			bb = objs[1].max
			for obj in objs do bb = [amax bb.x obj.max.x, amax bb.y obj.max.y, 0]
			bmin = objs[1].min
			for obj in objs do bmin = [amin bmin.x obj.min.x, amin bmin.y obj.min.y, 0]
			org = [bb.x + 5.0 * um, bmin.y, 0]
			-- next to the earlier drawings
			for obj in objects where matchPattern obj.name pattern:"ITQ_Drw*_2D" do org.x = amax org.x (obj.max.x + 3.0 * um)
			nm = uniqueName ("ITQ_Drw" + (if rbKind.state == 2 then "Section" else "Elevation"))
			nL = ITQ_DrwBuild (tmp + "out.txt") org nm
			completeRedraw()
		)
		lInfo.text = res + " | " + (((timeStamp() - t0) / 1000.0) as string) + " s"
		if matchPattern res pattern:"error*" then messageBox res title:"ITQAN Tools"
	)
)

fn ITQ_DrawingsOpen =
(
	try (destroyDialog ITQ_DrwRoll) catch ()
	createDialog ITQ_DrwRoll 260 640
)
