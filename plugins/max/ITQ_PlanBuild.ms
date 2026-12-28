-- ITQAN Tools | ITQ Plan Build: a whole building from CAD plans (a DXF drawn on the ITQ layers)
-- Every closed polyline carries its own height: ELEVATION = base level, THICKNESS = height (meters).
--   ITQ-WALL / ITQ-PARAPET : wall solids of every floor (rings inside rings = holes)
--   ITQ-SLAB               : slabs, landings, terraces (voids = rings inside, same elevation)
--   ITQ-OPEN               : opening rectangle across a wall (elevation = sill, thickness = height)
--                            + a text inside it: TAG KIND [A=arch radius] [T=trim width] [E=+|-|0 exterior side]
--                            KIND: win, door, door2, slide, pass
--   ITQ-STAIR              : one flight (4 corners, the first edge is the first step), elevation = start, thickness = rise
--   ITQ-OUTLINE            : the exterior face of every storey (closed, openings closed), elevation = base, thickness = height
--   ITQ-INFO               : notes; a text "STYLE classic" gives the classic facade (or choose the style in the panel)
-- Only layers whose name holds ITQ and the word are read; every other layer of the drawing is ignored.
-- Openings are GAPS in the wall solids: the tool builds the wall below the sill and above the head (arch) inside the gap,
-- up to the wall beside it. A wall drawn straight through an opening is cut by a checked boolean (it never breaks a wall).
-- Builds: walls, parapets with copings, slabs (3 mm proud), wall infill, frames, glass, doors, sills, architraves, stairs.
-- Classic style: stone plinth, string courses at the floor lines, cornices where a storey ends (or under a wider roof
-- slab), quoins on the convex corners, classic copings, architraves with keystones, hoods over flat heads, sills on consoles.
-- Supported: 3ds Max 2016 - 2027. Sizes in meters (any scene units).
-- Maintainers: MAXSCRIPT_RULES.md (no reserved words as names, functions before use, locals at the top).

global ITQPB_K = 1.0
global ITQPB_Polys = #()      -- #(layer, elev, thick, pts (array of point2), bulges)
global ITQPB_Texts = #()      -- #(layer, pos (point2), string, z)
global ITQPB_Circles = #()    -- #(layer, centre (point3), radius, thick)
global ITQPB_Poly3 = #()      -- 3D polylines: #(layer, #(point3...)) (rails with a level at every vertex)
global ITQPB_Faces = #()      -- 3DFACE: #(layer, #(p1, p2, p3, p4)) (stair solids with sloped soffits...)
global ITQPB_Log = #()
global ITQPB_Seats = undefined   -- horizontal surfaces a post can be fixed on: #(ring, top)
global ITQPB_PlinthRings = #()  -- the plinth line(s) round the building (ITQ-OUTLINE-PLINTH)
global ITQPB_PostAt = #()     -- posts already standing (point3): one post per place
global ITQPB_RailEnds = #()   -- the ends of every rail in the drawing (point3): where one rail meets another
global ITQPB_SlopeEnds = #()  -- the ends of the stair (sloped) rails
global ITQPB_LevelEnds = #()  -- the ends of the level rails
global ITQPB_PostDir = #()    -- the direction of the rail at each post (its base plate is square to the rail)
global ITQPB_PDir = [1, 0]     -- the direction of the rail at the post being placed
global ITQPB_Treads = #()      -- treads of the flights built (rings + tops)
global ITQPB_GZ = 0.0     -- the ground level (lowest ITQ-OUTLINE elevation)
global ITQPB_EntCuts = #()   -- entrances: the plinth stops at the steps that rise to a door / an open passage
global ITQPB_PlinthTop = 0.6  -- the top of the plinth (one level all round the building)
global ITQPB_PilCuts = #()   -- facade projections (pilasters standing out of the face): the stone courses stop at them
global ITQPB_SlabG = #()     -- the slab groups (a facade molding never runs into a slab)
global ITQPB_WallG = #()     -- the wall groups (for the rails: where a wall stands beside them)
global ITQPB_Projs = #()     -- plan rectangles of piers / pilasters: #(x0, y0, x1, y1, z0, z1)
global ITQPB_V = #()
global ITQPB_F = #()
global ITQPB_M = #()
global ITQPB_E = #()      -- edge visibility per face: the diagonal of a quad is hidden (quads in Editable Poly)

/* ================= DXF reading ================= */
fn itqpbNum s = (local v = s as float; if v == undefined then 0.0 else v)
fn itqpbReadDxf path =
(
	local f, code, val, inEnt = false, kind = "", cur = undefined, txt = undefined, cir = undefined, ok_ = true, x = 0.0, lastB = 0.0
	ITQPB_Polys = #(); ITQPB_Texts = #(); ITQPB_Circles = #(); ITQPB_Poly3 = #(); ITQPB_Faces = #()
	local p3 = undefined, vtx = undefined, f3 = undefined
	f = openFile path mode:"r"
	if f == undefined then return false
	while not eof f do
	(
		code = trimLeft (trimRight (readLine f))
		if eof f then exit
		val = trimRight (readLine f)
		val = trimLeft val
		if code == "0" then
		(
			if f3 != undefined then (append ITQPB_Faces f3; f3 = undefined)
			if inEnt and val == "3DFACE" then f3 = #("", #([0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]))
			-- 3D polyline: POLYLINE, VERTEX..., SEQEND
			if vtx != undefined and p3 != undefined then (append p3[2] vtx; vtx = undefined)
			if val == "SEQEND" and p3 != undefined then (if p3[2].count >= 2 then append ITQPB_Poly3 p3; p3 = undefined)
			else if inEnt and val == "VERTEX" and p3 != undefined then vtx = [0.0, 0.0, 0.0]
			else if inEnt and val == "POLYLINE" then p3 = #("", #())
			if cur != undefined and cur[4].count >= 2 then append ITQPB_Polys cur
			if txt != undefined and txt[3] != "" then append ITQPB_Texts txt
			if cir != undefined and cir[3] > 0.0 then append ITQPB_Circles cir
			cir = undefined
			cur = undefined; txt = undefined
			if val == "SECTION" then kind = ""
			else if val == "ENDSEC" then inEnt = false
			else if inEnt and val == "LWPOLYLINE" then cur = #("", 0.0, 0.0, #(), #(), false)
			else if inEnt and (val == "TEXT" or val == "MTEXT") then txt = #("", [0, 0], "", 0.0)
			else if inEnt and val == "CIRCLE" then cir = #("", [0, 0, 0], 0.0, 0.0)
		)
		else if code == "2" and val == "ENTITIES" then inEnt = true
		else if f3 != undefined then
		(
			local ci = (code as integer)
			if code == "8" then f3[1] = toUpper val
			else if ci != undefined and ci >= 10 and ci <= 33 then
			(
				local vi = (mod ci 10) as integer + 1, ax = ci / 10
				if vi <= 4 then (if ax == 1 then f3[2][vi].x = itqpbNum val else if ax == 2 then f3[2][vi].y = itqpbNum val else if ax == 3 then f3[2][vi].z = itqpbNum val)
			)
		)
		else if vtx != undefined then
		(
			case code of
			(
				"10": vtx.x = itqpbNum val
				"20": vtx.y = itqpbNum val
				"30": vtx.z = itqpbNum val
			)
		)
		else if p3 != undefined then (if code == "8" then p3[1] = toUpper val)
		else if cur != undefined then
		(
			case code of
			(
				"8": cur[1] = toUpper val
				"38": cur[2] = itqpbNum val
				"39": cur[3] = itqpbNum val
				"70": cur[6] = (bit.and ((val as integer)) 1) == 1
				"10": (x = itqpbNum val)
				"20": (append cur[4] [x, itqpbNum val]; append cur[5] 0.0)
				"42": (if cur[5].count > 0 then cur[5][cur[5].count] = itqpbNum val)
			)
		)
		else if cir != undefined then
		(
			case code of
			(
				"8": cir[1] = toUpper val
				"10": cir[2].x = itqpbNum val
				"20": cir[2].y = itqpbNum val
				"30": cir[2].z = itqpbNum val
				"40": cir[3] = itqpbNum val
				"39": cir[4] = itqpbNum val
			)
		)
		else if txt != undefined then
		(
			case code of
			(
				"8": txt[1] = toUpper val
				"10": txt[2].x = itqpbNum val
				"20": txt[2].y = itqpbNum val
				"30": txt[4] = itqpbNum val
				"1": txt[3] = txt[3] + val
				"3": txt[3] = txt[3] + val
			)
		)
	)
	close f
	true
)
-- ring points with the arcs of bulged segments (DXF bulge = tan(angle / 4))
fn itqpbRing p =
(
	local pts = p[4], bl = p[5], out = #(), i, j, a, b, bu, ang, d, r, m, nrm, ctr, s, n, k, a0, a1, t
	for i = 1 to pts.count do
	(
		a = pts[i]; j = if i == pts.count then 1 else i + 1; b = pts[j]; bu = bl[i]
		append out a
		if abs bu > 0.0001 and (i < pts.count or p[6]) then
		(
			ang = 4.0 * (atan bu)
			d = distance a b
			r = d / (2.0 * (sin (abs ang / 2.0)))
			m = (a + b) / 2.0
			nrm = normalize [-(b.y - a.y), b.x - a.x]
			s = r * (cos (abs ang / 2.0))
			ctr = if bu > 0 then m + nrm * s else m - nrm * s
			a0 = atan2 (a.y - ctr.y) (a.x - ctr.x)
			n = amax #(2, (ceil (abs ang / 12.0)) as integer)
			for k = 1 to n - 1 do
			(
				t = a0 + ang * k / n
				append out [ctr.x + r * (cos t), ctr.y + r * (sin t)]
			)
		)
	)
	out
)
fn itqpbArea r = (local s = 0.0, i, j; for i = 1 to r.count do (j = if i == r.count then 1 else i + 1; s += r[i].x * r[j].y - r[j].x * r[i].y); s / 2.0)
fn itqpbIn r pt =
(
	local c = false, i, j, a, b
	for i = 1 to r.count do
	(
		j = if i == 1 then r.count else i - 1
		a = r[i]; b = r[j]
		if ((a.y > pt.y) != (b.y > pt.y)) and (pt.x < (b.x - a.x) * (pt.y - a.y) / (b.y - a.y) + a.x) then c = not c
	)
	c
)

/* ================= mesh helpers ================= */
fn itqpbReset = (ITQPB_V = #(); ITQPB_F = #(); ITQPB_M = #(); ITQPB_E = #())
fn itqpbQuad a b c d mid want =
(
	local n = cross (b - a) (c - a), base = ITQPB_V.count, t
	if (dot n want) < 0 then (t = b; b = d; d = t)
	append ITQPB_V (a * ITQPB_K); append ITQPB_V (b * ITQPB_K); append ITQPB_V (c * ITQPB_K); append ITQPB_V (d * ITQPB_K)
	append ITQPB_F [base + 1, base + 2, base + 3]; append ITQPB_M mid; append ITQPB_E #(true, true, false)
	append ITQPB_F [base + 1, base + 3, base + 4]; append ITQPB_M mid; append ITQPB_E #(false, true, true)
)
-- block from 4 floor corners between z0 and z1
fn itqpbPrism4 p1 p2 p3 p4 z0 z1 mid =
(
	local c = (p1 + p2 + p3 + p4) / 4.0, pts = #(p1, p2, p3, p4), i, j, a, b, up = [0, 0, z1], dn = [0, 0, z0]
	if z1 - z0 < 0.0005 then return false
	for i = 1 to 4 do
	(
		j = if i == 4 then 1 else i + 1
		a = pts[i]; b = pts[j]
		itqpbQuad (a + dn) (b + dn) (b + up) (a + up) mid ((a + b) / 2.0 - c)
	)
	itqpbQuad (p1 + up) (p2 + up) (p3 + up) (p4 + up) mid [0, 0, 1]
	itqpbQuad (p1 + dn) (p2 + dn) (p3 + dn) (p4 + dn) mid [0, 0, -1]
	true
)
global ITQPB_Levels = #()    -- the levels of the storeys (the dress is split per storey: hiding a storey hides its dress)
fn itqpbFlush nm mat lay =
(
	local m, o = undefined, i, j, k, f, zc, band, bands = #(), keys = #(), o1
	if ITQPB_F.count > 0 then
	(
		-- one object per storey: every face goes to the storey that holds its middle
		for i = 1 to ITQPB_F.count do
		(
			f = ITQPB_F[i]
			zc = (ITQPB_V[f.x as integer].z + ITQPB_V[f.y as integer].z + ITQPB_V[f.z as integer].z) / 3.0 / ITQPB_K
			band = 0
			for k in ITQPB_Levels where zc >= k - 0.02 do band += 1
			j = findItem keys band
			if j == 0 then (append keys band; append bands #(); j = keys.count)
			append bands[j] i
		)
		for j = 1 to keys.count do
		(
			local vi = #(), vmap = #(), vs = #(), fs = #(), q, nv
			for i in bands[j] do
			(
				f = ITQPB_F[i]
				local nf = [0, 0, 0]
				for q = 1 to 3 do
				(
					local ov = f[q] as integer
					nv = if ov <= vmap.count and vmap[ov] != undefined then vmap[ov] else undefined
					if nv == undefined then (append vs ITQPB_V[ov]; nv = vs.count; vmap[ov] = nv)
					nf[q] = nv
				)
				append fs nf
			)
			m = TriMesh(); setMesh m vertices:vs faces:fs
			for k = 1 to bands[j].count do
			(
				i = bands[j][k]
				setFaceMatID m k ITQPB_M[i]; setFaceSmoothGroup m k 0
				if i <= ITQPB_E.count then (setEdgeVis m k 1 ITQPB_E[i][1]; setEdgeVis m k 2 ITQPB_E[i][2]; setEdgeVis m k 3 ITQPB_E[i][3])
			)
			o1 = Editable_Mesh(); o1.mesh = m; update o1
			o1.name = uniqueName (if keys.count > 1 then nm + "_L" + (keys[j] as string) + "_" else nm); o1.material = mat
			if lay != undefined then lay.addNode o1
			if o == undefined then o = o1
		)
	)
	itqpbReset()
	o
)
-- reverse a ring (for holes)
fn itqpbRev r = (local o = #(), i; for i = r.count to 1 by -1 do append o r[i]; o)
-- even-odd point in ring (meters, plan)
fn itqpbInRing pt r =
(
	local c = false, i, j = r.count
	for i = 1 to r.count do
	(
		if ((r[i].y > pt.y) != (r[j].y > pt.y)) and (pt.x < (r[j].x - r[i].x) * (pt.y - r[i].y) / (r[j].y - r[i].y) + r[i].x) then c = not c
		j = i
	)
	c
)
-- a point just inside a ring (2 mm off the middle of its first edge): containment tests that never sit on an edge
-- shared with a neighbour ring
fn itqpbProbe r =
(
	local a = r[1], b = r[2], d, l
	d = b - a; l = sqrt (d.x * d.x + d.y * d.y)
	if l < 1e-9 then return a
	d = [-d.y / l, d.x / l]
	if (itqpbArea r) < 0 then d = -d
	(a + b) / 2.0 + d * 0.002
)
-- clean a ring: no vertices closer than 3 mm, no collinear vertices (a spline with them is not capped)
fn itqpbClean r =
(
	local q = #(), p, i, ch = true, a, b, c
	for p in r do if q.count == 0 or (distance p q[q.count]) > 0.003 then append q p
	while q.count > 3 and (distance q[1] q[q.count]) <= 0.003 do deleteItem q q.count
	while ch and q.count > 3 do
	(
		ch = false
		for i = 1 to q.count while not ch do
		(
			a = q[if i == 1 then q.count else i - 1]; b = q[i]; c = q[if i == q.count then 1 else i + 1]
			if abs ((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)) < 1e-6 then (deleteItem q i; ch = true)
		)
	)
	q
)
-- rings (point2 lists, meters) -> extruded object between z0 and z0 + h; local z of tm = extrude direction
-- (addKnot takes WORLD coordinates: the ring is placed through tm before it is added)
fn itqpbExtrude rings tm h mid nm mat lay =
(
	local s = SplineShape(), r, i, k, o = undefined, ri, rj, dep, ok2 = #()
	s.transform = tm
	-- winding: outer rings counter-clockwise, holes clockwise (depth by even-odd containment): the faces of the
	-- extrusion then always face outwards, whatever direction the CAD polyline was drawn in
	local cl = #()
	for r in rings do (r = itqpbClean r; if r.count >= 3 and abs (itqpbArea r) > 0.002 then append cl r)
	rings = cl
	for ri = 1 to rings.count do
	(
		r = rings[ri]; dep = 0
		for rj = 1 to rings.count where rj != ri and (itqpbInRing (itqpbProbe r) rings[rj]) do dep += 1
		if ((mod dep 2) == 0) != ((itqpbArea r) > 0) then r = itqpbRev r
		append ok2 r
	)
	for r in ok2 do
	(
		k = addNewSpline s
		for i = 1 to r.count do addKnot s k #corner #line (([r[i].x, r[i].y, 0] * ITQPB_K) * tm)
		close s k
	)
	updateShape s
	if numSplines s == 0 then (delete s; return undefined)
	addModifier s (Extrude amount:(h * ITQPB_K) segs:1 capStart:true capEnd:true)
	o = convertToMesh s
	for i = 1 to o.numfaces do setFaceMatID o i mid
	o.name = uniqueName nm; o.material = mat
	if lay != undefined then lay.addNode o
	o
)

/* ================= materials ================= */
fn itqpbMat nm col rough metal transp =
(
	local m = undefined
	try
	(
		m = PhysicalMaterial name:nm
		m.base_color = col; m.roughness = rough; m.metalness = metal
		if transp > 0 then (m.transparency = transp; m.trans_color = col; m.roughness = 0.0; try (m.thin_walled = true; m.trans_ior = 1.52) catch ())
	)
	catch (m = StandardMaterial name:nm diffuse:col opacity:(if transp > 0 then 20 else 100))
	m
)
fn itqpbMaterial =
(
	local mm = MultiMaterial name:"ITQ Plan Build"
	-- the constructor argument does not size the list: set the count explicitly
	mm.numsubs = 12
	mm.names = #("Walls (limestone)", "Copings", "Slabs / ceilings", "Stone plinth / terraces", "Glass", "Frames / glazing bars (black metal)", "Doors (walnut)", "Classic trims (ivory stone)", "Stairs / columns (marble)", "Cut faces", "Wrought iron", "Frosted glass (privacy)")
	mm.materialList[1] = itqpbMat "ITQ Limestone walls" (color 226 216 196) 0.72 0.0 0.0
	mm.materialList[2] = itqpbMat "ITQ Coping stone" (color 236 229 214) 0.6 0.0 0.0
	mm.materialList[3] = itqpbMat "ITQ Ceiling plaster" (color 242 240 235) 0.85 0.0 0.0
	mm.materialList[4] = itqpbMat "ITQ Plinth stone" (color 168 156 138) 0.6 0.0 0.0
	mm.materialList[5] = itqpbMat "ITQ Glass" (color 128 146 156) 0.0 0.0 0.9
	mm.materialList[6] = itqpbMat "ITQ Black metal" (color 24 24 26) 0.35 0.75 0.0
	mm.materialList[7] = itqpbMat "ITQ Walnut doors" (color 74 46 28) 0.45 0.0 0.0
	mm.materialList[8] = itqpbMat "ITQ Ivory trims" (color 244 239 226) 0.55 0.0 0.0
	mm.materialList[9] = itqpbMat "ITQ White marble" (color 240 237 230) 0.12 0.0 0.0
	mm.materialList[10] = itqpbMat "ITQ Limestone walls" (color 226 216 196) 0.72 0.0 0.0
	mm.materialList[11] = itqpbMat "ITQ Wrought iron" (color 20 20 22) 0.4 0.8 0.0
	mm.materialList[12] = itqpbMat "ITQ Frosted glass" (color 214 222 226) 0.0 0.0 0.35
	try (mm.materialList[12].roughness = 0.55; mm.materialList[12].trans_roughness = 0.6; mm.materialList[12].trans_roughness_inv = false) catch ()
	mm
)

/* ================= openings ================= */
-- opening profile in its own plane: u across the width, v up from the sill; arch = semicircle on top
fn itqpbProfile w h ar offs offB =
(
	local r = #(), k, n = 16, t, rr
	append r [-offs, -offB]; append r [w + offs, -offB]
	if ar > 0.001 then
	(
		append r [w + offs, h]
		rr = ar + offs
		for k = 1 to n - 1 do (t = 180.0 * k / n; append r [w / 2.0 + rr * (cos t), h + rr * (sin t)])
		append r [-offs, h]
	)
	else (append r [w + offs, h + offs]; append r [-offs, h + offs])
	r
)
-- U band around an opening (jambs + head/arch), no bottom edge: outer offset T, inner = the opening itself
fn itqpbBandRing w h ar bw =
(
	local r = #(), k, n = 16, t
	append r [-bw, 0.0]; append r [0.0, 0.0]; append r [0.0, h]
	if ar > 0.001 then
	(
		if w / 2.0 - ar > 0.0005 then append r [w / 2.0 - ar, h]
		for k = n - 1 to 1 by -1 do (t = 180.0 * k / n; append r [w / 2.0 + ar * (cos t), h + ar * (sin t)])
		if w / 2.0 + ar < w - 0.0005 then append r [w / 2.0 + ar, h]
		append r [w, h]; append r [w, 0.0]; append r [w + bw, 0.0]; append r [w + bw, h]
		if w / 2.0 - ar > 0.0005 then append r [w / 2.0 + ar + bw, h]
		for k = 1 to n - 1 do (t = 180.0 * k / n; append r [w / 2.0 + (ar + bw) * (cos t), h + (ar + bw) * (sin t)])
		if w / 2.0 - ar > 0.0005 then append r [w / 2.0 - ar - bw, h]
		append r [-bw, h]
	)
	else
	(
		append r [w, h]; append r [w, 0.0]; append r [w + bw, 0.0]; append r [w + bw, h + bw]; append r [-bw, h + bw]
	)
	r
)
-- parse "TAG KIND A=.. T=.. E=.."
fn itqpbOpenInfo s =
(
	local w = filterString s " ", info = #("", "win", 0.0, 0.0, "0", "", false, false, 0.0, 0.0, 0.0, false, -999.0), t
	if w.count >= 1 then info[1] = w[1]
	if w.count >= 2 then info[2] = toLower w[2]
	for t in w do
	(
		if matchPattern t pattern:"A=*" then info[3] = itqpbNum (substring t 3 (-1))
		if matchPattern t pattern:"T=*" then info[4] = itqpbNum (substring t 3 (-1))
		if matchPattern t pattern:"E=*" then info[5] = substring t 3 (-1)
		if matchPattern t pattern:"R=*" then info[6] = toLower (substring t 3 (-1))
		if t == "F=1" then info[7] = true
		if t == "B=1" then info[8] = true
		if matchPattern t pattern:"DW=*" then info[9] = itqpbNum (substring t 4 (-1))
		if matchPattern t pattern:"DH=*" then info[10] = itqpbNum (substring t 4 (-1))
		if matchPattern t pattern:"ZT=*" then info[11] = itqpbNum (substring t 4 (-1))
		if t == "S=2" then info[12] = true
		-- D=deg: the direction of the wall through the opening (walls at any angle; a panel narrower than its wall)
		if matchPattern t pattern:"D=*" then info[13] = itqpbNum (substring t 3 (-1))
	)
	info
)

/* ================= stairs ================= */
fn itqpbFlight p z0 rise =
(
	-- a straight flight (first edge = bottom step edge): every step is a solid with its tread on top and the soffit
	-- of the flight under it (one slope parallel to the nosings, a waist of r + 12 cm), never a block to the floor
	local pts = p[4], a = pts[1], b = pts[2], c = pts[3], d = pts[4], n, i, f0, f1, r, q1, q2, q3, q4, zt, wv, za, zb
	-- risers as drawn: one tread every ~0.30 m of the run, the last riser at the far edge rises onto the landing
	-- (n risers, n - 1 treads); a run that gives a riser out of 13..19 cm falls back to ~16.5 cm risers
	local run = distance a d, nt = amax #(1, (floor (run / 0.30 + 0.5)) as integer)
	n = nt + 1
	if (rise / n) < 0.13 or (rise / n) > 0.19 then (n = amax #(2, (floor (rise / 0.165 + 0.5)) as integer); nt = n)
	r = rise / n; wv = r + 0.12
	for i = 0 to nt - 1 do
	(
		f0 = i as float / nt; f1 = (i + 1) as float / nt
		q1 = a + (d - a) * f0; q2 = b + (c - b) * f0; q3 = b + (c - b) * f1; q4 = a + (d - a) * f1
		zt = z0 + (i + 1) * r
		za = amax #(z0, z0 + r + f0 * rise - wv); zb = amax #(z0, z0 + r + f1 * rise - wv)
		local P1 = [q1.x, q1.y, 0], P2 = [q2.x, q2.y, 0], P3 = [q3.x, q3.y, 0], P4 = [q4.x, q4.y, 0], up = [0, 0, 1]
		local cc = (P1 + P2 + P3 + P4) / 4.0
		itqpbQuad (P1 + [0, 0, zt]) (P2 + [0, 0, zt]) (P3 + [0, 0, zt]) (P4 + [0, 0, zt]) 9 [0, 0, 1]
		append ITQPB_Treads #(#([q1.x, q1.y], [q2.x, q2.y], [q3.x, q3.y], [q4.x, q4.y]), zt)
		itqpbQuad (P1 + [0, 0, za]) (P2 + [0, 0, za]) (P3 + [0, 0, zb]) (P4 + [0, 0, zb]) 9 [0, 0, -1]
		-- (the flight is ONE solid: a riser only above the tread below it, no faces between the steps inside the
		-- flight - its soffit is one smooth slope from the floor to the landing, seen plain from under it)
		local zr0 = if i == 0 then za else z0 + i * r
		itqpbQuad (P1 + [0, 0, zr0]) (P2 + [0, 0, zr0]) (P2 + [0, 0, zt]) (P1 + [0, 0, zt]) 9 ((P1 + P2) / 2.0 - cc)
		-- (each side of the flight is one face with the step below: its edge under the tread of the step below meets
		-- that step's side edge to edge - no seam across the side)
		local zp = if i == 0 then zt else zr0, sd, Pa, Pb, nw
		for sd in #(#(P2, P3), #(P1, P4)) do
		(
			Pa = sd[1]; Pb = sd[2]; nw = (Pa + Pb) / 2.0 - cc
			itqpbTri (Pb + [0, 0, zb]) (Pb + [0, 0, zt]) (Pa + [0, 0, zt]) 9 nw
			if i > 0 then itqpbTri (Pb + [0, 0, zb]) (Pa + [0, 0, zt]) (Pa + [0, 0, zp]) 9 nw
			itqpbTri (Pb + [0, 0, zb]) (Pa + [0, 0, zp]) (Pa + [0, 0, za]) 9 nw
		)
		if i == nt - 1 then itqpbQuad (P3 + [0, 0, zb]) (P4 + [0, 0, zb]) (P4 + [0, 0, zt]) (P3 + [0, 0, zt]) 9 ((P3 + P4) / 2.0 - cc)
	)
)



-- rings with outer boundaries counter-clockwise and holes clockwise (even-odd depth)
fn itqpbOrient rings =
(
	local out = #(), cl = #(), ri, rj, dep, r
	for r in rings do (r = itqpbClean r; if r.count >= 3 and abs (itqpbArea r) > 0.002 then append cl r)
	for ri = 1 to cl.count do
	(
		r = cl[ri]; dep = 0
		for rj = 1 to cl.count where rj != ri and (itqpbInRing (itqpbProbe r) cl[rj]) do dep += 1
		if ((mod dep 2) == 0) != ((itqpbArea r) > 0) then r = itqpbRev r
		append out r
	)
	out
)

-- two rings overlap only partly (neither holds the other whole)
fn itqpbPartial a b =
(
	local ina = 0, inb = 0, p
	for p in a where itqpbInRing p b do ina += 1
	for p in b where itqpbInRing p a do inb += 1
	if ina == 0 and inb == 0 then return false
	if ina == a.count or inb == b.count then return false
	true
)

/* ================= classic style: facade ornaments ================= */
-- triangle into the mesh buffer (meters), flipped to face "want"
fn itqpbTri a b c mid want =
(
	local n = cross (b - a) (c - a), base = ITQPB_V.count, t
	if (dot n want) < 0 then (t = b; b = c; c = t)
	append ITQPB_V (a * ITQPB_K); append ITQPB_V (b * ITQPB_K); append ITQPB_V (c * ITQPB_K)
	append ITQPB_F [base + 1, base + 2, base + 3]; append ITQPB_M mid; append ITQPB_E #(true, true, true)
)
fn itqpbDot2 a b = a.x * b.x + a.y * b.y
fn itqpbU2 v = (local l = sqrt (v.x * v.x + v.y * v.y); if l < 1e-9 then [0.0, 0.0] else [v.x / l, v.y / l])
fn itqpbP3 p z = [p.x, p.y, z]
-- unit normal to the left of a -> b (inside of a counter-clockwise ring)
fn itqpbLeft2 a b = (local d = itqpbU2 (b - a); [-d.y, d.x])
-- miter offset at a ring corner between edge normals n1 and n2 (an offset d along the faces = d * the result)
fn itqpbMiter n1 n2 =
(
	local m = itqpbU2 (n1 + n2), c
	c = itqpbDot2 m n1
	if c < 0.35 then n2 else (m / c)
)
-- the openings that cross the band [zb, zt] on the edge a -> b: intervals [s0, s1] along the edge (sorted, merged)
fn itqpbEdgeGaps a b zb zt cuts pad =
(
	local dirE = itqpbU2 (b - a), nE, L = distance a b, ivs = #(), out = #(), c4, cen, u2, s0, s1, i, j, t, cur
	nE = [dirE.y, -dirE.x]
	-- a molding stops only where the opening itself enters it; architraves and keystones tuck under it
	for c4 in cuts where c4[7] < zt and c4[8] > zb + 0.005 do
	(
		cen = [(c4[6][1] + c4[6][3]) / 2.0, (c4[6][2] + c4[6][4]) / 2.0]
		u2 = [c4[1].row1.x, c4[1].row1.y]
		if abs (itqpbDot2 u2 dirE) > 0.9 and abs (itqpbDot2 (cen - a) nE) < c4[5] / 2.0 + 0.35 then
		(
			s0 = (itqpbDot2 (cen - a) dirE) - c4[2] / 2.0 - c4[9] - pad
			s1 = (itqpbDot2 (cen - a) dirE) + c4[2] / 2.0 + c4[9] + pad
			if s1 > 0.0 and s0 < L then append ivs [amax #(0.0, s0), amin #(L, s1)]
		)
	)
	for i = 2 to ivs.count do (t = ivs[i]; j = i - 1; while j >= 1 and ivs[j].x > t.x do (ivs[j + 1] = ivs[j]; j -= 1); ivs[j + 1] = t)
	for t in ivs do
	(
		if out.count > 0 and t.x <= out[out.count].y + 0.01 then out[out.count].y = amax #(out[out.count].y, t.y)
		else append out t
	)
	out
)
-- where a slab stands out of the face of the edge a -> b at the height of a molding [zb, zt] (a balcony, a floor or
-- roof slab projecting past the wall): intervals [s0, s1] along the edge. The molding stops there - its slab edge is
-- the band there - it never runs inside the slab
fn itqpbSlabGaps a b zb zt dd =
(
	local L = distance a b, dirE = itqpbU2 (b - a), nE, out = #(), s = 0.0, cur = undefined, hit, g, q, o
	nE = [dirE.y, -dirE.x]
	if ITQPB_SlabG.count == 0 or L < 0.01 then return out
	local gs = for g in ITQPB_SlabG where g[2] < zt - 0.005 and g[2] + g[3] > zb + 0.005 collect g
	if gs.count == 0 then return out
	while s <= L + 1e-6 do
	(
		hit = false
		for o in #(0.08, amax #(0.08, dd * 0.6), amax #(0.08, dd - 0.01)) while not hit do
		(
			q = a + dirE * (amin #(s, L)) + nE * o
			for g in gs while not hit do if itqpbInGroup q g then hit = true
		)
		-- (a gap runs from the last clear sample to the next clear one: the molding never reaches into the slab)
		if hit and cur == undefined then cur = amax #(0.0, s - 0.02)
		if not hit and cur != undefined then (append out [cur, amin #(L, s)]; cur = undefined)
		s += 0.02
	)
	if cur != undefined then append out [cur, L]
	out
)
-- a molding profile (#([offset out of the face, z]...), from the face at the bottom to the face at the top) swept
-- along a ring (faces outwards: outer rings counter-clockwise). It stops (with end caps) at the openings it crosses
fn itqpbSweep r prof zRef mid cuts pad slabCut:false =
(
	local n = r.count, i, i0, i2, i3, a, b, L, dirE, nE, nP, nN, sA, sB, zb = 1e9, zt = -1e9, q, gaps, segs, cur, g, sg
	local oA, oB, pA, pB, k, dz, dd, capA, capB, wv
	if n < 3 then return 0
	for q in prof do (zb = amin #(zb, zRef + q.y); zt = amax #(zt, zRef + q.y))
	for i = 1 to n do
	(
		i0 = if i == 1 then n else i - 1; i2 = if i == n then 1 else i + 1; i3 = if i2 == n then 1 else i2 + 1
		a = r[i]; b = r[i2]; L = distance a b
		if L < 0.002 then continue
		dirE = itqpbU2 (b - a); nE = [dirE.y, -dirE.x]
		nP = itqpbU2 (a - r[i0]); nP = [nP.y, -nP.x]
		nN = itqpbU2 (r[i3] - b); nN = [nN.y, -nN.x]
		sA = itqpbMiter nP nE; sB = itqpbMiter nE nN
		gaps = itqpbEdgeGaps a b zb zt cuts pad
		if slabCut then
		(
			local dmax = 0.0
			for q in prof do dmax = amax #(dmax, q.x)
			gaps = gaps + (itqpbSlabGaps a b zb zt (amax #(0.05, dmax)))
			-- (sorted and merged again)
			local i5, t5, j5, mg = #()
			for i5 = 2 to gaps.count do (t5 = gaps[i5]; j5 = i5 - 1; while j5 >= 1 and gaps[j5].x > t5.x do (gaps[j5 + 1] = gaps[j5]; j5 -= 1); gaps[j5 + 1] = t5)
			for t5 in gaps do (if mg.count > 0 and t5.x <= mg[mg.count].y + 0.01 then mg[mg.count].y = amax #(mg[mg.count].y, t5.y) else append mg t5)
			gaps = mg
		)
		segs = #(); cur = 0.0
		for g in gaps do (if g.x > cur + 0.01 then append segs [cur, g.x]; cur = amax #(cur, g.y))
		if cur < L - 0.01 then append segs [cur, L]
		for sg in segs do
		(
			capA = sg.x > 0.001; capB = sg.y < L - 0.001
			oA = if capA then nE else sA; oB = if capB then nE else sB
			pA = a + dirE * sg.x; pB = a + dirE * sg.y
			for k = 1 to prof.count - 1 do
			(
				dz = prof[k + 1].y - prof[k].y; dd = prof[k + 1].x - prof[k].x
				wv = [nE.x * dz, nE.y * dz, -dd]
				itqpbQuad (itqpbP3 (pA + oA * prof[k].x) (zRef + prof[k].y)) (itqpbP3 (pB + oB * prof[k].x) (zRef + prof[k].y)) (itqpbP3 (pB + oB * prof[k + 1].x) (zRef + prof[k + 1].y)) (itqpbP3 (pA + oA * prof[k + 1].x) (zRef + prof[k + 1].y)) mid wv
			)
			for k = 2 to prof.count - 1 do
			(
				if capA then itqpbTri (itqpbP3 (pA + nE * prof[1].x) (zRef + prof[1].y)) (itqpbP3 (pA + nE * prof[k].x) (zRef + prof[k].y)) (itqpbP3 (pA + nE * prof[k + 1].x) (zRef + prof[k + 1].y)) mid [-dirE.x, -dirE.y, 0.0]
				if capB then itqpbTri (itqpbP3 (pB + nE * prof[1].x) (zRef + prof[1].y)) (itqpbP3 (pB + nE * prof[k].x) (zRef + prof[k].y)) (itqpbP3 (pB + nE * prof[k + 1].x) (zRef + prof[k + 1].y)) mid [dirE.x, dirE.y, 0.0]
			)
		)
	)
	1
)
-- quoins (corner stones) on every convex corner of a ring whose two faces are long enough, from z0 to z1
fn itqpbQuoins r z0 z1 cuts mid =
(
	local n = r.count, i, i0, i2, c, a, b, n1, n2, pr = 0.03, hb = 0.30, gp = 0.04, z, k = 0, L1, L2, ga, gb, ok_, g, o
	for i = 1 to n do
	(
		i0 = if i == 1 then n else i - 1; i2 = if i == n then 1 else i + 1
		c = r[i]; a = itqpbU2 (r[i0] - c); b = itqpbU2 (r[i2] - c)
		-- convex corner of a counter-clockwise ring: the turn is to the left
		if (distance c r[i0]) < 1.2 or (distance c r[i2]) < 1.2 or ((-a.x) * b.y - (-a.y) * b.x) < 0.5 then continue
		n1 = [-a.y, a.x]; n2 = [b.y, -b.x]
		ga = itqpbEdgeGaps c r[i0] z0 z1 cuts 0.05; gb = itqpbEdgeGaps c r[i2] z0 z1 cuts 0.05
		z = z0; k = 0
		while z + hb <= z1 + 0.001 do
		(
			L1 = if (mod k 2) == 0 then 0.60 else 0.35
			L2 = if (mod k 2) == 0 then 0.35 else 0.60
			ok_ = true
			for g in ga where g.x < L1 do ok_ = false
			for g in gb where g.x < L2 do ok_ = false
			if ok_ then
			(
				o = c + n1 * pr + n2 * pr
				itqpbPrism4 (itqpbP3 (c + a * L1) 0) (itqpbP3 c 0) (itqpbP3 o 0) (itqpbP3 (c + a * L1 + n1 * pr) 0) z (z + hb) mid
				itqpbPrism4 (itqpbP3 c 0) (itqpbP3 (c + b * L2) 0) (itqpbP3 (c + b * L2 + n2 * pr) 0) (itqpbP3 o 0) z (z + hb) mid
			)
			z += hb + gp; k += 1
		)
	)
)
-- dentils under a cornice (blocks 6 cm wide every 12 cm), stopped at the openings and the corners
fn itqpbDentils r z1 cuts =
(
	local n = r.count, i, i2, a, b, L, dirE, nE, gaps, s, ok_, g, p0, p1
	for i = 1 to n do
	(
		i2 = if i == n then 1 else i + 1
		a = r[i]; b = r[i2]; L = distance a b
		if L < 0.5 then continue
		dirE = itqpbU2 (b - a); nE = [dirE.y, -dirE.x]
		gaps = (itqpbEdgeGaps a b (z1 - 0.40) (z1 - 0.28) cuts 0.02) + (itqpbSlabGaps a b (z1 - 0.40) (z1 - 0.28) 0.16)
		s = 0.16
		while s < L - 0.16 do
		(
			ok_ = true
			for g in gaps where s > g.x - 0.04 and s < g.y + 0.04 do ok_ = false
			if ok_ then
			(
				p0 = a + dirE * (s - 0.03); p1 = a + dirE * (s + 0.03)
				itqpbPrism4 (itqpbP3 (p0 + nE * 0.07) 0) (itqpbP3 (p1 + nE * 0.07) 0) (itqpbP3 (p1 + nE * 0.15) 0) (itqpbP3 (p0 + nE * 0.15) 0) (z1 - 0.38) (z1 - 0.28) 8
			)
			s += 0.12
		)
	)
)
-- the classic dress of a building: stone plinth, string courses at the floor lines, a cornice where a storey ends
-- (more than half of its roof is open), rusticated courses on every storey, classic copings on the parapets
fn itqpbClassic outl pars cuts mat lay =
(
	local plinth, course, cornice, cap, rustic, zr, o, i, j, r, z0, z1, a0, cov, top, sup, plinthTop = 0.60, nodes = #(), c4, m
	-- the ground storey is the lowest ring; the plinth (one continuous base round the whole building) runs from
	-- the ground up to the highest ground-floor level (the highest door threshold near the ground), so the
	-- facade dress above it starts on one line everywhere
	local gz = 99.0, hb
	for i = 1 to outl.count do gz = amin #(gz, outl[i][2])
	-- the plinth ends at the LOWEST ground-floor level (the lowest door threshold near the ground): every window
	-- and door of the ground storey stands on or above it, nothing cuts into it
	plinthTop = ITQPB_PlinthTop
	hb = plinthTop - gz
	plinth = #([0.0, 0.0], [0.11, 0.0], [0.11, hb - 0.14], [0.07, hb - 0.09], [0.07, hb - 0.05], [0.10, hb - 0.03], [0.10, hb], [0.0, hb])
	course = #([0.0, -0.12], [0.06, -0.12], [0.06, -0.08], [0.11, -0.05], [0.11, 0.10], [0.14, 0.12], [0.14, 0.16], [0.0, 0.16])
	cornice = #([0.0, -0.48], [0.04, -0.48], [0.04, -0.40], [0.07, -0.37], [0.07, -0.30], [0.11, -0.28], [0.11, -0.22], [0.18, -0.17], [0.27, -0.10], [0.31, -0.08], [0.31, 0.0], [0.0, 0.0])
	cap = #([0.0, -0.14], [0.03, -0.14], [0.03, -0.10], [0.06, -0.07], [0.06, 0.05], [0.0, 0.05])
	rustic = #([0.0, 0.0], [0.035, 0.03], [0.035, 0.35], [0.0, 0.38])
	itqpbReset()
	for r in ITQPB_PlinthRings do itqpbSweep r plinth gz 4 (cuts + ITQPB_EntCuts) 0.0
	for i = 1 to outl.count do
	(
		r = outl[i][1]; z0 = outl[i][2]; z1 = outl[i][3]
		-- the plinth: along its own straight line when the drawing gives one (one band, one height, one depth all
		-- round: shallow jogs of the walls above stand in it), else along the storey's face
		if z0 < gz + 0.01 and ITQPB_PlinthRings.count == 0 then itqpbSweep r plinth gz 4 (cuts + ITQPB_EntCuts) 0.0
		-- a ground-standing wall that is no storey (a terrace / garden wall): the same plinth and stone courses,
		-- its parapet coping closes its top
		if outl[i].count > 3 and outl[i][4] == true then
		(
			zr = plinthTop + 0.04
			local nC2 = (floor ((z1 - 0.10 - zr + 0.02) / 0.40)) as integer
			if nC2 >= 1 then
			(
				local stp2 = (z1 - 0.10 - zr + 0.02) / nC2, kC2
				local rsc2 = for q in rustic collect [q.x, q.y * (stp2 - 0.02) / 0.38]
				for kC2 = 0 to nC2 - 1 do itqpbSweep r rsc2 (zr + kC2 * stp2) 1 (cuts + ITQPB_PilCuts) 0.0
			)
			continue
		)
		-- how much of this storey is covered by the storeys that start on its top
		a0 = abs (itqpbArea r); cov = 0.0
		for j = 1 to outl.count where j != i and abs (outl[j][2] - z1) < 0.01 do cov += abs (itqpbArea outl[j][1])
		top = cov < 0.5 * a0
		-- a wider ring that ends at the same level (a cantilevered roof slab) carries the molding instead
		sup = false
		for j = 1 to outl.count where j != i and abs (outl[j][3] - z1) < 0.01 and (abs (itqpbArea outl[j][1])) > a0 + 0.05 do
			for ie = 1 to r.count while not sup do
			(
				local ea = r[ie], eb = r[if ie == r.count then 1 else ie + 1]
				if (distance ea eb) > 0.3 and (itqpbInRing ((ea + eb) / 2.0 + (itqpbLeft2 ea eb) * 0.05) outl[j][1]) then sup = true
			)
		-- (a cornice never hangs below the solid it is set on: on a ring thinner than the cornice - the edge of a
		-- cantilevered roof slab with no wall under it - it rises until its soffit is the soffit of that slab)
		local zMax = 0.0, j7
		for j7 = 1 to outl.count do zMax = amax #(zMax, outl[j7][3])
		local zC = if top and z1 > zMax - 0.01 then amax #(z1, z0 + 0.48) else z1
		if not sup then (if top then (itqpbSweep r cornice zC 8 cuts 0.02 slabCut:(zC == z1); itqpbDentils r zC cuts) else itqpbSweep r course z1 8 cuts 0.02 slabCut:true)
		-- every storey: rusticated stone courses (horizontal V joints) over the whole facade, from the plinth / the
		-- string course below to the course or the cornice above; they run round the corners (no quoins)
		zr = if z0 < gz + 0.01 then plinthTop + 0.04 else z0 + 0.15
		-- (and never into the slab on top of the storey: the last course ends under its soffit)
		local zlim = z1 - (if top then 0.50 else 0.12), g7
		for g7 in ITQPB_SlabG where abs (g7[2] + g7[3] - z1) < 0.03 do zlim = amin #(zlim, g7[2] - 0.02)
		-- (as the user set it: the courses fill the whole height evenly - no plain strip left at the top or the bottom:
		-- as many courses as fit at about 40 cm, spread over the height)
		local nC = (floor ((zlim - zr + 0.02) / 0.40)) as integer
		if nC >= 1 then
		(
			local stp = (zlim - zr + 0.02) / nC, kC
			local rsc = for q in rustic collect [q.x, q.y * (stp - 0.02) / 0.38]
			for kC = 0 to nC - 1 do itqpbSweep r rsc (zr + kC * stp) 1 (cuts + ITQPB_PilCuts) 0.0
		)
	)
	-- parapets: a classic coping on every ring (it wraps both faces)
	for r in pars do itqpbSweep r[1] cap r[2] 8 cuts 0.0
	o = itqpbFlush "ITQ_Classic_Ornaments" mat lay
	o
)


/* ================= classic pieces: bars, lathe, balustrades, columns ================= */
-- a bar between two 3D points (meters): cross-section th (across, in the plane normal to nv) x dp (along nv)
fn itqpbBar a b th dp nv mid =
(
	local d = b - a, sx, n2, c = #(), i, j, k
	if (length d) < 1e-5 then return false
	sx = cross d nv
	if (length sx) < 1e-6 then sx = cross d [0, 0, 1]
	if (length sx) < 1e-6 then sx = [1, 0, 0]
	sx = (normalize sx) * (th / 2.0); n2 = (normalize nv) * (dp / 2.0)
	c = #(a - sx - n2, a + sx - n2, a + sx + n2, a - sx + n2, b - sx - n2, b + sx - n2, b + sx + n2, b - sx + n2)
	for i = 1 to 4 do
	(
		j = if i == 4 then 1 else i + 1
		itqpbQuad c[i] c[j] c[j + 4] c[i + 4] mid (((c[i] + c[j]) / 2.0) - a)
	)
	itqpbQuad c[1] c[2] c[3] c[4] mid (a - b)
	itqpbQuad c[5] c[6] c[7] c[8] mid (b - a)
	true
)
-- a sloped beam: bottom centre line a -> b, horizontal width wd, vertical height ht
fn itqpbBeam a b wd ht mid =
(
	local d = b - a, s, up = [0, 0, ht], p1, p2, p3, p4
	if (length [d.x, d.y, 0]) < 1e-5 then return false
	s = (normalize [-d.y, d.x, 0]) * (wd / 2.0)
	p1 = a - s; p2 = a + s; p3 = b + s; p4 = b - s
	itqpbQuad p1 p4 (p4 + up) (p1 + up) mid (-s)
	itqpbQuad p2 p3 (p3 + up) (p2 + up) mid s
	itqpbQuad (p1 + up) (p2 + up) (p3 + up) (p4 + up) mid [0, 0, 1]
	itqpbQuad p1 p2 p3 p4 mid [0, 0, -1]
	itqpbQuad p1 p2 (p2 + up) (p1 + up) mid (-d)
	itqpbQuad p4 p3 (p3 + up) (p4 + up) mid d
	true
)
-- a turned solid (lathe): profile #([radius, height]...) from the bottom up, centre c (plan), base level z0
fn itqpbLathe c z0 prof mid n =
(
	local k, j, a0, a1, r0, r1, za, zb, p1, p2, p3, p4, wv, am, cz
	for k = 1 to prof.count - 1 do
		for j = 0 to n - 1 do
		(
			a0 = 360.0 * j / n; a1 = 360.0 * (j + 1) / n; am = (a0 + a1) / 2.0
			r0 = prof[k].x; r1 = prof[k + 1].x; za = z0 + prof[k].y; zb = z0 + prof[k + 1].y
			if r0 < 1e-4 and r1 < 1e-4 then continue
			p1 = [c.x + r0 * (cos a0), c.y + r0 * (sin a0), za]; p2 = [c.x + r0 * (cos a1), c.y + r0 * (sin a1), za]
			p3 = [c.x + r1 * (cos a1), c.y + r1 * (sin a1), zb]; p4 = [c.x + r1 * (cos a0), c.y + r1 * (sin a0), zb]
			wv = [(cos am) * (zb - za), (sin am) * (zb - za), r0 - r1]
			if (length wv) < 1e-6 then wv = [cos am, sin am, 0]
			if r0 < 1e-4 then itqpbTri p1 p3 p4 mid wv
			else if r1 < 1e-4 then itqpbTri p1 p2 p3 mid wv
			else itqpbQuad p1 p2 p3 p4 mid wv
		)
	-- caps
	for j = 0 to n - 1 do
	(
		a0 = 360.0 * j / n; a1 = 360.0 * (j + 1) / n
		r0 = prof[1].x; cz = z0 + prof[1].y
		if r0 > 1e-4 then itqpbTri [c.x, c.y, cz] [c.x + r0 * (cos a0), c.y + r0 * (sin a0), cz] [c.x + r0 * (cos a1), c.y + r0 * (sin a1), cz] mid [0, 0, -1]
		r1 = prof[prof.count].x; cz = z0 + prof[prof.count].y
		if r1 > 1e-4 then itqpbTri [c.x, c.y, cz] [c.x + r1 * (cos a0), c.y + r1 * (sin a0), cz] [c.x + r1 * (cos a1), c.y + r1 * (sin a1), cz] mid [0, 0, 1]
	)
)
-- a lathe body with ribs: the profile turned round the axis, its radius fluted by "ribs" lobes of relative depth dep
fn itqpbRibLathe c z0 prof mid n ribs dep =
(
	local k, j, a0, a1, r0, r1, za, zb, p1, p2, p3, p4, wv, am, f0, f1
	for k = 1 to prof.count - 1 do
		for j = 0 to n - 1 do
		(
			a0 = 360.0 * j / n; a1 = 360.0 * (j + 1) / n; am = (a0 + a1) / 2.0
			f0 = 1.0 - dep * (0.5 - 0.5 * (cos (ribs * a0))); f1 = 1.0 - dep * (0.5 - 0.5 * (cos (ribs * a1)))
			r0 = prof[k].x; r1 = prof[k + 1].x; za = z0 + prof[k].y; zb = z0 + prof[k + 1].y
			if r0 < 1e-4 and r1 < 1e-4 then continue
			p1 = [c.x + r0 * f0 * (cos a0), c.y + r0 * f0 * (sin a0), za]; p2 = [c.x + r0 * f1 * (cos a1), c.y + r0 * f1 * (sin a1), za]
			p3 = [c.x + r1 * f1 * (cos a1), c.y + r1 * f1 * (sin a1), zb]; p4 = [c.x + r1 * f0 * (cos a0), c.y + r1 * f0 * (sin a0), zb]
			wv = [(cos am) * (zb - za), (sin am) * (zb - za), r0 - r1]
			if (length wv) < 1e-6 then wv = [cos am, sin am, 0]
			if r0 < 1e-4 then itqpbTri p1 p3 p4 mid wv
			else if r1 < 1e-4 then itqpbTri p1 p2 p3 mid wv
			else itqpbQuad p1 p2 p3 p4 mid wv
		)
	itqpbLathe c z0 #([prof[1].x * (1.0 - dep), prof[1].y], [0.0, prof[1].y]) mid n
	itqpbLathe c z0 #([prof[prof.count].x * (1.0 - dep), prof[prof.count].y], [0.0, prof[prof.count].y]) mid n
)
-- a polygonal (faceted) finial - the crown of a portal or a pier: no round or vase-like part, all flat faces: a
-- stepped square plinth, an octagonal shaft tapering upwards, a projecting octagonal collar and cap, an octagonal
-- pyramid on top. c = centre, z = base, k = scale
fn itqpbRibFinial c z k mid =
(
	local q, sp
	itqpbPrism4 [c.x - 0.18 * k, c.y - 0.18 * k, 0] [c.x + 0.18 * k, c.y - 0.18 * k, 0] [c.x + 0.18 * k, c.y + 0.18 * k, 0] [c.x - 0.18 * k, c.y + 0.18 * k, 0] z (z + 0.05 * k) mid
	itqpbPrism4 [c.x - 0.15 * k, c.y - 0.15 * k, 0] [c.x + 0.15 * k, c.y - 0.15 * k, 0] [c.x + 0.15 * k, c.y + 0.15 * k, 0] [c.x - 0.15 * k, c.y + 0.15 * k, 0] (z + 0.05 * k) (z + 0.20 * k) mid
	itqpbPrism4 [c.x - 0.165 * k, c.y - 0.165 * k, 0] [c.x + 0.165 * k, c.y - 0.165 * k, 0] [c.x + 0.165 * k, c.y + 0.165 * k, 0] [c.x - 0.165 * k, c.y + 0.165 * k, 0] (z + 0.20 * k) (z + 0.24 * k) mid
	-- (an eight-sided lathe gives the faceted octagonal body)
	sp = #(); for q in #([0.14, 0.0], [0.14, 0.03], [0.12, 0.05], [0.115, 0.07], [0.085, 0.40], [0.085, 0.42], [0.13, 0.45], [0.13, 0.49], [0.10, 0.51], [0.10, 0.53], [0.115, 0.55], [0.0, 0.86]) do append sp [q.x * k, q.y * k]
	itqpbLathe [c.x, c.y] (z + 0.24 * k) sp mid 8
)
-- a flared block in the frame of a wall: a frustum from a w0 x d0 rectangle at za to a w1 x d1 one at zb (half sizes),
-- its back on the wall face (dw), its front sloping out
fn itqpbCrP3 tmw x d z = (local q = itqpbOP tmw x 0.0 d; [q.x, q.y, z])
fn itqpbCrFr tmw xc dw hw0 dp0 hw1 dp1 za zb mid =
(
	local b = #(itqpbCrP3 tmw (xc - hw0) dw za, itqpbCrP3 tmw (xc + hw0) dw za, itqpbCrP3 tmw (xc + hw0) (dw + dp0) za, itqpbCrP3 tmw (xc - hw0) (dw + dp0) za)
	local t = #(itqpbCrP3 tmw (xc - hw1) dw zb, itqpbCrP3 tmw (xc + hw1) dw zb, itqpbCrP3 tmw (xc + hw1) (dw + dp1) zb, itqpbCrP3 tmw (xc - hw1) (dw + dp1) zb)
	local i, j, cen = (b[1] + b[3] + t[1] + t[3]) / 4.0
	for i = 1 to 4 do
	(
		j = if i == 4 then 1 else i + 1
		itqpbQuad b[i] b[j] t[j] t[i] mid (((b[i] + b[j] + t[i] + t[j]) / 4.0) - cen)
	)
	itqpbQuad b[1] b[2] b[3] b[4] mid [0, 0, -1]
	itqpbQuad t[1] t[2] t[3] t[4] mid [0, 0, 1]
)
-- the crown of a pier (after the user's sketch): a broad flared block, square to the wall - a plinth, a short neck,
-- a body flaring out in smooth flat faces with a few slender ribs running up them, a plain band at its lip and a
-- broad two-step abacus. Few parts, large planes: solid and quiet. dw = wall face, dd = depth to the front of the
-- break below, z = base
fn itqpbFlareCrown tmw xc dw dd z hwT mid =
(
	local hwB = hwT * 0.62, dB = dd - (hwT - hwB) - 0.04, dT = dd - 0.04, H = 0.42, z1 = z + 0.06, z2 = z1 + 0.06, z3 = z2 + H
	itqpbCrBox tmw (xc - hwB - 0.05) (xc + hwB + 0.05) dw (dw + dB + 0.05) z z1 mid
	itqpbCrBox tmw (xc - hwB) (xc + hwB) dw (dw + dB) z1 z2 mid
	itqpbCrFr tmw xc dw hwB dB hwT dT z2 z3 mid
	-- slender ribs up the sloping faces: three on the front, two on each side
	local k, f, a, b, nn
	for k = 1 to 3 do
	(
		f = k / 4.0
		a = itqpbOP tmw (xc - hwB + 2.0 * hwB * f) 0.0 (dw + dB); b = itqpbOP tmw (xc - hwT + 2.0 * hwT * f) 0.0 (dw + dT)
		nn = (itqpbOP tmw 0.0 0.0 1.0) - (itqpbOP tmw 0.0 0.0 0.0)
		itqpbBar [a.x, a.y, z2 + 0.02] [b.x, b.y, z3 - 0.02] 0.03 0.03 [nn.x, nn.y, 0.0] mid
	)
	for sd in #(-1.0, 1.0) do
		for k = 1 to 2 do
		(
			f = k / 3.0
			a = itqpbOP tmw (xc + sd * hwB) 0.0 (dw + dB * f); b = itqpbOP tmw (xc + sd * hwT) 0.0 (dw + dT * f)
			nn = (itqpbOP tmw sd 0.0 0.0) - (itqpbOP tmw 0.0 0.0 0.0)
			itqpbBar [a.x, a.y, z2 + 0.02] [b.x, b.y, z3 - 0.02] 0.03 0.03 [nn.x, nn.y, 0.0] mid
		)
	-- the band at the lip and the abacus
	itqpbCrBox tmw (xc - hwT - 0.02) (xc + hwT + 0.02) dw (dw + dT + 0.02) z3 (z3 + 0.07) mid
	itqpbCrBox tmw (xc - hwT - 0.06) (xc + hwT + 0.06) dw (dw + dT + 0.06) (z3 + 0.07) (z3 + 0.14) mid
	itqpbCrBox tmw (xc - hwT + 0.03) (xc + hwT - 0.03) dw (dw + dT - 0.03) (z3 + 0.14) (z3 + 0.20) mid
)
-- a polygonal crown on a pier top: an octagonal vessel of plain flat facets - a square plinth, a short neck, a body
-- flaring straight up to a broad lip, a low octagonal lid and a small faceted knob. Quiet and solid: no small parts
-- (c = centre, z = base, rt = radius of the lip)
fn itqpbPolyCrown c z rt mid =
(
	local rb = rt * 0.52, q, sp = #()
	itqpbPrism4 [c.x - rb - 0.07, c.y - rb - 0.07, 0] [c.x + rb + 0.07, c.y - rb - 0.07, 0] [c.x + rb + 0.07, c.y + rb + 0.07, 0] [c.x - rb - 0.07, c.y + rb + 0.07, 0] z (z + 0.07) mid
	for q in #([rb + 0.035, 0.0], [rb + 0.035, 0.035], [rb, 0.055], [rb, 0.10], [rt - 0.035, 0.44], [rt, 0.46], [rt, 0.52], [rt - 0.025, 0.54], [rt * 0.62, 0.62], [0.075, 0.68], [0.075, 0.71], [0.10, 0.73], [0.10, 0.76], [0.0, 0.84]) do append sp q
	itqpbLathe [c.x, c.y] (z + 0.07) sp mid 8
)
fn itqpbCrPt tmw x d = (local q = itqpbOP tmw x 0.0 d; [q.x, q.y, 0])
fn itqpbCrBox tmw xa xb da db za zb mid = itqpbPrism4 (itqpbCrPt tmw xa da) (itqpbCrPt tmw xb da) (itqpbCrPt tmw xb db) (itqpbCrPt tmw xa db) za zb mid
-- a ribbed crown on a pier top (wide, low, faceted): narrow at its neck and flaring upwards in straight
-- tiers, square in plan against the wall, with vertical ribs on its open faces, a band at its middle and a
-- broad stepped abacus on top. tmw = wall frame, xc = centre along the wall, d0 = wall face, d1 = front of the
-- abacus, z = base, hwB / hwT = half width at neck / top, H = height of the body
fn itqpbRibCrown tmw xc d0 d1 z hwB hwT H mid =
(
	local N = 3, i, j, f0, f1, hw0, hw1, fr0, fr1, zz0, zz1, ws = 0.02, rp = 0.03
	local ins = hwT - hwB
	-- neck ring
	itqpbCrBox tmw (xc - hwB - 0.03) (xc + hwB + 0.03) d0 (d1 - ins + 0.03) z (z + 0.05) mid
	for i = 0 to N - 1 do
	(
		f0 = 1.0 * i / N; f1 = 1.0 * (i + 1) / N
		hw0 = hwB + ins * f0; hw1 = hwB + ins * f1
		fr0 = d1 - ins * (1.0 - f0); zz0 = z + 0.05 + H * f0; zz1 = z + 0.05 + H * f1
		-- body tier (the mean size of the tier, so the steps read as straight facets)
		local hm = (hw0 + hw1) / 2.0, fm = fr0 + ins / (2.0 * N)
		itqpbCrBox tmw (xc - hm) (xc + hm) d0 fm zz0 zz1 mid
		-- ribs: six on the front, three on each side
		for j = 0 to 5 do
		(
			local xr = xc - hm + (2.0 * hm) * (j + 0.5) / 6.0
			itqpbCrBox tmw (xr - ws) (xr + ws) (fm - 0.01) (fm + rp) zz0 zz1 mid
		)
		for j = 0 to 2 do
		(
			local dr = d0 + (fm - d0) * (j + 0.5) / 3.0
			itqpbCrBox tmw (xc - hm - rp) (xc - hm + 0.01) (dr - ws) (dr + ws) zz0 zz1 mid
			itqpbCrBox tmw (xc + hm - 0.01) (xc + hm + rp) (dr - ws) (dr + ws) zz0 zz1 mid
		)
		-- a band at the middle
		-- a band at the foot of every tier (the horizontal lines of the crown)
		if i > 0 then itqpbCrBox tmw (xc - hm - rp - 0.015) (xc + hm + rp + 0.015) d0 (fm + rp + 0.015) zz0 (zz0 + 0.045) mid
	)
	-- the abacus: two broad stepped slabs
	local zt = z + 0.05 + H
	itqpbCrBox tmw (xc - hwT - 0.05) (xc + hwT + 0.05) d0 (d1 + 0.05) zt (zt + 0.07) mid
	itqpbCrBox tmw (xc - hwT + 0.04) (xc + hwT - 0.04) d0 (d1 - 0.04) (zt + 0.07) (zt + 0.13) mid
)
-- classic baluster (vase) scaled to the height ht
-- a carved classic stone urn (finial): stepped square plinth, foot and stem, a gadrooned bowl with a band of
-- leaves at its belly, a moulded lid and a spiral flame on top. c = centre, z = base, k = scale
fn itqpbUrn c z k mid =
(
	local j, a, ca, sa, rr, m, lv, q, sp, sf
	itqpbPrism4 [c.x - 0.18 * k, c.y - 0.18 * k, 0] [c.x + 0.18 * k, c.y - 0.18 * k, 0] [c.x + 0.18 * k, c.y + 0.18 * k, 0] [c.x - 0.18 * k, c.y + 0.18 * k, 0] z (z + 0.05 * k) mid
	itqpbPrism4 [c.x - 0.155 * k, c.y - 0.155 * k, 0] [c.x + 0.155 * k, c.y - 0.155 * k, 0] [c.x + 0.155 * k, c.y + 0.155 * k, 0] [c.x - 0.155 * k, c.y + 0.155 * k, 0] (z + 0.05 * k) (z + 0.14 * k) mid
	itqpbPrism4 [c.x - 0.17 * k, c.y - 0.17 * k, 0] [c.x + 0.17 * k, c.y - 0.17 * k, 0] [c.x + 0.17 * k, c.y + 0.17 * k, 0] [c.x - 0.17 * k, c.y + 0.17 * k, 0] (z + 0.14 * k) (z + 0.17 * k) mid
	local z0 = z + 0.17 * k
	local prof = #([0.13, 0.0], [0.13, 0.025], [0.10, 0.045], [0.055, 0.08], [0.048, 0.13], [0.075, 0.15], [0.09, 0.17], [0.13, 0.22], [0.158, 0.30], [0.168, 0.37], [0.158, 0.43], [0.13, 0.47], [0.14, 0.49], [0.14, 0.52], [0.105, 0.535], [0.085, 0.56], [0.095, 0.60], [0.06, 0.62], [0.0, 0.625])
	sp = #()
	for q in prof do append sp [q.x * k, q.y * k]
	itqpbLathe [c.x, c.y] z0 sp mid 24
	-- gadroons: 16 lobes round the lower bowl
	for j = 0 to 15 do
	(
		a = 360.0 * j / 16; ca = cos a; sa = sin a; rr = 0.140 * k; m = [c.x + ca * rr, c.y + sa * rr]
		local tx = -sa * 0.012 * k, ty = ca * 0.012 * k, ox = ca * 0.018 * k, oy = sa * 0.018 * k
		itqpbPrism4 [m.x - tx, m.y - ty, 0] [m.x + tx, m.y + ty, 0] [m.x + tx + ox, m.y + ty + oy, 0] [m.x - tx + ox, m.y - ty + oy, 0] (z0 + 0.19 * k) (z0 + 0.31 * k) mid
	)
	-- a band of acanthus leaves at the belly (8 leaves, each a stack narrowing upwards and leaning out)
	for j = 0 to 7 do
	(
		a = 360.0 * (j + 0.5) / 8; ca = cos a; sa = sin a
		for lv = 0 to 3 do
		(
			local hw = (0.045 - lv * 0.009) * k, r0 = (0.160 + lv * 0.006) * k
			m = [c.x + ca * r0, c.y + sa * r0]
			local tx = -sa * hw, ty = ca * hw, ox = ca * 0.016 * k, oy = sa * 0.016 * k
			itqpbPrism4 [m.x - tx, m.y - ty, 0] [m.x + tx, m.y + ty, 0] [m.x + tx + ox, m.y + ty + oy, 0] [m.x - tx + ox, m.y - ty + oy, 0] (z0 + (0.33 + lv * 0.022) * k) (z0 + (0.355 + lv * 0.022) * k) mid
		)
	)
	-- the flame: a tear drop with four blades twisting round it
	local zf = z0 + 0.62 * k
	sf = #()
	for q in #([0.03, 0.0], [0.055, 0.03], [0.065, 0.08], [0.05, 0.15], [0.03, 0.21], [0.0, 0.27]) do append sf [q.x * k, q.y * k]
	itqpbLathe [c.x, c.y] zf sf mid 16
	for j = 0 to 3 do
		for lv = 0 to 7 do
		(
			a = 90.0 * j + lv * 22.0; ca = cos a; sa = sin a
			local rr0 = (0.062 - lv * 0.006) * k, rr1 = rr0 + 0.020 * k, hw = 0.008 * k
			local tx = -sa * hw, ty = ca * hw
			itqpbPrism4 [c.x + ca * rr0 - tx, c.y + sa * rr0 - ty, 0] [c.x + ca * rr0 + tx, c.y + sa * rr0 + ty, 0] [c.x + ca * rr1 + tx, c.y + sa * rr1 + ty, 0] [c.x + ca * rr1 - tx, c.y + sa * rr1 - ty, 0] (zf + (0.02 + lv * 0.028) * k) (zf + (0.05 + lv * 0.028) * k) mid
		)
)
fn itqpbBaluster c z0 ht mid =
(
	local pr = #([0.034, 0.0], [0.034, 0.05], [0.055, 0.10], [0.062, 0.17], [0.05, 0.26], [0.03, 0.36], [0.026, 0.43], [0.04, 0.50], [0.05, 0.54], [0.03, 0.58], [0.04, 0.62], [0.04, 0.64]), q, f = ht / 0.64
	for q = 1 to pr.count do pr[q] = [pr[q].x, pr[q].y * f]
	itqpbPrism4 [c.x - 0.045, c.y - 0.045, 0] [c.x + 0.045, c.y - 0.045, 0] [c.x + 0.045, c.y + 0.045, 0] [c.x - 0.045, c.y + 0.045, 0] z0 (z0 + 0.04) mid
	itqpbLathe c (z0 + 0.04) pr mid 8
)
-- a newel post with a ball finial
fn itqpbNewel c z0 ht mid =
(
	local h = 0.11
	itqpbPrism4 [c.x - h, c.y - h, 0] [c.x + h, c.y - h, 0] [c.x + h, c.y + h, 0] [c.x - h, c.y + h, 0] z0 (z0 + ht) mid
	itqpbPrism4 [c.x - h - 0.03, c.y - h - 0.03, 0] [c.x + h + 0.03, c.y - h - 0.03, 0] [c.x + h + 0.03, c.y + h + 0.03, 0] [c.x - h - 0.03, c.y + h + 0.03, 0] (z0 + ht) (z0 + ht + 0.05) mid
	itqpbLathe c (z0 + ht + 0.05) #([0.04, 0.0], [0.03, 0.03], [0.07, 0.08], [0.075, 0.12], [0.06, 0.17], [0.0, 0.20]) mid 10
)
-- a balustrade along an open path: level z0 at its start, rising by rise to its end (stairs), classic or modern
fn itqpbRail pts z0 rise classic =
(
	local L = 0.0, i, seg = #(), acc = #(0.0), a, b, za, zb, s, t, k, pos, zz, n, dd, ang, d1, d2
	for i = 1 to pts.count - 1 do (L += distance pts[i] pts[i + 1]; append acc L)
	if L < 0.05 then return false
	for i = 1 to pts.count - 1 do
	(
		a = pts[i]; b = pts[i + 1]
		za = z0 + rise * acc[i] / L; zb = z0 + rise * acc[i + 1] / L
		if classic then
		(
			itqpbBeam [a.x, a.y, za + 0.06] [b.x, b.y, zb + 0.06] 0.14 0.10 8
			itqpbBeam [a.x, a.y, za + 0.84] [b.x, b.y, zb + 0.84] 0.15 0.08 8
			itqpbBeam [a.x, a.y, za + 0.92] [b.x, b.y, zb + 0.92] 0.19 0.05 8
		)
		else
		(
			itqpbBar [a.x, a.y, za + 0.10] [b.x, b.y, zb + 0.10] 0.012 0.80 [0, 0, 1] 5
			itqpbBeam [a.x, a.y, za + 0.92] [b.x, b.y, zb + 0.92] 0.06 0.05 6
		)
	)
	-- posts: the ends and every bend
	for i = 1 to pts.count do
	(
		zz = z0 + rise * acc[i] / L
		if i == 1 or i == pts.count then (if classic then itqpbNewel pts[i] zz 0.97 8)
		else
		(
			d1 = itqpbU2 (pts[i] - pts[i - 1]); d2 = itqpbU2 (pts[i + 1] - pts[i])
			ang = acos (amin #(1.0, amax #(-1.0, d1.x * d2.x + d1.y * d2.y)))
			if ang > 30.0 and classic then itqpbNewel pts[i] zz 0.97 8
		)
	)
	-- balusters every 0.15 m (away from the posts)
	if classic then
	(
		n = (floor (L / 0.15)) as integer
		for k = 1 to n - 1 do
		(
			s = k * L / n
			if s < 0.2 or s > L - 0.2 then continue
			for i = 1 to pts.count - 1 where s >= acc[i] and s <= acc[i + 1] do
			(
				t = (s - acc[i]) / (amax #(1e-6, acc[i + 1] - acc[i]))
				pos = pts[i] + (pts[i + 1] - pts[i]) * t
				zz = z0 + rise * s / L
				itqpbBaluster pos (zz + 0.16) 0.68 8
				exit
			)
		)
	)
	true
)
-- a ring (circle of bars) in the vertical plane of a rail: centre p (3D), along the unit plan vector dv, radius r
fn itqpbIronRing p dv r mid =
(
	local k, a0, a1, nv = [-dv.y, dv.x, 0], q0, q1
	for k = 0 to 7 do
	(
		a0 = 45.0 * k; a1 = 45.0 * (k + 1)
		q0 = p + [dv.x * r * (cos a0), dv.y * r * (cos a0), r * (sin a0)]
		q1 = p + [dv.x * r * (cos a1), dv.y * r * (cos a1), r * (sin a1)]
		itqpbBar q0 q1 0.012 0.012 nv mid
	)
)
-- every post / standard sits with its whole base plate on one level surface (a tread, a step, a landing, a slab,
-- the ground): never half over an edge, never sunk in the next step. A post that does not sit so slides along its
-- rail (dir) until it does.
global ITQPB_CapOut = 0.0
-- a ring grown outwards by d (mitred corners)
fn itqpbGrow r d =
(
	if d < 0.0005 or r.count < 3 then return r
	local n = r.count, o = #(), i, a, b, c, n1, n2, sg = if (itqpbArea r) > 0 then 1.0 else -1.0
	for i = 1 to n do
	(
		a = r[if i == 1 then n else i - 1]; b = r[i]; c = r[if i == n then 1 else i + 1]
		n1 = itqpbU2 (b - a); n1 = [n1.y, -n1.x] * sg
		n2 = itqpbU2 (c - b); n2 = [n2.y, -n2.x] * sg
		append o (b + (itqpbMiter n1 n2) * d)
	)
	o
)
fn itqpbSeatsBuild =
(
	ITQPB_Seats = #()
	local p, r
	for p in ITQPB_Polys where p[6] and (matchPattern p[1] pattern:"*ITQ*STEP*" or matchPattern p[1] pattern:"*ITQ*SLAB*") do
	(
		r = for q in p[4] collect [q.x, q.y]
		if r.count >= 3 then append ITQPB_Seats #(r, p[2] + p[3], matchPattern p[1] pattern:"*ITQ*SLAB*")
	)
	-- a parapet: a rail on it stands on its coping (5 cm over the wall top, the classic cap 6 cm proud of its faces)
	for p in ITQPB_Polys where p[6] and matchPattern p[1] pattern:"*ITQ*PARAPET*" do
	(
		r = for q in p[4] collect [q.x, q.y]
		if r.count >= 3 then append ITQPB_Seats #(itqpbGrow r ITQPB_CapOut, p[2] + p[3] + 0.05, false)
	)
	for t in ITQPB_Treads do append ITQPB_Seats #(t[1], t[2], false)
	-- the treads of stairs drawn as solids (3DFACE): every level face is a surface a post can stand on
	for f in ITQPB_Faces do
	(
		local zf = for q in f[2] collect q.z
		if (amax zf) - (amin zf) < 0.002 then
		(
			r = #()
			for q in f[2] where r.count == 0 or (distance [q.x, q.y] r[r.count]) > 0.0005 do append r [q.x, q.y]
			if r.count >= 3 and (distance r[1] r[r.count]) < 0.0005 then deleteItem r r.count
			if r.count >= 3 then append ITQPB_Seats #(r, amax zf, false)
		)
	)
)
-- the level of the floor under a point just below z (the floor in front of the first step of a stair)
fn itqpbFloorUnder c z =
(
	if ITQPB_Seats == undefined then itqpbSeatsBuild()
	local best = undefined, t
	-- a rail that starts on the floor itself: its post stands on that floor
	for t in ITQPB_Seats where abs (t[2] - z) < 0.02 and (itqpbInRing c t[1]) do return z
	for t in ITQPB_Seats where t[2] < z - 0.03 and t[2] > z - 0.45 and (itqpbInRing c t[1]) do
		if best == undefined or t[2] > best then best = t[2]
	if best == undefined then (if z - 0.15 <= ITQPB_GZ + 0.05 then ITQPB_GZ else z - 0.15) else best
)
fn itqpbSeatOk q z =
(
	if ITQPB_Seats == undefined then itqpbSeatsBuild()
	if z <= ITQPB_GZ + 0.01 then
	(
		-- on the ground: nothing higher may be under the plate
		for t in ITQPB_Seats where t[2] > z + 0.02 and t[2] < z + 0.6 and (itqpbInRing q t[1]) do return false
		return true
	)
	-- slab rings at one level are even-odd (a void is a ring inside the slab ring)
	local n = 0, ns = 0, hi = false, t
	for t in ITQPB_Seats do
	(
		if abs (t[2] - z) < 0.02 and (itqpbInRing q t[1]) then (if t[3] then ns += 1 else n += 1)
		else if not t[3] and t[2] > z + 0.02 and t[2] < z + 0.6 and (itqpbInRing q t[1]) then hi = true
	)
	(n > 0 or (mod ns 2) == 1) and not hi
)
fn itqpbSeated c z =
(
	local k
	-- the whole base plate (13 cm) with 2 cm to spare all round: off the nosing and off the riser of the next step
	-- (the plate is square to the rail: the test points turn with it)
	local du = itqpbU2 ITQPB_PDir, dv2
	if (length du) < 0.5 then du = [1, 0]
	dv2 = [-du.y, du.x]
	for k in #([0, 0], [-0.085, -0.085], [0.085, -0.085], [0.085, 0.085], [-0.085, 0.085], [0, -0.085], [0.085, 0], [0, 0.085], [-0.085, 0], [-0.04, -0.085], [0.04, -0.085], [0.085, -0.04], [0.085, 0.04], [0.04, 0.085], [-0.04, 0.085], [-0.085, 0.04], [-0.085, -0.04]) do
		if not (itqpbSeatOk (c + du * k.x + dv2 * k.y) z) then return false
	true
)
fn itqpbSeat c z dir =
(
	if itqpbSeated c z then return c
	local d, q
	for d = 0.01 to 0.45 by 0.01 do
	(
		q = c + [dir.x, dir.y] * d
		if itqpbSeated q z then return q
	)
	-- nothing found on this side: no supporting surface known there (it is not moved)
	c
)
-- a post on a stair tread stands in the middle of the tread depth (along the run of the stair): it is moved, along the
-- shorter way across the tread it stands on, to the middle of it. On a landing / a slab it stays where it is.
fn itqpbTreadCentre c z =
(
	if z <= ITQPB_GZ + 0.01 or not (itqpbSeatOk c z) then return c
	local sp = #(), dv, d, best = undefined, bs = 99.0
	for dv in #([1, 0], [-1, 0], [0, 1], [0, -1]) do
	(
		d = 0.0
		while d < 0.70 and (itqpbSeatOk (c + dv * (d + 0.005)) z) do d += 0.005
		append sp d
	)
	if sp[1] + sp[2] < 0.65 and sp[1] + sp[2] <= sp[3] + sp[4] then return (c + [1, 0] * ((sp[1] - sp[2]) / 2.0))
	if sp[3] + sp[4] < 0.65 then return (c + [0, 1] * ((sp[3] - sp[4]) / 2.0))
	c
)
-- after the build: no facade molding runs inside a slab (a floor, a balcony, the roof) - every vertex of the
-- moldings is checked against the slabs; one 3 cm or more inside a slab is reported
fn itqpbOrnCheck o =
(
	if o == undefined or ITQPB_SlabG.count == 0 then return 0
	local m = snapshotAsMesh o, i, v, g, bad = #(), inS, d
	for i = 1 to m.numverts do
	(
		v = (getVert m i) / ITQPB_K
		for g in ITQPB_SlabG where v.z > g[2] + 0.03 and v.z < g[2] + g[3] - 0.03 do
		(
			inS = true
			for d in #([0.03, 0.03], [-0.03, 0.03], [0.03, -0.03], [-0.03, -0.03]) while inS do if not (itqpbInGroup ([v.x, v.y] + d) g) then inS = false
			-- (a point buried in a wall is hidden: the slab rests on that wall)
			if inS and ITQPB_WallG.count > 0 and (itqpbWallSpan [v.x, v.y] v.z ITQPB_WallG) != undefined then inS = false
			if inS then (append bad v; exit)
		)
	)
	delete m
	append ITQPB_Log ("Molding check: " + (bad.count as string) + " points of the facade moldings inside a slab")
	for i = 1 to (amin #(bad.count, 20)) do append ITQPB_Log ("  MOLDING IN SLAB at " + (formattedPrint bad[i].x format:".2f") + ", " + (formattedPrint bad[i].y format:".2f") + ", z " + (formattedPrint bad[i].z format:".2f"))
	bad.count
)
-- every post standing (point3 of its plate): after the build each one is checked, the plate must be whole on its floor
fn itqpbPostCheck =
(
	local bad = #(), q
	local i
	for i = 1 to ITQPB_PostAt.count do
	(
		local q = ITQPB_PostAt[i]
		ITQPB_PDir = if i <= ITQPB_PostDir.count then ITQPB_PostDir[i] else [1, 0]
		if not (itqpbSeated [q.x, q.y] q.z) then append bad q
	)
	append ITQPB_Log ("Post check: " + (ITQPB_PostAt.count as string) + " posts, " + (bad.count as string) + " not fully seated")
	for q in bad do append ITQPB_Log ("  POST NOT SEATED at " + (formattedPrint q.x format:".3f") + ", " + (formattedPrint q.y format:".3f") + ", z " + (formattedPrint q.z format:".3f"))
	bad.count
)
-- a fixing standard: square bar from the floor (z) up h, on a base plate with four bolt heads
fn itqpbStanchion c z h =
(
	-- the plate, its four bolts and the bar, square to the rail (ITQPB_PDir)
	local k, du = itqpbU2 ITQPB_PDir, dv2
	if (length du) < 0.5 then du = [1, 0]
	dv2 = [-du.y, du.x]
	fn sq c du dv2 a za zb = (local p1 = c - du * a - dv2 * a, p2 = c + du * a - dv2 * a, p3 = c + du * a + dv2 * a, p4 = c - du * a + dv2 * a; itqpbPrism4 [p1.x, p1.y, 0] [p2.x, p2.y, 0] [p3.x, p3.y, 0] [p4.x, p4.y, 0] za zb 11)
	sq c du dv2 0.065 z (z + 0.012)
	for k in #([-0.04, -0.04], [0.04, -0.04], [0.04, 0.04], [-0.04, 0.04]) do sq (c + du * k.x + dv2 * k.y) du dv2 0.009 (z + 0.012) (z + 0.022)
	sq c du dv2 0.022 z (z + h)
)
-- level of a path at the distance s along it (per-vertex levels zs, cumulated lengths acc)
fn itqpbPathZ acc zs s =
(
	local i
	for i = 1 to acc.count - 1 do
		if s <= acc[i + 1] + 1e-6 then return zs[i] + (zs[i + 1] - zs[i]) * (s - acc[i]) / (amax #(1e-6, acc[i + 1] - acc[i]))
	zs[zs.count]
)
-- classic wrought-iron balustrade along an open path (stairs, galleries, terraces): level z0 at the start,
-- rising by rise to the end, height ht: base bar, lower rail with a band of rings, pickets, a frieze of rings
-- a post at a turn: its plate square to the mean direction or to either leg of the rail, the first that seats it
fn itqpbSeatAny pp z dirs5 = (local sk5 = false, dc; for dc in dirs5 while not sk5 do (ITQPB_PDir = dc; sk5 = itqpbSeated pp z); if not sk5 then ITQPB_PDir = dirs5[1]; sk5)
-- under the black handrail, square posts with ball finials at the ends and at every bend.
-- A sloped rail (a stair) runs on straight and level for a short way at both ends, so that its end posts stand
-- on the floor / landing / slab it reaches; on a slope its lower rails keep a fixed height over the nosings.
-- the same balustrade with a level at every vertex (a 3D polyline: one rail up a whole stair, landings included)
-- is there a wall beside the point q (either side, 12 to 30 cm off the line of direction dv) at the level z?
fn itqpbBeside q dv z =
(
	local sd2 = [-dv.y, dv.x], hit = false, o, sd, r
	for o in #(0.12, 0.20, 0.30) while not hit do
		for sd in #(1, -1) while not hit do
		(
			r = q + sd2 * (o * sd)
			if (itqpbWallSpan [r.x, r.y] z ITQPB_WallG) != undefined then hit = true
		)
	hit
)
-- the level end of a stair rail (past its last nosing, direction dv): short and simple - where a wall runs beside the
-- rail and ends there (the corner of a stair well, of a lift shaft), the rail stops 4 cm past the corner (its post
-- plate there), never on along the landing; with no wall beside it, 25 cm at most
fn itqpbExtLen p dv z =
(
	-- a wall ahead: the end stops 10 cm short of it (its post plate clear of the wall)
	local s0, ahead = 0.25, q0
	for s0 = 0.01 to 0.25 by 0.01 while ahead > 0.249 do
	(
		q0 = p + dv * s0
		if ITQPB_WallG.count > 0 and (itqpbWallSpan [q0.x, q0.y] (z + 0.5) ITQPB_WallG) != undefined then ahead = amax #(0.0, s0 - 0.10)
	)
	if ahead < 0.249 then return ahead
	if ITQPB_WallG.count == 0 or not (itqpbBeside p dv (z + 0.5)) then return 0.25
	local s = 0.0, we = undefined
	while we == undefined and s < 0.25 do (s += 0.01; if not (itqpbBeside (p + dv * s) dv (z + 0.5)) then we = s)
	if we == undefined then 0.25 else amin #(0.25, amax #(0.0, we - 0.01) + 0.04)
)
-- a point on a rail path at distance s along it (plan), and the plan direction there
fn itqpbPathAt pts acc s =
(
	local i
	for i = 1 to pts.count - 1 where s <= acc[i + 1] + 1e-6 and (acc[i + 1] - acc[i]) > 1e-6 do
		return #(pts[i] + (pts[i + 1] - pts[i]) * ((s - acc[i]) / (acc[i + 1] - acc[i])), itqpbU2 (pts[i + 1] - pts[i]))
	#(pts[pts.count], itqpbU2 (pts[pts.count] - pts[pts.count - 1]))
)
-- a flat iron bar along a curve given in the plane of a rail: uv = #([s, v], ...) - s along the path, v over it
fn itqpbUVCurve pts acc zs uv w =
(
	local k, a, b, pa, pb
	for k = 1 to uv.count - 1 do
	(
		pa = itqpbPathAt pts acc uv[k].x; pb = itqpbPathAt pts acc uv[k + 1].x
		a = [pa[1].x, pa[1].y, (itqpbPathZ acc zs uv[k].x) + uv[k].y]; b = [pb[1].x, pb[1].y, (itqpbPathZ acc zs uv[k + 1].x) + uv[k + 1].y]
		local dv = itqpbU2 (pa[2] + pb[2])
		itqpbBar a b w 0.016 [-dv.y, dv.x, 0] 11
	)
)
-- a scroll (spiral) in [s, v]: centre c, outer radius r0, turns, start angle a0 (deg), sense sg
fn itqpbSpiralUV c r0 turns a0 sg =
(
	local o = #(), n = (24 * turns) as integer, t, a, r
	for k = 0 to n do (t = 1.0 * k / n; a = a0 + sg * 360.0 * turns * t; r = r0 * (1.0 - 0.72 * t); append o [c.x + r * (cos a), c.y + r * (sin a)])
	o
)
fn itqpbBezUV p0 p1 p2 p3 n =
(
	local o = #(), k, t, u
	for k = 0 to n do (t = 1.0 * k / n; u = 1.0 - t; append o (p0 * (u * u * u) + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + p3 * (t * t * t)))
	o
)
-- the scrollwork of a stair rail (after classic staircases): panels between plain pickets, each an S of two
-- scrolls - one curling at its foot, one under the rail - joined by a flowing curve with a collar at its middle,
-- small C-scrolls filling the free corners; the panels alternate (mirrored) so the S-curves run as a wave
fn itqpbMU s0 W mir u = if mir then s0 + W - u else s0 + u
fn itqpbScrollInfill pts acc zs L lo ht =
(
	local vb = lo + 0.07, vt = ht - 0.13, H = vt - vb, k, j, brk = #(0.0)
	if H < 0.25 then return false
	-- the panels fill each straight / smooth run on its own (a sharp turn of the rail is a panel end)
	for j = 2 to pts.count - 1 do
	(
		local d1 = itqpbU2 (pts[j] - pts[j - 1]), d2 = itqpbU2 (pts[j + 1] - pts[j])
		if (acos (amin #(1.0, amax #(-1.0, d1.x * d2.x + d1.y * d2.y)))) > 30.0 then append brk acc[j]
	)
	append brk L
	for j = 1 to brk.count - 1 do
	(
		local sa = brk[j], Lr = brk[j + 1] - brk[j]
		if Lr < 0.12 then continue
		local n = amax #(1, (floor (Lr / 0.46 + 0.5)) as integer), W = Lr / n
		for k = 0 to n do
		(
			local s = sa + k * W, pa = itqpbPathAt pts acc (amin #(L - 0.001, amax #(0.001, s))), z = itqpbPathZ acc zs s
			itqpbBar [pa[1].x, pa[1].y, z + lo + 0.05] [pa[1].x, pa[1].y, z + ht - 0.12] 0.016 0.016 [-pa[2].y, pa[2].x, 0] 11
		)
		if W < 0.20 then continue
		-- (as the user set it) the scrollwork is welded: every scroll touches the bar or the rail beside it and is held
		-- there by a collar - nothing floats in the panel. The big S has its lower coil on the picket on one side and its
		-- upper coil on the picket on the other side (one collar each, one in its middle); the small coils sit in the
		-- corners, touching the picket and the top / bottom bar (a collar on each)
		local vBb = lo + 0.05, vTb = ht - 0.12, cg = 0.012
		for k = 0 to n - 1 do
		(
			local s0 = sa + k * W, mir = (mod k 2) == 1, r0 = amin #(0.24 * W, 0.17 * H)
			local spL = itqpbSpiralUV [0.28 * W, vb + 0.30 * H] r0 1.15 90.0 1.0, spU = itqpbSpiralUV [0.72 * W, vb + 0.70 * H] r0 1.15 270.0 1.0
			local cs1 = itqpbSpiralUV [0.13 * W, vt - 0.14 * H] (r0 * 0.45) 0.9 0.0 1.0
			local cs2 = itqpbSpiralUV [0.87 * W, vb + 0.14 * H] (r0 * 0.45) 0.9 180.0 1.0
			local mnU = 1e9, mxU = -1e9, mxV = -1e9, mnV = 1e9, q, dsh, cL0, cU0, c1a, c1b, c2a, c2b
			-- the lower coil onto the left picket, the upper coil onto the right picket
			for q in spL do if q.x < mnU then (mnU = q.x; cL0 = q)
			dsh = [cg - mnU, 0]; spL = for q in spL collect q + dsh; cL0 += dsh
			for q in spU do if q.x > mxU then (mxU = q.x; cU0 = q)
			dsh = [W - cg - mxU, 0]; spU = for q in spU collect q + dsh; cU0 += dsh
			-- the small coils into their corners (picket and bar)
			mnU = 1e9; mxV = -1e9
			for q in cs1 do (if q.x < mnU then (mnU = q.x; c1a = q); if q.y > mxV then (mxV = q.y; c1b = q))
			dsh = [cg - mnU, vTb - cg - mxV]; cs1 = for q in cs1 collect q + dsh; c1a += dsh; c1b += dsh
			mxU = -1e9; mnV = 1e9
			for q in cs2 do (if q.x > mxU then (mxU = q.x; c2a = q); if q.y < mnV then (mnV = q.y; c2b = q))
			dsh = [W - cg - mxU, vBb + cg - mnV]; cs2 = for q in cs2 collect q + dsh; c2a += dsh; c2b += dsh
			-- the S between the two coils, from where each coil starts
			local P0 = spL[1], P3 = spU[1]
			local cv = itqpbBezUV P0 (P0 + [0.30 * W, 0.0]) (P3 - [0.30 * W, 0.0]) P3 14
			for crv in #(spL, spU, cv, cs1, cs2) do
			(
				local uv = for q in crv collect [itqpbMU s0 W mir q.x, q.y]
				itqpbUVCurve pts acc zs uv 0.012
			)
			-- collars: in the middle of the S, and at every touch (on a picket: along it; on a bar: along the bar)
			local m = cv[8], sm = itqpbMU s0 W mir m.x, pm = itqpbPathAt pts acc sm, zm = (itqpbPathZ acc zs sm) + m.y
			itqpbBar [pm[1].x, pm[1].y, zm - 0.022] [pm[1].x, pm[1].y, zm + 0.022] 0.034 0.026 [-pm[2].y, pm[2].x, 0] 11
			for tp in #(#(cL0, 0.0), #(cU0, W), #(c1a, 0.0), #(c2a, W)) do
			(
				local su = itqpbMU s0 W mir tp[2], pp = itqpbPathAt pts acc (amin #(L - 0.001, amax #(0.001, su))), zz = (itqpbPathZ acc zs su) + tp[1].y
				itqpbBar [pp[1].x, pp[1].y, zz - 0.02] [pp[1].x, pp[1].y, zz + 0.02] 0.03 0.026 [-pp[2].y, pp[2].x, 0] 11
			)
			for tp in #(#(c1b, vTb), #(c2b, vBb)) do
			(
				local su = itqpbMU s0 W mir tp[1].x, ua = amin #(L - 0.001, amax #(0.001, su - 0.02)), ub = amin #(L - 0.001, amax #(0.001, su + 0.02))
				local pa = itqpbPathAt pts acc ua, pb = itqpbPathAt pts acc ub
				itqpbBar [pa[1].x, pa[1].y, (itqpbPathZ acc zs ua) + tp[2]] [pb[1].x, pb[1].y, (itqpbPathZ acc zs ub) + tp[2]] 0.03 0.026 [-pa[2].y, pa[2].x, 0] 11
			)
		)
	)
	true
)
-- the grand newel of a stair (its start and its end): a broad square plinth and base, a tall turned shaft of
-- sixteen facets tapering up, a collar, a necking and a large ball finial - broader and richer than the standards
fn itqpbGrandNewel c z h =
(
	local k, du = itqpbU2 ITQPB_PDir, dv2
	if (length du) < 0.5 then du = [1, 0]
	dv2 = [-du.y, du.x]
	fn sq c du dv2 a za zb = (local p1 = c - du * a - dv2 * a, p2 = c + du * a - dv2 * a, p3 = c + du * a + dv2 * a, p4 = c - du * a + dv2 * a; itqpbPrism4 [p1.x, p1.y, 0] [p2.x, p2.y, 0] [p3.x, p3.y, 0] [p4.x, p4.y, 0] za zb 11)
	sq c du dv2 0.09 z (z + 0.035)
	sq c du dv2 0.078 (z + 0.035) (z + 0.17)
	sq c du dv2 0.086 (z + 0.17) (z + 0.19)
	local zs0 = z + 0.19, hh = amax #(0.5, h - 0.19)
	itqpbLathe [c.x, c.y] zs0 #([0.072, 0.0], [0.077, 0.03], [0.062, 0.06], [0.058, 0.10], [0.044, hh - 0.11], [0.064, hh - 0.09], [0.064, hh - 0.05], [0.036, hh - 0.02], [0.036, hh + 0.01], [0.062, hh + 0.05], [0.07, hh + 0.10], [0.056, hh + 0.15], [0.0, hh + 0.18]) 11 16
)
-- a post's base plate (13 cm, with 1.5 cm to spare) inside a wall
fn itqpbPlateInWall c z =
(
	if ITQPB_WallG.count == 0 then return false
	local k
	for k in #([0, 0], [-0.08, -0.08], [0.08, -0.08], [0.08, 0.08], [-0.08, 0.08], [0, 0.08], [0, -0.08], [0.08, 0], [-0.08, 0]) do
		if (itqpbWallSpan [c.x + k.x, c.y + k.y] (z + 0.3) ITQPB_WallG) != undefined then return true
	false
)
fn itqpbIronPathZ pts0 zs0 ht glass:false =
(
	local L0 = 0.0, i, acc = #(0.0), zs = #(), pts = #(), L, a, b, za, zb, dv, nv, n, k, s, t, pos, zz, d1, d2, ang, sp = 0.12, lo, rise = 0.0
	for i = 1 to pts0.count - 1 do (L0 += distance pts0[i] pts0[i + 1]; rise = amax #(rise, abs (zs0[i + 1] - zs0[i])))
	if L0 < 0.05 then return false
	-- (a level rail that carries on from a stair - a gallery at its top - is drawn as the stair's balustrade: the same
	-- scrollwork and handrail, a grand newel at its free end, no heads on the posts between)
	local stairSty = abs rise > 0.05
	if not stairSty then
		for q in ITQPB_SlopeEnds where abs (q.z - zs0[1]) < 0.05 and ((distance [q.x, q.y] pts0[1]) < 0.35 or (distance [q.x, q.y] pts0[pts0.count]) < 0.35) do stairSty = true
	for i = 1 to pts0.count do (append pts pts0[i]; append zs zs0[i])
	-- a level rail drawn at the top of a parapet stands on the parapet's coping
	if abs rise <= 0.05 then
	(
		if ITQPB_Seats == undefined then itqpbSeatsBuild()
		local onP = false, mp = (pts[1] + pts[2]) / 2.0
		for p in ITQPB_Polys where not onP and p[6] and matchPattern p[1] pattern:"*ITQ*PARAPET*" and abs (p[2] + p[3] - zs[1]) < 0.01 do
			if itqpbInRing mp (for q in p[4] collect [q.x, q.y]) then onP = true
		if onP then for i = 1 to zs.count do zs[i] += 0.05
	)
	local meetA = undefined, meetB = undefined
	if abs rise > 0.05 then
	(
		-- a short level end only where the rail arrives sloping (a rail that ends level on a landing / a floor
		-- stops there, at its post)
		local d0 = itqpbU2 (pts0[2] - pts0[1]), dn = itqpbU2 (pts0[pts0.count] - pts0[pts0.count - 1]), nn = zs0.count
		-- (a rail whose foot stands on a step - a newel post on the first step - has no level end: it ends at its post)
		local onStep = false
		if ITQPB_Seats == undefined then itqpbSeatsBuild()
		for t in ITQPB_Seats where not t[3] and abs (t[2] - zs0[1]) < 0.02 and t[2] > ITQPB_GZ + 0.05 and (itqpbInRing pts0[1] t[1]) do onStep = true
		-- a sloped rail that arrives where another rail starts / ends (a stair rail meeting the level rail of its
		-- gallery): no level end - it runs on to that point and the two rails share one post there
		for q7 in ITQPB_LevelEnds do
		(
			if (distance [q7.x, q7.y] pts0[1]) < 0.30 and abs (q7.z - zs0[1]) < 0.05 then meetA = q7
			if (distance [q7.x, q7.y] pts0[pts0.count]) < 0.30 and abs (q7.z - zs0[nn]) < 0.05 then meetB = q7
		)
		if meetA != undefined then (pts[1] = [meetA.x, meetA.y]; onStep = true)
		if meetB != undefined then pts[pts.count] = [meetB.x, meetB.y]
		if abs (zs0[2] - zs0[1]) > 0.02 and not onStep then
		(
			local ea = itqpbExtLen pts0[1] (-d0) zs0[1]
			if ea > 0.005 then (insertItem (pts0[1] - d0 * ea) pts 1; insertItem zs[1] zs 1)
		)
		if abs (zs0[nn] - zs0[nn - 1]) > 0.02 and meetB == undefined then
		(
			local eb = itqpbExtLen pts0[pts0.count] dn zs0[nn]
			if eb > 0.005 then (append pts (pts0[pts0.count] + dn * eb); append zs zs[zs.count])
		)
	)
	-- the end posts are placed first and the rail runs exactly to them (an end post never stands apart from its
	-- rail): each sits fully on the surface it reaches (in the middle of its tread on a stair) with its plate clear
	-- of the walls (3 cm); an end that meets another rail keeps that point (one shared post there)
	(
		local zA = zs[1], zB = zs[zs.count], mn = amin zs, e5
		if abs rise > 0.05 and zA <= mn + 0.01 then zA = itqpbFloorUnder pts[1] zA
		if abs rise > 0.05 and zB <= mn + 0.01 then zB = itqpbFloorUnder pts[pts.count] zB
		for e5 in #(#(1, 2, zA, meetA), #(pts.count, pts.count - 1, zB, meetB)) where e5[4] == undefined do
		(
			local ii = e5[1], dv5 = itqpbU2 (pts[e5[2]] - pts[ii]), zz5 = e5[3]
			ITQPB_PDir = dv5
			local pp = itqpbSeat pts[ii] zz5 dv5
			if not (itqpbSeated pp zz5) then
			(
				local bq = undefined, bd = 1.0, dq, dd2, q6
				for dq in #([1, 0], [-1, 0], [0, 1], [0, -1], [0.7071, 0.7071], [-0.7071, 0.7071], [0.7071, -0.7071], [-0.7071, -0.7071]) do
					for dd2 = 0.01 to 0.10 by 0.01 while bq == undefined or dd2 < bd do
					(
						q6 = pp + dq * dd2
						if (itqpbSeated q6 zz5) and dd2 < bd then (bq = q6; bd = dd2)
					)
				if bq != undefined then pp = bq
			)
			if abs rise > 0.05 then pp = itqpbTreadCentre pp zz5
			-- its plate clear of the walls: the first place back along the rail where it is clear and still whole on
			-- its tread / floor (none within 40 cm: it stays)
			if itqpbPlateInWall pp zz5 then
			(
				local sb, p0 = pp, got = undefined
				for sb = 0.01 to 0.40 by 0.01 while got == undefined do
				(
					local q8 = p0 + dv5 * sb
					if not (itqpbPlateInWall q8 zz5) and (itqpbSeated q8 zz5) then got = q8
				)
				if got != undefined then pp = got
			)
			pts[ii] = pp
		)
	)
	acc = #(0.0)
	for i = 1 to pts.count - 1 do append acc (acc[i] + distance pts[i] pts[i + 1])
	L = acc[acc.count]
	-- lower rails sit higher over a slope (the nosings come close to the line)
	lo = if abs rise > 0.05 then 0.10 else 0.05
	for i = 1 to pts.count - 1 do
	(
		a = pts[i]; b = pts[i + 1]; za = zs[i]; zb = zs[i + 1]
		if (distance a b) < 0.005 then continue
		dv = itqpbU2 (b - a); nv = [-dv.y, dv.x, 0]
		if stairSty then
		(
			-- a stair: a broad moulded handrail over a scrollwork panel held between a top bar and a double base bar
			itqpbBar [a.x, a.y, za + lo] [b.x, b.y, zb + lo] 0.03 0.022 nv 11
			itqpbBar [a.x, a.y, za + lo + 0.05] [b.x, b.y, zb + lo + 0.05] 0.018 0.018 nv 11
			itqpbBar [a.x, a.y, za + ht - 0.12] [b.x, b.y, zb + ht - 0.12] 0.018 0.018 nv 11
			itqpbBeam [a.x, a.y, za + ht - 0.075] [b.x, b.y, zb + ht - 0.075] 0.05 0.03 11
			itqpbBeam [a.x, a.y, za + ht - 0.045] [b.x, b.y, zb + ht - 0.045] 0.08 0.05 11
		)
		else
		(
			itqpbBar [a.x, a.y, za + lo] [b.x, b.y, zb + lo] 0.035 0.02 nv 11
			itqpbBar [a.x, a.y, za + lo + 0.12] [b.x, b.y, zb + lo + 0.12] 0.02 0.02 nv 11
			itqpbBar [a.x, a.y, za + ht - 0.15] [b.x, b.y, zb + ht - 0.15] 0.02 0.02 nv 11
			itqpbBeam [a.x, a.y, za + ht - 0.035] [b.x, b.y, zb + ht - 0.035] 0.06 0.045 11
		)
		-- ITQ-RAIL-G: clear glass held in the ironwork (nothing falls through)
		if glass then
			for sd in #(-1, 1) do
			(
				local o = nv * (0.006 * sd)
				itqpbQuad ([a.x, a.y, za + lo + 0.02] + o) ([b.x, b.y, zb + lo + 0.02] + o) ([b.x, b.y, zb + ht - 0.05] + o) ([a.x, a.y, za + ht - 0.05] + o) 5 (nv * sd)
			)
	)
	if stairSty then itqpbScrollInfill pts acc zs L lo ht
	else
	(
		n = (amax #(2, (floor (L / sp + 0.5)) as integer))
		for k = 0 to n do
		(
			s = k * L / n
			for i = 1 to pts.count - 1 where s >= acc[i] - 1e-6 and s <= acc[i + 1] + 1e-6 and (acc[i + 1] - acc[i]) > 0.005 do
			(
				t = (s - acc[i]) / (amax #(1e-6, acc[i + 1] - acc[i]))
				pos = pts[i] + (pts[i + 1] - pts[i]) * t
				dv = itqpbU2 (pts[i + 1] - pts[i]); nv = [-dv.y, dv.x, 0]
				zz = itqpbPathZ acc zs s
				itqpbBar [pos.x, pos.y, zz + lo] [pos.x, pos.y, zz + ht - 0.04] 0.014 0.014 nv 11
				-- rings only inside one straight piece of the path (never across a bend or past an end)
				if k < n and (mod k 2) == 0 and (s + L / n) <= acc[i + 1] + 1e-6 then
				(
					local hs = L / n / 2.0, pm = pos + dv * hs, zm = itqpbPathZ acc zs (s + hs)
					itqpbIronRing [pm.x, pm.y, zm + lo + 0.06] dv (amin #(0.05, hs * 0.95)) 11
					itqpbIronRing [pm.x, pm.y, zm + ht - 0.095] dv (amin #(0.045, hs * 0.95)) 11
					itqpbBar [pos.x, pos.y, zz + ht * 0.5 - 0.03] [pos.x, pos.y, zz + ht * 0.5 + 0.03] 0.03 0.03 nv 11
				)
				exit
			)
		)
	)
	-- standards: a level rail is fixed to the floor at equal spacing (a sloped one gets them from the drawing:
	-- circles on ITQ-RAILPOST, standing on the steps)
	if abs rise <= 0.05 then
	(
		local m = (ceil (L / 1.2)) as integer
		for k = 1 to m - 1 do
		(
			s = L * k / m
			for i = 1 to pts.count - 1 where s >= acc[i] - 1e-6 and s <= acc[i + 1] + 1e-6 do
			(
				t = (s - acc[i]) / (amax #(1e-6, acc[i + 1] - acc[i]))
				pos = pts[i] + (pts[i + 1] - pts[i]) * t
				ITQPB_PDir = itqpbU2 (pts[i + 1] - pts[i])
				if not (itqpbSeated pos zs[i]) then
				(
					local nv2 = itqpbU2 (pts[i + 1] - pts[i]), pq = pos
					nv2 = [-nv2.y, nv2.x]
					for sd in #(1, -1) where not (itqpbSeated pq zs[i]) do pq = itqpbSeat pos zs[i] (nv2 * sd)
					if (distance pq pos) <= 0.05 then pos = pq
				)
				local dupS = false
				for q5 in ITQPB_PostAt where (distance [q5.x, q5.y] pos) < 0.30 and abs (q5.z - zs[i]) < 0.40 do dupS = true
				-- (no plain standard near the end of any rail: the post where two rails meet is one post, with its head)
				for q5 in ITQPB_RailEnds where (distance [q5.x, q5.y] pos) < 0.35 and abs (q5.z - zs[i]) < 0.40 do dupS = true
				if not dupS then (append ITQPB_PostAt [pos.x, pos.y, zs[i]]; append ITQPB_PostDir ITQPB_PDir; itqpbStanchion pos zs[i] (ht - 0.035))
				exit
			)
		)
	)
	-- posts: at the ends and at every bend; an end post stands on the level it reaches
	for i = 1 to pts.count do
	(
		zz = zs[i]
		local post = i == 1 or i == pts.count
		if not post then
		(
			d1 = itqpbU2 (pts[i] - pts[i - 1]); d2 = itqpbU2 (pts[i + 1] - pts[i])
			ang = acos (amin #(1.0, amax #(-1.0, d1.x * d2.x + d1.y * d2.y)))
			post = ang > 30.0
		)
		-- the lower end of a sloped rail stands on the floor, one riser under the first nosing
		if post and abs rise > 0.05 and (i == 1 or i == pts.count) and zz <= (amin zs) + 0.01 then zz = itqpbFloorUnder pts[i] zz
		-- one post per place: a post where another one already stands is not doubled
		if post then for q5 in ITQPB_PostAt where (distance [q5.x, q5.y] pts[i]) < 0.30 and abs (q5.z - zz) < 0.40 do post = false
		-- (where a stair rail ends on this level rail, the post there is the stair's grand newel: not drawn here)
		if post and abs rise <= 0.05 then for q5 in ITQPB_SlopeEnds where (distance [q5.x, q5.y] pts[i]) < 0.35 and abs (q5.z - zs[i]) < 0.05 do post = false
		if post then
		(
			-- a post at a bend stands with its whole plate on its landing / tread: it moves along the level run of
			-- the rail (the rail still passes over it) until it does
			local pp = pts[i]
			-- the plate square to the rail there (at a turn: square to the mean of the two directions)
			ITQPB_PDir = if i == 1 then itqpbU2 (pts[2] - pts[1]) else if i == pts.count then itqpbU2 (pts[i] - pts[i - 1]) else itqpbU2 ((itqpbU2 (pts[i] - pts[i - 1])) + (itqpbU2 (pts[i + 1] - pts[i])))
			-- a turn of the rail over a landing / a tread lower than the rail line there: the post stands on it
			-- (at a turn the plate may stand square to the mean direction or to either leg: the one that seats it)
			local dirs5 = if i > 1 and i < pts.count then #(ITQPB_PDir, itqpbU2 (pts[i] - pts[i - 1]), itqpbU2 (pts[i + 1] - pts[i])) else #(ITQPB_PDir)
			if i > 1 and i < pts.count and not (itqpbSeatAny pp zz dirs5) then
			(
				local zf = itqpbFloorUnder pp zz
				if zf < zz - 0.005 and (itqpbSeatAny pp zf dirs5) then zz = zf
			)
			if i > 1 and i < pts.count and not (itqpbSeated pp zz) then
			(
				local j
				for j in #(i - 1, i + 1) where not (itqpbSeated pp zz) and abs (zs[j] - zs[i]) < 0.02 do
					pp = itqpbSeat pts[i] zz (itqpbU2 (pts[j] - pts[i]))
			)
			-- still not whole on its landing: the nearest place (within 10 cm) where it is (the end posts are placed
			-- already, with the rail run to them)
			if i > 1 and i < pts.count and not (itqpbSeated pp zz) then
			(
				local bq = undefined, bd = 1.0, dq, dd2, q6
				for dq in #([1, 0], [-1, 0], [0, 1], [0, -1], [0.7071, 0.7071], [-0.7071, 0.7071], [0.7071, -0.7071], [-0.7071, -0.7071]) do
					for dd2 = 0.01 to 0.10 by 0.01 while bq == undefined or dd2 < bd do
					(
						q6 = pp + dq * dd2
						if (itqpbSeated q6 zz) and dd2 < bd then (bq = q6; bd = dd2)
					)
				if bq != undefined then pp = bq
			)
			if abs rise > 0.05 and i > 1 and i < pts.count then pp = itqpbTreadCentre pp zz
			append ITQPB_PostAt [pp.x, pp.y, zz]; append ITQPB_PostDir ITQPB_PDir
			-- (a stair rail: a post with a head only at its start and its end - a grand newel, broader and richer than
			-- the rest; at a turn of a stair rail a plain standard)
			if stairSty and (i == 1 or i == pts.count) then itqpbGrandNewel pp zz (zs[i] + ht - zz)
			else if stairSty then itqpbStanchion pp zz (amax #(0.3, zs[i] + ht - 0.075 - zz))
			else
			(
				itqpbStanchion pp zz 0.0
				itqpbPrism4 [pp.x - 0.03, pp.y - 0.03, 0] [pp.x + 0.03, pp.y - 0.03, 0] [pp.x + 0.03, pp.y + 0.03, 0] [pp.x - 0.03, pp.y + 0.03, 0] zz (zs[i] + ht + 0.04) 11
				itqpbLathe pp (zs[i] + ht + 0.04) #([0.02, 0.0], [0.035, 0.03], [0.038, 0.05], [0.028, 0.08], [0.0, 0.095]) 11 10
			)
		)
	)
	true
)
fn itqpbIronPath pts0 z0 rise ht glass:false =
(
	local L0 = 0.0, i, acc0 = #(0.0), zz0 = #()
	for i = 1 to pts0.count - 1 do (L0 += distance pts0[i] pts0[i + 1]; append acc0 L0)
	if L0 < 0.05 then return false
	for i = 1 to pts0.count do append zz0 (z0 + rise * acc0[i] / L0)
	itqpbIronPathZ pts0 zz0 ht glass:glass
)
-- classic privacy screen between two balconies: from its first point (at the wall, full height ht) its top falls in
-- a quarter circle to the height hEnd at its end; a black frame, pickets and rings, frosted glass between them
fn itqpbScreen pts z0 ht hEnd gm:12 =
(
	local a = pts[1], b = pts[pts.count], L = distance a b, dv, nv, n, k, j, s0, s1, t0, t1, p, r = 0.065, m, zc, nsg = 16
	if L < 0.1 then return false
	if hEnd <= 0.05 or hEnd > ht then hEnd = ht
	dv = itqpbU2 (b - a); nv = [-dv.y, dv.x, 0]
	fn topAt s L z0 ht hEnd = z0 + hEnd + (ht - hEnd) * (sqrt (amax #(0.0, 1.0 - (s / L) * (s / L))))
	-- frame: bottom bar, the post at the wall, the end post, the curved top
	itqpbBar [a.x, a.y, z0 + 0.03] [b.x, b.y, z0 + 0.03] 0.05 0.04 nv 11
	itqpbBar [a.x, a.y, z0] [a.x, a.y, z0 + ht] 0.05 0.05 nv 11
	itqpbBar [b.x, b.y, z0] [b.x, b.y, z0 + hEnd] 0.05 0.05 nv 11
	ITQPB_PDir = [dv.x, dv.y]
	itqpbStanchion a z0 0.0; itqpbStanchion b z0 0.0
	for k = 0 to nsg - 1 do
	(
		s0 = L * k / nsg; s1 = L * (k + 1) / nsg
		t0 = topAt s0 L z0 ht hEnd; t1 = topAt s1 L z0 ht hEnd
		itqpbBar [a.x + dv.x * s0, a.y + dv.y * s0, t0] [a.x + dv.x * s1, a.y + dv.y * s1, t1] 0.045 0.045 nv 11
		-- frosted glass (both faces), set in the middle of the frame
		for sd in #(-1, 1) do
		(
			local o = nv * (0.004 * sd)
			itqpbQuad ([a.x + dv.x * s0, a.y + dv.y * s0, z0 + 0.05] + o) ([a.x + dv.x * s1, a.y + dv.y * s1, z0 + 0.05] + o) ([a.x + dv.x * s1, a.y + dv.y * s1, t1 - 0.02] + o) ([a.x + dv.x * s0, a.y + dv.y * s0, t0 - 0.02] + o) gm (nv * sd)
		)
	)
	-- pickets every 15 cm up to the curve, on both faces of the glass
	n = (amax #(2, (floor (L / 0.15 + 0.5)) as integer))
	for k = 1 to n - 1 do
	(
		s0 = L * k / n; p = a + dv * s0; t0 = topAt s0 L z0 ht hEnd
		for sd in #(-1, 1) do itqpbBar ([p.x, p.y, z0 + 0.05] + nv * (0.02 * sd)) ([p.x, p.y, t0 - 0.02] + nv * (0.02 * sd)) 0.014 0.014 nv 11
	)
	-- a lattice of rings on both faces, only where it fits under the curve
	n = (amax #(1, (floor (L / (2 * r + 0.03))) as integer)); m = (amax #(1, (floor ((ht - 0.10) / (2 * r + 0.03))) as integer))
	for k = 0 to n - 1 do
		for j = 0 to m - 1 do
		(
			s0 = L * (k + 0.5) / n; zc = z0 + 0.06 + (ht - 0.10) * (j + 0.5) / m
			if zc + r + 0.03 < (topAt s0 L z0 ht hEnd) then
			(
				p = a + dv * s0
				for sd in #(-1, 1) do itqpbIronRing ([p.x, p.y, zc] + nv * (0.02 * sd)) dv r 11
			)
		)
	true
)
-- face frames of a rectangle (inset d): #(#(fa, fb, outward normal)...) in plan
fn itqpbFaces x0 y0 x1 y1 d =
	#(#([x0 + d, y0 + d], [x1 - d, y0 + d], [0, -1, 0]), #([x1 - d, y0 + d], [x1 - d, y1 - d], [1, 0, 0]), #([x1 - d, y1 - d], [x0 + d, y1 - d], [0, 1, 0]), #([x0 + d, y1 - d], [x0 + d, y0 + d], [-1, 0, 0]))
-- classic square column (Corinthian order) on a pier, kept to the pier's plan size: a panelled pedestal, an Attic
-- base, a fluted marble shaft with cabled flutes in its lower third, an astragal of beads, and a carved capital:
-- two rows of curling acanthus leaves, spiral volutes at the corners, a fleuron on each face, a moulded abacus
-- the dress of every column and pilaster inside the house: one simple, quiet classic order for all of them - a base
-- (plinth and a small step), a plain shaft with one raised panel, a capital of a necking, a plain frieze and a two-step
-- cornice. No fluting, rosettes, leaves or volutes indoors
-- a neo-classic facade column (outside the entrances): plain and quiet. A base (plinth, two steps) at its foot, a
-- plain shaft with one flat panel on each face, a capital of a few broad mouldings (neck, plain frieze, cornice and
-- abacus) at its top - or, where the column goes on up past a floor, a plain belt at the floor line. The base and
-- the capital grow out by g4 (per side: x-, y-, x+, y+; up to 10 cm - cut short by a window or a balcony beside)
fn itqpbNeoBx xa ya xb yb za zb mid = itqpbPrism4 [xa, ya, 0] [xb, ya, 0] [xb, yb, 0] [xa, yb, 0] za zb mid
fn itqpbNeoGr r4 g4 f = #(r4[1] - g4[1] * f, r4[2] - g4[2] * f, r4[3] + g4[3] * f, r4[4] + g4[4] * f)
fn itqpbPierNeo r4 z0 ht base:true cap:true band:false g4:#(0.10, 0.10, 0.10, 0.10) pedG:undefined =
(
	local x0 = r4[1], y0 = r4[2], x1 = r4[3], y1 = r4[4], zt = z0 + ht, zb = z0, zc = zt, r, fc, fa, fb, nn, wdt
	-- (as the user set it) a column standing on the ground has a pedestal - a seat - as high as the plinth of the
	-- building and standing out of it: the plinth stops on each side of it
	if base and ht > 1.0 and z0 < ITQPB_GZ + 0.05 and ITQPB_PlinthTop > z0 + 0.2 then
	(
		local gp = if pedG != undefined then pedG else g4
		r = itqpbNeoGr r4 gp 1.0; itqpbNeoBx r[1] r[2] r[3] r[4] z0 (ITQPB_PlinthTop - 0.02) 4
		r = itqpbNeoGr r4 gp 1.15; itqpbNeoBx (r[1] - 0.0) r[2] r[3] r[4] (ITQPB_PlinthTop - 0.02) (ITQPB_PlinthTop + 0.04) 4
		z0 = ITQPB_PlinthTop + 0.04; ht = zt - z0; zb = z0
	)
	if base and ht > 1.0 then
	(
		r = itqpbNeoGr r4 g4 1.0; itqpbNeoBx r[1] r[2] r[3] r[4] z0 (z0 + 0.26) 8
		r = itqpbNeoGr r4 g4 0.6; itqpbNeoBx r[1] r[2] r[3] r[4] (z0 + 0.26) (z0 + 0.32) 8
		r = itqpbNeoGr r4 g4 0.3; itqpbNeoBx r[1] r[2] r[3] r[4] (z0 + 0.32) (z0 + 0.36) 8
		zb = z0 + 0.36
	)
	if cap and ht > 1.0 then
	(
		zc = zt - 0.40
		r = itqpbNeoGr r4 g4 0.2; itqpbNeoBx r[1] r[2] r[3] r[4] zc (zc + 0.04) 8
		itqpbNeoBx x0 y0 x1 y1 (zc + 0.04) (zc + 0.18) 9
		r = itqpbNeoGr r4 g4 0.35; itqpbNeoBx r[1] r[2] r[3] r[4] (zc + 0.18) (zc + 0.23) 8
		r = itqpbNeoGr r4 g4 0.7; itqpbNeoBx r[1] r[2] r[3] r[4] (zc + 0.23) (zc + 0.31) 8
		r = itqpbNeoGr r4 g4 1.0; itqpbNeoBx r[1] r[2] r[3] r[4] (zc + 0.31) zt 8
		zc = zc + 0.04
	)
	else if band and ht > 1.0 then
	(
		zc = zt - 0.14
		r = itqpbNeoGr r4 g4 0.3; itqpbNeoBx r[1] r[2] r[3] r[4] zc (zc + 0.05) 8
		r = itqpbNeoGr r4 g4 0.45; itqpbNeoBx r[1] r[2] r[3] r[4] (zc + 0.05) zt 8
	)
	itqpbNeoBx x0 y0 x1 y1 zb zc 9
	-- one flat panel on each face of the shaft, 1.2 cm proud (the faces against the wall are hidden in it)
	if zc - zb > 1.0 then
		for fc in (itqpbFaces x0 y0 x1 y1 0.0) do
		(
			fa = fc[1]; fb = fc[2]; nn = fc[3]; wdt = distance fa fb
			if wdt < 0.22 then continue
			local mc = (fa + fb) / 2.0
			itqpbBar [mc.x + nn.x * 0.006, mc.y + nn.y * 0.006, zb + 0.22] [mc.x + nn.x * 0.006, mc.y + nn.y * 0.006, zc - 0.22] (wdt - 0.14) 0.012 nn 9
		)
	true
)
fn itqpbPierSimple r4 z0 ht =
(
	local x0 = r4[1], y0 = r4[2], x1 = r4[3], y1 = r4[4], zt = z0 + ht
	fn bx xa ya xb yb za zb mid = itqpbPrism4 [xa, ya, 0] [xb, ya, 0] [xb, yb, 0] [xa, yb, 0] za zb mid
	if ht < 0.8 then (bx x0 y0 x1 y1 z0 zt 8; return true)
	bx x0 y0 x1 y1 z0 (z0 + 0.14) 8
	bx (x0 + 0.01) (y0 + 0.01) (x1 - 0.01) (y1 - 0.01) (z0 + 0.14) (z0 + 0.18) 8
	bx (x0 + 0.02) (y0 + 0.02) (x1 - 0.02) (y1 - 0.02) (z0 + 0.18) (zt - 0.22) 9
	-- one raised panel on the shaft
	bx (x0 + 0.014) (y0 + 0.014) (x1 - 0.014) (y1 - 0.014) (z0 + 0.32) (zt - 0.36) 9
	bx (x0 + 0.012) (y0 + 0.012) (x1 - 0.012) (y1 - 0.012) (zt - 0.22) (zt - 0.18) 8
	bx (x0 + 0.02) (y0 + 0.02) (x1 - 0.02) (y1 - 0.02) (zt - 0.18) (zt - 0.08) 9
	bx (x0 + 0.008) (y0 + 0.008) (x1 - 0.008) (y1 - 0.008) (zt - 0.08) (zt - 0.04) 8
	bx x0 y0 x1 y1 (zt - 0.04) zt 8
	true
)
fn itqpbPier r4 z0 ht plain:false =
(
	local x0 = r4[1], y0 = r4[2], x1 = r4[3], y1 = r4[4], cx = (x0 + x1) / 2.0, cy = (y0 + y1) / 2.0, f, k, n, fc, fa, fb, nn, wdt, q, z
	fn bx xa ya xb yb za zb mid = itqpbPrism4 [xa, ya, 0] [xb, ya, 0] [xb, yb, 0] [xa, yb, 0] za zb mid
	local zp = z0 + 0.55, zs = zp + 0.22, zc = z0 + ht - 0.55, ins = 0.035
	-- pedestal: plinth, die with a raised moulded panel and a rosette on every face, cap
	bx x0 y0 x1 y1 z0 (z0 + 0.10) 8
	bx (x0 + 0.015) (y0 + 0.015) (x1 - 0.015) (y1 - 0.015) (z0 + 0.10) (zp - 0.06) 9
	for fc in (itqpbFaces x0 y0 x1 y1 0.015) do
	(
		fa = fc[1]; fb = fc[2]; nn = fc[3]; wdt = distance fa fb
		local qa = fa + (fb - fa) * (0.04 / wdt), qb = fa + (fb - fa) * ((wdt - 0.04) / wdt), o = [nn.x * 0.008, nn.y * 0.008, 0]
		for zz in #(z0 + 0.16, zp - 0.12) do itqpbBar ([qa.x, qa.y, zz] + o) ([qb.x, qb.y, zz] + o) 0.018 0.016 nn 8
		for qq in #(qa, qb) do itqpbBar ([qq.x, qq.y, z0 + 0.16] + o) ([qq.x, qq.y, zp - 0.12] + o) 0.018 0.016 nn 8
		local mc = (fa + fb) / 2.0
		itqpbIronRing ([mc.x, mc.y, (z0 + zp) / 2.0 - 0.02] + o) (itqpbU2 (fb - fa)) (amin #(0.06, wdt * 0.22)) 8
		itqpbIronRing ([mc.x, mc.y, (z0 + zp) / 2.0 - 0.02] + o) (itqpbU2 (fb - fa)) (amin #(0.03, wdt * 0.11)) 8
	)
	bx (x0 + 0.005) (y0 + 0.005) (x1 - 0.005) (y1 - 0.005) (zp - 0.06) (zp - 0.02) 8
	bx x0 y0 x1 y1 (zp - 0.02) zp 8
	-- Attic base: plinth, lower torus, scotia, upper torus (stepped)
	bx (x0 + 0.005) (y0 + 0.005) (x1 - 0.005) (y1 - 0.005) zp (zp + 0.05) 8
	bx (x0 + 0.002) (y0 + 0.002) (x1 - 0.002) (y1 - 0.002) (zp + 0.05) (zp + 0.09) 8
	bx (x0 + 0.022) (y0 + 0.022) (x1 - 0.022) (y1 - 0.022) (zp + 0.09) (zp + 0.13) 8
	bx (x0 + 0.012) (y0 + 0.012) (x1 - 0.012) (y1 - 0.012) (zp + 0.13) (zp + 0.17) 8
	bx (x0 + 0.025) (y0 + 0.025) (x1 - 0.025) (y1 - 0.025) (zp + 0.17) zs 8
	-- shaft: marble core and deep flutes (fillets 22 mm proud), cabled in the lower third
	bx (x0 + ins) (y0 + ins) (x1 - ins) (y1 - ins) zs zc 9
	local zcab = zs + (zc - zs) / 3.0
	for fc in (itqpbFaces x0 y0 x1 y1 ins) do
	(
		fa = fc[1]; fb = fc[2]; nn = fc[3]; wdt = distance fa fb
		n = amax #(4, ((wdt - 0.04) / 0.05) as integer)
		for k = 0 to n do
		(
			q = fa + (fb - fa) * ((0.02 + (wdt - 0.04) * k / n) / wdt)
			itqpbBar [q.x + nn.x * 0.011, q.y + nn.y * 0.011, zs + 0.06] [q.x + nn.x * 0.011, q.y + nn.y * 0.011, zc - 0.06] 0.016 0.022 nn 8
			-- cabling: a rod in each flute of the lower third
			if k < n then
			(
				local q2 = fa + (fb - fa) * ((0.02 + (wdt - 0.04) * (k + 0.5) / n) / wdt)
				itqpbBar [q2.x + nn.x * 0.006, q2.y + nn.y * 0.006, zs + 0.06] [q2.x + nn.x * 0.006, q2.y + nn.y * 0.006, zcab] 0.022 0.012 nn 9
			)
		)
	)
	-- astragal: a band of beads under the capital
	bx (x0 + 0.028) (y0 + 0.028) (x1 - 0.028) (y1 - 0.028) zc (zc + 0.03) 8
	-- a pilaster of a facade (a column of the wall, a few cm proud): a plain capital of solid mouldings - no small
	-- beads or leaves that read from the street as loose blocks
	if plain then
	(
		local zb1p = z0 + ht - 0.09
		bx (x0 + 0.03) (y0 + 0.03) (x1 - 0.03) (y1 - 0.03) (zc + 0.03) (zc + 0.10) 9
		bx (x0 + 0.022) (y0 + 0.022) (x1 - 0.022) (y1 - 0.022) (zc + 0.10) (zc + 0.13) 8
		bx (x0 + 0.03) (y0 + 0.03) (x1 - 0.03) (y1 - 0.03) (zc + 0.13) (zb1p - 0.05) 9
		bx (x0 + 0.018) (y0 + 0.018) (x1 - 0.018) (y1 - 0.018) (zb1p - 0.05) zb1p 8
		bx (x0 + 0.012) (y0 + 0.012) (x1 - 0.012) (y1 - 0.012) zb1p (zb1p + 0.04) 8
		bx x0 y0 x1 y1 (zb1p + 0.04) (z0 + ht) 8
		return true
	)
	-- (a solid rounded bead band, not loose beads: from the street it reads as one moulding)
	bx (x0 + 0.018) (y0 + 0.018) (x1 - 0.018) (y1 - 0.018) (zc + 0.032) (zc + 0.058) 8
	-- capital: bell, two rows of curling acanthus leaves, volutes, fleurons, abacus
	local zb0 = zc + 0.06, zb1 = z0 + ht - 0.09
	bx (x0 + 0.03) (y0 + 0.03) (x1 - 0.03) (y1 - 0.03) zb0 zb1 9
	for fc in (itqpbFaces x0 y0 x1 y1 0.03) do
	(
		fa = fc[1]; fb = fc[2]; nn = fc[3]; wdt = distance fa fb
		local dv = itqpbU2 (fb - fa)
		for rw = 0 to 1 do
		(
			local nL = amax #(3, (wdt / (if rw == 0 then 0.07 else 0.09)) as integer), hL = (if rw == 0 then 0.18 else 0.24), zl = zb0 + (if rw == 0 then 0.0 else 0.06)
			for k = 0 to nL - 1 do
			(
				if rw == 1 and k == 0 then continue
				q = fa + (fb - fa) * (((if rw == 0 then k + 0.5 else k) as float) / nL)
				-- a leaf: a stem rising and curling out at its tip (three segments), two lobes
				local p0 = [q.x, q.y, zl], p1 = [q.x + nn.x * 0.006, q.y + nn.y * 0.006, zl + hL * 0.55], p2 = [q.x + nn.x * 0.016, q.y + nn.y * 0.016, zl + hL * 0.85], p3 = [q.x + nn.x * 0.026, q.y + nn.y * 0.026, zl + hL * 0.78]
				itqpbBar p0 p1 0.034 0.014 nn 8
				itqpbBar p1 p2 0.026 0.014 nn 8
				itqpbBar p2 p3 0.018 0.012 nn 8
				for sd in #(-1, 1) do itqpbBar (p0 + [dv.x * sd * 0.012, dv.y * sd * 0.012, hL * 0.25]) (p1 + [dv.x * sd * 0.02, dv.y * sd * 0.02, 0]) 0.012 0.012 nn 8
			)
		)
		-- fleuron in the middle of the abacus
		local mc = (fa + fb) / 2.0
		itqpbIronRing [mc.x + nn.x * 0.03, mc.y + nn.y * 0.03, zb1 + 0.035] dv 0.026 8
	)
	-- volutes: spirals (three turns of rings) on each corner, on a diagonal stalk
	for c in #([x0 + 0.045, y0 + 0.045], [x1 - 0.045, y0 + 0.045], [x1 - 0.045, y1 - 0.045], [x0 + 0.045, y1 - 0.045]) do
	(
		local dd = itqpbU2 (c - [cx, cy]), dz = [dd.y, -dd.x], cc = [c.x, c.y, zb1 - 0.06]
		itqpbBar [cx + (c.x - cx) * 0.4, cy + (c.y - cy) * 0.4, zb0 + 0.12] cc 0.016 0.016 [dd.x, dd.y, 0] 8
		for rr in #(0.045, 0.030, 0.016) do itqpbIronRing (cc + [dd.x * (0.045 - rr) * 0.5, dd.y * (0.045 - rr) * 0.5, (0.045 - rr) * 0.4]) dz rr 8
	)
	-- abacus: two mouldings, the upper one to the full plan size
	bx (x0 + 0.012) (y0 + 0.012) (x1 - 0.012) (y1 - 0.012) zb1 (zb1 + 0.04) 8
	bx x0 y0 x1 y1 (zb1 + 0.04) (z0 + ht) 8
	true
)
-- a classic column (base, shaft with entasis, capital) or a plain one; centre c, base level z0, height ht, radius r
fn itqpbColumn c z0 ht r classic =
(
	-- a slender round classic column (Corinthian): square plinth, Attic base, fluted shaft with entasis and
	-- cabling in the lower third, beaded astragal, bell with two rows of acanthus leaves, corner volutes,
	-- fleurons, and a square abacus (the plinth and the abacus are the widest parts: side = 2 a)
	local a = r * 1.25, k, n, ang, q, nn, ce = [c.x, c.y, 0]
	if not classic then (itqpbLathe c z0 #([r, 0.0], [r, ht]) 9 16; return true)
	fn sq c a za zb = itqpbPrism4 [c.x - a, c.y - a, 0] [c.x + a, c.y - a, 0] [c.x + a, c.y + a, 0] [c.x - a, c.y + a, 0] za zb 8
	local zs = z0 + 0.10 + r * 0.85, zc = z0 + ht - r * 2.1 - 0.04, zb0, zb1
	-- plinth and Attic base (torus, scotia, torus, fillet)
	sq c a z0 (z0 + 0.10)
	itqpbLathe c (z0 + 0.10) #([r * 1.20, 0.0], [r * 1.24, r * 0.12], [r * 1.20, r * 0.26], [r * 1.06, r * 0.32], [r * 1.00, r * 0.46], [r * 1.10, r * 0.54], [r * 1.12, r * 0.64], [r * 1.06, r * 0.74], [r * 1.02, r * 0.85]) 8 24
	-- shaft: core with entasis, flutes (fillets proud of the core), cabling in the lower third
	local sh = #([r * 0.90, 0.0], [r * 0.92, (zc - zs) * 0.33], [r * 0.86, zc - zs])
	itqpbLathe c zs sh 9 24
	n = 20
	local zcab = zs + (zc - zs) / 3.0
	for k = 0 to n - 1 do
	(
		ang = 360.0 * k / n; nn = [cos ang, sin ang, 0]
		local w0 = r * 0.93, w1 = r * 0.87
		itqpbBar (ce + nn * w0 + [0, 0, zs + 0.04]) (ce + nn * ((w0 + w1) / 2.0) + [0, 0, zc - 0.04]) (r * 0.07) (r * 0.10) nn 8
		local a2 = ang + 180.0 / n, n2 = [cos a2, sin a2, 0]
		itqpbBar (ce + n2 * (r * 0.90) + [0, 0, zs + 0.04]) (ce + n2 * (r * 0.90) + [0, 0, zcab]) (r * 0.11) (r * 0.07) n2 9
	)
	-- astragal with beads
	itqpbLathe c zc #([r * 0.95, 0.0], [r * 0.98, 0.015], [r * 0.95, 0.03]) 8 24
	for k = 0 to 23 do (ang = 15.0 * k; nn = [cos ang, sin ang, 0]; itqpbBar (ce + nn * (r * 0.95) + [0, 0, zc + 0.032]) (ce + nn * (r * 0.95) + [0, 0, zc + 0.056]) 0.02 0.014 nn 8)
	-- capital: bell, two rows of curling acanthus, volutes, fleurons, abacus
	zb0 = zc + 0.06; zb1 = z0 + ht - 0.09
	itqpbLathe c zb0 #([r * 0.90, 0.0], [r * 0.96, (zb1 - zb0) * 0.5], [r * 1.12, zb1 - zb0]) 9 24
	for rw = 0 to 1 do
	(
		local nL = 8, hL = (zb1 - zb0) * (if rw == 0 then 0.55 else 0.80), zl = zb0 + (if rw == 0 then 0.0 else (zb1 - zb0) * 0.12)
		for k = 0 to nL - 1 do
		(
			ang = 360.0 * (k + (if rw == 0 then 0.0 else 0.5)) / nL; nn = [cos ang, sin ang, 0]
			local dv = [-nn.y, nn.x, 0], rb = r * 0.92 + (if rw == 0 then 0.0 else r * 0.03)
			local p0 = ce + nn * rb + [0, 0, zl], p1 = ce + nn * (rb + r * 0.05) + [0, 0, zl + hL * 0.55], p2 = ce + nn * (rb + r * 0.14) + [0, 0, zl + hL * 0.85], p3 = ce + nn * (rb + r * 0.22) + [0, 0, zl + hL * 0.76]
			itqpbBar p0 p1 (r * 0.26) 0.014 nn 8
			itqpbBar p1 p2 (r * 0.20) 0.014 nn 8
			itqpbBar p2 p3 (r * 0.13) 0.012 nn 8
			for sd in #(-1, 1) do itqpbBar (p0 + dv * (sd * r * 0.09) + [0, 0, hL * 0.25]) (p1 + dv * (sd * r * 0.15)) (r * 0.09) 0.012 nn 8
		)
	)
	-- volutes on the diagonals, fleurons on the faces
	for ang in #(45.0, 135.0, 225.0, 315.0) do
	(
		local dd = [cos ang, sin ang, 0], dz = [-dd.y, dd.x], cc = ce + dd * (a * 1.18) + [0, 0, zb1 - r * 0.30]
		itqpbBar (ce + dd * (r * 0.95) + [0, 0, zb0 + (zb1 - zb0) * 0.45]) cc 0.016 0.016 dd 8
		for rr in #(r * 0.30, r * 0.20, r * 0.10) do itqpbIronRing (cc + dd * ((r * 0.30 - rr) * 0.5) + [0, 0, (r * 0.30 - rr) * 0.4]) dz rr 8
	)
	for ang in #(0.0, 90.0, 180.0, 270.0) do (nn = [cos ang, sin ang, 0]; itqpbIronRing (ce + nn * (a + 0.012) + [0, 0, zb1 + 0.04]) [-nn.y, nn.x] (r * 0.15) 8)
	-- abacus: two mouldings
	sq c (a * 0.96) zb1 (zb1 + 0.04)
	sq c a (zb1 + 0.04) (z0 + ht)
	-- (the stair / slab above sits on the abacus: the column never passes through it)
	true
)
-- a point of the opening plane (x across, y up, d out of the wall) in world meters
fn itqpbOP tm x y d = (tm.row4 / ITQPB_K) + tm.row1 * x + tm.row2 * y + tm.row3 * d
-- French glazing bars inside an opening (inner width wi from xo, rectangle from y0 to the spring yh, arch ar)
fn itqpbFrenchBars tm xo wi y0 yh ar d =
(
	-- classic glazing: a strong central mullion and a strong transom (at 62 % of the straight part), slender
	-- glazing bars in between, and a fan light in the arch: an outer and an inner arc, sunburst bars and a rose
	local i, x, y, a0, a1, k, cx = xo + wi / 2.0, nm = tm.row3, ht = yh - y0, yT, nv, nh, rin, rmid
	if wi > 0.70 then itqpbBar (itqpbOP tm cx y0 d) (itqpbOP tm cx yh d) 0.055 0.06 nm 6
	yT = if ht > 1.40 then y0 + ht * 0.62 else -1.0
	if yT > 0 then itqpbBar (itqpbOP tm xo yT d) (itqpbOP tm (xo + wi) yT d) 0.06 0.06 nm 6
	-- slender bars: verticals in each half, horizontals every ~0.45 m in each part
	nv = amax #(0, ((wi / 2.0) / 0.40) as integer - 1)
	for i = 1 to nv do
		for sd in #(-1, 1) do (x = cx + sd * (wi / 2.0) * i / (nv + 1); itqpbBar (itqpbOP tm x y0 d) (itqpbOP tm x yh d) 0.022 0.04 nm 6)
	if wi <= 0.70 then itqpbBar (itqpbOP tm cx y0 d) (itqpbOP tm cx yh d) 0.022 0.04 nm 6
	for part in (if yT > 0 then #(#(y0, yT), #(yT, yh)) else #(#(y0, yh))) do
	(
		nh = amax #(0, (((part[2] - part[1]) / 0.45) as integer) - 1)
		for i = 1 to nh do (y = part[1] + (part[2] - part[1]) * i / (nh + 1); itqpbBar (itqpbOP tm xo y d) (itqpbOP tm (xo + wi) y d) 0.022 0.04 nm 6)
	)
	if ar > 0.05 then
	(
		itqpbBar (itqpbOP tm xo yh d) (itqpbOP tm (xo + wi) yh d) 0.06 0.06 nm 6
		rin = ar * 0.42; rmid = ar * 0.16
		-- sunburst: bars from the rose to the arch
		local nb = if ar > 0.9 then 9 else (if ar > 0.5 then 7 else 5)
		for i = 1 to nb do
		(
			a0 = 180.0 * i / (nb + 1)
			itqpbBar (itqpbOP tm (cx + rmid * (cos a0)) (yh + rmid * (sin a0)) d) (itqpbOP tm (cx + ar * (cos a0)) (yh + ar * (sin a0)) d) 0.024 0.04 nm 6
		)
		-- the inner arc and the rose
		for k = 0 to 15 do
		(
			a0 = 180.0 * k / 16; a1 = 180.0 * (k + 1) / 16
			itqpbBar (itqpbOP tm (cx + rin * (cos a0)) (yh + rin * (sin a0)) d) (itqpbOP tm (cx + rin * (cos a1)) (yh + rin * (sin a1)) d) 0.026 0.04 nm 6
			itqpbBar (itqpbOP tm (cx + rmid * (cos a0)) (yh + rmid * (sin a0)) d) (itqpbOP tm (cx + rmid * (cos a1)) (yh + rmid * (sin a1)) d) 0.03 0.045 nm 6
		)
		-- a ring of the rose on the transom (a full circle, half of it under the spring, in the light below)
		if ar > 0.4 then
			for k = 0 to 15 do
			(
				a0 = 180.0 + 180.0 * k / 16; a1 = 180.0 + 180.0 * (k + 1) / 16
				itqpbBar (itqpbOP tm (cx + rmid * (cos a0)) (yh + rmid * (sin a0)) d) (itqpbOP tm (cx + rmid * (cos a1)) (yh + rmid * (sin a1)) d) 0.03 0.045 nm 6
			)
	)
)
-- French balcony: wrought-iron rail across an opening on its outer face (sill to sill + 1.0)
fn itqpbIronRail tm w sill d =
(
	local x, n, i, nm = tm.row3, zt = sill + 1.0
	itqpbBar (itqpbOP tm 0.0 (sill + 0.08) d) (itqpbOP tm w (sill + 0.08) d) 0.04 0.03 nm 11
	itqpbBar (itqpbOP tm 0.0 (sill + 0.22) d) (itqpbOP tm w (sill + 0.22) d) 0.025 0.025 nm 11
	itqpbBar (itqpbOP tm 0.0 zt d) (itqpbOP tm w zt d) 0.05 0.05 nm 11
	n = (amax #(2, (w / 0.11) as integer))
	for i = 0 to n do
	(
		x = w * i / n
		itqpbBar (itqpbOP tm x (sill + 0.08) d) (itqpbOP tm x zt d) 0.016 0.016 nm 11
		-- small scrolls (S) between the lower rails
		if i < n then itqpbBar (itqpbOP tm x (sill + 0.08) d) (itqpbOP tm (x + w / n) (sill + 0.22) d) 0.012 0.012 nm 11
	)
	-- the two arms that hold it to the wall
	itqpbBar (itqpbOP tm 0.0 zt (d - 0.12)) (itqpbOP tm 0.0 zt d) 0.03 0.03 [0, 0, 1] 11
	itqpbBar (itqpbOP tm w zt (d - 0.12)) (itqpbOP tm w zt d) 0.03 0.03 [0, 0, 1] 11
)

/* ================= wall infill around openings ================= */
fn itqpbCmpSill x y = if x[7] < y[7] then -1 else if x[7] > y[7] then 1 else 0
fn itqpbCmpX x y = if x.x < y.x then -1 else if x.x > y.x then 1 else 0
-- is the plan point inside the solid of a wall group (holes by even-odd)?
fn itqpbInGroup pt g = (local n = 0, r; for r in g[4] where itqpbInRing pt r do n += 1; (mod n 2) == 1)
-- [zBottom, zTop] of the wall that holds the level z at plan point pt (stacked groups that touch are joined), or undefined
fn itqpbWallSpan pt z grp =
(
	local g, lo = undefined, hi = undefined, more = true, n = 0
	for g in grp where g[1] <= 2 and g[2] <= z + 0.001 and g[2] + g[3] > z + 0.001 and (itqpbInGroup pt g) do
	(
		if lo == undefined or g[2] < lo then lo = g[2]
		if hi == undefined or g[2] + g[3] > hi then hi = g[2] + g[3]
	)
	if lo == undefined then return undefined
	-- the infill stays inside the storey that holds the level: the storey below may have its own opening in the
	-- same place (windows stacked over each other)
	[lo, hi]
)
-- the clear run of a flat facade beside an opening: from x (local opening plane) in the direction sd (-1 / +1), how far
-- the wall goes on flat behind the face and nothing stands out of it (a pier, a pilaster, a column of the wall, a
-- corner of the building, another opening): the dress of the opening never goes past it
fn itqpbFreeRun tm x sd t z grp lim =
(
	local s = 0.0, pB, pF, ok_ = true, q
	while ok_ and s < lim do
	(
		s += 0.01
		pB = itqpbOP tm (x + sd * s) 0.0 (t / 2.0 - 0.03)
		pF = itqpbOP tm (x + sd * s) 0.0 (t / 2.0 + 0.02)
		if (itqpbWallSpan [pB.x, pB.y] z grp) == undefined then ok_ = false
		else if (itqpbWallSpan [pF.x, pF.y] z grp) != undefined then ok_ = false
		else for q in ITQPB_Projs where ok_ and z > q[5] and z < q[6] and pF.x > q[1] - 0.005 and pF.x < q[3] + 0.005 and pF.y > q[2] - 0.005 and pF.y < q[4] + 0.005 do ok_ = false
	)
	if ok_ then lim else amax #(0.0, s - 0.01)
)
-- a round colonnette (square plinth, Attic base, a shaft with entasis - fuller in its middle than at its ends - in
-- three drums parted by two moulded rings, an astragal, a bell capital and a square abacus) from z0, ht high
fn itqpbColonnette c z0 ht r =
(
	local a = r * 1.35, zs = z0 + 0.10, ze = z0 + ht - 0.17, L = amax #(0.05, ze - zs), k
	itqpbPrism4 [c.x - a, c.y - a, 0] [c.x + a, c.y - a, 0] [c.x + a, c.y + a, 0] [c.x - a, c.y + a, 0] z0 (z0 + 0.03) 8
	itqpbLathe c (z0 + 0.03) #([r * 1.28, 0.0], [r * 1.32, 0.012], [r * 1.24, 0.025], [r * 1.08, 0.032], [r * 1.02, 0.045], [r * 1.16, 0.055], [r * 1.10, 0.065], [r * 0.96, 0.07]) 8 20
	-- the shaft: entasis (the middle 12 % fuller than the foot, the top slimmest)
	itqpbLathe c zs #([r * 0.95, 0.0], [r * 1.03, L * 0.2], [r * 1.10, L * 0.42], [r * 1.12, L * 0.5], [r * 1.09, L * 0.62], [r * 1.00, L * 0.82], [r * 0.88, L]) 9 20
	-- two moulded rings part the shaft in three drums
	for k in #(0.33, 0.67) do
	(
		local zr = zs + L * k, rr = r * (if k < 0.5 then 1.08 else 1.07)
		itqpbLathe c (zr - 0.018) #([rr * 1.02, 0.0], [rr * 1.12, 0.009], [rr * 1.16, 0.018], [rr * 1.12, 0.027], [rr * 1.02, 0.036]) 8 20
	)
	-- astragal, bell capital with a fillet, square abacus
	itqpbLathe c ze #([r * 0.90, 0.0], [r * 1.02, 0.012], [r * 0.92, 0.024], [r * 0.92, 0.035], [r * 1.05, 0.08], [r * 1.30, 0.12], [r * 1.30, 0.13]) 8 20
	itqpbPrism4 [c.x - a, c.y - a, 0] [c.x + a, c.y - a, 0] [c.x + a, c.y + a, 0] [c.x - a, c.y + a, 0] (z0 + ht - 0.04) (z0 + ht) 8
	true
)
-- wall above an arched / flat head inside [0, w] x [h, top] (local opening plane)
fn itqpbHeadRing w h ar top =
(
	local r = #([0.0, top], [0.0, h]), k, n = 16, t
	if ar > 0.001 then
	(
		if w / 2.0 - ar > 0.0005 then append r [w / 2.0 - ar, h]
		for k = n to 0 by -1 do (t = 180.0 * k / n; append r [w / 2.0 + ar * (cos t), h + ar * (sin t)])
		if w / 2.0 + ar < w - 0.0005 then append r [w, h]
		else r[r.count] = [w, h]
	)
	else append r [w, h]
	append r [w, top]
	r
)

/* ================= the building ================= */
fn ITQ_PlanBuild_Run path cutOpen:true frames:true style:#auto =
(
	local t0 = timeStamp(), mat, lay, grp = #(), keys = #(), g, p, r, k, i, j, typ, key, idx, rings, o, objs = #(), walls = #()
	local tx, info, a, b, c4, w, t, h, al, nrm, u, org, tm, prof, inner, cut, cuts = #(), n2, ext, depth, ctr, offB, ar, wl, hit
	local mid = 1, root, area, tmw, kind, frameW = 0.06, fr, gl, leaf, lw, nm, cnt = 0, nOpen = 0, nCut = 0, bb, cutter, ok_ = true, fanR, qi, q, wallG = #(), trimE, isExt, outl = #(), pars = #(), orn, pcx, pw, gx, ptop, side, x0p, x1p
	ITQPB_Log = #()
	ITQPB_K = units.decodeValue "1m"
	if not (itqpbReadDxf path) then (messageBox ("Cannot read: " + path) title:"ITQ Plan Build"; return undefined)
	if ITQPB_Polys.count == 0 then (messageBox "No closed polylines on the ITQ layers. Save the drawing as DXF (ASCII)." title:"ITQ Plan Build"; return undefined)
	-- style: from the drawing (a text "STYLE classic" on ITQ-INFO) unless the panel chose one
	if style == #auto then
	(
		style = #modern
		for tx in ITQPB_Texts where matchPattern tx[1] pattern:"*ITQ*" and matchPattern tx[3] pattern:"*STYLE*CLASSIC*" do style = #classic
	)
	append ITQPB_Log ("Style: " + (style as string))
	mat = itqpbMaterial()
	lay = LayerManager.getLayerFromName "ITQ Plan Build"
	if lay == undefined then lay = LayerManager.newLayerFromName "ITQ Plan Build"
	root = Point name:(uniqueName "ITQ_PlanBuild") size:(1.0 * ITQPB_K) cross:true box:false
	lay.addNode root
	-- 1) walls, parapets and slabs: one object per (type, elevation, height); holes by even-odd
	for p in ITQPB_Polys where p[6] do
	(
		typ = if matchPattern p[1] pattern:"*ITQ*PARAPET*" then 2 else if matchPattern p[1] pattern:"*ITQ*WALL*" then 1 else if matchPattern p[1] pattern:"*ITQ*SLAB*" then 3 else if matchPattern p[1] pattern:"*ITQ*STEP*" then 4 else 0
		if typ > 0 and p[3] > 0.001 then
		(
			key = (typ as string) + "|" + (formattedPrint p[2] format:".3f") + "|" + (formattedPrint p[3] format:".3f")
			r = itqpbClean (itqpbRing p)
			-- rings that only partly overlap a ring of the group (two wall polylines drawn over each other) go to a
			-- group of their own: inside one group the rings work even-odd, and an overlap would become a hole
			k = 0
			do
			(
				k += 1
				idx = findItem keys (key + "|" + (k as string))
				hit = false
				if idx > 0 then for q in grp[idx][4] while not hit do hit = itqpbPartial r q
			)
			while hit
			key += "|" + (k as string)
			if idx == 0 then (append keys key; append grp #(typ, p[2], p[3], #()); idx = keys.count)
			if r.count >= 3 then append grp[idx][4] r
		)
	)
	for g in grp do
	(
		typ = g[1]
		nm = if typ == 1 then "ITQ_Walls_" else if typ == 2 then "ITQ_Parapet_" else if typ == 4 then "ITQ_Step_" else "ITQ_Slab_"
		nm += formattedPrint g[2] format:".2f"
		mid = if typ == 1 then 1 else if typ == 2 then 1 else if typ == 4 then 9 else (if g[2] + g[3] < 1.0 then 4 else 3)
		-- slabs stand 3 mm proud of their level: the wall tops under them never show through (no z-fighting)
		o = itqpbExtrude g[4] (transMatrix [0, 0, g[2] * ITQPB_K]) (if typ == 3 then g[3] + 0.003 else g[3]) mid nm mat lay
		if o != undefined then
		(
			o.parent = root
			if typ <= 2 then (append walls o; append wallG g) else append objs o
			-- parapet coping: 3 cm proud, 5 cm thick on top
			if typ == 2 then
			(
				for r in (itqpbOrient g[4]) do append pars #(r, g[2] + g[3])
				local cp = itqpbExtrude g[4] (transMatrix [0, 0, (g[2] + g[3]) * ITQPB_K]) 0.05 2 ("ITQ_Coping_" + (formattedPrint g[2] format:".2f")) mat lay
				if cp != undefined then (cp.parent = root; append objs cp)
			)
		)
	)
	ITQPB_GZ = 99.0; ITQPB_Seats = undefined; ITQPB_Treads = #(); ITQPB_PostAt = #(); ITQPB_PostDir = #(); ITQPB_PostDir = #()
	ITQPB_WallG = wallG
	ITQPB_CapOut = if style == #classic then 0.06 else 0.0
	for p in ITQPB_Polys where p[6] and matchPattern p[1] pattern:"*ITQ*OUTLINE*" do ITQPB_GZ = amin #(ITQPB_GZ, p[2])
	if ITQPB_GZ > 98.0 then ITQPB_GZ = 0.0
	-- the storeys (from the outline rings): the moldings and the dress are split per storey
	ITQPB_Levels = #()
	for p in ITQPB_Polys where p[6] and matchPattern p[1] pattern:"*ITQ*OUTLINE*" and not (matchPattern p[1] pattern:"*OUTLINE-*") do
		if (for k in ITQPB_Levels where abs (k - p[2]) < 0.05 collect k).count == 0 then append ITQPB_Levels p[2]
	sort ITQPB_Levels
	if ITQPB_Levels.count > 0 then deleteItem ITQPB_Levels 1
	-- the slabs above the ground storey (floors, balconies, the roof): the facade moldings never run into them
	ITQPB_SlabG = for g in grp where g[1] == 3 and g[2] + g[3] > ITQPB_GZ + 1.5 collect g
	-- the plinth: from the ground up to the lowest ground-floor threshold (a door near the ground), else 60 cm
	ITQPB_PlinthTop = 99.0
	for p in ITQPB_Polys where p[6] and matchPattern p[1] pattern:"*ITQ*OPEN*" and p[2] > ITQPB_GZ + 0.10 and p[2] < ITQPB_GZ + 1.30 and p[3] > 1.8 do ITQPB_PlinthTop = amin #(ITQPB_PlinthTop, p[2])
	if ITQPB_PlinthTop > 98.0 then ITQPB_PlinthTop = ITQPB_GZ + 0.60
	ITQPB_Projs = #(); ITQPB_PilCuts = #()
	for p in ITQPB_Polys where p[6] and (matchPattern p[1] pattern:"*ITQ*PILASTER*" or matchPattern p[1] pattern:"*ITQ*PIER*") and p[4].count == 4 do
	(
		local xs_ = for q in p[4] collect q.x, ys_ = for q in p[4] collect q.y
		append ITQPB_Projs #((amin xs_) - 0.03, (amin ys_) - 0.03, (amax xs_) + 0.03, (amax ys_) + 0.03, p[2], p[2] + p[3])
	)
	for c4 in ITQPB_Circles where matchPattern c4[1] pattern:"*ITQ*COLUMN*" and c4[4] > 0.05 do
		append ITQPB_Projs #(c4[2].x - c4[3] * 1.3 - 0.03, c4[2].y - c4[3] * 1.3 - 0.03, c4[2].x + c4[3] * 1.3 + 0.03, c4[2].y + c4[3] * 1.3 + 0.03, c4[2].z, c4[2].z + c4[4])
	-- 2) openings: cutters, frames, glass, doors, sills, arch surrounds
	itqpbReset()
	local fv = #(), ff = #(), fm = #()
	for p in ITQPB_Polys where p[6] and matchPattern p[1] pattern:"*ITQ*OPEN*" and p[4].count == 4 do
	(
		nOpen += 1
		rings = p[4]
		bb = #(amin (for q in rings collect q.x), amin (for q in rings collect q.y), amax (for q in rings collect q.x), amax (for q in rings collect q.y))
		ctr = [(bb[1] + bb[3]) / 2.0, (bb[2] + bb[4]) / 2.0]
		info = #("", "win", 0.0, 0.0, "0", "", false, false, 0.0, 0.0, 0.0, false, -999.0)
		-- the text inside the rectangle; with openings stacked over each other, the one written at the sill level
		hit = false
		for tx in ITQPB_Texts where matchPattern tx[1] pattern:"*ITQ*OPEN*" do
			if tx[2].x >= bb[1] - 0.05 and tx[2].x <= bb[3] + 0.05 and tx[2].y >= bb[2] - 0.05 and tx[2].y <= bb[4] + 0.05 then
				if not hit or abs (tx[4] - p[2]) < 0.02 then (info = itqpbOpenInfo tx[3]; if abs (tx[4] - p[2]) < 0.02 then hit = true)
		kind = info[2]; ar = info[3]
		-- the opening's own axes come from its rectangle (a wall at any angle): the edge along the wall gives the width,
		-- the edge across it the depth. Along the wall = the D= direction when the text gives one, else the longer edge
		local e1 = [rings[2].x - rings[1].x, rings[2].y - rings[1].y, 0.0], e2 = [rings[3].x - rings[2].x, rings[3].y - rings[2].y, 0.0]
		local l1 = length e1, l2 = length e2, ea = 1, av
		if info[13] > -998.0 then
		(
			local dv = [cos info[13], sin info[13], 0.0]
			ea = if abs (dot (normalize e1) dv) >= abs (dot (normalize e2) dv) then 1 else 2
		)
		else ea = if l1 >= l2 then 1 else 2
		av = if ea == 1 then normalize e1 else normalize e2
		w = if ea == 1 then l1 else l2
		t = if ea == 1 then l2 else l1
		h = p[3]
		-- normal towards the exterior (E=+ / -); "0" = inside wall, any side. An orthogonal wall keeps the old
		-- convention (+y for a wall along x, +x for a wall along y)
		nrm = normalize (cross av [0, 0, 1])
		if (abs av.x >= abs av.y and nrm.y < 0) or (abs av.x < abs av.y and nrm.x < 0) then nrm = -nrm
		if info[5] == "-" then nrm = -nrm
		u = cross [0, 0, 1] nrm
		org = [ctr.x, ctr.y, p[2]] - u * (w / 2.0)
		-- local frame: x = across, y = up, z = normal
		tmw = matrix3 u [0, 0, 1] nrm (org * ITQPB_K)
		isExt = info[5] != "0"
		-- classic: every exterior opening gets an architrave (15 cm unless the drawing gives T=)
		trimE = if info[4] > 0.001 then info[4] else (if style == #classic and isExt and kind != "pass" then 0.15 else 0.0)
		-- an open arch (passage) has no frame: its architrave and keystone go on the outer face, or on both faces
		-- of an interior arch (S=2)
		append cuts #(tmw, w, h, ar, t, bb, p[2], p[2] + h + ar, trimE, info[11])
		if frames and kind != "pass" then
		(
			offB = if kind == "win" then frameW else 0.0
			prof = itqpbProfile w h ar 0.0 0.0
			inner = itqpbProfile (w - 2 * frameW) (if ar > 0.001 then h - offB else h - frameW - offB) (amax #(0.0, ar - frameW)) 0.0 0.0
			-- inner profile sits inside the frame
			for qi = 1 to inner.count do inner[qi] = inner[qi] + [frameW, offB]
			-- frame ring (outer + reversed inner), 8 cm deep in the middle of the wall
			-- doors: a U frame (no bottom bar under the threshold); windows: a closed frame
			if offB < 0.001 then
			(
				fanR = itqpbBandRing (w - 2 * frameW) (if ar > 0.001 then h else h - frameW) (amax #(0.0, ar - frameW)) frameW
				for qi = 1 to fanR.count do fanR[qi] = fanR[qi] + [frameW, 0.0]
				fr = itqpbExtrude #(fanR) (translate (copy tmw) (nrm * (-0.04) * ITQPB_K)) 0.08 6 "ITQ_Frame" mat lay
			)
			else fr = itqpbExtrude #(prof, itqpbRev inner) (translate (copy tmw) (nrm * (-0.04) * ITQPB_K)) 0.08 6 "ITQ_Frame" mat lay
			if fr != undefined then append objs fr
			if kind == "door" or kind == "door2" then
			(
				-- wood leaf (one or two) below the arch; the arch above is glass
				lw = if kind == "door2" then (w - 2 * frameW) / 2.0 else (w - 2 * frameW)
				for k = 0 to (if kind == "door2" then 1 else 0) do
				(
					leaf = itqpbExtrude #(#([frameW + k * lw + 0.004, 0.0], [frameW + (k + 1) * lw - 0.004, 0.0], [frameW + (k + 1) * lw - 0.004, h - frameW], [frameW + k * lw + 0.004, h - frameW])) (translate (copy tmw) (nrm * (-0.025) * ITQPB_K)) 0.05 7 "ITQ_DoorLeaf" mat lay
					if leaf != undefined then append objs leaf
					-- classic: two raised panels on both faces of every leaf
					if style == #classic and lw > 0.4 then
					(
						pcx = frameW + (k + 0.5) * lw; ptop = h - frameW - 0.15
						itqpbBar (itqpbOP tmw pcx 0.15 0.0) (itqpbOP tmw pcx (amin #(0.95, ptop - 0.3)) 0.0) (lw - 0.22) 0.08 nrm 7
						if ptop - 1.1 > 0.3 then itqpbBar (itqpbOP tmw pcx 1.10 0.0) (itqpbOP tmw pcx ptop 0.0) (lw - 0.22) 0.08 nrm 7
					)
				)
				if ar > 0.001 then
				(
					-- build the ring first: a for-collect inside a call's arguments breaks MAXScript closures
					fanR = itqpbProfile (w - 2 * frameW) 0.001 (ar - frameW) 0.0 0.0
					for qi = 1 to fanR.count do fanR[qi] = fanR[qi] + [frameW, h]
					gl = itqpbExtrude #(fanR) (translate (copy tmw) (nrm * (-0.005) * ITQPB_K)) 0.01 5 "ITQ_Glass" mat lay
					if gl != undefined then append objs gl
				)
			)
			else if kind == "entry" then
			(
				-- the main entrance: a glazed double door (DW x DH) of black metal with fixed side lights,
				-- under a transom and the arched panoramic glazing of the opening
				gl = itqpbExtrude #(inner) (translate (copy tmw) (nrm * (-0.005) * ITQPB_K)) 0.01 5 "ITQ_Glass" mat lay
				if gl != undefined then append objs gl
				local dw = if info[9] > 0.1 then (amin #(info[9], w - 2 * frameW)) else (amin #(1.8, w - 2 * frameW))
				local dh = if info[10] > 0.5 then (amin #(info[10], h - 0.10)) else (amin #(2.8, h - 0.10))
				-- two leaves from 1.20 m, one leaf below
				local nLv = if dw >= 1.2 then 2 else 1
				local xa = (w - dw) / 2.0, xb = xa + dw, lw2 = dw / nLv, xs
				-- frame members: posts beside the doors, transom, meeting stiles
				for xs in #(xa, xb) do itqpbBar (itqpbOP tmw xs 0.0 0.0) (itqpbOP tmw xs dh 0.0) 0.08 0.10 nrm 6
				itqpbBar (itqpbOP tmw frameW dh 0.0) (itqpbOP tmw (w - frameW) dh 0.0) 0.10 0.10 nrm 6
				for k = 0 to nLv - 1 do
				(
					local l0 = xa + k * lw2, l1 = l0 + lw2
					-- leaf frame (stiles, top rail, a bottom panel of metal and a middle rail)
					for xs in #(l0 + 0.04, l1 - 0.04) do itqpbBar (itqpbOP tmw xs 0.0 0.0) (itqpbOP tmw xs (dh - 0.04) 0.0) 0.07 0.06 nrm 6
					itqpbBar (itqpbOP tmw l0 (dh - 0.07) 0.0) (itqpbOP tmw l1 (dh - 0.07) 0.0) 0.07 0.06 nrm 6
					itqpbBar (itqpbOP tmw ((l0 + l1) / 2.0) 0.0 0.0) (itqpbOP tmw ((l0 + l1) / 2.0) 0.42 0.0) (lw2 - 0.04) 0.05 nrm 6
					itqpbBar (itqpbOP tmw l0 1.05 0.0) (itqpbOP tmw l1 1.05 0.0) 0.05 0.05 nrm 6
					-- a double entrance door: classic wrought ironwork over the glass of every leaf - an inner frame
					-- with a round-arched head, pickets with collars, a medallion of rings held by C-scrolls, a band of
					-- rings over the middle rail, a moulded square with a rosette on the bottom panel
					if nLv == 2 then
					(
						local mx = (l0 + l1) / 2.0, ix0 = l0 + 0.10, ix1 = l1 - 0.10, ra = (ix1 - ix0) / 2.0
						local yb = 1.12, yt = dh - 0.12, ysp = yt - ra, j, a0, a1
						-- inner frame: two posts, a bottom bar, the arched head
						for xx in #(ix0, ix1) do itqpbBar (itqpbOP tmw xx yb 0.0) (itqpbOP tmw xx ysp 0.0) 0.035 0.045 nrm 11
						itqpbBar (itqpbOP tmw ix0 yb 0.0) (itqpbOP tmw ix1 yb 0.0) 0.035 0.045 nrm 11
						for j = 0 to 11 do
						(
							a0 = 180.0 * j / 12; a1 = 180.0 * (j + 1) / 12
							itqpbBar (itqpbOP tmw (mx + ra * (cos a0)) (ysp + ra * (sin a0)) 0.0) (itqpbOP tmw (mx + ra * (cos a1)) (ysp + ra * (sin a1)) 0.0) 0.035 0.045 nrm 11
						)
						-- pickets with collars, up into the arch
						for f in #(-0.5, 0.0, 0.5) do
						(
							local xx = mx + f * ra, ytop = ysp + ra * (sqrt (amax #(0.0, 1.0 - f * f)))
							itqpbBar (itqpbOP tmw xx yb 0.0) (itqpbOP tmw xx ytop 0.0) 0.022 0.035 nrm 11
							for yy in #(yb + 0.30, ysp - 0.25) do itqpbBar (itqpbOP tmw xx (yy - 0.03) 0.0) (itqpbOP tmw xx (yy + 0.03) 0.0) 0.045 0.05 nrm 11
						)
						-- the medallion: three rings with C-scrolls to the inner frame
						local my = (yb + ysp) / 2.0 + 0.05, rm = amin #(0.15, ra * 0.62)
						for rr in #(rm, rm * 0.62, rm * 0.25) do itqpbIronRing (itqpbOP tmw mx my 0.0) [u.x, u.y] rr 11
						for sd in #(-1, 1) do
						(
							for rr in #(ra * 0.26, ra * 0.13) do
							(
								itqpbIronRing (itqpbOP tmw (mx + sd * (rm + ra * 0.22)) (my + ra * 0.30) 0.0) [u.x, u.y] rr 11
								itqpbIronRing (itqpbOP tmw (mx + sd * (rm + ra * 0.22)) (my - ra * 0.30) 0.0) [u.x, u.y] rr 11
							)
						)
						-- the fan of the arched head: a half rosette
						for rr in #(ra * 0.45, ra * 0.22) do itqpbIronRing (itqpbOP tmw mx ysp 0.0) [u.x, u.y] rr 11
						for j = 1 to 5 do (a0 = 180.0 * j / 6; itqpbBar (itqpbOP tmw (mx + ra * 0.45 * (cos a0)) (ysp + ra * 0.45 * (sin a0)) 0.0) (itqpbOP tmw (mx + ra * (cos a0)) (ysp + ra * (sin a0)) 0.0) 0.018 0.03 nrm 11)
						-- a band of rings between the middle rail and the bottom panel
						local nr = amax #(3, ((ix1 - ix0) / 0.13) as integer), rr2 = (ix1 - ix0) / nr / 2.0
						for j = 0 to nr - 1 do itqpbIronRing (itqpbOP tmw (ix0 + rr2 * (2 * j + 1)) 0.74 0.0) [u.x, u.y] (rr2 * 0.9) 11
						itqpbBar (itqpbOP tmw ix0 (0.74 - rr2) 0.0) (itqpbOP tmw ix1 (0.74 - rr2) 0.0) 0.02 0.03 nrm 11
						itqpbBar (itqpbOP tmw ix0 (0.74 + rr2) 0.0) (itqpbOP tmw ix1 (0.74 + rr2) 0.0) 0.02 0.03 nrm 11
						-- the bottom panel: a raised moulded square and a rosette, on both faces
						for dd in #(0.03, -0.03) do
						(
							for yy in #(0.08, 0.36) do itqpbBar (itqpbOP tmw ix0 yy dd) (itqpbOP tmw ix1 yy dd) 0.02 0.015 nrm 11
							for xx in #(ix0, ix1) do itqpbBar (itqpbOP tmw xx 0.08 dd) (itqpbOP tmw xx 0.36 dd) 0.02 0.015 nrm 11
							itqpbIronRing (itqpbOP tmw mx 0.22 dd) [u.x, u.y] 0.09 11
							itqpbIronRing (itqpbOP tmw mx 0.22 dd) [u.x, u.y] 0.045 11
						)
					)
					else
					(
						-- glazing bars of the leaf (two vertical bars, horizontal bars every 0.45)
						for xs in #(l0 + lw2 / 3.0, l0 + 2.0 * lw2 / 3.0) do itqpbBar (itqpbOP tmw xs 0.42 0.0) (itqpbOP tmw xs (dh - 0.07) 0.0) 0.025 0.04 nrm 6
						local yy = 1.50
						while yy < dh - 0.2 do (itqpbBar (itqpbOP tmw l0 yy 0.0) (itqpbOP tmw l1 yy 0.0) 0.025 0.04 nrm 6; yy += 0.45)
					)
					-- ornament on the bottom panel: a ring; long brass-like pull handles at the meeting stiles (both faces)
					itqpbBar (itqpbOP tmw ((l0 + l1) / 2.0 - 0.12) 0.21 0.03) (itqpbOP tmw ((l0 + l1) / 2.0 + 0.12) 0.21 0.03) 0.02 0.02 nrm 11
					xs = if nLv == 1 then l1 - 0.10 else (if k == 0 then l1 - 0.12 else l0 + 0.12)
					for dd in #(0.07, -0.07) do
					(
						itqpbBar (itqpbOP tmw xs 0.85 dd) (itqpbOP tmw xs 1.85 dd) 0.03 0.03 nrm 11
						itqpbBar (itqpbOP tmw xs 0.90 0.0) (itqpbOP tmw xs 0.90 dd) 0.02 0.02 nrm 11
						itqpbBar (itqpbOP tmw xs 1.80 0.0) (itqpbOP tmw xs 1.80 dd) 0.02 0.02 nrm 11
					)
				)
				-- side lights and the arched glazing: black French bars
				if xa - frameW > 0.15 then
				(
					itqpbFrenchBars tmw frameW (xa - frameW - 0.04) 0.0 dh 0.0 0.0
					itqpbFrenchBars tmw (xb + 0.04) (w - frameW - xb - 0.04) 0.0 dh 0.0 0.0
				)
				itqpbFrenchBars tmw frameW (w - 2 * frameW) dh (if ar > 0.001 then h else h - frameW) (amax #(0.0, ar - frameW)) 0.0
			)
			else
			(
				gl = itqpbExtrude #(inner) (translate (copy tmw) (nrm * (-0.005) * ITQPB_K)) 0.01 5 "ITQ_Glass" mat lay
				if gl != undefined then append objs gl
				-- classic French opening: black glazing bars (grid, fan light in the arch)
				if style == #classic and (info[7] or ar > 0.001) then
					itqpbFrenchBars tmw frameW (w - 2 * frameW) offB (if ar > 0.001 then h else h - frameW) (amax #(0.0, ar - frameW)) 0.0
				-- two leaves: a mullion in the middle of wide openings, a transom at the spring of an arch
				else if w > 0.9 then
				(
					fr = itqpbExtrude #(#([w / 2.0 - 0.03, offB], [w / 2.0 + 0.03, offB], [w / 2.0 + 0.03, h], [w / 2.0 - 0.03, h])) (translate (copy tmw) (nrm * (-0.035) * ITQPB_K)) 0.07 6 "ITQ_Mullion" mat lay
					if fr != undefined then append objs fr
				)
				if ar > 0.001 and not (style == #classic and (info[7] or ar > 0.001)) then
				(
					fr = itqpbExtrude #(#([0.0, h - 0.06], [w, h - 0.06], [w, h], [0.0, h])) (translate (copy tmw) (nrm * (-0.035) * ITQPB_K)) 0.07 6 "ITQ_Transom" mat lay
					if fr != undefined then append objs fr
				)
			)
			-- outer face: stone sill under windows, surround around arches
			if info[5] != "0" then
			(
				-- French balcony (wrought iron) in front of a tall window above the ground
				if info[8] then itqpbIronRail tmw w 0.0 (t / 2.0 + 0.10)
				-- the main entrance (double door) in classic: a portal of two pilasters and an entablature
				if (kind == "door2" or (kind == "entry" and w >= 2.0)) and style == #classic then
				(
					local cr = 0.19, fp = 0.14, dg = amax #(0.0, p[2] - ITQPB_GZ)   -- (the portal stands on the ground)
					pw = 0.42; gx = trimE + 2 * cr + 0.24; ptop = h + ar + trimE + 0.30
					-- the portal never runs past the corner of the block it stands on: on a projecting bay its outer
					-- pilasters stand flush with the corners of the bay, and pilaster, base, capital, entablature and
					-- cornice return along the sides of the bay to the facade behind (the sides closed, no open end)
					local zM5 = p[2] + 1.0
					local fL5 = itqpbFreeRun tmw 0.0 (-1) t zM5 wallG 3.0, fR5 = itqpbFreeRun tmw w 1 t zM5 wallG 3.0
					local gxL = amax #(trimE + 0.05, amin #(gx, fL5 - pw)), gxR = amax #(trimE + 0.05, amin #(gx, fR5 - pw))
					local xcL = -gxL - pw, xcR = w + gxR + pw
					fn itqpbRetDepth tm xq zq t5 grp =
					(
						-- how far back the side of the bay runs to the facade behind it (0: no bay)
						local s5 = 0.04, hit = false, q5
						while s5 < 3.0 and not hit do
						(
							q5 = itqpbOP tm xq 0.0 (t5 / 2.0 - s5)
							if (itqpbWallSpan [q5.x, q5.y] zq grp) != undefined then hit = true else s5 += 0.02
						)
						if hit then s5 else 0.0
					)
					local LL5 = if fL5 < gx + pw - 0.01 then itqpbRetDepth tmw (xcL - 0.03) zM5 t wallG else 0.0
					local LR5 = if fR5 < gx + pw - 0.01 then itqpbRetDepth tmw (xcR + 0.03) zM5 t wallG else 0.0
					fn itqpbRetBox tm zb5 x0 x1 d0 d1 za zb mid =
					(
						local a5 = itqpbOP tm x0 0.0 d0, b5 = itqpbOP tm x1 0.0 d0, c5 = itqpbOP tm x1 0.0 d1, e5 = itqpbOP tm x0 0.0 d1
						itqpbPrism4 [a5.x, a5.y, 0] [b5.x, b5.y, 0] [c5.x, c5.y, 0] [e5.x, e5.y, 0] (zb5 + za) (zb5 + zb) mid
					)
					for sd5 in #(-1, 1) do
					(
						local L5 = if sd5 < 0 then LL5 else LR5, xc5 = if sd5 < 0 then xcL else xcR
						if L5 > 0.08 then
						(
							local o5 = if sd5 < 0 then -1.0 else 1.0
							-- (each piece: from its face projection back to the facade, on the side of the bay)
							for pc in #(#(0.18, -dg, ptop, 8), #(0.24, -dg, 0.32, 4), #(0.24, ptop - 0.26, ptop, 8), #(0.26, ptop, ptop + 0.36, 8), #(0.42, ptop + 0.36, ptop + 0.50, 8)) do
								itqpbRetBox tmw p[2] (amin #(xc5, xc5 + o5 * pc[1])) (amax #(xc5, xc5 + o5 * pc[1])) (t / 2.0 - L5) (t / 2.0 + pc[1]) pc[2] pc[3] pc[4]
						)
					)
					-- the square pilasters are of one family with the round columns: the same high pedestal, a fluted
					-- shaft, a leafed capital on the same line as the capitals of the columns, the same panel with a
					-- rosette over it up to the entablature, and the entablature breaking forward over it
					local axisOK = (abs u.x) < 0.001 or (abs u.y) < 0.001
					for side in #(-1, 1) do
					(
						x0p = if side < 0 then xcL else xcR - pw; x1p = x0p + pw
						local pa5 = itqpbOP tmw x0p 0.0 (t / 2.0), pb5 = itqpbOP tmw x1p 0.0 (t / 2.0 + 0.18)
						if axisOK then
						(
							itqpbPier #(amin #(pa5.x, pb5.x), amin #(pa5.y, pb5.y), amax #(pa5.x, pb5.x), amax #(pa5.y, pb5.y)) (p[2] - dg) (h + dg) plain:false
							fr = itqpbExtrude #(#([x0p, h], [x1p, h], [x1p, ptop], [x0p, ptop])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.18 8 "ITQ_Dosseret" mat lay
							if fr != undefined then append objs fr
							fr = itqpbExtrude #(#([x0p + 0.07, h + 0.12], [x1p - 0.07, h + 0.12], [x1p - 0.07, ptop - 0.12], [x0p + 0.07, ptop - 0.12])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.205 8 "ITQ_Dosseret" mat lay
							if fr != undefined then append objs fr
							-- (the rosette in the middle of the part of the panel the column beside it leaves in view)
							local cdE = trimE + 2.0 * cr + 0.11, vx0 = x0p, vx1 = x1p
							if side < 0 then vx1 = amin #(x1p, -cdE) else vx0 = amax #(x0p, w + cdE)
							if vx1 - vx0 > 0.12 then itqpbIronRing (itqpbOP tmw ((vx0 + vx1) / 2.0) ((h + ptop) / 2.0) (t / 2.0 + 0.235)) [u.x, u.y] (amin #(0.10, (vx1 - vx0) * 0.36)) 8
							fr = itqpbExtrude #(#([x0p - 0.05, ptop], [x1p + 0.05, ptop], [x1p + 0.05, ptop + 0.36], [x0p - 0.05, ptop + 0.36])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.30 8 "ITQ_EntablatureBreak" mat lay
							if fr != undefined then append objs fr
						)
						else
						(
							fr = itqpbExtrude #(#([x0p, -dg], [x1p, -dg], [x1p, ptop], [x0p, ptop])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.18 8 "ITQ_Pilaster" mat lay
							if fr != undefined then append objs fr
							fr = itqpbExtrude #(#([x0p - 0.06, -dg], [x1p + 0.06, -dg], [x1p + 0.06, 0.32], [x0p - 0.06, 0.32])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.24 4 "ITQ_PilasterBase" mat lay
							if fr != undefined then append objs fr
							fr = itqpbExtrude #(#([x0p - 0.05, ptop - 0.26], [x1p + 0.05, ptop - 0.26], [x1p + 0.08, ptop], [x0p - 0.08, ptop])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.24 8 "ITQ_Capital" mat lay
							if fr != undefined then append objs fr
						)
					)
					-- engaged classic columns on pedestals beside the arch, up to its spring, with an impost band over them
					-- the columns stand proud of a projecting frame (a pier strip behind each one, from the plinth to
					-- the impost): the portal steps out of the facade
					local cfy = t / 2.0 + fp + cr * 0.95
					for side in #(-1, 1) do
					(
						local xc = if side < 0 then -trimE - cr - 0.06 else w + trimE + cr + 0.06
						local cp = itqpbOP tmw xc 0.0 cfy
						fr = itqpbExtrude #(#([xc - cr - 0.10, -dg], [xc + cr + 0.10, -dg], [xc + cr + 0.10, h + ar + trimE + 0.30], [xc - cr - 0.10, h + ar + trimE + 0.30])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) fp 8 "ITQ_PortalFrame" mat lay
						if fr != undefined then append objs fr
						fr = itqpbExtrude #(#([xc - cr - 0.05, -dg], [xc + cr + 0.05, -dg], [xc + cr + 0.05, 0.55], [xc - cr - 0.05, 0.55])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) (fp + cr * 2.0 + 0.06) 8 "ITQ_Pedestal" mat lay
						if fr != undefined then append objs fr
						itqpbColumn [cp.x, cp.y] (p[2] + 0.55) (h - 0.55 - 0.16) cr true
						fr = itqpbExtrude #(#([xc - cr - 0.07, h - 0.16], [xc + cr + 0.07, h - 0.16], [xc + cr + 0.07, h], [xc - cr - 0.07, h])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) (fp + cr * 2.0 + 0.08) 8 "ITQ_Impost" mat lay
						if fr != undefined then append objs fr
						-- over the column: a dosseret with a sunk panel and a rosette up to the entablature, the
						-- entablature and its cornice breaking forward over it, an urn finial on top
						local dd = fp + cr * 2.0 + 0.02
						fr = itqpbExtrude #(#([xc - cr - 0.05, h], [xc + cr + 0.05, h], [xc + cr + 0.05, ptop], [xc - cr - 0.05, ptop])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) dd 8 "ITQ_Dosseret" mat lay
						if fr != undefined then append objs fr
						fr = itqpbExtrude #(#([xc - cr + 0.02, h + 0.12], [xc + cr - 0.02, h + 0.12], [xc + cr - 0.02, ptop - 0.12], [xc - cr + 0.02, ptop - 0.12])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) (dd + 0.025) 8 "ITQ_Dosseret" mat lay
						if fr != undefined then append objs fr
						itqpbIronRing (itqpbOP tmw xc ((h + ptop) / 2.0) (t / 2.0 + dd + 0.03)) [u.x, u.y] (amin #(0.10, cr * 0.6)) 8
						fr = itqpbExtrude #(#([xc - cr - 0.10, ptop], [xc + cr + 0.10, ptop], [xc + cr + 0.10, ptop + 0.36], [xc - cr - 0.10, ptop + 0.36])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) (dd + 0.06) 8 "ITQ_EntablatureBreak" mat lay
						if fr != undefined then append objs fr
						fr = itqpbExtrude #(#([xc - cr - 0.22, ptop + 0.36], [xc + cr + 0.22, ptop + 0.36], [xc + cr + 0.22, ptop + 0.50], [xc - cr - 0.22, ptop + 0.50])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) (dd + 0.20) 8 "ITQ_EntablatureBreak" mat lay
						if fr != undefined then append objs fr
						-- a polygonal crown on the break: a broad flared block (after the user's sketch)
						itqpbFlareCrown tmw xc (t / 2.0) (dd + 0.20) (p[2] + ptop + 0.50) (cr + 0.26) 8
					)
					-- the archivolt: a second, deeper moulded band round the arch
					if ar > 0.001 then
					(
						fr = itqpbExtrude #(itqpbBandRing (w + 2 * trimE) (h) (ar + trimE) 0.12) (translate (copy tmw) ((nrm * (t / 2.0) - u * trimE) * ITQPB_K)) 0.08 8 "ITQ_Archivolt" mat lay
						if fr != undefined then append objs fr
					)
					-- entablature (frieze) and its cornice over the portal
					local eL1 = if LL5 > 0.08 then xcL - 0.26 else xcL - 0.10, eR1 = if LR5 > 0.08 then xcR + 0.26 else xcR + 0.10
					local eL2 = if LL5 > 0.08 then xcL - 0.42 else xcL - 0.22, eR2 = if LR5 > 0.08 then xcR + 0.42 else xcR + 0.22
					fr = itqpbExtrude #(#([eL1, ptop], [eR1, ptop], [eR1, ptop + 0.36], [eL1, ptop + 0.36])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.26 8 "ITQ_Entablature" mat lay
					if fr != undefined then append objs fr
					fr = itqpbExtrude #(#([eL2, ptop + 0.36], [eR2, ptop + 0.36], [eR2, ptop + 0.50], [eL2, ptop + 0.50])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.42 8 "ITQ_PortalCornice" mat lay
					if fr != undefined then append objs fr
				)
				if kind == "win" then
				(
					-- the classic window dress, all of one piece: a sill on two consoles, pilaster strips with capitals
					-- beside the architrave, a cornice hood over the crown carried (over an arch) by two small round
					-- colonnettes standing on the capitals, an apron panel under the sill closed by the pilasters coming
					-- down round it. It is sized to the flat facade it has on each side: it never runs onto a pier, a
					-- pilaster, a column of the wall, another opening or past the corner of the building (a narrow window
					-- gets a narrower dress), and nothing of it goes down into the plinth
					if style == #classic then
					(
						local te = amax #(trimE, 0.10), zMid = p[2] + amin #(h / 2.0, 0.60)
						local fL = itqpbFreeRun tmw 0.0 (-1) t zMid wallG (te + 0.21), fR = itqpbFreeRun tmw w 1 t zMid wallG (te + 0.21)
						local fits = (amin #(fL, fR)) - 0.005
						if fits < te + 0.12 then
						(
							te = amax #(0.05, amin #(te, fits * 0.45))
							if trimE > te then trimE = te
						)
						local pwd = amax #(0.04, amin #(0.13, fits - te - 0.07))
						local ex = te + pwd, ov = amax #(0.0, amin #(0.07, fits - ex)), cpx = amin #(0.025, ov)
						-- (and never under the floor of its own storey: no apron of an upper window hangs into the ceiling or
						-- the slab below it)
						local zFl = -99.0
						for k in ITQPB_Levels where k <= p[2] + 0.01 do zFl = amax #(zFl, k)
						local zA = amax #(-0.62, ITQPB_PlinthTop + 0.03 - p[2], zFl + 0.02 - p[2]), hasA = zA < -0.30
						local yb = if hasA then zA + 0.04 else amax #(-0.07, zA)
						local yCon = amax #(-0.22, zA)
						local arc = ar > 0.001, rc = amin #(0.065, pwd * 0.48), dCap = 0.14
						-- (a pilaster strip with no room for it - under 7 cm - is left out: no thin stick in a corner)
						local hasP = pwd >= 0.07
						local yh = if arc then h + ar + te + 0.15 else h + te + 0.15
						-- (over an arch the pilasters rise to the hood and carry it on their capitals: no colonnettes)
						local hP = if arc then yh else h
						-- sill
						fr = itqpbExtrude #(#([-(amin #(ex + 0.02, fits)), -0.07], [w + (amin #(ex + 0.02, fits)), -0.07], [w + (amin #(ex + 0.02, fits)), 0.0], [-(amin #(ex + 0.02, fits)), 0.0])) (translate (copy tmw) (nrm * (t / 2.0 - 0.02) * ITQPB_K)) 0.12 8 "ITQ_Sill" mat lay
						if fr != undefined then append objs fr
						if yCon < -0.10 then
							for k in #(-te, w + te - 0.10) do
							(
								fr = itqpbExtrude #(#([k, yCon], [k + 0.10, yCon], [k + 0.10, -0.07], [k, -0.07])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.09 8 "ITQ_Console" mat lay
								if fr != undefined then append objs fr
							)
						-- pilaster strips (down round the apron) and their capitals
						if hasP then for xx in #(#(-ex, -te), #(w + te, w + ex)) do
						(
							fr = itqpbExtrude #(#([xx[1], yb], [xx[2], yb], [xx[2], hP - 0.12], [xx[1], hP - 0.12])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.10 8 "ITQ_WinPilaster" mat lay
							if fr != undefined then append objs fr
							local c0 = if xx[1] < 0.0 then xx[1] - cpx else xx[1] - 0.025, c1 = if xx[1] < 0.0 then xx[2] + 0.025 else xx[2] + cpx
							fr = itqpbExtrude #(#([c0, hP - 0.12], [c1, hP - 0.12], [c1, hP], [c0, hP])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) dCap 8 "ITQ_WinCapital" mat lay
							if fr != undefined then append objs fr
						)
						-- no room for the pilasters: the hood is carried at each end by a console set on the edge of the
						-- architrave (it fits wherever the architrave does)
						if not hasP then
							for xx in #(#(-te - 0.03, -te + 0.06), #(w + te - 0.06, w + te + 0.03)) do
							(
								fr = itqpbExtrude #(#([xx[1], yh - 0.30], [xx[2], yh - 0.30], [xx[2], yh], [xx[1], yh])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.12 8 "ITQ_Console" mat lay
								if fr != undefined then append objs fr
								fr = itqpbExtrude #(#([xx[1] + 0.015, yh - 0.40], [xx[2] - 0.015, yh - 0.40], [xx[2] - 0.015, yh - 0.30], [xx[1] + 0.015, yh - 0.30])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.07 8 "ITQ_Console" mat lay
								if fr != undefined then append objs fr
							)
						-- the hood
						local e1 = ex + ov * 0.45, e2 = ex + ov
						fr = itqpbExtrude #(#([-e1, yh], [w + e1, yh], [w + e1, yh + 0.06], [-e1, yh + 0.06])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) (amax #(0.14, dCap + 0.01)) 8 "ITQ_WinHood" mat lay
						if fr != undefined then append objs fr
						fr = itqpbExtrude #(#([-e2, yh + 0.06], [w + e2, yh + 0.06], [w + e2, yh + 0.12], [-e2, yh + 0.12])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) (amax #(0.20, dCap + 0.07)) 8 "ITQ_WinHood" mat lay
						if fr != undefined then append objs fr
						-- over an arch: a small round colonnette on each capital, carrying the hood
						if false then
							for xc in #(-te - pwd / 2.0, w + te + pwd / 2.0) do
							(
								local cq = itqpbOP tmw xc 0.0 (t / 2.0 + 0.085 + rc)
								itqpbColonnette [cq.x, cq.y] (p[2] + h) (yh - h) rc
							)
						-- the apron: a panel between the pilasters from the sill down, on a moulded base band
						if hasA then
						(
							fr = itqpbExtrude #(#([-te, yb], [w + te, yb], [w + te, -0.07], [-te, -0.07])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.04 8 "ITQ_WinApron" mat lay
							if fr != undefined then append objs fr
							local eb = amin #(ex + 0.03, fits)
							fr = itqpbExtrude #(#([-eb, zA], [w + eb, zA], [w + eb, yb], [-eb, yb])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.13 8 "ITQ_WinApron" mat lay
							if fr != undefined then append objs fr
							if (-0.27) - (yb + 0.05) >= 0.10 then
							(
								fr = itqpbExtrude #(#([-te + 0.13, yb + 0.05], [w + te - 0.13, yb + 0.05], [w + te - 0.13, -0.27], [-te + 0.13, -0.27])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.065 8 "ITQ_WinApron" mat lay
								if fr != undefined then append objs fr
							)
						)
					)
					else
					(
						fr = itqpbExtrude #(#([-0.05, -0.04], [w + 0.05, -0.04], [w + 0.05, 0.0], [-0.05, 0.0])) (translate (copy tmw) (nrm * (t / 2.0 - 0.02) * ITQPB_K)) 0.07 8 "ITQ_Sill" mat lay
						if fr != undefined then append objs fr
					)
				)
				if trimE > 0.001 then
				(
					fr = itqpbExtrude #(itqpbBandRing w h ar trimE) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.09 8 "ITQ_Surround" mat lay
					if fr != undefined then append objs fr
					-- classic: a two-step architrave (an outer fillet band, a deep reveal moulding inside)
					if style == #classic then
					(
						fr = itqpbExtrude #(itqpbBandRing (w + 2 * trimE) h (if ar > 0.001 then ar + trimE else 0.0) 0.05) (translate (copy tmw) ((nrm * (t / 2.0) - u * trimE) * ITQPB_K)) 0.05 8 "ITQ_Surround" mat lay
						if fr != undefined then append objs fr
						fr = itqpbExtrude #(itqpbBandRing (w - 0.04) h (amax #(0.0, ar - 0.02)) 0.04) (translate (copy tmw) ((nrm * (t / 2.0) + u * 0.02) * ITQPB_K)) 0.13 8 "ITQ_Surround" mat lay
						if fr != undefined then append objs fr
					)
					if style == #classic then
					(
						if ar > 0.001 then
						(
							-- keystone at the crown of the arch, a scrolled console shape
							fr = itqpbExtrude #(#([w / 2.0 - 0.10, h + ar - 0.04], [w / 2.0 + 0.10, h + ar - 0.04], [w / 2.0 + 0.16, h + ar + trimE + 0.10], [w / 2.0 - 0.16, h + ar + trimE + 0.10])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.11 8 "ITQ_Keystone" mat lay
							if fr != undefined then append objs fr
							fr = itqpbExtrude #(#([w / 2.0 - 0.19, h + ar + trimE + 0.10], [w / 2.0 + 0.19, h + ar + trimE + 0.10], [w / 2.0 + 0.19, h + ar + trimE + 0.15], [w / 2.0 - 0.19, h + ar + trimE + 0.15])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.13 8 "ITQ_Keystone" mat lay
							if fr != undefined then append objs fr
							-- impost blocks at the spring of the arch, on both sides
							for xi in #(#(-trimE - 0.05, 0.02), #(w - 0.02, w + trimE + 0.05)) do
							(
								fr = itqpbExtrude #(#([xi[1], h - 0.12], [xi[2], h - 0.12], [xi[2], h], [xi[1], h])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.08 8 "ITQ_Impost" mat lay
								if fr != undefined then append objs fr
							)
						)
						else
						(
							-- flat head: a frieze and a small cornice (hood) over the architrave
							fr = itqpbExtrude #(#([-trimE - 0.02, h + trimE], [w + trimE + 0.02, h + trimE], [w + trimE + 0.02, h + trimE + 0.07], [-trimE - 0.02, h + trimE + 0.07])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.07 8 "ITQ_Hood" mat lay
							if fr != undefined then append objs fr
							fr = itqpbExtrude #(#([-trimE - 0.08, h + trimE + 0.07], [w + trimE + 0.08, h + trimE + 0.07], [w + trimE + 0.08, h + trimE + 0.15], [-trimE - 0.08, h + trimE + 0.15])) (translate (copy tmw) (nrm * (t / 2.0) * ITQPB_K)) 0.13 8 "ITQ_Hood" mat lay
							if fr != undefined then append objs fr
						)
					)
				)
			)
		)
		-- an open passage (no frame): its reveal and the soffit of its arch are lined right through the wall, faces
		-- turned into the opening - the passage is a finished, closed vault, never a hollow seen from below
		if kind == "pass" then
		(
			local pr2 = #([0.003, 0.0], [0.003, h])
			if ar > 0.001 then
			(
				local k8, t8
				for k8 = 0 to 24 do (t8 = 180.0 - 180.0 * k8 / 24; append pr2 [w / 2.0 + (ar - 0.003) * (cos t8), h + (ar - 0.003) * (sin t8)])
			)
			else (append pr2 [0.003, h - 0.003]; append pr2 [w - 0.003, h - 0.003])
			append pr2 [w - 0.003, h]; append pr2 [w - 0.003, 0.0]
			local i8
			for i8 = 1 to pr2.count - 1 do
			(
				local qa = pr2[i8], qb = pr2[i8 + 1], mm = (pr2[i8] + pr2[i8 + 1]) / 2.0
				if (distance qa qb) < 0.0005 then continue
				local inw = if ar > 0.001 and mm.y > h + 0.001 then itqpbU2 ([w / 2.0, h] - mm) else (if mm.x < w / 2.0 then [1.0, 0.0] else [-1.0, 0.0])
				if ar < 0.001 and abs (mm.y - (h - 0.003)) < 0.002 then inw = [0.0, -1.0]
				-- (a level piece of the soffit - the spring of a segmental arch - faces down)
				if abs (qa.y - qb.y) < 0.001 and mm.y > 0.5 then inw = [0.0, -1.0]
				local wv = tmw.row1 * inw.x + tmw.row2 * inw.y
				itqpbQuad (itqpbOP tmw qa.x qa.y (t / 2.0)) (itqpbOP tmw qb.x qb.y (t / 2.0)) (itqpbOP tmw qb.x qb.y (-t / 2.0)) (itqpbOP tmw qa.x qa.y (-t / 2.0)) 1 (wv / ITQPB_K)
			)
		)
		if kind == "pass" and trimE > 0.001 and (isExt or info[12]) then
		(
			local faces = if info[12] then #(1, -1) else #(1)
			for sd in faces do
			(
				local tmf = copy tmw
				if sd < 0 then tmf = matrix3 (-u) [0, 0, 1] (-nrm) ((org + u * w) * ITQPB_K)
				-- the surround stays on the wall of this face: as wide as the wall beside the opening on both sides
				-- (it never runs past the end of the wall into the next room)
				local zSm = p[2] + amin #(h / 2.0, 1.0)
				local bwS = amin #(trimE, (itqpbFreeRun tmf 0.0 (-1) t zSm wallG (trimE + 0.02)) - 0.005, (itqpbFreeRun tmf w 1 t zSm wallG (trimE + 0.02)) - 0.005)
				if bwS < 0.03 then continue
				fr = itqpbExtrude #(itqpbBandRing w h ar bwS) (translate (copy tmf) (tmf.row3 * (t / 2.0) * ITQPB_K)) 0.05 8 "ITQ_Surround" mat lay
				if fr != undefined then append objs fr
				if style == #classic and ar > 0.001 then
				(
					fr = itqpbExtrude #(#([w / 2.0 - 0.09, h + ar - 0.02], [w / 2.0 + 0.09, h + ar - 0.02], [w / 2.0 + 0.14, h + ar + trimE + 0.08], [w / 2.0 - 0.14, h + ar + trimE + 0.08])) (translate (copy tmf) (tmf.row3 * (t / 2.0) * ITQPB_K)) 0.09 8 "ITQ_Keystone" mat lay
					if fr != undefined then append objs fr
				)
			)
		)
	)
	-- glazing bars, door panels and ironwork collected while building the openings
	o = itqpbFlush "ITQ_Glazing_Ironwork" mat lay
	if o != undefined then append objs o
	-- wall around every opening. The DXF standard draws an opening as a gap in the wall solid: the tool builds the wall
	-- below the sill and above the head (with the arch) inside that gap, up to the real wall on its sides. A wall drawn
	-- straight through an opening is cut instead (boolean).
	local nFill = 0, nWarn = 0, sideA, sideB, span, spanS, cen, zTop, ring, mineCut = #(), oldQ = GetQuietMode()
	SetQuietMode true
	itqpbReset()
	-- the wall around every opening, built in its gap: only in the wall groups that have this gap AND reach the
	-- opening's own height (a wall group of another storey with another layout is never used), and never over
	-- any opening whose plan rectangle meets this one (windows stacked over each other, a stair window between two
	-- storeys). Each opening builds the wall under it (when nothing is under it) and over its head (arch included)
	-- up to the next opening or the top of the wall: every piece is built once.
	local ivs, wallIv, lo, hi, cur, nxt, blk, below, c5, ov
	for c4 in cuts do
	(
		cen = [(c4[6][1] + c4[6][3]) / 2.0, (c4[6][2] + c4[6][4]) / 2.0]
		if (itqpbWallSpan cen (c4[7] + 0.05) grp) != undefined then (append mineCut c4; continue)
		local uu = [c4[1].row1.x, c4[1].row1.y]
		ivs = #()
		for d in #(0.06, 0.15, 0.30) while ivs.count == 0 do
		(
			sideA = cen - uu * (c4[2] / 2.0 + d); sideB = cen + uu * (c4[2] / 2.0 + d)
			for g in grp where g[1] <= 2 and g[2] < c4[8] - 0.005 and g[2] + g[3] > c4[7] + 0.005 and not (itqpbInGroup cen g) and ((itqpbInGroup sideA g) or (itqpbInGroup sideB g)) do append ivs [g[2], g[2] + g[3]]
		)
		if ivs.count == 0 then (nWarn += 1; append ITQPB_Log ("No wall beside opening at " + (cen as string)); continue)
		qsort ivs itqpbCmpX
		wallIv = #(ivs[1])
		for i = 2 to ivs.count do
			if ivs[i].x <= wallIv[wallIv.count].y + 0.01 then wallIv[wallIv.count] = [wallIv[wallIv.count].x, amax #(wallIv[wallIv.count].y, ivs[i].y)]
			else append wallIv ivs[i]
		-- the openings this one meets in plan (itself included)
		blk = #()
		for c5 in cuts do
		(
			ov = (amin #(c5[6][3], c4[6][3])) - (amax #(c5[6][1], c4[6][1]))
			local ovy = (amin #(c5[6][4], c4[6][4])) - (amax #(c5[6][2], c4[6][2]))
			if ov > 0.01 and ovy > 0.01 then append blk c5
		)
		for iv in wallIv where iv.x < c4[8] - 0.005 and iv.y > c4[7] + 0.005 do
		(
			lo = iv.x; hi = iv.y
			-- under a stair flight the wall over the opening stops under the flight (ZT=)
			if c4.count >= 10 and c4[10] > 0.01 then hi = amin #(hi, c4[10])
			-- under it: only when no other opening is under it in this wall
			below = for c5 in blk where c5 != c4 and c5[8] <= c4[7] + 0.005 and c5[8] > lo + 0.005 collect c5
			if below.count == 0 and c4[7] - lo > 0.005 then
			(
				ring = #([0.0, lo - c4[7]], [c4[2], lo - c4[7]], [c4[2], 0.0], [0.0, 0.0])
				o = itqpbExtrude #(ring) (translate (copy c4[1]) ((c4[1].row3) * (-(c4[5] / 2.0) * ITQPB_K))) c4[5] 1 "ITQ_WallFill" mat lay
				if o != undefined then (append walls o; nFill += 1)
			)
			-- over it: up to the next opening above it or the top of the wall
			nxt = hi
			for c5 in blk where c5 != c4 and c5[7] >= c4[8] - 0.005 and c5[7] < nxt do nxt = c5[7]
			if nxt - c4[8] > 0.005 then
			(
				ring = itqpbHeadRing c4[2] c4[3] c4[4] (nxt - c4[7])
				o = itqpbExtrude #(ring) (translate (copy c4[1]) ((c4[1].row3) * (-(c4[5] / 2.0) * ITQPB_K))) c4[5] 1 "ITQ_WallFill" mat lay
				if o != undefined then (append walls o; nFill += 1)
			)
			else if c4[8] > hi + 0.01 and iv == wallIv[wallIv.count] then (nWarn += 1; append ITQPB_Log ("Opening head above the wall top at " + (cen as string)))
		)
	)
	-- one object for all the infill pieces of the same material
	local fills = for o in walls where isValidNode o and matchPattern o.name pattern:"ITQ_WallFill*" collect o
	if fills.count > 1 then
	(
		-- attach without materials: meshop.attach condenses a shared multi-material down to the IDs it sees
		for o in fills do o.material = undefined
		for i = 2 to fills.count do (meshop.attach fills[1] fills[i]; deleteItem walls (findItem walls fills[i]))
		fills[1].material = mat
		fills[1].name = "ITQ_Walls_OpeningFill"
	)
	-- walls drawn through an opening (no gap in the DXF): boolean cut of that wall group only. The result is checked
	-- (same bounds, enough faces); a failed boolean keeps the wall whole and is reported, it never breaks the model
	if cutOpen and mineCut.count > 0 then
	(
		for wi = 1 to wallG.count where isValidNode walls[wi] do
		(
			local g2 = wallG[wi], wl = walls[wi], mine = #(), bk, b0, b1, nf0
			for c4 in mineCut where c4[7] < g2[2] + g2[3] - 0.01 and c4[8] > g2[2] + 0.01 and (itqpbInGroup [(c4[6][1] + c4[6][3]) / 2.0, (c4[6][2] + c4[6][4]) / 2.0] g2) do append mine c4
			if mine.count > 0 then
			(
				cutter = undefined
				for c4 in mine do
				(
					prof = itqpbProfile c4[2] c4[3] c4[4] 0.0 0.002
					o = itqpbExtrude #(prof) (translate (copy c4[1]) ((c4[1].row3) * (-(c4[5] / 2.0 + 0.15) * ITQPB_K))) (c4[5] + 0.3) 10 "ITQ_Cut" mat undefined
					if o != undefined then (o.material = undefined; if cutter == undefined then cutter = o else (meshop.attach cutter o))
				)
				if cutter != undefined then
				(
					bk = copy wl; bk.isHidden = true
					b0 = #(wl.min, wl.max); nf0 = getNumFaces wl
					hit = false
					try (ProBoolean.createBooleanObjects wl cutter 2 2 0; convertToMesh wl; hit = true) catch (append ITQPB_Log ("Boolean failed on " + wl.name + ": " + (getCurrentException())))
					if hit then
					(
						b1 = #(wl.min, wl.max)
						if (distance b0[1] b1[1]) > 0.01 * ITQPB_K or (distance b0[2] b1[2]) > 0.01 * ITQPB_K or (getNumFaces wl) < nf0 then hit = false
					)
					if hit then (delete bk; nCut += mine.count)
					else
					(
						try (delete wl) catch (); try (delete cutter) catch ()
						bk.isHidden = false; bk.name = wallG[wi][1] as string; walls[wi] = bk
						bk.name = uniqueName "ITQ_Walls_"
						append ITQPB_Log ("Openings not cut (draw them as gaps in the wall): " + (mine.count as string) + " in " + bk.name)
					)
				)
			)
		)
	)
	SetQuietMode oldQ
	append ITQPB_Log ("Wall infill pieces " + (nFill as string) + ", openings cut " + (mineCut.count as string) + ", warnings " + (nWarn as string))
	-- 2b) classic facade ornaments along the ITQ-OUTLINE rings (exterior face of every storey)
	if style == #classic then
	(
		ITQPB_PlinthRings = #()
		for p in ITQPB_Polys where p[6] and matchPattern p[1] pattern:"*ITQ*OUTLINE*" and p[3] > 0.001 do
		(
			r = itqpbClean (itqpbRing p)
			if (itqpbArea r) < 0 then r = itqpbRev r
			if r.count >= 3 then
			(
				-- ITQ-OUTLINE-PLINTH: the one continuous plinth line round the building (drawn alone)
				if matchPattern p[1] pattern:"*OUTLINE-PLINTH*" then append ITQPB_PlinthRings r
				else append outl #(r, p[2], p[2] + p[3], (matchPattern p[1] pattern:"*OUTLINE-BASE*"))
			)
		)
		if outl.count == 0 then append ITQPB_Log "Classic: no ITQ-OUTLINE rings, no cornices / courses"
		-- a pilaster standing out of a facade (a column of the wall): the stone courses stop on both sides of it, the
		-- pilaster has its own dress (base, panel, capital)
		ITQPB_PilCuts = #()
		for p in ITQPB_Polys where p[6] and matchPattern p[1] pattern:"*ITQ*PILASTER*" and p[4].count == 4 do
		(
			local xs = for q in p[4] collect q.x, ys = for q in p[4] collect q.y, zm = p[2] + p[3] / 2.0, outside = false
			for q in p[4] do
			(
				local inAny = false
				for o5 in outl where zm > o5[2] and zm < o5[3] and (itqpbInRing q o5[1]) do inAny = true
				if not inAny then outside = true
			)
			if outside then
				for ax in #(true, false) do
				(
					local uu = if ax then [1, 0, 0] else [0, 1, 0]
					local ww = if ax then (amax xs) - (amin xs) else (amax ys) - (amin ys)
					local tt = if ax then (amax ys) - (amin ys) else (amax xs) - (amin xs)
					append ITQPB_PilCuts #(matrix3 uu [0, 0, 1] (cross uu [0, 0, 1]) [0, 0, 0], ww, p[3], 0.0, tt, #(amin xs, amin ys, amax xs, amax ys), p[2], p[2] + p[3], 0.03, false)
				)
		)
		-- the plinth stops at the entrances: the steps in front of a door / a passage (ITQ-STEP) and the ground
		-- terraces and steps outside the building (ITQ-SLAB standing on the ground, no higher than the plinth, out
		-- of every ring of the building and of its garden walls) - it never runs across their risers or under a
		-- threshold
		ITQPB_EntCuts = #()
		for p in ITQPB_Polys where p[6] and p[4].count >= 3 and ((matchPattern p[1] pattern:"*ITQ*STEP*") or ((matchPattern p[1] pattern:"*ITQ*SLAB*") and p[2] < ITQPB_GZ + 0.03 and p[2] + p[3] < ITQPB_PlinthTop + 0.03)) do
		(
			local xs = for q in p[4] collect q.x, ys = for q in p[4] collect q.y
			local cq = [((amin xs) + (amax xs)) / 2.0, ((amin ys) + (amax ys)) / 2.0], inB = false
			if matchPattern p[1] pattern:"*ITQ*SLAB*" then
				for o5 in outl where o5[2] < ITQPB_GZ + 0.05 and (itqpbInRing cq o5[1]) do inB = true
			if not inB then
				for ax in #(true, false) do
				(
					local uu = if ax then [1, 0, 0] else [0, 1, 0]
					local ww = if ax then (amax xs) - (amin xs) else (amax ys) - (amin ys)
					local tt = if ax then (amax ys) - (amin ys) else (amax xs) - (amin xs)
					append ITQPB_EntCuts #(matrix3 uu [0, 0, 1] (cross uu [0, 0, 1]) [0, 0, 0], ww, (p[2] + p[3]) - (ITQPB_GZ - 0.10), 0.0, tt, #(amin xs, amin ys, amax xs, amax ys), ITQPB_GZ - 0.10, p[2] + p[3], 0.0, false)
				)
		)
		-- (and at the pedestal of every column standing on the ground: the plinth stops on each side of it)
		local nped = 0
		for p in ITQPB_Polys where p[6] and p[4].count == 4 and p[2] < ITQPB_GZ + 0.05 and p[3] > 1.0 and ((matchPattern p[1] pattern:"*ITQ*PIER-N*") or (matchPattern p[1] pattern:"*ITQ*PILASTER*")) do
		(
			local xs = for q in p[4] collect q.x, ys = for q in p[4] collect q.y, gq = 0.12
			local rx = #((amin xs) - gq, (amin ys) - gq, (amax xs) + gq, (amax ys) + gq)
			for ax in #(true, false) do
			(
				local uu = if ax then [1, 0, 0] else [0, 1, 0]
				local ww = if ax then rx[3] - rx[1] else rx[4] - rx[2]
				local tt = if ax then rx[4] - rx[2] else rx[3] - rx[1]
				append ITQPB_EntCuts #(matrix3 uu [0, 0, 1] (cross uu [0, 0, 1]) [0, 0, 0], ww, ITQPB_PlinthTop + 0.10 - (ITQPB_GZ - 0.10), 0.0, tt, rx, ITQPB_GZ - 0.10, ITQPB_PlinthTop + 0.10, 0.0, false)
			)
			nped += 1
		)
		append ITQPB_Log ("Plinth stops at " + (((ITQPB_EntCuts.count / 2) - nped) as string) + " entrance steps / terraces and " + (nped as string) + " column pedestals")
		orn = itqpbClassic outl pars cuts mat lay
		if orn != undefined then (append objs orn; itqpbOrnCheck orn)
	)
	-- 3) stairs
	itqpbReset()
	for p in ITQPB_Polys where p[6] and matchPattern p[1] pattern:"*ITQ*STAIR*" and p[4].count == 4 do itqpbFlight p p[2] p[3]
	-- solids given as faces (3DFACE on ITQ-FACE-<material id>): stairs with sloped soffits and the like
	for f in ITQPB_Faces where matchPattern f[1] pattern:"*ITQ*FACE*" do
	(
		local q = f[2], fm = 9, ix = findString f[1] "FACE-"
		if ix != undefined then (fm = (itqpbNum (substring f[1] (ix + 5) (-1))) as integer; if fm < 1 then fm = 9)
		local nn = cross (q[2] - q[1]) (q[3] - q[1])
		if (length nn) < 1e-9 then continue
		if (distance q[3] q[4]) < 1e-5 then itqpbTri q[1] q[2] q[3] fm nn else itqpbQuad q[1] q[2] q[3] q[4] fm nn
	)
	o = itqpbFlush "ITQ_Stairs" mat lay
	if o != undefined then append objs o
	-- balustrades (open polylines on ITQ-RAIL) and free-standing columns (circles on ITQ-COLUMN)
	itqpbReset()
	ITQPB_RailEnds = #(); ITQPB_LevelEnds = #()
	for p in ITQPB_Polys where (not p[6]) and matchPattern p[1] pattern:"*ITQ*RAIL*" and p[4].count >= 2 do
	(
		append ITQPB_RailEnds [p[4][1].x, p[4][1].y, p[2]]; append ITQPB_RailEnds [p[4][p[4].count].x, p[4][p[4].count].y, p[2] + p[3]]
		append ITQPB_LevelEnds [p[4][1].x, p[4][1].y, p[2]]; append ITQPB_LevelEnds [p[4][p[4].count].x, p[4][p[4].count].y, p[2] + p[3]]
	)
	ITQPB_SlopeEnds = #()
	for p in ITQPB_Poly3 where matchPattern p[1] pattern:"*ITQ*RAIL*" and p[2].count >= 2 do
	(
		append ITQPB_RailEnds p[2][1]; append ITQPB_RailEnds p[2][p[2].count]
		if abs (p[2][p[2].count].z - p[2][1].z) > 0.3 then (append ITQPB_SlopeEnds p[2][1]; append ITQPB_SlopeEnds p[2][p[2].count])
	)
	for p in ITQPB_Polys where (not p[6]) and matchPattern p[1] pattern:"*ITQ*RAIL*" and p[4].count >= 2 do
	(
		-- ITQ-RAIL-H<cm>: a rail of that height (on a curb); otherwise 0.95 m
		local rh = 0.95, ix = findString (toUpper p[1]) "RAIL-H"
		if ix != undefined then rh = (itqpbNum (substring p[1] (ix + 6) (-1))) / 100.0
		if rh < 0.3 then rh = 0.95
		if style == #classic then itqpbIronPath p[4] p[2] p[3] rh glass:(matchPattern p[1] pattern:"*RAIL-G*") else itqpbRail p[4] p[2] p[3] false
	)
	for p in ITQPB_Poly3 where matchPattern p[1] pattern:"*ITQ*RAIL*" do
	(
		local rh = 0.95, ix = findString p[1] "RAIL-H", p2 = for q in p[2] collect [q.x, q.y], zq = for q in p[2] collect q.z
		if ix != undefined then rh = (itqpbNum (substring p[1] (ix + 6) (-1))) / 100.0
		if rh < 0.3 then rh = 0.95
		if style == #classic then itqpbIronPathZ p2 zq rh glass:(matchPattern p[1] pattern:"*RAIL-G*")
		else (for i = 1 to p2.count - 1 do itqpbRail #(p2[i], p2[i + 1]) zq[i] (zq[i + 1] - zq[i]) false)
	)
	for p in ITQPB_Polys where (not p[6]) and matchPattern p[1] pattern:"*ITQ*SCREEN*" and p[4].count >= 2 and p[3] > 0.3 do
	(
		-- ITQ-SCREEN-E<cm>: the height at its end (quarter circle from the full height at its first point)
		local he = p[3], ix = findString p[1] "SCREEN-E"
		if ix != undefined then he = (itqpbNum (substring p[1] (ix + 8) (-1))) / 100.0
		itqpbScreen p[4] p[2] p[3] he
	)
	-- wall projections in reception spaces / facades (ITQ-PILASTER): a classic dress 12 mm proud of the wall
	if style == #classic then
		for p in ITQPB_Polys where p[6] and matchPattern p[1] pattern:"*ITQ*PILASTER*" and p[4].count == 4 and p[3] > 0.5 do
		(
			local xs = for q in p[4] collect q.x, ys = for q in p[4] collect q.y, zm = p[2] + p[3] / 2.0, outside = false
			for q in p[4] do
			(
				local inAny = false
				for o5 in outl where zm > o5[2] and zm < o5[3] and (itqpbInRing q o5[1]) do inAny = true
				if not inAny then outside = true
			)
			-- (a pilaster of the facade: the full classic dress; inside the house: the one simple order of the interior)
			-- (outside the entrances the facade columns are neo-classic: plain, quiet)
			if outside then itqpbPierNeo #((amin xs) - 0.012, (amin ys) - 0.012, (amax xs) + 0.012, (amax ys) + 0.012) p[2] p[3] base:true cap:true g4:#(0.04, 0.04, 0.04, 0.04) pedG:#(0.12, 0.12, 0.12, 0.12)
			else itqpbPierSimple #((amin xs) - 0.012, (amin ys) - 0.012, (amax xs) + 0.012, (amax ys) + 0.012) p[2] p[3]
		)
	-- glazed grilles closing a gap (ITQ-GRILLE: open polyline, elevation = bottom, thickness = height): the same
	-- ironwork with clear glass
	for p in ITQPB_Polys where (not p[6]) and matchPattern p[1] pattern:"*ITQ*GRILLE*" and p[4].count >= 2 and p[3] > 0.1 do
		for i = 1 to p[4].count - 1 do itqpbScreen #(p[4][i], p[4][i + 1]) p[2] p[3] p[3] gm:5
	-- free-standing piers: classic columns (closed rectangles on ITQ-PIER)
	for p in ITQPB_Polys where p[6] and matchPattern p[1] pattern:"*ITQ*PIER*" and p[4].count == 4 and p[3] > 0.5 do
	(
		local xs = for q in p[4] collect q.x, ys = for q in p[4] collect q.y
		local r4 = #(amin xs, amin ys, amax xs, amax ys), zm4 = p[2] + p[3] / 2.0, ins4 = true
		-- (a pier standing inside the house - every corner inside a storey ring - takes the simple interior order)
		for q in p[4] do
		(
			local inAny = false
			for o5 in outl where zm4 > o5[2] and zm4 < o5[3] and (itqpbInRing q o5[1]) do inAny = true
			if not inAny then ins4 = false
		)
		-- ITQ-PIER-N[B][C][T]-G<x->-<y->-<x+>-<y+>: a neo-classic facade column (base / capital / belt, growth in cm)
		local up5 = toUpper p[1], ixN = findString up5 "PIER-N"
		if style == #classic and ixN != undefined then
		(
			local tk = filterString (substring up5 (ixN + 6) (-1)) "-", fl5 = if tk.count > 0 and tk[1][1] != "G" then tk[1] else "", g5 = #(0.10, 0.10, 0.10, 0.10)
			for t5 in tk where t5[1] == "G" do g5[1] = (itqpbNum (substring t5 2 (-1))) / 100.0
			local gi = 0
			for t5 in tk do (if t5[1] == "G" then gi = 1 else if gi > 0 and gi < 4 then (gi += 1; g5[gi] = (itqpbNum t5) / 100.0))
			itqpbPierNeo r4 p[2] p[3] base:((findString fl5 "B") != undefined) cap:((findString fl5 "C") != undefined) band:((findString fl5 "T") != undefined) g4:g5
		)
		else if style == #classic and ins4 and outl.count > 0 then itqpbPierSimple r4 p[2] p[3]
		else if style == #classic then itqpbPier r4 p[2] p[3]
		else itqpbPrism4 [r4[1], r4[2], 0] [r4[3], r4[2], 0] [r4[3], r4[4], 0] [r4[1], r4[4], 0] p[2] (p[2] + p[3]) 1
	)
	-- the entablature of a portal (ITQ-ENTABLATURE: its plan, elevation = bottom, thickness = height): architrave
	-- in two fasciae, a frieze, a bed moulding with dentils and the corona of the cornice
	for p in ITQPB_Polys where p[6] and matchPattern p[1] pattern:"*ITQ*ENTABL*" and p[4].count == 4 and p[3] > 0.3 do
	(
		local xs = for q in p[4] collect q.x, ys = for q in p[4] collect q.y, z0 = p[2], H = p[3]
		local x0 = amin xs, y0 = amin ys, x1 = amax xs, y1 = amax ys
		fn ebx x0 y0 x1 y1 i za zb = itqpbPrism4 [x0 + i, y0 + i, 0] [x1 - i, y0 + i, 0] [x1 - i, y1 - i, 0] [x0 + i, y1 - i, 0] za zb 8
		ebx x0 y0 x1 y1 0.10 z0 (z0 + H * 0.13)
		ebx x0 y0 x1 y1 0.08 (z0 + H * 0.13) (z0 + H * 0.29)
		ebx x0 y0 x1 y1 0.11 (z0 + H * 0.29) (z0 + H * 0.65)
		ebx x0 y0 x1 y1 0.07 (z0 + H * 0.65) (z0 + H * 0.70)
		ebx x0 y0 x1 y1 0.04 (z0 + H * 0.80) (z0 + H * 0.86)
		ebx x0 y0 x1 y1 0.0 (z0 + H * 0.86) (z0 + H)
		-- dentils on every face, under the corona
		local fc, s5, L5, d5, a5
		for fc in (itqpbFaces (x0 + 0.07) (y0 + 0.07) (x1 - 0.07) (y1 - 0.07) 0.0) do
		(
			L5 = distance fc[1] fc[2]; d5 = itqpbU2 (fc[2] - fc[1]); s5 = 0.06
			while s5 < L5 - 0.06 do
			(
				a5 = fc[1] + d5 * s5
				itqpbPrism4 [a5.x - d5.x * 0.025, a5.y - d5.y * 0.025, 0] [a5.x + d5.x * 0.025, a5.y + d5.y * 0.025, 0] [a5.x + d5.x * 0.025 + fc[3].x * 0.04, a5.y + d5.y * 0.025 + fc[3].y * 0.04, 0] [a5.x - d5.x * 0.025 + fc[3].x * 0.04, a5.y - d5.y * 0.025 + fc[3].y * 0.04, 0] (z0 + H * 0.70) (z0 + H * 0.80) 8
				s5 += 0.10
			)
		)
		-- a frieze panel with a rosette on the front
		append ITQPB_Log ("Portal entablature at " + (formattedPrint z0 format:".2f"))
	)
	for c4 in ITQPB_Circles where matchPattern c4[1] pattern:"*ITQ*RAILPOST*" and c4[4] > 0.05 do
	(
		-- a standard on a step: its plate whole on the tread (it slides back from the nosing if needed)
		-- the rail over the standard: its direction there (the plate square to it)
		local bestD = 9.0, q3, i3
		ITQPB_PDir = [1, 0]
		for q3 in ITQPB_Poly3 where matchPattern q3[1] pattern:"*ITQ*RAIL*" do
			for i3 = 1 to q3[2].count - 1 do
			(
				local a3 = [q3[2][i3].x, q3[2][i3].y], b3 = [q3[2][i3 + 1].x, q3[2][i3 + 1].y], ab = b3 - a3, L3 = length ab
				if L3 > 0.001 then
				(
					local t3 = amax #(0.0, amin #(1.0, (itqpbDot2 ([c4[2].x, c4[2].y] - a3) ab) / (L3 * L3)))
					local d3 = distance [c4[2].x, c4[2].y] (a3 + ab * t3)
					if d3 < bestD then (bestD = d3; ITQPB_PDir = ab / L3)
				)
			)
		local cq = itqpbTreadCentre [c4[2].x, c4[2].y] c4[2].z, dq
		if not (itqpbSeated cq c4[2].z) then
			for dq in #([1, 0], [-1, 0], [0, 1], [0, -1]) while not (itqpbSeated cq c4[2].z) do cq = itqpbSeat [c4[2].x, c4[2].y] c4[2].z dq
		local dup = false
		for q5 in ITQPB_PostAt where (distance [q5.x, q5.y] cq) < 0.30 and abs (q5.z - c4[2].z) < 0.40 do dup = true
		if not dup then (append ITQPB_PostAt [cq.x, cq.y, c4[2].z]; append ITQPB_PostDir ITQPB_PDir; itqpbStanchion cq c4[2].z c4[4])
	)
	for c4 in ITQPB_Circles where matchPattern c4[1] pattern:"*ITQ*COLUMN*" and c4[4] > 0.05 do itqpbColumn [c4[2].x, c4[2].y] c4[2].z c4[4] c4[3] (style == #classic)
	-- a column that goes on above a slab is one column from the ground up: the slab between them is wrapped in a
	-- square block (the width of the abacus and the plinth), with flutes on its faces and a moulded band at its
	-- top and bottom, so no corner of the abacus or of the plinth stands out of the slab
	if style == #classic then
		for c4 in ITQPB_Circles where matchPattern c4[1] pattern:"*ITQ*COLUMN*" and c4[4] > 0.05 do
			for c5 in ITQPB_Circles where matchPattern c5[1] pattern:"*ITQ*COLUMN*" and c5[4] > 0.05 and \
				(distance [c4[2].x, c4[2].y] [c5[2].x, c5[2].y]) < 0.03 and (c5[2].z - (c4[2].z + c4[4])) > 0.02 and (c5[2].z - (c4[2].z + c4[4])) < 0.80 do
			(
				local cq = [c4[2].x, c4[2].y], za = c4[2].z + c4[4], zb = c5[2].z, a = (amax #(c4[3], c5[3])) * 1.25, b2 = a + 0.025, k, j, f
				-- core block
				itqpbPrism4 [cq.x - a, cq.y - a, 0] [cq.x + a, cq.y - a, 0] [cq.x + a, cq.y + a, 0] [cq.x - a, cq.y + a, 0] za zb 8
				-- moulded bands: over the abacus and under the plinth (a fillet and a projecting band)
				itqpbPrism4 [cq.x - b2, cq.y - b2, 0] [cq.x + b2, cq.y - b2, 0] [cq.x + b2, cq.y + b2, 0] [cq.x - b2, cq.y + b2, 0] za (za + 0.05) 8
				itqpbPrism4 [cq.x - b2, cq.y - b2, 0] [cq.x + b2, cq.y - b2, 0] [cq.x + b2, cq.y + b2, 0] [cq.x - b2, cq.y + b2, 0] (zb - 0.05) zb 8
				itqpbPrism4 [cq.x - a - 0.012, cq.y - a - 0.012, 0] [cq.x + a + 0.012, cq.y - a - 0.012, 0] [cq.x + a + 0.012, cq.y + a + 0.012, 0] [cq.x - a - 0.012, cq.y + a + 0.012, 0] (za + 0.05) (za + 0.07) 8
				itqpbPrism4 [cq.x - a - 0.012, cq.y - a - 0.012, 0] [cq.x + a + 0.012, cq.y - a - 0.012, 0] [cq.x + a + 0.012, cq.y + a + 0.012, 0] [cq.x - a - 0.012, cq.y + a + 0.012, 0] (zb - 0.07) (zb - 0.05) 8
				-- flutes: vertical fillets on the four faces between the bands
				if (zb - za) > 0.16 then
					for f in #([1, 0], [-1, 0], [0, 1], [0, -1]) do
					(
						local t = [-f.y, f.x], n = 5
						for j = 1 to n do
						(
							local u = -a + 2.0 * a * j / (n + 1), m = cq + f * a + t * u
							itqpbPrism4 [m.x - t.x * 0.009, m.y - t.y * 0.009, 0] [m.x + t.x * 0.009, m.y + t.y * 0.009, 0] [m.x + t.x * 0.009 + f.x * 0.012, m.y + t.y * 0.009 + f.y * 0.012, 0] [m.x - t.x * 0.009 + f.x * 0.012, m.y - t.y * 0.009 + f.y * 0.012, 0] (za + 0.075) (zb - 0.075) 8
						)
					)
			)
	o = itqpbFlush "ITQ_Balustrades_Columns" mat lay
	if o != undefined then append objs o
	for o in objs where isValidNode o do o.parent = root
	-- every object as Editable Poly: the hidden diagonals merge, faces are quads / clean polygons
	for o in (objs + walls) where isValidNode o and (canConvertTo o Editable_Poly) do (try (convertToPoly o) catch (append ITQPB_Log ("Poly conversion skipped: " + o.name)))
	for o in walls where isValidNode o do o.parent = root
	itqpbPostCheck()
	append ITQPB_Log ("Read " + (ITQPB_Polys.count as string) + " polylines, " + (ITQPB_Texts.count as string) + " texts; openings " + (nOpen as string) + ", cut in walls " + (nCut as string) + "; " + (((timeStamp() - t0) / 1000.0) as string) + " s")
	for s in ITQPB_Log do format "ITQ Plan Build: %\n" s
	select root
	completeRedraw()
	root
)

/* ================= panel ================= */
/* ================= Revit plans -> ITQ layers ================= */
-- Revit (or any CAD on the AIA layers: A-WALL, I-WALL, A-DOOR, A-GLAZ, A-GLAZ-CURT, A-COLS) exports every floor plan view
-- to its own DXF. The reader (ITQ_RevitCore, C#, next to these scripts) turns them into one DXF on the ITQ layers:
-- walls from the pairs of facing wall lines, doors / windows / curtain panels from the blocks, columns, a slab under
-- every storey and a roof on top. The plans carry no levels: every storey gets its level and height from the list.
global ITQPB_RvtOK = false, ITQPB_RvtErr = ""
fn itqpbRvtLoad =
(
	if ITQPB_RvtOK then return true
	local dll = (getDir #userScripts) + "\\ITQAN\\ITQ_RevitCore_4.dll"
	if not (doesFileExist dll) then (ITQPB_RvtErr = "ITQ_RevitCore_4.dll is missing from the ITQAN scripts folder (reinstall ITQAN Tools)."; return false)
	try (dotNet.loadAssembly dll; ITQPB_RvtOK = true) catch (ITQPB_RvtErr = getCurrentException())
	ITQPB_RvtOK
)
-- the list of storeys: one line a storey - "file | level | height" (meters); plans sorted by name, 3.0 m storeys
fn itqpbRvtList files =
(
	local s = "", z = 0.0, f
	sort files
	for f in files do (s += f + " | " + (z as string) + " | 3.0\r\n"; z += 3.0)
	s
)
fn itqpbRvtConvert listText outPath =
(
	if not (itqpbRvtLoad()) then return ("error: " + ITQPB_RvtErr)
	local spec = "", ln, a, n = 0
	for ln in (filterString listText "\r\n") do
	(
		a = filterString ln "|"
		if a.count >= 3 then
		(
			local f = trimLeft (trimRight a[1]), z = (trimLeft (trimRight a[2])) as float, h = (trimLeft (trimRight a[3])) as float
			if z == undefined or h == undefined or h <= 0.0 then return ("error: level / height is not a number in: " + ln)
			if not (doesFileExist f) then return ("error: file not found: " + f)
			spec += f + "|" + (formattedPrint z format:".4f") + "|" + (formattedPrint h format:".4f") + "\n"
			n += 1
		)
	)
	if n == 0 then return "error: the list has no storeys (file | level | height)."
	try ((dotNetClass "ITQRevit4.Reader").Convert spec outPath) catch ("error: " + (getCurrentException()))
)

rollout ITQ_PlanBuild "ITQ Plan Build" width:300
(
	label l1 "A building from CAD plans (DXF on the ITQ layers)" align:#left
	label l2 "Each closed polyline: elevation = base, thickness = height." align:#left
	edittext etPath "" width:200 across:2 readOnly:true
	button btnPick "DXF..." width:70 align:#right
	checkbox chkCut "Walls around the openings (and cut walls drawn through them)" checked:true
	checkbox chkFr "Frames, glass, doors, sills, surrounds" checked:true
	dropdownlist ddStyle "Facade style" items:#("From the drawing (STYLE text)", "Modern (plain)", "Classic (cornices, courses, quoins, architraves)") selection:1
	button btnGo "Build" width:270 height:30
	label lInfo "" align:#left height:44
	button btnHelp "Layers and texts (help)" width:270
	group "From Revit plans (each floor plan exported as DXF)"
	(
		button btnRvt "Plans..." width:70 across:2 align:#left
		label lRvt "file | level | height (m), one storey a line" align:#left offset:[-60, 3]
		edittext etRvt "" height:90 width:270
		button btnRvtGo "Read the plans and build" width:270 height:26
	)
	on btnRvt pressed do
	(
		local dlg = dotNetObject "System.Windows.Forms.OpenFileDialog"
		dlg.Filter = "DXF (*.dxf)|*.dxf"
		dlg.Multiselect = true
		dlg.Title = "Revit floor plans (DXF, one file a storey)"
		if (dlg.ShowDialog()).ToString() == "OK" then etRvt.text = itqpbRvtList (for f in dlg.FileNames collect f)
	)
	on btnRvtGo pressed do
	(
		local ls = filterString etRvt.text "\r\n", first = undefined, a
		for l in ls while first == undefined do (a = filterString l "|"; if a.count >= 3 then first = trimLeft (trimRight a[1]))
		if first == undefined then (messageBox "Pick the plans first (Plans...)." title:"ITQ Plan Build")
		else
		(
			local outP = (getFilenamePath first) + (getFilenameFile first) + "_ITQ.dxf"
			local res = itqpbRvtConvert etRvt.text outP
			if matchPattern res pattern:"error*" then (messageBox res title:"ITQ Plan Build")
			else
			(
				etPath.text = outP
				local r = undefined
				undo "ITQ Plan Build" on (r = ITQ_PlanBuild_Run outP cutOpen:chkCut.checked frames:chkFr.checked style:(#(#auto, #modern, #classic)[ddStyle.selection]))
				lInfo.text = if ITQPB_Log.count > 0 then ITQPB_Log[ITQPB_Log.count] else ""
				if r != undefined then (max zoomext sel all)
			)
		)
	)
	on btnPick pressed do
	(
		local f = getOpenFileName caption:"CAD plans (DXF)" types:"DXF (*.dxf)|*.dxf|All|*.*|"
		if f != undefined then etPath.text = f
	)
	on btnGo pressed do
	(
		if not doesFileExist etPath.text then (messageBox "Pick a DXF file first (save the DWG as DXF in AutoCAD)." title:"ITQ Plan Build")
		else
		(
			local r = undefined
			undo "ITQ Plan Build" on (r = ITQ_PlanBuild_Run etPath.text cutOpen:chkCut.checked frames:chkFr.checked style:(#(#auto, #modern, #classic)[ddStyle.selection]))
			lInfo.text = if ITQPB_Log.count > 0 then ITQPB_Log[ITQPB_Log.count] else ""
			if r != undefined then (max zoomext sel all)
		)
	)
	on btnHelp pressed do messageBox "Layers (names with ITQ and the word, e.g. ITQ-WALL; other layers are ignored):\n  ITQ-WALL, ITQ-PARAPET: wall solids as closed polylines (holes allowed).\n  ITQ-SLAB: slabs / landings / terraces; voids = rings inside.\n  ITQ-OPEN: a rectangle across the wall + a text inside it:\n     TAG KIND A=arch-radius T=surround E=+|-|0 D=wall-direction-deg\n     KIND = win, door, door2, slide, pass\n  ITQ-STAIR: one flight, the first edge is the first step.\nEvery polyline: Elevation = base level, Thickness = height (meters).\nOpenings: elevation = sill, thickness = height (without the arch). Draw them as GAPS in the wall.\n  ITQ-OUTLINE: exterior face of each storey (closed): cornices, string courses, plinth and quoins follow it.\n  ITQ-INFO text \"STYLE classic\" = classic facade.\n\nFrom Revit: export each floor plan view to DXF (File > Export > CAD > DXF), pick them with Plans..., write the level and height of every storey, then Read the plans and build." title:"ITQ Plan Build"
)
global ITQ_PlanBuildOpen
fn ITQ_PlanBuildOpen = (try (destroyDialog ITQ_PlanBuild) catch (); createDialog ITQ_PlanBuild)
