-- ITQAN Tools | ITQ Building v1 (scripted geometry object)
-- Supported: 3ds Max 2016 - 2027 (any renderer: Corona, V-Ray, Arnold, Scanline)
-- Quick parametric building massing: plan shape, floors, podium + tower, setbacks, taper, twist, penthouse,
-- facade division (punched, ribbon, curtain wall, slits, checker, random), ground floor types, balconies,
-- shading (overhangs, louvers, fins, mashrabiya), roofs (flat, terrace, green, gable, hip, shed) and entrances.
-- Create: Create panel > Geometry > ITQAN Tools > ITQ Building (click in a viewport), or the ITQAN launcher.
-- Every value stays editable in the Modify panel. All sizes are in meters (any scene units).
-- Material IDs: 1 Walls, 2 Glass, 3 Mullions/metal, 4 Slabs/bands, 5 Accent (frames, fins, canopy),
--               6 Plinth/stone, 7 Flat roof, 8 Roof tiles, 9 Louvers/shading, 10 Mashrabiya, 11 Green roof

global ITQ_BuildingMaterial
global ITQ_NewBuilding

fn ITQ_BuildingMaterial =
(
	local mm = Multimaterial numsubs:11 name:"ITQ_Building"
	local names = #("Walls", "Glass", "Mullions", "Slabs", "Accent", "Plinth", "Roof", "RoofTiles", "Louvers", "Mashrabiya", "GreenRoof")
	local cols = #((color 233 228 218), (color 91 122 145), (color 95 102 112), (color 217 212 203), (color 138 111 77), (color 185 173 155), (color 190 184 174), (color 154 74 53), (color 95 102 112), (color 138 111 77), (color 111 143 78))
	local mapDir = (getDir #userScripts) + "\\ITQAN\\maps\\"
	local latFile = mapDir + "ITQ_Mashrabiya.png"
	local i, m, bm, px, x, y, cx, cy, inside
	makeDir mapDir all:true
	-- lattice opacity map for the mashrabiya (white = solid, black = hole)
	if not (doesFileExist latFile) then
	(
		try
		(
			bm = bitmap 256 256 color:white filename:latFile
			for y = 0 to 255 do
			(
				px = #()
				for x = 0 to 255 do
				(
					cx = (mod x 64) - 32.0
					cy = (mod y 64) - 32.0
					inside = (abs cx + abs cy) < 22.0
					append px (if inside then black else white)
				)
				setPixels bm [0, y] px
			)
			save bm
			close bm
		) catch ()
	)
	for i = 1 to 11 do
	(
		m = try (PhysicalMaterial name:("ITQ_" + names[i])) catch (undefined)
		if m != undefined then
		(
			m.base_color = cols[i]
			m.roughness = 0.6
			if i == 2 then (m.roughness = 0.0; m.metalness = 0.1; m.transparency = 0.85; m.trans_color = cols[i])
			if i == 3 or i == 9 then (m.metalness = 0.8; m.roughness = 0.35)
			if i == 10 and (doesFileExist latFile) then try (m.cutout_map = Bitmaptexture filename:latFile; m.cutout_map.coords.realWorldScale = false) catch ()
		)
		else
		(
			-- 3ds Max 2016: Standard material
			m = StandardMaterial name:("ITQ_" + names[i]) diffuse:cols[i]
			if i == 2 then m.opacity = 20
			if i == 10 and (doesFileExist latFile) then try (m.opacityMap = Bitmaptexture filename:latFile) catch ()
		)
		mm.materialList[i] = m
		mm.names[i] = names[i]
	)
	mm
)

plugin simpleObject ITQ_Building
	name:"ITQ Building"
	classID:#(0x6b2e4d17, 0x3a9c5f81)
	category:"ITQAN Tools"
	version:1
(
	-- output arrays (meters, scaled to scene units at the end)
	local gV, gF, gI, gUV
	local gRings, gPieces, gFront, gEntT0, gEntT1, gArea, gGfa, gH, gM

	parameters pPlan rollout:rPlan
	(
		bShape type:#integer ui:ddShape default:1
		bW type:#float ui:spBW default:24.0
		bD type:#float ui:spBD default:16.0
		bWing type:#float ui:spWing default:7.0
		bSegs type:#integer ui:spSegs default:32
		bFloors type:#integer ui:spFloors default:6
		bGroundH type:#float ui:spGH default:4.5
		bFloorH type:#float ui:spFH default:3.3
		bPlinth type:#float ui:spPlinth default:0.45
		bSlabT type:#float ui:spSlab default:0.3
		bPodium type:#integer ui:spPodium default:0
		bTowerW type:#float ui:spTW default:60.0
		bTowerD type:#float ui:spTD default:60.0
		bTowerPos type:#float ui:spTP default:0.0
		bTowerShape type:#integer ui:ddTShape default:1
		bStepEvery type:#integer ui:spStepE default:0
		bStepDepth type:#float ui:spStepD default:2.5
		bTaper type:#float ui:spTaper default:100.0
		bTwist type:#float ui:spTwist default:0.0
		bPent type:#boolean ui:chkPent default:false
		bPentScale type:#float ui:spPent default:75.0
	)
	parameters pFac rollout:rFac
	(
		bFacade type:#integer ui:ddFacade default:1
		bGround type:#integer ui:ddGround default:1
		bBay type:#float ui:spBay default:3.6
		bWinW type:#float ui:spWinW default:55.0
		bWinH type:#float ui:spWinH default:1.8
		bSill type:#float ui:spSill default:0.9
		bSlitW type:#float ui:spSlitW default:0.7
		bReveal type:#float ui:spReveal default:0.15
		bWallT type:#float ui:spWallT default:0.25
		bBand type:#float ui:spBand default:0.0
		bFrames type:#float ui:spFrames default:0.0
		bTransom type:#boolean ui:chkTransom default:true
		bSeed type:#integer ui:spSeed default:7
		bFast type:#boolean ui:chkFast default:false
	)
	parameters pExt rollout:rExt
	(
		bBalcony type:#integer ui:ddBal default:1
		bBalSides type:#integer ui:ddBalS default:2
		bBalDepth type:#float ui:spBalD default:1.5
		bRail type:#integer ui:ddRail default:1
		bShadeSides type:#integer ui:ddShadeS default:1
		bOverhang type:#float ui:spOver default:0.0
		bLouvers type:#integer ui:spLouv default:0
		bVLouvers type:#integer ui:spVLouv default:0
		bLouverD type:#float ui:spLouvD default:0.25
		bFins type:#float ui:spFins default:0.0
		bFinSides type:#integer ui:ddFinS default:1
		bFinEvery type:#integer ui:spFinE default:1
		bMashSides type:#integer ui:ddMashS default:1
		bMashCover type:#float ui:spMash default:50.0
	)
	parameters pRoof rollout:rRoof
	(
		bRoof type:#integer ui:ddRoof default:1
		bParapet type:#float ui:spPar default:1.1
		bPitch type:#float ui:spPitch default:25.0
		bEave type:#float ui:spEave default:0.6
		bCore type:#boolean ui:chkCore default:true
		bEnt type:#integer ui:ddEnt default:1
		bEntPos type:#float ui:spEntPos default:50.0
		bEntW type:#float ui:spEntW default:4.0
		bEntCan type:#float ui:spEntCan default:2.5
		bEntRec type:#float ui:spEntRec default:1.5
	)

	/* ---------------- user interface ---------------- */
	rollout rPreset "ITQ Building"
	(
		label lTop "All sizes in meters" align:#center
		dropdownlist ddPre "Presets:" items:#("Villa", "Residential block", "Office tower", "Podium + tower", "L-shaped school", "Courtyard", "Twisted tower", "Terraced (stepped)", "Heritage (slits)", "House with gable roof")
		button btnPre "Apply preset" width:150
		button btnMat "Assign ITQ materials" width:150 tooltip:"Multi/Sub-Object Physical material (use Scene Converter for Corona / V-Ray)"
		label lInfo1 "" align:#left
		label lInfo2 "" align:#left
		label lInfo3 "" align:#left
		on btnMat pressed do
		(
			local mt = ITQ_BuildingMaterial()
			for o in selection where classOf o == ITQ_Building do o.material = mt
		)
		on btnPre pressed do
		(
			-- reset to defaults, then apply the preset
			bShape = 1; bW = 24.0; bD = 16.0; bWing = 7.0; bFloors = 6; bGroundH = 4.5; bFloorH = 3.3; bPlinth = 0.45; bPodium = 0
			bTowerW = 60.0; bTowerD = 60.0; bTowerPos = 0.0; bTowerShape = 1; bStepEvery = 0; bStepDepth = 2.5; bTaper = 100.0; bTwist = 0.0; bPent = false
			bFacade = 1; bGround = 1; bBay = 3.6; bWinW = 55.0; bWinH = 1.8; bSill = 0.9; bSlitW = 0.7; bBand = 0.0; bFrames = 0.0
			bBalcony = 1; bBalSides = 2; bBalDepth = 1.5; bRail = 1; bShadeSides = 1; bOverhang = 0.0; bLouvers = 0; bVLouvers = 0; bFins = 0.0; bFinSides = 1; bFinEvery = 1; bMashSides = 1
			bRoof = 1; bParapet = 1.1; bPitch = 25.0; bEave = 0.6; bCore = true; bEnt = 1; bEntPos = 50.0; bEntW = 4.0; bEntCan = 2.5; bEntRec = 1.5
			case ddPre.selection of
			(
				1: (bW = 18.0; bD = 14.0; bFloors = 2; bGroundH = 3.6; bFloorH = 3.4; bGround = 2; bWinW = 50.0; bFrames = 0.15; bBalcony = 5; bBalSides = 2; bParapet = 1.2; bEnt = 4; bEntW = 3.5)
				2: (bW = 22.0; bD = 18.0; bFloors = 6; bBalcony = 2; bBalSides = 3; bBand = 0.15)
				3: (bW = 30.0; bD = 30.0; bFloors = 24; bGroundH = 6.0; bFloorH = 3.8; bFacade = 3; bFins = 0.45; bFinEvery = 2; bEnt = 3; bEntW = 8.0)
				4: (bW = 50.0; bD = 40.0; bFloors = 20; bPodium = 4; bTowerW = 45.0; bTowerD = 55.0; bTowerPos = 30.0; bFacade = 3; bBand = 0.3; bEnt = 3; bEntW = 10.0)
				5: (bShape = 2; bW = 50.0; bD = 40.0; bWing = 12.0; bFloors = 3; bGroundH = 3.8; bFloorH = 3.8; bFacade = 2; bWinH = 1.6; bGround = 2; bOverhang = 0.8; bEntW = 6.0)
				6: (bShape = 6; bW = 40.0; bD = 40.0; bWing = 12.0; bFloors = 3; bGroundH = 4.0; bGround = 3; bMashSides = 3; bMashCover = 60.0; bParapet = 1.4; bEnt = 2)
				7: (bW = 26.0; bD = 26.0; bFloors = 32; bFloorH = 3.6; bFacade = 3; bTwist = 90.0; bBand = 0.4; bEnt = 3)
				8: (bW = 40.0; bD = 30.0; bFloors = 8; bStepEvery = 2; bStepDepth = 3.0; bFacade = 3; bBalcony = 3; bBalSides = 2; bBalDepth = 1.2; bRoof = 3)
				9: (bW = 20.0; bD = 16.0; bFloors = 2; bGroundH = 3.8; bFloorH = 3.6; bFacade = 4; bSlitW = 0.5; bGround = 2; bParapet = 1.6; bMashSides = 3; bMashCover = 40.0; bEnt = 2; bEntW = 2.5; bPlinth = 0.3)
				10: (bW = 14.0; bD = 10.0; bFloors = 2; bGroundH = 3.2; bFloorH = 3.0; bGround = 2; bWinW = 45.0; bRoof = 4; bPitch = 30.0; bEave = 0.7; bEntW = 2.5; bEntCan = 1.5)
			)
		)
	)
	rollout rPlan "Plan & Floors"
	(
		dropdownlist ddShape "Plan shape:" items:#("Rectangle", "L shape", "U shape", "T shape", "H shape", "Courtyard (O)", "Circle / oval", "Triangle")
		spinner spBW "Width (m):" type:#float range:[2,1000,24] fieldwidth:52
		spinner spBD "Depth (m):" type:#float range:[2,1000,16] fieldwidth:52
		spinner spWing "Wing / court (m):" type:#float range:[1,200,7] fieldwidth:52
		spinner spSegs "Circle sides:" type:#integer range:[8,96,32] fieldwidth:52
		spinner spFloors "Floors:" type:#integer range:[1,150,6] fieldwidth:52
		spinner spGH "Ground floor h:" type:#float range:[2,15,4.5] fieldwidth:52
		spinner spFH "Typical floor h:" type:#float range:[2,10,3.3] fieldwidth:52
		spinner spPlinth "Plinth h:" type:#float range:[0,3,0.45] fieldwidth:52
		spinner spSlab "Slab thickness:" type:#float range:[0.1,1,0.3] fieldwidth:52
		group "Podium + tower"
		(
			spinner spPodium "Podium floors:" type:#integer range:[0,50,0] fieldwidth:52
			spinner spTW "Tower width %:" type:#float range:[10,100,60] fieldwidth:52
			spinner spTD "Tower depth %:" type:#float range:[10,100,60] fieldwidth:52
			spinner spTP "Tower shift back %:" type:#float range:[-100,100,0] fieldwidth:52
			dropdownlist ddTShape "Tower shape:" items:#("Rectangle", "Circle / oval")
		)
		group "Form"
		(
			spinner spStepE "Step back every:" type:#integer range:[0,50,0] fieldwidth:52
			spinner spStepD "Step depth (m):" type:#float range:[0.2,20,2.5] fieldwidth:52
			spinner spTaper "Top size %:" type:#float range:[20,150,100] fieldwidth:52
			spinner spTwist "Twist (deg):" type:#float range:[-360,360,0] fieldwidth:52
			checkbox chkPent "Penthouse (set back top)"
			spinner spPent "Penthouse size %:" type:#float range:[30,95,75] fieldwidth:52
		)
	)
	rollout rFac "Facade"
	(
		dropdownlist ddFacade "Facade type:" items:#("Punched windows", "Ribbon windows", "Curtain wall", "Vertical slits", "Checker windows", "Random windows", "Solid")
		dropdownlist ddGround "Ground floor:" items:#("Shop front glass", "Same as floors", "Arcade (colonnade)", "Pilotis (open)", "Solid")
		spinner spBay "Bay / module (m):" type:#float range:[0.8,20,3.6] fieldwidth:52
		spinner spWinW "Window width %:" type:#float range:[10,95,55] fieldwidth:52
		spinner spWinH "Window height:" type:#float range:[0.4,6,1.8] fieldwidth:52
		spinner spSill "Sill height:" type:#float range:[0,3,0.9] fieldwidth:52
		spinner spSlitW "Slit width:" type:#float range:[0.15,3,0.7] fieldwidth:52
		spinner spReveal "Glass recess:" type:#float range:[0.01,1,0.15] fieldwidth:52
		spinner spWallT "Wall thickness:" type:#float range:[0.05,1,0.25] fieldwidth:52
		spinner spBand "Slab bands out:" type:#float range:[0,3,0] fieldwidth:52
		spinner spFrames "Window frames out:" type:#float range:[0,1,0] fieldwidth:52
		checkbox chkTransom "Curtain wall transom"
		spinner spSeed "Random seed:" type:#integer range:[1,99999,7] fieldwidth:52
		checkbox chkFast "Fast preview (no small details)"
	)
	rollout rExt "Balconies & Shading"
	(
		dropdownlist ddBal "Balconies:" items:#("None", "Per bay", "Continuous", "Every 2nd floor", "Checker")
		dropdownlist ddBalS "Balcony facades:" items:#("All facades", "Front only", "Front + back", "Left + right", "All except front")
		spinner spBalD "Balcony depth:" type:#float range:[0.3,6,1.5] fieldwidth:52
		dropdownlist ddRail "Railing:" items:#("Glass", "Solid", "Metal bars")
		dropdownlist ddShadeS "Shading facades:" items:#("All facades", "Front only", "Front + back", "Left + right", "All except front")
		spinner spOver "Overhang depth:" type:#float range:[0,4,0] fieldwidth:52
		spinner spLouv "Horizontal louvers:" type:#integer range:[0,20,0] fieldwidth:52
		spinner spVLouv "Vertical louvers:" type:#integer range:[0,30,0] fieldwidth:52
		spinner spLouvD "Louver depth:" type:#float range:[0.03,1.5,0.25] fieldwidth:52
		spinner spFins "Fins depth (0=off):" type:#float range:[0,4,0] fieldwidth:52
		dropdownlist ddFinS "Fin facades:" items:#("All facades", "Front only", "Front + back", "Left + right", "All except front")
		spinner spFinE "Fins per bay:" type:#integer range:[1,8,1] fieldwidth:52
		dropdownlist ddMashS "Mashrabiya:" items:#("None", "All facades", "Front only", "Front + back", "Left + right", "All except front")
		spinner spMash "Mashrabiya cover %:" type:#float range:[5,100,50] fieldwidth:52
	)
	rollout rRoof "Roof & Entrance"
	(
		dropdownlist ddRoof "Roof:" items:#("Flat + parapet", "Terrace + pergola", "Green roof", "Gable", "Hip", "Shed (mono pitch)")
		spinner spPar "Parapet h:" type:#float range:[0,4,1.1] fieldwidth:52
		spinner spPitch "Roof pitch (deg):" type:#float range:[3,60,25] fieldwidth:52
		spinner spEave "Eave overhang:" type:#float range:[0,3,0.6] fieldwidth:52
		checkbox chkCore "Stair / service core on roof"
		dropdownlist ddEnt "Entrance:" items:#("Glass door + canopy", "Recessed", "Double height", "Portico (columns)", "None")
		spinner spEntPos "Position on front %:" type:#float range:[3,97,50] fieldwidth:52
		spinner spEntW "Entrance width:" type:#float range:[1,40,4] fieldwidth:52
		spinner spEntCan "Canopy depth:" type:#float range:[0,10,2.5] fieldwidth:52
		spinner spEntRec "Recess depth:" type:#float range:[0.3,10,1.5] fieldwidth:52
	)

	/* ---------------- geometry helpers ---------------- */
	fn addQuad p1 p2 p3 p4 uv1 uv2 uv3 uv4 mid want =
	(
		-- keep the face normal pointing to "want"
		local n = cross (p2 - p1) (p3 - p1)
		local base = gV.count
		if (dot n want) < 0 then (local t = p2; p2 = p4; p4 = t; t = uv2; uv2 = uv4; uv4 = t)
		append gV (p1 * gM); append gV (p2 * gM); append gV (p3 * gM); append gV (p4 * gM)
		append gUV uv1; append gUV uv2; append gUV uv3; append gUV uv4
		append gF [base + 1, base + 2, base + 3]; append gI mid
		append gF [base + 1, base + 3, base + 4]; append gI mid
	)
	fn addTri p1 p2 p3 uv1 uv2 uv3 mid want =
	(
		local n = cross (p2 - p1) (p3 - p1)
		local base = gV.count
		if (dot n want) < 0 then (local t = p2; p2 = p3; p3 = t; t = uv2; uv2 = uv3; uv3 = t)
		append gV (p1 * gM); append gV (p2 * gM); append gV (p3 * gM)
		append gUV uv1; append gUV uv2; append gUV uv3
		append gF [base + 1, base + 2, base + 3]; append gI mid
	)
	-- box aligned to a facade edge: t along the edge, z height, o out of the facade (+ = outside)
	fn ebox mid eg t0 t1 z0 z1 o0 o1 =
	(
		if (t1 - t0) > 0.001 and (z1 - z0) > 0.001 and (o1 - o0) > 0.0005 then
		(
			local a = eg[1], u = eg[2], n = eg[3], up = [0, 0, 1]
			local P = #()
			for tt in #(t0, t1) do for oo in #(o0, o1) do for zz in #(z0, z1) do append P (a + u * tt + n * oo + [0, 0, zz])
			-- P index: (t, o, z) -> 1 + t*4 + o*2 + z
			addQuad P[3] P[4] P[8] P[7] [t0, z0, 0] [t0, z1, 0] [t1, z1, 0] [t1, z0, 0] mid n
			addQuad P[1] P[2] P[6] P[5] [t0, z0, 0] [t0, z1, 0] [t1, z1, 0] [t1, z0, 0] mid (-n)
			addQuad P[5] P[6] P[8] P[7] [o0, z0, 0] [o0, z1, 0] [o1, z1, 0] [o1, z0, 0] mid u
			addQuad P[1] P[2] P[4] P[3] [o0, z0, 0] [o0, z1, 0] [o1, z1, 0] [o1, z0, 0] mid (-u)
			addQuad P[2] P[4] P[8] P[6] [t0, o0, 0] [t0, o1, 0] [t1, o1, 0] [t1, o0, 0] mid up
			addQuad P[1] P[3] P[7] P[5] [t0, o0, 0] [t0, o1, 0] [t1, o1, 0] [t1, o0, 0] mid (-up)
		)
	)
	fn prism mid c r z0 z1 =
	(
		local k = 10, i, a0, a1, p0, p1, nrm
		for i = 0 to k - 1 do
		(
			a0 = i * 360.0 / k; a1 = (i + 1) * 360.0 / k
			p0 = c + [r * (cos a0), r * (sin a0), 0]; p1 = c + [r * (cos a1), r * (sin a1), 0]
			nrm = normalize ([(cos a0) + (cos a1), (sin a0) + (sin a1), 0])
			addQuad (p0 + [0, 0, z0]) (p1 + [0, 0, z0]) (p1 + [0, 0, z1]) (p0 + [0, 0, z1]) [0, z0, 0] [1, z0, 0] [1, z1, 0] [0, z1, 0] mid nrm
		)
	)
	fn polyArea2 pts =
	(
		local a = 0.0, i, j
		for i = 1 to pts.count do (j = if i == pts.count then 1 else i + 1; a += pts[i].x * pts[j].y - pts[j].x * pts[i].y)
		a / 2.0
	)
	fn inRing pts x y =
	(
		local c = false, i, j = pts.count
		for i = 1 to pts.count do
		(
			if ((pts[i].y > y) != (pts[j].y > y)) and (x < (pts[j].x - pts[i].x) * (y - pts[i].y) / (pts[j].y - pts[i].y) + pts[i].x) then c = not c
			j = i
		)
		c
	)
	fn inFoot rings x y =
	(
		local ok, k
		ok = inRing rings[1] x y
		if ok then for k = 2 to rings.count do if inRing rings[k] x y then ok = false
		ok
	)
	-- ear clipping for a simple polygon (no holes): returns index triples
	fn earClip pts =
	(
		local idx = for i = 1 to pts.count collect i
		local tris = #(), ccw, guard = 0
		ccw = (polyArea2 pts) > 0
		local i, n, ia, ib, ic, a, b, c, cr, isEar, k, p, d1, d2, d3
		while idx.count > 3 and guard < 5000 do
		(
			guard += 1
			n = idx.count
			local found = false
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
	-- flat slab from plan pieces (simple polygons), with side faces from rings
	fn slab pieces rings z th mid =
	(
		local pc, tr, t, a, b, c, ring, i, j, p, q, eg, ln, dx, dy, nrm, mx, my
		for pc in pieces do
		(
			tr = earClip pc
			for t in tr do
			(
				a = pc[t[1]]; b = pc[t[2]]; c = pc[t[3]]
				addTri [a.x, a.y, z + th] [b.x, b.y, z + th] [c.x, c.y, z + th] [a.x, a.y, 0] [b.x, b.y, 0] [c.x, c.y, 0] mid [0, 0, 1]
				addTri [a.x, a.y, z] [b.x, b.y, z] [c.x, c.y, z] [a.x, a.y, 0] [b.x, b.y, 0] [c.x, c.y, 0] mid [0, 0, -1]
			)
		)
		for ring in rings do for i = 1 to ring.count do
		(
			j = if i == ring.count then 1 else i + 1
			p = ring[i]; q = ring[j]; dx = q.x - p.x; dy = q.y - p.y; ln = sqrt (dx * dx + dy * dy)
			if ln > 0.001 then
			(
				nrm = [dy / ln, -dx / ln, 0]
				mx = (p.x + q.x) / 2.0 + nrm.x * 0.05; my = (p.y + q.y) / 2.0 + nrm.y * 0.05
				if inFoot rings mx my then nrm = -nrm
				addQuad [p.x, p.y, z] [q.x, q.y, z] [q.x, q.y, z + th] [p.x, p.y, z + th] [0, z, 0] [ln, z, 0] [ln, z + th, 0] [0, z + th, 0] mid nrm
			)
		)
	)

	/* ---------------- plan shapes ---------------- */
	fn shapeRings shp w d wing segs =
	(
		local hw = w / 2.0, hd = d / 2.0, a = amin #(wing, w * 0.45, d * 0.45), s, i, t, pts
		-- front = -Y (min y); back = +Y
		case shp of
		(
			2: #(#([-hw, -hd, 0], [hw, -hd, 0], [hw, -hd + a, 0], [-hw + a, -hd + a, 0], [-hw + a, hd, 0], [-hw, hd, 0]))
			3: #(#([-hw, -hd, 0], [hw, -hd, 0], [hw, hd, 0], [hw - a, hd, 0], [hw - a, -hd + a, 0], [-hw + a, -hd + a, 0], [-hw + a, hd, 0], [-hw, hd, 0]))
			4: (s = (amin #(a, w)) / 2.0; #(#([-s, -hd, 0], [s, -hd, 0], [s, hd - a, 0], [hw, hd - a, 0], [hw, hd, 0], [-hw, hd, 0], [-hw, hd - a, 0], [-s, hd - a, 0])))
			5: (s = a / 2.0; #(#([-hw, -hd, 0], [-hw + a, -hd, 0], [-hw + a, -s, 0], [hw - a, -s, 0], [hw - a, -hd, 0], [hw, -hd, 0], [hw, hd, 0], [hw - a, hd, 0], [hw - a, s, 0], [-hw + a, s, 0], [-hw + a, hd, 0], [-hw, hd, 0])))
			6: #(#([-hw, -hd, 0], [hw, -hd, 0], [hw, hd, 0], [-hw, hd, 0]), #([-hw + a, -hd + a, 0], [-hw + a, hd - a, 0], [hw - a, hd - a, 0], [hw - a, -hd + a, 0]))
			7: (pts = #(); for i = 0 to segs - 1 do (t = i * 360.0 / segs; append pts [(sin t) * hw, -(cos t) * hd, 0]); #(pts))
			8: #(#([0, hd, 0], [-hw, -hd, 0], [hw, -hd, 0]))
			default: #(#([-hw, -hd, 0], [hw, -hd, 0], [hw, hd, 0], [-hw, hd, 0]))
		)
	)
	-- slab pieces: the courtyard ring becomes four simple strips
	fn piecesOf shp rings w d wing =
	(
		if shp == 6 and rings.count > 1 then
		(
			local o = rings[1], hh = rings[2]
			local x0 = amin (for p in o collect p.x), x1 = amax (for p in o collect p.x), y0 = amin (for p in o collect p.y), y1 = amax (for p in o collect p.y)
			local ix0 = amin (for p in hh collect p.x), ix1 = amax (for p in hh collect p.x), iy0 = amin (for p in hh collect p.y), iy1 = amax (for p in hh collect p.y)
			#(#([x0, y0, 0], [x1, y0, 0], [x1, iy0, 0], [x0, iy0, 0]), #([x0, iy1, 0], [x1, iy1, 0], [x1, y1, 0], [x0, y1, 0]), #([x0, iy0, 0], [ix0, iy0, 0], [ix0, iy1, 0], [x0, iy1, 0]), #([ix1, iy0, 0], [x1, iy0, 0], [x1, iy1, 0], [ix1, iy1, 0]))
		)
		else #(rings[1])
	)
	fn xfPts pts s rot = for p in pts collect [(p.x * s) * (cos rot) - (p.y * s) * (sin rot), (p.x * s) * (sin rot) + (p.y * s) * (cos rot), 0]
	fn shiftY pts dy = for p in pts collect [p.x, p.y + dy, 0]
	-- plan of floor f (1-based): returns #(rings, pieces)
	fn floorPlan f =
	(
		local shp = bShape, w = bW, d = bD, rings, pcs, k, dz, ymax, s, rot, tt, nF = bFloors
		local isTower = bPodium > 0 and f > bPodium
		if isTower then (shp = if bTowerShape == 2 then 7 else 1; w = bW * bTowerW / 100.0; d = bD * bTowerD / 100.0)
		rings = shapeRings shp w d bWing bSegs
		pcs = piecesOf shp rings w d bWing
		if isTower then
		(
			k = (bD - d) / 2.0 * (bTowerPos / 100.0)
			rings = for r in rings collect shiftY r k
			pcs = for r in pcs collect shiftY r k
		)
		-- terraces: the front steps back every N floors
		if bStepEvery > 0 and bStepDepth > 0 then
		(
			k = ((f - 1) / bStepEvery) as integer
			if k > 0 then
			(
				dz = k * bStepDepth
				ymax = amax (for p in rings[1] collect p.y)
				rings = for r in rings collect (for p in r collect (if p.y < ymax - 0.01 then [p.x, amin #(ymax - 1.0, p.y + dz), 0] else p))
				pcs = for r in pcs collect (for p in r collect (if p.y < ymax - 0.01 then [p.x, amin #(ymax - 1.0, p.y + dz), 0] else p))
			)
		)
		tt = if nF > 1 then (f - 1.0) / (nF - 1.0) else 0.0
		s = 1.0 - (1.0 - bTaper / 100.0) * tt
		rot = bTwist * tt
		if bPent and f == nF and nF > 1 then s *= bPentScale / 100.0
		if s != 1.0 or rot != 0.0 then (rings = for r in rings collect xfPts r s rot; pcs = for r in pcs collect xfPts r s rot)
		#(rings, pcs)
	)
	fn levelOf f = (if f == 1 then 0.0 else bGroundH + (f - 2) * bFloorH) + bPlinth
	fn heightOf f = if f == 1 then bGroundH else bFloorH
	-- facade edges: #(start point, unit dir, outward normal, length, side, isHole)
	fn edgesOf rings =
	(
		local out = #(), ri, ring, i, j, p, q, dx, dy, ln, u, n, a, sd
		for ri = 1 to rings.count do
		(
			ring = rings[ri]
			for i = 1 to ring.count do
			(
				j = if i == ring.count then 1 else i + 1
				p = ring[i]; q = ring[j]; dx = q.x - p.x; dy = q.y - p.y; ln = sqrt (dx * dx + dy * dy)
				if ln > 0.05 then
				(
					u = [dx / ln, dy / ln, 0]; n = [u.y, -u.x, 0]
					if inFoot rings ((p.x + q.x) / 2.0 + n.x * 0.05) ((p.y + q.y) / 2.0 + n.y * 0.05) then n = -n
					sd = if n.y < -0.7 then 1 else if n.y > 0.7 then 2 else if n.x > 0.7 then 3 else if n.x < -0.7 then 4 else 5
					append out #(p, u, n, ln, sd, ri > 1)
				)
			)
		)
		out
	)
	-- side filter: 1 all, 2 front, 3 front + back, 4 left + right, 5 all except front
	fn sideOn sel eg =
	(
		local sd = eg[5]
		case sel of
		(
			1: true
			2: sd == 1
			3: sd == 1 or sd == 2
			4: sd == 3 or sd == 4
			5: sd != 1
			default: false
		)
	)
	fn inEnt eg f t0 t1 = bEnt != 5 and gFront != undefined and eg[1] == gFront[1] and eg[2] == gFront[2] and (f == 1 or (f == 2 and bEnt == 3)) and t1 > gEntT0 and t0 < gEntT1

	/* ---------------- facade pieces ---------------- */
	fn shading eg f a0 a1 w0 w1 =
	(
		local k, i, yy, tt
		if f > 1 and (sideOn bShadeSides eg) then
		(
			if bOverhang > 0 then ebox 9 eg (a0 - 0.2) (a1 + 0.2) (w1 + 0.05) (w1 + 0.15) 0 bOverhang
			if bLouvers > 0 and not bFast then (k = bLouvers; for i = 1 to k do (yy = w0 + (w1 - w0) * i / (k + 1.0); ebox 9 eg a0 a1 (yy - 0.025) (yy + 0.025) 0.05 (0.05 + bLouverD)))
			if bVLouvers > 0 and not bFast then (k = bVLouvers; for i = 0 to k do (tt = a0 + (a1 - a0) * i / (k as float); ebox 9 eg (tt - 0.025) (tt + 0.025) w0 w1 0.05 (0.05 + bLouverD)))
		)
	)
	fn glassBay eg t0 t1 z0 z1 rec =
	(
		ebox 2 eg t0 t1 z0 z1 (-rec - 0.02) (-rec)
		if not bFast then ebox 3 eg (t0 - 0.03) (t0 + 0.03) z0 z1 (-rec - 0.03) (-rec + 0.09)
	)
	fn entrance eg f z0 z1 =
	(
		local t0, t1, dh, rd, cd, ch, t, p, k, r, i
		if gFront != undefined and eg[1] == gFront[1] and eg[2] == gFront[2] and bEnt != 5 and f <= 2 then
		(
			t0 = amax #(0.0, gEntT0); t1 = amin #(eg[4], gEntT1)
			if t1 - t0 >= 0.5 then
			(
				if f == 2 then
				(
					if bEnt == 3 then (ebox 2 eg t0 t1 z0 z1 (-0.1) (-0.08); ebox 3 eg t0 t1 (z0 - 0.15) (z0 + 0.05) (-0.12) 0)
				)
				else
				(
					dh = if bEnt == 3 then (z1 - z0) else amin #(z1 - z0, 3.0)
					if bEnt == 2 then
					(
						rd = bEntRec
						ebox 2 eg t0 t1 z0 (z0 + dh) (-rd - 0.02) (-rd)
						ebox 1 eg (t0 - 0.01) (t0 + 0.2) z0 z1 (-rd) 0; ebox 1 eg (t1 - 0.2) (t1 + 0.01) z0 z1 (-rd) 0
						ebox 1 eg t0 t1 (z0 + dh) z1 (-bWallT) 0
						ebox 4 eg t0 t1 (z0 + dh - 0.05) (z0 + dh) (-rd) 0
					)
					else
					(
						ebox 2 eg t0 t1 z0 (z0 + dh) (-0.1) (-0.08)
						ebox 3 eg ((t0 + t1) / 2.0 - 0.04) ((t0 + t1) / 2.0 + 0.04) z0 (z0 + dh) (-0.12) 0
						if dh < z1 - z0 then ebox 1 eg t0 t1 (z0 + dh) z1 (-bWallT) 0
						cd = bEntCan
						if cd > 0 then
						(
							ch = if bEnt == 3 then (levelOf (amin #(3, bFloors + 1))) - 0.4 else z0 + 3.3
							ebox 5 eg (t0 - 0.8) (t1 + 0.8) ch (ch + 0.3) 0 cd
							if bEnt == 4 then for t in #(t0 - 0.5, t1 + 0.5) do (p = eg[1] + eg[2] * t + eg[3] * (cd - 0.4); prism 1 p 0.25 bPlinth ch)
						)
					)
					-- steps to the plinth
					if bPlinth > 0.1 then
					(
						k = amax #(1, (bPlinth / 0.15 + 0.5) as integer); r = bPlinth / k
						for i = 0 to k - 1 do ebox 6 eg (t0 - 0.5) (t1 + 0.5) 0 (bPlinth - i * r) (i * 0.32) ((i + 1) * 0.32 + 0.001)
					)
				)
			)
		)
	)
	fn facadeEdge eg f z y fh =
	(
		local isG = f == 1, typ, bays, bayW, z0, z1, sill, head, b, t0, t1, ww, w0, w1, c, skp, a0, a1, ft, fd, p, wt = bWallT
		typ = bFacade
		if isG then typ = (if bGround == 1 then 10 else if bGround == 2 then bFacade else if bGround == 3 then 11 else if bGround == 4 then 12 else 7)
		bays = amax #(1, (eg[4] / bBay + 0.5) as integer); bayW = eg[4] / bays
		z0 = y + bSlabT; z1 = y + fh
		sill = amin #(bSill, fh - 0.8); head = amin #(fh - 0.25, sill + bWinH)
		-- slab edge bands
		if bBand > 0 and not isG then ebox 4 eg 0 eg[4] y (y + bSlabT + 0.05) 0 bBand
		if eg[4] < (amin #(1.2, bBay * 0.4)) or typ == 7 then
		(
			-- solid (keeps a gap for the entrance)
			if inEnt eg f 0 eg[4] then (ebox 1 eg 0 gEntT0 z0 z1 (-wt) 0; ebox 1 eg gEntT1 eg[4] z0 z1 (-wt) 0; entrance eg f z0 z1)
			else ebox 1 eg 0 eg[4] z0 z1 (-wt) 0
		)
		else if typ == 12 then
		(
			-- pilotis: columns, glass set back
			for b = 0 to bays do (p = eg[1] + eg[2] * (b * bayW) + eg[3] * (-0.5); prism 1 p 0.22 z0 z1)
			ebox 2 eg 0 eg[4] z0 z1 (-3.02) (-3.0)
		)
		else if typ == 3 or typ == 10 then
		(
			for b = 0 to bays - 1 do
			(
				t0 = b * bayW; t1 = t0 + bayW
				if not (inEnt eg f t0 t1) then
				(
					glassBay eg t0 t1 z0 z1 (if typ == 10 then 0.3 else 0.08)
					if typ == 3 and bTransom and not bFast then ebox 3 eg t0 t1 (z0 + 1.05) (z0 + 1.11) (-0.12) 0
				)
			)
			if not bFast then ebox 3 eg (eg[4] - 0.03) (eg[4] + 0.03) z0 z1 (-0.12) 0
			if typ == 3 then ebox 2 eg 0 eg[4] (y - 0.02) (z0 + 0.05) (-0.12) 0.01
			entrance eg f z0 z1
		)
		else if typ == 11 then
		(
			-- arcade
			for b = 0 to bays do ebox 1 eg (b * bayW - 0.25) (b * bayW + 0.25) z0 z1 (-wt) 0
			ebox 1 eg 0 eg[4] (z1 - 0.6) z1 (-wt) 0
			for b = 0 to bays - 1 do if not (inEnt eg f (b * bayW) (b * bayW + bayW)) then glassBay eg (b * bayW + 0.25) (b * bayW + bayW - 0.25) z0 (z1 - 0.6) 2.5
			ebox 4 eg 0 eg[4] (z1 - 0.6) (z1 - 0.45) (-2.5) (-wt)
			entrance eg f z0 z1
		)
		else if typ == 2 then
		(
			-- ribbon
			ebox 1 eg 0 eg[4] z0 (z0 + sill) (-wt) 0
			ebox 1 eg 0 eg[4] (z0 + head) z1 (-wt) 0
			for b = 0 to bays - 1 do
			(
				t0 = b * bayW; t1 = t0 + bayW
				if inEnt eg f t0 t1 then ebox 1 eg t0 t1 (z0 + sill) (z0 + head) (-wt) 0 else glassBay eg t0 t1 (z0 + sill) (z0 + head) bReveal
			)
			shading eg f 0 eg[4] (z0 + sill) (z0 + head)
			entrance eg f z0 z1
		)
		else
		(
			-- punched (1), slits (4), checker (5), random (6)
			for b = 0 to bays - 1 do
			(
				t0 = b * bayW; t1 = t0 + bayW
				if not (inEnt eg f t0 t1) then
				(
					ww = bayW * bWinW / 100.0; w0 = z0 + sill; w1 = z0 + head; c = (t0 + t1) / 2.0
					if typ == 4 then (ww = amin #(bayW * 0.8, bSlitW); w0 = z0 + 0.1; w1 = z1 - 0.3)
					if typ == 6 then (ww = bayW * (random 0.3 0.8); c = t0 + ww / 2.0 + 0.2 + (random 0.0 1.0) * (amax #(0.0, bayW - ww - 0.4)))
					skp = (typ == 5 and (mod (b + f) 2) == 1) or (typ == 6 and (random 0.0 1.0) < 0.15)
					if skp then ebox 1 eg t0 t1 z0 z1 (-wt) 0
					else
					(
						a0 = amax #(t0, c - ww / 2.0); a1 = amin #(t1, c + ww / 2.0)
						ebox 1 eg t0 t1 z0 w0 (-wt) 0
						ebox 1 eg t0 t1 w1 z1 (-wt) 0
						ebox 1 eg t0 a0 w0 w1 (-wt) 0
						ebox 1 eg a1 t1 w0 w1 (-wt) 0
						ebox 2 eg a0 a1 w0 w1 (-bReveal - 0.02) (-bReveal)
						if bFrames > 0 and not bFast then
						(
							fd = bFrames; ft = 0.12
							ebox 5 eg (a0 - ft) (a1 + ft) w1 (w1 + ft) 0 fd
							ebox 5 eg (a0 - ft) (a1 + ft) (w0 - ft) w0 0 fd
							ebox 5 eg (a0 - ft) a0 w0 w1 0 fd
							ebox 5 eg a1 (a1 + ft) w0 w1 0 fd
						)
						shading eg f a0 a1 w0 w1
						if bMashSides > 1 and not isG and (sideOn (bMashSides - 1) eg) and (random 0.0 100.0) < bMashCover then ebox 10 eg (a0 - 0.05) (a1 + 0.05) (w0 - 0.05) (w1 + 0.05) 0.12 0.16
					)
				)
			)
			entrance eg f z0 z1
		)
	)
	fn balconies eg f y =
	(
		local bays, bayW, d, spans, b, sp, t0, t1, rm, rt, t
		if not eg[6] and (sideOn bBalSides eg) and eg[4] >= 2 and not (bBalcony == 4 and (mod f 2) == 0) then
		(
			bays = amax #(1, (eg[4] / bBay + 0.5) as integer); bayW = eg[4] / bays; d = bBalDepth
			spans = if bBalcony == 3 then #(#(0.0, eg[4])) else (for b = 0 to bays - 1 where (bBalcony != 5 or (mod (b + f) 2) == 0) collect #(b * bayW + 0.3, b * bayW + bayW - 0.3))
			rm = if bRail == 1 then 2 else if bRail == 2 then 1 else 3
			rt = if bRail == 3 then 0.04 else 0.1
			for sp in spans do
			(
				t0 = sp[1]; t1 = sp[2]
				ebox 4 eg t0 t1 y (y + bSlabT) 0 d
				if bRail == 3 then
				(
					if not bFast then (t = t0; while t <= t1 + 0.01 do (ebox 3 eg t (t + 0.025) (y + bSlabT) (y + bSlabT + 1.1) (d - 0.05) (d - 0.025); t += 0.15))
					ebox 3 eg t0 t1 (y + bSlabT + 1.05) (y + bSlabT + 1.1) (d - 0.07) d
				)
				else ebox rm eg t0 t1 (y + bSlabT) (y + bSlabT + 1.1) (d - rt) d
				if bBalcony != 3 then (ebox rm eg t0 (t0 + rt) (y + bSlabT) (y + bSlabT + 1.1) 0 d; ebox rm eg (t1 - rt) t1 (y + bSlabT) (y + bSlabT + 1.1) 0 d)
			)
		)
	)

	/* ---------------- roof ---------------- */
	fn pitchedRoof ring yr =
	(
		local xs = for p in ring collect p.x, ys = for p in ring collect p.y
		local x0 = (amin xs) - bEave, x1 = (amax xs) + bEave, y0 = (amin ys) - bEave, y1 = (amax ys) + bEave
		local along = (x1 - x0) >= (y1 - y0), span = if along then y1 - y0 else x1 - x0
		local rh = span / 2.0 * (tan bPitch), lo = yr, hi, ym, xm, ins
		if bRoof == 6 then
		(
			hi = yr + rh * 2.0
			-- shed: high at the back (+Y)
			addQuad [x0, y0, lo] [x1, y0, lo] [x1, y1, hi] [x0, y1, hi] [x0, y0, 0] [x1, y0, 0] [x1, y1, 0] [x0, y1, 0] 8 [0, -1, 1]
			addQuad [x0, y0, lo] [x1, y0, lo] [x1, y1, lo] [x0, y1, lo] [x0, y0, 0] [x1, y0, 0] [x1, y1, 0] [x0, y1, 0] 8 [0, 0, -1]
			addQuad [x0, y1, lo] [x1, y1, lo] [x1, y1, hi] [x0, y1, hi] [x0, lo, 0] [x1, lo, 0] [x1, hi, 0] [x0, hi, 0] 1 [0, 1, 0]
			addTri [x0, y0, lo] [x0, y1, lo] [x0, y1, hi] [y0, lo, 0] [y1, lo, 0] [y1, hi, 0] 1 [-1, 0, 0]
			addTri [x1, y0, lo] [x1, y1, lo] [x1, y1, hi] [y0, lo, 0] [y1, lo, 0] [y1, hi, 0] 1 [1, 0, 0]
		)
		else if along then
		(
			hi = yr + rh; ym = (y0 + y1) / 2.0
			ins = if bRoof == 5 then amin #((y1 - y0) / 2.0, (x1 - x0) / 2.0 - 0.1) else 0.0
			addQuad [x0, y0, lo] [x1, y0, lo] [x1 - ins, ym, hi] [x0 + ins, ym, hi] [x0, y0, 0] [x1, y0, 0] [x1, ym, 0] [x0, ym, 0] 8 [0, -1, 1]
			addQuad [x0, y1, lo] [x1, y1, lo] [x1 - ins, ym, hi] [x0 + ins, ym, hi] [x0, y1, 0] [x1, y1, 0] [x1, ym, 0] [x0, ym, 0] 8 [0, 1, 1]
			addTri [x0, y0, lo] [x0, y1, lo] [x0 + ins, ym, hi] [y0, lo, 0] [y1, lo, 0] [ym, hi, 0] (if bRoof == 5 then 8 else 1) [-1, 0, 0.2]
			addTri [x1, y0, lo] [x1, y1, lo] [x1 - ins, ym, hi] [y0, lo, 0] [y1, lo, 0] [ym, hi, 0] (if bRoof == 5 then 8 else 1) [1, 0, 0.2]
			addQuad [x0, y0, lo] [x1, y0, lo] [x1, y1, lo] [x0, y1, lo] [x0, y0, 0] [x1, y0, 0] [x1, y1, 0] [x0, y1, 0] 8 [0, 0, -1]
		)
		else
		(
			hi = yr + rh; xm = (x0 + x1) / 2.0
			ins = if bRoof == 5 then amin #((x1 - x0) / 2.0, (y1 - y0) / 2.0 - 0.1) else 0.0
			addQuad [x0, y0, lo] [x0, y1, lo] [xm, y1 - ins, hi] [xm, y0 + ins, hi] [y0, x0, 0] [y1, x0, 0] [y1, xm, 0] [y0, xm, 0] 8 [-1, 0, 1]
			addQuad [x1, y0, lo] [x1, y1, lo] [xm, y1 - ins, hi] [xm, y0 + ins, hi] [y0, x1, 0] [y1, x1, 0] [y1, xm, 0] [y0, xm, 0] 8 [1, 0, 1]
			addTri [x0, y0, lo] [x1, y0, lo] [xm, y0 + ins, hi] [x0, lo, 0] [x1, lo, 0] [xm, hi, 0] (if bRoof == 5 then 8 else 1) [0, -1, 0.2]
			addTri [x0, y1, lo] [x1, y1, lo] [xm, y1 - ins, hi] [x0, lo, 0] [x1, lo, 0] [xm, hi, 0] (if bRoof == 5 then 8 else 1) [0, 1, 0.2]
			addQuad [x0, y0, lo] [x1, y0, lo] [x1, y1, lo] [x0, y1, lo] [x0, y0, 0] [x1, y0, 0] [x1, y1, 0] [x0, y1, 0] 8 [0, 0, -1]
		)
	)
	fn roofParts rings pcs yr =
	(
		local eg, xs, ys, x0, x1, y0, y1, ym, yp, x, stp, n, cx, cy, cw, cd, pc
		if bRoof >= 4 then pitchedRoof rings[1] yr
		else
		(
			if bParapet > 0 then for eg in (edgesOf rings) do ebox 1 eg 0 eg[4] yr (yr + bParapet) (-0.22) 0
			if bRoof == 3 then for pc in pcs do slab (xfPts pc 0.96 0.0) #() yr 0.08 11
			xs = for p in rings[1] collect p.x; ys = for p in rings[1] collect p.y
			x0 = (amin xs) + 1.0; x1 = (amax xs) - 1.0; y0 = (amin ys) + 1.0; y1 = (amax ys) - 1.0
			if bRoof == 2 and x1 > x0 and y1 > y0 then
			(
				ym = (y0 + y1) / 2.0; yp = yr + 2.8
				n = amax #(1, ((x1 - x0) / 0.8) as integer); stp = (x1 - x0) / n
				for k = 0 to n do (x = x0 + k * stp; ebox 5 #([x, y0, 0], [0, 1, 0], [-1, 0, 0]) 0 (ym - y0) yp (yp + 0.3) (-0.05) 0.05)
				for p in #([x0, y0, 0], [x1, y0, 0], [x0, ym, 0], [x1, ym, 0]) do prism 5 p 0.1 yr yp
			)
			if bCore and bFloors >= 3 then
			(
				cx = ((amin xs) + (amax xs)) / 2.0; cy = ((amin ys) + (amax ys)) / 2.0
				cw = amin #(5.0, ((amax xs) - (amin xs)) * 0.3); cd = amin #(6.0, ((amax ys) - (amin ys)) * 0.35)
				if inFoot rings cx cy then ebox 1 #([cx - cw / 2.0, cy - cd / 2.0, 0], [1, 0, 0], [0, -1, 0]) 0 cw yr (yr + 3.0) (-cd) 0
			)
		)
	)

	/* ---------------- build ---------------- */
	fn genBuilding =
	(
		gV = #(); gF = #(); gI = #(); gUV = #(); gGfa = 0.0
		gM = units.decodeValue "1m"
		seed bSeed
		local plans = for f = 1 to bFloors collect floorPlan f
		local rings, pcs, y, fh, edges, best, sc, yr
		-- entrance on the longest front facade of the ground floor
		gFront = undefined; best = -1e9
		for eg in (edgesOf plans[1][1]) where not eg[6] do (sc = (-eg[3].y) * 100.0 + eg[4]; if sc > best then (best = sc; gFront = eg))
		if gFront != undefined then (gEntT0 = gFront[4] * bEntPos / 100.0 - bEntW / 2.0; gEntT1 = gEntT0 + bEntW) else (gEntT0 = 0.0; gEntT1 = 0.0)
		if bPlinth > 0 then slab plans[1][2] plans[1][1] 0.0 bPlinth 6
		for f = 1 to bFloors do
		(
			rings = plans[f][1]; pcs = plans[f][2]; y = levelOf f; fh = heightOf f
			gGfa += amax #(0.0, (abs (polyArea2 rings[1])) - (if rings.count > 1 then abs (polyArea2 rings[2]) else 0.0))
			slab pcs rings y bSlabT (if f == 1 then 6 else 4)
			edges = edgesOf rings
			for eg in edges do facadeEdge eg f 0 y fh
			if f > 1 and bBalcony > 1 then for eg in edges do balconies eg f y
			if bFins > 0 and f > 1 then for eg in edges where (sideOn bFinSides eg) do
			(
				local bays = amax #(1, (eg[4] / bBay + 0.5) as integer), bayW = eg[4] / bays, ev = amax #(1, bFinEvery)
				for b = 0 to bays * ev do (local t = b * bayW / ev; ebox 5 eg (t - 0.08) (t + 0.08) y (y + fh) 0 bFins)
			)
			-- open terrace parapets where the floor above is smaller
			if f < bFloors and bParapet > 0 and ((abs (polyArea2 rings[1])) - (abs (polyArea2 plans[f + 1][1][1]))) > 1.0 then
				for eg in edges where not eg[6] do ebox 1 eg 0 eg[4] (levelOf (f + 1) + bSlabT) (levelOf (f + 1) + bSlabT + 1.1) (-0.2) 0
		)
		yr = (levelOf bFloors) + (heightOf bFloors)
		slab plans[bFloors][2] plans[bFloors][1] yr bSlabT 7
		roofParts plans[bFloors][1] plans[bFloors][2] (yr + bSlabT)
		gArea = abs (polyArea2 plans[1][1][1]) - (if plans[1][1].count > 1 then abs (polyArea2 plans[1][1][2]) else 0.0)
		gH = yr + bSlabT + (if bRoof < 4 then bParapet else 0.0)
	)

	on buildMesh do
	(
		local nf
		try (genBuilding()) catch (gV = #(); gF = #(); gI = #(); gUV = #(); format "ITQ Building: %\n" (getCurrentException()))
		setMesh mesh vertices:gV faces:gF materialIDs:gI
		if gUV.count > 0 then
		(
			meshop.setMapSupport mesh 1 true
			meshop.setNumMapVerts mesh 1 gUV.count
			for i = 1 to gUV.count do meshop.setMapVert mesh 1 i gUV[i]
			meshop.setNumMapFaces mesh 1 gF.count
			for i = 1 to gF.count do meshop.setMapFace mesh 1 i gF[i]
			try (meshop.weldVertsByThreshold mesh #{1..mesh.numverts} (0.0005 * gM)) catch ()
			nf = mesh.numfaces
			try (meshop.autoEdge mesh #{1..(nf * 3)} 1.0 type:#SetClear) catch ()
			try (meshop.autoSmooth mesh #{1..nf} 20.0) catch ()
		)
		try
		(
			rPreset.lInfo1.text = "Floors: " + (bFloors as string) + "   Height: " + (formattedPrint gH format:".1f") + " m"
			rPreset.lInfo2.text = "Ground floor: " + (formattedPrint gArea format:".0f") + " m2"
			rPreset.lInfo3.text = "GFA: " + (formattedPrint gGfa format:".0f") + " m2   Faces: " + (gF.count as string)
		) catch ()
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

-- creates a building at the origin (or the view centre) with ITQ materials, and opens the Modify panel
fn ITQ_NewBuilding =
(
	local b = ITQ_Building()
	b.material = ITQ_BuildingMaterial()
	b.name = uniqueName "ITQ_Building_"
	select b
	max modify mode
	b
)

macroScript ITQ_Building_MS category:"ITQAN Tools" buttonText:"Building" tooltip:"ITQ Building - parametric massing and facades"
( ITQ_NewBuilding() )
