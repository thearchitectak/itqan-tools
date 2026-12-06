-- ITQAN Tools | ITQ Floor Generator v2 (scripted modifier)
-- Supported: 3ds Max 2016 - 2027 (any renderer: Corona, V-Ray, Arnold, Scanline)
-- Apply to a flat floor object (Plane, Editable Poly/Mesh lying in its local XY plane, any outline, holes allowed).
-- Wood: straight, brick offsets, herringbone (single/double/triple), chevron, basketweave, mixed widths.
-- Tiles / stone / marble: grid, running bond, diagonal, hexagon, octagon + dot, Versailles, pinwheel, herringbone, basketweave, chevron.
-- Borders (marble frames) with square or mitred corners, bevel, gaps, random height / tilt, material IDs and UVs per tile.
-- Only the outline of each tile is drawn: internal triangle edges are hidden.
-- v1.3.1: material ID distribution (weights %, no same neighbours, sequence, rows / bands, gradient, checker),
--         random gap width and random edge profile size per tile.
-- v1.2.7: faster rebuilds (native weld / edges / smoothing, one inside-test per tile).
-- v1.2.6: edge profiles (chamfer, round fillet, cove, ogee, stepped) with segments, weld vertices per tile,
--         cap bottom (closed tiles), grout base slab, auto smooth.

plugin simpleMeshMod ITQ_FloorGenerator
	name:"ITQ Floor Generator"
	classID:#(0x5a1d2e31, 0x7c4b9f02)
	category:"ITQAN Tools"
	version:2
(
	local WOOD_NAMES = #("Straight - random lengths", "Brick 1/2 offset", "Offset 1/3", "Offset 1/4", "Stacked (no offset)", "Herringbone", "Double herringbone", "Triple herringbone", "Chevron", "Basketweave", "Mixed widths")
	local WOOD_IDS = #(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11)
	local TILE_NAMES = #("Grid", "Running bond 1/2", "Offset 1/3", "Diagonal 45", "Hexagon", "Octagon + dot", "Versailles (mixed sizes)", "Pinwheel (hopscotch)", "Herringbone", "Basketweave", "Chevron")
	local TILE_IDS = #(5, 2, 3, 12, 13, 14, 15, 16, 6, 10, 9)
	local VERS = #(#(0,0,2,3), #(2,0,4,2), #(4,0,6,1), #(4,1,5,2), #(5,1,6,3), #(2,2,3,3), #(3,2,5,4), #(0,3,2,4), #(2,3,3,5), #(5,3,6,4), #(0,4,2,6), #(2,5,3,6), #(3,4,6,6))
	local MAX_TILES = 40000

	-- working data (rebuilt on every update)
	local gP, gD, gK, fP, fD, fK
	local gbx0, gby0, gbx1, gby1, gOver
	local gTris, gOpen, gTbb, gBuckets, gNX, gNY, gCX, gCY, gFX0, gFY0, gStamp, gQ
	local gZ0, gTol, gTiny
	local oV, oFaces, oI, oVis, oUV
	local cId, cZ, cTilt, cUVo, cOuter
	local gDrag = false, gForce = false, gPrev = false, gCache = undefined
	local gCap = false, gRanges, gInside = false
	local gNIDs = 1, gIdW, gIdPre, gIdGrid, gIdNX, gIdNY, gIdCell, gIdX0, gIdY0, gSeq = 0, gPmin = 0.0, gPmax = 1.0

	parameters pPat rollout:rPat
	(
		floorType type:#integer default:1
		patternIdx type:#integer default:1
		sizeL type:#worldUnits ui:spL default:120.0
		sizeW type:#worldUnits ui:spW default:20.0
		lengthVar type:#float ui:spVar default:30.0
		chevAngle type:#float ui:spChev default:45.0
		patAngle type:#float ui:spAng default:0.0
		offsetX type:#worldUnits ui:spOffX default:0.0
		offsetY type:#worldUnits ui:spOffY default:0.0
		autoUpdate type:#boolean ui:chkAuto default:true
		rev type:#integer default:0
	)
	parameters pGap rollout:rGap
	(
		gapWidth type:#worldUnits ui:spGap default:0.3
		gapDepth type:#worldUnits ui:spGapD default:0.3
		bevelSize type:#worldUnits ui:spBev default:0.0
		bevelHeight type:#worldUnits ui:spBevH default:0.0
		fillGrout type:#boolean ui:chkGrout default:true
		closeEdges type:#boolean ui:chkClose default:true
		edgeProfile type:#integer ui:ddProf default:2
		edgeSegs type:#integer ui:spSegs default:6
		profileOn type:#integer ui:ddProfOn default:1
	)
	parameters pBorder rollout:rBorder
	(
		borderCount type:#integer ui:spBc default:0
		borderWidth type:#worldUnits ui:spBw default:15.0
		borderPiece type:#worldUnits ui:spBp default:60.0
		cornerStyle type:#integer ui:ddCorner default:1
		borderOwnID type:#boolean ui:chkBid default:true
	)
	parameters pVar rollout:rVar
	(
		heightVar type:#worldUnits ui:spHV default:0.0
		tiltVar type:#float ui:spTilt default:0.0
		numIDs type:#integer ui:spIDs default:1
		seedVal type:#integer ui:spSeed default:12345
		idMode type:#integer ui:ddIdMode default:1
		idWeights type:#string ui:etWts default:""
		idAngle type:#float ui:spIdAng default:0.0
		bandWidth type:#worldUnits ui:spBand default:0.0
		idNoise type:#float ui:spIdNoise default:0.0
		gapVar type:#float ui:spGapVar default:0.0
		profVar type:#float ui:spProfVar default:0.0
	)
	parameters pMap rollout:rMap
	(
		uvMode type:#integer ui:ddUV default:1
		uvRot90 type:#boolean ui:chkRot default:false
		texLength type:#worldUnits ui:spTexL default:200.0
		texWidth type:#worldUnits ui:spTexW default:20.0
	)
	parameters pOut rollout:rOut
	(
		weldVerts type:#boolean ui:chkWeld default:true
		weldThresh type:#worldUnits ui:spWeld default:0.001
		capBottom type:#boolean ui:chkCap default:false
		slabThick type:#worldUnits ui:spSlab default:0.0
		doSmooth type:#boolean ui:chkSmooth default:true
		smoothAng type:#float ui:spSmooth default:30.0
	)

	fn patId =
	(
		local ids = if floorType == 1 then WOOD_IDS else TILE_IDS
		ids[amin #(amax #(patternIdx, 1), ids.count)]
	)

	rollout rPat "Pattern"
	(
		dropdownlist ddType "Floor type:" items:#("Wood / parquet", "Tiles / stone / marble")
		dropdownlist ddPat "Pattern:" items:#()
		spinner spL "Length / size:" type:#worldunits range:[0.1,100000,120] fieldwidth:56
		spinner spW "Width / unit:" type:#worldunits range:[0.1,100000,20] fieldwidth:56
		spinner spVar "Length random %:" type:#float range:[0,90,30] fieldwidth:56
		spinner spChev "Chevron angle:" type:#float range:[10,80,45] fieldwidth:56
		spinner spAng "Rotation (deg):" type:#float range:[-360,360,0] fieldwidth:56
		spinner spOffX "Offset X:" type:#worldunits range:[-100000,100000,0] fieldwidth:56
		spinner spOffY "Offset Y:" type:#worldunits range:[-100000,100000,0] fieldwidth:56
		checkbox chkAuto "Auto update" checked:true across:2
		button btnUpd "Update now" width:80 align:#right
		label lblInfo "" align:#left
		label lblInfo2 "" align:#left
		on btnUpd pressed do (gForce = true; rev += 1)

		fn syncUI =
		(
			ddType.selection = floorType
			ddPat.items = if floorType == 1 then WOOD_NAMES else TILE_NAMES
			ddPat.selection = amin #(amax #(patternIdx, 1), ddPat.items.count)
			local pid = patId()
			spVar.enabled = (pid == 1 or pid == 11)
			spChev.enabled = (pid == 9)
			spW.enabled = not (pid == 13 or pid == 14)
		)
		on rPat open do syncUI()
		on ddType selected i do
		(
			-- keep the user's sizes and every other setting: only the pattern list changes
			floorType = i
			patternIdx = 1
			syncUI()
		)
		on ddPat selected i do (patternIdx = i; syncUI())
		on spL buttondown do gDrag = true
		on spL buttonup do (gDrag = false; rev += 1)
		on spW buttondown do gDrag = true
		on spW buttonup do (gDrag = false; rev += 1)
		on spVar buttondown do gDrag = true
		on spVar buttonup do (gDrag = false; rev += 1)
		on spChev buttondown do gDrag = true
		on spChev buttonup do (gDrag = false; rev += 1)
		on spAng buttondown do gDrag = true
		on spAng buttonup do (gDrag = false; rev += 1)
		on spOffX buttondown do gDrag = true
		on spOffX buttonup do (gDrag = false; rev += 1)
		on spOffY buttondown do gDrag = true
		on spOffY buttonup do (gDrag = false; rev += 1)
	)
	rollout rGap "Gaps and edges"
	(
		spinner spGap "Gap width:" type:#worldunits range:[0,1000,0.3] fieldwidth:56
		spinner spGapD "Gap depth:" type:#worldunits range:[0,1000,0.3] fieldwidth:56
		checkbox chkGrout "Fill grout (gap bottom)" checked:true
		checkbox chkClose "Close edges at the outline" checked:true
		group "Edge profile (fillet)"
		(
			dropdownlist ddProf "Shape:" items:#("None (sharp)", "Chamfer (straight)", "Round (fillet)", "Cove (concave)", "Ogee (S-curve)", "Stepped")
			spinner spBev "Profile size:" type:#worldunits range:[0,1000,0] fieldwidth:56
			spinner spBevH "Profile height:" type:#worldunits range:[0,1000,0] fieldwidth:56
			spinner spSegs "Segments:" type:#integer range:[1,32,6] fieldwidth:56
			dropdownlist ddProfOn "Apply to:" items:#("Tiles and frames", "Tiles only", "Frames only")
		)
		fn syncEdge =
		(
			local en = edgeProfile > 1
			spBev.enabled = en; spBevH.enabled = en; ddProfOn.enabled = en
			spSegs.enabled = edgeProfile > 2
		)
		on rGap open do syncEdge()
		on ddProf selected i do (edgeProfile = i; syncEdge())
		on spSegs buttondown do gDrag = true
		on spSegs buttonup do (gDrag = false; rev += 1)
		on spGap buttondown do gDrag = true
		on spGap buttonup do (gDrag = false; rev += 1)
		on spGapD buttondown do gDrag = true
		on spGapD buttonup do (gDrag = false; rev += 1)
		on spBev buttondown do gDrag = true
		on spBev buttonup do (gDrag = false; rev += 1)
		on spBevH buttondown do gDrag = true
		on spBevH buttonup do (gDrag = false; rev += 1)
	)
	rollout rBorder "Borders (frames)"
	(
		spinner spBc "Frame bands:" type:#integer range:[0,6,0] fieldwidth:56
		spinner spBw "Band width:" type:#worldunits range:[0.1,100000,15] fieldwidth:56
		spinner spBp "Piece length:" type:#worldunits range:[0,100000,60] fieldwidth:56
		label lblBp "(0 = one piece per side)" align:#right
		dropdownlist ddCorner "Corners:" items:#("Square corner blocks", "Mitred (45 deg)")
		checkbox chkBid "Frames get their own Material ID" checked:true
		on spBc buttondown do gDrag = true
		on spBc buttonup do (gDrag = false; rev += 1)
		on spBw buttondown do gDrag = true
		on spBw buttonup do (gDrag = false; rev += 1)
		on spBp buttondown do gDrag = true
		on spBp buttonup do (gDrag = false; rev += 1)
	)
	rollout rVar "Variation"
	(
		spinner spHV "Height random:" type:#worldunits range:[0,1000,0] fieldwidth:56
		spinner spTilt "Tilt random (deg):" type:#float range:[0,10,0] fieldwidth:56
		spinner spIDs "Material IDs:" type:#integer range:[1,100,1] fieldwidth:56
		spinner spSeed "Seed:" type:#integer range:[0,999999,12345] fieldwidth:56
		button btnSeed "New random seed" width:140
		on btnSeed pressed do seedVal = random 1 999999
		on spHV buttondown do gDrag = true
		on spHV buttonup do (gDrag = false; rev += 1)
		on spTilt buttondown do gDrag = true
		on spTilt buttonup do (gDrag = false; rev += 1)
		on spIDs buttondown do gDrag = true
		on spIDs buttonup do (gDrag = false; rev += 1)
		on spSeed buttondown do gDrag = true
		on spSeed buttonup do (gDrag = false; rev += 1)
		group "Material ID distribution"
		(
			dropdownlist ddIdMode "Distribution:" items:#("Random", "Random - no same neighbours", "Sequence 1, 2, 3 ...", "Rows / bands", "Gradient across the floor", "Checker")
			edittext etWts "Weights %:" text:""
			label lblWts "e.g. 60,30,10  (empty = equal)" align:#right
			spinner spIdAng "Direction (deg):" type:#float range:[-360,360,0] fieldwidth:56
			spinner spBand "Band width:" type:#worldunits range:[0,100000,0] fieldwidth:56
			label lblBand "(0 = one tile row)" align:#right
			spinner spIdNoise "Mix with random %:" type:#float range:[0,100,0] fieldwidth:56
		)
		group "Per-tile randomness"
		(
			spinner spGapVar "Gap width random %:" type:#float range:[0,100,0] fieldwidth:56
			spinner spProfVar "Edge profile random %:" type:#float range:[0,100,0] fieldwidth:56
		)
		fn syncIds =
		(
			local m = idMode
			etWts.enabled = m <= 2
			spIdAng.enabled = m == 4 or m == 5
			spBand.enabled = m == 4
			spIdNoise.enabled = m >= 3
		)
		on rVar open do syncIds()
		on ddIdMode selected i do (idMode = i; syncIds())
		on spIdAng buttondown do gDrag = true
		on spIdAng buttonup do (gDrag = false; rev += 1)
		on spBand buttondown do gDrag = true
		on spBand buttonup do (gDrag = false; rev += 1)
		on spIdNoise buttondown do gDrag = true
		on spIdNoise buttonup do (gDrag = false; rev += 1)
		on spGapVar buttondown do gDrag = true
		on spGapVar buttonup do (gDrag = false; rev += 1)
		on spProfVar buttondown do gDrag = true
		on spProfVar buttonup do (gDrag = false; rev += 1)
	)
	rollout rMap "Mapping"
	(
		dropdownlist ddUV "UVs:" items:#("Per tile (random offset)", "Continuous across tiles")
		checkbox chkRot "Random 90 deg rotation per tile"
		spinner spTexL "Texture length:" type:#worldunits range:[0.1,100000,200] fieldwidth:56
		spinner spTexW "Texture width:" type:#worldunits range:[0.1,100000,20] fieldwidth:56
		on spTexL buttondown do gDrag = true
		on spTexL buttonup do (gDrag = false; rev += 1)
		on spTexW buttondown do gDrag = true
		on spTexW buttonup do (gDrag = false; rev += 1)
	)
	rollout rOut "Weld / Cap / Smooth"
	(
		checkbox chkWeld "Weld vertices (per tile)" checked:true
		spinner spWeld "Weld threshold:" type:#worldunits range:[0,1000,0.001] fieldwidth:56
		checkbox chkCap "Cap bottom (closed tiles)"
		spinner spSlab "Grout base thickness:" type:#worldunits range:[0,100000,0] fieldwidth:56
		label lblSlab "(closes the grout as a slab, 0 = off)" align:#right
		checkbox chkSmooth "Auto smooth" checked:true across:2
		spinner spSmooth "Angle:" type:#float range:[0,180,30] fieldwidth:40
		label lblW "Auto smooth needs Weld on." align:#left
		on spWeld buttondown do gDrag = true
		on spWeld buttonup do (gDrag = false; rev += 1)
		on spSlab buttondown do gDrag = true
		on spSlab buttonup do (gDrag = false; rev += 1)
		on spSmooth buttondown do gDrag = true
		on spSmooth buttonup do (gDrag = false; rev += 1)
	)

	------------------------------------------------------------ geometry helpers
	fn area2 poly =
	(
		local s = 0.0, n = poly.count
		for i = 1 to n do (local a = poly[i], b = poly[if i == n then 1 else i + 1]; s += a.x * b.y - b.x * a.y)
		s * 0.5
	)
	fn rotP p ang = [p.x * (cos ang) - p.y * (sin ang), p.x * (sin ang) + p.y * (cos ang)]
	fn posMod a b = (local r = mod a b; if r < 0 then r += b; r)
	fn rectP x0 y0 x1 y1 = #([x0, y0], [x1, y0], [x1, y1], [x0, y1])
	fn revPoly poly = (local res = #(); for i = poly.count to 1 by -1 do append res poly[i]; res)
	-- rotate a polygon (explicit loop: "for ... collect" on locals fails inside scripted plugins)
	fn rotPoly poly ang = (local res = #(); for p in poly do append res (rotP p ang); res)
	fn hexPoly cx cy hr = (local res = #(); for a in #(0, 60, 120, 180, 240, 300) do append res [cx + hr * (cos a), cy + hr * (sin a)]; res)

	-- Sutherland-Hodgman: clip any polygon by a convex CCW window
	fn clipPoly subj win =
	(
		local res = subj
		local nw = win.count
		for i = 1 to nw while res.count > 0 do
		(
			local a = win[i], b = win[if i == nw then 1 else i + 1]
			local ex = b.x - a.x, ey = b.y - a.y
			local src = res
			res = #()
			local n = src.count
			for k = 1 to n do
			(
				local p = src[k], q = src[if k == n then 1 else k + 1]
				local sp = ex * (p.y - a.y) - ey * (p.x - a.x)
				local sq = ex * (q.y - a.y) - ey * (q.x - a.x)
				if sp >= 0 then append res p
				if (sp >= 0) != (sq >= 0) then (local t = sp / (sp - sq); append res (p + (q - p) * t))
			)
		)
		res
	)
	fn cleanPoly poly tol =
	(
		local res = #()
		for p in poly do
		(
			if res.count == 0 then append res p
			else (local d = p - res[res.count]; if (abs d.x) > tol or (abs d.y) > tol then append res p)
		)
		if res.count > 1 then (local d = res[1] - res[res.count]; if (abs d.x) <= tol and (abs d.y) <= tol then deleteItem res res.count)
		res
	)
	-- inset a convex CCW polygon by dist (returns #() when it collapses)
	fn insetPoly poly dist =
	(
		if dist <= 0 then return poly
		local n = poly.count
		local lns = #()
		for i = 1 to n do
		(
			local a = poly[i], b = poly[if i == n then 1 else i + 1]
			local dx = b.x - a.x, dy = b.y - a.y
			local ln = sqrt (dx * dx + dy * dy)
			if ln > 1e-9 then (local nx = -dy / ln, ny = dx / ln; append lns #(nx, ny, nx * a.x + ny * a.y + dist, dx, dy))
		)
		local m = lns.count
		if m < 3 then return #()
		local res = #()
		for i = 1 to m do
		(
			local l1 = lns[if i == 1 then m else i - 1], l2 = lns[i]
			local det = l1[1] * l2[2] - l1[2] * l2[1]
			if abs det > 1e-9 then append res [(l1[3] * l2[2] - l1[2] * l2[3]) / det, (l1[1] * l2[3] - l1[3] * l2[1]) / det]
		)
		if res.count != m or (area2 res) <= gTiny then return #()
		-- reject inverted results (an edge that flipped direction)
		local ok2 = true
		for i = 1 to m while ok2 do
		(
			local a = res[i], b = res[if i == m then 1 else i + 1]
			if ((b.x - a.x) * lns[i][4] + (b.y - a.y) * lns[i][5]) <= 0 then ok2 = false
		)
		if ok2 then res else #()
	)
	fn onSeg p q a b tol =
	(
		local dx = b.x - a.x, dy = b.y - a.y
		local ln = sqrt (dx * dx + dy * dy)
		if ln < 1e-9 then false
		else ((abs (dx * (p.y - a.y) - dy * (p.x - a.x))) / ln < tol and (abs (dx * (q.y - a.y) - dy * (q.x - a.x))) / ln < tol)
	)
	fn onPolyEdge p q poly tol =
	(
		local hit = false, n = poly.count
		for i = 1 to n while not hit do hit = onSeg p q poly[i] poly[if i == n then 1 else i + 1] tol
		hit
	)
	fn onOpenTri p q ti tol =
	(
		local t = gTris[ti], o = gOpen[ti], hit = false
		for i = 1 to 3 while not hit do (if o[i] then hit = onSeg p q t[i] t[if i == 3 then 1 else i + 1] tol)
		hit
	)

	------------------------------------------------------------ pattern generators (pattern frame)
	fn addTile poly dirDeg kind =
	(
		if gP.count >= MAX_TILES then (gOver = true; return false)
		local mnx = 1e30, mny = 1e30, mxx = -1e30, mxy = -1e30
		for p in poly do (if p.x < mnx then mnx = p.x; if p.x > mxx then mxx = p.x; if p.y < mny then mny = p.y; if p.y > mxy then mxy = p.y)
		if mxx < gbx0 or mnx > gbx1 or mxy < gby0 or mny > gby1 then return false
		if (area2 poly) < 0 then poly = revPoly poly
		append gP poly; append gD dirDeg; append gK kind
		true
	)
	fn addRect x0 y0 x1 y1 dirDeg kind = addTile (rectP x0 y0 x1 y1) dirDeg kind

	fn genRows pid =
	(
		local lb = amax #(sizeL, 0.1), wb = amax #(sizeW, 0.1)
		local r = (floor (gby0 / wb)) as integer
		local rowY = r * wb
		while rowY < gby1 and not gOver do
		(
			local rw = wb
			if pid == 11 then rw = wb * (#(1.0, 1.0, 1.5, 2.0))[random 1 4]
			local stag = case pid of
			(
				1: random 0.0 lb
				11: random 0.0 lb
				2: (posMod r 2) * lb / 2.0
				3: (posMod r 3) * lb / 3.0
				4: (posMod r 4) * lb / 4.0
				default: 0.0
			)
			local x = (floor ((gbx0 - stag) / lb)) * lb + stag - lb
			while x < gbx1 and not gOver do
			(
				local ln = lb
				if (pid == 1 or pid == 11) and lengthVar > 0 then ln = lb * (1.0 + (random (-lengthVar) lengthVar) / 100.0)
				ln = amax #(ln, lb * 0.1)
				addRect x rowY (x + ln) (rowY + rw) 0.0 1
				x += ln
			)
			rowY += rw
			r += 1
		)
	)
	fn genHerring nStrips =
	(
		local lb = amax #(sizeL, 0.1), ws = amax #(sizeW, 0.1)
		local wn = ws * nStrips
		if wn >= lb then lb = wn * 2.0
		local k0 = (floor ((gbx0 - gby1) / (2.0 * lb))) as integer - 2
		local k1 = (ceil ((gbx1 - gby0) / (2.0 * lb))) as integer + 2
		local t0 = (floor ((gbx0 + gby0 - 2.0 * lb) / (2.0 * wn))) as integer - 2
		local t1 = (ceil ((gbx1 + gby1) / (2.0 * wn))) as integer + 2
		for k = k0 to k1 while not gOver do
		(
			for t = t0 to t1 while not gOver do
			(
				local x0 = k * lb + t * wn, y0 = -k * lb + t * wn
				for s = 0 to nStrips - 1 do
				(
					addRect x0 (y0 + s * ws) (x0 + lb) (y0 + (s + 1) * ws) 0.0 1
					addRect (x0 + s * ws) (y0 + wn) (x0 + (s + 1) * ws) (y0 + wn + lb) 90.0 1
				)
			)
		)
	)
	fn genChevron =
	(
		local th = amax #(10.0, amin #(chevAngle, 80.0))
		local cw = (amax #(sizeL, 0.1)) * (cos th), hh = (amax #(sizeW, 0.1)) / (cos th), sl = tan th
		local j0 = (floor (gbx0 / cw)) as integer - 1, j1 = (ceil (gbx1 / cw)) as integer + 1
		for j = j0 to j1 while not gOver do
		(
			local odd = (posMod j 2) == 1
			local sj = if odd then -sl else sl
			local yb = if odd then cw * sl else 0.0
			local xa = j * cw, xb = (j + 1) * cw
			local m0 = (floor ((gby0 - yb - cw * sl) / hh)) as integer - 1
			local m1 = (ceil ((gby1 - yb + cw * sl) / hh)) as integer + 1
			for m = m0 to m1 while not gOver do
				addTile #([xa, yb + m * hh], [xb, yb + m * hh + sj * cw], [xb, yb + (m + 1) * hh + sj * cw], [xa, yb + (m + 1) * hh]) (if odd then -th else th) 1
		)
	)
	fn genBasket =
	(
		local ws = amax #(sizeW, 0.1)
		local nn = amax #(2, (floor (sizeL / ws + 0.5)) as integer)
		local bs = nn * ws
		local i0 = (floor (gbx0 / bs)) as integer - 1, i1 = (ceil (gbx1 / bs)) as integer + 1
		local j0 = (floor (gby0 / bs)) as integer - 1, j1 = (ceil (gby1 / bs)) as integer + 1
		for i = i0 to i1 while not gOver do for j = j0 to j1 do
		(
			local x0 = i * bs, y0 = j * bs
			if (posMod (i + j) 2) == 0 then (for s = 0 to nn - 1 do addRect x0 (y0 + s * ws) (x0 + bs) (y0 + (s + 1) * ws) 0.0 1)
			else (for s = 0 to nn - 1 do addRect (x0 + s * ws) y0 (x0 + (s + 1) * ws) (y0 + bs) 90.0 1)
		)
	)
	fn genHex =
	(
		local sz = amax #(sizeL, 0.1)
		local hr = sz / (sqrt 3.0), dx = 1.5 * hr
		local i0 = (floor (gbx0 / dx)) as integer - 1, i1 = (ceil (gbx1 / dx)) as integer + 1
		local j0 = (floor (gby0 / sz)) as integer - 1, j1 = (ceil (gby1 / sz)) as integer + 1
		for i = i0 to i1 while not gOver do for j = j0 to j1 do
		(
			local cx = i * dx, cy = j * sz + (if (posMod i 2) == 1 then sz / 2.0 else 0.0)
			addTile (hexPoly cx cy hr) 0.0 1
		)
	)
	fn genOct =
	(
		local sz = amax #(sizeL, 0.1)
		local oc = sz / (2.0 + (sqrt 2.0)), hs = sz / 2.0
		local i0 = (floor (gbx0 / sz)) as integer - 1, i1 = (ceil (gbx1 / sz)) as integer + 1
		local j0 = (floor (gby0 / sz)) as integer - 1, j1 = (ceil (gby1 / sz)) as integer + 1
		for i = i0 to i1 while not gOver do for j = j0 to j1 do
		(
			local cx = (i + 0.5) * sz, cy = (j + 0.5) * sz
			addTile #([cx - hs + oc, cy - hs], [cx + hs - oc, cy - hs], [cx + hs, cy - hs + oc], [cx + hs, cy + hs - oc], [cx + hs - oc, cy + hs], [cx - hs + oc, cy + hs], [cx - hs, cy + hs - oc], [cx - hs, cy - hs + oc]) 0.0 1
			local px = i * sz, py = j * sz
			addTile #([px + oc, py], [px, py + oc], [px - oc, py], [px, py - oc]) 45.0 3
		)
	)
	fn genVersailles =
	(
		local u = (amax #(sizeW, 0.2)) / 2.0, md = 6.0 * u
		local j0 = (floor (gby0 / md)) as integer - 1, j1 = (ceil (gby1 / md)) as integer + 1
		for j = j0 to j1 while not gOver do
		(
			local sx = 3.0 * u * j
			local i0 = (floor ((gbx0 - sx) / md)) as integer - 1, i1 = (ceil ((gbx1 - sx) / md)) as integer + 1
			for i = i0 to i1 do
			(
				local ox = md * i + sx, oy = md * j
				for v in VERS do addRect (ox + v[1] * u) (oy + v[2] * u) (ox + v[3] * u) (oy + v[4] * u) 0.0 1
			)
		)
	)
	fn genPinwheel =
	(
		local a = amax #(sizeL, 0.1)
		local b = amin #(amax #(sizeW, 0.05), a * 0.95)
		local dd = a * a + b * b
		local imn = 1e30, imx = -1e30, jmn = 1e30, jmx = -1e30
		for c in #([gbx0, gby0], [gbx1, gby0], [gbx1, gby1], [gbx0, gby1]) do
		(
			local ii = (a * c.x + b * c.y) / dd, jj = (-b * c.x + a * c.y) / dd
			imn = amin #(imn, ii); imx = amax #(imx, ii); jmn = amin #(jmn, jj); jmx = amax #(jmx, jj)
		)
		for i = (floor imn) as integer - 2 to (ceil imx) as integer + 2 while not gOver do
			for j = (floor jmn) as integer - 2 to (ceil jmx) as integer + 2 do
			(
				local x = i * a - j * b, y = i * b + j * a
				addRect x y (x + a) (y + a) 0.0 1
				addRect (x + a) y (x + a + b) (y + b) 0.0 3
			)
	)
	fn genBase pid =
	(
		case pid of
		(
			6: genHerring 1
			7: genHerring 2
			8: genHerring 3
			9: genChevron()
			10: genBasket()
			12: genRows 5
			13: genHex()
			14: genOct()
			15: genVersailles()
			16: genPinwheel()
			default: genRows pid
		)
	)
	-- generate pattern pid covering a box of the pattern frame, in a sub-frame rotated by ang
	fn genRotated pid ang bx0 by0 bx1 by1 =
	(
		local cs = rotPoly #([bx0, by0], [bx1, by0], [bx1, by1], [bx0, by1]) (-ang)
		gbx0 = 1e30; gby0 = 1e30; gbx1 = -1e30; gby1 = -1e30
		for c in cs do (gbx0 = amin #(gbx0, c.x); gbx1 = amax #(gbx1, c.x); gby0 = amin #(gby0, c.y); gby1 = amax #(gby1, c.y))
		local st = gP.count + 1
		genBase pid
		if ang != 0 then for i = st to gP.count do (gP[i] = rotPoly gP[i] ang; gD[i] += ang)
	)

	------------------------------------------------------------ borders (object space)
	fn addFinal poly dirDeg kind =
	(
		if poly.count >= 3 and (abs (area2 poly)) > gTiny then
		(
			if (area2 poly) < 0 then poly = revPoly poly
			append fP poly; append fD dirDeg; append fK kind
		)
	)
	fn genBorders bx0 by0 bx1 by1 =
	(
		local bw = amax #(borderWidth, 0.1)
		for k = 1 to borderCount do
		(
			local ox0 = bx0 + (k - 1) * bw, oy0 = by0 + (k - 1) * bw, ox1 = bx1 - (k - 1) * bw, oy1 = by1 - (k - 1) * bw
			local ix0 = ox0 + bw, iy0 = oy0 + bw, ix1 = ox1 - bw, iy1 = oy1 - bw
			if ix1 - ix0 > gTol and iy1 - iy0 > gTol then
			(
				local sides
				if cornerStyle == 1 then
				(
					addFinal (rectP ox0 oy0 ix0 iy0) 0.0 2
					addFinal (rectP ix1 oy0 ox1 iy0) 0.0 2
					addFinal (rectP ix1 iy1 ox1 oy1) 0.0 2
					addFinal (rectP ox0 iy1 ix0 oy1) 0.0 2
					sides = #(#(rectP ix0 oy0 ix1 iy0, 0.0, true), #(rectP ix0 iy1 ix1 oy1, 0.0, true), #(rectP ox0 iy0 ix0 iy1, 90.0, false), #(rectP ix1 iy0 ox1 iy1, 90.0, false))
				)
				else
				(
					sides = #(#(#([ox0, oy0], [ox1, oy0], [ix1, iy0], [ix0, iy0]), 0.0, true), #(#([ix0, iy1], [ix1, iy1], [ox1, oy1], [ox0, oy1]), 0.0, true), #(#([ox0, oy0], [ix0, iy0], [ix0, iy1], [ox0, oy1]), 90.0, false), #(#([ix1, iy0], [ox1, oy0], [ox1, oy1], [ix1, iy1]), 90.0, false))
				)
				for sd in sides do
				(
					if borderPiece > gTol then
					(
						local s = if sd[3] then ox0 else oy0
						local e1 = if sd[3] then ox1 else oy1
						while s < e1 - gTol do
						(
							local win = if sd[3] then rectP s (by0 - 1.0) (s + borderPiece) (by1 + 1.0) else rectP (bx0 - 1.0) s (bx1 + 1.0) (s + borderPiece)
							addFinal (cleanPoly (clipPoly sd[1] win) gTol) sd[2] 2
							s += borderPiece
						)
					)
					else addFinal sd[1] sd[2] 2
				)
			)
		)
	)

	------------------------------------------------------------ edge profile
	-- points [inset fraction, height fraction] from the outer edge (0,0) to the flat top (1,1)
	fn profilePts =
	(
		local res = #(), n = amax #(edgeSegs, 1)
		case edgeProfile of
		(
			3: for i = 1 to n do (local a = 90.0 * i / n; append res [1.0 - (cos a), sin a])
			4: for i = 1 to n do (local a = 90.0 * i / n; append res [sin a, 1.0 - (cos a)])
			5: for i = 1 to n do (local t = (i as float) / n; append res [t, 0.5 - 0.5 * (cos (180.0 * t))])
			6: for i = 1 to n do
			(
				local eps = 0.08 / n
				append res [(i - 1.0) / n + eps, (i as float) / n]
				append res [(i as float) / n, (i as float) / n]
			)
			default: append res [1.0, 1.0]
		)
		res
	)

	------------------------------------------------------------ mesh output
	fn zAt p =
	(
		local z = cZ[1] * p.x + cZ[2] * p.y + cZ[3] + cTilt[1] * (p.x - cTilt[3]) + cTilt[2] * (p.y - cTilt[4])
		amax #(z, gZ0)
	)
	fn uvAt p =
	(
		local rx = p.x - cUVo[1], ry = p.y - cUVo[2]
		[(rx * cUVo[3] + ry * cUVo[4]) / texLength + cUVo[5], (-rx * cUVo[4] + ry * cUVo[3]) / texWidth + cUVo[6], 0]
	)
	fn planeOf p1 z1 p2 z2 p3 z3 =
	(
		-- z = a*x + b*y + c through three points
		local det = (p2.x - p1.x) * (p3.y - p1.y) - (p3.x - p1.x) * (p2.y - p1.y)
		if abs det < 1e-12 then #(0.0, 0.0, z1)
		else
		(
			local a = ((z2 - z1) * (p3.y - p1.y) - (z3 - z1) * (p2.y - p1.y)) / det
			local b = ((p2.x - p1.x) * (z3 - z1) - (p3.x - p1.x) * (z2 - z1)) / det
			#(a, b, z1 - a * p1.x - b * p1.y)
		)
	)
	-- is this point a real corner of the current tile? (vertical wall edges are drawn only there)
	fn isCorner pt =
	(
		local hit = false
		for c in cOuter while not hit do hit = (abs (c.x - pt.x)) < gTol and (abs (c.y - pt.y)) < gTol
		hit
	)
	fn addWall p q =
	(
		local zp = zAt p, zq = zAt q
		if (zp - gZ0) > gTiny or (zq - gZ0) > gTiny then
		(
			local s = oV.count
			append oV [p.x, p.y, zp]; append oV [p.x, p.y, gZ0]; append oV [q.x, q.y, gZ0]; append oV [q.x, q.y, zq]
			local d = q - p
			local dl = (sqrt (d.x * d.x + d.y * d.y)) / texLength
			append oUV [0, (zp - gZ0) / texWidth, 0]; append oUV [0, 0, 0]; append oUV [dl, 0, 0]; append oUV [dl, (zq - gZ0) / texWidth, 0]
			append oFaces [s + 1, s + 2, s + 3]; append oI cId; append oVis #(isCorner p, true, false)
			append oFaces [s + 1, s + 3, s + 4]; append oI cId; append oVis #(false, isCorner q, true)
		)
	)
	fn cellX x = amin #(amax #(((floor ((x - gFX0) / gCX)) as integer) + 1, 1), gNX)
	fn cellY y = amin #(amax #(((floor ((y - gFY0) / gCY)) as integer) + 1, 1), gNY)

	fn inTri pt t =
	(
		local d1 = (t[2].x - t[1].x) * (pt.y - t[1].y) - (t[2].y - t[1].y) * (pt.x - t[1].x)
		local d2 = (t[3].x - t[2].x) * (pt.y - t[2].y) - (t[3].y - t[2].y) * (pt.x - t[2].x)
		local d3 = (t[1].x - t[3].x) * (pt.y - t[3].y) - (t[1].y - t[3].y) * (pt.x - t[3].x)
		local eps = -gTiny * 10.0
		d1 >= eps and d2 >= eps and d3 >= eps
	)
	-- proper crossing of segments ab and cd (touching or collinear does not count)
	fn segCross a b c d =
	(
		local o1 = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
		local o2 = (b.x - a.x) * (d.y - a.y) - (b.y - a.y) * (d.x - a.x)
		local o3 = (d.x - c.x) * (a.y - c.y) - (d.y - c.y) * (a.x - c.x)
		local o4 = (d.x - c.x) * (b.y - c.y) - (d.y - c.y) * (b.x - c.x)
		local t = gTiny * 10.0
		((o1 > t and o2 < -t) or (o1 < -t and o2 > t)) and ((o3 > t and o4 < -t) or (o3 < -t and o4 > t))
	)
	-- strictly inside a convex CCW polygon
	fn inConvex pt poly =
	(
		local ok3 = true, n = poly.count
		for i = 1 to n while ok3 do
		(
			local a = poly[i], b = poly[if i == n then 1 else i + 1]
			ok3 = ((b.x - a.x) * (pt.y - a.y) - (b.y - a.y) * (pt.x - a.x)) > gTol * 0.1
		)
		ok3
	)

	-- writes one clipped polygon (fan faces, visible outline, walls). ti = source triangle (0 = the tile is fully inside the floor)
	fn emitPoly r ti win isOuter =
	(
		local n = r.count, base = oV.count, ev = #(), pa, pb
		for i = 1 to n do (pa = r[i]; append oV [pa.x, pa.y, zAt pa]; append oUV (uvAt pa))
		for i = 1 to n do
		(
			pa = r[i]; pb = r[if i == n then 1 else i + 1]
			append ev (gPrev or (onPolyEdge pa pb win gTol) or (ti > 0 and (onOpenTri pa pb ti gTol)))
		)
		for k = 2 to n - 1 do
		(
			if gCap then
			(
				append oFaces [base + 1, base + k + 1, base + k]
				append oVis #((k + 1 == n) and ev[n], ev[k], k == 2 and ev[1])
			)
			else
			(
				append oFaces [base + 1, base + k, base + k + 1]
				append oVis #(k == 2 and ev[1], ev[k], (k + 1 == n) and ev[n])
			)
			append oI cId
		)
		if not gPrev and not gCap then for i = 1 to n do
		(
			pa = r[i]; pb = r[if i == n then 1 else i + 1]
			if (isOuter and (onPolyEdge pa pb cOuter gTol)) or (ti > 0 and closeEdges and (onOpenTri pa pb ti gTol)) then addWall pa pb
		)
	)

	-- floor triangles whose box touches the polygon's box
	fn findCands win =
	(
		local mnx = 1e30, mny = 1e30, mxx = -1e30, mxy = -1e30
		local cands = #(), bb
		for p in win do (if p.x < mnx then mnx = p.x; if p.x > mxx then mxx = p.x; if p.y < mny then mny = p.y; if p.y > mxy then mxy = p.y)
		gQ += 1
		for cx = (cellX mnx) to (cellX mxx) do for cy = (cellY mny) to (cellY mxy) do
			for ti in gBuckets[(cy - 1) * gNX + cx] where gStamp[ti] != gQ do
			(
				gStamp[ti] = gQ
				bb = gTbb[ti]
				if not (bb[3] < mnx or bb[1] > mxx or bb[4] < mny or bb[2] > mxy) then append cands ti
			)
		cands
	)
	-- does the polygon lie fully inside the floor (no outline edge crossing it)?
	fn isInside win cands =
	(
		local inside = true, hit, t, o, a, b
		for p in win while inside do
		(
			hit = false
			for ti in cands while not hit do hit = inTri p gTris[ti]
			inside = hit
		)
		if inside then for ti in cands while inside do
		(
			t = gTris[ti]; o = gOpen[ti]
			for i = 1 to 3 while inside do if o[i] then
			(
				a = t[i]; b = t[if i == 3 then 1 else i + 1]
				if (inConvex a win) or (inConvex b win) then inside = false
				else for k = 1 to win.count while inside do if segCross a b win[k] win[if k == win.count then 1 else k + 1] then inside = false
			)
		)
		inside
	)
	fn emitPiece win isOuter =
	(
		-- the whole tile was already found inside the floor: every piece of it is inside too
		if gInside then (emitPoly win 0 win isOuter; return OK)
		local cands = findCands win
		if cands.count == 0 then return OK
		if isInside win cands then (emitPoly win 0 win isOuter; return OK)
		-- edge tiles: clip by each floor triangle
		for ti in cands do
		(
			local r = cleanPoly (clipPoly gTris[ti] win) gTol
			if r.count >= 3 and (area2 r) > gTiny then emitPoly r ti win isOuter
		)
	)

	------------------------------------------------------------ material ID distribution
	-- weight of one ID (from the "Weights %" field; an ID without a weight is not used)
	fn idW k =
	(
		local w = 1.0
		if gIdW != undefined then w = (if k <= gIdW.count then gIdW[k] else 0.0)
		w
	)
	-- weighted random ID, skipping the IDs in excl (uses all IDs again when nothing is left)
	fn wPick excl =
	(
		local tot, k, w, r, acc, res
		tot = 0.0; res = 0
		for k = 1 to gNIDs do (w = idW k; if (findItem excl k) == 0 then tot += w)
		if tot <= 0.0 and excl.count > 0 then
		(
			excl = #()
			for k = 1 to gNIDs do tot += idW k
		)
		if tot <= 0.0 then return (random 1 gNIDs)
		r = random 0.0 tot
		acc = 0.0
		for k = 1 to gNIDs while res == 0 do
		(
			w = idW k
			if (findItem excl k) == 0 and w > 0.0 then (acc += w; if r <= acc then res = k)
		)
		if res == 0 then for k = gNIDs to 1 by -1 while res == 0 do (if (findItem excl k) == 0 and (idW k) > 0.0 then res = k)
		if res == 0 then res = 1
		res
	)
	-- do two tile outlines share a piece of an edge? (corner contacts do not count)
	fn edgeShare pa pb tol =
	(
		local hit, i, k, a, b, c, d, dx, dy, ln, t1, t2, na, nb
		hit = false
		na = pa.count; nb = pb.count
		for i = 1 to na while not hit do
		(
			a = pa[i]; b = pa[if i == na then 1 else i + 1]
			dx = b.x - a.x; dy = b.y - a.y
			ln = sqrt (dx * dx + dy * dy)
			if ln > 1e-9 then for k = 1 to nb while not hit do
			(
				c = pb[k]; d = pb[if k == nb then 1 else k + 1]
				if (abs (dx * (c.y - a.y) - dy * (c.x - a.x))) / ln <= tol and (abs (dx * (d.y - a.y) - dy * (d.x - a.x))) / ln <= tol then
				(
					t1 = ((c.x - a.x) * dx + (c.y - a.y) * dy) / ln
					t2 = ((d.x - a.x) * dx + (d.y - a.y) * dy) / ln
					hit = ((amin #(ln, amax #(t1, t2))) - (amax #(0.0, amin #(t1, t2)))) > tol * 4.0
				)
			)
		)
		hit
	)
	fn polyBox poly =
	(
		local mnx, mny, mxx, mxy, p
		mnx = 1e30; mny = 1e30; mxx = -1e30; mxy = -1e30
		for p in poly do (if p.x < mnx then mnx = p.x; if p.x > mxx then mxx = p.x; if p.y < mny then mny = p.y; if p.y > mxy then mxy = p.y)
		#(mnx, mny, mxx, mxy)
	)
	fn idCellX x = amin #(amax #(((floor ((x - gIdX0) / gIdCell)) as integer) + 1, 1), gIdNX)
	fn idCellY y = amin #(amax #(((floor ((y - gIdY0) / gIdCell)) as integer) + 1, 1), gIdNY)
	-- "no same neighbours": every tile gets an ID that differs from all tiles it shares an edge with
	-- (greedy pass, then repair passes; with 4 or more IDs nearly every pattern comes out clean)
	fn assignNoNeighbour =
	(
		local n, boxes, nbs, i, j, k, bb, b2, cx, cy, tol, cell, lst, used, free, w, it, best, cnt
		n = fP.count
		tol = gTol * 4.0
		boxes = #(); nbs = #(); gIdPre = #()
		for i = 1 to n do (append boxes (polyBox fP[i]); append nbs #(); append gIdPre 1)
		-- neighbours through a grid of tile boxes
		for i = 1 to gIdGrid.count do gIdGrid[i] = #()
		for i = 1 to n do
		(
			bb = boxes[i]
			for cx = (idCellX bb[1]) to (idCellX bb[3]) do for cy = (idCellY bb[2]) to (idCellY bb[4]) do append gIdGrid[(cy - 1) * gIdNX + cx] i
		)
		for i = 1 to n do
		(
			bb = boxes[i]
			for cx = (idCellX (bb[1] - tol)) to (idCellX (bb[3] + tol)) do for cy = (idCellY (bb[2] - tol)) to (idCellY (bb[4] + tol)) do
				for j in gIdGrid[(cy - 1) * gIdNX + cx] where j > i and (findItem nbs[i] j) == 0 do
				(
					b2 = boxes[j]
					if not (b2[3] < bb[1] - tol or b2[1] > bb[3] + tol or b2[4] < bb[2] - tol or b2[2] > bb[4] + tol) then
						if edgeShare fP[i] fP[j] tol then (append nbs[i] j; append nbs[j] i)
				)
		)
		-- greedy
		for i = 1 to n do
		(
			used = #()
			for j in nbs[i] where j < i do append used gIdPre[j]
			gIdPre[i] = wPick used
		)
		-- repair
		for it = 1 to 4 do for i = 1 to n do
		(
			used = #()
			for j in nbs[i] do append used gIdPre[j]
			if (findItem used gIdPre[i]) > 0 then
			(
				free = #()
				for k = 1 to gNIDs do if (findItem used k) == 0 and (idW k) > 0.0 then append free k
				if free.count > 0 then
				(
					lst = #()
					for k = 1 to gNIDs do if (findItem free k) == 0 then append lst k
					gIdPre[i] = wPick lst
				)
				else
				(
					-- no free ID: take the one used least around this tile
					best = gIdPre[i]; cnt = 1e9
					for k = 1 to gNIDs where (idW k) > 0.0 do
					(
						w = 0
						for j in used do if j == k then w += 1
						if w < cnt or (w == cnt and (random 0 1) == 1) then (cnt = w; best = k)
					)
					gIdPre[i] = best
				)
			)
		)
		gIdGrid = undefined
		OK
	)
	-- the material ID of one tile (src = its outline before the gap, cx / cy = its centre)
	fn pickId ti cx cy =
	(
		local tid, dx, dy, pr, t, bw, band, u, v, ci, cj
		tid = 1
		case idMode of
		(
			2: tid = gIdPre[ti]
			3: (tid = (mod gSeq gNIDs) as integer + 1; gSeq += 1)
			4:
			(
				dx = cos idAngle; dy = sin idAngle
				pr = cx * dx + cy * dy - gPmin
				bw = if bandWidth > 0 then bandWidth else (if floorType == 1 then (amax #(sizeW, 0.1)) else (amax #(sizeL, 0.1)))
				band = (floor (pr / bw)) as integer
				tid = (posMod band gNIDs) as integer + 1
			)
			5:
			(
				dx = cos idAngle; dy = sin idAngle
				t = (cx * dx + cy * dy - gPmin) / (amax #(gPmax - gPmin, 1e-6))
				tid = amin #(amax #(((floor (t * gNIDs)) as integer) + 1, 1), gNIDs)
			)
			6:
			(
				u = cx * (cos patAngle) + cy * (sin patAngle)
				v = -cx * (sin patAngle) + cy * (cos patAngle)
				ci = (floor (u / (amax #(sizeL, 0.1)))) as integer
				cj = (floor (v / (amax #((if floorType == 1 then sizeW else sizeL), 0.1)))) as integer
				tid = (posMod (ci + cj) gNIDs) as integer + 1
			)
			default: tid = (if gIdW == undefined then random 1 gNIDs else wPick #())
		)
		-- mix: a share of the tiles take a (weighted) random ID instead
		if idMode >= 3 and idNoise > 0 then
			if (random 0.0 100.0) < idNoise then tid = wPick #()
		tid
	)

	-- writes the output arrays into the modifier mesh (also used to reapply the cached result)
	-- weld, edge visibility and smoothing run as native 3ds Max operations (fast), not per-face script loops
	fn applyOut msh doFull =
	(
		setMesh msh vertices:oV faces:oFaces materialIDs:oI
		meshop.setMapSupport msh 1 true
		meshop.setNumMapVerts msh 1 oUV.count
		for i = 1 to oUV.count do meshop.setMapVert msh 1 i oUV[i]
		meshop.setNumMapFaces msh 1 oFaces.count
		for i = 1 to oFaces.count do meshop.setMapFace msh 1 i oFaces[i]
		if doFull and weldVerts and msh.numverts > 0 then
		(
			local th = amax #(weldThresh, 1e-6)
			if (amax #(gapWidth, 0.0)) / 2.0 > th * 2.0 then
				meshop.weldVertsByThreshold msh #{1..msh.numverts} th
			else
				-- tiles touch each other: weld each tile on its own (last first, so earlier indices stay valid)
				for k = gRanges.count to 1 by -1 do (local r = gRanges[k]; meshop.weldVertsByThreshold msh #{r[1]..r[2]} th)
		)
		local nf = msh.numfaces
		if nf > 0 then
		(
			-- hide the edges between coplanar faces: only the real outline of each piece shows
			try (meshop.autoEdge msh #{1..(nf * 3)} 1.0 type:#SetClear) catch ()
			try (meshop.autoSmooth msh #{1..nf} (if doFull and doSmooth then smoothAng else 0.0)) catch ()
		)
	)

	on modifyMesh do
	(
		-- manual mode: reuse the last full result until "Update now"
		if not autoUpdate and not gForce and gCache != undefined then
		(
			oV = gCache[1]; oFaces = gCache[2]; oI = gCache[3]; oVis = gCache[4]; oUV = gCache[5]; gRanges = gCache[6]
			applyOut mesh true
			return OK
		)
		gPrev = gDrag
		local src = copy mesh
		local nf = src.numfaces
		if nf == 0 then return OK
		seed seedVal
		local szMin = amax #(amin #(sizeL, sizeW), 0.01)
		gTol = amax #(1e-5, szMin * 0.0005)
		gTiny = gTol * gTol
		-- source triangles (any outline, holes allowed); open edges = the floor outline
		local openE = meshop.getOpenEdges src
		gTris = #(); gOpen = #(); gTbb = #()
		local zSum = 0.0
		local fx0 = 1e30, fy0 = 1e30, fx1 = -1e30, fy1 = -1e30
		for f = 1 to nf do
		(
			local fc = getFace src f
			local va = getVert src fc.x, vb = getVert src fc.y, vc = getVert src fc.z
			zSum += va.z + vb.z + vc.z
			local t = #([va.x, va.y], [vb.x, vb.y], [vc.x, vc.y])
			local o = #(openE[(f - 1) * 3 + 1], openE[(f - 1) * 3 + 2], openE[(f - 1) * 3 + 3])
			local ar = area2 t
			if abs ar > gTiny then
			(
				if ar < 0 then (t = #(t[1], t[3], t[2]); o = #(o[3], o[2], o[1]))
				local bb = #(amin #(t[1].x, t[2].x, t[3].x), amin #(t[1].y, t[2].y, t[3].y), amax #(t[1].x, t[2].x, t[3].x), amax #(t[1].y, t[2].y, t[3].y))
				append gTris t; append gOpen o; append gTbb bb
				fx0 = amin #(fx0, bb[1]); fy0 = amin #(fy0, bb[2]); fx1 = amax #(fx1, bb[3]); fy1 = amax #(fy1, bb[4])
			)
		)
		if gTris.count == 0 then return OK
		gZ0 = zSum / (nf * 3.0)
		-- spatial buckets for the triangles
		local cell = amax #(sizeL, sizeW, 0.1) * 2.0
		gNX = amin #(amax #((ceil ((fx1 - fx0) / cell)) as integer, 1), 150)
		gNY = amin #(amax #((ceil ((fy1 - fy0) / cell)) as integer, 1), 150)
		gFX0 = fx0; gFY0 = fy0
		gCX = amax #((fx1 - fx0) / gNX, 1e-6); gCY = amax #((fy1 - fy0) / gNY, 1e-6)
		gBuckets = for i = 1 to gNX * gNY collect #()
		for ti = 1 to gTris.count do
		(
			local bb = gTbb[ti]
			for cx = (cellX bb[1]) to (cellX bb[3]) do for cy = (cellY bb[2]) to (cellY bb[4]) do append gBuckets[(cy - 1) * gNX + cx] ti
		)
		gStamp = for i = 1 to gTris.count collect 0
		gQ = 0

		-- 1) tiles
		gP = #(); gD = #(); gK = #(); fP = #(); fD = #(); fK = #(); gOver = false
		local bw = amax #(borderWidth, 0.1)
		local nb = amax #(borderCount, 0)
		local rx0 = fx0 + nb * bw, ry0 = fy0 + nb * bw, rx1 = fx1 - nb * bw, ry1 = fy1 - nb * bw
		if rx1 - rx0 > gTol and ry1 - ry0 > gTol then
		(
			local org = [rx0 + offsetX, ry0 + offsetY]
			local cs = rotPoly #([rx0, ry0] - org, [rx1, ry0] - org, [rx1, ry1] - org, [rx0, ry1] - org) (-patAngle)
			local qx0 = amin #(cs[1].x, cs[2].x, cs[3].x, cs[4].x), qx1 = amax #(cs[1].x, cs[2].x, cs[3].x, cs[4].x)
			local qy0 = amin #(cs[1].y, cs[2].y, cs[3].y, cs[4].y), qy1 = amax #(cs[1].y, cs[2].y, cs[3].y, cs[4].y)
			local pid = patId()
			local inner = if (pid >= 6 and pid <= 8) then -45.0 else if pid == 12 then 45.0 else 0.0
			genRotated pid inner qx0 qy0 qx1 qy1
			local rwin = rectP rx0 ry0 rx1 ry1
			for i = 1 to gP.count do
			(
				local poly = rotPoly gP[i] patAngle
				for k = 1 to poly.count do poly[k] = poly[k] + org
				if nb > 0 then poly = cleanPoly (clipPoly poly rwin) gTol
				addFinal poly (gD[i] + patAngle) gK[i]
			)
		)
		if nb > 0 then genBorders fx0 fy0 fx1 fy1

		-- 2) geometry
		oV = #(); oFaces = #(); oI = #(); oVis = #(); oUV = #(); gRanges = #(); gCap = false
		local nIDs = amax #(numIDs, 1)
		local gapID = nIDs + 2, accID = nIDs + 1
		-- material ID distribution setup
		gNIDs = nIDs; gSeq = 0; gIdW = undefined
		if idWeights != undefined and idWeights != "" then
		(
			local wl = #(), wsum = 0.0
			for tk in (filterString idWeights ",;% \t") do
			(
				local wv = try (tk as float) catch undefined
				if wv == undefined then wv = 0.0
				append wl (amax #(wv, 0.0)); wsum += amax #(wv, 0.0)
			)
			if wsum > 0 then gIdW = wl
		)
		local gdx = cos idAngle, gdy = sin idAngle
		gPmin = 1e30; gPmax = -1e30
		for c in #([fx0, fy0], [fx1, fy0], [fx1, fy1], [fx0, fy1]) do (local pr = c.x * gdx + c.y * gdy; gPmin = amin #(gPmin, pr); gPmax = amax #(gPmax, pr))
		if idMode == 2 then
		(
			gIdCell = amax #(sizeL, sizeW, 0.1)
			gIdCell = amax #(gIdCell, (amax #(fx1 - fx0, fy1 - fy0)) / 400.0)
			gIdX0 = fx0; gIdY0 = fy0
			gIdNX = amin #(amax #((ceil ((fx1 - fx0) / gIdCell)) as integer, 1), 400)
			gIdNY = amin #(amax #((ceil ((fy1 - fy0) / gIdCell)) as integer, 1), 400)
			gIdGrid = for i = 1 to gIdNX * gIdNY collect #()
			assignNoNeighbour()
		)
		local topBase = gZ0 + gapDepth
		local halfGap = (amax #(gapWidth, 0.0)) / 2.0
		local nT = 0
		for i = 1 to fP.count do
		(
			local hg = halfGap
			if gapVar > 0 then hg = amax #(0.0, halfGap * (1.0 + (random (-gapVar) gapVar) / 100.0))
			local poly = insetPoly fP[i] hg
			if poly.count >= 3 then
			(
				nT += 1
				local kind = fK[i]
				local hgt = topBase + (if heightVar > 0 then random 0.0 heightVar else 0.0)
				local cxm = 0.0, cym = 0.0
				for p in poly do (cxm += p.x; cym += p.y)
				cxm /= poly.count; cym /= poly.count
				local tx = if tiltVar > 0 then tan (random (-tiltVar) tiltVar) else 0.0
				local ty = if tiltVar > 0 then tan (random (-tiltVar) tiltVar) else 0.0
				cTilt = #(tx, ty, cxm, cym)
				cId = case kind of
				(
					2: (if borderOwnID then accID else pickId i cxm cym)
					3: accID
					default: pickId i cxm cym
				)
				local dg = fD[i]
				if uvRot90 then dg += 90.0 * (random 0 3)
				local uo = random 0.0 1.0, vo = random 0.0 1.0
				if uvMode == 2 then cUVo = #(0.0, 0.0, cos dg, sin dg, 0.0, 0.0)
				else cUVo = #(cxm, cym, cos dg, sin dg, uo, vo)
				cOuter = poly
				local vStart = oV.count + 1
				gInside = false
				local tc = findCands poly
				if tc.count > 0 then gInside = isInside poly tc
				-- edge profile: a stack of inset rings from the outer edge (zo) up to the flat top (hgt)
				local pf = if profVar > 0 then amax #(0.0, 1.0 + (random (-profVar) profVar) / 100.0) else 1.0
				local bS = bevelSize * pf, bH = bevelHeight * pf
				local useProf = not gPrev and edgeProfile > 1 and bS > 0 and bH > 0 and (profileOn == 1 or (profileOn == 2 and kind != 2) or (profileOn == 3 and kind == 2))
				local rings = #(), okP = false
				if useProf then
				(
					local zo = amax #(hgt - bH, gZ0)
					okP = true
					append rings #(poly, zo)
					for pt in profilePts() while okP do
					(
						local ip = insetPoly poly (pt.x * bS)
						if ip.count != poly.count then okP = false
						else append rings #(ip, zo + (hgt - zo) * pt.y)
					)
				)
				if okP then
				(
					local top = rings[rings.count]
					cZ = #(0.0, 0.0, top[2])
					emitPiece top[1] false
					local n = poly.count
					for j = 2 to rings.count do
					(
						local ra = rings[j - 1][1], za = rings[j - 1][2], rb = rings[j][1], zb = rings[j][2]
						for k = 1 to n do
						(
							local k2 = if k == n then 1 else k + 1
							cZ = planeOf ra[k] za ra[k2] za rb[k] zb
							emitPiece #(ra[k], ra[k2], rb[k2], rb[k]) (j == 2)
						)
					)
				)
				else
				(
					cZ = #(0.0, 0.0, hgt)
					emitPiece poly true
				)
				-- cap: close the tile from below
				if capBottom and not gPrev then
				(
					cTilt = #(0.0, 0.0, 0.0, 0.0)
					cZ = #(0.0, 0.0, gZ0)
					gCap = true
					emitPiece poly false
					gCap = false
				)
				gInside = false
				if oV.count >= vStart then append gRanges #(vStart, oV.count)
			)
		)
		-- 3) grout: the original floor at its own height
		if fillGrout and not gPrev then
		(
			cId = gapID
			local gs = oV.count + 1
			for ti = 1 to gTris.count do
			(
				local t = gTris[ti], o = gOpen[ti], s = oV.count
				for p in t do (append oV [p.x, p.y, gZ0]; append oUV [p.x / texLength, p.y / texWidth, 0])
				append oFaces [s + 1, s + 2, s + 3]; append oI gapID; append oVis #(o[1], o[2], o[3])
			)
			-- grout base slab: bottom + outline walls, so the whole floor is closed from below
			if slabThick > 0 then
			(
				local zb = gZ0 - slabThick
				for ti = 1 to gTris.count do
				(
					local t = gTris[ti], o = gOpen[ti], s = oV.count
					for p in t do (append oV [p.x, p.y, zb]; append oUV [p.x / texLength, p.y / texWidth, 0])
					append oFaces [s + 1, s + 3, s + 2]; append oI gapID; append oVis #(o[3], o[2], o[1])
					for i = 1 to 3 do if o[i] then
					(
						local pa = t[i], pb = t[if i == 3 then 1 else i + 1], w = oV.count
						append oV [pa.x, pa.y, gZ0]; append oV [pa.x, pa.y, zb]; append oV [pb.x, pb.y, zb]; append oV [pb.x, pb.y, gZ0]
						local d = pb - pa
						local dl = (sqrt (d.x * d.x + d.y * d.y)) / texLength
						append oUV [0, slabThick / texWidth, 0]; append oUV [0, 0, 0]; append oUV [dl, 0, 0]; append oUV [dl, slabThick / texWidth, 0]
						append oFaces [w + 1, w + 2, w + 3]; append oI gapID; append oVis #(true, true, false)
						append oFaces [w + 1, w + 3, w + 4]; append oI gapID; append oVis #(false, true, true)
					)
				)
			)
			if oV.count >= gs then append gRanges #(gs, oV.count)
		)
		if oFaces.count == 0 then return OK
		applyOut mesh (not gPrev)
		if not gPrev then (gCache = #(oV, oFaces, oI, oVis, oUV, gRanges); gForce = false)
		try
		(
			rPat.lblInfo.text = (if gPrev then "Preview: " else "") + (nT as string) + " tiles, " + (oFaces.count as string) + " faces" + (if gOver then " (limit reached)" else "")
			rPat.lblInfo2.text = "IDs: tiles 1-" + (nIDs as string) + ", frame/dot " + (accID as string) + ", grout " + (gapID as string)
		)
		catch ()
		-- free memory
		gP = undefined; gD = undefined; gK = undefined; fP = undefined; gBuckets = undefined; gStamp = undefined; gIdGrid = undefined; gIdPre = undefined
		OK
	)
)
