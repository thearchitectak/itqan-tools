-- ITQAN Tools | ITQ Floor Generator (scripted modifier for 3ds Max 2016+)
-- Apply to a flat floor object (Plane, Editable Poly/Mesh lying in its local XY plane).
-- The floor outline is kept exactly (boards are clipped to it). Boards get random IDs, heights and UVs.
-- Tip: use a Plane with 1x1 segments, or a flat poly with few faces, for the fastest result.

plugin simpleMeshMod ITQ_FloorGenerator
	name:"ITQ Floor Generator"
	classID:#(0x5a1d2e31, 0x7c4b9f02)
	category:"ITQAN Tools"
	version:1
(
	parameters main rollout:params
	(
		boardLength type:#worldUnits ui:spLen default:120.0
		boardWidth type:#worldUnits ui:spWid default:20.0
		lengthVar type:#float ui:spLenVar default:40.0
		layoutType type:#integer ui:ddLayout default:1
		gapWidth type:#worldUnits ui:spGap default:0.3
		gapDepth type:#worldUnits ui:spGapD default:0.3
		boardAngle type:#float ui:spAng default:0.0
		offsetX type:#worldUnits ui:spOffX default:0.0
		offsetY type:#worldUnits ui:spOffY default:0.0
		heightVar type:#worldUnits ui:spHVar default:0.0
		numIDs type:#integer ui:spIDs default:1
		gapID type:#boolean ui:chkGapID default:true
		uvRandom type:#boolean ui:chkUV default:true
		texLength type:#worldUnits ui:spTexL default:200.0
		texWidth type:#worldUnits ui:spTexW default:20.0
		seedVal type:#integer ui:spSeed default:12345
	)
	rollout params "ITQ Floor Generator"
	(
		group "Boards"
		(
			spinner spLen "Length:" type:#worldunits range:[0.1,100000,120] fieldwidth:56
			spinner spWid "Width:" type:#worldunits range:[0.1,100000,20] fieldwidth:56
			spinner spLenVar "Length random %:" type:#float range:[0,100,40] fieldwidth:56
			dropdownlist ddLayout "Layout:" items:#("Random stagger", "1/2 offset (brick)", "1/3 offset", "1/4 offset", "Grid (no offset)")
		)
		group "Gaps"
		(
			spinner spGap "Gap width:" type:#worldunits range:[0,1000,0.3] fieldwidth:56
			spinner spGapD "Gap depth:" type:#worldunits range:[0,1000,0.3] fieldwidth:56
			checkbox chkGapID "Gap gets its own Material ID" checked:true
		)
		group "Placement"
		(
			spinner spAng "Rotation (deg):" type:#float range:[-360,360,0] fieldwidth:56
			spinner spOffX "Offset along:" type:#worldunits range:[-100000,100000,0] fieldwidth:56
			spinner spOffY "Offset across:" type:#worldunits range:[-100000,100000,0] fieldwidth:56
		)
		group "Variation"
		(
			spinner spHVar "Height random:" type:#worldunits range:[0,1000,0] fieldwidth:56
			spinner spIDs "Material IDs:" type:#integer range:[1,100,1] fieldwidth:56
			spinner spSeed "Seed:" type:#integer range:[0,999999,12345] fieldwidth:56
			button btnSeed "New random seed" width:140
		)
		group "Mapping"
		(
			checkbox chkUV "Random UV offset per board" checked:true
			spinner spTexL "Texture length:" type:#worldunits range:[0.1,100000,200] fieldwidth:56
			spinner spTexW "Texture width:" type:#worldunits range:[0.1,100000,20] fieldwidth:56
		)
		label lblInfo "" align:#left
		on btnSeed pressed do seedVal = random 1 999999
	)

	-- clip polygon (array of Point2) against an axis-aligned half-plane
	fn clipAxis poly axis val keepGreater =
	(
		local out = #()
		local n = poly.count
		if n == 0 then return out
		for i = 1 to n do
		(
			local a = poly[i]
			local b = poly[if i == n then 1 else i + 1]
			local av = if axis == 1 then a.x else a.y
			local bv = if axis == 1 then b.x else b.y
			local aIn = if keepGreater then av >= val else av <= val
			local bIn = if keepGreater then bv >= val else bv <= val
			if aIn then append out a
			if aIn != bIn then
			(
				local t = (val - av) / (bv - av)
				append out (a + (b - a) * t)
			)
		)
		out
	)
	fn clipRect poly x0 y0 x1 y1 =
	(
		local p = clipAxis poly 1 x0 true
		p = clipAxis p 1 x1 false
		p = clipAxis p 2 y0 true
		p = clipAxis p 2 y1 false
		p
	)
	fn signedArea poly =
	(
		local s = 0.0
		for i = 1 to poly.count do (local a = poly[i]; local b = poly[if i == poly.count then 1 else i + 1]; s += a.x * b.y - b.x * a.y)
		s * 0.5
	)
	fn rot2 p ca sa = [p.x * ca - p.y * sa, p.x * sa + p.y * ca]

	on modifyMesh do
	(
		local src = copy mesh
		local nf = src.numfaces
		if nf == 0 then return OK
		seed seedVal
		local ang = boardAngle
		local ca = cos (-ang), sa = sin (-ang)    -- into board space
		local cb = cos ang, sb = sin ang          -- back to object space
		-- source triangles in board space, and the floor height
		local tris = #()
		local zSum = 0.0
		local bx0 = 1e30, by0 = 1e30, bx1 = -1e30, by1 = -1e30
		for f = 1 to nf do
		(
			local fc = getFace src f
			local tri = #()
			for k = 1 to 3 do
			(
				local v = getVert src fc[k]
				zSum += v.z
				local p = rot2 [v.x, v.y] ca sa
				append tri p
				if p.x < bx0 then bx0 = p.x
				if p.y < by0 then by0 = p.y
				if p.x > bx1 then bx1 = p.x
				if p.y > by1 then by1 = p.y
			)
			if (signedArea tri) < 0 then tri = #(tri[1], tri[3], tri[2])
			if abs (signedArea tri) > 1e-6 then append tris tri
		)
		local z0 = zSum / (nf * 3.0)
		local L = amax #(boardLength, 0.1), W = amax #(boardWidth, 0.1), G = amax #(gapWidth, 0.0)
		local verts = #(), faces = #(), ids = #(), uvs = #()
		local topZ = z0 + gapDepth
		local maxID = amax #(numIDs, 1)
		local nBoards = 0
		local rowStart = by0 - (mod (by0 - offsetY) W) - W
		local row = 0
		local y = rowStart
		while y < by1 do
		(
			row += 1
			local stag = case layoutType of
			(
				1: random 0.0 L
				2: (mod row 2) * L / 2.0
				3: (mod row 3) * L / 3.0
				4: (mod row 4) * L / 4.0
				default: 0.0
			)
			local x = bx0 - (mod (bx0 - offsetX - stag) L) - L
			while x < bx1 do
			(
				local len = L
				if layoutType == 1 and lengthVar > 0 then len = L * (1.0 + (random (-lengthVar) lengthVar) / 100.0)
				len = amax #(len, L * 0.1)
				local rx0 = x, ry0 = y, rx1 = x + len - G, ry1 = y + W - G
				local h = topZ + (if heightVar > 0 then random 0.0 heightVar else 0.0)
				local id = if maxID > 1 then random 1 maxID else 1
				local uo = if uvRandom then random 0.0 texLength else 0.0
				local vo = if uvRandom then random 0.0 texWidth else 0.0
				local used = false
				for tri in tris do
				(
					local poly = clipRect tri rx0 ry0 rx1 ry1
					if poly.count >= 3 and (signedArea poly) > 1e-6 then
					(
						used = true
						-- top face (fan)
						local base = verts.count
						for p in poly do
						(
							local q = rot2 p cb sb
							append verts [q.x, q.y, h]
							append uvs [(p.x - rx0 + uo) / texLength, (p.y - ry0 + vo) / texWidth, 0]
						)
						for k = 2 to poly.count - 1 do (append faces [base + 1, base + k, base + k + 1]; append ids id)
						-- side walls only on board edges (the gaps)
						local eps = 0.001
						for k = 1 to poly.count do
						(
							local a = poly[k]
							local b = poly[if k == poly.count then 1 else k + 1]
							local onEdge = ((abs (a.x - rx0) < eps and abs (b.x - rx0) < eps) or (abs (a.x - rx1) < eps and abs (b.x - rx1) < eps) or (abs (a.y - ry0) < eps and abs (b.y - ry0) < eps) or (abs (a.y - ry1) < eps and abs (b.y - ry1) < eps))
							if onEdge and h > z0 then
							(
								local qa = rot2 a cb sb, qb = rot2 b cb sb
								local s = verts.count
								append verts [qa.x, qa.y, h]; append verts [qa.x, qa.y, z0]; append verts [qb.x, qb.y, z0]; append verts [qb.x, qb.y, h]
								local d = length (b - a)
								append uvs [0, 0, 0]; append uvs [0, (h - z0) / texWidth, 0]; append uvs [d / texLength, (h - z0) / texWidth, 0]; append uvs [d / texLength, 0, 0]
								append faces [s + 1, s + 2, s + 3]; append ids id
								append faces [s + 1, s + 3, s + 4]; append ids id
							)
						)
					)
				)
				if used then nBoards += 1
				x += len
			)
			y += W
		)
		-- the gap bottom: the original floor at its own height
		if G > 0 or gapDepth > 0 then
		(
			local gid = if gapID then maxID + 1 else 1
			for tri in tris do
			(
				local s = verts.count
				for p in tri do (local q = rot2 p cb sb; append verts [q.x, q.y, z0]; append uvs [p.x / texLength, p.y / texWidth, 0])
				append faces [s + 1, s + 2, s + 3]; append ids gid
			)
		)
		if faces.count == 0 then return OK
		setMesh mesh vertices:verts faces:faces materialIDs:ids
		meshop.setMapSupport mesh 1 true
		meshop.setNumMapVerts mesh 1 uvs.count
		for i = 1 to uvs.count do meshop.setMapVert mesh 1 i uvs[i]
		meshop.setNumMapFaces mesh 1 faces.count
		for i = 1 to faces.count do meshop.setMapFace mesh 1 i faces[i]
		for i = 1 to faces.count do setFaceSmoothGroup mesh i 0
		try (params.lblInfo.text = (nBoards as string) + " boards, " + (faces.count as string) + " faces") catch ()
		OK
	)
)
