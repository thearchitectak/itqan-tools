-- ITQAN Tools | ITQ Environment: roads from splines, terrain and mountains, water, city edge and horizon
-- Supported: 3ds Max 2016 - 2027 (any renderer: Corona, V-Ray, Arnold, Scanline)
-- Four parametric objects (Create > Geometry > ITQAN Tools), every value stays editable in the Modify panel:
--   ITQ Road     a street along a spline: lanes, median, curbs, sidewalks, markings, crosswalks, street lights, trees
--   ITQ Terrain  ground: hills, mountains, desert dunes or a plain, with a flat area for the city and a water level
--   ITQ Water    a lake / sea from a closed spline, or a river along a spline, with banks and a bed
--   ITQ Horizon  what is seen far away: a skyline of low-detail buildings, a belt of trees, mountain ranges, ground
-- All sizes are in meters (converted to the scene units).

global ITQ_eV, ITQ_eF, ITQ_eI, ITQ_eUV, ITQ_eSG, ITQ_eCurSG, ITQ_eCut
global ITQ_EnvMaterial, ITQ_EnvWatch, ITQ_NewRoad, ITQ_NewTerrain, ITQ_NewWater, ITQ_NewHorizon
-- defined in ITQ_Launcher.ms / ITQ_Building.ms (loaded after this file)
global ITQ_EnsureBuilding, ITQ_BuildingScatterOpen, ITQ_BScatter

/* ================= shared geometry library (one buffer, filled by the object being built) ================= */
fn ITQ_eReset =
(
	ITQ_eV = #(); ITQ_eF = #(); ITQ_eI = #(); ITQ_eUV = #(); ITQ_eSG = #(); ITQ_eCurSG = 0; ITQ_eCut = #()
)
-- quad with its own UVs; the face turns to look along "want"
fn ITQ_eQuad p1 p2 p3 p4 u1 u2 u3 u4 mid want =
(
	local n = cross (p2 - p1) (p3 - p1), b = ITQ_eV.count, t
	if (dot n want) < 0 then (t = p2; p2 = p4; p4 = t; t = u2; u2 = u4; u4 = t)
	append ITQ_eV p1; append ITQ_eV p2; append ITQ_eV p3; append ITQ_eV p4
	append ITQ_eUV u1; append ITQ_eUV u2; append ITQ_eUV u3; append ITQ_eUV u4
	append ITQ_eF [b + 1, b + 2, b + 3]; append ITQ_eF [b + 1, b + 3, b + 4]
	append ITQ_eI mid; append ITQ_eI mid
	append ITQ_eSG ITQ_eCurSG; append ITQ_eSG ITQ_eCurSG
)
-- quad with top-view UVs in meters
fn ITQ_eQuadP p1 p2 p3 p4 mid want =
(
	ITQ_eQuad p1 p2 p3 p4 [p1.x, p1.y, 0] [p2.x, p2.y, 0] [p3.x, p3.y, 0] [p4.x, p4.y, 0] mid want
)
fn ITQ_eTri p1 p2 p3 mid want =
(
	local n = cross (p2 - p1) (p3 - p1), b = ITQ_eV.count, t
	if (dot n want) < 0 then (t = p2; p2 = p3; p3 = t)
	append ITQ_eV p1; append ITQ_eV p2; append ITQ_eV p3
	append ITQ_eUV [p1.x, p1.y, 0]; append ITQ_eUV [p2.x, p2.y, 0]; append ITQ_eUV [p3.x, p3.y, 0]
	append ITQ_eF [b + 1, b + 2, b + 3]; append ITQ_eI mid; append ITQ_eSG ITQ_eCurSG
)
-- box standing on c (its base at c.z + z0, top at c.z + z1), long axis u (horizontal unit vector)
fn ITQ_eBox c u lu lw z0 z1 mid =
(
	local n = [-u.y, u.x, 0], a = u * (lu / 2.0), b = n * (lw / 2.0), P = #(), zz, k, j, corners
	corners = #(-a - b, a - b, a + b, b - a)
	for zz in #(z0, z1) do for k in corners do append P (c + k + [0, 0, zz])
	ITQ_eQuadP P[5] P[6] P[7] P[8] mid [0, 0, 1]
	ITQ_eQuadP P[1] P[2] P[3] P[4] mid [0, 0, -1]
	for k = 1 to 4 do
	(
		j = if k == 4 then 1 else k + 1
		ITQ_eQuad P[k] P[j] P[j + 4] P[k + 4] [0, z0, 0] [lu, z0, 0] [lu, z1, 0] [0, z1, 0] mid (corners[k] + corners[j])
	)
)
-- upright prism (pole, trunk); cap = close the top
fn ITQ_ePrism c r z0 z1 k mid cap =
(
	local i, a0, a1, p0, p1
	for i = 0 to k - 1 do
	(
		a0 = i * 360.0 / k; a1 = (i + 1) * 360.0 / k
		p0 = c + [r * (cos a0), r * (sin a0), 0]; p1 = c + [r * (cos a1), r * (sin a1), 0]
		ITQ_eQuad (p0 + [0, 0, z0]) (p1 + [0, 0, z0]) (p1 + [0, 0, z1]) (p0 + [0, 0, z1]) [i * 0.25, z0, 0] [(i + 1) * 0.25, z0, 0] [(i + 1) * 0.25, z1, 0] [i * 0.25, z1, 0] mid [(cos a0) + (cos a1), (sin a0) + (sin a1), 0]
		if cap then ITQ_eTri (c + [0, 0, z1]) (p0 + [0, 0, z1]) (p1 + [0, 0, z1]) mid [0, 0, 1]
	)
)
-- tree crown: kind 1 round (ellipsoid), 2 cone (pine / cypress); k sides
fn ITQ_eCrown c r z0 z1 k kind mid =
(
	local rr = #(), zs = #(), nr = 5, j, a, i, a0, a1, p0, p1, q0, q1, zc = (z0 + z1) / 2.0
	for j = 0 to nr do
	(
		a = j * 1.0 / nr
		append rr (if kind == 2 then r * (1.0 - a) else r * (sin (a * 180.0)))
		append zs (z0 + (z1 - z0) * (if kind == 2 then a else (1.0 - (cos (a * 180.0))) / 2.0))
	)
	for j = 1 to nr do for i = 0 to k - 1 do
	(
		a0 = i * 360.0 / k; a1 = (i + 1) * 360.0 / k
		p0 = c + [rr[j] * (cos a0), rr[j] * (sin a0), zs[j]]; p1 = c + [rr[j] * (cos a1), rr[j] * (sin a1), zs[j]]
		q0 = c + [rr[j + 1] * (cos a0), rr[j + 1] * (sin a0), zs[j + 1]]; q1 = c + [rr[j + 1] * (cos a1), rr[j + 1] * (sin a1), zs[j + 1]]
		ITQ_eQuadP p0 p1 q1 q0 mid (((p0 + p1 + q0 + q1) / 4.0) - (c + [0, 0, zc]))
	)
	-- the cone also gets a base
	if kind == 2 then for i = 0 to k - 1 do
	(
		a0 = i * 360.0 / k; a1 = (i + 1) * 360.0 / k
		ITQ_eTri (c + [0, 0, z0]) (c + [r * (cos a0), r * (sin a0), z0]) (c + [r * (cos a1), r * (sin a1), z0]) mid [0, 0, -1]
	)
)
-- one tree standing on p: kind 1 broad-leaf, 2 pine / cypress, 3 palm; h = height, sc = random scale
fn ITQ_eTree p h kind sc trunkID leafID =
(
	local th = h * sc, i, a, top, tip, mid2, side
	ITQ_eCurSG = 1
	if kind == 3 then
	(
		ITQ_ePrism p (0.16 * sc) 0.0 th 6 trunkID true
		top = p + [0, 0, th]
		for i = 0 to 7 do
		(
			a = i * 45.0 + (mod (p.x * 7.0) 45.0)
			tip = top + [2.8 * sc * (cos a), 2.8 * sc * (sin a), -1.3 * sc]
			mid2 = top + (tip - top) * 0.5 + [0, 0, 0.45 * sc]
			side = [-(sin a), cos a, 0] * (0.45 * sc)
			ITQ_eQuadP top (mid2 + side) tip (mid2 - side) leafID [0, 0, 1]
		)
	)
	else if kind == 2 then
	(
		ITQ_ePrism p (0.12 * sc) 0.0 (th * 0.25) 6 trunkID false
		ITQ_eCrown p (th * 0.2) (th * 0.15) th 8 2 leafID
	)
	else
	(
		ITQ_ePrism p (0.13 * sc) 0.0 (th * 0.45) 6 trunkID false
		ITQ_eCrown p (th * 0.33) (th * 0.3) th 8 1 leafID
	)
	ITQ_eCurSG = 0
)
-- street light on p (ground): pole, arm towards dirIn (unit vector to the road), lamp head; twin = arms both ways
fn ITQ_eLamp p dirIn h poleID lampID twin =
(
	ITQ_eCurSG = 1
	ITQ_ePrism p 0.09 0.0 h 8 poleID true
	ITQ_eCurSG = 0
	ITQ_eBox (p + dirIn * 0.9) dirIn 1.8 0.08 (h - 0.12) (h - 0.04) poleID
	ITQ_eBox (p + dirIn * 1.7) dirIn 0.7 0.28 (h - 0.24) (h - 0.1) lampID
	if twin then
	(
		ITQ_eBox (p - dirIn * 0.9) dirIn 1.8 0.08 (h - 0.12) (h - 0.04) poleID
		ITQ_eBox (p - dirIn * 1.7) dirIn 0.7 0.28 (h - 0.24) (h - 0.1) lampID
	)
)
fn ITQ_eSmooth a b x =
(
	local t = if b - a < 1e-6 then (if x >= a then 1.0 else 0.0) else (x - a) / (b - a)
	t = amax #(0.0, amin #(1.0, t))
	t * t * (3.0 - 2.0 * t)
)
fn ITQ_eArea2 pts =
(
	local a = 0.0, i, j
	for i = 1 to pts.count do (j = if i == pts.count then 1 else i + 1; a += pts[i].x * pts[j].y - pts[j].x * pts[i].y)
	a / 2.0
)
-- ear clipping of a simple polygon (top view): returns index triples
fn ITQ_eEarClip pts =
(
	local idx = #(), tris = #(), ccw, guard = 0, i, n, ia, ib, ic, a, b, c, cr, isEar, k, p, d1, d2, d3, found
	for i = 1 to pts.count do append idx i
	ccw = (ITQ_eArea2 pts) > 0
	while idx.count > 3 and guard < 20000 do
	(
		guard += 1
		n = idx.count
		found = false
		for i = 1 to n while not found do
		(
			ia = idx[if i == 1 then n else i - 1]; ib = idx[i]; ic = idx[if i == n then 1 else i + 1]
			a = pts[ia]; b = pts[ib]; c = pts[ic]
			cr = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
			if (ccw and cr > 1e-9) or (not ccw and cr < -1e-9) then
			(
				isEar = true
				for k in idx where (k != ia and k != ib and k != ic) while isEar do
				(
					p = pts[k]
					d1 = (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
					d2 = (c.x - b.x) * (p.y - b.y) - (c.y - b.y) * (p.x - b.x)
					d3 = (a.x - c.x) * (p.y - c.y) - (a.y - c.y) * (p.x - c.x)
					if ccw then (if d1 >= 0 and d2 >= 0 and d3 >= 0 then isEar = false) else (if d1 <= 0 and d2 <= 0 and d3 <= 0 then isEar = false)
				)
				if isEar then (append tris #(ia, ib, ic); deleteItem idx i; found = true)
			)
		)
		if not found then (append tris #(idx[1], idx[2], idx[3]); deleteItem idx 2)
	)
	if idx.count == 3 then append tris #(idx[1], idx[2], idx[3])
	tris
)
-- flat polygon (top view triangulation) at its own heights
fn ITQ_eFill pts mid want =
(
	local t
	for t in (ITQ_eEarClip pts) do ITQ_eTri pts[t[1]] pts[t[2]] pts[t[3]] mid want
)
-- outward (away from the inside) unit normal at every point of a closed ring (top view)
fn ITQ_eRingNormals pts =
(
	local out = #(), n = pts.count, i, a, b, tg, ccw = (ITQ_eArea2 pts) > 0
	for i = 1 to n do
	(
		a = pts[if i == 1 then n else i - 1]; b = pts[if i == n then 1 else i + 1]
		tg = b - a; tg.z = 0
		if (length tg) < 1e-6 then tg = [1, 0, 0]
		append out (normalize (if ccw then [tg.y, -tg.x, 0] else [-tg.y, tg.x, 0]))
	)
	out
)
-- the splines of a shape sampled every stepM meters, in the shape's own space: #(#(points, closed), ...)
fn ITQ_eSplinePaths spl stepM gM =
(
	local out = #(), si, ln, n, k, pts, tm, cl, ns = 0
	if spl != undefined and (isValidNode spl) and (superClassOf spl == Shape) then
	(
		try
		(
			tm = inverse spl.transform
			ns = numSplines spl
			for si = 1 to ns do
			(
				ln = (curveLength spl si) / gM
				cl = isClosed spl si
				n = amax #(2, (ln / (amax #(0.2, stepM)) + 0.5) as integer)
				pts = #()
				for k = 0 to (if cl then n - 1 else n) do append pts (((lengthInterp spl si (k / (n as float))) * tm) / gM)
				if pts.count >= 2 then append out #(pts, cl)
			)
		) catch (out = #())
	)
	out
)
-- frames along a path: #(tangents, left normals, arc length at every point)
fn ITQ_eFrames pts cl =
(
	local n = pts.count, tg = #(), nl = #(), sl = #(0.0), i, a, b, d
	for i = 1 to n do
	(
		a = if i > 1 then pts[i - 1] else (if cl then pts[n] else pts[i])
		b = if i < n then pts[i + 1] else (if cl then pts[1] else pts[i])
		d = b - a; d.z = 0
		if (length d) < 1e-6 then d = [1, 0, 0]
		d = normalize d
		append tg d; append nl [-d.y, d.x, 0]
		if i > 1 then append sl (sl[i - 1] + (distance pts[i - 1] pts[i]))
	)
	#(tg, nl, sl)
)
-- arc length at the end of segment i (handles the closing segment)
fn ITQ_eSEnd pts fr i =
(
	if i < pts.count then fr[3][i + 1] else fr[3][pts.count] + (distance pts[pts.count] pts[1])
)
-- is arc length s inside one of the cut intervals (ITQ_eCut = #(#(a, b), ...))
fn ITQ_eInCut s =
(
	local hit = false, c
	if ITQ_eCut != undefined then for c in ITQ_eCut while not hit do if s > c[1] and s < c[2] then hit = true
	hit
)
-- the path with extra points exactly at the given arc lengths (so cuts end exactly there)
fn ITQ_eRefine pts cl sList =
(
	local fr = ITQ_eFrames pts cl, n = pts.count, out = #(), i, j, s0, s1, s, last, srt
	srt = sort (for s in sList collect s)
	last = if cl then n else n - 1
	for i = 1 to last do
	(
		j = if i == n then 1 else i + 1
		append out pts[i]
		s0 = fr[3][i]; s1 = ITQ_eSEnd pts fr i
		for s in srt where s > s0 + 0.05 and s < s1 - 0.05 do append out (pts[i] + (pts[j] - pts[i]) * ((s - s0) / (s1 - s0)))
	)
	if not cl then append out pts[n]
	out
)
-- 2D crossing of segments a-b and c-d: #(t on ab, u on cd) or undefined
fn ITQ_eSegX a b c d =
(
	local r = b - a, q = d - c, w = c - a, den = r.x * q.y - r.y * q.x, t, u, res = undefined
	if (abs den) > 1e-9 then
	(
		t = (w.x * q.y - w.y * q.x) / den; u = (w.x * r.y - w.y * r.x) / den
		if t >= 0.0 and t <= 1.0 and u >= 0.0 and u <= 1.0 then res = #(t, u)
	)
	res
)
-- ribbon along an open polyline around a centre C: offsets oA..oB away from C, heights zA..zB
-- face: 0 up, 1 facing away from C, -1 facing C
fn ITQ_eRibbon pts C oA oB zA zB mid face =
(
	local n = pts.count, nv = #(), i, tg, v, p1, p2, p3, p4, w
	for i = 1 to n do
	(
		tg = pts[amin #(n, i + 1)] - pts[amax #(1, i - 1)]; tg.z = 0
		v = if (length tg) < 1e-6 then [1, 0, 0] else normalize [tg.y, -tg.x, 0]
		if (dot v (pts[i] - C)) < 0 then v = -v
		append nv v
	)
	for i = 1 to n - 1 do
	(
		p1 = pts[i] + nv[i] * oA + [0, 0, zA]; p2 = pts[i + 1] + nv[i + 1] * oA + [0, 0, zA]
		p3 = pts[i + 1] + nv[i + 1] * oB + [0, 0, zB]; p4 = pts[i] + nv[i] * oB + [0, 0, zB]
		w = if face == 0 then [0, 0, 1] else (nv[i] + nv[i + 1]) * face
		ITQ_eQuadP p1 p2 p3 p4 mid w
	)
)
-- strip along a path between lateral offsets oA and oB (left = +), heights zA / zB above the path.
-- face: 0 up, 2 down, 1 facing left, -1 facing right. dash > 0 keeps only dashes (dash on, gap off)
fn ITQ_eStrip pts fr cl oA oB zA zB mid face dash gap =
(
	local n = pts.count, nl = fr[2], sl = fr[3], i, j, last, p1, p2, p3, p4, s0, s1, w
	last = if cl then n else n - 1
	for i = 1 to last do
	(
		j = if i == n then 1 else i + 1
		s0 = sl[i]; s1 = ITQ_eSEnd pts fr i
		if (dash <= 0 or (mod ((s0 + s1) / 2.0) (dash + gap)) < dash) and not (ITQ_eInCut ((s0 + s1) / 2.0)) then
		(
			p1 = pts[i] + nl[i] * oA + [0, 0, zA]; p2 = pts[j] + nl[j] * oA + [0, 0, zA]
			p3 = pts[j] + nl[j] * oB + [0, 0, zB]; p4 = pts[i] + nl[i] * oB + [0, 0, zB]
			w = if face == 0 then [0, 0, 1] else if face == 2 then [0, 0, -1] else nl[i] * face
			ITQ_eQuad p1 p2 p3 p4 [oA, s0, 0] [oA, s1, 0] [oB, s1, 0] [oB, s0, 0] mid w
		)
	)
)
-- point, tangent and left normal at arc length s along a path
fn ITQ_eAt pts fr cl s =
(
	local n = pts.count, i, j, s0, s1, f, res = undefined, last = if cl then n else n - 1
	for i = 1 to last while res == undefined do
	(
		j = if i == n then 1 else i + 1
		s0 = fr[3][i]; s1 = ITQ_eSEnd pts fr i
		if s <= s1 + 1e-6 then
		(
			f = if s1 - s0 < 1e-6 then 0.0 else (s - s0) / (s1 - s0)
			res = #(pts[i] + (pts[j] - pts[i]) * f, fr[1][i], fr[2][i])
		)
	)
	if res == undefined then res = #(pts[n], fr[1][n], fr[2][n])
	res
)
-- writes the buffer into a mesh (scene units); weld joins the separate quads so smoothing groups work
fn ITQ_eApply msh gM doWeld =
(
	local i, nf, vv = #()
	for i = 1 to ITQ_eV.count do append vv (ITQ_eV[i] * gM)
	setMesh msh vertices:vv faces:ITQ_eF materialIDs:ITQ_eI
	if ITQ_eUV.count > 0 then
	(
		meshop.setMapSupport msh 1 true
		meshop.setNumMapVerts msh 1 ITQ_eUV.count
		for i = 1 to ITQ_eUV.count do meshop.setMapVert msh 1 i ITQ_eUV[i]
		meshop.setNumMapFaces msh 1 ITQ_eF.count
		for i = 1 to ITQ_eF.count do meshop.setMapFace msh 1 i ITQ_eF[i]
	)
	nf = msh.numfaces
	for i = 1 to nf do setFaceSmoothGroup msh i (if i <= ITQ_eSG.count and ITQ_eSG[i] == 1 then 1 else 0)
	if doWeld and nf > 0 then try (meshop.weldVertsByThreshold msh #{1..msh.numverts} (0.0005 * gM)) catch ()
	try (meshop.autoEdge msh #{1..(msh.numfaces * 3)} 1.0 type:#SetClear) catch ()
)

/* ================= materials ================= */
-- kind: #road, #terrain, #water, #horizon -> Multi/Sub-Object with one named slot per material ID
fn ITQ_EnvMaterial kind =
(
	local names, cols, mm, i, m
	if kind == #terrain then
	(
		names = #("Grass", "Rock", "Snow", "Water", "Sand")
		cols = #((color 96 122 66), (color 122 114 102), (color 236 238 240), (color 42 82 100), (color 206 186 146))
	)
	else if kind == #water then
	(
		names = #("Water", "Bank", "Bed", "Grass")
		cols = #((color 42 82 100), (color 152 142 126), (color 92 86 70), (color 96 122 66))
	)
	else if kind == #horizon then
	(
		names = #("BuildingsLight", "BuildingsDark", "Mountains", "Trees", "Ground")
		cols = #((color 202 198 190), (color 82 96 110), (color 112 116 112), (color 62 86 52), (color 122 124 98))
	)
	else
	(
		names = #("Asphalt", "MarkingWhite", "MarkingYellow", "Curb", "Sidewalk", "Grass", "Metal", "Lamp", "Trunk", "Foliage", "Glass")
		cols = #((color 52 52 54), (color 232 232 228), (color 226 182 42), (color 172 170 162), (color 192 184 172), (color 92 122 62), (color 72 74 78), (color 255 214 160), (color 92 66 46), (color 70 106 50), (color 160 190 200))
	)
	mm = Multimaterial numsubs:names.count name:("ITQ_" + (kind as string))
	for i = 1 to names.count do
	(
		m = try (PhysicalMaterial name:("ITQ_" + names[i])) catch (undefined)
		if m != undefined then
		(
			m.base_color = cols[i]
			m.roughness = 0.75
			if names[i] == "Water" then (m.roughness = 0.03; m.transparency = 0.8; m.trans_color = cols[i]; try (m.trans_ior = 1.33) catch ())
			if names[i] == "Metal" then (m.metalness = 0.8; m.roughness = 0.35)
			if names[i] == "Glass" then (m.roughness = 0.02; m.transparency = 0.85; m.trans_color = cols[i])
			if names[i] == "Lamp" then try (m.emission = 1.0; m.emit_color = cols[i]; m.emit_luminance = 1500.0) catch ()
			if names[i] == "Snow" then m.roughness = 0.5
			if names[i] == "BuildingsDark" then (m.roughness = 0.25; m.metalness = 0.2)
		)
		else
		(
			m = StandardMaterial name:("ITQ_" + names[i]) diffuse:cols[i]
			if names[i] == "Water" or names[i] == "Glass" then m.opacity = 30
			if names[i] == "Lamp" then m.selfIllumAmount = 100
		)
		mm.materialIDList[i] = i
		mm.materialList[i] = m
		mm.names[i] = names[i]
	)
	mm
)

/* ================= ITQ Road (street network) ================= */
plugin simpleObject ITQ_Road
	name:"ITQ Road"
	classID:#(0x5c41e2a9, 0x1d7b3f60)
	category:"ITQAN Tools"
	version:2
(
	local gM
	parameters pMain rollout:rMain
	(
		rSpline type:#node
		rStep type:#float ui:spStep default:2.0
		rElev type:#float ui:spElev default:0.0
		rOneWay type:#boolean ui:chkOneWay default:false
		rLanes type:#integer ui:spLanes default:2
		rLaneW type:#float ui:spLaneW default:3.5
		rMedian type:#float ui:spMed default:2.0
		rMedType type:#integer ui:ddMedType default:1
		rWalk type:#float ui:spWalk default:3.5
		rCurbH type:#float ui:spCurbH default:0.15
		rParking type:#boolean ui:chkParking default:false
		rJunc type:#integer ui:ddJunc default:2
		rCorner type:#float ui:spCorner default:6.0
		rIsland type:#float ui:spIsland default:6.0
		rRev type:#integer default:0
	)
	parameters pDetail rollout:rDetail
	(
		rMark type:#boolean ui:chkMark default:true
		rCenter type:#integer ui:ddCenter default:1
		rCross type:#boolean ui:chkCross default:true
		rCrossW type:#float ui:spCrossW default:4.0
		rCrossEvery type:#float ui:spCrossEvery default:0.0
		rLights type:#float ui:spLights default:25.0
		rLightH type:#float ui:spLightH default:9.0
		rLightSide type:#integer ui:ddLightSide default:1
		rTrees type:#float ui:spTrees default:12.0
		rTreeH type:#float ui:spTreeH default:7.0
		rTreeKind type:#integer ui:ddTreeKind default:1
		rMedTrees type:#boolean ui:chkMedTrees default:true
		rFurn type:#float ui:spFurn default:30.0
		rShelter type:#float ui:spShelter default:0.0
		rSeed type:#integer ui:spSeed default:3
	)
	-- cross-section: #(half width of the carriageway, median, sidewalk, curb height, lane width, lanes each way, parking lane)
	fn layout =
	(
		local med = if rOneWay then 0.0 else rMedian, lw = rLaneW, n = amax #(1, rLanes), pk = if rParking then 2.5 else 0.0
		#((if rOneWay then n * lw / 2.0 + pk else n * lw + med / 2.0 + pk), med, rWalk, rCurbH, lw, n, pk)
	)
	-- distance from the junction centre to where the streets start (curb corner radius beyond the carriageway)
	fn juncR hw = if rJunc == 3 then amax #(hw + rCorner, rIsland + 2.0 * rLaneW + 1.5) else hw + rCorner
	-- adds arms to the junction at c (or a new junction when none is near)
	fn jAdd jn c arms rd =
	(
		local k, m, done = false, ar, same
		for k = 1 to jn.count while not done do
		(
			if (distance [jn[k][1].x, jn[k][1].y, 0] [c.x, c.y, 0]) < rd * 0.8 then
			(
				for ar in arms do
				(
					same = false
					for m in jn[k][2] do if m[1] == ar[1] and (dot m[4] ar[4]) > 0.95 then same = true
					if not same then append jn[k][2] ar
				)
				done = true
			)
		)
		if not done then append jn #(c, arms)
		jn
	)
	-- arms of a street passing a junction at arc length s (one arm when it starts / ends there)
	fn jPass pIdx s fr pts len cl =
	(
		local out = #(), tg
		tg = (ITQ_eAt pts fr cl s)[2]
		if cl or s + 1.0 < len then append out #(pIdx, s, 1, tg)
		if cl or s - 1.0 > 0.0 then append out #(pIdx, s, -1, -tg)
		out
	)
	-- all junctions of the network: crossings, T-junctions and corners between the splines of the shape.
	-- junction = #(centre, arms); arm = #(path index, arc length at the centre, direction +1 / -1, unit direction from the centre)
	fn findJunctions paths hw =
	(
		local jn = #(), frs = #(), ends = #(), a, b, i, j, ni, nj, pa, pb, hit, c, sa, sb, k, pp, fr, en, best, bd, d, q, u, rd = juncR hw, dd, arm, len, armsA, v, ia, jb
		for pp in paths do (fr = ITQ_eFrames pp[1] pp[2]; append frs fr; append ends (ITQ_eSEnd pp[1] fr (if pp[2] then pp[1].count else pp[1].count - 1)))
		-- crossings between segments (chunks of 16 segments are skipped quickly by their bounding boxes)
		for a = 1 to paths.count do for b = a to paths.count do
		(
			pa = paths[a][1]; pb = paths[b][1]
			ni = if paths[a][2] then pa.count else pa.count - 1
			nj = if paths[b][2] then pb.count else pb.count - 1
			for i = 1 to ni do
			(
				for j = (if a == b then i + 3 else 1) to nj do
				(
					ia = if i == pa.count then 1 else i + 1
					jb = if j == pb.count then 1 else j + 1
					-- quick reject: segments far apart; also skip the closing neighbours of a closed street
					if not (a == b and paths[a][2] and i == 1 and j >= nj - 1) and (distance ((pa[i] + pa[ia]) / 2.0) ((pb[j] + pb[jb]) / 2.0)) < ((distance pa[i] pa[ia]) + (distance pb[j] pb[jb])) then
					(
						hit = ITQ_eSegX pa[i] pa[ia] pb[j] pb[jb]
						if hit != undefined then
						(
							c = pa[i] + (pa[ia] - pa[i]) * hit[1]
							sa = frs[a][3][i] + ((ITQ_eSEnd pa frs[a] i) - frs[a][3][i]) * hit[1]
							sb = frs[b][3][j] + ((ITQ_eSEnd pb frs[b] j) - frs[b][3][j]) * hit[2]
							armsA = jPass a sa frs[a] pa ends[a] paths[a][2]
							join armsA (jPass b sb frs[b] pb ends[b] paths[b][2])
							jn = jAdd jn c armsA rd
						)
					)
				)
			)
		)
		-- open ends that touch another street (T-junctions, corners)
		for a = 1 to paths.count where not paths[a][2] do for en in #(1, -1) do
		(
			pa = paths[a][1]
			q = if en == 1 then pa[1] else pa[pa.count]
			best = undefined; bd = hw + 2.0
			for b = 1 to paths.count do
			(
				pb = paths[b][1]
				nj = if paths[b][2] then pb.count else pb.count - 1
				for j = 1 to nj do
				(
					if not (a == b and ((en == 1 and j < 4) or (en == -1 and j > nj - 3))) then
					(
						c = pb[j]; d = pb[if j == pb.count then 1 else j + 1] - c
						len = dot d d
						u = if len < 1e-9 then 0.0 else amax #(0.0, amin #(1.0, (dot (q - c) d) / len))
						dd = distance [q.x, q.y, 0] [(c + d * u).x, (c + d * u).y, 0]
						if dd < bd then (bd = dd; best = #(b, j, u, c + d * u))
					)
				)
			)
			if best != undefined then
			(
				b = best[1]; j = best[2]
				sb = frs[b][3][j] + (ITQ_eSEnd paths[b][1] frs[b] j - frs[b][3][j]) * best[3]
				c = best[4]
				-- the touching street keeps one arm, pointing back along itself from the junction
				sa = if en == 1 then -bd else ends[a] + bd
				v = (ITQ_eAt pa frs[a] false (if en == 1 then amin #(rd, ends[a]) else amax #(0.0, ends[a] - rd)))[1] - c
				v.z = 0
				if (length v) < 1e-6 then v = [1, 0, 0]
				armsA = jPass b sb frs[b] paths[b][1] ends[b] paths[b][2]
				append armsA #(a, sa, en, normalize v)
				jn = jAdd jn c armsA rd
			)
		)
		jn
	)
	-- builds one junction: asphalt between the streets, rounded corner curbs and sidewalks, or a roundabout island
	fn buildJunction jn hw wk ch rd =
	(
		local C = jn[1], arms = jn[2], n, angs = #(), ord, k, ar, dk, nk, dn, nn, Lk, Rn, gap, poly = #(), corner, cp, a0, a1, sw, m, i, den, tt, ctrl, isl, rr, ring = #()
		n = arms.count
		if n == 0 then return false
		for ar in arms do append angs (atan2 ar[4].y ar[4].x)
		-- arms in counter-clockwise order
		ord = #()
		for k = 1 to n do
		(
			i = 1
			while i <= ord.count and angs[ord[i]] < angs[k] do i += 1
			insertItem k ord i
		)
		for k = 1 to n do
		(
			ar = arms[ord[k]]; dk = ar[4]; nk = [-dk.y, dk.x, 0]
			dn = arms[ord[if k == n then 1 else k + 1]][4]; nn = [-dn.y, dn.x, 0]
			append poly (C + dk * rd - nk * hw); Lk = C + dk * rd + nk * hw
			append poly Lk
			Rn = C + dn * rd - nn * hw
			gap = if n == 1 then 360.0 else mod (angs[ord[if k == n then 1 else k + 1]] - angs[ord[k]] + 720.0) 360.0
			cp = #()
			if gap >= 179.0 then
			(
				-- the outside of a bend / a dead end: around the centre at the street half width
				a0 = atan2 nk.y nk.x; a1 = atan2 (-nn.y) (-nn.x)
				sw = mod (a1 - a0 + 720.0) 360.0
				if n == 1 then sw = 180.0
				m = amax #(2, (sw / 15.0) as integer)
				for i = 0 to m do append cp (C + [hw * (cos (a0 + sw * i / m)), hw * (sin (a0 + sw * i / m)), 0])
			)
			else
			(
				-- the inside corner: a curb curve that meets both streets
				den = dk.x * dn.y - dk.y * dn.x
				ctrl = if (abs den) < 0.05 then (Lk + Rn) / 2.0 else (tt = ((Rn - Lk).x * dn.y - (Rn - Lk).y * dn.x) / den; Lk + dk * tt)
				for i = 1 to 7 do (tt = i / 8.0; append cp (Lk * ((1 - tt) * (1 - tt)) + ctrl * (2 * (1 - tt) * tt) + Rn * (tt * tt)))
			)
			for i in cp do append poly i
			corner = #(Lk)
			join corner cp
			append corner Rn
			-- curb face, curb stone, sidewalk and its outer edge around the corner
			ITQ_eRibbon corner C 0 0 0 ch 4 (-1)
			if wk > 0.05 then
			(
				ITQ_eRibbon corner C 0 0.18 ch ch 4 0
				ITQ_eRibbon corner C 0.18 wk ch ch 5 0
				ITQ_eRibbon corner C wk wk 0 ch 5 1
			)
		)
		ITQ_eFill poly 1 [0, 0, 1]
		-- roundabout: a raised planted island in the middle
		if rJunc == 3 and n >= 3 then
		(
			rr = amin #(rIsland, rd - hw - 1.0)
			if rr > 1.0 then
			(
				for i = 0 to 31 do append ring (C + [rr * (cos (i * 11.25)), rr * (sin (i * 11.25)), 0])
				for i = 1 to 32 do
				(
					k = if i == 32 then 1 else i + 1
					ITQ_eQuadP ring[i] ring[k] (ring[k] + [0, 0, ch]) (ring[i] + [0, 0, ch]) 4 (((ring[i] + ring[k]) / 2.0) - C)
				)
				ITQ_eFill (for i in ring collect (i + [0, 0, ch])) 6 [0, 0, 1]
				if rTrees > 2.0 and rr > 3.0 then ITQ_eTree (C + [0, 0, ch]) (rTreeH * 1.2) rTreeKind 1.0 9 10
			)
		)
		true
	)
	-- zebra crossing starting at arc length s, running towards dir (+1 / -1), with a stop line behind it
	fn crossAt pts fr cl s dir hw med =
	(
		local fa = ITQ_eAt pts fr cl s, ts, cw = rCrossW, x, p
		ts = fa[2] * dir
		x = -hw + 0.5
		while x + 0.5 <= hw - 0.4 do
		(
			if (abs x) > med / 2.0 + 0.1 or med <= 0.1 or rMedType == 2 then
			(
				p = fa[1] + ts * (cw / 2.0) + fa[3] * (x + 0.25) + [0, 0, 0.007]
				ITQ_eBox p ts cw 0.5 0.0 0.002 2
			)
			x += 1.0
		)
		p = fa[1] + ts * (cw + 1.2) + [0, 0, 0.007]
		ITQ_eBox p fa[3] (2.0 * hw - 0.6) 0.4 0.0 0.002 2
	)
	-- bench and litter bin on a sidewalk, facing the road (n = towards the road)
	fn bench p tg nv =
	(
		ITQ_eBox (p + [0, 0, 0.42]) tg 1.8 0.45 0.0 0.06 9
		ITQ_eBox (p - nv * 0.2 + [0, 0, 0.48]) tg 1.8 0.06 0.0 0.42 9
		ITQ_eBox (p + tg * 0.75) tg 0.08 0.45 0.0 0.42 7
		ITQ_eBox (p - tg * 0.75) tg 0.08 0.45 0.0 0.42 7
		ITQ_eCurSG = 1
		ITQ_ePrism (p + tg * 1.5) 0.22 0.0 0.85 10 7 true
		ITQ_eCurSG = 0
	)
	-- bus shelter: posts, a glass back wall and a roof
	fn shelter p tg nv =
	(
		local k
		for k in #(-1.8, 1.8) do ITQ_eBox (p + tg * k - nv * 0.6) tg 0.08 0.08 0.0 2.5 7
		ITQ_eBox (p - nv * 0.62) tg 3.6 0.03 0.1 2.3 11
		ITQ_eBox (p - nv * 0.2) tg 4.2 1.8 2.5 2.62 7
		ITQ_eBox (p - nv * 0.45 + [0, 0, 0.45]) tg 2.6 0.4 0.0 0.06 9
	)
	-- one street along one path; cuts = arc-length intervals taken by junctions: #(full cut, markings cut, furniture cut)
	fn roadAlong pts cl cuts juncS =
	(
		local fr, lay = layout(), hw, med, eL, eR, wk, ch, k, o, s, sEnd, fa, p, sc, lanesL, lw, pk, x, sg, cutA, cutM, cutF, cw = rCrossW, mids = #(), js, inner
		hw = lay[1]; med = lay[2]; wk = lay[3]; ch = lay[4]; lw = lay[5]; lanesL = lay[6]; pk = lay[7]
		eL = hw; eR = -hw
		cutA = cuts[1]; cutM = cuts[2]; cutF = cuts[3]
		fr = ITQ_eFrames pts cl
		sEnd = ITQ_eSEnd pts fr (if cl then pts.count else pts.count - 1)
		-- mid-block crossings, away from the junctions
		if rCrossEvery > 5.0 then
		(
			s = rCrossEvery
			while s < sEnd - rCrossEvery * 0.5 do
			(
				ITQ_eCut = cutF
				if not (ITQ_eInCut s) then (append mids s; append cutM #(s - cw / 2.0 - 0.6, s + cw / 2.0 + 0.6))
				s += rCrossEvery
			)
		)
		-- carriageway (full width; the median stands on it)
		ITQ_eCut = cutA
		ITQ_eStrip pts fr cl eR eL 0 0 1 0 0 0
		-- curbs and sidewalks on both sides
		for sg in #(1, -1) do
		(
			o = if sg == 1 then eL else eR
			ITQ_eStrip pts fr cl o o 0 ch 4 (-sg) 0 0
			if wk > 0.05 then
			(
				ITQ_eStrip pts fr cl o (o + sg * 0.18) ch ch 4 0 0 0
				ITQ_eStrip pts fr cl (o + sg * 0.18) (o + sg * wk) ch ch 5 0 0 0
				ITQ_eStrip pts fr cl (o + sg * wk) (o + sg * wk) 0 ch 5 sg 0 0
			)
			else ITQ_eStrip pts fr cl o (o + sg * 0.2) ch ch 4 0 0 0
		)
		-- median: 1 raised and planted, 3 concrete barrier (2 = painted); it stops before junctions and crossings
		ITQ_eCut = cutM
		if med > 0.1 and rMedType == 1 then
		(
			ITQ_eStrip pts fr cl (med / 2.0) (med / 2.0) 0 ch 4 1 0 0
			ITQ_eStrip pts fr cl (-med / 2.0) (-med / 2.0) 0 ch 4 (-1) 0 0
			ITQ_eStrip pts fr cl (-med / 2.0) (med / 2.0) ch ch 6 0 0 0
		)
		else if med > 0.1 and rMedType == 3 then
		(
			ITQ_eStrip pts fr cl 0.3 0.3 0 0.85 4 1 0 0
			ITQ_eStrip pts fr cl (-0.3) (-0.3) 0 0.85 4 (-1) 0 0
			ITQ_eStrip pts fr cl (-0.3) 0.3 0.85 0.85 4 0 0 0
		)
		-- markings, slightly above the asphalt
		if rMark then
		(
			ITQ_eStrip pts fr cl (eL - 0.45) (eL - 0.3) 0.006 0.006 2 0 0 0
			ITQ_eStrip pts fr cl (eR + 0.3) (eR + 0.45) 0.006 0.006 2 0 0 0
			-- parking lanes: a line and the bays
			if pk > 0 then for sg in #(1, -1) do
			(
				x = sg * (hw - pk)
				ITQ_eStrip pts fr cl (x - 0.06) (x + 0.06) 0.006 0.006 2 0 0 0
				ITQ_eStrip pts fr cl (amin #(x, sg * (hw - 0.3))) (amax #(x, sg * (hw - 0.3))) 0.006 0.006 2 0 0.12 5.88
			)
			if rOneWay then
			(
				for k = 1 to lanesL - 1 do (x = eR + pk + k * lw; ITQ_eStrip pts fr cl (x - 0.07) (x + 0.07) 0.006 0.006 2 0 3.0 6.0)
			)
			else
			(
				for k = 1 to lanesL - 1 do
				(
					x = med / 2.0 + k * lw
					ITQ_eStrip pts fr cl (x - 0.07) (x + 0.07) 0.006 0.006 2 0 3.0 6.0
					ITQ_eStrip pts fr cl (-x - 0.07) (-x + 0.07) 0.006 0.006 2 0 3.0 6.0
				)
				if med <= 0.1 then
				(
					-- centre line: 1 double yellow, 2 single yellow, 3 dashed white
					if rCenter == 1 then (ITQ_eStrip pts fr cl 0.06 0.18 0.006 0.006 3 0 0 0; ITQ_eStrip pts fr cl (-0.18) (-0.06) 0.006 0.006 3 0 0 0)
					else if rCenter == 2 then ITQ_eStrip pts fr cl (-0.07) 0.07 0.006 0.006 3 0 0 0
					else ITQ_eStrip pts fr cl (-0.07) 0.07 0.006 0.006 2 0 3.0 6.0
				)
				else if rMedType == 2 then
				(
					ITQ_eStrip pts fr cl (med / 2.0 - 0.15) (med / 2.0) 0.006 0.006 3 0 0 0
					ITQ_eStrip pts fr cl (-med / 2.0) (-med / 2.0 + 0.15) 0.006 0.006 3 0 0 0
				)
			)
		)
		ITQ_eCut = #()
		-- crossings: in front of every junction arm, at open ends, and every rCrossEvery
		if rCross then
		(
			for js in juncS do crossAt pts fr cl js[1] js[2] hw med
			if not cl and sEnd > 2.0 * rCrossW + 8.0 then
			(
				ITQ_eCut = cutA
				if not (ITQ_eInCut 0.5) then crossAt pts fr cl 1.5 1 hw med
				if not (ITQ_eInCut (sEnd - 0.5)) then crossAt pts fr cl (sEnd - 1.5) (-1) hw med
				ITQ_eCut = #()
			)
		)
		for s in mids do crossAt pts fr cl (s - cw / 2.0) 1 hw med
		ITQ_eCut = cutF
		-- street lights
		if rLights > 2.0 then
		(
			s = rLights / 2.0
			while s < sEnd - 1.0 do
			(
				if not (ITQ_eInCut s) then
				(
					fa = ITQ_eAt pts fr cl s
					if rLightSide == 4 and med >= 0.8 and rMedType != 2 then ITQ_eLamp (fa[1] + [0, 0, (if rMedType == 3 then 0.85 else ch)]) fa[3] (rLightH - ch) 7 8 true
					else
					(
						if rLightSide == 1 or rLightSide == 2 then ITQ_eLamp (fa[1] + fa[3] * (eL + 0.6) + [0, 0, ch]) (-fa[3]) rLightH 7 8 false
						if rLightSide == 1 or rLightSide == 3 then ITQ_eLamp (fa[1] + fa[3] * (eR - 0.6) + [0, 0, ch]) fa[3] rLightH 7 8 false
					)
				)
				s += rLights
			)
		)
		-- trees: in pits on the sidewalks (between the lights), and on a planted median
		if rTrees > 2.0 then
		(
			s = rTrees / 2.0 + (if rLights > 2.0 then rLights / 4.0 else 0.0)
			while s < sEnd - 1.0 do
			(
				if not (ITQ_eInCut s) then
				(
					fa = ITQ_eAt pts fr cl s
					for sg in #(1, -1) where wk >= 2.0 do
					(
						o = (if sg == 1 then eL else eR) + sg * (amin #(wk * 0.35, 1.6))
						p = fa[1] + fa[3] * o + [0, 0, ch]
						sc = random 0.85 1.15
						ITQ_eBox (p + [0, 0, 0.004]) fa[2] 1.2 1.2 0.0 0.002 6
						ITQ_eTree p rTreeH rTreeKind sc 9 10
					)
					inner = false
					for x in mids do if (abs (s - x)) < cw then inner = true
					if rMedTrees and med >= 1.6 and rMedType == 1 and not inner then ITQ_eTree (fa[1] + [0, 0, ch]) rTreeH rTreeKind (random 0.85 1.15) 9 10
				)
				s += rTrees
			)
		)
		-- benches with bins, and bus shelters, near the outer edge of the sidewalks
		if wk >= 2.5 then
		(
			if rFurn > 3.0 then
			(
				s = rFurn * 0.5 + 3.0
				while s < sEnd - 2.0 do
				(
					if not (ITQ_eInCut s) then
					(
						fa = ITQ_eAt pts fr cl s
						for sg in #(1, -1) do bench (fa[1] + fa[3] * (sg * (hw + wk - 0.55)) + [0, 0, ch]) (fa[2] * sg) (fa[3] * (-sg))
					)
					s += rFurn
				)
			)
			if rShelter > 10.0 then
			(
				s = rShelter * 0.5
				while s < sEnd - 3.0 do
				(
					if not (ITQ_eInCut s) then
					(
						fa = ITQ_eAt pts fr cl s
						for sg in #(1, -1) do shelter (fa[1] + fa[3] * (sg * (hw + wk - 0.7)) + [0, 0, ch]) (fa[2] * sg) (fa[3] * (-sg))
					)
					s += rShelter
				)
			)
		)
		ITQ_eCut = #()
	)
	rollout rMain "ITQ Road"
	(
		fn shapeFilt o = superClassOf o == Shape
		label lTop "All sizes in meters" align:#center
		label lTop2 "All splines of one shape = one network" align:#center
		pickbutton pbSpl "Pick road spline" width:150 filter:shapeFilt tooltip:"Every spline in the shape becomes a street; where they cross or touch, junctions are built. Attach all streets into one shape for a whole network."
		label lSpl "" align:#left
		button btnUpd "Update from spline" width:150
		spinner spStep "Curve division (m):" type:#float range:[0.3,50,2] fieldwidth:46
		spinner spElev "Lift above spline:" type:#float range:[-50,50,0] fieldwidth:46
		checkbox chkOneWay "One-way street"
		spinner spLanes "Lanes (each way):" type:#integer range:[1,8,2] fieldwidth:46
		spinner spLaneW "Lane width:" type:#float range:[2.5,6,3.5] fieldwidth:46
		spinner spMed "Median width:" type:#float range:[0,40,2] fieldwidth:46
		dropdownlist ddMedType "Median:" items:#("Raised, planted", "Painted", "Concrete barrier")
		spinner spWalk "Sidewalk width:" type:#float range:[0,20,3.5] fieldwidth:46
		spinner spCurbH "Curb height:" type:#float range:[0,0.5,0.15] fieldwidth:46
		checkbox chkParking "Parking lane on both sides"
		group "Junctions"
		(
			dropdownlist ddJunc "Where streets meet:" items:#("Nothing (overlap)", "Junction with round corners", "Roundabout")
			spinner spCorner "Corner radius:" type:#float range:[1,40,6] fieldwidth:46
			spinner spIsland "Island radius:" type:#float range:[1,60,6] fieldwidth:46
		)
		button btnMat "Assign road materials" width:150
		button btnBld "Buildings along this road" width:150 tooltip:"Opens Buildings along Spline with this street, set back behind the sidewalks"
		fn sync =
		(
			lSpl.text = if rSpline != undefined and (isValidNode rSpline) then ("Spline: " + rSpline.name) else "No spline picked"
			spMed.enabled = not rOneWay; ddMedType.enabled = not rOneWay and rMedian > 0
			spCorner.enabled = rJunc > 1; spIsland.enabled = rJunc == 3
		)
		on rMain open do sync()
		on chkOneWay changed st do sync()
		on spMed changed v do sync()
		on ddJunc selected i do sync()
		on pbSpl picked obj do
		(
			local nds = refs.dependentNodes this
			rSpline = obj
			for nd in nds do nd.transform = obj.transform
			ITQ_EnvWatch obj
			rRev += 1
			sync()
		)
		on btnUpd pressed do (rRev += 1)
		on btnMat pressed do (for nd in (refs.dependentNodes this) do nd.material = ITQ_EnvMaterial #road)
		on btnBld pressed do
		(
			local lay = layout(), ok2 = false
			if rSpline == undefined or not (isValidNode rSpline) then messageBox "Pick the road spline first." title:"ITQ Road"
			else
			(
				ok2 = if ITQ_EnsureBuilding != undefined then ITQ_EnsureBuilding() else ITQ_BuildingScatterOpen != undefined
				if ok2 then
				(
					ITQ_BuildingScatterOpen()
					try
					(
						ITQ_BScatter.pathNode = rSpline
						ITQ_BScatter.lPath.text = "Spline: " + rSpline.name
						ITQ_BScatter.ddSide.selection = 3
						ITQ_BScatter.spOff.value = lay[1] + lay[3] + 2.0
					) catch ()
				)
			)
		)
	)
	rollout rDetail "Markings, Lights, Trees, Furniture"
	(
		checkbox chkMark "Road markings"
		dropdownlist ddCenter "Centre line (no median):" items:#("Double yellow", "Single yellow", "Dashed white")
		checkbox chkCross "Crossings at junctions and ends"
		spinner spCrossW "Crossing width:" type:#float range:[2,10,4] fieldwidth:46
		spinner spCrossEvery "Mid-block crossing every:" type:#float range:[0,2000,0] fieldwidth:46 tooltip:"0 = none"
		spinner spLights "Lights every (m, 0=off):" type:#float range:[0,200,25] fieldwidth:46
		spinner spLightH "Light height:" type:#float range:[3,20,9] fieldwidth:46
		dropdownlist ddLightSide "Lights on:" items:#("Both sides", "Left side", "Right side", "Median (twin arms)")
		spinner spTrees "Trees every (m, 0=off):" type:#float range:[0,200,12] fieldwidth:46
		spinner spTreeH "Tree height:" type:#float range:[2,30,7] fieldwidth:46
		dropdownlist ddTreeKind "Trees:" items:#("Broad-leaf", "Pine / cypress", "Palm")
		checkbox chkMedTrees "Trees on a planted median"
		spinner spFurn "Benches every (m, 0=off):" type:#float range:[0,500,30] fieldwidth:46
		spinner spShelter "Bus shelter every (0=off):" type:#float range:[0,5000,0] fieldwidth:46
		spinner spSeed "Random seed:" type:#integer range:[1,99999,3] fieldwidth:46
		fn sync =
		(
			ddCenter.enabled = rMark; spCrossW.enabled = rCross
			spLightH.enabled = rLights > 0; ddLightSide.enabled = rLights > 0
			spTreeH.enabled = rTrees > 0; ddTreeKind.enabled = rTrees > 0; chkMedTrees.enabled = rTrees > 0
		)
		on rDetail open do sync()
		on chkMark changed st do sync()
		on chkCross changed st do sync()
		on spLights changed v do sync()
		on spTrees changed v do sync()
	)
	on buildMesh do
	(
		local paths, pp, k, lay, hw, rd, jn = #(), jj, ar, cuts, sList, js, cw, rm, len, fr, cutA, cutM, cutF, ends = #()
		gM = units.decodeValue "1m"
		ITQ_eReset()
		seed rSeed
		try
		(
			paths = ITQ_eSplinePaths rSpline rStep gM
			for pp in paths do for k = 1 to pp[1].count do pp[1][k] = pp[1][k] + [0, 0, rElev]
			lay = layout(); hw = lay[1]; rd = juncR hw; cw = rCrossW
			rm = rd + (if rCross then cw + 1.8 else 0.6)
			if rJunc > 1 then jn = findJunctions paths hw
			for jj in jn do buildJunction jj hw lay[3] lay[4] rd
			-- every street: cut where the junctions are, with its crossings just outside them
			for k = 1 to paths.count do
			(
				fr = ITQ_eFrames paths[k][1] paths[k][2]
				len = ITQ_eSEnd paths[k][1] fr (if paths[k][2] then paths[k][1].count else paths[k][1].count - 1)
				cutA = #(); cutM = #(); cutF = #(); js = #(); sList = #()
				for jj in jn do for ar in jj[2] where ar[1] == k do
				(
					if ar[3] == 1 then
					(
						append cutA #(ar[2] - 0.01, ar[2] + rd); append cutM #(ar[2] - 0.01, ar[2] + rm); append cutF #(ar[2] - 0.01, ar[2] + rm + 1.0)
						append js #(ar[2] + rd + 0.6, 1)
						join sList #(ar[2] + rd, ar[2] + rm)
					)
					else
					(
						append cutA #(ar[2] - rd, ar[2] + 0.01); append cutM #(ar[2] - rm, ar[2] + 0.01); append cutF #(ar[2] - rm - 1.0, ar[2] + 0.01)
						append js #(ar[2] - rd - 0.6, -1)
						join sList #(ar[2] - rd, ar[2] - rm)
					)
				)
				-- a street that ends inside a junction is cut up to its end
				for ar in cutA do (if ar[1] < 0.0 then ar[1] = -1.0; if ar[2] > len then ar[2] = len + 1.0)
				sList = for sl in sList where sl > 0.05 and sl < len - 0.05 collect sl
				pp = if sList.count > 0 then ITQ_eRefine paths[k][1] paths[k][2] sList else paths[k][1]
				js = for sl in js where sl[1] > 0.0 and sl[1] < len collect sl
				roadAlong pp paths[k][2] #(cutA, cutM, cutF) js
			)
		) catch (ITQ_eReset(); format "ITQ Road: %\n" (getCurrentException()))
		ITQ_eApply mesh gM true
	)
	tool create
	(
		on mousePoint click do
		(
			case click of
			(
				1: (nodeTM.translation = gridPoint; #stop)
			)
		)
	)
)

/* ================= ITQ Terrain ================= */
plugin simpleObject ITQ_Terrain
	name:"ITQ Terrain"
	classID:#(0x2f6a9c13, 0x48e1b7d2)
	category:"ITQAN Tools"
	version:1
(
	local gM
	parameters pMain rollout:rMain
	(
		tType type:#integer ui:ddType default:1
		tW type:#float ui:spW default:600.0
		tD type:#float ui:spD default:600.0
		tSegs type:#integer ui:spSegs default:120
		tHeight type:#float ui:spHeight default:40.0
		tScale type:#float ui:spScale default:150.0
		tOct type:#integer ui:spOct default:4
		tRough type:#float ui:spRough default:50.0
		tDir type:#float ui:spDir default:30.0
		tFlatR type:#float ui:spFlatR default:120.0
		tFall type:#float ui:spFall default:120.0
		tEdge type:#float ui:spEdge default:0.0
		tSeed type:#integer ui:spSeed default:1
		tWater type:#boolean ui:chkWater default:false
		tWaterH type:#float ui:spWaterH default:2.0
		tRock type:#float ui:spRock default:35.0
		tSnow type:#boolean ui:chkSnow default:true
		tSnowH type:#float ui:spSnowH default:75.0
	)
	-- 0..1 fractal noise (ridged for mountains)
	fn fbm x y =
	(
		local s = 0.0, amp = 1.0, fq = 1.0 / (amax #(1.0, tScale)), k, nsum = 0.0, v
		for k = 1 to (amax #(1, tOct)) do
		(
			v = noise3 [x * fq + tSeed * 13.7, y * fq - tSeed * 7.3, k * 3.1 + tSeed * 0.37]
			if tType == 2 then v = 1.0 - (abs v) * 2.0
			s += v * amp; nsum += amp
			amp *= tRough / 100.0; fq *= 2.03
		)
		amax #(0.0, amin #(1.0, 0.5 + 0.5 * s / nsum))
	)
	-- ground height at x, y
	fn heightAt x y =
	(
		local h, d = sqrt (x * x + y * y), m, u, cs = cos tDir, sn = sin tDir, crest
		if tType == 3 then
		(
			-- desert dunes: long asymmetric ridges across the wind, broken by noise
			u = (x * cs + y * sn) / (amax #(1.0, tScale)) * 360.0 + (fbm x y) * 220.0
			crest = 0.5 + 0.5 * (sin u)
			h = tHeight * (pow crest 1.6) * (0.55 + 0.45 * (fbm (x * 0.5) (y * 0.5)))
		)
		else if tType == 4 then h = tHeight * 0.15 * (fbm x y)
		else if tType == 2 then h = tHeight * (pow (fbm x y) 1.8)
		else h = tHeight * (fbm x y)
		-- flat ground for the city in the middle, rising towards the outside
		m = ITQ_eSmooth tFlatR (tFlatR + tFall) d
		h = h * m
		-- optional raised rim far out (a valley closed by hills)
		if tEdge > 0 then h += tEdge * (ITQ_eSmooth ((amin #(tW, tD)) * 0.3) ((amin #(tW, tD)) * 0.5) d)
		h
	)
	rollout rMain "ITQ Terrain"
	(
		label lTop "All sizes in meters" align:#center
		dropdownlist ddType "Type:" items:#("Rolling hills", "Mountains", "Desert dunes", "Plain (gentle)")
		spinner spW "Width:" type:#float range:[10,50000,600] fieldwidth:56
		spinner spD "Length:" type:#float range:[10,50000,600] fieldwidth:56
		spinner spSegs "Segments:" type:#integer range:[4,400,120] fieldwidth:56 tooltip:"Grid divisions along the longer side"
		spinner spHeight "Height:" type:#float range:[0,5000,40] fieldwidth:56
		spinner spScale "Feature size:" type:#float range:[1,20000,150] fieldwidth:56
		spinner spOct "Detail levels:" type:#integer range:[1,8,4] fieldwidth:56
		spinner spRough "Roughness %:" type:#float range:[10,90,50] fieldwidth:56
		spinner spDir "Wind / dune dir (deg):" type:#float range:[-180,180,30] fieldwidth:56
		group "City area"
		(
			spinner spFlatR "Flat radius:" type:#float range:[0,50000,120] fieldwidth:56 tooltip:"Flat ground in the middle for the city"
			spinner spFall "Rise distance:" type:#float range:[1,50000,120] fieldwidth:56
			spinner spEdge "Raised rim height:" type:#float range:[0,5000,0] fieldwidth:56
		)
		group "Surfaces"
		(
			checkbox chkWater "Water level"
			spinner spWaterH "Water height:" type:#float range:[-1000,5000,2] fieldwidth:56
			spinner spRock "Rock from slope (deg):" type:#float range:[5,85,35] fieldwidth:56
			checkbox chkSnow "Snow on peaks"
			spinner spSnowH "Snow above % height:" type:#float range:[5,100,75] fieldwidth:56
		)
		spinner spSeed "Random seed:" type:#integer range:[1,99999,1] fieldwidth:56
		button btnMat "Assign terrain materials" width:150
		fn sync = (spDir.enabled = tType == 3; spWaterH.enabled = tWater; spSnowH.enabled = tSnow)
		on rMain open do sync()
		on ddType selected i do sync()
		on chkWater changed st do sync()
		on chkSnow changed st do sync()
		on btnMat pressed do (for nd in (refs.dependentNodes this) do nd.material = ITQ_EnvMaterial #terrain)
	)
	on buildMesh do
	(
		local nx, ny, i, j, x, y, a, b, c, d, nv, slp, hc, mid, top = 0.0, hs = #(), cell, tr
		gM = units.decodeValue "1m"
		ITQ_eReset()
		try
		(
			cell = (amax #(tW, tD)) / (amax #(4, tSegs))
			nx = amax #(2, (tW / cell + 0.5) as integer); ny = amax #(2, (tD / cell + 0.5) as integer)
			for j = 0 to ny do for i = 0 to nx do
			(
				x = -tW / 2.0 + tW * i / nx; y = -tD / 2.0 + tD * j / ny
				append hs (heightAt x y)
				append ITQ_eV [x, y, hs[hs.count]]
				append ITQ_eUV [x, y, 0]
				if hs[hs.count] > top then top = hs[hs.count]
			)
			for j = 0 to ny - 1 do for i = 0 to nx - 1 do
			(
				a = j * (nx + 1) + i + 1; b = a + 1; c = a + nx + 2; d = a + nx + 1
				for tr in #(#(a, b, c), #(a, c, d)) do
				(
					nv = normalize (cross (ITQ_eV[tr[2]] - ITQ_eV[tr[1]]) (ITQ_eV[tr[3]] - ITQ_eV[tr[1]]))
					slp = acos (amin #(1.0, (abs nv.z)))
					hc = (ITQ_eV[tr[1]].z + ITQ_eV[tr[2]].z + ITQ_eV[tr[3]].z) / 3.0
					-- surface by height and slope: sand by the water and in the desert, rock on steep slopes, snow on peaks
					mid = 1
					if tType == 3 then mid = 5
					else if tWater and hc < tWaterH + 0.6 then mid = 5
					else if slp > tRock then mid = 2
					if tType != 3 and tSnow and tHeight > 1 and hc > tHeight * tSnowH / 100.0 and slp < tRock + 15 then mid = 3
					append ITQ_eF [tr[1], tr[2], tr[3]]; append ITQ_eI mid; append ITQ_eSG 1
				)
			)
			-- water surface over the whole area at the water level
			if tWater then
			(
				ITQ_eCurSG = 0
				ITQ_eQuadP [-tW / 2.0, -tD / 2.0, tWaterH] [tW / 2.0, -tD / 2.0, tWaterH] [tW / 2.0, tD / 2.0, tWaterH] [-tW / 2.0, tD / 2.0, tWaterH] 4 [0, 0, 1]
			)
		) catch (ITQ_eReset(); format "ITQ Terrain: %\n" (getCurrentException()))
		ITQ_eApply mesh gM false
	)
	tool create
	(
		on mousePoint click do
		(
			case click of
			(
				1: (nodeTM.translation = gridPoint; #stop)
			)
		)
	)
)

/* ================= ITQ Water ================= */
plugin simpleObject ITQ_Water
	name:"ITQ Water"
	classID:#(0x71c3d84e, 0x0e5a29b7)
	category:"ITQAN Tools"
	version:1
(
	local gM
	parameters pMain rollout:rMain
	(
		wSpline type:#node
		wKind type:#integer ui:ddKind default:1
		wStep type:#float ui:spStep default:2.0
		wWidth type:#float ui:spWidth default:24.0
		wEdge type:#integer ui:ddEdge default:1
		wBank type:#float ui:spBank default:5.0
		wBankH type:#float ui:spBankH default:0.8
		wDepth type:#float ui:spDepth default:2.5
		wGrass type:#float ui:spGrass default:4.0
		wRev type:#integer default:0
	)
	-- banks around a closed ring (lake / sea): natural slope, stone quay wall or sand beach
	fn lakeAlong pts =
	(
		local nv = ITQ_eRingNormals pts, n = pts.count, ring0, ring1, ring2, bed, i, j, bw, w, c = [0, 0, 0]
		for i = 1 to n do c += pts[i]
		c /= n
		bw = if wEdge == 3 then wBank * 2.5 else wBank
		ring0 = for i = 1 to n collect (pts[i] + [0, 0, 0])
		-- water surface
		ITQ_eFill ring0 1 [0, 0, 1]
		if wEdge == 2 then
		(
			-- quay: vertical stone wall from the bed to the top, then a coping
			ring1 = for i = 1 to n collect (pts[i] + [0, 0, wBankH])
			bed = for i = 1 to n collect (pts[i] + [0, 0, -wDepth])
			for i = 1 to n do
			(
				j = if i == n then 1 else i + 1
				ITQ_eQuadP bed[i] bed[j] ring1[j] ring1[i] 2 (-(nv[i] + nv[j]))
			)
			ring2 = for i = 1 to n collect (ring1[i] + nv[i] * 0.6)
			for i = 1 to n do (j = if i == n then 1 else i + 1; ITQ_eQuadP ring1[i] ring1[j] ring2[j] ring2[i] 2 [0, 0, 1])
			ITQ_eFill bed 3 [0, 0, 1]
		)
		else
		(
			-- sloping bank (stone) or a wide beach (sand) up to the ground
			ring1 = for i = 1 to n collect (pts[i] + nv[i] * bw + [0, 0, wBankH])
			for i = 1 to n do
			(
				j = if i == n then 1 else i + 1
				w = nv[i] + nv[j] + [0, 0, 1]
				ITQ_eQuadP ring0[i] ring0[j] ring1[j] ring1[i] 2 w
			)
			-- the bed under the water: slopes down from the edge to the depth
			bed = for i = 1 to n collect (pts[i] - nv[i] * (amax #(1.0, wDepth * 3.0)) + [0, 0, -wDepth])
			for i = 1 to n do
			(
				j = if i == n then 1 else i + 1
				ITQ_eQuadP ring0[i] ring0[j] bed[j] bed[i] 3 ([0, 0, 1] - (nv[i] + nv[j]))
			)
			ITQ_eFill bed 3 [0, 0, 1]
			ring2 = ring1
		)
		-- grass margin
		if wGrass > 0.05 then
		(
			ring0 = for i = 1 to n collect (ring2[i] + nv[i] * wGrass)
			for i = 1 to n do (j = if i == n then 1 else i + 1; ITQ_eQuadP ring2[i] ring2[j] ring0[j] ring0[i] 4 [0, 0, 1])
		)
	)
	-- a river along a path
	fn riverAlong pts cl =
	(
		local fr = ITQ_eFrames pts cl, h = wWidth / 2.0, bw = if wEdge == 3 then wBank * 2.5 else wBank, sg, o, ob
		ITQ_eStrip pts fr cl (-h) h 0 0 1 0 0 0
		-- bed: from both edges down to the depth in the middle
		ITQ_eStrip pts fr cl (-h) 0 0 (-wDepth) 3 0 0 0
		ITQ_eStrip pts fr cl 0 h (-wDepth) 0 3 0 0 0
		for sg in #(1, -1) do
		(
			o = sg * h
			if wEdge == 2 then
			(
				ITQ_eStrip pts fr cl o o (-wDepth) wBankH 2 (-sg) 0 0
				ITQ_eStrip pts fr cl o (o + sg * 0.6) wBankH wBankH 2 0 0 0
				ob = o + sg * 0.6
			)
			else
			(
				ITQ_eStrip pts fr cl o (o + sg * bw) 0 wBankH 2 0 0 0
				ob = o + sg * bw
			)
			if wGrass > 0.05 then ITQ_eStrip pts fr cl ob (ob + sg * wGrass) wBankH wBankH 4 0 0 0
		)
	)
	rollout rMain "ITQ Water"
	(
		fn shapeFilt o = superClassOf o == Shape
		label lTop "All sizes in meters" align:#center
		pickbutton pbSpl "Pick water spline" width:150 filter:shapeFilt tooltip:"Lake / sea: closed splines = the shoreline. River: the centre line (open or closed)."
		label lSpl "" align:#left
		button btnUpd "Update from spline" width:150
		dropdownlist ddKind "Water:" items:#("Lake / sea (closed spline)", "River (along spline)")
		spinner spStep "Curve division (m):" type:#float range:[0.3,50,2] fieldwidth:46
		spinner spWidth "River width:" type:#float range:[1,2000,24] fieldwidth:46
		dropdownlist ddEdge "Edge:" items:#("Natural slope", "Stone quay wall", "Sand beach")
		spinner spBank "Bank width:" type:#float range:[0.2,200,5] fieldwidth:46
		spinner spBankH "Bank height:" type:#float range:[0,50,0.8] fieldwidth:46
		spinner spDepth "Depth:" type:#float range:[0.1,100,2.5] fieldwidth:46
		spinner spGrass "Grass margin:" type:#float range:[0,200,4] fieldwidth:46
		button btnMat "Assign water materials" width:150
		fn sync =
		(
			lSpl.text = if wSpline != undefined and (isValidNode wSpline) then ("Spline: " + wSpline.name) else "No spline picked"
			spWidth.enabled = wKind == 2; spBank.enabled = wEdge != 2
		)
		on rMain open do sync()
		on ddKind selected i do sync()
		on ddEdge selected i do sync()
		on pbSpl picked obj do
		(
			local nds = refs.dependentNodes this
			wSpline = obj
			for nd in nds do nd.transform = obj.transform
			ITQ_EnvWatch obj
			wRev += 1
			sync()
		)
		on btnUpd pressed do (wRev += 1)
		on btnMat pressed do (for nd in (refs.dependentNodes this) do nd.material = ITQ_EnvMaterial #water)
	)
	on buildMesh do
	(
		local paths, pp
		gM = units.decodeValue "1m"
		ITQ_eReset()
		try
		(
			paths = ITQ_eSplinePaths wSpline wStep gM
			for pp in paths do
			(
				if wKind == 1 and pp[2] and pp[1].count >= 3 then lakeAlong pp[1]
				else riverAlong pp[1] pp[2]
			)
		) catch (ITQ_eReset(); format "ITQ Water: %\n" (getCurrentException()))
		ITQ_eApply mesh gM true
	)
	tool create
	(
		on mousePoint click do
		(
			case click of
			(
				1: (nodeTM.translation = gridPoint; #stop)
			)
		)
	)
)

/* ================= ITQ Horizon ================= */
plugin simpleObject ITQ_Horizon
	name:"ITQ Horizon"
	classID:#(0x3a8d5f27, 0x6c19e04b)
	category:"ITQAN Tools"
	version:1
(
	local gM
	parameters pMain rollout:rMain
	(
		hArc type:#float ui:spArc default:360.0
		hArcStart type:#float ui:spArcStart default:0.0
		hCity type:#boolean ui:chkCity default:true
		hCityR type:#float ui:spCityR default:500.0
		hCityBand type:#float ui:spCityBand default:300.0
		hCount type:#integer ui:spCount default:160
		hHMin type:#float ui:spHMin default:10.0
		hHMax type:#float ui:spHMax default:90.0
		hWMin type:#float ui:spWMin default:12.0
		hWMax type:#float ui:spWMax default:35.0
		hTrees type:#boolean ui:chkTrees default:true
		hTreeN type:#integer ui:spTreeN default:300
		hTreeBand type:#float ui:spTreeBand default:80.0
		hMount type:#boolean ui:chkMount default:true
		hMountR type:#float ui:spMountR default:1800.0
		hMountH type:#float ui:spMountH default:180.0
		hMountRough type:#float ui:spMountRough default:55.0
		hLayers type:#integer ui:spLayers default:2
		hGround type:#boolean ui:chkGround default:true
		hSeed type:#integer ui:spSeed default:5
	)
	fn inArc ang = hArc >= 359.9 or (mod (ang - hArcStart + 720.0) 360.0) <= hArc
	-- one mountain range: a ridge with a front face (towards the city) and a back face
	fn mountRange rr hh layer =
	(
		local n = amax #(24, (hArc / 2.0) as integer), k, a, a0, ht, fq, v, crest = #(), front = #(), back = #(), i, cs, sn, full = hArc >= 359.9
		for k = 0 to (if full then n - 1 else n) do
		(
			a = hArcStart + hArc * k / n
			cs = cos a; sn = sin a
			v = 0.0; fq = 1.5
			for i = 1 to 4 do (v += (noise3 [cs * fq + hSeed * 3.1, sn * fq - layer * 5.7, i * 1.9]) / i; fq *= 2.1)
			ht = hh * (0.35 + 0.65 * (amax #(0.0, amin #(1.0, 0.5 + v * hMountRough / 100.0))))
			append front [cs * rr, sn * rr, -2.0]
			append crest [cs * (rr + ht * 1.2), sn * (rr + ht * 1.2), ht]
			append back [cs * (rr + ht * 3.0), sn * (rr + ht * 3.0), -2.0]
		)
		ITQ_eCurSG = 1
		for k = 1 to (if full then front.count else front.count - 1) do
		(
			i = if k == front.count then 1 else k + 1
			ITQ_eQuadP front[k] front[i] crest[i] crest[k] 3 ([0, 0, 1] - [front[k].x, front[k].y, 0])
			ITQ_eQuadP crest[k] crest[i] back[i] back[k] 3 ([0, 0, 1] + [front[k].x, front[k].y, 0])
		)
		ITQ_eCurSG = 0
	)
	rollout rMain "ITQ Horizon"
	(
		label lTop "All sizes in meters" align:#center
		label lTop2 "Place it at the centre of your city" align:#center
		spinner spArc "Covered angle:" type:#float range:[10,360,360] fieldwidth:52 tooltip:"360 = all around; less = only behind the camera view"
		spinner spArcStart "Starting at (deg):" type:#float range:[-360,360,0] fieldwidth:52
		group "Distant city"
		(
			checkbox chkCity "Skyline of buildings"
			spinner spCityR "From radius:" type:#float range:[10,50000,500] fieldwidth:52
			spinner spCityBand "Band depth:" type:#float range:[10,50000,300] fieldwidth:52
			spinner spCount "Buildings:" type:#integer range:[1,5000,160] fieldwidth:52
			spinner spHMin "Height min:" type:#float range:[2,1000,10] fieldwidth:52
			spinner spHMax "Height max:" type:#float range:[2,1000,90] fieldwidth:52
			spinner spWMin "Width min:" type:#float range:[2,500,12] fieldwidth:52
			spinner spWMax "Width max:" type:#float range:[2,500,35] fieldwidth:52
		)
		group "Tree belt"
		(
			checkbox chkTrees "Trees at the city edge"
			spinner spTreeN "Trees:" type:#integer range:[1,20000,300] fieldwidth:52
			spinner spTreeBand "Belt depth:" type:#float range:[2,5000,80] fieldwidth:52
		)
		group "Mountains"
		(
			checkbox chkMount "Mountain ranges"
			spinner spMountR "Distance:" type:#float range:[50,200000,1800] fieldwidth:52
			spinner spMountH "Height:" type:#float range:[1,20000,180] fieldwidth:52
			spinner spMountRough "Roughness %:" type:#float range:[0,100,55] fieldwidth:52
			spinner spLayers "Ranges:" type:#integer range:[1,5,2] fieldwidth:52
		)
		checkbox chkGround "Ground to the mountains"
		spinner spSeed "Random seed:" type:#integer range:[1,99999,5] fieldwidth:52
		button btnMat "Assign horizon materials" width:150
		fn sync =
		(
			spCityR.enabled = hCity; spCityBand.enabled = hCity; spCount.enabled = hCity; spHMin.enabled = hCity; spHMax.enabled = hCity; spWMin.enabled = hCity; spWMax.enabled = hCity
			spTreeN.enabled = hTrees; spTreeBand.enabled = hTrees
			spMountR.enabled = hMount; spMountH.enabled = hMount; spMountRough.enabled = hMount; spLayers.enabled = hMount
			spArcStart.enabled = hArc < 359.9
		)
		on rMain open do sync()
		on chkCity changed st do sync()
		on chkTrees changed st do sync()
		on chkMount changed st do sync()
		on spArc changed v do sync()
		on btnMat pressed do (for nd in (refs.dependentNodes this) do nd.material = ITQ_EnvMaterial #horizon)
	)
	on buildMesh do
	(
		local k, a, r, c, u, w, dd, h, tries, placed = #(), ok2, q, gr, i, n, a0, a1, p0, p1
		gM = units.decodeValue "1m"
		ITQ_eReset()
		seed hSeed
		try
		(
			-- skyline: low-detail blocks, more low ones than towers, not overlapping
			if hCity then for k = 1 to hCount do
			(
				tries = 0; ok2 = false
				while not ok2 and tries < 12 do
				(
					tries += 1
					a = hArcStart + (random 0.0 (amin #(360.0, hArc)))
					r = hCityR + (random 0.0 hCityBand)
					w = random hWMin (amax #(hWMin, hWMax)); dd = random hWMin (amax #(hWMin, hWMax))
					c = [r * (cos a), r * (sin a), 0]
					ok2 = true
					for q in placed while ok2 do if (distance [q[1].x, q[1].y, 0] c) < (q[2] + (amax #(w, dd)) * 0.6) then ok2 = false
				)
				if ok2 then
				(
					append placed #(c, (amax #(w, dd)) * 0.6)
					h = hHMin + ((amax #(hHMin, hHMax)) - hHMin) * (pow (random 0.0 1.0) 2.2)
					u = [-(sin a), cos a, 0]
					ITQ_eBox c u w dd 0.0 h (if (random 0.0 1.0) < 0.55 then 1 else 2)
					-- some towers step back at the top
					if h > 45 and (random 0.0 1.0) < 0.45 then ITQ_eBox c u (w * 0.65) (dd * 0.65) h (h + h * (random 0.1 0.3)) 2
				)
			)
			-- tree belt just inside the city edge
			if hTrees then for k = 1 to hTreeN do
			(
				a = hArcStart + (random 0.0 (amin #(360.0, hArc)))
				r = (amax #(5.0, (if hCity then hCityR else hMountR * 0.5) - hTreeBand)) + (random 0.0 hTreeBand)
				h = random 6.0 15.0
				ITQ_eCurSG = 1
				ITQ_eCrown [r * (cos a), r * (sin a), 0] (h * 0.3) 0.0 h 5 (if (random 0.0 1.0) < 0.3 then 2 else 1) 4
				ITQ_eCurSG = 0
			)
			-- mountain ranges, each further and higher than the one before
			if hMount then for k = 1 to (amax #(1, hLayers)) do mountRange (hMountR * (1.0 + 0.35 * (k - 1))) (hMountH * (1.0 + 0.4 * (k - 1))) k
			-- ground disc up to the mountains (just below zero, under your own ground)
			if hGround then
			(
				gr = (if hMount then hMountR else (if hCity then hCityR + hCityBand else 1000.0)) * 1.05
				n = 72
				for i = 0 to n - 1 do
				(
					a0 = i * 360.0 / n; a1 = (i + 1) * 360.0 / n
					p0 = [gr * (cos a0), gr * (sin a0), -0.05]; p1 = [gr * (cos a1), gr * (sin a1), -0.05]
					ITQ_eTri [0, 0, -0.05] p0 p1 5 [0, 0, 1]
				)
			)
		) catch (ITQ_eReset(); format "ITQ Horizon: %\n" (getCurrentException()))
		ITQ_eApply mesh gM true
	)
	tool create
	(
		on mousePoint click do
		(
			case click of
			(
				1: (nodeTM.translation = gridPoint; #stop)
			)
		)
	)
)

/* ================= creation, spline tracking, macros ================= */
-- rebuilds roads / water when their spline is edited
fn ITQ_EnvWatch spl =
(
	when geometry spl changes id:#ITQEnvSpline handleAt:#redrawViews sp do
	(
		for o in objects do
		(
			if classOf o == ITQ_Road and o.rSpline == sp then o.rRev += 1
			if classOf o == ITQ_Water and o.wSpline == sp then o.wRev += 1
		)
	)
)
-- the selected shape, if any
fn ITQ_EnvSelShape =
(
	local s = undefined
	for o in selection where superClassOf o == Shape and s == undefined do s = o
	s
)
fn ITQ_NewRoad =
(
	local s = ITQ_EnvSelShape(), o = ITQ_Road()
	o.name = uniqueName "ITQ_Road_"
	o.material = ITQ_EnvMaterial #road
	if s != undefined then (o.transform = s.transform; o.rSpline = s; ITQ_EnvWatch s)
	else messageBox "Road created. Now press \"Pick road spline\" in the Modify panel (or select a spline first next time)." title:"ITQ Road"
	select o
	max modify mode
	o
)
fn ITQ_NewWater =
(
	local s = ITQ_EnvSelShape(), o = ITQ_Water()
	o.name = uniqueName "ITQ_Water_"
	o.material = ITQ_EnvMaterial #water
	if s != undefined then
	(
		o.transform = s.transform; o.wSpline = s; ITQ_EnvWatch s
		-- an open spline can only be a river
		if not (try (isClosed s 1) catch (true)) then o.wKind = 2
	)
	else messageBox "Water created. Now press \"Pick water spline\" in the Modify panel (or select a spline first next time)." title:"ITQ Water"
	select o
	max modify mode
	o
)
fn ITQ_NewTerrain =
(
	local o = ITQ_Terrain()
	o.name = uniqueName "ITQ_Terrain_"
	o.material = ITQ_EnvMaterial #terrain
	select o
	max modify mode
	o
)
fn ITQ_NewHorizon =
(
	local o = ITQ_Horizon()
	o.name = uniqueName "ITQ_Horizon_"
	o.material = ITQ_EnvMaterial #horizon
	select o
	max modify mode
	o
)

macroScript ITQ_Road_MS category:"ITQAN Tools" buttonText:"Road" tooltip:"ITQ Road - street from the selected spline"
( ITQ_NewRoad() )
macroScript ITQ_Terrain_MS category:"ITQAN Tools" buttonText:"Terrain" tooltip:"ITQ Terrain - hills, mountains, dunes"
( ITQ_NewTerrain() )
macroScript ITQ_Water_MS category:"ITQAN Tools" buttonText:"Water" tooltip:"ITQ Water - lake, sea or river from a spline"
( ITQ_NewWater() )
macroScript ITQ_Horizon_MS category:"ITQAN Tools" buttonText:"Horizon" tooltip:"ITQ Horizon - distant city, trees and mountains"
( ITQ_NewHorizon() )
