-- ITQAN Tools | ITQ Interior: divides the floors of an ITQ Building (or a plan from CAD) into rooms
-- Programs: apartments, hotel rooms, offices (corridor + core), villa and a custom room list (rooms sized by area).
-- Builds one mesh per floor, linked to the building: inner walls with door openings, floor finishes by room type,
-- simple furniture blocks and room names. "Build / update" replaces the interior of the chosen floors.
-- Room table with the areas and a check against minimum sizes; export as CSV.
-- CAD: closed splines from an imported DWG give the plan (or a new ITQ Building); lines give 3D walls.
-- Material IDs: 1 Walls, 2 Wood floor, 3 Tiles (wet rooms), 4 Stone (corridor / core), 5 Carpet,
--               6 Fabric, 7 Wood (furniture), 8 Sanitary, 9 Metal / glass, 10 Ceiling, 11 Light (glowing)
--               (one ID per room from 21 when chosen)
-- Supported: 3ds Max 2016 - 2027. All sizes in meters (any scene units).
-- Note for maintainers: no "for ... collect" that reads a local of the function around it (MAXScript
-- "Bad free thunk" bug) and no variable named like a keyword (by, to, on, off, at, in, of, max ...).

global ITQ_Interior
global ITQ_InteriorOpen
global ITQI_V = #()
global ITQI_F = #()
global ITQI_M = #()
global ITQI_Rooms = #()
global ITQI_Table = #()
global ITQI_GM = 1.0
-- from the ITQ Building: the window bay lines (inner walls meet the facade between windows, never in a window),
-- its stair core (rooms keep out of it) and the material ID mode
global ITQI_SnapX = #()
global ITQI_SnapY = #()
global ITQI_CoreR = undefined
global ITQI_Lights = #()

/* ================= mesh building ================= */
fn itqiReset = (ITQI_V = #(); ITQI_F = #(); ITQI_M = #(); ITQI_Rooms = #())
-- one quad, turned so that its normal points to "want"
fn itqiQuad a b c d mid want =
(
	local n = cross (b - a) (c - a), base = ITQI_V.count, t
	if (dot n want) < 0 then (t = b; b = d; d = t)
	append ITQI_V (a * ITQI_GM); append ITQI_V (b * ITQI_GM); append ITQI_V (c * ITQI_GM); append ITQI_V (d * ITQI_GM)
	append ITQI_F [base + 1, base + 2, base + 3]; append ITQI_M mid
	append ITQI_F [base + 1, base + 3, base + 4]; append ITQI_M mid
)
-- box from 4 floor corners (any direction) between z0 and z1
fn itqiPrism4 p1 p2 p3 p4 z0 z1 mid =
(
	local c = (p1 + p2 + p3 + p4) / 4.0, pts = #(p1, p2, p3, p4), i, j, a, b, up = [0, 0, z1], dn = [0, 0, z0]
	if z1 - z0 < 0.001 then return false
	for i = 1 to 4 do
	(
		j = if i == 4 then 1 else i + 1
		a = pts[i]; b = pts[j]
		itqiQuad (a + dn) (b + dn) (b + up) (a + up) mid ((a + b) / 2.0 - c)
	)
	itqiQuad (p1 + up) (p2 + up) (p3 + up) (p4 + up) mid [0, 0, 1]
	itqiQuad (p1 + dn) (p2 + dn) (p3 + dn) (p4 + dn) mid [0, 0, -1]
)
fn itqiBox x0 y0 z0 x1 y1 z1 mid =
(
	if x1 - x0 > 0.001 and y1 - y0 > 0.001 then itqiPrism4 [x0, y0, 0] [x1, y0, 0] [x1, y1, 0] [x0, y1, 0] z0 z1 mid
)
-- wall along a straight line a -> b (any direction), thickness t
fn itqiSegWall a b t z0 z1 mid =
(
	local u = b - a, n
	u.z = 0.0
	if (length u) < 0.01 then return false
	u = normalize u; n = [-u.y, u.x, 0] * (t / 2.0)
	itqiPrism4 ([a.x, a.y, 0] - n) ([b.x, b.y, 0] - n) ([b.x, b.y, 0] + n) ([a.x, a.y, 0] + n) z0 z1 mid
)
-- axis-aligned inner wall with an optional door (dw wide, centre at dc from the start; 0 = none)
fn itqiWall px0 py0 px1 py1 t z0 z1 dc dw =
(
	local horiz = (abs (py0 - py1)) < 0.001, s, eV, c, dh = amin #(2.1, z1 - z0 - 0.2), d0, d1
	if horiz then (s = amin #(px0, px1); eV = amax #(px0, px1); c = py0) else (s = amin #(py0, py1); eV = amax #(py0, py1); c = px0)
	if eV - s < 0.05 then return false
	if dc > 0.0 and (eV - s) >= dw + 0.3 then
	(
		d0 = amax #(s + 0.1, s + dc - dw / 2.0); d1 = amin #(eV - 0.1, d0 + dw)
		if horiz then
		(
			itqiBox s (c - t / 2.0) z0 d0 (c + t / 2.0) z1 1
			itqiBox d1 (c - t / 2.0) z0 eV (c + t / 2.0) z1 1
			itqiBox d0 (c - t / 2.0) (z0 + dh) d1 (c + t / 2.0) z1 1
		)
		else
		(
			itqiBox (c - t / 2.0) s z0 (c + t / 2.0) d0 z1 1
			itqiBox (c - t / 2.0) d1 z0 (c + t / 2.0) eV z1 1
			itqiBox (c - t / 2.0) d0 (z0 + dh) (c + t / 2.0) d1 z1 1
		)
	)
	else
	(
		if horiz then itqiBox s (c - t / 2.0) z0 eV (c + t / 2.0) z1 1
		else itqiBox (c - t / 2.0) s z0 (c + t / 2.0) eV z1 1
	)
)

/* ================= plan helpers ================= */
fn itqiIn ring x y =
(
	local inside = false, n = ring.count, i, j, a, b
	for i = 1 to n do
	(
		j = if i == n then 1 else i + 1
		a = ring[i]; b = ring[j]
		if ((a.y > y) != (b.y > y)) and (x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x) then inside = not inside
	)
	inside
)
fn itqiBBox ring =
(
	local p, x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9
	for p in ring do (x0 = amin #(x0, p.x); y0 = amin #(y0, p.y); x1 = amax #(x1, p.x); y1 = amax #(y1, p.y))
	#(x0, y0, x1, y1)
)
fn itqiRectIn ring r =
(
	local okF = true, k, t, pts = #()
	for k = 0 to 4 do
	(
		t = k / 4.0
		append pts [r[1] + (r[3] - r[1]) * t, r[2], 0]; append pts [r[1] + (r[3] - r[1]) * t, r[4], 0]
		append pts [r[1], r[2] + (r[4] - r[2]) * t, 0]; append pts [r[3], r[2] + (r[4] - r[2]) * t, 0]
	)
	for k = 1 to pts.count while okF do if not (itqiIn ring pts[k].x pts[k].y) then okF = false
	okF
)
-- the plan as rectangles: square-cornered plans (L, U, T, H ...) are split into their wings, any other plan gives
-- the biggest box that fits inside it
fn itqiRects ring =
(
	local n = ring.count, i, j, p, q, okF = true, xs = #(), k, xa, xb, xm, ys, rs = #(), r, hit, x, found, bb, cx, cy, sc, rr
	for i = 1 to n do
	(
		j = if i == n then 1 else i + 1; p = ring[i]; q = ring[j]
		if (abs (p.x - q.x)) > 0.01 and (abs (p.y - q.y)) > 0.01 then okF = false
		found = false
		for x in xs while not found do if (abs (x - p.x)) < 0.01 then found = true
		if not found then append xs p.x
	)
	if okF and n > 4 then
	(
		sort xs
		for k = 1 to xs.count - 1 do
		(
			xa = xs[k]; xb = xs[k + 1]; xm = (xa + xb) / 2.0; ys = #()
			for i = 1 to n do
			(
				j = if i == n then 1 else i + 1; p = ring[i]; q = ring[j]
				if (abs (p.y - q.y)) < 0.01 and (amin #(p.x, q.x)) < xm and (amax #(p.x, q.x)) > xm then append ys p.y
			)
			sort ys
			for i = 1 to ys.count - 1 by 2 do
			(
				hit = false
				for r in rs while not hit do if (abs (r[3] - xa)) < 0.01 and (abs (r[2] - ys[i])) < 0.01 and (abs (r[4] - ys[i + 1])) < 0.01 then (r[3] = xb; hit = true)
				if not hit then append rs #(xa, ys[i], xb, ys[i + 1])
			)
		)
	)
	if rs.count == 0 then
	(
		bb = itqiBBox ring
		if okF then rs = #(bb)
		else
		(
			-- curved / slanted outline: shrink the box about its centre until it lies inside the plan
			cx = (bb[1] + bb[3]) / 2.0; cy = (bb[2] + bb[4]) / 2.0; sc = 0.95; rr = undefined
			while rr == undefined and sc > 0.3 do
			(
				r = #(cx - (bb[3] - bb[1]) * sc / 2.0, cy - (bb[4] - bb[2]) * sc / 2.0, cx + (bb[3] - bb[1]) * sc / 2.0, cy + (bb[4] - bb[2]) * sc / 2.0)
				if itqiRectIn ring r then rr = r else sc -= 0.05
			)
			if rr != undefined then rs = #(rr)
		)
	)
	rs
)

/* ================= wall grid shared with the building ================= */
-- v moved to the nearest bay line of the facade (within tol), x lines for walls across X, y lines for walls across Y
fn itqiSnap v isX tol:1.2 =
(
	local L = if isX then ITQI_SnapX else ITQI_SnapY, best = v, bd = tol, q
	for q in L do if (abs (q - v)) < bd then (bd = abs (q - v); best = q)
	best
)
/* ================= rooms ================= */
-- room: #(name, type, x0, y0, x1, y1)
fn itqiRoom nm typ x0 y0 x1 y1 = (if x1 - x0 > 0.3 and y1 - y0 > 0.3 then append ITQI_Rooms #(nm, typ, amin #(x0, x1), amin #(y0, y1), amax #(x0, x1), amax #(y0, y1)))
fn itqiMinArea typ = case typ of (#bed: 9.0; #living: 12.0; #majlis: 12.0; #kitchen: 5.0; #bath: 3.5; #dining: 8.0; #hotel: 14.0; #office: 7.0; default: 0.0)
fn itqiFloorMid typ sty = case typ of
(
	#kitchen: 3; #bath: 3
	#corr: 4; #core: 4; #bcore: 4; #lobby: 4; #store: 4
	#office: 5; #open: 5; #hotel: 5
	#majlis: (if sty == 3 then 5 else 2)
	default: 2
)

/* ================= corridor layout (apartments, hotel, offices) ================= */
-- along / across -> x / y
fn itqiP2 alongX a c = if alongX then [a, c, 0] else [c, a, 0]
-- r = #(x0, y0, x1, y1); works along the long side (a) and across it (c)
fn itqiCorridor r prog withCore uw cw t z0 z1 =
(
	local alongX = (r[3] - r[1]) >= (r[4] - r[2]), AA0, AA1, CC0, CC1, L, D, bands = #(), corr, am, coreL = 6.5, b, a0, a1, parts, pt, n, i, w, ua, ub, cIn, cOut, cE, di, sgn, k
	if alongX then (AA0 = r[1]; AA1 = r[3]; CC0 = r[2]; CC1 = r[4]) else (AA0 = r[2]; AA1 = r[4]; CC0 = r[1]; CC1 = r[3])
	L = AA1 - AA0; D = CC1 - CC0
	if L < 3.0 or D < 3.0 then return false
	-- double-loaded corridor in the middle when the wing is deep enough, else along one side
	if D >= 2.0 * 4.0 + cw then (corr = #((CC0 + CC1) / 2.0 - cw / 2.0, (CC0 + CC1) / 2.0 + cw / 2.0); bands = #(#(CC0, corr[1], corr[1]), #(corr[2], CC1, corr[2])))
	else (corr = #(CC0, CC0 + cw); bands = #(#(corr[2], CC1, corr[2])))
	(local pc0 = itqiP2 alongX AA0 corr[1], pc1 = itqiP2 alongX AA1 corr[2]; itqiRoom "Corridor" #corr pc0.x pc0.y pc1.x pc1.y)
	am = (AA0 + AA1) / 2.0
	for b = 1 to bands.count do
	(
		cIn = bands[b][3]                                   -- the band edge on the corridor
		cOut = if cIn == bands[b][1] then bands[b][2] else bands[b][1]
		sgn = if cOut > cIn then 1.0 else -1.0
		-- corridor wall along the band (doors are cut per unit below)
		parts = #(#(AA0, AA1))
		if withCore and b == 1 and L > coreL + 6.0 then
		(
			parts = #(#(AA0, am - coreL / 2.0), #(am + coreL / 2.0, AA1))
			(local q0 = itqiP2 alongX (am - coreL / 2.0) cIn, q1 = itqiP2 alongX (am + coreL / 2.0) cOut; itqiRoom "Core (stairs + lifts)" #core q0.x q0.y q1.x q1.y)
			for a0 in #(am - coreL / 2.0, am + coreL / 2.0) do (local w0 = itqiP2 alongX a0 cIn, w1 = itqiP2 alongX a0 cOut; itqiWall w0.x w0.y w1.x w1.y t z0 z1 0.0 0.0)
			(local wc0 = itqiP2 alongX (am - coreL / 2.0) cIn, wc1 = itqiP2 alongX (am + coreL / 2.0) cIn; itqiWall wc0.x wc0.y wc1.x wc1.y t z0 z1 (coreL / 2.0) 1.2)
		)
		for pt in parts do
		(
			a0 = pt[1]; a1 = pt[2]
			if a1 - a0 >= 2.4 then
			(
				if prog == 3 and b == bands.count and bands.count > 1 then
				(
					-- offices: the second band is open plan (no walls)
					(local o0 = itqiP2 alongX a0 cIn, o1 = itqiP2 alongX a1 cOut; itqiRoom "Open office" #open o0.x o0.y o1.x o1.y)
				)
				else
				(
					n = amax #(1, ((a1 - a0) / uw + 0.5) as integer); w = (a1 - a0) / n
					-- the walls between units meet the facade on a bay line (between two windows)
					local bnds = #(a0), qb
					for i = 1 to n - 1 do (qb = itqiSnap (a0 + i * w) alongX; if qb - bnds[bnds.count] < 2.4 or a1 - qb < 2.4 then qb = a0 + i * w; append bnds qb)
					append bnds a1
					for i = 0 to n - 1 do
					(
						ua = bnds[i + 1]; ub = bnds[i + 2]; w = ub - ua
						-- wall between units, and the corridor wall of this unit with its entrance door
						if i > 0 then (local s0 = itqiP2 alongX ua cIn, s1 = itqiP2 alongX ua cOut; itqiWall s0.x s0.y s1.x s1.y t z0 z1 0.0 0.0)
						(local e0 = itqiP2 alongX ua cIn, e1 = itqiP2 alongX ub cIn; itqiWall e0.x e0.y e1.x e1.y t z0 z1 (amin #(1.0, w / 2.0)) 1.0)
						case prog of
						(
							1:
							(
								-- apartment: bath + kitchen on the corridor side, living + bedroom on the facade
								di = amin #(2.6, (abs (cOut - cIn)) * 0.4); cE = cIn + sgn * di
								(local m0 = itqiP2 alongX ua cE, m1 = itqiP2 alongX ub cE; itqiWall m0.x m0.y m1.x m1.y t z0 z1 (w * 0.7) 0.9)
								(local k0 = itqiP2 alongX (ua + 2.2) cIn, k1 = itqiP2 alongX (ua + 2.2) cE; itqiWall k0.x k0.y k1.x k1.y t z0 z1 (di / 2.0) 0.8)
								(local r0 = itqiP2 alongX ua cIn, r1 = itqiP2 alongX (ua + 2.2) cE; itqiRoom "Bath" #bath r0.x r0.y r1.x r1.y)
								(local r2 = itqiP2 alongX (ua + 2.2) cIn, r3 = itqiP2 alongX ub cE; itqiRoom "Kitchen / entry" #kitchen r2.x r2.y r3.x r3.y)
								if w >= 6.0 then
								(
									local am2 = itqiSnap (ua + w * 0.58) alongX
									if am2 - ua < 2.5 or ub - am2 < 2.5 then am2 = ua + w * 0.58
									(local v0 = itqiP2 alongX am2 cE, v1 = itqiP2 alongX am2 cOut; itqiWall v0.x v0.y v1.x v1.y t z0 z1 0.6 0.9)
									(local r4 = itqiP2 alongX ua cE, r5 = itqiP2 alongX am2 cOut; itqiRoom "Living" #living r4.x r4.y r5.x r5.y)
									(local r6 = itqiP2 alongX am2 cE, r7 = itqiP2 alongX ub cOut; itqiRoom "Bedroom" #bed r6.x r6.y r7.x r7.y)
								)
								else (local r8 = itqiP2 alongX ua cE, r9 = itqiP2 alongX ub cOut; itqiRoom "Studio" #living r8.x r8.y r9.x r9.y)
							)
							2:
							(
								-- hotel room: bathroom by the door, the room towards the facade
								di = amin #(2.4, (abs (cOut - cIn)) * 0.45); cE = cIn + sgn * di
								(local h0 = itqiP2 alongX (ua + w - 2.1) cE, h1 = itqiP2 alongX ub cE; itqiWall h0.x h0.y h1.x h1.y t z0 z1 0.0 0.0)
								(local h2 = itqiP2 alongX (ua + w - 2.1) cIn, h3 = itqiP2 alongX (ua + w - 2.1) cE; itqiWall h2.x h2.y h3.x h3.y t z0 z1 (di / 2.0) 0.8)
								(local r0 = itqiP2 alongX (ua + w - 2.1) cIn, r1 = itqiP2 alongX ub cE; itqiRoom "Bath" #bath r0.x r0.y r1.x r1.y)
								(local r2 = itqiP2 alongX ua cIn, r3 = itqiP2 alongX ub cOut; itqiRoom "Hotel room" #hotel r2.x r2.y r3.x r3.y)
							)
							default:
							(
								-- offices: cellular offices / meeting rooms
								(local r0 = itqiP2 alongX ua cIn, r1 = itqiP2 alongX ub cOut; itqiRoom (if (mod i 3) == 0 then "Meeting room" else "Office") #office r0.x r0.y r1.x r1.y)
							)
						)
					)
				)
			)
		)
	)
)

/* ================= area layout (villa, custom list): rooms sized by their area ================= */
-- splits the rectangle in two along its long side, each part sized to its share of the area, until one room is left
fn itqiSplit lst r =
(
	local tot = 0.0, half = 0.0, k = 0, i, A, B, f, x0 = r[1], y0 = r[2], x1 = r[3], y1 = r[4]
	if lst.count == 0 then return false
	if lst.count == 1 then (itqiRoom lst[1][1] lst[1][2] x0 y0 x1 y1; return true)
	for i = 1 to lst.count do tot += lst[i][3]
	-- first part: rooms until about half of the area
	while k < lst.count - 1 and (half + lst[k + 1][3]) <= tot / 2.0 + lst[k + 1][3] * 0.5 do (k += 1; half += lst[k][3])
	if k == 0 then (k = 1; half = lst[1][3])
	A = #(); B = #()
	for i = 1 to lst.count do (if i <= k then append A lst[i] else append B lst[i])
	f = half / tot
	local sx = x0 + (x1 - x0) * f, sy = y0 + (y1 - y0) * f, q
	-- the dividing wall meets the facade on a bay line when it can (rooms keep at least 1.5 m)
	q = itqiSnap sx true tol:0.9; if q - x0 >= 1.5 and x1 - q >= 1.5 then sx = q
	q = itqiSnap sy false tol:0.9; if q - y0 >= 1.5 and y1 - q >= 1.5 then sy = q
	if (x1 - x0) >= (y1 - y0) then (itqiSplit A #(x0, y0, sx, y1); itqiSplit B #(sx, y0, x1, y1))
	else (itqiSplit A #(x0, y0, x1, sy); itqiSplit B #(x0, sy, x1, y1))
)
-- walls between the rooms of an area layout: each room draws its right and back sides that are not on the plan edge
fn itqiRoomWalls r t z0 z1 n0 =
(
	local i, rm
	for i = n0 to ITQI_Rooms.count do
	(
		rm = ITQI_Rooms[i]
		if rm[5] < r[3] - 0.05 then itqiWall rm[5] rm[4] rm[5] rm[6] t z0 z1 ((rm[6] - rm[4]) / 2.0) 0.9
		if rm[6] < r[4] - 0.05 then itqiWall rm[3] rm[6] rm[5] rm[6] t z0 z1 ((rm[5] - rm[3]) / 2.0) 0.9
	)
)
fn itqiVillaList f nF =
(
	if f == 1 then #(#("Living", #living, 32.0), #("Majlis", #majlis, 28.0), #("Dining", #dining, 18.0), #("Kitchen", #kitchen, 16.0), #("Guest bedroom", #bed, 14.0), #("Bath", #bath, 5.0), #("Guest WC", #bath, 3.5), #("Maid room", #bed, 9.0), #("Store", #store, 4.0), #("Stairs", #core, (if nF > 1 then 12.0 else 0.1)))
	else #(#("Family hall", #living, 28.0), #("Master bedroom", #bed, 22.0), #("Master bath", #bath, 8.0), #("Dressing", #store, 6.0), #("Bedroom", #bed, 15.0), #("Bedroom", #bed, 15.0), #("Bedroom", #bed, 14.0), #("Bath", #bath, 5.0), #("Bath", #bath, 5.0), #("Stairs", #core, 12.0))
)
-- "Living:30, Bedroom:14, Bath:5" -> rooms (type from the name)
fn itqiParseList txt =
(
	local out = #(), it, kv, nm, a, typ, low
	for it in (filterString txt ",;") do
	(
		kv = filterString it ":="
		if kv.count == 2 then
		(
			nm = trimLeft (trimRight kv[1]); a = try (kv[2] as float) catch (undefined)
			if a != undefined and a > 0.5 then
			(
				low = toLower nm
				typ = if (findString low "bath") != undefined or (findString low "wc") != undefined or (findString low "toilet") != undefined then #bath
					else if (findString low "kitchen") != undefined then #kitchen
					else if (findString low "bed") != undefined or (findString low "room") != undefined then #bed
					else if (findString low "majlis") != undefined then #majlis
					else if (findString low "dining") != undefined then #dining
					else if (findString low "office") != undefined then #office
					else if (findString low "stair") != undefined or (findString low "lift") != undefined then #core
					else if (findString low "store") != undefined or (findString low "laundry") != undefined then #store
					else #living
				append out #(nm, typ, a)
			)
		)
	)
	out
)

/* ================= finishes, furniture, labels ================= */
fn itqiFurniture sty z =
(
	local rm, x0, y0, x1, y1, w, d, cx, cy, alongX, k, x, y
	for rm in ITQI_Rooms do
	(
		x0 = rm[3]; y0 = rm[4]; x1 = rm[5]; y1 = rm[6]; w = x1 - x0; d = y1 - y0; cx = (x0 + x1) / 2.0; cy = (y0 + y1) / 2.0
		alongX = w >= d
		case rm[2] of
		(
			#bed:
			(
				-- bed (head on the back wall) and two night tables
				if w >= 2.4 and d >= 2.6 then
				(
					itqiBox (cx - 0.8) (y1 - 2.15) z (cx + 0.8) (y1 - 0.15) (z + 0.5) 6
					itqiBox (cx - 0.85) (y1 - 0.2) z (cx + 0.85) (y1 - 0.12) (z + 1.0) 7
					if w >= 3.4 then (itqiBox (cx - 1.35) (y1 - 0.6) z (cx - 0.9) (y1 - 0.15) (z + 0.5) 7; itqiBox (cx + 0.9) (y1 - 0.6) z (cx + 1.35) (y1 - 0.15) (z + 0.5) 7)
				)
			)
			#hotel:
			(
				if w >= 2.4 and d >= 3.0 then
				(
					itqiBox (cx - 0.9) (cy - 0.2) z (cx + 0.9) (cy + 1.8) (z + 0.5) 6
					itqiBox (x0 + 0.15) (y0 + 0.4) z (x0 + 0.75) (y0 + 1.8) (z + 0.75) 7
				)
			)
			#living:
			(
				if w >= 3.0 and d >= 3.0 then
				(
					-- sofa on one wall, coffee table, TV unit opposite
					itqiBox (cx - 1.2) (y0 + 0.2) z (cx + 1.2) (y0 + 1.1) (z + 0.8) 6
					itqiBox (cx - 0.6) (y0 + 1.6) z (cx + 0.6) (y0 + 2.2) (z + 0.4) 7
					if d >= 4.0 then itqiBox (cx - 1.0) (y1 - 0.55) z (cx + 1.0) (y1 - 0.15) (z + 0.5) 7
				)
			)
			#majlis:
			(
				-- seating along the walls (majlis)
				if w >= 3.0 and d >= 3.0 then
				(
					itqiBox (x0 + 0.1) (y0 + 0.1) z (x1 - 0.1) (y0 + 0.8) (z + 0.45) 6
					itqiBox (x0 + 0.1) (y1 - 0.8) z (x1 - 0.1) (y1 - 0.1) (z + 0.45) 6
					itqiBox (x0 + 0.1) (y0 + 0.8) z (x0 + 0.8) (y1 - 0.8) (z + 0.45) 6
					itqiBox (cx - 0.5) (cy - 0.5) z (cx + 0.5) (cy + 0.5) (z + 0.4) 7
				)
			)
			#dining: (if w >= 2.4 and d >= 2.4 then itqiBox (cx - 0.9) (cy - 0.45) z (cx + 0.9) (cy + 0.45) (z + 0.75) 7)
			#kitchen:
			(
				-- counter along the longest wall
				if alongX then itqiBox (x0 + 0.1) (y1 - 0.7) z (x1 - 0.1) (y1 - 0.1) (z + 0.9) 7
				else itqiBox (x1 - 0.7) (y0 + 0.1) z (x1 - 0.1) (y1 - 0.1) (z + 0.9) 7
			)
			#bath:
			(
				if w >= 1.2 and d >= 1.2 then
				(
					itqiBox (x0 + 0.2) (y1 - 0.75) z (x0 + 0.6) (y1 - 0.1) (z + 0.45) 8
					itqiBox (x1 - 0.7) (y1 - 0.55) z (x1 - 0.1) (y1 - 0.1) (z + 0.85) 8
				)
			)
			#office: (if w >= 2.2 and d >= 2.2 then (itqiBox (cx - 0.7) (cy - 0.35) z (cx + 0.7) (cy + 0.35) (z + 0.75) 7; itqiBox (cx - 0.25) (cy - 0.9) z (cx + 0.25) (cy - 0.45) (z + 0.9) 6))
			#open:
			(
				-- desks in rows
				x = x0 + 1.0
				while x + 1.6 < x1 - 0.5 do
				(
					y = y0 + 1.0
					while y + 1.6 < y1 - 0.5 do (itqiBox x y z (x + 1.6) (y + 0.8) (z + 0.75) 7; y += 3.0)
					x += 2.2
				)
			)
			#core:
			(
				-- lift shafts and a stair block
				if w >= 2.5 and d >= 2.5 then
				(
					itqiBox (x0 + 0.2) (y0 + 0.2) z (x0 + 2.2) (y0 + 2.2) (z + 2.4) 9
					if w >= 5.0 then for k = 0 to 7 do itqiBox (x1 - 2.4) (y0 + 0.3 + k * 0.28) z (x1 - 0.3) (y0 + 0.3 + (k + 1) * 0.28) (z + 0.17 * (k + 1)) 4
				)
			)
		)
	)
)
fn itqiFinishes z =
(
	local rm, sty = ITQ_Interior.ddStyle.selection, k = 0, md = ITQ_Interior.ddMatMode.selection
	for rm in ITQI_Rooms do
	(
		k += 1
		itqiBox (rm[3] + 0.02) (rm[4] + 0.02) z (rm[5] - 0.02) (rm[6] - 0.02) (z + 0.02) (if md == 2 then 20 + k else itqiFloorMid rm[2] sty)
	)
)
-- the ceiling of every room (z1 = underside of the slab above): flat, cove with a light line, coffered, wood slats
fn itqiCeilKind typ = case typ of
(
	#living: 3; #majlis: 4; #hotel: 3; #lobby: 4; #dining: 4
	#office: 4; #open: 4
	#bath: 2; #kitchen: 2; #corr: 2
	default: 2
)
fn itqiCeilings z1 =
(
	local rm, ck, x0, y0, x1, y1, d, k, x, y, b = 0.55, sel = ITQ_Interior.ddCeil.selection
	if sel == 1 then return false
	for rm in ITQI_Rooms where rm[2] != #bcore and rm[2] != #core do
	(
		x0 = rm[3] + 0.02; y0 = rm[4] + 0.02; x1 = rm[5] - 0.02; y1 = rm[6] - 0.02
		ck = if sel == 6 then itqiCeilKind rm[2] else sel
		case ck of
		(
			3:
			(
				-- cove: a lowered border, the middle higher, a glowing line round the inside of the border
				if x1 - x0 > 2.0 * b + 0.8 and y1 - y0 > 2.0 * b + 0.8 then
				(
					itqiBox x0 y0 (z1 - 0.35) x1 (y0 + b) (z1 - 0.28) 10; itqiBox x0 (y1 - b) (z1 - 0.35) x1 y1 (z1 - 0.28) 10
					itqiBox x0 (y0 + b) (z1 - 0.35) (x0 + b) (y1 - b) (z1 - 0.28) 10; itqiBox (x1 - b) (y0 + b) (z1 - 0.35) x1 (y1 - b) (z1 - 0.28) 10
					itqiBox (x0 + b) (y0 + b) (z1 - 0.06) (x1 - b) (y1 - b) (z1 - 0.03) 10
					itqiBox (x0 + b) (y0 + b) (z1 - 0.28) (x1 - b) (y0 + b + 0.03) (z1 - 0.24) 11; itqiBox (x0 + b) (y1 - b - 0.03) (z1 - 0.28) (x1 - b) (y1 - b) (z1 - 0.24) 11
				)
				else itqiBox x0 y0 (z1 - 0.3) x1 y1 (z1 - 0.27) 10
			)
			4:
			(
				-- coffered: a flat ceiling with deep beams on a 1.2 m grid
				itqiBox x0 y0 (z1 - 0.05) x1 y1 (z1 - 0.02) 10
				x = x0 + 1.2; while x < x1 - 0.3 do (itqiBox (x - 0.08) y0 (z1 - 0.25) (x + 0.08) y1 (z1 - 0.05) 10; x += 1.2)
				y = y0 + 1.2; while y < y1 - 0.3 do (itqiBox x0 (y - 0.08) (z1 - 0.25) x1 (y + 0.08) (z1 - 0.05) 10; y += 1.2)
			)
			5:
			(
				-- wood slats along the long side
				itqiBox x0 y0 (z1 - 0.05) x1 y1 (z1 - 0.02) 10
				if (x1 - x0) >= (y1 - y0) then (y = y0 + 0.08; while y < y1 - 0.05 do (itqiBox x0 (y - 0.025) (z1 - 0.2) x1 (y + 0.025) (z1 - 0.05) 7; y += 0.15))
				else (x = x0 + 0.08; while x < x1 - 0.05 do (itqiBox (x - 0.025) y0 (z1 - 0.2) (x + 0.025) y1 (z1 - 0.05) 7; x += 0.15))
			)
			default: itqiBox x0 y0 (z1 - (if rm[2] == #bath or rm[2] == #kitchen or rm[2] == #corr then 0.3 else 0.05)) x1 y1 (z1 - (if rm[2] == #bath or rm[2] == #kitchen or rm[2] == #corr then 0.27 else 0.02)) 10
		)
	)
)
-- downlights: one per ~9 m2 on a grid; returns their spots for the real lights
fn itqiDownlights z1 =
(
	local rm, w, d, nx, ny, i, j, x, y, out = #(), zc
	for rm in ITQI_Rooms where rm[2] != #bcore do
	(
		w = rm[5] - rm[3]; d = rm[6] - rm[4]
		nx = amax #(1, (w / 3.0 + 0.5) as integer); ny = amax #(1, (d / 3.0 + 0.5) as integer)
		zc = z1 - (if ITQ_Interior.ddCeil.selection == 1 then 0.0 else if rm[2] == #bath or rm[2] == #kitchen or rm[2] == #corr then 0.3 else 0.05)
		for i = 1 to nx do for j = 1 to ny do
		(
			x = rm[3] + w * (i - 0.5) / nx; y = rm[4] + d * (j - 0.5) / ny
			itqiBox (x - 0.09) (y - 0.09) (zc - 0.015) (x + 0.09) (y + 0.09) zc 11
			append out [x, y, zc - 0.03]
		)
	)
	out
)
fn itqiMaterial sty =
(
	local names = #("Walls", "WoodFloor", "Tiles", "Stone", "Carpet", "Fabric", "Wood", "Sanitary", "Metal", "Ceiling", "Light")
	local cols = #((color 238 234 226), (color 168 124 84), (color 214 214 208), (color 200 194 184), (color 120 118 112), (color 196 186 170), (color 120 84 56), (color 248 248 246), (color 160 166 172), (color 246 246 244), (color 255 244 220))
	local mm, i, m
	case sty of
	(
		2: (cols[1] = color 236 226 206; cols[2] = color 120 78 46; cols[6] = color 150 110 80; cols[7] = color 96 60 36)
		3: (cols[1] = color 240 230 210; cols[4] = color 226 214 190; cols[5] = color 150 40 38; cols[6] = color 170 50 46; cols[7] = color 110 70 40)
		4: (cols[1] = color 236 230 214; cols[2] = color 196 168 120; cols[5] = color 190 176 140; cols[7] = color 92 64 42)
		5: (cols[1] = color 246 246 244; cols[2] = color 214 186 146; cols[6] = color 200 200 196; cols[7] = color 206 172 128)
	)
	mm = Multimaterial numsubs:11 name:"ITQ_Interior"
	for i = 1 to 11 do
	(
		m = try (PhysicalMaterial name:("ITQI_" + names[i])) catch (undefined)
		if m != undefined then
		(
			m.base_color = cols[i]; m.roughness = if i == 8 then 0.15 else if i == 9 then 0.3 else 0.7
			if i == 9 then m.metalness = 0.7
			if i == 11 then try (m.emission = 1.0; m.emit_color = cols[i]; m.emit_luminance = 1500.0) catch ()
		)
		else (m = StandardMaterial name:("ITQI_" + names[i]) diffuse:cols[i]; if i == 11 then m.selfIllumAmount = 100)
		-- floors: tiles / planks pattern of the chosen size (the mapping is set on the floor mesh)
		if (i == 2 or i == 3 or i == 4) and ITQ_Interior.ddFloorPat.selection > 1 then try
		(
			local tl = Tiles()
			tl.preset_type = if ITQ_Interior.ddFloorPat.selection == 2 then (5) else if ITQ_Interior.ddFloorPat.selection == 3 then ((if i == 2 then 6 else 1)) else if ITQ_Interior.ddFloorPat.selection == 4 then (7) else (3)
			try (tl.Tile_Color = cols[i]; tl.Mortar_Color = cols[i] * 0.82) catch ()
			try (tl.Horizontal_Count = 4.0; tl.Vertical_Count = (if ITQ_Interior.ddFloorPat.selection == 3 and i == 2 then 16.0 else 4.0)) catch ()
			if classOf m == PhysicalMaterial then m.base_color_map = tl else m.diffuseMap = tl
		) catch ()
		mm.materialList[i] = m; mm.names[i] = names[i]
	)
	mm
)
-- one material ID per room: copies of the floor material of each room, named after the room
fn itqiRoomMats mt =
(
	local mm = copy mt, k = 0, rm, base
	for rm in ITQI_Rooms do
	(
		k += 1
		base = mt.materialList[itqiFloorMid rm[2] ITQ_Interior.ddStyle.selection]
		mm.numsubs = 20 + k
		mm.materialList[20 + k] = copy base
		mm.materialList[20 + k].name = "ITQI_" + rm[1] + "_" + (k as string)
		mm.names[20 + k] = rm[1]
	)
	mm
)

/* ================= one floor ================= */
-- rings in meters (object space of the source), z = top of the floor slab, h = clear height up to the next slab
fn itqiBuildFloor src tm key f rings z h prog withCore isLobby lbl =
(
	local rs, r, best = -1.0, bi = 1, i, a, t = ITQ_Interior.spWallT.value, z1 = z + h, n0, lst, nd, wt, rr, ins = 0.3, rm, tx
	itqiReset()
	rs = itqiRects rings[1]
	for i = 1 to rs.count do (a = (rs[i][3] - rs[i][1]) * (rs[i][4] - rs[i][2]); if a > best then (best = a; bi = i))
	for i = 1 to rs.count do
	(
		-- 30 cm in from the outer wall line
		rr = #(rs[i][1] + ins, rs[i][2] + ins, rs[i][3] - ins, rs[i][4] - ins)
		if rr[3] - rr[1] > 2.0 and rr[4] - rr[2] > 2.0 then
		(
			if isLobby then
			(
				itqiRoom "Lobby" #lobby rr[1] rr[2] rr[3] rr[4]
				if i == bi then (local cx = (rr[1] + rr[3]) / 2.0, cy = (rr[2] + rr[4]) / 2.0; itqiRoom "Core (stairs + lifts)" #core (cx - 3.0) (cy - 2.5) (cx + 3.0) (cy + 2.5))
			)
			else if prog <= 3 then itqiCorridor rr prog (withCore and i == bi) ITQ_Interior.spUnitW.value ITQ_Interior.spCorr.value t z z1
			else
			(
				lst = if prog == 4 then itqiVillaList f ITQ_Interior.spNF.value else itqiParseList ITQ_Interior.edCustom.text
				if lst.count == 0 then lst = itqiVillaList f 1
				-- the rooms of the floor go to the biggest wing; other wings repeat the list, scaled
				n0 = ITQI_Rooms.count + 1
				itqiSplit lst rr
				itqiRoomWalls rr t z z1 n0
			)
		)
	)
	-- rooms outside a curved / slanted plan are dropped
	for i = ITQI_Rooms.count to 1 by -1 do (rm = ITQI_Rooms[i]; if not (itqiIn rings[1] ((rm[3] + rm[5]) / 2.0) ((rm[4] + rm[6]) / 2.0)) then deleteItem ITQI_Rooms i)
	-- the building's own stair core: rooms keep out of it (it is built by the building)
	if ITQI_CoreR != undefined then
	(
		local cr = ITQI_CoreR
		for i = ITQI_Rooms.count to 1 by -1 do (rm = ITQI_Rooms[i]; if rm[2] != #corr and (rm[3] + rm[5]) / 2.0 > cr[1] and (rm[3] + rm[5]) / 2.0 < cr[3] and (rm[4] + rm[6]) / 2.0 > cr[2] and (rm[4] + rm[6]) / 2.0 < cr[4] then deleteItem ITQI_Rooms i)
		for i = 1 to ITQI_Rooms.count where ITQI_Rooms[i][2] == #core do ITQI_Rooms[i][2] = #store
	)
	itqiFinishes (z + 0.002)
	if ITQ_Interior.chkFurn.checked then itqiFurniture ITQ_Interior.ddStyle.selection (z + 0.022)
	itqiCeilings z1
	local spots = if ITQ_Interior.chkDown.checked then itqiDownlights z1 else #()
	if ITQ_Interior.ddMatMode.selection == 3 then for i = 1 to ITQI_M.count do ITQI_M[i] = 1
	-- the room table
	for rm in ITQI_Rooms do append ITQI_Table #(f, rm[1], (rm[5] - rm[3]) * (rm[6] - rm[4]), itqiMinArea rm[2])
	if ITQI_F.count == 0 then return undefined
	nd = mesh vertices:ITQI_V faces:ITQI_F materialIDs:ITQI_M
	for i = 1 to nd.numfaces do setFaceSmoothGroup nd i 0
	update nd
	nd.name = uniqueName ("ITQ_Interior_F" + (f as string) + "_")
	nd.transform = tm
	if src != undefined and isValidNode src then nd.parent = src
	setUserProp nd "ITQ_Interior" key
	nd.wirecolor = color 200 190 170
	-- tiles / planks at their real size
	if ITQ_Interior.ddFloorPat.selection > 1 then try (local um = Uvwmap maptype:4, us = ITQ_Interior.spTile.value * 4.0 * ITQI_GM; um.length = us; um.width = us; um.height = us; addModifier nd um) catch ()
	-- real lights at the downlights (photometric when available)
	if ITQ_Interior.chkRealLights.checked then for q in spots do
	(
		local lt = try (Free_Light name:(uniqueName "ITQ_Light_")) catch (try (Omnilight name:(uniqueName "ITQ_Light_") multiplier:0.25) catch (undefined))
		if lt != undefined then
		(
			try (lt.intensity = 900.0) catch ()
			lt.transform = (transMatrix (q * ITQI_GM)) * tm
			lt.parent = nd
			setUserProp lt "ITQ_Interior" key
		)
	)
	-- room names as text, flat on the floor
	if lbl then for rm in ITQI_Rooms do
	(
		tx = try (text text:rm[1] size:(0.35 * ITQI_GM) name:(uniqueName "ITQ_RoomName_")) catch (undefined)
		if tx != undefined then
		(
			tx.transform = (matrix3 1) * (transMatrix ([(rm[3] + rm[5]) / 2.0, (rm[4] + rm[6]) / 2.0, z + 0.05] * ITQI_GM)) * tm
			tx.parent = nd
			tx.wirecolor = color 30 30 30
			setUserProp tx "ITQ_Interior" key
		)
	)
	nd
)
-- tell the ITQ Building which floors carry an interior, so it leaves their inside empty (no double rooms / lights)
fn itqiMarkFloor b f on_ =
(
	local t, k = "," + (f as string) + ","
	if b == undefined or not (isValidNode b) then return false
	t = try (b.bIntFl) catch (return false)
	if t == "" then t = ","
	if on_ then (if (findString t k) == undefined then t += (f as string) + ",")
	else (local i = findString t k; if i != undefined then t = (substring t 1 i) + (substring t (i + k.count) (-1)))
	try (b.bIntFl = (if t == "," then "" else t)) catch ()
	true
)
fn itqiClear key =
(
	local o, del = #()
	for o in objects do if (getUserProp o "ITQ_Interior") == key then append del o
	for o in del do try (delete o) catch ()
)

/* ================= CAD (DWG imported as splines) ================= */
-- closed splines of a shape -> rings in meters in the shape's own space; the biggest is the outline
fn itqiSplineRings spl =
(
	local out = #(), s, seg, nSeg, nk, k1, k2, straight, pts, i, n, inv, q, v, best = -1.0, bi = 1, a
	inv = inverse spl.transform
	for s = 1 to (numSplines spl) do if isClosed spl s then
	(
		pts = #(); nSeg = numSegments spl s; nk = numKnots spl s
		for seg = 1 to nSeg do
		(
			k1 = seg; k2 = if seg == nk then 1 else seg + 1
			straight = ((getKnotType spl s k1) == #corner) and ((getKnotType spl s k2) == #corner)
			if straight then append pts (getKnotPoint spl s k1)
			else for i = 0 to 7 do append pts (interpBezier3D spl s seg (i / 8.0))
		)
		q = #()
		for v in pts do (local w = (v * inv) / ITQI_GM; append q [w.x, w.y, 0])
		if q.count >= 3 then append out q
	)
	for i = 1 to out.count do
	(
		a = 0.0
		for n = 1 to out[i].count do (local p1 = out[i][n], p2 = out[i][if n == out[i].count then 1 else n + 1]; a += p1.x * p2.y - p2.x * p1.y)
		if (abs a) > best then (best = abs a; bi = i)
	)
	if out.count > 1 and bi != 1 then (local tmp = out[1]; out[1] = out[bi]; out[bi] = tmp)
	out
)
-- every segment of the selected shapes becomes a wall (CAD wall lines -> 3D walls)
fn itqiWallsFromShapes h t =
(
	local o, s, seg, nSeg, nk, a, b, made = 0
	itqiReset()
	for o in selection where superClassOf o == Shape do
	(
		for s = 1 to (numSplines o) do
		(
			nSeg = numSegments o s; nk = numKnots o s
			for seg = 1 to nSeg do
			(
				a = (getKnotPoint o s seg) / ITQI_GM
				b = (getKnotPoint o s (if seg == nk then 1 else seg + 1)) / ITQI_GM
				itqiSegWall a b t (a.z) (a.z + h) 1
				made += 1
			)
		)
	)
	if ITQI_F.count > 0 then
	(
		local nd = mesh vertices:ITQI_V faces:ITQI_F materialIDs:ITQI_M
		for s = 1 to nd.numfaces do setFaceSmoothGroup nd s 0
		update nd
		nd.name = uniqueName "ITQ_CAD_Walls_"
		nd.material = itqiMaterial 1
	)
	made
)

/* ================= dialog ================= */
rollout ITQ_Interior "ITQ Interior" width:300
(
	local srcB = undefined, srcS = undefined
	fn bFilt o = (try (classOf o == ITQ_Building) catch (false))
	fn sFilt o = superClassOf o == Shape
	group "1. Plan"
	(
		radiobuttons rbSrc "" labels:#("ITQ Building", "Closed spline (CAD)") columns:2
		pickbutton pbB "Pick ITQ Building" width:270 filter:bFilt
		pickbutton pbS "Pick closed spline (outline)" width:270 filter:sFilt
		label lSrc "Nothing picked" align:#left
		spinner spNF "Floors (spline):" type:#integer range:[1,200,1] fieldwidth:46
		spinner spZ0 "Floor 1 level (m):" type:#float range:[-50,500,0.45] fieldwidth:46
		spinner spFH "Floor height (m):" type:#float range:[2,10,3.3] fieldwidth:46
	)
	group "2. Floors"
	(
		dropdownlist ddFloor "Build on:" items:#("All floors")
		checkbox chkLobby "Ground floor = lobby + core" checked:true
	)
	group "3. Program"
	(
		dropdownlist ddProg "Division:" items:#("Apartments", "Hotel rooms", "Offices", "Villa", "Custom room list")
		spinner spUnitW "Unit / room width (m):" type:#float range:[2.5,30,8] fieldwidth:46
		spinner spCorr "Corridor width (m):" type:#float range:[1.0,5,1.6] fieldwidth:46
		spinner spWallT "Inner wall (m):" type:#float range:[0.06,0.5,0.15] fieldwidth:46
		checkbox chkCore "Stairs + lift core" checked:true
		edittext edCustom "Rooms (name:m2, ...):" text:"Living:30, Kitchen:12, Bedroom:15, Bedroom:13, Bath:5, Bath:4" labelOnTop:true
	)
	group "4. Style & finishes"
	(
		checkbox chkStyleAuto "Match the building style" checked:true
		dropdownlist ddStyle "Interior style:" items:#("Modern", "Classic", "Arabic / Majlis", "Japanese", "Scandinavian")
		dropdownlist ddCeil "Ceilings:" items:#("None", "Flat", "Cove + light line", "Coffered", "Wood slats", "Auto (by room)") selection:6
		dropdownlist ddFloorPat "Floor pattern:" items:#("Plain", "Square tiles", "Planks / running bond", "Small tiles", "English bond")
		spinner spTile "Tile / plank size (m):" type:#float range:[0.05,3,0.6] fieldwidth:46
		checkbox chkDown "Downlights" checked:true
		checkbox chkRealLights "Real lights (photometric)" checked:false
		dropdownlist ddMatMode "Material IDs:" items:#("By type (floors, walls...)", "One per room", "All one ID")
		checkbox chkFurn "Furniture blocks" checked:true
		checkbox chkLbl "Room names (text)" checked:false
	)
	button btnGo "Build / update interior" width:270 height:30
	button btnClear "Remove interior" width:270
	listbox lbRooms "Rooms (* = smaller than the minimum):" height:9
	button btnCsv "Export room table (CSV)" width:270
	group "CAD (DWG imported into 3ds Max)"
	(
		button btnWalls "3D walls from the selected lines" width:270 tooltip:"Every segment of the selected shapes becomes a wall"
		spinner spCadH "Wall height (m):" type:#float range:[0.5,20,3.0] fieldwidth:46
		spinner spCadT "Wall thickness (m):" type:#float range:[0.05,1,0.2] fieldwidth:46
		button btnNewB "New ITQ Building from the picked spline" width:270 tooltip:"The outline of the CAD plan becomes the exterior (closed spline; a second one inside = courtyard)"
	)
	fn nFloors = if rbSrc.state == 1 and srcB != undefined and isValidNode srcB then (try (srcB.bFloors) catch (1)) else spNF.value
	fn fillFloors =
	(
		local it = #("All floors"), k
		for k = 1 to (nFloors()) do append it ("Floor " + (k as string) + (if k == 1 then " (ground)" else ""))
		ddFloor.items = it
		if ddFloor.selection > it.count then ddFloor.selection = 1
	)
	fn sync =
	(
		pbB.enabled = rbSrc.state == 1; pbS.enabled = rbSrc.state == 2
		spNF.enabled = rbSrc.state == 2; spZ0.enabled = rbSrc.state == 2; spFH.enabled = rbSrc.state == 2
		spUnitW.enabled = ddProg.selection <= 3; spCorr.enabled = ddProg.selection <= 3; chkCore.enabled = ddProg.selection <= 3
		edCustom.enabled = ddProg.selection == 5
		lSrc.text = if rbSrc.state == 1 then (if srcB != undefined and isValidNode srcB then ("Building: " + srcB.name) else "No building picked") else (if srcS != undefined and isValidNode srcS then ("Spline: " + srcS.name) else "No spline picked")
		fillFloors()
	)
	fn showTable =
	(
		local it = #(), r
		for r in ITQI_Table do append it ("F" + (r[1] as string) + "  " + r[2] + "  " + (formattedPrint r[3] format:".1f") + " m2" + (if r[4] > 0 and r[3] < r[4] then "  * min " + (formattedPrint r[4] format:".0f") else ""))
		lbRooms.items = it
	)
	-- the plan, level and height of floor f from the picked source; undefined when not available
	fn floorData f =
	(
		local info, rings, z, h, bb, sl = 0.3
		if rbSrc.state == 1 then
		(
			if srcB == undefined or not (isValidNode srcB) then return undefined
			info = try (srcB.itqFloorInfo f) catch (undefined)
			if info != undefined then (rings = info[1]; z = info[2] + info[4]; h = info[3] - info[4])
			else
			(
				-- older building: its box and the floor heights from its settings
				bb = nodeGetBoundingBox srcB srcB.transform
				rings = #(#([bb[1].x / ITQI_GM, bb[1].y / ITQI_GM, 0], [bb[2].x / ITQI_GM, bb[1].y / ITQI_GM, 0], [bb[2].x / ITQI_GM, bb[2].y / ITQI_GM, 0], [bb[1].x / ITQI_GM, bb[2].y / ITQI_GM, 0]))
				z = srcB.bPlinth + (if f == 1 then 0.0 else srcB.bGroundH + (f - 2) * srcB.bFloorH) + srcB.bSlabT
				h = (if f == 1 then srcB.bGroundH else srcB.bFloorH) - srcB.bSlabT
			)
			if info != undefined and info.count >= 9 then #(rings, z, h, srcB.transform, srcB, info[6], info[7], info[8], info[9]) else #(rings, z, h, srcB.transform, srcB)
		)
		else
		(
			if srcS == undefined or not (isValidNode srcS) then return undefined
			rings = itqiSplineRings srcS
			if rings.count == 0 then return undefined
			#(rings, spZ0.value + (f - 1) * spFH.value, spFH.value - sl, srcS.transform, srcS)
		)
	)
	on ITQ_Interior open do (ITQI_GM = units.decodeValue "1m"; sync())
	on rbSrc changed st do sync()
	on ddProg selected i do sync()
	on spNF changed v do fillFloors()
	on pbB picked o do (srcB = o; sync())
	on pbS picked o do (srcS = o; sync())
	-- building -> interior style (Modern, Classic, Arabic, Japanese, Scandinavian)
	fn styleFromBuilding bs = (local mp = #(1, 2, 3, 2, 2, 2, 1, 1, 1, 4, 4, 5, 5); if bs >= 1 and bs <= mp.count then mp[bs] else 1)
	-- the shared grid of floor f: bay lines of the facades and the stair core of the building
	fn setGrid d =
	(
		local L, q, t
		ITQI_SnapX = #(); ITQI_SnapY = #(); ITQI_CoreR = undefined
		if d == undefined or d.count < 6 or d[6] == undefined then return false
		-- curtain wall: the walls may meet the glass anywhere
		if not d[9] then for L in d[6] do for t in L[5] do
		(
			q = L[1] + L[2] * t
			if (abs L[2].y) < 0.05 then append ITQI_SnapX q.x
			if (abs L[2].x) < 0.05 then append ITQI_SnapY q.y
		)
		ITQI_CoreR = d[8]
		if chkStyleAuto.checked and d[7] != undefined then ddStyle.selection = styleFromBuilding d[7][1]
	)
	-- build / update floors f0..f1 of the picked source (also called from the ITQ Building)
	fn buildRange f0 f1 =
	(
		local f, d, key, nd, mt, cnt = 0, nF = nFloors(), err = undefined
		ITQI_GM = units.decodeValue "1m"
		if (rbSrc.state == 1 and (srcB == undefined or not (isValidNode srcB))) or (rbSrc.state == 2 and (srcS == undefined or not (isValidNode srcS))) then
		(
			messageBox "Pick an ITQ Building or a closed spline first." title:"ITQ Interior"
			return 0
		)
		undo "ITQ Interior" on
		(
			ITQI_Table = #()
			for f = (amax #(1, f0)) to (amin #(nF, f1)) do
			(
				d = floorData f
				if d != undefined then
				(
					setGrid d
					mt = itqiMaterial ddStyle.selection
					key = d[5].name + "|" + (f as string)
					itqiClear key
					nd = try (itqiBuildFloor d[5] d[4] key f d[1] d[2] d[3] ddProg.selection (chkCore.checked and ITQI_CoreR == undefined) (chkLobby.checked and f == 1 and nF > 1 and ddProg.selection != 4) chkLbl.checked) catch (err = getCurrentException(); undefined)
					if nd != undefined then (nd.material = if ddMatMode.selection == 2 then itqiRoomMats mt else mt; cnt += 1)
					if rbSrc.state == 1 then itqiMarkFloor d[5] f (nd != undefined)
				)
			)
		)
		showTable()
		if err != undefined then messageBox ("Some floors could not be built:\n" + err) title:"ITQ Interior"
		else if cnt == 0 then messageBox "No interior was built (the plan may be too small)." title:"ITQ Interior"
		redrawViews()
		cnt
	)
	fn clearRange f0 f1 =
	(
		local f, d
		undo "ITQ Interior remove" on for f = (amax #(1, f0)) to (amin #(nFloors(), f1)) do
		(
			d = floorData f
			if d != undefined then (itqiClear (d[5].name + "|" + (f as string)); if rbSrc.state == 1 then itqiMarkFloor d[5] f false)
		)
		ITQI_Table = #(); showTable(); redrawViews()
	)
	fn useBuilding b = (srcB = b; rbSrc.state = 1; sync())
	on btnGo pressed do
	(
		local nF = nFloors()
		if ddFloor.selection == 1 then buildRange 1 nF else buildRange (ddFloor.selection - 1) (ddFloor.selection - 1)
	)
	on btnClear pressed do clearRange 1 (nFloors())
	on btnCsv pressed do
	(
		local fn2 = getSaveFileName caption:"Room table" types:"CSV (*.csv)|*.csv", fs, r
		if fn2 != undefined then
		(
			fs = createFile fn2
			format "Floor,Room,Area m2,Minimum m2,OK\n" to:fs
			for r in ITQI_Table do format "%,%,%,%,%\n" r[1] r[2] (formattedPrint r[3] format:".2f") r[4] (if r[4] > 0 and r[3] < r[4] then "no" else "yes") to:fs
			close fs
		)
	)
	on btnWalls pressed do
	(
		local n
		ITQI_GM = units.decodeValue "1m"
		undo "ITQ CAD walls" on (n = itqiWallsFromShapes spCadH.value spCadT.value)
		if n == 0 then messageBox "Select the wall lines (shapes) imported from the DWG first." title:"ITQ Interior"
		redrawViews()
	)
	on btnNewB pressed do
	(
		local b = undefined
		if srcS == undefined or not (isValidNode srcS) then messageBox "Pick the closed outline spline first (1. Plan > Closed spline)." title:"ITQ Interior"
		else
		(
			if ITQ_NewBuilding == undefined then try (fileIn ((getDir #userScripts) + "\\ITQAN\\ITQ_Building.ms")) catch ()
			b = try (ITQ_Building()) catch (undefined)
			if b == undefined then messageBox "ITQ Building could not be loaded." title:"ITQ Interior"
			else
			(
				undo "ITQ Building from CAD" on
				(
					b.transform = srcS.transform
					b.bSpline = srcS; b.bShape = 9
					try (b.material = ITQ_BuildingMaterial()) catch ()
					select b
				)
				srcB = b; rbSrc.state = 1; sync()
			)
		)
	)
)

rollout ITQ_InteriorHelp "How to use" width:300
(
	label h1 "1. Pick the ITQ Building (or a closed spline" align:#left
	label h2 "    from a CAD plan + its floors and heights)." align:#left
	label h3 "2. Choose the floor (or all floors)." align:#left
	label h4 "3. Choose the division: apartments, hotel," align:#left
	label h5 "    offices, villa or your own room list." align:#left
	label h6 "4. Press Build / update interior." align:#left
	label h7 "    Press it again after changing anything:" align:#left
	label h8 "    the old interior of that floor is replaced." align:#left
	label h9 "The building leaves those floors empty inside." align:#left
	label h10 "Remove interior gives them back." align:#left
)
global ITQ_InteriorFloater
fn ITQ_InteriorOpen =
(
	try (closeRolloutFloater ITQ_InteriorFloater) catch ()
	try (destroyDialog ITQ_Interior) catch ()
	-- a floater: it scrolls, its height can be dragged, and each part can be folded
	local hgt = try (amin #(820, ((getMAXWindowSize()).y - 120) as integer)) catch (760)
	ITQ_InteriorFloater = newRolloutFloater "ITQ Interior" 320 hgt
	addRollout ITQ_InteriorHelp ITQ_InteriorFloater rolledUp:true
	addRollout ITQ_Interior ITQ_InteriorFloater
)
macroScript ITQ_Interior_MS category:"ITQAN Tools" buttonText:"Interior" tooltip:"ITQ Interior - divide the floors into rooms (apartments, hotel, offices, villa)"
( ITQ_InteriorOpen() )
