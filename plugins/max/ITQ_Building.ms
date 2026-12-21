-- ITQAN Tools | ITQ Building v3 (scripted geometry object)
-- Sub-styles: Modern (minimal, organic, deconstructivist, parametric), Classic (classic, neo-classic, art deco),
--             Islamic (traditional, Najdi, Andalusian, Hejazi), Mediterranean (Spanish, Greek, Tuscan).
-- v3: outline from closed splines (single / double), buildings along a spline (straight, follow or blend on curves),
--     rooms behind the windows and glowing ceilings for night views (IDs 14, 15).
-- Supported: 3ds Max 2016 - 2027 (any renderer: Corona, V-Ray, Arnold, Scanline)
-- Parametric building: style (modern, classic, Islamic / Arabic, Mediterranean) with simple ornaments,
-- plan shapes, floors, podium + tower, terraces (step back), taper, twist, penthouse, facade division,
-- ground floor (shop glass, arcade, arched arcade, pilotis), balconies and terraces with railings and balcony doors,
-- door styles, shading, mashrabiya styles, roofs (flat, terrace + pergola, green, gable, hip, shed), entrances.
-- Create: Create panel > Geometry > ITQAN Tools > ITQ Building (click in a viewport), or the ITQAN launcher.
-- Every value stays editable in the Modify panel. All sizes are in meters (any scene units).
-- Material IDs: 1 Walls, 2 Glass, 3 Frames/metal, 4 Slabs, 5 Accent, 6 Plinth, 7 Flat roof, 8 Roof tiles,
--               9 Louvers, 10 Mashrabiya, 11 Green roof, 12 Wood (doors, shutters, deck), 13 Ornament / trim,
--               14 Interior light (glowing ceilings), 15 Interior (room walls behind the windows)
-- v2: building styles + ornaments, terraces work as balconies, balcony / entrance door styles, closed glass
--     envelopes, arched arcades, mashrabiya styles, pergola controls, double-height entrance portal, UI that
--     enables only the settings that apply.

global ITQ_BuildingMaterial
global ITQ_NewBuilding
global ITQ_FloorsUIRef
global ITQ_SiteOpen, ITQ_BuildingInteriorOpen, ITQ_ExtrasOpen
-- shared scatter: instances of the picked models at the given world points (random pick, turn, size); tagged so they
-- can be cleared or redone. Used by the Building site; other ITQ tools can call it with their own points.
global ITQ_ScatterPlace, ITQ_ScatterClear
global ITQ_StreetWatch, ITQ_StreetPoke, ITQ_StreetSync, ITQ_StreetSrcChanged, ITQ_StreetSkip
global ITQ_Open
fn ITQ_ScatterClear tag =
(
	local o, dl = #()
	for o in objects where (getUserProp o "ITQ_Scatter") == tag do append dl o
	if dl.count > 0 then delete dl
	dl.count
)
fn ITQ_ScatterPlace srcs pts tag rotR scR =
(
	local p, o, src, k = 0, a, sc
	if srcs.count == 0 then return 0
	seed 7
	for p in pts do
	(
		src = srcs[random 1 srcs.count]
		if src == undefined or not (isValidNode src) then continue
		o = instance src
		a = random (-rotR) rotR; sc = 1.0 + (random (-scR) scR) / 100.0
		o.transform = (scaleMatrix [sc, sc, sc]) * (rotateZMatrix a) * (transMatrix p)
		setUserProp o "ITQ_Scatter" tag
		o.name = uniqueName (src.name + "_ITQ")
		k += 1
	)
	k
)

-- the lattice map read with gamma 1.0 (a mask, not a colour)
fn ITQ_LatticeTex f =
(
	local t = Bitmaptexture()
	if f != undefined then
	(
		try (t.filename = f) catch ()
		try (t.bitmap = openBitMap f gamma:1.0) catch ()
	)
	t
)
-- ids: material IDs to include (undefined = all 16); one sub-material per ID, named after the building part
fn ITQ_BuildingMaterial ids:undefined lightCol:1 lightMult:1.0 screenPat:1 style:1 sub:1 screenScale:1.2 =
(
	local mm, names, cols, lightC, mapDir, latFile, scrFile, usr, i, k, m, bm, px, x, y, cx, cy, inside
	names = #("Walls", "Glass", "Frames", "Slabs", "Accent", "Plinth", "Roof", "RoofTiles", "Louvers", "Mashrabiya", "GreenRoof", "Wood", "Ornament", "InteriorLight", "Interior", "Screen")
	cols = #((color 233 228 218), (color 91 122 145), (color 70 74 80), (color 217 212 203), (color 138 111 77), (color 185 173 155), (color 190 184 174), (color 154 74 53), (color 95 102 112), (color 120 86 56), (color 111 143 78), (color 110 72 44), (color 242 236 222), (color 40 36 30), (color 118 108 96), (color 226 222 214))
	-- colours of the newer styles (walls, slabs, accent, roof, roof tiles, wood)
	if style == 7 then (cols[1] = color 152 150 144; cols[4] = color 140 138 132; cols[6] = color 128 126 120; cols[7] = color 150 148 142)
	if style == 8 then (cols[1] = color 232 234 236; cols[3] = color 190 196 202; cols[5] = color 196 58 44; cols[9] = color 200 204 208)
	if style == 9 then (cols[1] = color 246 246 244; cols[4] = color 240 240 238; cols[5] = color 210 214 220)
	if style == 10 then (cols[1] = color 236 230 214; cols[7] = color 72 74 78; cols[8] = color 62 64 68; cols[12] = color 92 64 42; cols[10] = color 100 70 46; cols[6] = color 120 116 108)
	if style == 11 then (cols[1] = color 176 58 46; cols[5] = color 200 160 60; cols[7] = color 196 120 40; cols[8] = color 196 120 40; cols[12] = color 140 38 30; cols[13] = color 214 176 80)
	if style == 12 then (cols[1] = color 222 210 188; cols[7] = color 165 135 90; cols[8] = color 165 135 90; cols[12] = color 130 86 50; cols[10] = color 130 86 50; cols[9] = color 130 86 50)
	if style == 13 then (cols[1] = (if sub == 2 then (color 240 240 238) else (color 38 38 38)); cols[7] = color 45 45 45; cols[8] = color 45 45 45; cols[12] = color 196 160 118; cols[3] = color 30 30 30)
	lightC = if lightCol == 2 then (color 255 244 228) else if lightCol == 3 then (color 220 235 255) else (color 255 196 128)
	-- maps folder next to the scripts (any missing path is skipped, never an error)
	usr = try (getDir #userScripts) catch (undefined)
	if usr == undefined then usr = try (getDir #scripts) catch ("")
	mapDir = usr + "\\ITQAN\\maps\\"
	latFile = mapDir + "ITQ_Mashrabiya.png"
	scrFile = mapDir + "ITQ_Voronoi.png"
	if screenPat == 2 then scrFile = mapDir + "ITQ_Weave.png"
	if screenPat == 3 then scrFile = mapDir + "ITQ_Hex.png"
	if ids == undefined then ids = #(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16)
	mm = Multimaterial numsubs:ids.count name:"ITQ_Building"
	try (makeDir mapDir all:true) catch ()
	-- lattice opacity map for the mashrabiya (white = solid, black = hole); pure 0 / 255 so no gamma can turn it grey.
	-- an older file whose white is grey (the lattice rendered partly see-through) is made again
	if doesFileExist latFile then
	(
		try
		(
			local chk = openBitMap latFile gamma:1.0
			local px0 = (getPixels chk [0, 0] 1)[1]
			close chk
			if px0.r < 250 then deleteFile latFile
		) catch ()
	)
	if not (doesFileExist latFile) then
	(
		try
		(
			bm = try (bitmap 256 256 color:white filename:latFile gamma:1.0) catch (bitmap 256 256 color:white filename:latFile)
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
	for k = 1 to ids.count do
	(
		i = ids[k]
		m = try (PhysicalMaterial name:("ITQ_" + names[i])) catch (undefined)
		if m != undefined then
		(
			m.base_color = cols[i]
			m.roughness = 0.6
			if i == 2 then (m.roughness = 0.0; m.metalness = 0.1; m.transparency = 0.85; m.trans_color = cols[i])
			if i == 3 or i == 9 then (m.metalness = 0.8; m.roughness = 0.35)
			if i == 10 and (doesFileExist latFile) then try (m.cutout_map = ITQ_LatticeTex latFile; m.cutout_map.coords.realWorldScale = false) catch ()
			if i == 14 then try (m.emission = 1.0; m.emit_color = lightC; m.emit_luminance = 350.0 * lightMult) catch ()
			if i == 15 then m.roughness = 0.9
			-- raw concrete (brutalist): matte
			if style == 7 and (i == 1 or i == 4 or i == 6) then m.roughness = 0.9
			-- perforated screen: the pattern tiles every 2 m
			if i == 16 and (doesFileExist scrFile) then try (m.cutout_map = ITQ_LatticeTex scrFile; m.cutout_map.coords.realWorldScale = false; m.cutout_map.coords.U_Tiling = 1.0 / (amax #(0.2, screenScale)); m.cutout_map.coords.V_Tiling = 1.0 / (amax #(0.2, screenScale)); m.metalness = 0.6; m.roughness = 0.4) catch ()
		)
		else
		(
			-- 3ds Max 2016: Standard material
			m = StandardMaterial name:("ITQ_" + names[i]) diffuse:cols[i]
			if i == 2 then m.opacity = 20
			if i == 10 and (doesFileExist latFile) then try (m.opacityMap = ITQ_LatticeTex latFile) catch ()
			if i == 14 then (m.diffuse = lightC; m.selfIllumAmount = 100)
			if i == 16 and (doesFileExist scrFile) then try (m.opacityMap = ITQ_LatticeTex scrFile; m.opacityMap.coords.U_Tiling = 1.0 / (amax #(0.2, screenScale)); m.opacityMap.coords.V_Tiling = 1.0 / (amax #(0.2, screenScale))) catch ()
		)
		mm.materialIDList[k] = i
		mm.materialList[k] = m
		mm.names[k] = names[i]
	)
	mm
)

-- street mode: a moved / edited spline (or a moved street object) rebuilds the street at once
fn ITQ_StreetPoke s = (local b; for b in objects where classOf b == ITQ_Building and (try (b.bStrOn and (b.bStrNode == s or b == s)) catch (false)) do b.bStrTick += 1)
-- the street takes every setting of its original building (not its own street / placement settings)
global ITQ_StreetSkip = #("bstron", "bstrnode", "bstrside", "bstrdist", "bstrgap", "bstrmargin", "bstrawayl", "bstrawayr", "bstrmode", "bstrblend", "bstrthr", "bstrfl", "bstrwv", "bstrdv", "bstrfac", "bstrsty", "bstrseed", "bstrtick", "bstrlod", "bstrshowdet", "bstrsrc", "bintfl")
fn ITQ_StreetSync b =
(
	local src, nm, v, n = 0
	if b == undefined or not (isValidNode b) then return 0
	src = try (b.bStrSrc) catch (undefined)
	if src == undefined or not (isValidNode src) or src == b then return 0
	for nm in (getPropNames src) where (findItem ITQ_StreetSkip (toLower (nm as string))) == 0 do
	(
		v = try (getProperty src nm) catch (undefined)
		if v != undefined then try (if (getProperty b nm) != v then (setProperty b nm v; n += 1)) catch ()
	)
	try (if b.material != src.material then b.material = src.material) catch ()
	n
)
fn ITQ_StreetSrcChanged o = (local b; for b in objects where classOf b == ITQ_Building and (try (b.bStrOn and b.bStrSrc == o) catch (false)) do ITQ_StreetSync b)
fn ITQ_StreetWatch =
(
	local b, ws = #(), srcs = #()
	deleteAllChangeHandlers id:#ITQStreet
	for b in objects where classOf b == ITQ_Building and (try (b.bStrOn and b.bStrNode != undefined and isValidNode b.bStrNode) catch (false)) do
	(
		appendIfUnique ws b.bStrNode; appendIfUnique ws b
		if b.bStrSrc != undefined and isValidNode b.bStrSrc and b.bStrSrc != b then appendIfUnique srcs b.bStrSrc
	)
	if ws.count > 0 then
	(
		when geometry ws changes id:#ITQStreet o do ITQ_StreetPoke o
		when transform ws changes id:#ITQStreet o do ITQ_StreetPoke o
	)
	-- any change of the original building is copied to its streets
	if srcs.count > 0 then
	(
		when parameters srcs changes id:#ITQStreet o do ITQ_StreetSrcChanged o
	)
	ws.count
)
plugin simpleObject ITQ_Building
	name:"ITQ Building"
	classID:#(0x6b2e4d17, 0x3a9c5f81)
	category:"ITQAN Tools"
	version:4
(
	-- output arrays (meters, scaled to scene units at the end)
	local gV, gF, gI, gUV
	local gPlans, gFront, gEntT0, gEntT1, gArea, gGfa, gH, gM, gRoomD = 4.0
	-- gEnt: entrance type actually built (a double-height portal falls back to a canopy when the floors above turn)
	-- gGridM: facade grid starts this far from each corner (corner columns of arcades); gSG: smoothing group per face
	-- gSafe: 0 normal, 1 simplified (no small details, no courtyard / sign / entrance extras), 2 plain floor masses
	local gSafe = 0
	-- values of the floor being built (per-floor settings), set by loadFloor
	local vFacade, vBay, vWinW, vWinH, vSill, vSlitW, vReveal, vBand, vFrames, vTransom, vComp, vWinSplit, vFrH, vFrHead, vFrCrown, vFrBars, vFrJuliet, vFrShut, vBalcony, vBalSides, vBalDepth, vRail, vBalDoors, vDoorStyle, vDoorH, vShadeSides, vOverhang, vOverType, vLouvers, vVLouvers, vLouverD, vLouvAng, vVLouvAng, vFins, vFinSides, vFinEvery, vFinShape, vFinAng, vFinMat, vShadeMat, vMashSides, vMashStyle, vMashPat, vMashCover, vMashOut, vMashMargin, vInterior, vRoomD, vLights, vLitPct
	local gHt = #(), gLv = #()
	-- the open Floors rollout (its controls are not bound, so other rollouts ask it to show new values)
	local floorsUI = undefined
	-- the style of the part being built (main or second style when two are mixed)
	local vStyle = 1, vSub = 1, vReal = 1
	-- masses: floors of the mass being built, its placement (undefined = the whole plan), its number
	local gNF = 1, gMass = undefined, gMassI = 1
	-- footprint box of all masses (site) and the entrance point of the first mass
	local gBB = undefined, gEntPt = undefined, gGround = #(), gFront1 = undefined, gE0 = 0.0, gE1 = 0.0
		local gSideD = false, gInK = 1, gRadKeep = #(), gRadDry = false, gDecColK = 0, gDecFac = #(), gLite = false, gFastOv = false, gMW = undefined, gMD = undefined, gMPts = undefined, gMSty = undefined, gMFac = undefined, gPad = undefined, gDeck = undefined, gDeckZ = 0.0, gStairZ = undefined, gPathZ = undefined, gParkZ = undefined, gParkL = 0.0, gZOff = 0.0, gScTree = #(), gScPath = #(), gScLawn = #(), gScPool = #(), gPS = #(), gPN = #(), gPM = 0, gPV = 0, gPBM = undefined, gTile = #(), gProf = #(), gPatEdges = undefined, gRoofOcc = #(), gXE = #(), gCore = undefined, gCoreR = undefined, gCoreAll = #(), gOrgCut = 0.0, gOrgW = 0.0, gCurF = 0, gWarn = #(), gSigns = #(), gErr = "", gErrStack = "", gNoSkin = false, gEnt = 1, gGridM = 0.0, gSG = #(), gCurSG = 0, gDoorSegs = #(), gTerrDoor = #(), gTerrCh = #(), gDecSl = false, gDecSlA = #(), gDomeTop = 0.0, gRC = #(), gClipP = #(), gMs = #(), gMsF = #(), gScStr = #(), gMsC = 0, gFormG = false, gFormOn = false, gFormTilt = false, gCrtM = undefined, gSlabFR = #(), gStOv = 0, gRose = undefined, gCross = undefined, gOpF = #(), gOpS = #(), gSecP = #(), gElF = #(), gElS = #(), gPlanSp = #(), gFreeP = #(), gSpineK = 0, gDegen = 0, gVoidV = #(), gRoofFR = #(), gDomeIn = false, gCrtMn = 0.0, gAudRed = #(), gReg = #(), gCrtZ = 0.0, gRadNoCan = false, gSkinBase, gKeepV = #(), gPartyV = #(), gPartyF = #(), gRoof = 1, gSlotPair = #(), gJoints = #(), gBonds = #(), gFaceCap = 1500000, gHeavy = false, gElSlV = #(), gElCaps = #(), gMZ0 = 0.0, gMGH = undefined, gMFH = undefined, gMRoof = undefined, gMPitch = undefined, gMBay = undefined, gMWinW = undefined, gMWinH = undefined

	parameters pStyle rollout:rStyle
	(
		bApplyMode type:#integer ui:ddApplyMode default:1
		bApplySnap type:#string default:""
		bTypeParts type:#boolean ui:chkTypeParts default:true
		bStartReady type:#boolean ui:chkStartReady default:false
		bGenDone type:#boolean default:true
		bPatMethod type:#integer ui:ddPatMethod default:1
		bStyle type:#integer ui:ddStyle default:1
		bSub type:#integer ui:ddSub default:1
		bOrgAmp type:#float ui:spOrgAmp default:1.6
		bOrgWaves type:#integer ui:spOrgWaves default:3
		bOrgVar type:#float ui:spOrgVar default:60.0
		bOrgPlan type:#boolean ui:chkOrgPlan default:true
		bDecRot type:#float ui:spDecRot default:10.0
		bDecShift type:#float ui:spDecShift default:2.0
		bMix type:#boolean ui:chkMix default:true
		bOrgSoft type:#float ui:spOrgSoft default:60.0
		bOrgLobes type:#integer ui:spOrgLobes default:3
		bOrgLobeAmp type:#float ui:spOrgLobeAmp default:8.0
		bOrgBulge type:#float ui:spOrgBulge default:10.0
		bOrgVWaves type:#float ui:spOrgVW default:0.0
		bOrgVAmp type:#float ui:spOrgVA default:6.0
		bOrgLean type:#float ui:spOrgLean default:0.0
		bSkin type:#boolean ui:chkSkin default:false
		bSkinFac type:#integer ui:ddSkinFac default:2
		bSkinSub type:#integer ui:spSkinSub default:3
		bSkinFlare type:#float ui:spSkinFlare default:0.0
		bSkinCap type:#float ui:spSkinCap default:0.0
		bSkinRes type:#integer ui:spSkinRes default:64
		bSkinFinE type:#integer ui:spSkinFinE default:2
		-- second style: mixed in by details (%), lower / upper floors, front / other facades, or body / crown
		bMix2 type:#boolean ui:chkMix2 default:false
		bStyle2 type:#integer ui:ddStyle2 default:3
		bSub2 type:#integer ui:ddSub2 default:1
		bMixBy type:#integer ui:ddMixBy default:1
		bMixPct type:#float ui:spMixPct default:50.0
		bType type:#integer ui:ddType default:1
		-- shell roofs over the building: 1 none, 2 wave canopy, 3 sail shells, 4 vault from the ground
		bShellType type:#integer ui:ddShellType default:1
		bShellN type:#integer ui:spShellN default:3
		bShellAmp type:#float ui:spShellAmp default:2.0
		bShellOver type:#float ui:spShellOver default:2.5
		bShellWaves type:#integer ui:spShellWaves default:2
		bTreeCols type:#boolean ui:chkTreeCols default:false
		-- perforated screen in front of the facades (organic / neo-futurist / modern)
		bScreen type:#boolean ui:chkScreen default:false
		bScreenPat type:#integer ui:ddScreenPat default:1
		bScreenOut type:#float ui:spScreenOut default:0.6
		bScreenSides type:#integer ui:ddScreenSides default:1
		bScreenFrom type:#integer ui:spScreenFrom default:2
		-- screen pattern size (m), panels with frames, floor bands
		bScreenScale type:#float ui:spScreenScale default:1.2
		bScreenFrame type:#boolean ui:chkScreenFrame default:true
		bScreenPanel type:#float ui:spScreenPanel default:3.0
		bScreenBand type:#boolean ui:chkScreenBand default:true
		-- smooth mass: louvers per floor and their depth (skin facade 6)
		bSkinLouvN type:#integer ui:spSkinLouvN default:3
		bSkinDepth type:#float ui:spSkinDepth default:0.5
		-- floating slabs: every upper slab runs out past the facade (1 off, 2 even, 3 shifting, 4 drifting / turned, 5 waves)
		bFloatSlab type:#integer ui:ddFloatSlab default:1
		bFloatOut type:#float ui:spFloatOut default:1.5
		bFloatRail type:#boolean ui:chkFloatRail default:true
		-- faceted cladding: a folded, crystal-like skin of triangles over the facades (deconstructivist)
		bFacet type:#boolean ui:chkFacet default:false
		bFacetD type:#float ui:spFacetD default:0.8
		bFacetSz type:#float ui:spFacetSz default:3.0
		bFacetGlass type:#float ui:spFacetGlass default:20.0
		bFacetSides type:#integer ui:ddFacetSides default:1
		bFacetFrom type:#integer ui:spFacetFrom default:2
		-- free roof: size from (1 roof, 2 ground floor), extra overhang per side, shift, turn
		bShellSize type:#integer ui:ddShellSize default:1
		bShellXF type:#float ui:spShellXF default:0.0
		bShellXB type:#float ui:spShellXB default:0.0
		bShellXL type:#float ui:spShellXL default:0.0
		bShellXR type:#float ui:spShellXR default:0.0
		bShellDX type:#float ui:spShellDX default:0.0
		bShellDY type:#float ui:spShellDY default:0.0
		bShellRot type:#float ui:spShellRot default:0.0
		-- deconstructivist: what moves together: 1 every floor alone, 2 blocks of 2-5 floors (seed), 3.. blocks of 2 / 3 / 4 / 6
		bDecGroup type:#integer ui:ddDecGroup default:2
		-- deconstructivist intensity: 1 custom (the spinners), 2 controlled, 3 expressive, 4 experimental; contrast between blocks
		bDecLevel type:#integer ui:ddDecLevel default:3
		bDecContrast type:#boolean ui:chkDecContrast default:true
		-- the move changes every N floors (when "Moves as" is set to every N floors)
		bDecEvery type:#integer ui:spDecEvery default:2
		-- two floor ranges with their own rule: 1 straight, 2 hold (as the floor under the range), 3 reverse, 4 own amount (%)
		bDecX1On type:#boolean ui:chkDecX1 default:false
		bDecX1F type:#integer ui:spDecX1F default:4
		bDecX1T type:#integer ui:spDecX1T default:8
		bDecX1M type:#integer ui:ddDecX1M default:1
		bDecX1P type:#float ui:spDecX1P default:50.0
		bDecX2On type:#boolean ui:chkDecX2 default:false
		bDecX2F type:#integer ui:spDecX2F default:10
		bDecX2T type:#integer ui:spDecX2T default:12
		bDecX2M type:#integer ui:ddDecX2M default:3
		bDecX2P type:#float ui:spDecX2P default:100.0
	)
	parameters pRad rollout:rRad
	(
		-- deconstructivist type: 1 modern (blocks that turn / slide), 2 radical (the form first, floors cut from it)
		bDecType type:#integer default:1
		bRMove type:#boolean ui:chkRMove default:false
		bRConcept type:#integer ui:ddRConcept default:1
		bRBlocks type:#integer ui:spRBlocks default:0
		bRInt type:#integer ui:ddRInt default:2
		bRSeed type:#integer ui:spRSeed default:1
		bRSolid type:#float ui:spRSolid default:45.0
		bRSlots type:#boolean ui:chkRSlots default:true
		bRRoof type:#integer ui:ddRRoof default:1
		bRMat type:#integer ui:ddRMat default:1
		bRLed type:#boolean ui:chkRLed default:true
		bRStr type:#boolean ui:chkRStr default:false
		bRStrT type:#integer ui:ddRStrT default:1
		bRStrS type:#integer ui:ddRStrS default:1
		bRStrD type:#float ui:spRStrD default:0.35
		bRStrO type:#float ui:spRStrO default:2.0
		bRManual type:#boolean ui:chkRMan default:false
		bRBlade type:#boolean ui:chkRBlade default:false
		bRPat type:#integer ui:ddRPat default:1
		bRDisp type:#float ui:spRDisp default:0.2
		bRNodes type:#nodeTab tabSizeVariable:true
	)
	parameters pPlan rollout:rPlan
	(
		bShape type:#integer ui:ddShape default:1
		bW type:#float ui:spBW default:24.0
		bD type:#float ui:spBD default:16.0
		bWing type:#float ui:spWing default:7.0
		bSegs type:#integer ui:spSegs default:32
		bFreeSeed type:#integer ui:spFreeSeed default:1
		bPlanNodes type:#nodeTab tabSizeVariable:true
		-- the exact parts of a building study (one part a line: kind | key=value | ...), see studyParts
		bStudy type:#string ui:etStudy default:""
		bElevF type:#node
		bSecNode type:#node
		bOpenF type:#node
		bOpenS type:#node
		bSpCan type:#integer ui:ddSpCan default:1
		bSpCanW type:#float ui:spSpCanW default:8.0
		bSpCanD type:#float ui:spSpCanD default:3.5
		bSpExo type:#integer ui:ddSpExo default:1
		bSpExoS type:#float ui:spSpExoS default:4.0
		bSpExoO type:#float ui:spSpExoO default:0.6
		bSpRamp type:#boolean ui:chkSpRamp default:false
		bSpRampR type:#float ui:spSpRampR default:7.0
		bSpRampAt type:#integer ui:ddSpRampAt default:1
		bSpShell type:#integer ui:ddSpShell default:1
		bElevS type:#node
		bElevPlan type:#boolean ui:chkElPlan default:true
		bElevFloors type:#boolean ui:chkElFl default:true
		bFcParti type:#integer ui:ddFcParti default:1
		bFcSym type:#integer ui:ddFcSym default:1
		bFcPod type:#integer ui:ddFcPod default:1
		bFcCrown type:#integer ui:ddFcCrown default:1
		bFcCant type:#integer ui:ddFcCant default:1
		bFcCantD type:#float ui:spFcCantD default:3.0
		bFcWingH type:#float ui:spFcWingH default:0.0
		bFcMinW type:#float ui:spFcMinW default:6.5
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
		bSpline type:#node
		bSplineSeg type:#float ui:spSplSeg default:3.6
		bPts type:#point3Tab tabSizeVariable:true
		bRev type:#integer default:0
		bCourtD type:#float ui:spCourtD default:0.0
		bCrtTop type:#integer ui:ddCrtTop default:1
		bCrtDir type:#integer ui:ddCrtDir default:1
		bCrtSp type:#float ui:spCrtSp default:0.6
		bCrtE type:#integer ui:ddCrtE default:1
		bCrtCol type:#boolean ui:chkCrtCol default:true
		bCrtCS type:#integer ui:ddCrtCS default:1
		bCrtCD type:#float ui:spCrtCD default:0.45
		-- per-floor settings: one string per floor ("bWinW=40;bFacade=3;h=3.6"); a missing key = the building value
		bOv type:#stringTab tabSizeVariable:true
		bMirX type:#boolean ui:chkMirX default:false
		bMirY type:#boolean ui:chkMirY default:false
		bBasement type:#integer ui:spBasement default:0
		bBasementH type:#float ui:spBasementH default:3.2
		-- masses: 1 one mass, 2 split in two by a gap, 3 staggered blocks, 4 free blocks (turned)
		bMassMode type:#integer ui:ddMassMode default:1
		bMassN type:#integer ui:spMassN default:3
		bMassGap type:#float ui:spMassGap default:6.0
		bMassH2 type:#float ui:spMassH2 default:60.0
		bMassVar type:#float ui:spMassVar default:40.0
		bMassStag type:#float ui:spMassStag default:3.0
		bMassCross type:#float ui:spMassCross default:85.0
		bMassRot type:#float ui:spMassRot default:12.0
		bMassBridge type:#integer ui:spMassBridge default:0
	)
	parameters pXf rollout:rXform
	(
		-- every transform: floor range (to 0 = top floor), curve (1 even, 2 slow start, 3 slow end, 4 S) and what
		-- comes after the range (1 holds, 2 back at once, 3 back smoothly, 4 turns the other way)
		bTwF0 type:#integer ui:spTwF0 default:1
		bTwF1 type:#integer ui:spTwF1 default:0
		bTwCurve type:#integer ui:ddTwCurve default:1
		bTwAfter type:#integer ui:ddTwAfter default:1
		bTpF0 type:#integer ui:spTpF0 default:1
		bTpF1 type:#integer ui:spTpF1 default:0
		bTpCurve type:#integer ui:ddTpCurve default:1
		bTpAfter type:#integer ui:ddTpAfter default:1
		bLean type:#float ui:spLean default:0.0
		bLeanDir type:#float ui:spLeanDir default:90.0
		bLnF0 type:#integer ui:spLnF0 default:1
		bLnF1 type:#integer ui:spLnF1 default:0
		bLnCurve type:#integer ui:ddLnCurve default:1
		bLnAfter type:#integer ui:ddLnAfter default:1
		-- deconstructivist: largest overhang over the floor below (0 = no limit), turning point (1 middle, 2 one corner, 3 a corner per floor)
		bDecMax type:#float ui:spDecMax default:3.0
		bDecPivot type:#integer ui:ddDecPivot default:1
	)
	parameters pCols rollout:rCols
	(
		bComp type:#integer default:1
		bWinSplit type:#integer default:2
		bColShape type:#integer ui:ddCol default:1
		bBaseH type:#float ui:spBaseH default:0.0
		bBaseL type:#float ui:spBaseL default:150.0
		bBaseD type:#float ui:spBaseD default:150.0
		bBaseOut type:#float ui:spBaseOut default:0.05
		bCornerBase type:#boolean ui:chkCornerBase default:true
		bArch type:#integer ui:ddArch default:1
		-- modern frame: a deep projecting frame around part of the front facade, over several floors
		bFrameOn type:#boolean ui:chkFrameOn default:false
		bFrameBays type:#integer ui:spFrameBays default:2
		bFramePos type:#float ui:spFramePos default:50.0
		bFrameT type:#float ui:spFrameT default:0.45
		bFrameD type:#float ui:spFrameD default:0.7
		bFrameFrom type:#integer ui:spFrameFrom default:1
		bFrameMat type:#integer ui:ddFrameMat default:1
		bFramePanel type:#boolean ui:chkFramePanel default:true
		-- exposed structure (high-tech): steel columns out of the facade, bracing (1 X over two floors, 2 chevron, 3 none), roof masts
		bBrace type:#boolean ui:chkBrace default:false
		bBraceType type:#integer ui:ddBraceType default:1
		bBraceSides type:#integer ui:ddBraceSides default:1
		bBraceW type:#float ui:spBraceW default:7.2
		bBraceOut type:#float ui:spBraceOut default:0.8
		bBraceMast type:#boolean ui:chkBraceMast default:false
		-- facade frames: how many, on which facades, top / bottom thickness (0 = as the sides), what fills them
		bFrameN type:#integer ui:spFrameN default:1
		bFrameSides type:#integer ui:ddFrameSides default:1
		bFrameTT type:#float ui:spFrameTT default:0.0
		bFrameTB type:#float ui:spFrameTB default:0.0
		bFrameFill type:#integer ui:ddFrameFill default:1
	)
	parameters pGround rollout:rGround
	(
		bGround type:#integer ui:ddGround default:1
		bArcD type:#float ui:spArcD default:2.5
		bArcF type:#float ui:spArcF default:-1.0
		bArcB type:#float ui:spArcB default:-1.0
		bArcL type:#float ui:spArcL default:-1.0
		bArcR type:#float ui:spArcR default:-1.0
		bInType type:#integer ui:ddInType default:1
		bColStyle type:#integer default:1
		bColW type:#float ui:spColW default:0.5
		bEnt type:#integer ui:ddEnt default:1
		bEntDoor type:#integer ui:ddEntDoor default:1
		bEntPos type:#float ui:spEntPos default:50.0
		bEntW type:#float ui:spEntW default:4.0
		bEntH type:#float ui:spEntH default:2.8
		bEntCan type:#float ui:spEntCan default:2.5
		bEntRec type:#float ui:spEntRec default:1.5
		bCanMount type:#integer ui:ddCanMount default:1
		bPorCols type:#integer ui:spPorCols default:2
		bShutOpen type:#float ui:spShutOpen default:35.0
		bShutType type:#integer ui:ddShutType default:1
		bShutBox type:#boolean ui:chkShutBox default:true
		bGarageN type:#integer ui:spGarageN default:0
		bGarageW type:#float ui:spGarageW default:3.0
		bTwinLay type:#integer ui:ddTwinLay default:1
		bGarageH type:#float ui:spGarageH default:2.6
		bEntSide type:#integer ui:ddEntSide default:1
		bPedType type:#integer ui:ddPed default:1
		bPorH type:#integer ui:ddPorH default:1
		bCarport type:#boolean ui:chkCarport default:false
		bCarportW type:#float ui:spCarW default:6.0
		bCarportD type:#float ui:spCarD default:6.0
		bCarportSide type:#integer ui:ddCarSide default:1
		bCarportCol type:#boolean ui:chkCarCol default:true
		bSoffit type:#boolean ui:chkSoffit default:false
		bLedN type:#integer ui:spLedN default:0
	)
	parameters pLight rollout:rFloors
	(
		bInterior type:#boolean default:true
		bRoomD type:#float default:4.0
		bRoomIn type:#float ui:spRoomIn default:0.3
		bLights type:#boolean default:false
		bLitPct type:#float default:65.0
		bLightCol type:#integer ui:ddLightCol default:1
		bLightMult type:#float ui:spLightMult default:1.0
	)
	parameters pFac rollout:rFloors
	(
		bFacade type:#integer default:1
		bBay type:#float default:3.6
		bWinW type:#float default:55.0
		bWinH type:#float default:1.8
		bSill type:#float default:0.9
		bSlitW type:#float default:0.7
		bReveal type:#float default:0.15
		bWallT type:#float ui:spWallT default:0.25
		bBand type:#float default:0.0
		bFrames type:#float default:0.0
		bTransom type:#boolean default:true
		bSeed type:#integer ui:spSeed default:7
		bFast type:#boolean ui:chkFast default:false
		bFrHead type:#integer default:2
		bFrCrown type:#integer default:2
		bFrJuliet type:#boolean default:true
		bFrShut type:#boolean default:false
		bFrBars type:#boolean default:true
		bFrH type:#float default:85.0
	)
	parameters pExt rollout:rFloors
	(
		bBalcony type:#integer default:1
		bBalSides type:#integer default:2
		bBalDepth type:#float default:1.5
		bRailMin type:#float ui:spRailMin default:1.0
		bBalMinL type:#float ui:spBalMinL default:2.4
		bRail type:#integer default:1
		bBalDoors type:#boolean default:true
		bDoorStyle type:#integer default:1
		bDoorH type:#float default:2.4
		bShadeSides type:#integer default:1
		bOverhang type:#float default:0.0
		bLouvers type:#integer default:0
		bVLouvers type:#integer default:0
		bLouverD type:#float default:0.25
		bFins type:#float default:0.0
		bFinSides type:#integer default:1
		bFinEvery type:#integer default:1
		bMashSides type:#integer default:1
		bMashStyle type:#integer default:1
		bMashCover type:#float default:50.0
		bMashOut type:#float default:0.15
		bMashMargin type:#float default:0.1
		bMashPat type:#integer default:1
		bFinMat type:#integer default:1
		-- roofs where the floor above steps back: 1 terraces (only real ones: long and deep enough), 2 plain roof
		bTerrMode type:#integer ui:ddTerrMode default:1
		-- terraces: smallest length and depth, railing (1 = as the balconies), its height, doors and the free floor beside them, planters
		bTerrMinL type:#float ui:spTerrMinL default:4.5
		bTerrMinD type:#float ui:spTerrMinD default:1.5
		bTerrMinA type:#float ui:spTerrMinA default:6.0
		bTerrRail type:#integer ui:ddTerrRail default:1
		bTerrRailH type:#float ui:spTerrRailH default:1.1
		bTerrDoors type:#boolean ui:chkTerrDoors default:true
		bTerrDoorFree type:#float ui:spTerrDoorFree default:1.5
		bTerrPlant type:#boolean ui:chkTerrPlant default:false
	)
	parameters pPat rollout:rPat
	(
		-- pattern system (skin facade mode 11 and the screen): 1 division grid, 2 fill rule, 3 black & white picture,
		-- 4 material per element; plus a drawn vertical section and a spline tile for the openings
		bPatGrid type:#integer ui:ddPatGrid default:1
		bPatW type:#float ui:spPatW default:1.5
		bPatRows type:#integer ui:spPatRows default:2
		bPatFill type:#integer ui:ddPatFill default:2
		bPatRatio type:#float ui:spPatRatio default:50.0
		bPatG0 type:#float ui:spPatG0 default:20.0
		bPatG1 type:#float ui:spPatG1 default:80.0
		bPatShape type:#integer ui:ddPatShape default:1
		bPatTile type:#node
		bPatImg type:#string default:""
		bPatImgUse type:#integer ui:ddPatImgUse default:1
		bPatDepth type:#float ui:spPatDepth default:0.0
		bPatKin type:#float ui:spPatKin default:0.0
		bPatFrame type:#float ui:spPatFrame default:0.04
		bPatMatF type:#integer ui:ddPatMatF default:2
		bPatMatS type:#integer ui:ddPatMatS default:1
		bPatGlass type:#boolean ui:chkPatGlass default:true
		bProfNode type:#node
		bScreenTo type:#integer ui:spScreenTo default:0
		bScreenGeo type:#integer ui:ddScreenGeo default:1
	)
	parameters pRoof rollout:rRoof
	(
		bRoof type:#integer ui:ddRoof default:1
		bParapet type:#float ui:spPar default:1.1
		bPitch type:#float ui:spPitch default:25.0
		bEave type:#float ui:spEave default:0.6
		bCore type:#boolean ui:chkCore default:true
		bPergCover type:#float ui:spPergW default:60.0
		bPergDepth type:#float ui:spPergD default:50.0
		bPergH type:#float ui:spPergH default:2.8
		bPergGap type:#float ui:spPergGap default:0.6
		bPergStyle type:#integer ui:ddPergSt default:1
		bPergPos type:#integer ui:ddPergPos default:1
		bDeck type:#boolean ui:chkDeck default:true
		-- roof generator (gable / hip / hip + gable): tiers, upturned eaves, thickness (thatch), ridge position, ridge ends, chimneys
		bRoofTiers type:#integer ui:spRoofTiers default:1
		bRoofCurve type:#float ui:spRoofCurve default:0.0
		bRoofThick type:#float ui:spRoofThick default:0.15
		bRoofAsym type:#float ui:spRoofAsym default:50.0
		bRidgeEnds type:#boolean ui:chkRidgeEnds default:false
		bChimney type:#integer ui:spChimney default:0
	)
	parameters pStair rollout:rStairs
	(
		-- extra entrances "side,pos %,width,kind;..." (side 1 front 2 back 3 right 4 left; kind 1 main 2 service 3 garage 4 shop)
		bXEnt type:#string default:""
		bStepType type:#integer ui:ddStepType default:1
		bRamp type:#boolean ui:chkRamp default:false
		bRiser type:#float ui:spRiser default:0.16
		bGoing type:#float ui:spGoing default:0.3
		bStIn type:#integer ui:ddStIn default:2
		bStW type:#float ui:spStW default:1.2
		bStDiv type:#integer ui:ddStDiv default:1
		bStGap type:#float ui:spStGap default:0.3
		bStRail type:#integer ui:ddStRail default:1
		bStPos type:#integer ui:ddStPos default:6
		bStX type:#float ui:spStX default:85.0
		bStY type:#float ui:spStY default:85.0
		bStTurn type:#boolean ui:chkStTurn default:false
		bStLobby type:#float ui:spStLobby default:5.0
		bLifts type:#integer ui:spLifts default:1
		bLiftPan type:#integer ui:ddLiftPan default:1
		bFire type:#integer ui:ddFire default:1
	)
	parameters pShade rollout:rShade
	(
		bCanStyle type:#integer ui:ddCanStyle default:1
		bCanT type:#float ui:spCanT default:0.25
		bOverType type:#integer default:1
		bLouvAng type:#float default:0.0
		bVLouvAng type:#float default:0.0
		bFinShape type:#integer default:1
		bFinAng type:#float default:30.0
		bShadeMat type:#integer default:1
		bCanPos type:#integer ui:ddCanPos default:1
		bCanH type:#float ui:spCanH default:0.0
		bCanW type:#float ui:spCanW default:100.0
		bCanDep type:#float ui:spCanDep default:0.0
	)
	parameters pSign
	(
		bSign type:#boolean default:false
		bSignText type:#string default:"ITQAN"
		bSignPos type:#integer default:1
		bSignStyle type:#integer default:1
		bSignW type:#float default:80.0
		bSignH type:#float default:0.8
		bSignFont type:#string default:"Arial"
		bSignDepth type:#float default:0.05
		-- inscription band under the top of the front facade (Arabic or any text, any installed font)
		bInscr type:#boolean default:false
		bInscrText type:#string default:""
		bInscrFont type:#string default:"Arial"
		bInscrH type:#float default:0.7
		bInscrW type:#float default:70.0
	)
	parameters pRel
	(
		bDomeOn type:#boolean default:false
		bDomeN type:#integer default:1
		bDomeD type:#float default:0.0
		bDomeShape type:#integer default:1
		bDomeGold type:#boolean default:false
		bDrumH type:#float default:1.5
		bDrumWin type:#integer default:12
		bDome2N type:#integer default:0
		bDome2Pct type:#float default:35.0
		bDome2Pos type:#integer default:1
		bMinN type:#integer default:0
		bMinH type:#float default:0.0
		bMinStyle type:#integer default:1
		bMinBal type:#integer default:2
		bMinPos type:#integer default:1
		bMinOff type:#float default:1.0
		bBellN type:#integer default:0
		bBellH type:#float default:0.0
		bBellSpire type:#integer default:1
		bBellPos type:#integer default:1
		bFinial type:#integer default:1
		-- free placement: minarets / bells on the ground (1), on the roof (2) or at X, Y from the middle (3)
		bMinPlace type:#integer default:1
		bMinX type:#float default:0.0
		bMinY type:#float default:-10.0
		bMinTop type:#integer default:1
		bMinOrn type:#boolean default:false
		bBellPlace type:#integer default:1
		bBellX type:#float default:0.0
		bBellY type:#float default:-10.0
		-- domes: shift of the row on the roof and its direction (1 long side, 2 X, 3 Y)
		bDomeDX type:#float default:0.0
		bDomeDY type:#float default:0.0
		bDomeAlong type:#integer default:1
		bDomeCrown type:#boolean default:false
		bDomeOpen type:#boolean default:true
		bDomeBase type:#integer default:1
		-- mosque: the qibla wall (1 back, 2 front, 3 left, 4 right) stays straight and closed, with the mihrab out of it
		bQibla type:#integer default:1
		bMihrab type:#boolean default:true
	)
	parameters pSite
	(
		bSite type:#boolean default:false
		bSiteM type:#float default:5.0
		bSiteFront type:#float default:8.0
		bPool type:#boolean default:false
		bPoolL type:#float default:10.0
		bPoolW type:#float default:4.0
		bPoolPos type:#integer default:1
		bFence type:#integer default:2
		bFenceH type:#float default:1.8
		bGateW type:#float default:3.0
		bTrees type:#integer default:8
		bTreeH type:#float default:6.0
		-- sloping ground: grade %, direction (1 rises to the back, 2 to the front, 3 right, 4 left), 1 base wall / 2 stilts
		bSlope type:#float default:0.0
		bSlopeDir type:#integer default:1
		bSlopeMode type:#integer default:1
		-- floors that carry an ITQ Interior (written by the Interior tool, e.g. ",2,3,"): the building leaves their inside empty
		bIntFl type:#string default:""
		-- slope: flat pad round the building (m), building level (1 high side, 2 middle, 3 low side), terraces
		bPad type:#float default:2.0
		bSlopeLvl type:#integer default:1
		bTerr type:#boolean default:true
		bTerrH type:#float default:1.2
		bTerrN type:#integer default:2
		bTerrW type:#float default:3.0
		-- plot: a closed spline (any shape) instead of the rectangle
		bPlotNode type:#node
		-- fence per side (1 = as the main fence, 2 none, 3 solid, 4 low wall + bars, 5 hedge) and height (0 = main)
		bFenceTF type:#integer default:1
		bFenceTB type:#integer default:1
		bFenceTL type:#integer default:1
		bFenceTR type:#integer default:1
		bFenceHF type:#float default:0.0
		bFenceHB type:#float default:0.0
		bFenceHL type:#float default:0.0
		bFenceHR type:#float default:0.0
		bGate2 type:#integer default:1
		-- pool: shape (1 rectangle, 2 rounded, 3 oval, 4 L, 5 kidney), shift and turn
		bPoolShape type:#integer default:1
		bPoolX type:#float default:0.0
		bPoolY type:#float default:0.0
		bPoolRot type:#float default:0.0
		bSeats type:#boolean default:false
		bSiteLights type:#boolean default:false
		bPark type:#integer default:0
		-- models: scattered as instances (scene objects) at the spots the site gives
		bTreeModel type:#boolean default:false
		bScatNodes type:#nodeTab tabSizeVariable:true
		bScatWhere type:#integer default:1
		bScatN type:#integer default:20
		bScatRot type:#float default:180.0
		bScatSc type:#float default:15.0
	)
	parameters pInt
	(
		bIntProg type:#integer default:1
		bIntF0 type:#integer default:1
		bIntF1 type:#integer default:0
		bIntLobby type:#boolean default:true
	)
	parameters pStreet
	(
		-- street: this building repeated along a spline as ONE live object (like Array): every change updates it
		bStrOn type:#boolean default:false
		bStrNode type:#node
		bStrSide type:#integer default:3
		bStrDist type:#float default:6.0
		bStrGap type:#float default:3.0
		bStrMargin type:#float default:2.0
		bStrAwayL type:#boolean default:false
		bStrAwayR type:#boolean default:false
		bStrMode type:#integer default:1
		bStrBlend type:#float default:50.0
		bStrThr type:#float default:4.0
		bStrFl type:#integer default:2
		bStrWv type:#float default:15.0
		bStrDv type:#float default:10.0
		bStrFac type:#boolean default:false
		bStrSty type:#boolean default:false
		bStrSeed type:#integer default:1
		bStrTick type:#integer default:0
		-- street detail: 1 exterior (exactly as the original outside; nothing inside), 2 light (also no small details), 3 full
		bStrLOD type:#integer default:1
		-- the detail rollouts are folded away on a street object until this is ticked
		bStrShowDet type:#boolean default:false
		-- the original building: the street copies all its settings (any change there shows here)
		bStrSrc type:#node
	)

	/* ================= sub-styles ================= */
	-- Modern: 1 minimal, 2 organic, 3 deconstructivist, 4 parametric
	-- Classic: 1 classic, 2 neo-classic, 3 art deco | Islamic: 1 traditional, 2 Najdi, 3 Andalusian, 4 Hejazi
	-- Mediterranean: 1 Spanish, 2 Greek, 3 Tuscan
	fn isOrg = vStyle == 1 and vSub == 2
	fn isDec = vStyle == 1 and vSub == 3
	fn isPar = vStyle == 1 and vSub == 4
	fn clsFull = (vStyle == 2 and vSub == 1) or vStyle == 5
	fn isCls = vStyle == 2 or vStyle == 5
	fn isEgy = vStyle == 6
	-- the roof pitch (a part of a building study may have its own)
	fn pitchV = if gMPitch != undefined then gMPitch else bPitch
	fn isDeco = vStyle == 2 and vSub == 3
	-- ground floor kinds: shop fronts (glass) and walls (same as upper / solid / French windows)
	fn shopG = bGround == 1 or bGround == 7
	fn wallG = bGround == 2 or bGround == 6 or bGround == 8
	-- repeatable pseudo-random number in [-1, 1] for floor k (does not disturb the main random sequence)
	fn prnd k =
	(
		local v = (sin (k * 127.1 + bSeed * 311.7)) * 43758.5453
		(v - (floor v)) * 2.0 - 1.0
	)
	-- arch shape for "arched" openings: 1 none, 2 round, 3 pointed
	fn archKind =
	(
		if bArch > 1 then bArch
		else if vStyle == 3 then (if vSub == 2 then 1 else if vSub == 3 then 4 else 3)
		else if vStyle == 4 then (if vSub == 2 then 1 else 2)
		else if vStyle == 6 then 1
		else 2
	)

	/* ================= geometry helpers ================= */
	-- point-list helpers written as plain loops. A "for ... collect" that reads a local of the function around it
	-- can hit a MAXScript bug ("Bad free thunk local member index when accessing local"), so the geometry code
	-- never uses "collect" with outside values; it calls these instead.
	fn colX pts = (local o = #(), p; for p in pts do append o p.x; o)
	fn colY pts = (local o = #(), p; for p in pts do append o p.y; o)
	fn ptsXY pts sx sy dx dy = (local o = #(), p; for p in pts do append o [p.x * sx + dx, p.y * sy + dy, 0]; o)
	fn ptsZ pts z = (local o = #(), p; for p in pts do append o [p.x, p.y, z]; o)
	fn ringsXY rs sx sy dx dy = (local o = #(), r; for r in rs do append o (ptsXY r sx sy dx dy); o)
	fn revPts pts = (local o = #(), i; for i = pts.count to 1 by -1 do append o pts[i]; o)
	fn ptsTm pts tm = (local o = #(), p, v; for p in pts do (v = (p * tm) / gM; append o [v.x, v.y, 0]); o)
	fn crownProf cd ch th =
	(
		local o = #(), q
		for q = 0 to 8 do append o [cd * q / 8.0, ch + 0.5 * (cos (q * 11.25)), 0]
		for q = 8 to 0 by -1 do append o [cd * q / 8.0, ch + 0.5 * (cos (q * 11.25)) - th, 0]
		o
	)
	fn addQuad0 p1 p2 p3 p4 uv1 uv2 uv3 uv4 mid want =
	(
		-- keep the face normal pointing to "want"
		local n = cross (p2 - p1) (p3 - p1)
		local base = gV.count
		if (dot n want) < 0 then (local t = p2; p2 = p4; p4 = t; t = uv2; uv2 = uv4; uv4 = t)
		append gV (p1 * gM); append gV (p2 * gM); append gV (p3 * gM); append gV (p4 * gM)
		append gUV uv1; append gUV uv2; append gUV uv3; append gUV uv4
		append gF [base + 1, base + 2, base + 3]; append gI mid; append gSG gCurSG
		append gF [base + 1, base + 3, base + 4]; append gI mid; append gSG gCurSG
		-- the size guard: a building past the limit stops here and is made again light (see buildMesh)
		if gF.count > gFaceCap then (gHeavy = true; throw "ITQ_TOO_HEAVY")
	)
	fn addTri0 p1 p2 p3 uv1 uv2 uv3 mid want =
	(
		local n = cross (p2 - p1) (p3 - p1)
		local base = gV.count
		if (dot n want) < 0 then (local t = p2; p2 = p3; p3 = t; t = uv2; uv2 = uv3; uv3 = t)
		append gV (p1 * gM); append gV (p2 * gM); append gV (p3 * gM)
		append gUV uv1; append gUV uv2; append gUV uv3
		append gF [base + 1, base + 2, base + 3]; append gI mid; append gSG gCurSG
		if gF.count > gFaceCap then (gHeavy = true; throw "ITQ_TOO_HEAVY")
	)
	-- ===== bodies that meet without running into each other (a boolean made while building) =====
	-- While gClipP holds the volumes of other bodies (convex: a list of planes #(normal, distance)), every face
	-- that is made is cut by them: the parts inside another body are left out. So two bodies of the form can cross
	-- each other (the design) and nothing of one is ever inside the other (no wall, roof, rail or frame inside).
	-- the part of polygon poly (points #(pos, uv)) on one side of a plane (keepIn: the side inside the body)
	fn clipHalf poly n d keepIn =
	(
		local out = #(), k, a, b, da, db, ia, ib, t, cnt = poly.count
		for k = 1 to cnt do
		(
			a = poly[k]; b = poly[if k == cnt then 1 else k + 1]
			da = (dot n a[1]) - d; db = (dot n b[1]) - d
			ia = if keepIn then da <= 0.0 else da >= 0.0
			ib = if keepIn then db <= 0.0 else db >= 0.0
			if ia then append out a
			if ia != ib then
			(
				t = da / (da - db)
				append out #(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)
			)
		)
		out
	)
	-- polygon minus one convex volume: the pieces outside it
	fn clipMinusVol poly vol =
	(
		local out = #(), rest = poly, pl, q, allOut, v, isOut = false, done = false
		-- quick test: wholly outside one plane -> untouched
		for pl in vol while not isOut do
		(
			allOut = true
			for v in poly while allOut do if (dot pl[1] v[1]) - pl[2] < 0.0 then allOut = false
			if allOut then isOut = true
		)
		if isOut then out = #(poly)
		else
		(
			for pl in vol while not done do
			(
				q = clipHalf rest pl[1] pl[2] false
				if q.count >= 3 then append out q
				rest = clipHalf rest pl[1] pl[2] true
				if rest.count < 3 then done = true
			)
		)
		out
	)
	fn clipEmit poly mid want =
	(
		local k
		for k = 2 to poly.count - 1 do
			if (length (cross (poly[k][1] - poly[1][1]) (poly[k + 1][1] - poly[1][1]))) > 1e-6 then
				addTri0 poly[1][1] poly[k][1] poly[k + 1][1] poly[1][2] poly[k][2] poly[k + 1][2] mid want
	)
	-- the part of a polygon inside one convex volume
	fn clipInVol poly vol =
	(
		local q = poly, pl
		for pl in vol while q.count >= 3 do q = clipHalf q pl[1] pl[2] true
		q
	)
	-- While gKeepV holds the volumes of the bodies, only the parts inside one of them are kept (the floor slabs of a
	-- form never stand out of its faces); each body adds only what the ones before it do not hold (no double faces)
	fn keepUnion polys =
	(
		local out = #(), k, j, q, parts, np, pp
		for q in polys do for k = 1 to gKeepV.count do
		(
			parts = #(clipInVol q gKeepV[k])
			if parts[1].count < 3 then parts = #()
			for j = 1 to k - 1 while parts.count > 0 do
			(
				np = #()
				for pp in parts do join np (clipMinusVol pp gKeepV[j])
				parts = np
			)
			join out parts
		)
		out
	)
	fn clipTri p1 p2 p3 uv1 uv2 uv3 mid want =
	(
		local polys = #(#(#(p1, uv1), #(p2, uv2), #(p3, uv3))), vol, np, q
		if gKeepV.count > 0 then polys = keepUnion polys
		for vol in gClipP while polys.count > 0 do
		(
			np = #()
			for q in polys do join np (clipMinusVol q vol)
			polys = np
		)
		for q in polys do clipEmit q mid want
		true
	)
	fn addTri p1 p2 p3 uv1 uv2 uv3 mid want =
	(
		if gClipP.count == 0 and gKeepV.count == 0 then addTri0 p1 p2 p3 uv1 uv2 uv3 mid want
		else clipTri p1 p2 p3 uv1 uv2 uv3 mid want
	)
	fn addQuad p1 p2 p3 p4 uv1 uv2 uv3 uv4 mid want =
	(
		if gClipP.count == 0 and gKeepV.count == 0 then addQuad0 p1 p2 p3 p4 uv1 uv2 uv3 uv4 mid want
		else (clipTri p1 p2 p3 uv1 uv2 uv3 mid want; clipTri p1 p3 p4 uv1 uv3 uv4 mid want)
	)
	-- point on a facade edge: t along the edge, z height, o out of the facade (+ = outside)
	fn ept eg t z o = eg[1] + eg[2] * t + eg[3] * o + [0, 0, z]
	-- round fin: 16 points of a circle of radius rT touching the facade at tF
	fn finCirc eg tF rT = (local o = #(), q; for q = 0 to 15 do append o (ept eg (tF + rT * (cos (q * 22.5))) 0 (rT + rT * (sin (q * 22.5)))); o)
	-- box aligned to a facade edge
	-- corners: a box that goes into the wall and runs to the end of a facade at an outside corner stops short by its
	-- own depth there; the box of the next facade (which starts at the corner) closes it. So no two faces ever lie on
	-- top of each other (no black flicker lines along corners) and every box keeps all six faces (nothing open).
	fn ebox mid eg t0 t1 z0 z1 o0 o1 =
	(
		-- corners that are not square (triangle, spline, turned floors): both boxes are cut on the bisector (mitre),
		-- so nothing runs through the neighbouring facade and the two pieces meet exactly
		local mS = 0.0, mE = 0.0, du, dn, tS0, tS1, tE0, tE1
		if eg.count >= 12 and eg[8] and t1 > eg[4] - 0.002 then
		(
			du = dot eg[11] eg[2]; dn = dot eg[11] eg[3]
			if (abs du) < 0.995 and (abs du) > 0.01 then mE = du / (amax #(0.15, 1.0 + dn))
		)
		if eg.count >= 12 and eg[7] and t0 < 0.002 then
		(
			du = dot eg[12] eg[2]; dn = dot eg[12] eg[3]
			if (abs du) < 0.995 and (abs du) > 0.01 then mS = du / (amax #(0.15, 1.0 + dn))
		)
		if mE == 0.0 and o0 < -0.005 and eg.count >= 9 and eg[9] and t1 > eg[4] - 0.002 and (t1 - t0) > (-o0) + 0.01 then t1 = eg[4] + o0
		tS0 = t0 + o0 * mS; tS1 = t0 + o1 * mS; tE0 = t1 + o0 * mE; tE1 = t1 + o1 * mE
		if (amin #(tE0 - tS0, tE1 - tS1)) > 0.001 and (z1 - z0) > 0.001 and (o1 - o0) > 0.0005 then
		(
			local a = eg[1], u = eg[2], n = eg[3], up = [0, 0, 1]
			local P = #()
			for tt in #(1, 2) do for oo in #(o0, o1) do for zz in #(z0, z1) do append P (a + u * (if tt == 1 then (if oo == o0 then tS0 else tS1) else (if oo == o0 then tE0 else tE1)) + n * oo + [0, 0, zz])
			-- P index: (t, o, z) -> 1 + t*4 + o*2 + z
			addQuad P[3] P[4] P[8] P[7] [t0, z0, 0] [t0, z1, 0] [t1, z1, 0] [t1, z0, 0] mid n
			addQuad P[1] P[2] P[6] P[5] [t0, z0, 0] [t0, z1, 0] [t1, z1, 0] [t1, z0, 0] mid (-n)
			addQuad P[5] P[6] P[8] P[7] [o0, z0, 0] [o0, z1, 0] [o1, z1, 0] [o1, z0, 0] mid u
			addQuad P[1] P[2] P[4] P[3] [o0, z0, 0] [o0, z1, 0] [o1, z1, 0] [o1, z0, 0] mid (-u)
			addQuad P[2] P[4] P[8] P[6] [t0, o0, 0] [t0, o1, 0] [t1, o1, 0] [t1, o0, 0] mid up
			addQuad P[1] P[3] P[7] P[5] [t0, o0, 0] [t0, o1, 0] [t1, o1, 0] [t1, o0, 0] mid (-up)
		)
	)
	-- vertical prism (round column, baluster, drum) with k sides
	fn prism mid c r z0 z1 k =
	(
		local i, a0, a1, p0, p1, nrm
		for i = 0 to k - 1 do
		(
			a0 = i * 360.0 / k; a1 = (i + 1) * 360.0 / k
			p0 = c + [r * (cos a0), r * (sin a0), 0]; p1 = c + [r * (cos a1), r * (sin a1), 0]
			nrm = normalize ([(cos a0) + (cos a1), (sin a0) + (sin a1), 0])
			addQuad (p0 + [0, 0, z0]) (p1 + [0, 0, z0]) (p1 + [0, 0, z1]) (p0 + [0, 0, z1]) [i * 0.1, z0, 0] [(i + 1) * 0.1, z0, 0] [(i + 1) * 0.1, z1, 0] [i * 0.1, z1, 0] mid nrm
		)
	)
	-- triangular prism (pediment) on a facade: base t0..t1 at height zb, apex height hgt, depth o0..o1
	fn triPrism mid eg t0 t1 zb hgt o0 o1 =
	(
		local tm = (t0 + t1) / 2.0
		local a0 = ept eg t0 zb o0, b0 = ept eg t1 zb o0, c0 = ept eg tm (zb + hgt) o0
		local a1 = ept eg t0 zb o1, b1 = ept eg t1 zb o1, c1 = ept eg tm (zb + hgt) o1
		local ctr = ept eg tm (zb + hgt / 3.0) ((o0 + o1) / 2.0)
		addTri a1 b1 c1 [t0, zb, 0] [t1, zb, 0] [tm, zb + hgt, 0] mid eg[3]
		addTri a0 b0 c0 [t0, zb, 0] [t1, zb, 0] [tm, zb + hgt, 0] mid (-eg[3])
		addQuad a0 b0 b1 a1 [t0, o0, 0] [t1, o0, 0] [t1, o1, 0] [t0, o1, 0] mid [0, 0, -1]
		addQuad a0 c0 c1 a1 [0, o0, 0] [1, o0, 0] [1, o1, 0] [0, o1, 0] mid ((a0 + c1) / 2.0 - ctr)
		addQuad b0 c0 c1 b1 [0, o0, 0] [1, o0, 0] [1, o1, 0] [0, o1, 0] mid ((b0 + c1) / 2.0 - ctr)
	)
	-- point i of an arch (round, or pointed) over the opening ta..tb springing at zs with rise rz
	fn archPt ta tb zs rz i n pointed =
	(
		local a = 180.0 - i * 180.0 / n, cx = (ta + tb) / 2.0, rt = (tb - ta) / 2.0, s = sin a, k = 1.0
		if pointed then s = 0.5 * s + 0.5 * (1.0 - abs (cos a))
		-- cusped (multifoil): five lobes cut into the round arch (pulled towards its centre between the cusps)
		if not pointed and (archKind()) == 4 then k = 1.0 - 0.13 * (abs (sin (a * 5.0)))
		[cx + rt * (cos a) * k, zs + rz * s * k]
	)
	-- wall above an arch (front, back and the curved underside)
	fn archSpandrel mid eg ta tb zs rz zTop o0 o1 pointed =
	(
		local n = 12, i, p0, p1, cx = (ta + tb) / 2.0, om = (o0 + o1) / 2.0, cen, w
		cen = ept eg cx zs om
		for i = 0 to n - 1 do
		(
			p0 = archPt ta tb zs rz i n pointed; p1 = archPt ta tb zs rz (i + 1) n pointed
			if p0.y > zTop then p0.y = zTop
			if p1.y > zTop then p1.y = zTop
			if (zTop - p0.y) > 0.001 or (zTop - p1.y) > 0.001 then
			(
				addQuad (ept eg p0.x p0.y o1) (ept eg p1.x p1.y o1) (ept eg p1.x zTop o1) (ept eg p0.x zTop o1) [p0.x, p0.y, 0] [p1.x, p1.y, 0] [p1.x, zTop, 0] [p0.x, zTop, 0] mid eg[3]
				addQuad (ept eg p0.x p0.y o0) (ept eg p1.x p1.y o0) (ept eg p1.x zTop o0) (ept eg p0.x zTop o0) [p0.x, p0.y, 0] [p1.x, p1.y, 0] [p1.x, zTop, 0] [p0.x, zTop, 0] mid (-eg[3])
			)
			w = cen - (ept eg ((p0.x + p1.x) / 2.0) ((p0.y + p1.y) / 2.0) om)
			addQuad (ept eg p0.x p0.y o0) (ept eg p1.x p1.y o0) (ept eg p1.x p1.y o1) (ept eg p0.x p0.y o1) [p0.x, o0, 0] [p1.x, o0, 0] [p1.x, o1, 0] [p0.x, o1, 0] mid w
		)
	)
	fn archGlass mid eg ta tb zs rz o pointed =
	(
		local n = 12, i, p0, p1, cx = (ta + tb) / 2.0, cen
		cen = ept eg cx zs o
		for i = 0 to n - 1 do
		(
			p0 = archPt ta tb zs rz i n pointed; p1 = archPt ta tb zs rz (i + 1) n pointed
			addTri cen (ept eg p0.x p0.y o) (ept eg p1.x p1.y o) [cx, zs, 0] [p0.x, p0.y, 0] [p1.x, p1.y, 0] mid eg[3]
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
		local isIn, k
		isIn = inRing rings[1] x y
		if isIn then for k = 2 to rings.count do if inRing rings[k] x y then isIn = false
		isIn
	)
	-- ear clipping for a simple polygon (no holes): returns index triples
	fn earClip pts =
	(
		local idx = #()
		for i = 1 to pts.count do append idx i
		local tris = #(), ccw, guard = 0
		local i, n, ia, ib, ic, a, b, c, cr, isEar, k, p, d1, d2, d3, found
		ccw = (polyArea2 pts) > 0
		while idx.count > 3 and guard < 5000 do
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
						-- a bridge (hole) repeats points: a copy of a corner of the ear never blocks it
						if not ((abs (p.x - a.x)) + (abs (p.y - a.y)) < 1e-6 or (abs (p.x - b.x)) + (abs (p.y - b.y)) < 1e-6 or (abs (p.x - c.x)) + (abs (p.y - c.y)) < 1e-6) then
						(
							d1 = (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
							d2 = (c.x - b.x) * (p.y - b.y) - (c.y - b.y) * (p.x - b.x)
							d3 = (a.x - c.x) * (p.y - c.y) - (a.y - c.y) * (p.x - c.x)
							if ccw then (if d1 >= 0 and d2 >= 0 and d3 >= 0 then isEar = false) else (if d1 <= 0 and d2 <= 0 and d3 <= 0 then isEar = false)
						)
					)
					if isEar then (append tris #(ia, ib, ic); deleteItem idx i; found = true)
				)
			)
			if not found then (append tris #(idx[1], idx[2], idx[3]); deleteItem idx 2)
		)
		if idx.count == 3 then append tris #(idx[1], idx[2], idx[3])
		tris
	)
	-- a polygon drawn on the facade (points [t, z]) extruded from o0 to o1 out of it: a closed solid
	fn tzPlate mid eg pts o0 o1 =
	(
		local n = pts.count, i, j, tr, t, a, b, d, sg = if (polyArea2 pts) > 0 then 1.0 else -1.0
		tr = earClip pts
		for t in tr do
		(
			a = pts[t[1]]; b = pts[t[2]]; d = pts[t[3]]
			addTri (ept eg a.x a.y o1) (ept eg b.x b.y o1) (ept eg d.x d.y o1) [a.x, a.y, 0] [b.x, b.y, 0] [d.x, d.y, 0] mid eg[3]
			addTri (ept eg a.x a.y o0) (ept eg b.x b.y o0) (ept eg d.x d.y o0) [a.x, a.y, 0] [b.x, b.y, 0] [d.x, d.y, 0] mid (-eg[3])
		)
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			a = pts[i]; b = pts[j]
			addQuad (ept eg a.x a.y o0) (ept eg b.x b.y o0) (ept eg b.x b.y o1) (ept eg a.x a.y o1) [0, o0, 0] [1, o0, 0] [1, o1, 0] [0, o1, 0] mid (eg[2] * ((b.y - a.y) * sg) + [0, 0, (a.x - b.x) * sg])
		)
	)
	-- pediment over t0..t1 from zb, height h: 1 triangular, 2 segmental (curved), 3 broken, 4 broken with a cartouche
	fn pediment mid eg t0 t1 zb h o0 o1 kind =
	(
		local tm = (t0 + t1) / 2.0, hw = (t1 - t0) / 2.0, gap = hw * 0.24, pts = #(), i, a
		case kind of
		(
			2:
			(
				append pts [t0, zb]
				append pts [t1, zb]
				for i = 11 to 1 by -1 do (a = i / 12.0; append pts [t0 + (t1 - t0) * a, zb + h * (sin (a * 180.0))])
				tzPlate mid eg pts o0 o1
			)
			3:
			(
				tzPlate mid eg #([t0, zb], [tm - gap, zb], [tm - gap, zb + h * (hw - gap) / hw]) o0 o1
				tzPlate mid eg #([tm + gap, zb], [t1, zb], [tm + gap, zb + h * (hw - gap) / hw]) o0 o1
			)
			4:
			(
				tzPlate mid eg #([t0, zb], [tm - gap, zb], [tm - gap, zb + h * (hw - gap) / hw]) o0 o1
				tzPlate mid eg #([tm + gap, zb], [t1, zb], [tm + gap, zb + h * (hw - gap) / hw]) o0 o1
				-- the cartouche: an oval plaque standing in the gap
				for i = 0 to 15 do (a = i * 22.5; append pts [tm + gap * 0.8 * (cos a), zb + h * 0.55 + h * 0.42 * (sin a)])
				tzPlate mid eg pts o0 (o1 + 0.08)
			)
			default: triPrism mid eg t0 t1 zb h o0 o1
		)
	)
	-- flat slab from plan pieces (simple polygons), with side faces from rings
	fn slab pieces rings z th mid =
	(
		local pc, tr, t, a, b, c, ring, i, j, p, q, ln, dx, dy, nrm, mx, my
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

	/* ================= plan ================= */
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
			11: (s = (amin #(w, d)) * 0.293; #(#([-hw + s, -hd, 0], [hw - s, -hd, 0], [hw, -hd + s, 0], [hw, hd - s, 0], [hw - s, hd, 0], [-hw + s, hd, 0], [-hw, hd - s, 0], [-hw, -hd + s, 0])))
			default: #(#([-hw, -hd, 0], [hw, -hd, 0], [hw, hd, 0], [-hw, hd, 0]))
		)
	)
	-- slab pieces: the courtyard ring becomes four simple strips
	fn piecesOf shp rings =
	(
		if shp == 6 and rings.count > 1 then
		(
			local o = rings[1], hh = rings[2]
			local x0 = amin (colX o), x1 = amax (colX o), y0 = amin (colY o), y1 = amax (colY o)
			local ix0 = amin (colX hh), ix1 = amax (colX hh), iy0 = amin (colY hh), iy1 = amax (colY hh)
			#(#([x0, y0, 0], [x1, y0, 0], [x1, iy0, 0], [x0, iy0, 0]), #([x0, iy1, 0], [x1, iy1, 0], [x1, y1, 0], [x0, y1, 0]), #([x0, iy0, 0], [ix0, iy0, 0], [ix0, iy1, 0], [x0, iy1, 0]), #([ix1, iy0, 0], [x1, iy0, 0], [x1, iy1, 0], [ix1, iy1, 0]))
		)
		else #(rings[1])
	)
	-- closed splines of the picked shape -> plan rings (meters, in the spline's own coordinates)
	-- straight segments keep only their corners; curves are divided every bSplineSeg meters
	fn splineRings =
	(
		local spl = bSpline, out = #(), s, seg, nSeg, nk, k1, k2, straight, pts, tm, n, i, ln, prev, q, best = 0.0, bi = 0, rings = #(), a
		if spl != undefined and (isValidNode spl) and (superClassOf spl == Shape) then
		(
			try
			(
				tm = inverse spl.transform
				for s = 1 to (numSplines spl) where (isClosed spl s) do
				(
					pts = #(); nSeg = numSegments spl s; nk = numKnots spl s
					for seg = 1 to nSeg do
					(
						k1 = seg; k2 = if seg == nk then 1 else seg + 1
						straight = ((getKnotType spl s k1) == #corner) and ((getKnotType spl s k2) == #corner)
						if straight then append pts (getKnotPoint spl s k1)
						else
						(
							ln = 0.0; prev = interpBezier3D spl s seg 0.0
							for i = 1 to 8 do (q = interpBezier3D spl s seg (i / 8.0); ln += distance prev q; prev = q)
							n = amax #(2, ((ln / gM) / (amax #(0.3, bSplineSeg)) + 0.5) as integer)
							for i = 0 to n - 1 do append pts (interpBezier3D spl s seg ((i as float) / n))
						)
					)
					pts = ptsTm pts tm
					if pts.count >= 3 then append out pts
				)
			) catch (out = #())
			-- outer = the biggest ring; a second ring inside it becomes a courtyard
			for i = 1 to out.count do (a = abs (polyArea2 out[i]); if a > best then (best = a; bi = i))
			if bi > 0 then
			(
				append rings out[bi]
				for i = 1 to out.count where i != bi and rings.count < 2 do if inRing out[bi] out[i][1].x out[i][1].y then append rings out[i]
			)
		)
		rings
	)
	-- joins a courtyard ring into the outer ring (one simple polygon for the slab)
	fn bridgeHole outer hole =
	(
		local h = hole, bi = 1, bj = 1, bestD = 1e30, i, j, d, res = #()
		if ((polyArea2 outer) > 0) == ((polyArea2 hole) > 0) then h = revPts hole
		for i = 1 to outer.count do for j = 1 to h.count do (d = distance outer[i] h[j]; if d < bestD then (bestD = d; bi = i; bj = j))
		for i = 1 to bi do append res outer[i]
		for j = 0 to h.count do append res h[((mod (bj - 1 + j) h.count) as integer) + 1]
		for i = bi to outer.count do append res outer[i]
		res
	)
	-- mirrored ring (left / right and / or front / back), point order reversed so it keeps its turning sense
	fn shiftPts pts sc dx dy =
	(
		local out = #(), i
		for i = 1 to pts.count do append out [pts[i].x * sc + dx, pts[i].y * sc + dy, 0]
		out
	)
	fn mirPts pts =
	(
		local out = #(), i, p
		for i = pts.count to 1 by -1 do (p = pts[i]; append out [(if bMirX then -p.x else p.x), (if bMirY then -p.y else p.y), 0])
		out
	)
	fn xfPts pts s rot = (local o = #(), p, cr = cos rot, sr = sin rot; for p in pts do append o [(p.x * s) * cr - (p.y * s) * sr, (p.x * s) * sr + (p.y * s) * cr, 0]; o)
	fn shiftY pts dy = ptsXY pts 1.0 1.0 0.0 dy
	/* ================= organic outline and smooth mass (SubD style) ================= */
	-- organic size change with the height: bulge / waist and waves up the building
	fn orgSV tt = amax #(0.2, 1.0 + (bOrgBulge / 100.0) * (sin (tt * 180.0)) + (bOrgVAmp / 100.0) * (sin (tt * 360.0 * bOrgVWaves)))
	-- radius of the soft corners of an organic L / U / T / H / courtyard / spline outline
	fn orgRad w d = (bOrgSoft / 100.0) * (amin #(w, d, bWing * 2.0)) * 0.5
	-- soft corners: every corner becomes a smooth curve (no sharp breaks anywhere in the outline)
	fn roundCorners pts rad =
	(
		local out = #(), n = pts.count, i, p, a, b, r, k, segs = 6, q0, q1, t
		for i = 1 to n do
		(
			p = pts[i]; a = pts[if i == 1 then n else i - 1]; b = pts[if i == n then 1 else i + 1]
			r = amin #(rad, (distance a p) * 0.45, (distance p b) * 0.45)
			if r < 0.05 then append out p
			else
			(
				q0 = p + (normalize (a - p)) * r; q1 = p + (normalize (b - p)) * r
				for k = 0 to segs do (t = k / (segs as float); append out (q0 * ((1 - t) * (1 - t)) + p * (2 * (1 - t) * t) + q1 * (t * t)))
			)
		)
		out
	)
	-- the same ring with np points spaced evenly along its length
	fn resampleRing pts np =
	(
		local n = pts.count, per = 0.0, i, j, seg = #(), out = #(), stp, k, acc = 0.0, si = 1, f, dd
		for i = 1 to n do (j = if i == n then 1 else i + 1; dd = distance pts[i] pts[j]; append seg dd; per += dd)
		stp = per / np
		for k = 0 to np - 1 do
		(
			dd = k * stp
			while si < n and acc + seg[si] < dd do (acc += seg[si]; si += 1)
			j = if si == n then 1 else si + 1
			f = if seg[si] < 1e-6 then 0.0 else (dd - acc) / seg[si]
			append out (pts[si] + (pts[j] - pts[si]) * f)
		)
		out
	)
	-- organic outline at height parameter tt (0 = base, 1 = top), np points:
	-- softness (box .. ellipse), lobes that turn up the building, bulge / waist and waves up the height, lean
	fn orgOutline w d tt np =
	(
		local pts = #(), i, a, cs, sn, r, pw, sv, lean
		pw = 0.12 + 0.88 * (bOrgSoft / 100.0)
		sv = orgSV tt
		lean = bOrgLean * tt
		for i = 0 to np - 1 do
		(
			a = i * 360.0 / np; cs = cos a; sn = sin a
			r = 1.0 + (bOrgLobeAmp / 100.0) * (sin (a * bOrgLobes + bSeed * 37.0 + tt * bOrgVar * 1.8))
			append pts [(if cs < 0 then -1 else 1) * (pow (abs cs) pw) * w / 2.0 * r * sv + lean, (if sn < 0 then -1 else 1) * (pow (abs sn) pw) * d / 2.0 * r * sv, 0]
		)
		pts
	)
	-- plan of floor f (1-based): returns #(rings, pieces)
	-- per-floor values (bOv[f] = "key=value;key=value"); defined before the plan code that reads them
	-- notes for the user: what was replaced or skipped and why (shown under the buttons)
	fn warn txt = if (findItem gWarn txt) == 0 then append gWarn txt
	-- the roof: places already taken (#(x0, y0, x1, y1)), so roof parts never stand in each other
	-- the drawn vertical section (bProfNode): width factor (1 = widest) at height fraction tt
	fn profAt tt =
	(
		local n = gProf.count, i, a, b, f
		if n < 2 then return 1.0
		if tt <= gProf[1].x then return gProf[1].y
		if tt >= gProf[n].x then return gProf[n].y
		for i = 1 to n - 1 do if tt >= gProf[i].x and tt <= gProf[i + 1].x then (a = gProf[i]; b = gProf[i + 1]; f = if b.x - a.x > 1e-6 then (tt - a.x) / (b.x - a.x) else 0.0; return (a.y + (b.y - a.y) * f))
		1.0
	)
	-- read the section and the tile shapes once per build
	fn patCaches =
	(
		local sp, k, p, z0 = 1e9, z1 = -1e9, xm = 0.0, pts = #(), x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9
		gProf = #(); gTile = #()
		if bProfNode != undefined and isValidNode bProfNode and (superClassOf bProfNode) == Shape then try
		(
			for k = 0 to 40 do (p = interpCurve3D bProfNode 1 (k / 40.0); p = p * (inverse bProfNode.transform) / gM; append pts p; z0 = amin #(z0, p.y); z1 = amax #(z1, p.y); xm = amax #(xm, abs p.x))
			if z1 - z0 > 0.01 and xm > 0.01 then
			(
				for p in pts do append gProf [(p.y - z0) / (z1 - z0), (abs p.x) / xm, 0]
				-- sorted by height
				for k = 1 to gProf.count - 1 do for p = 1 to gProf.count - k do if gProf[p].x > gProf[p + 1].x then swap gProf[p] gProf[p + 1]
			)
		) catch (gProf = #(); warn "The drawn section could not be read (use a spline drawn in the Front view: X = half width, Y = height)")
		if bPatShape == 4 and bPatTile != undefined and isValidNode bPatTile and (superClassOf bPatTile) == Shape then try
		(
			pts = #()
			for k = 0 to 23 do (p = (interpCurve3D bPatTile 1 (k / 24.0)) * (inverse bPatTile.transform); append pts p; x0 = amin #(x0, p.x); x1 = amax #(x1, p.x); y0 = amin #(y0, p.y); y1 = amax #(y1, p.y))
			if x1 - x0 > 1e-4 and y1 - y0 > 1e-4 then for p in pts do append gTile [(p.x - x0) / (x1 - x0) - 0.5, (p.y - y0) / (y1 - y0) - 0.5, 0]
		) catch (gTile = #(); warn "The tile spline could not be read")
		gPBM = undefined
		if bPatImg != "" and (doesFileExist bPatImg) then gPBM = try (openBitMap bPatImg) catch (undefined)
		if bPatImg != "" and gPBM == undefined then warn "The black & white picture could not be opened"
	)
	fn occHit r m:0.4 = (local hit = false, q; for q in gRoofOcc while not hit do if r[1] < q[3] + m and r[3] > q[1] - m and r[2] < q[4] + m and r[4] > q[2] - m then hit = true; hit)
	fn occAdd r = append gRoofOcc r
	-- move the faces added since vertex n0: turn by a round c (degrees), then shift by dv (meters)
	fn moveNew n0 c a dv =
	(
		local i, p, ca = cos a, sa = sin a
		for i = n0 + 1 to gV.count do
		(
			p = gV[i] / gM - c
			gV[i] = (c + [p.x * ca - p.y * sa, p.x * sa + p.y * ca, p.z] + dv) * gM
		)
	)
	-- how far things stand out of the facades (balconies, screen, facets, floating slabs, frame, steel)
	fn facadeExt =
	(
		local eV = 0.0
		if bBalcony > 1 then eV = amax #(eV, bBalDepth)
		if bScreen then eV = amax #(eV, bScreenOut + 0.1)
		if bFacet then eV = amax #(eV, bFacetD)
		if bFloatSlab > 1 then eV = amax #(eV, bFloatOut)
		if bFrameOn then eV = amax #(eV, bFrameD)
		if bBrace then eV = amax #(eV, bBraceOut + 0.3)
		eV
	)
	-- the extras that are switched on right now (so nothing stays on unnoticed from an older test)
	fn activeExtras =
	(
		local a = #(), t = "", i
		if bFloatSlab > 1 then append a "floating slabs"
		if bFacet then append a "facets"
		if bScreen then append a "screen"
		if bBrace then append a "steel structure"
		if bShellType > 1 then append a "shell roof"
		if bFrameOn then append a "facade frame"
		if bMassMode > 1 then append a "masses"
		if bSite then append a "site"
		if bMix2 then append a "2 styles"
		if a.count == 0 then return ""
		for i = 1 to a.count do t += (if i > 1 then ", " else "") + a[i]
		"On: " + t
	)
	fn ovList f =
	(
		local out = #(#(), #()), it, kv
		if f >= 1 and f <= bOv.count and bOv[f] != undefined and bOv[f] != "" then
			for it in (filterString bOv[f] ";") do (kv = filterString it "="; if kv.count == 2 then (append out[1] kv[1]; append out[2] kv[2]))
		out
	)
	fn ovVal ov nm def =
	(
		local i = findItem ov[1] nm, r = undefined
		if i > 0 then
		(
			if classOf def == BooleanClass then r = (ov[2][i] == "true")
			else if classOf def == Integer then r = ov[2][i] as integer
			else r = ov[2][i] as float
		)
		if r == undefined then def else r
	)
	fn mapXf rs s rot = (local o = #(), r; for r in rs do append o (xfPts r s rot); o)
	fn mapRound rs rr = (local o = #(), r; for r in rs do append o (roundCorners r rr); o)
	fn mapMir rs = (local o = #(), r; for r in rs do append o (mirPts r); o)
	-- terraces: every point in front of the back line moves back by dz (never closer than 1 m to the back)
	fn mapStep rs ymax dz =
	(
		local o = #(), r, p, nr
		for r in rs do
		(
			nr = #()
			for p in r do append nr (if p.y < ymax - 0.01 then [p.x, amin #(ymax - 1.0, p.y + dz), 0] else p)
			append o nr
		)
		o
	)
	-- a tower mass of towers on a podium: every floor of it is a tower floor (the plan of the tower above the podium)
	local gTwrM = false
	fn massXf rs =
	(
		local out = #(), r, p, nr, a, b, m = gMass
		for r in rs do
		(
			nr = #()
			for p in r do
			(
				a = (p.x - m[1]) * m[3]; b = (p.y - m[2]) * m[4]
				append nr [m[1] + m[6] + a * (cos m[5]) - b * (sin m[5]), m[2] + m[7] + a * (sin m[5]) + b * (cos m[5]), 0]
			)
			append out nr
		)
		out
	)
	/* ================= form transforms: range, curve, after ================= */
	fn easeC t cv =
	(
		case cv of
		(
			2: t * t
			3: 1.0 - (1.0 - t) * (1.0 - t)
			4: t * t * (3.0 - 2.0 * t)
			default: t
		)
	)
	-- 0..1 amount of a transform at height h (0 base .. 1 top) for floor range F0..F1 (F1 < 1 = top)
	fn xfProf h F0 F1 cv af =
	(
		local nF = amax #(2, gNF), a, b
		a = ((amax #(1, amin #(nF, F0))) - 1.0) / (nF - 1.0)
		b = ((if F1 < 1 then nF else amax #(1, amin #(nF, F1))) - 1.0) / (nF - 1.0)
		if b <= a + 0.0001 then return (if h >= a then 1.0 else 0.0)
		if h <= a then 0.0
		else if h <= b then easeC ((h - a) / (b - a)) cv
		else
		(
			case af of
			(
				2: 0.0
				3: (if b >= 0.9999 then 1.0 else 1.0 - (easeC ((h - b) / (1.0 - b)) 4))
				4: 1.0 - (h - b) / (b - a)
				default: 1.0
			)
		)
	)
	-- level of floor F from the computed levels (works before levelOf)
	fn lvAt F = if F >= 1 and F <= gLv.count then gLv[F] else bPlinth + (if F <= 1 then 0.0 else bGroundH + (F - 2) * bFloorH)
	-- lean of the whole building: the floors slide (slabs and roof stay level), bLean degrees towards bLeanDir
	fn leanVec h =
	(
		if bLean == 0.0 then return [0, 0, 0]
		local nF = amax #(2, gNF), F0 = amax #(1, amin #(nF, bLnF0)), F1 = (if bLnF1 < 1 then nF else amax #(1, amin #(nF, bLnF1))), d
		d = (tan bLean) * (amax #(0.0, (lvAt F1) - (lvAt F0))) * (xfProf h bLnF0 bLnF1 bLnCurve bLnAfter)
		[(cos bLeanDir) * d, (sin bLeanDir) * d, 0]
	)
	-- distance of p to the segment a..b (plan)
	fn segDist p a b =
	(
		local ab = [b.x - a.x, b.y - a.y, 0], t = 0.0, L2, q
		L2 = dot ab ab
		if L2 > 1e-9 then t = amax #(0.0, amin #(1.0, (dot [p.x - a.x, p.y - a.y, 0] ab) / L2))
		q = [a.x, a.y, 0] + ab * t
		distance [p.x, p.y, 0] q
	)
	-- how far the outline R reaches out of the outline prev (largest overhang)
	fn overhang R prev =
	(
		local mx = 0.0, p, i, d, n = prev.count
		for p in R where not (inFoot #(prev) p.x p.y) do
		(
			d = 1e9
			for i = 1 to n do d = amin #(d, segDist p prev[i] prev[(mod i n) as integer + 1])
			mx = amax #(mx, d)
		)
		mx
	)
	-- deconstructivist rules:
	-- 1. the ground floor (and a podium) stays straight: the base
	-- 2. the floors above make a few clear volumes (blocks); a block moves as one piece
	-- 3. a block makes ONE move: it turns, or it slides along the long side (a cantilever); turns and slides take turns
	-- 4. the moves go one way then the other (a zig-zag), always the full amount: smaller only to keep the overhang limit,
	--    and if even half of it is too much the block stays straight (never a small wobble)
	-- 5. inside a block every floor has the same facade, windows one over the other
	fn decBlk f =
	(
		local g = amax #(2, (if bPodium > 0 then bPodium + 1 else 2)), n, nb, sz
		if f < g then return 0
		if bDecGroup == 2 then
		(
			-- the first block over the base is the main one (the biggest share of floors), the others are smaller
			n = amax #(1, gNF - g + 1)
			nb = if n <= 3 then 1 else if n <= 9 then 2 else if n <= 18 then 3 else 4
			local fr = if nb == 1 then #(1.0) else if nb == 2 then #(0.6, 1.0) else if nb == 3 then #(0.45, 0.75, 1.0) else #(0.4, 0.65, 0.85, 1.0)
			local k, lim
			for k = 1 to nb do
			(
				lim = g + (amax #(k, (fr[k] * n + 0.5) as integer)) - 1
				if f <= lim then return k
			)
			return nb
		)
		sz = amax #(1, bDecEvery)
		1 + ((f - g) / sz) as integer
	)
	-- intensity: turn (deg), slide and overhang as a share of the building depth
	-- radical deconstructivist: level floors in a broken envelope; the blocks move only if asked
	fn radOn = bStyle == 1 and bSub == 3 and bDecType == 2
	fn decMoves = (isDec()) and not ((radOn()) and not bRMove)
	fn decRotV = if bDecLevel == 2 then 8.0 else if bDecLevel == 3 then 15.0 else if bDecLevel == 4 then 25.0 else bDecRot
	fn decRatio = if bDecLevel == 2 then 0.15 else if bDecLevel == 3 then 0.25 else 0.35
	-- slide: never a thin sliver (at least 1.5 m: a terrace you can use)
	fn decSlideV dm = if bDecLevel <= 1 then bDecShift else amax #(1.5, (decRatio()) * dm)
	-- the key for the facade randomness: one per block in the deconstructivist style, else one per floor
	fn decKey f = if isDec() then 5000 + (decBlk f) * 7 else f
	-- the move of block bk: 1 turn, 2 slide
	fn decKind bk = if gDecSl or (decRotV()) <= 0.0 then 2 else if (decSlideV 10.0) <= 0.0 then 1 else (if (mod (bk + (if (prnd 401) > 0.0 then 1 else 0)) 2) == 1 then 1 else 2)
	-- this block goes one way, the next the other way
	fn decSign bk k = (if (prnd k) > 0.0 then 1.0 else -1.0) * (if (mod bk 2) == 1 then 1.0 else -1.0)
	-- turn rs by a degrees round the point pv, then slide by dx, dy
	fn turnAbout rs a pv dx dy = ringsXY (mapXf (ringsXY rs 1.0 1.0 (-pv.x) (-pv.y)) 1.0 a) 1.0 1.0 (pv.x + dx) (pv.y + dy)
	-- everything after the shape, taper and twist: deconstructivist turn (fac = how much of it), lean, the floor's
	-- own shift / size, mirror, mass placement
	-- the exception range a floor is in: #(index, mode, amount, from) or undefined
	fn decEx f =
	(
		if bDecX1On and f >= bDecX1F and f <= bDecX1T then return #(1, bDecX1M, bDecX1P / 100.0, bDecX1F)
		if bDecX2On and f >= bDecX2F and f <= bDecX2T then return #(2, bDecX2M, bDecX2P / 100.0, bDecX2F)
		undefined
	)
	-- floors with the same key move together (a block, or an exception range)
	fn decKeyOf f = (local ex = decEx f; if ex == undefined then decBlk f else 100000 * ex[1] + (if ex[2] == 2 then 0 else decBlk f))
	fn planTail rings pcs f tt fac =
	(
		local drot, dxs, dys, pv = [0, 0, 0], xs, ys, k, lv, bk = (if decMoves() then decBlk f else 0), ex = (if decMoves() then decEx f else undefined), mul = 1.0
		if ex != undefined then
		(
			if ex[2] == 1 then bk = 0
			else if ex[2] == 2 then bk = (if ex[4] > 2 then decBlk (ex[4] - 1) else 0)
			else if ex[2] == 3 then mul = -ex[3]
			else mul = ex[3]
		)
		if (decMoves()) and bk > 0 and fac > 0.0 then
		(
			-- one block = one volume: all its floors make the same single move
			drot = 0.0; dxs = 0.0; dys = 0.0
			xs = colX rings[1]; ys = colY rings[1]
			local wx = (amax xs) - (amin xs), wy = (amax ys) - (amin ys), sl
			-- the main (first) block moves less than the others when there are more blocks
			local prim = if bk == 1 and (decBlk gNF) > 1 then 0.5 else 1.0
			if (decKind bk) == 1 then drot = (decRotV()) * (decSign ((bk + 1) / 2) 409) * fac * prim * mul
			else
			(
				-- the slide runs along the long side: a cantilever, as far as a share of the depth
				sl = (decSlideV (amin #(wx, wy))) * fac * prim * mul
				if (abs sl) > 0.0 and (abs sl) < 1.5 then sl = if fac * prim * (abs mul) >= 0.5 then (if sl < 0.0 then -1.5 else 1.5) else 0.0
				-- a big floor that could not turn slides instead, as far as the overhang limit lets it
				if gDecSl and (abs sl) > bDecMax * 0.9 then sl = (if sl < 0.0 then -1.0 else 1.0) * (amax #(1.5, bDecMax * 0.9))
				if wx >= wy then dxs = sl * (decSign (bk / 2) 419) else dys = sl * (decSign (bk / 2) 419)
			)
			if bDecPivot <= 1 and drot != 0.0 then
			(
				local ar = polyArea2 rings[1], cxa = 0.0, cya = 0.0, ii, jj, cr
				if (abs ar) > 0.01 then
				(
					for ii = 1 to rings[1].count do
					(
						jj = if ii == rings[1].count then 1 else ii + 1
						cr = rings[1][ii].x * rings[1][jj].y - rings[1][jj].x * rings[1][ii].y
						cxa += (rings[1][ii].x + rings[1][jj].x) * cr; cya += (rings[1][ii].y + rings[1][jj].y) * cr
					)
					pv = [cxa / (6.0 * ar), cya / (6.0 * ar), 0]
				)
			)
			if bDecPivot > 1 and drot != 0.0 then
			(
				-- turning on a corner of the floor: that corner stays over the floor below (no slide)
				xs = colX rings[1]; ys = colY rings[1]
				k = if bDecPivot == 2 then 1 else 1 + (((prnd (bk + 307)) + 1.0) * 1.999) as integer
				pv = if k == 1 then [amin xs, amin ys, 0] else if k == 2 then [amax xs, amin ys, 0] else if k == 3 then [amax xs, amax ys, 0] else [amin xs, amax ys, 0]
				dxs = 0.0; dys = 0.0
			)
			rings = turnAbout rings drot pv dxs dys
			pcs = turnAbout pcs drot pv dxs dys
		)
		lv = leanVec tt
		if lv.x != 0.0 or lv.y != 0.0 then (rings = ringsXY rings 1.0 1.0 lv.x lv.y; pcs = ringsXY pcs 1.0 1.0 lv.x lv.y)
		local fov = ovList f, fdx = ovVal fov "dx" 0.0, fdy = ovVal fov "dy" 0.0, fsc = (ovVal fov "sc" 100.0) / 100.0
		if fdx != 0.0 or fdy != 0.0 or fsc != 1.0 then
		(
			rings = ringsXY rings fsc fsc fdx fdy
			pcs = ringsXY pcs fsc fsc fdx fdy
		)
		if bMirX or bMirY then
		(
			rings = mapMir rings
			pcs = mapMir pcs
		)
		if gMass != undefined then (rings = massXf rings; pcs = massXf pcs)
		#(rings, pcs)
	)
	-- share of the outline rs (rings) that stands on the outline under (rings), sampled on a grid
	fn coverPct rs under =
	(
		local xs = colX rs[1], ys = colY rs[1], x0 = amin xs, x1 = amax xs, y0 = amin ys, y1 = amax ys, i, j, x, y, nIn = 0, nOn = 0
		for i = 0 to 11 do for j = 0 to 11 do
		(
			x = x0 + (x1 - x0) * (i + 0.5) / 12.0; y = y0 + (y1 - y0) * (j + 0.5) / 12.0
			if inFoot rs x y then (nIn += 1; if inFoot under x y then nOn += 1)
		)
		if nIn == 0 then 1.0 else (nOn as float) / nIn
	)
	-- a block may stand where it does: overhang within the limit, 65 % on the floor below, and the stair / lift core
	-- (in the middle of the ground floor) still inside it
	fn decOK res rings f =
	(
		local xs = colX rings[1], ys = colY rings[1], dm = amin #((amax xs) - (amin xs), (amax ys) - (amin ys)), lim, okk = true
		local b1x, b1y, cx = 0.0, cy = 0.0, hx, hy, p, b1 = gPlans[1][1][1]
		lim = (decRatio()) * dm + 0.05
		if bDecLevel <= 1 and bDecMax > 0.0 then lim = amin #(lim, bDecMax + 0.05)
		if (overhang res[1][1] gPlans[f - 1][1][1]) > lim then okk = false
		if okk and (coverPct res[1] gPlans[f - 1][1]) < 0.65 then okk = false
		if okk then
		(
			b1x = colX b1; b1y = colY b1
			cx = ((amin b1x) + (amax b1x)) / 2.0; cy = ((amin b1y) + (amax b1y)) / 2.0
			hx = amin #(3.0, 0.2 * ((amax b1x) - (amin b1x))); hy = amin #(2.5, 0.2 * ((amax b1y) - (amin b1y)))
			if inFoot gPlans[1][1] cx cy then for p in #([cx - hx, cy - hy, 0], [cx + hx, cy - hy, 0], [cx + hx, cy + hy, 0], [cx - hx, cy + hy, 0]) while okk do
				if not (inFoot res[1] p.x p.y) then okk = false
		)
		okk
	)
	-- ================= DRAW IT YOURSELF: floor plans per floor, front and side elevations (2D splines) =================
	-- every closed ring of a shape node in the frame tm (meters; the z of every point kept)
	fn shapeNodeRings spl tm =
	(
		local out = #(), s, seg, nSeg, nk, k1, k2, straight, pts, n, i, ln, prev, q
		if spl == undefined or not (isValidNode spl) or (superClassOf spl != Shape) then return out
		try
		(
			for s = 1 to (numSplines spl) do if isClosed spl s then
			(
				pts = #(); nSeg = numSegments spl s; nk = numKnots spl s
				for seg = 1 to nSeg do
				(
					k1 = seg; k2 = if seg == nk then 1 else seg + 1
					straight = ((getKnotType spl s k1) == #corner) and ((getKnotType spl s k2) == #corner)
					if straight then append pts (getKnotPoint spl s k1)
					else
					(
						ln = 0.0; prev = interpBezier3D spl s seg 0.0
						for i = 1 to 8 do (q = interpBezier3D spl s seg (i / 8.0); ln += distance prev q; prev = q)
						n = amax #(2, ((ln / gM) / (amax #(0.3, bSplineSeg)) + 0.5) as integer)
						for i = 0 to n - 1 do append pts (interpBezier3D spl s seg ((i as float) / n))
					)
				)
				for i = 1 to pts.count do pts[i] = (pts[i] * tm) / gM
				if pts.count >= 3 then append out pts
			)
		) catch (out = #())
		out
	)
	-- the frame of this building (the drawings are read where they stand in the scene)
	fn bldTm = (local bn = (refs.dependentNodes this)[1]; if bn != undefined then inverse bn.transform else matrix3 1)
	-- an elevation spline -> one 2D outline [horizontal, height, 0]; front: x across, side: y across
	fn elevPoly spl side =
	(
		local rr = shapeNodeRings spl (bldTm()), best = 0.0, bi = 0, i, a, out = #(), p, q
		for i = 1 to rr.count do
		(
			q = #()
			for p in rr[i] do append q [(if side then p.y else p.x), p.z, 0]
			a = abs (polyArea2 q)
			if a > best then (best = a; bi = i)
		)
		if bi > 0 then for p in rr[bi] do append out [(if side then p.y else p.x), p.z, 0]
		out
	)
	-- the span of an outline at height h: #(min, max) or undefined
	fn elevSpan poly h =
	(
		local i, j, a, b, t, x, lo = 1e9, hi = -1e9
		for i = 1 to poly.count do
		(
			j = if i == poly.count then 1 else i + 1
			a = poly[i]; b = poly[j]
			if (a.y - h) * (b.y - h) <= 0.0 and (abs (b.y - a.y)) > 1e-6 then
			(
				t = (h - a.y) / (b.y - a.y); x = a.x + (b.x - a.x) * t
				lo = amin #(lo, x); hi = amax #(hi, x)
			)
		)
		if hi > lo then #(lo, hi) else undefined
	)
	-- the span a whole floor keeps (its bottom, its middle and its top all inside the outline)
	fn elevRange poly f =
	(
		local z0 = (if f <= gLv.count then gLv[f] else 0.0), z1, h, sp, lo = -1e9, hi = 1e9, okR = true
		z1 = z0 + (if f <= gHt.count then gHt[f] else bFloorH)
		for h in #(z0 + 0.05, (z0 + z1) / 2.0, z1 - 0.05) do
		(
			sp = elevSpan poly h
			if sp == undefined then okR = false else (lo = amax #(lo, sp[1]); hi = amin #(hi, sp[2]))
		)
		if okR and hi - lo > 1.0 then #(lo, hi) else undefined
	)
	-- a ring cut by the half-plane nx * x + ny * y <= c
	fn clipHP pts nx ny c =
	(
		local out = #(), i, j, a, b, da, db, t
		for i = 1 to pts.count do
		(
			j = if i == pts.count then 1 else i + 1
			a = pts[i]; b = pts[j]
			da = nx * a.x + ny * a.y - c; db = nx * b.x + ny * b.y - c
			if da <= 0.0 then append out a
			if da * db < 0.0 then (t = da / (da - db); append out (a + (b - a) * t))
		)
		out
	)
	-- the plan of floor f cut by the elevations (front: x, side: y); with no plan drawn, the plan is made from them
	fn elevPlan rings f fromEl =
	(
		local rx = if gElF.count > 0 then elevRange gElF f else undefined, ry = if gElS.count > 0 then elevRange gElS f else undefined, out = #(), r, k, c
		if fromEl then
		(
			if rx == undefined then rx = #(-bW / 2.0, bW / 2.0)
			if ry == undefined then ry = #(-bD / 2.0, bD / 2.0)
			return #(#([rx[1], ry[1], 0], [rx[2], ry[1], 0], [rx[2], ry[2], 0], [rx[1], ry[2], 0]))
		)
		for k = 1 to rings.count do
		(
			r = rings[k]
			if rx != undefined then (r = clipHP r 1.0 0.0 rx[2]; if r.count >= 3 then r = clipHP r (-1.0) 0.0 (-rx[1]))
			if ry != undefined and r.count >= 3 then (r = clipHP r 0.0 1.0 ry[2]; if r.count >= 3 then r = clipHP r 0.0 (-1.0) (-ry[1]))
			if r.count >= 3 and (abs (polyArea2 r)) > (if k == 1 then 4.0 else 36.0) then append out r
			else if k == 1 then return rings
		)
		out
	)
	fn planSpFor f =
	(
		local pe, best = undefined, low = undefined
		for pe in gPlanSp do
		(
			if pe[1] <= f and (best == undefined or pe[1] >= best[1]) then best = pe
			if low == undefined or pe[1] < low[1] then low = pe
		)
		if best == undefined then best = low
		deepCopy best[2]
	)
	-- ================= SECTIONS: any mass you model becomes the building (every style) =================
	-- the mesh is cut at the middle of every floor; each cut is the plan of that floor (any shape, curves, courts)
	fn secKey p = ((((p.x * 1000.0) + 0.5 * (if p.x >= 0 then 1 else -1)) as integer) as string) + "," + ((((p.y * 1000.0) + 0.5 * (if p.y >= 0 then 1 else -1)) as integer) as string)
	fn meshSection vs fs z =
	(
		local eA = #(), eB = #(), i, f, a, b, c, pa, pb, pc, pts, d1, d2, d3, n, t, sA, sB, dct = Dictionary #string, used = #(), loops = #(), lp, cur, nxt, cand, kk, k, cl, q0, q1, q2, cr, m, j
		for i = 1 to fs.count do
		(
			f = fs[i]
			pa = vs[f[1]]; pb = vs[f[2]]; pc = vs[f[3]]
			d1 = pa.z - z; d2 = pb.z - z; d3 = pc.z - z
			if not ((d1 > 0 and d2 > 0 and d3 > 0) or (d1 < 0 and d2 < 0 and d3 < 0)) then
			(
				pts = #()
				-- each crossed edge, its point computed from the lower vertex index (the same point for both faces)
				for m in #(#(f[1], f[2]), #(f[2], f[3]), #(f[3], f[1])) do
				(
					a = amin #(m[1], m[2]); b = amax #(m[1], m[2])
					if (vs[a].z - z) * (vs[b].z - z) < 0.0 then
					(
						t = (z - vs[a].z) / (vs[b].z - vs[a].z)
						append pts (vs[a] + (vs[b] - vs[a]) * t)
					)
				)
				if pts.count == 2 then
				(
					n = cross (pb - pa) (pc - pa)
					c = cross [0, 0, 1] n
					if (dot (pts[2] - pts[1]) c) >= 0.0 then (sA = pts[1]; sB = pts[2]) else (sA = pts[2]; sB = pts[1])
					if (distance sA sB) > 1e-5 then (append eA [sA.x, sA.y, 0]; append eB [sB.x, sB.y, 0])
				)
			)
		)
		for k = 1 to eA.count do (append used false; kk = secKey eA[k]; if hasDictValue dct kk then append dct[kk] k else dct[kk] = #(k))
		for k = 1 to eA.count do if not used[k] then
		(
			lp = #(); cur = k
			while cur > 0 do
			(
				used[cur] = true; append lp eA[cur]
				nxt = 0; kk = secKey eB[cur]
				if hasDictValue dct kk then for cand in dct[kk] do if nxt == 0 and not used[cand] then nxt = cand
				cur = nxt
			)
			-- tidy: drop points closer than 5 cm and points on a straight run
			cl = #()
			for q0 in lp do if cl.count == 0 or (distance q0 cl[cl.count]) > 0.05 then append cl q0
			if cl.count > 3 and (distance cl[1] cl[cl.count]) < 0.05 then deleteItem cl cl.count
			j = 1
			while j <= cl.count and cl.count > 3 do
			(
				q0 = cl[if j == 1 then cl.count else j - 1]; q1 = cl[j]; q2 = cl[if j == cl.count then 1 else j + 1]
				cr = (q1.x - q0.x) * (q2.y - q1.y) - (q1.y - q0.y) * (q2.x - q1.x)
				if (abs cr) < 0.002 * (distance q0 q2) then deleteItem cl j else j += 1
			)
			if cl.count >= 3 and (abs (polyArea2 cl)) > 1.0 then append loops cl
		)
		loops
	)
	-- the outer outline (counter-clockwise) and its biggest court from the loops of a cut
	fn secRings loops =
	(
		local best = 0.0, bo = 0, k, ar, out = #(), hb = 0.0, hi = 0
		for k = 1 to loops.count do (ar = abs (polyArea2 loops[k]); if ar > best and (polyArea2 loops[k]) > 0 then (best = ar; bo = k))
		if bo == 0 then for k = 1 to loops.count do (ar = abs (polyArea2 loops[k]); if ar > best then (best = ar; bo = k))
		if bo == 0 then return out
		append out (if (polyArea2 loops[bo]) < 0 then revPts loops[bo] else loops[bo])
		for k = 1 to loops.count do if k != bo then
		(
			ar = abs (polyArea2 loops[k])
			if ar > 36.0 and ar > hb and (inRing out[1] loops[k][1].x loops[k][1].y) then (hb = ar; hi = k)
		)
		if hi > 0 then append out (if (polyArea2 loops[hi]) > 0 then revPts loops[hi] else loops[hi])
		out
	)
	-- ================= FREE COMPOSITION (plan shape 12): a new plan every idea number, for every style =================
	-- The floors are made from parts (a spine that holds the stairs, a podium, wings, a cantilevered block, a set-back
	-- crown) chosen by equations of the idea number, the style family, the building type, the site and the floors.
	-- Strict rules keep it right: every part inside the site and at least 6.5 m wide; no part deeper than the type
	-- allows (daylight); no floor stands out of the floor below more than the cantilever the style allows (none for
	-- the classic families); every part joins the others; the stair zone is on every floor; one outline per floor.
	fn frnd k = (local v = (sin (k * 12.9898 + bFreeSeed * 78.233 + bType * 3.17 + bStyle * 1.37 + 0.5)) * 43758.5453; v - (floor v))
	fn rDist p r = (local dx = amax #(0.0, r[1] - p.x, p.x - r[3]), dy = amax #(0.0, r[2] - p.y, p.y - r[4]); sqrt (dx * dx + dy * dy))
	fn rTouch a b = a[1] <= b[3] + 0.01 and b[1] <= a[3] + 0.01 and a[2] <= b[4] + 0.01 and b[2] <= a[4] + 0.01
	fn fKey p = ((((p.x * 1000.0) + 0.5) as integer) as string) + "," + ((((p.y * 1000.0) + 0.5) as integer) as string)
	-- the outline of a set of rectangles (x0, y0, x1, y1): the outer ring (counter-clockwise) and its biggest court
	fn freeOutline rs =
	(
		local xs = #(), ys = #(), r, i, j, nx, ny, cov = #(), cx, cy, hit, eA = #(), eB = #(), dct = Dictionary #string, used = #(), loops = #(), lp, cur, nxt, cand, k, kk, ar, best = 0.0, bo = 0, hb = 0.0, hi = 0, out = #(), cl, n, pa, pb, pc, cr
		for r in rs do (appendIfUnique xs r[1]; appendIfUnique xs r[3]; appendIfUnique ys r[2]; appendIfUnique ys r[4])
		sort xs; sort ys
		nx = xs.count - 1; ny = ys.count - 1
		if nx < 1 or ny < 1 then return #()
		for i = 1 to nx do for j = 1 to ny do
		(
			cx = (xs[i] + xs[i + 1]) / 2.0; cy = (ys[j] + ys[j + 1]) / 2.0; hit = false
			for r in rs do if not hit and cx > r[1] and cx < r[3] and cy > r[2] and cy < r[4] then hit = true
			append cov hit
		)
		-- the edges between a covered cell and an empty one, the covered side on the left
		for i = 1 to nx do for j = 1 to ny do if cov[(i - 1) * ny + j] then
		(
			if j == 1 or not cov[(i - 1) * ny + j - 1] then (append eA [xs[i], ys[j], 0]; append eB [xs[i + 1], ys[j], 0])
			if i == nx or not cov[i * ny + j] then (append eA [xs[i + 1], ys[j], 0]; append eB [xs[i + 1], ys[j + 1], 0])
			if j == ny or not cov[(i - 1) * ny + j + 1] then (append eA [xs[i + 1], ys[j + 1], 0]; append eB [xs[i], ys[j + 1], 0])
			if i == 1 or not cov[(i - 2) * ny + j] then (append eA [xs[i], ys[j + 1], 0]; append eB [xs[i], ys[j], 0])
		)
		for k = 1 to eA.count do
		(
			append used false
			kk = fKey eA[k]
			if hasDictValue dct kk then append dct[kk] k else dct[kk] = #(k)
		)
		-- chain them into loops
		for k = 1 to eA.count do if not used[k] then
		(
			lp = #(); cur = k
			while cur > 0 do
			(
				used[cur] = true; append lp eA[cur]
				nxt = 0; kk = fKey eB[cur]
				if hasDictValue dct kk then for cand in dct[kk] do if nxt == 0 and not used[cand] then nxt = cand
				cur = nxt
			)
			-- straight runs become one side
			cl = #(); n = lp.count
			for i = 1 to n do
			(
				pa = lp[if i == 1 then n else i - 1]; pb = lp[i]; pc = lp[if i == n then 1 else i + 1]
				cr = (pb.x - pa.x) * (pc.y - pb.y) - (pb.y - pa.y) * (pc.x - pb.x)
				if (abs cr) > 1e-6 then append cl pb
			)
			if cl.count >= 4 then append loops cl
		)
		for k = 1 to loops.count do
		(
			ar = polyArea2 loops[k]
			if ar > best then (best = ar; bo = k)
		)
		if bo == 0 then return #()
		out = #(loops[bo])
		-- a court: the biggest hole inside the outline (6 x 6 m and more)
		for k = 1 to loops.count do
		(
			ar = polyArea2 loops[k]
			if ar < -36.0 and (-ar) > hb and (inRing loops[bo] loops[k][1].x loops[k][1].y) then (hb = -ar; hi = k)
		)
		if hi > 0 then append out loops[hi]
		out
	)
	fn freeGen =
	(
		local W = bW, D = bD, hw = bW / 2.0, hd = bD / 2.0, fam, dmax, cant, el = #(), keep = #(), sw, sd, sx, sy, cz, n, i, k, f, pe, rs, rr, np, pw, pd, px, wd, L, fw, side, x0, x1, y0, y1, nCap, sb, okE, p, d, q, fc0, fc1, dr, ext, mW = 6.5, sp, pl, parti, symF, coreL, coreW, barW, nStep, stp, d2
		-- the family of the style: 1 classic / symmetric, 2 modern (free, cantilevers), 3 low and spread, 4 Mediterranean
		fam = 2
		if (findItem #(2, 3, 5, 6) bStyle) > 0 then fam = 1
		if bStyle == 4 then fam = 4
		if (findItem #(10, 11, 12, 13) bStyle) > 0 then fam = 3
		if bStyle == 1 and bSub == 3 then fam = 2
		-- your choices (Auto = by the idea): symmetry, the narrowest part, the cantilever
		symF = if bFcSym == 2 then true else if bFcSym == 3 then false else fam == 1
		mW = bFcMinW
		-- the deepest a wing may be (daylight to the rooms) by the building type
		dmax = if (findItem #(2, 3, 6, 9, 13, 24, 30, 31) bType) > 0 then 15.0 else if (findItem #(4, 17, 11, 12) bType) > 0 then 22.0 else 60.0
		cant = if bFcCant == 3 then bFcCantD else if bFcCant == 2 then 0.0 else (if fam == 2 then bFcCantD else 0.0)
		-- the stair core of this building (its stairs and lifts) must fit in the spine with room round it
		coreL = 2.0 * bStW + 9.0 * bGoing + 0.3 + (if gNF >= 3 then (amax #(0, bLifts)) * 2.15 + 0.15 else 0.0)
		coreW = amax #(2.0 * bStW + 0.45, 2.5)
		-- the parti (the idea of the plan), chosen by the family, the height and the idea number:
		-- 1 bar, 2 L, 3 U, 4 T, 5 H, 6 courtyard ring, 7 tower on a podium, 8 terraced (steps back), 9 staggered bars
		pl = case fam of
		(
			1: #(3, 5, 6, 4, 1, 8)
			3: #(2, 3, 5, 9, 2, 1)
			4: #(2, 3, 9, 8, 1, 6)
			default: #(2, 7, 8, 9, 4, 1, 3)
		)
		if gNF >= 10 then pl = if fam == 1 then #(7, 8, 1, 4) else #(7, 8, 9, 1, 2)
		parti = pl[1 + (((frnd 70) * (pl.count - 0.01)) as integer)]
		if bFcParti > 1 then parti = bFcParti - 1
		if parti == 6 and (W < 2.0 * mW + 8.0 or D < 2.0 * mW + 8.0) then parti = 3
		-- the heights of the second parts: the classic family keeps them equal, the others vary them
		barW = amax #(mW, amin #(dmax, (amin #(W, D)) * (0.28 + 0.2 * (frnd 71))))
		case parti of
		(
			3:
			(
				-- U: a bar at the back (the spine), two wings forward to the street
				sd = barW; sw = W; sx = 0.0; sy = hd - sd / 2.0
				wd = amax #(mW, amin #(dmax, W * (0.18 + 0.12 * (frnd 72))))
				fw = if symF then gNF else (amax #(1, gNF - (((frnd 73) * gNF * 0.5) as integer)))
				append el #(-hw, -hd, -hw + wd, hd - sd + 0.01, 1, fw)
				append el #(hw - wd, -hd, hw, hd - sd + 0.01, 1, (if symF then fw else amax #(1, gNF - (((frnd 74) * gNF * 0.5) as integer))))
			)
			4:
			(
				-- T: a bar along the street (the spine), a stem to the back
				sd = barW; sw = W * (0.7 + 0.3 * (frnd 72)); sx = if symF then 0.0 else (W - sw) * ((frnd 73) - 0.5); sy = -hd + sd / 2.0
				wd = amax #(mW, amin #(dmax, W * (0.22 + 0.15 * (frnd 74))))
				append el #(sx - wd / 2.0, sy + sd / 2.0 - 0.01, sx + wd / 2.0, hd, 1, (amax #(1, gNF - (((frnd 75) * gNF * 0.6) as integer))))
			)
			5:
			(
				-- H: two bars across, the spine joining them in the middle
				wd = amax #(mW, amin #(dmax, W * (0.2 + 0.12 * (frnd 72))))
				sw = W - 2.0 * wd + 0.02; sd = amax #(mW + 2.0, amin #(dmax, D * (0.3 + 0.2 * (frnd 73)))); sx = 0.0; sy = (if symF then 0.0 else (D - sd) * ((frnd 74) - 0.5))
				fw = if symF then gNF else (amax #(1, gNF - (((frnd 75) * gNF * 0.4) as integer)))
				append el #(-hw, -hd, -hw + wd, hd, 1, fw)
				append el #(hw - wd, -hd, hw, hd, 1, (if symF then fw else amax #(1, gNF - (((frnd 76) * gNF * 0.4) as integer))))
			)
			6:
			(
				-- a ring of four bars round a court (the front bar is the spine); the court at least 8 m
				barW = amax #(mW, amin #(barW, ((amin #(W, D)) - 8.0) / 2.0))
				sd = barW; sw = W; sx = 0.0; sy = -hd + sd / 2.0
				fw = if symF then gNF else (amax #(1, gNF - (((frnd 72) * 2.0) as integer)))
				append el #(-hw, hd - barW, hw, hd, 1, fw)
				append el #(-hw, -hd, -hw + barW, hd, 1, fw)
				append el #(hw - barW, -hd, hw, hd, 1, fw)
			)
			7:
			(
				-- a slender tower on a wide podium
				sw = amax #(14.0, amin #(W * 0.7, W * (0.4 + 0.2 * (frnd 72)))); sd = amax #(14.0, amin #(D * 0.8, sw * (0.8 + 0.4 * (frnd 73))))
				sx = if symF then 0.0 else (W - sw) * ((frnd 74) - 0.5) * 0.6; sy = if symF then 0.0 else (D - sd) * ((frnd 75) - 0.3) * 0.5
				if bFcPod != 2 then append el #(-hw, -hd, hw, hd * (0.4 + 0.6 * (frnd 76)), 1, amax #(1, amin #(gNF - 2, (if bFcPod > 2 then bFcPod - 2 else 1 + (((frnd 77) * 2.99) as integer)))))
			)
			8:
			(
				-- terraced: the floors step back from the street every few floors (terraces on every step)
				sw = W * (0.75 + 0.25 * (frnd 72)); sd = amin #(D, dmax + 6.0); sx = if symF then 0.0 else (W - sw) * ((frnd 73) - 0.5); sy = -hd + sd / 2.0
				nStep = amax #(2, amin #(4, (gNF / 3) as integer))
				stp = amax #(1, gNF / nStep)
				sb = amin #(4.0, (sd - 10.0) / nStep)
				if sb >= 1.5 then for k = 1 to nStep - 1 do append el #(sx - sw / 2.0, -hd + sb * k, sx + sw / 2.0, sy + sd / 2.0, k * stp + 1, gNF)
				-- (the spine holds the stairs at the back where every step keeps it)
				sy = -hd + sb * (nStep - 1) + (sd - sb * (nStep - 1)) / 2.0; sd = sd - sb * (nStep - 1)
				append el #(sx - sw / 2.0, -hd, sx + sw / 2.0, -hd + sb * (nStep - 1) + 0.01, 1, stp)
				if nStep > 2 then for k = 1 to nStep - 2 do append el #(sx - sw / 2.0, -hd + sb * k - 0.01, sx + sw / 2.0, -hd + sb * (nStep - 1) + 0.01, 1, (k + 1) * stp)
			)
			9:
			(
				-- staggered bars: two or three bars side by side, slid along the depth and of different heights
				n = 2 + (((frnd 72) * 1.99) as integer)
				wd = W / n
				sw = wd + 0.02; sx = -hw + wd / 2.0; sd = amax #(mW, amin #(dmax, D * (0.6 + 0.3 * (frnd 73)))); sy = -hd + sd / 2.0
				for k = 2 to n do
				(
					d2 = amax #(mW, amin #(dmax, D * (0.5 + 0.4 * (frnd (80 + k)))))
					y0 = -hd + (D - d2) * (frnd (84 + k))
					append el #(-hw + wd * (k - 1) - 0.01, y0, -hw + wd * k, y0 + d2, 1, amax #(1, gNF - (((frnd (88 + k)) * gNF * 0.6) as integer)))
				)
			)
			2:
			(
				-- L: the spine along the street, a wing to the back on one side
				sd = barW; sw = W * (0.6 + 0.4 * (frnd 72)); sx = if (frnd 73) < 0.5 then -hw + sw / 2.0 else hw - sw / 2.0; sy = -hd + sd / 2.0
				wd = amax #(mW, amin #(dmax, W * (0.22 + 0.15 * (frnd 74))))
				x0 = if sx < 0.0 then -hw else hw - wd
				append el #(x0, sy + sd / 2.0 - 0.01, x0 + wd, hd, 1, (amax #(1, gNF - (((frnd 75) * gNF * 0.6) as integer))))
			)
			default:
			(
				-- a bar (or a block on a small site)
				sw = W * (0.7 + 0.3 * (frnd 72)); sd = amax #(mW + 3.0, amin #(D, dmax + 4.0)); sx = if symF then 0.0 else (W - sw) * ((frnd 73) - 0.5); sy = -hd + sd / 2.0 + (D - sd) * 0.4 * (frnd 74)
			)
		)
		sw = amax #(10.0, coreL + 1.2, amin #(W, sw)); sd = amax #(10.0, coreW + 3.0, amin #(D, sd))
		sw = amin #(W, sw); sd = amin #(D, sd)
		sx = amax #(-hw + sw / 2.0, amin #(hw - sw / 2.0, sx)); sy = amax #(-hd + sd / 2.0, amin #(hd - sd / 2.0, sy))
		insertItem #(sx - sw / 2.0, sy - sd / 2.0, sx + sw / 2.0, sy + sd / 2.0, 1, gNF) el 1
		cz = #(sx - coreL / 2.0 - 0.4, sy - 4.0, sx + coreL / 2.0 + 0.4, sy + 4.0)
		-- a set-back crown: the top floors step back (terraces), the stair zone kept
		if parti != 8 and bFcCrown != 2 and gNF >= (if bFcCrown > 2 then 3 else 5) and (bFcCrown > 2 or (frnd 60) < (if symF then 0.6 else 0.4)) then
		(
			nCap = if bFcCrown > 2 then (amin #(gNF - 2, bFcCrown - 2)) else (1 + (((frnd 61) * 1.99) as integer))
			sb = 2.0 + 2.0 * (frnd 62)
			el[1][6] = gNF - nCap
			x0 = el[1][1] + (if symF or (frnd 63) < 0.5 then sb else 0.0); x1 = el[1][3] - (if symF or (frnd 64) < 0.5 then sb else 0.0)
			y0 = el[1][2] + sb; y1 = el[1][4]
			x0 = amin #(x0, cz[1] - 0.5); x1 = amax #(x1, cz[3] + 0.5); y0 = amin #(y0, cz[2] - 0.5)
			insertItem #(x0, y0, x1, y1, gNF - nCap + 1, gNF) el 2
		)
		-- a podium (one or two floors, wide) for the parts that have none
		if bFcPod != 2 and (findItem #(1, 2, 4, 9) parti) > 0 and gNF >= (if bFcPod > 2 then 3 else 4) and (bFcPod > 2 or (frnd 5) < 0.4) then
		(
			np = amin #(gNF - 2, (if bFcPod > 2 then bFcPod - 2 else 1 + (((frnd 6) * 1.99) as integer)))
			pw = W * (0.8 + 0.2 * (frnd 7)); pd = amin #(D, amax #(sd, D * (0.7 + 0.3 * (frnd 8))))
			px = if symF then 0.0 else -hw + pw / 2.0 + (W - pw) * (frnd 9)
			append el #(px - pw / 2.0, -hd, px + pw / 2.0, -hd + pd, 1, np)
		)
		-- the modern family: a block of a few upper floors slides out of the spine (a cantilever up to 3 m)
		if cant >= 1.0 and gNF >= 4 and (bFcCant == 3 or (frnd 50) < 0.6) then
		(
			fc0 = 2 + (((frnd 51) * (amax #(1, el[1][6] - 2))) as integer); fc1 = amin #(el[1][6], fc0 + 1 + (((frnd 52) * 2.99) as integer))
			dr = 1 + (((frnd 53) * 3.99) as integer)
			pe = deepCopy el[1]; pe[5] = fc0; pe[6] = fc1
			case dr of
			(
				1: (ext = amin #(cant, pe[2] + hd); pe[2] -= ext)
				2: (ext = amin #(cant, hd - pe[4]); pe[4] += ext)
				3: (ext = amin #(cant, pe[1] + hw); pe[1] -= ext)
				default: (ext = amin #(cant, hw - pe[3]); pe[3] += ext)
			)
			if ext >= 1.5 then append el pe
		)
		-- your wings height: every second part standing on the ground takes that share of the floors
		if bFcWingH > 0.0 and parti != 8 then for k = 2 to el.count do if el[k][5] == 1 and el[k][6] < gNF then el[k][6] = amax #(1, amin #(gNF, ((gNF * bFcWingH / 100.0) + 0.5) as integer))
		-- the rules: inside the site, wide enough, carried by the floors below (within the cantilever), joined
		for pe in el do
		(
			pe[1] = amax #(-hw, pe[1]); pe[2] = amax #(-hd, pe[2]); pe[3] = amin #(hw, pe[3]); pe[4] = amin #(hd, pe[4])
			okE = pe[3] - pe[1] >= mW - 0.01 and pe[4] - pe[2] >= mW - 0.01 and pe[6] >= pe[5]
			if okE and keep.count > 0 then
			(
				q = false
				for sp in keep do if not q and sp[5] <= pe[5] and sp[6] >= pe[5] and (rTouch pe sp) then q = true
				if not q then okE = false
			)
			if okE and pe[5] > 1 then
			(
				for p in #([pe[1], pe[2], 0], [pe[3], pe[2], 0], [pe[3], pe[4], 0], [pe[1], pe[4], 0]) do
				(
					d = 1e9
					for sp in keep do if sp[5] <= pe[5] - 1 and sp[6] >= pe[5] - 1 then d = amin #(d, rDist p sp)
					if d > cant + 0.01 then okE = false
				)
			)
			if okE then append keep pe
		)
		-- every floor: one outline (and its court), the stair zone always inside
		gFreeP = #()
		for f = 1 to gNF do
		(
			rs = #()
			for pe in keep do if pe[5] <= f and pe[6] >= f then append rs pe
			rr = if rs.count > 0 then freeOutline rs else #()
			if rr.count == 0 then rr = #(#([keep[1][1], keep[1][2], 0], [keep[1][3], keep[1][2], 0], [keep[1][3], keep[1][4], 0], [keep[1][1], keep[1][4], 0]))
			append gFreeP rr
		)
		gFreeP
	)
	fn floorPlan f =
	(
		local shp = bShape, w = (if gMW != undefined then gMW else bW), d = (if gMD != undefined then gMD else bD), rings, pcs, k, dz, ymax, ymin, s, rot, tt, nF = gNF, orgDone = false, sv, sx, sy, dep, drot, dxs, dys, rr
		local isTower = (bPodium > 0 and f > bPodium) or gTwrM
		if isTower then (shp = if bTowerShape == 2 then 7 else 1; w = w * bTowerW / 100.0; d = d * bTowerD / 100.0)
		rings = #()
		-- organic plan: a soft rounded outline instead of a rectangle / circle
		tt = if nF > 1 then (f - 1.0) / (nF - 1.0) else 0.0
		if (isOrg()) and (bSkin or bOrgPlan) and (shp == 1 or shp == 7) then
		(
			rings = #(orgOutline w d tt (amax #(24, amin #(160, ((pi * (w + d) / 2.0) / (amax #(0.6, vBay / 2.0))) as integer))))
			orgDone = true
		)
		-- free composition: the outline of this floor from the parts of the idea
		if shp == 12 and gMPts == undefined then (if f == 1 or gFreeP.count < gNF then freeGen(); rings = deepCopy gFreeP[amin #(f, gFreeP.count)])
		if gMPts != undefined then (shp = 10; rings = #(ptsXY gMPts 1.0 1.0 0.0 0.0))
		else if shp == 9 then rings = splineRings()
		if rings.count == 0 and shp == 10 and bPts.count >= 3 then rings = #(ptsXY bPts 1.0 1.0 0.0 0.0)
		if rings.count == 0 then (if shp == 9 or shp == 10 or shp == 12 then shp = 1; rings = shapeRings shp w d bWing bSegs)
		-- drawn by the user: the plan of this floor (a spline at its height), else from the elevations; then the
		-- elevations cut it (what is not drawn is made from the rest: the values, the style, the type)
		if gMass == undefined then
		(
			if gSecP.count >= f and gSecP[f].count > 0 then (rings = deepCopy gSecP[f]; orgDone = true)
			else if gPlanSp.count > 0 then (rings = planSpFor f; orgDone = true)
			else if (gElF.count > 0 or gElS.count > 0) and bElevPlan then rings = elevPlan rings f true
			if (gElF.count > 0 or gElS.count > 0) and gSecP.count == 0 then rings = elevPlan rings f false
		)
		-- organic: every other outline (L, U, T, H, courtyard, spline) gets soft corners and changes with the height
		if (isOrg()) and not orgDone then
		(
			rr = orgRad w d
			rings = mapRound rings rr
			sv = orgSV tt
			rings = ringsXY rings sv sv (bOrgLean * tt) 0.0
		)
		pcs = if rings.count > 1 and (shp != 6 or (isOrg())) then #(bridgeHole rings[1] rings[2]) else piecesOf shp rings
		if isTower then
		(
			k = (bD - d) / 2.0 * (bTowerPos / 100.0)
			rings = ringsXY rings 1.0 1.0 0.0 k
			pcs = ringsXY pcs 1.0 1.0 0.0 k
		)
		-- terraces: the front steps back every N floors
		if bStepEvery > 0 and bStepDepth > 0 then
		(
			k = ((f - 1) / bStepEvery) as integer
			if k > 0 then
			(
				dz = k * bStepDepth
				ymax = amax (colY rings[1])
				if isOrg() then
				(
					-- organic terraces: the whole floor shrinks smoothly towards the back (no straight cuts)
					ymin = amin (colY rings[1])
					dep = amax #(1.0, ymax - ymin)
					sy = amax #(0.3, 1.0 - dz / dep); sx = 1.0 - (1.0 - sy) * 0.5
					rings = ringsXY rings sx sy 0.0 (ymax * (1.0 - sy))
					pcs = ringsXY pcs sx sy 0.0 (ymax * (1.0 - sy))
				)
				else
				(
					rings = mapStep rings ymax dz
					pcs = mapStep pcs ymax dz
				)
			)
		)
		s = 1.0 - (1.0 - bTaper / 100.0) * (xfProf tt bTpF0 bTpF1 bTpCurve bTpAfter)
		rot = bTwist * (xfProf tt bTwF0 bTwF1 bTwCurve bTwAfter)
		if bPent and f == nF and nF > 1 then s *= bPentScale / 100.0
		if gProf.count > 1 then s *= profAt tt
		if s != 1.0 or rot != 0.0 then (rings = mapXf rings s rot; pcs = mapXf pcs s rot)
		-- deconstructivist: every floor turns and slides a little (repeatable with the seed), never overhanging
		-- the floor below by more than bDecMax: the turn gets smaller until it fits, or the floor stays straight
		local res, fac = 1.0, prev = undefined, k2, bk = 0
		if isDec() then
		(
			bk = decKeyOf f
			-- a floor inside a block takes the same turn as the block's first floor
			if bk > 0 and f > 1 and (decKeyOf (f - 1)) == bk and gDecFac.count >= f - 1 and gDecFac[f - 1] != undefined then
			(
				fac = gDecFac[f - 1]
				-- the block slides on every floor when its first floor slid
				gDecSl = gDecSlA.count >= f - 1 and gDecSlA[f - 1] == true
			)
		)
		res = planTail rings pcs f tt fac
		local slid = gDecSl
		gDecSl = false
		if (isDec()) and bk > 0 and f > 1 and fac == 1.0 and (decKeyOf (f - 1)) != bk and gPlans != undefined and gPlans.count >= f - 1 then
		(
			-- the full move, or 3/4, or half; a big floor that cannot turn that much slides instead (a clear move,
			-- never a turn too small to see); else the block stays straight
			for k2 = 1 to 2 while not (decOK res rings f) do
			(
				fac = if k2 == 1 then 0.75 else 0.5
				res = planTail rings pcs f tt fac
			)
			if not (decOK res rings f) then
			(
				gDecSl = true
				for k2 = 1 to 3 while (k2 == 1 or not (decOK res rings f)) do
				(
					fac = if k2 == 1 then 1.0 else if k2 == 2 then 0.75 else 0.5
					res = planTail rings pcs f tt fac
				)
				if not (decOK res rings f) then (fac = 0.0; res = planTail rings pcs f tt fac)
				gDecSl = false
				slid = fac > 0.0
				if fac > 0.0 then warn "Deconstructivist: a big block slides (a turn would overhang the limit)"
			)
			if fac == 0.0 then warn "Deconstructivist: a block kept straight (it would overhang the limit)"
			else if fac < 1.0 then warn "Deconstructivist: some blocks moved less to keep the overhang limit"
		)
		if isDec() then (if gDecFac.count < f then gDecFac.count = f; gDecFac[f] = fac; if gDecSlA.count < f then gDecSlA.count = f; gDecSlA[f] = slid)
		res
	)
	/* ================= per-floor settings ================= */
	-- bOv[f] = "key=value;key=value" (the floor's own values); everything else is the building value
	fn ovWrite f ov =
	(
		local st = "", k
		if bOv.count < f then bOv.count = f
		for k = 1 to ov[1].count do st += (if st == "" then "" else ";") + ov[1][k] + "=" + ov[2][k]
		bOv[f] = st
	)
	fn ovSet f nm v =
	(
		local ov = ovList f, i = findItem ov[1] nm
		if i == 0 then (append ov[1] nm; append ov[2] (v as string)) else ov[2][i] = v as string
		ovWrite f ov
	)
	fn ovClear f = if f <= bOv.count then bOv[f] = ""
	fn ovCopy a b = ovWrite b (ovList a)
	-- heights and levels of every floor (the floor's own height when it has one)
	fn calcLevels =
	(
		-- a part of a building study starts at its own height and may have its own floor heights
		local f, z = (if gMZ0 > 0.001 then gMZ0 else bPlinth)
		gHt = #(); gLv = #()
		for f = 1 to gNF + 1 do
		(
			append gLv z
			append gHt (ovVal (ovList f) "h" (if f == 1 then (if gMGH != undefined then gMGH else bGroundH) else (if gMFH != undefined then gMFH else bFloorH)))
			z += gHt[f]
		)
	)
	-- main style, or the second one where the mix says so (mode 2: the upper Mix % of the floors, mode 4: the top floor + roof)
	-- styles 7..13 have no geometry rules of their own: they build as Modern (Neo-futurist as Modern organic)
	-- with their own defaults (style database in the Style rollout), materials and parts (exposed structure, roofs)
	fn mapNew = (vReal = vStyle; if vStyle > 6 then (vSub = if vStyle == 9 then 2 else 1; vStyle = 1))
	-- the facade type a style brings when it is mixed in (the second style changes the openings, not only ornaments)
	fn styleFacade st = if st == 2 then (10) else if st == 3 then (8) else if st == 4 then (8) else if st == 5 then (8) else if st == 6 then (4) else if st == 8 then (3) else if st == 9 then (9) else if st == 10 then (9) else if st == 11 then (10) else if st == 12 then (9) else (1)
	fn mixedIn = bMix2 and bStyle2 != bStyle and vReal == bStyle2
	fn floorStyle f =
	(
		local two = false
		if bMix2 and bStyle2 != bStyle then
		(
			if bMixBy == 2 then two = f > gNF * (1.0 - bMixPct / 100.0) + 0.001
			else if bMixBy == 4 then two = f >= gNF
		)
		if two then (vStyle = bStyle2; vSub = bSub2) else (vStyle = bStyle; vSub = bSub)
		if gMSty != undefined then (vStyle = gMSty; vSub = 1)
		mapNew()
	)
	-- mode 3: the front facade keeps the main style, the other facades take the second one
	fn facadeStyle eg f =
	(
		floorStyle f
		if bMix2 and bStyle2 != bStyle and bMixBy == 3 and eg[5] != 1 then (vStyle = bStyle2; vSub = bSub2)
		mapNew()
	)
	-- mode 1: the details of Mix % of the bays come from the second style (repeatable, not random each rebuild)
	fn bayStyle f b side =
	(
		local h
		if bMix2 and bStyle2 != bStyle and bMixBy == 1 then
		(
			h = (sin (b * 91.7 + f * 47.3 + side * 13.1 + bSeed * 7.7)) * 43758.5453
			h = (h - (floor h)) * 100.0
			if h < bMixPct then (vStyle = bStyle2; vSub = bSub2) else (vStyle = bStyle; vSub = bSub)
			mapNew()
		)
	)
	fn loadFloor f =
	(
		local ov = ovList f
		gCurF = f
		floorStyle f
		vFacade = ovVal ov "bFacade" bFacade
		if gMFac != undefined then vFacade = gMFac
		-- a floor of the second style (upper floors / crown) takes that style's facade, unless the floor has its own
		if (mixedIn()) and (findItem ov[1] "bFacade") == 0 then vFacade = styleFacade bStyle2
		-- deconstructivist contrast: every other block glass (or punched windows if the building is glass)
		if (isDec()) and gMFac == undefined then
		(
			-- deconstructivist facades are modern: glass and metal / concrete panels, never classic windows
			-- (ribbon windows, curtain wall, solid or floor-to-ceiling glass); also on floors with their own facade
			if (findItem #(2, 3, 7, 9) vFacade) == 0 then (vFacade = 2; warn "Deconstructivist: the facade type was changed to ribbon windows (it takes Ribbon, Curtain wall, Solid or Floor-to-ceiling only)")
			local dbk = decBlk f
			-- (radical keeps one calm facade on the level floors: the contrast is its outer body)
			if bDecContrast and not ((radOn()) and not bRMove) and dbk > 0 and (mod dbk 2) == 0 and (findItem ov[1] "bFacade") == 0 then vFacade = if vFacade == 3 then 2 else 3
		)
		vBay = ovVal ov "bBay" bBay
		vWinW = ovVal ov "bWinW" bWinW
		vWinH = ovVal ov "bWinH" bWinH
		-- a part of a building study: its own bay (from the openings counted on its facade) and window sizes
		if gMBay != undefined then vBay = gMBay
		if gMWinW != undefined then vWinW = gMWinW
		if gMWinH != undefined then vWinH = gMWinH
		vSill = ovVal ov "bSill" bSill
		vSlitW = ovVal ov "bSlitW" bSlitW
		vReveal = ovVal ov "bReveal" bReveal
		vBand = ovVal ov "bBand" bBand
		vFrames = ovVal ov "bFrames" bFrames
		vTransom = ovVal ov "bTransom" bTransom
		vComp = ovVal ov "bComp" bComp
		vWinSplit = ovVal ov "bWinSplit" bWinSplit
		vFrH = ovVal ov "bFrH" bFrH
		vFrHead = ovVal ov "bFrHead" bFrHead
		vFrCrown = ovVal ov "bFrCrown" bFrCrown
		vFrBars = ovVal ov "bFrBars" bFrBars
		vFrJuliet = ovVal ov "bFrJuliet" bFrJuliet
		vFrShut = ovVal ov "bFrShut" bFrShut
		vBalcony = ovVal ov "bBalcony" bBalcony
		vBalSides = ovVal ov "bBalSides" bBalSides
		vBalDepth = ovVal ov "bBalDepth" bBalDepth
		vRail = ovVal ov "bRail" bRail
		vBalDoors = ovVal ov "bBalDoors" bBalDoors
		vDoorStyle = ovVal ov "bDoorStyle" bDoorStyle
		vDoorH = ovVal ov "bDoorH" bDoorH
		vShadeSides = ovVal ov "bShadeSides" bShadeSides
		vOverhang = ovVal ov "bOverhang" bOverhang
		vOverType = ovVal ov "bOverType" bOverType
		vLouvers = ovVal ov "bLouvers" bLouvers
		vVLouvers = ovVal ov "bVLouvers" bVLouvers
		vLouverD = ovVal ov "bLouverD" bLouverD
		vLouvAng = ovVal ov "bLouvAng" bLouvAng
		vVLouvAng = ovVal ov "bVLouvAng" bVLouvAng
		vFins = ovVal ov "bFins" bFins
		vFinSides = ovVal ov "bFinSides" bFinSides
		vFinEvery = ovVal ov "bFinEvery" bFinEvery
		vFinShape = ovVal ov "bFinShape" bFinShape
		vFinAng = ovVal ov "bFinAng" bFinAng
		vFinMat = ovVal ov "bFinMat" bFinMat
		vShadeMat = ovVal ov "bShadeMat" bShadeMat
		vMashSides = ovVal ov "bMashSides" bMashSides
		vMashStyle = ovVal ov "bMashStyle" bMashStyle
		vMashPat = ovVal ov "bMashPat" bMashPat
		vMashCover = ovVal ov "bMashCover" bMashCover
		vMashOut = ovVal ov "bMashOut" bMashOut
		vMashMargin = ovVal ov "bMashMargin" bMashMargin
		vInterior = ovVal ov "bInterior" bInterior
		vRoomD = ovVal ov "bRoomD" bRoomD
		vLights = ovVal ov "bLights" bLights
		vLitPct = ovVal ov "bLitPct" bLitPct
	)
	fn levelOf f = if f >= 1 and f <= gLv.count then gLv[f] else (if f == 1 then 0.0 else bGroundH + (f - 2) * bFloorH) + bPlinth
	fn heightOf f = if f >= 1 and f <= gHt.count then gHt[f] else (if f == 1 then bGroundH else bFloorH)
	-- outward normal of each edge of a ring
	fn ringNormals ring rings =
	(
		local out = #(), i, j, dx, dy, ln, nv
		for i = 1 to ring.count do
		(
			j = if i == ring.count then 1 else i + 1
			dx = ring[j].x - ring[i].x; dy = ring[j].y - ring[i].y; ln = sqrt (dx * dx + dy * dy)
			if ln < 1e-6 then nv = [0, 0, 0]
			else
			(
				nv = [dy / ln, -dx / ln, 0]
				if inFoot rings ((ring[i].x + ring[j].x) / 2.0 + nv.x * 0.05) ((ring[i].y + ring[j].y) / 2.0 + nv.y * 0.05) then nv = -nv
			)
			append out nv
		)
		out
	)
	-- ring moved inward by d (glass line of an arcade, shop front, curtain wall)
	-- arcade ground floors: the set-back of the inner block on each side (front -Y, back +Y, left -X, right +X)
	fn arcSideD nrm d =
	(
		local v = -1.0
		if nrm.y < -0.7 then v = bArcF else if nrm.y > 0.7 then v = bArcB else if nrm.x < -0.7 then v = bArcL else if nrm.x > 0.7 then v = bArcR
		if v < 0.0 then d else amax #(0.02, v)
	)
	fn edD nrm d = if gSideD then arcSideD nrm d else d
	fn insetRing ring rings d =
	(
		local nr = ring.count, out = #(), norms, i, ip, inx, a1, a2, u1, u2, den, s
		norms = ringNormals ring rings
		for i = 1 to nr do
		(
			ip = if i == 1 then nr else i - 1
			inx = if i == nr then 1 else i + 1
			a1 = ring[ip] - norms[ip] * (edD norms[ip] d); u1 = ring[i] - ring[ip]
			a2 = ring[i] - norms[i] * (edD norms[i] d); u2 = ring[inx] - ring[i]
			den = u1.x * u2.y - u1.y * u2.x
			if abs den < 1e-6 then append out (ring[i] - norms[i] * (edD norms[i] d))
			else
			(
				s = ((a2.x - a1.x) * u2.y - (a2.y - a1.y) * u2.x) / den
				append out (a1 + u1 * s)
			)
		)
		out
	)
	-- courtyard (any style): on every floor an open corridor runs around the court inside the footprint; the rooms,
	-- doors and windows step back behind it and a handrail runs along the court edge of the upper floors
	fn courtOn rings = rings.count > 1
	-- corridor width: the setting, or 1.5 m (2 m when the wing around the court is 12 m deep or more); none in thin wings
	fn courtD =
	(
		local wing = if bShape == 6 then bWing else 9.0
		if bCourtD > 0.1 then bCourtD else if wing < 6.0 then 0.0 else if wing >= 12.0 then 2.0 else 1.5
	)
	-- the facade rings of a floor: the court facade stepped back by the corridor
	-- curved outlines (organic, circles, curved splines): the facade is rebuilt as straight panels one bay long, so
	-- windows are never cut by the many short pieces of the curve and no corner parts appear on it.
	-- r has a sharp turn (> 30 deg) -> kept as it is (its corners are real corners)
	fn ringInfo r =
	(
		local n = r.count, i, a, b, c, d1, d2, sharp = 0, per = 0.0
		for i = 1 to n do
		(
			a = r[if i == 1 then n else i - 1]; b = r[i]; c = r[if i == n then 1 else i + 1]
			d1 = b - a; d2 = c - b; per += length d2
			if (length d1) > 0.0001 and (length d2) > 0.0001 and (dot (normalize d1) (normalize d2)) < 0.866 then sharp += 1
		)
		#(sharp, per)
	)
	fn facadeRings rings =
	(
		local out = #(), k, info, nseg
		for k = 1 to rings.count do
		(
			info = ringInfo rings[k]
			if info[1] == 0 and rings[k].count > 12 then
			(
				nseg = amax #(6, (info[2] / (amax #(1.2, vBay)) + 0.5) as integer)
				append out (resampleRing rings[k] nseg)
			)
			else append out rings[k]
		)
		out
	)
	-- every point of ring pts moved towards (or away from) c by the factor sc
	fn scaleAround pts c sc =
	(
		local out = #(), i
		for i = 1 to pts.count do append out (c + (pts[i] - c) * sc)
		out
	)
	-- organic: a floor never reaches past the slab edge (+ balcony) of the floor below; it shrinks around its centre until it fits
	fn clampInside k =
	(
		local lo = gPlans[k - 1][1], up = gPlans[k][1], grown, c = [0, 0, 0], sc = 1.0, okF = false, tries = 0, i, q, nr = #(), np = #()
		grown = insetRing lo[1] lo (-(amax #(bRailMin, 0.5)))
		for i = 1 to up[1].count do c += up[1][i]
		c /= up[1].count
		while not okF and tries < 30 do
		(
			okF = true
			for i = 1 to up[1].count while okF do (q = c + (up[1][i] - c) * sc; if not (inRing grown q.x q.y) then okF = false)
			if not okF then (sc *= 0.97; tries += 1)
		)
		if sc < 0.9999 then
		(
			for i = 1 to gPlans[k][1].count do append nr (scaleAround gPlans[k][1][i] c sc)
			for i = 1 to gPlans[k][2].count do append np (scaleAround gPlans[k][2][i] c sc)
			gPlans[k] = #(nr, np)
		)
	)
	fn courtRings rings = if rings.count > 1 and (courtD()) > 0.1 then #(rings[1], insetRing rings[2] rings (courtD())) else rings
	-- the styles that put columns and arches on the court edge (a cloister / riwaq / loggia)
	fn courtCols = vStyle >= 2 and vStyle <= 6
	-- organic slab edge: the outline pushed out by a smooth wave that changes from floor to floor
	fn orgRing ring rings f =
	(
		local out = #(), norms = ringNormals ring rings, per = 0.0, i, j, p, q, ln, n, k, s0 = 0.0, tt, offW, ph
		for i = 1 to ring.count do (j = if i == ring.count then 1 else i + 1; per += distance ring[i] ring[j])
		ph = f * bOrgVar * 3.6 + bSeed * 13.0
		local stp = amax #(1.0, per / 48.0)
		for i = 1 to ring.count do
		(
			j = if i == ring.count then 1 else i + 1
			p = ring[i]; q = ring[j]; ln = distance p q
			n = amax #(1, (ln / stp) as integer)
			for k = 0 to n - 1 do
			(
				tt = (s0 + ln * k / n) / per
				offW = bOrgAmp * (0.55 + 0.45 * (sin (tt * 360.0 * bOrgWaves + ph)))
				append out (p + (q - p) * (k as float / n) + norms[i] * (amax #(bRailMin, offW)))
			)
			s0 += ln
		)
		out
	)
	-- facade edges: #(start point, unit dir, outward normal, length, side, isHole, sharp corner at start, sharp corner at end, outside corner at end)
	-- a corner is sharp when the outline turns more than 25 degrees there (curves are not corners)
	fn edgesOf rings =
	(
		local out = #(), ri, ring, i, j, p, q, dx, dy, ln, u, n, sd, first, m, k, kp
		for ri = 1 to rings.count do
		(
			ring = rings[ri]
			first = out.count + 1
			for i = 1 to ring.count do
			(
				j = if i == ring.count then 1 else i + 1
				p = ring[i]; q = ring[j]; dx = q.x - p.x; dy = q.y - p.y; ln = sqrt (dx * dx + dy * dy)
				if ln > 0.05 then
				(
					u = [dx / ln, dy / ln, 0]; n = [u.y, -u.x, 0]
					if inFoot rings ((p.x + q.x) / 2.0 + n.x * 0.05) ((p.y + q.y) / 2.0 + n.y * 0.05) then n = -n
					sd = if n.y < -0.7 then 1 else if n.y > 0.7 then 2 else if n.x > 0.7 then 3 else if n.x < -0.7 then 4 else 5
					append out #(p, u, n, ln, sd, ri > 1, true, true, false, 0, [0, 0, 0], [0, 0, 0])
				)
			)
			m = out.count - first + 1
			if m >= 2 then for k = first to out.count do
			(
				kp = if k == first then out.count else k - 1
				out[k][7] = (dot out[kp][2] out[k][2]) < 0.906
				out[kp][8] = out[k][7]
				-- outside corner at the end of the previous facade: the next one turns away from its outer side
				out[kp][9] = out[kp][8] and (dot out[kp][3] out[k][2]) < 0.0
				out[kp][10] = k
				-- normals of the neighbours: corners that are not square are mitred (see ebox)
				out[kp][11] = out[k][3]; out[k][12] = out[kp][3]
			)
		)
		out
	)
	-- wall kept free next to the corners of a facade (none along a curve)
	fn cornerM eg atStart =
	(
		local sharp = if eg.count < 8 then true else (if atStart then eg[7] else eg[8]), kc = 1.0, nb
		-- a corner sharper than square needs more free wall (everything that goes into the wall is mitred there)
		if sharp and eg.count >= 12 then
		(
			nb = if atStart then eg[12] else eg[11]
			if (dot nb eg[3]) < -0.05 then kc = amin #(4.0, (abs (dot nb eg[2])) / (amax #(0.15, 1.0 + (dot nb eg[3]))))
		)
		gGridM + (if sharp then (if (clsFull()) and not (bFast or gFastOv or gSafe > 0) then 0.75 else 0.35) * (amax #(1.0, kc)) + (if kc > 1.2 then bWallT * kc else 0.0) else 0.0)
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
	fn isFront eg = gFront != undefined and eg[1] == gFront[1] and eg[2] == gFront[2]
	-- the entrance takes this part of the front facade on this floor
	-- an extra entrance (service, garage, shop, second main door) on this part of the ground floor
	fn xEntOn eg t0 t1 = (local hit = false, x; for x in gXE while not hit do if x[1][1] == eg[1] and x[1][2] == eg[2] and t1 > x[2] and t0 < x[3] then hit = true; hit)
	fn inEnt eg f t0 t1 = (f == 1 and (xEntOn eg t0 t1)) or gEnt != 5 and (isFront eg) and (f == 1 or (f == 2 and gEnt == 3)) and t1 > gEntT0 - (if f == 2 then 0.6 else 0.0) and t0 < gEntT1 + (if f == 2 then 0.6 else 0.0)
	-- this facade looks onto a terrace (the floor below is bigger here)
	fn isTerrace eg f =
	(
		local p
		if f < 2 or eg[6] then false
		else
		(
			p = ept eg (eg[4] / 2.0) 0 0.6
			((abs (polyArea2 gPlans[f - 1][1][1])) - (abs (polyArea2 gPlans[f][1][1]))) > 1.0 and (inFoot gPlans[f - 1][1] p.x p.y) and not (inFoot gPlans[f][1] p.x p.y)
		)
	)
	-- the front wall of floor 1 is also a wall of floor 2 (no twist / turn / step between them)
	fn frontAligned =
	(
		local ok2 = false, eg, a, b
		if gFront != undefined and gNF >= 2 then
		(
			a = gFront[1]; b = gFront[1] + gFront[2] * gFront[4]
			for eg in (edgesOf gPlans[2][1]) where not ok2 do
				if (distance eg[1] a) < 0.05 and (distance (eg[1] + eg[2] * eg[4]) b) < 0.05 then ok2 = true
		)
		ok2
	)
	-- facade grid shared by every floor: number of bays and bay width, starting gGridM from each corner
	fn gridBays eg = amax #(1, ((eg[4] - 2.0 * gGridM) / vBay + 0.5) as integer)
	fn gridW eg = (eg[4] - 2.0 * gGridM) / (gridBays eg)
	/* ================= closed solids from profiles ================= */
	-- a closed solid: the 2D profile prof (points [o, z, 0], o = out of the facade, z = height) extruded along
	-- the facade from t0 to t1, with both end caps (nothing is left open)
	fn profExtrude mid eg t0 t1 prof =
	(
		local n = prof.count, i, j, ccw, d, w, tr, t, ga, gb, gc
		ccw = (polyArea2 prof) > 0
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			d = prof[j] - prof[i]
			w = if ccw then [d.y, -d.x, 0] else [-d.y, d.x, 0]
			addQuad (ept eg t0 prof[i].y prof[i].x) (ept eg t0 prof[j].y prof[j].x) (ept eg t1 prof[j].y prof[j].x) (ept eg t1 prof[i].y prof[i].x) [t0, i * 0.2, 0] [t0, j * 0.2, 0] [t1, j * 0.2, 0] [t1, i * 0.2, 0] mid (eg[3] * w.x + [0, 0, w.y])
		)
		tr = earClip prof
		for t in tr do
		(
			ga = prof[t[1]]; gb = prof[t[2]]; gc = prof[t[3]]
			addTri (ept eg t0 ga.y ga.x) (ept eg t0 gb.y gb.x) (ept eg t0 gc.y gc.x) [ga.x, ga.y, 0] [gb.x, gb.y, 0] [gc.x, gc.y, 0] mid (-eg[2])
			addTri (ept eg t1 ga.y ga.x) (ept eg t1 gb.y gb.x) (ept eg t1 gc.y gc.x) [ga.x, ga.y, 0] [gb.x, gb.y, 0] [gc.x, gc.y, 0] mid eg[2]
		)
	)
	-- a closed solid: the plan polygon poly (world x, y) extruded from z0 to z1, with top and bottom caps
	fn planPrism mid poly z0 z1 =
	(
		local n = poly.count, i, j, ccw, d, tr, t, ga, gb, gc
		ccw = (polyArea2 poly) > 0
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			d = poly[j] - poly[i]
			addQuad (poly[i] + [0, 0, z0]) (poly[j] + [0, 0, z0]) (poly[j] + [0, 0, z1]) (poly[i] + [0, 0, z1]) [i * 0.2, z0, 0] [j * 0.2, z0, 0] [j * 0.2, z1, 0] [i * 0.2, z1, 0] mid (if ccw then [d.y, -d.x, 0] else [-d.y, d.x, 0])
		)
		tr = earClip poly
		for t in tr do
		(
			ga = poly[t[1]]; gb = poly[t[2]]; gc = poly[t[3]]
			addTri (ga + [0, 0, z1]) (gb + [0, 0, z1]) (gc + [0, 0, z1]) [ga.x, ga.y, 0] [gb.x, gb.y, 0] [gc.x, gc.y, 0] mid [0, 0, 1]
			addTri (ga + [0, 0, z0]) (gb + [0, 0, z0]) (gc + [0, 0, z0]) [ga.x, ga.y, 0] [gb.x, gb.y, 0] [gc.x, gc.y, 0] mid [0, 0, -1]
		)
	)
	-- a blade standing on the facade at tF: root on the wall, depth dd, turned by ang (deg) and thick th
	fn bladeAt mid eg tF z0 z1 dd ang th =
	(
		local base = ept eg tF 0 0.0, dir = eg[3] * (cos ang) + eg[2] * (sin ang), sd = (eg[2] * (cos ang) - eg[3] * (sin ang)) * (th / 2.0)
		planPrism mid #(base - sd, base + sd, base + dir * dd + sd, base + dir * dd - sd) z0 z1
	)
	fn shadeMid = if vShadeMat == 2 then 12 else if vShadeMat == 3 then 1 else if vShadeMat == 4 then 5 else 9
	/* ================= clearances (no part may run into another) ================= */
	-- depth of the band that hangs below the ceiling of floor f: roof cornice / frieze on the top floor,
	-- string course and classic balcony brackets of the floor above on the others
	fn topGap f =
	(
		local g = 0.04
		if f >= gNF then
		(
			if gRoof < 4 then
			(
				if vStyle == 3 then g = 0.8 - bSlabT
				else if isCls() then g = (if vStyle == 2 and vSub == 2 then 0.32 else 0.47) - bSlabT
				else if isEgy() then g = 0.22 - bSlabT
			)
			else g = 0.1
		)
		else if isCls() then g = 0.18
		(amax #(0.04, g)) + 0.06
	)
	-- highest point any opening ornament of floor f may reach (z1 = ceiling of the floor)
	fn headLim f z1 = z1 - (topGap f)
	-- highest top of the opening itself (leaves wall above it for the head ornament)
	fn openLim f z1 = (headLim f z1) - (if (isCls()) or (isEgy()) then 0.3 else 0.2)
	-- the protected entrance zone: from the ground up to the ceiling of the first floor above the entrance, over the
	-- whole entrance width plus 1.2 m each side, on any facade facing the same way as the front (also set-back ones).
	-- No balcony, terrace, terrace door or railing there: the entrance is never under a balcony.
	fn entZoneT eg =
	(
		-- the zone as #(t0, t1) on facade eg, or undefined when eg does not face the front / is far behind it
		local sh, o
		if gFront == undefined or gEnt == 5 or eg[6] or (dot eg[3] gFront[3]) < 0.9 then return undefined
		o = dot (eg[1] - gFront[1]) gFront[3]
		if o < -8.0 or o > 8.0 then return undefined
		sh = dot (eg[1] - gFront[1]) gFront[2]
		if (dot eg[2] gFront[2]) < 0.0 then return undefined
		#(gEntT0 - 1.2 - sh, gEntT1 + 1.2 - sh)
	)
	fn entZoneF f = f == 2 or (f == 3 and gEnt == 3)
	fn entReserved eg f t0 t1 =
	(
		local z, sh, x, res = false
		if not (entZoneF f) then return false
		z = entZoneT eg
		if z != undefined then
		(
			res = t1 > z[1] and t0 < z[2]
			-- the doors of the other houses (twin villa / townhouses): the same zone over each of them
			sh = gEntT0 - 1.2 - z[1]
			for x in gXE do if x[4] == 5 and t1 > x[2] - 1.2 - sh and t0 < x[3] + 1.2 - sh then res = true
		)
		res
	)

	-- spans minus the part c0..c1
	fn cutSpan spans c0 c1 =
	(
		local out = #(), sp
		for sp in spans do
		(
			if c1 <= sp[1] or c0 >= sp[2] then append out sp
			else
			(
				if c0 > sp[1] then append out #(sp[1], c0)
				if c1 < sp[2] then append out #(c1, sp[2])
			)
		)
		out
	)
	-- how far the ornaments around an opening reach beyond it on each side
	fn ornSide = (if isDeco() then 0.46 else if (isCls()) or (isEgy()) then 0.3 else if vFrames > 0 and not (bFast or gFastOv or gSafe > 0) then 0.14 else 0.0) + (if vOverhang > 0 or vLouvers > 0 then 0.22 else 0.0)
	-- wall kept clean on both sides of the entrance on the ground floor (no windows, no rustication)
	fn entClear = if gEnt == 4 and (isEgy()) then 1.9 else if gEnt == 1 or gEnt == 4 then 1.3 else 0.5
	fn inEntZone eg t0 t1 = gEnt != 5 and (isFront eg) and t1 > gEntT0 - (entClear()) and t0 < gEntT1 + (entClear())
	-- where the opening sits in its bay (facade composition): centred, golden section mirrored about the middle
	-- of the facade (still symmetric overall), pairs meeting at every second pier, or an asymmetric 3:5 rhythm
	fn compC t0 t1 b bays ww =
	(
		local bayLen = t1 - t0, c = (t0 + t1) / 2.0, g = 0.382, side = amax #(0.0, (bayLen - ww) / 2.0 - 0.15)
		case vComp of
		(
			2: c = if b >= bays / 2.0 then t1 - (amax #(bayLen * g, ww / 2.0 + 0.15)) else t0 + (amax #(bayLen * g, ww / 2.0 + 0.15))
			3: c = if (mod b 2) == 0 then c + side else c - side
			4: c = t0 + (amax #(ww / 2.0 + 0.15, amin #(bayLen - ww / 2.0 - 0.15, bayLen * (if (mod b 3) == 0 then 0.618 else 0.382))))
			default: c = c
		)
		c
	)
	-- part t0..t1 of this facade opens onto the roof of the floor below (any sample point at offset o lies on it)
	fn onTerrace eg f t0 t1 o =
	(
		local hit = false, k, p
		if f >= 2 and not eg[6] then
		(
			for k = 0 to 6 while not hit do
			(
				p = ept eg (t0 + (t1 - t0) * k / 6.0) 0 o
				if (inFoot gPlans[f - 1][1] p.x p.y) and not (inFoot gPlans[f][1] p.x p.y) then hit = true
			)
		)
		hit
	)
	-- smallest terrace / balcony depth people can use (a door may open onto it)
	fn terrMin = amax #(1.2, bRailMin)
	-- smallest balcony depth, any shape or style: 1.2 m for homes, 1.6 m for offices, shops, hotels, towers and big buildings
	fn balMin = amax #(bRailMin, (if bType == 4 or bType == 5 or bType == 6 or gNF >= 10 then 1.6 else 1.2))
	-- the forced terrace doors on this facade of floor f: #(t0, t1) in the facade's own measure
	fn terrDoorsOn eg f =
	(
		local out = #(), d, sh
		for d in gTerrDoor where d[1] == f and (dot eg[2] d[3]) > 0.999 and (abs (dot (eg[1] - d[2]) eg[3])) < 0.06 do
		(
			sh = dot (d[2] - eg[1]) eg[2]
			if d[4] + sh > 0.05 and d[5] + sh < eg[4] - 0.05 then append out #(d[4] + sh, d[5] + sh)
		)
		out
	)

	-- a door at t0..t1 of floor f may open onto the roof of the floor below only if that roof is deep enough all along it
	fn terrOK eg f t0 t1 =
	(
		-- turned / twisted floors: a door needs a roomy terrace (more depth, free floor beside it); narrow corners get none
		local turned = (isDec()) or bTwist != 0.0 or bLean != 0.0
		local isOk = f >= 2 and not eg[6] and (t1 - t0) > 0.9 and bTerrMode != 2 and bTerrDoors, k, p, o, a, b, td = amax #(1.2, bTerrMinD)
		local os = #(0.3, td * 0.5, td)
		if isOk and (entReserved eg f t0 t1) then isOk = false
		-- the terrace in front of a door is a real one: it runs on at both sides of the door (free floor beside it)
		a = amax #(0.05, t0 + 0.2 - bTerrDoorFree); b = amin #(eg[4] - 0.05, t1 - 0.2 + bTerrDoorFree)
		if isOk then for k = 0 to 4 while isOk do for o in os while isOk do
		(
			p = ept eg (a + (b - a) * k / 4.0) 0 o
			if not ((inFoot gPlans[f - 1][1] p.x p.y) and not (inFoot gPlans[f][1] p.x p.y)) then isOk = false
		)
		isOk
	)
	fn balconyAt eg f b =
	(
		local bays = gridBays eg, bayW = gridW eg, ok2, pc
		ok2 = vBalcony > 1 and f > 1 and not eg[6] and (sideOn vBalSides eg) and eg[4] >= 2 and not (isTerrace eg f) and (vBalcony != 4 or (mod f 2) == 0) and (vBalcony != 5 or (mod (b + f) 2) == 0)
		if ok2 and vBalcony != 3 then ok2 = not (entReserved eg f (gGridM + b * bayW) (gGridM + (b + 1) * bayW))
		-- no balcony on a facade you drew yourself (your openings are the facade)
		if ok2 and ((gOpF.count > 0 and eg[3].y < -0.7) or (gOpS.count > 0 and (abs eg[3].x) > 0.7)) then ok2 = false
		-- no balcony in front of the stair core (nobody steps out of a stair onto a balcony)
		if ok2 and gCoreR != undefined then
		(
			pc = ept eg (gGridM + (b + 0.5) * bayW) 0 (-1.0)
			if pc.x > gCoreR[1] - 1.5 and pc.x < gCoreR[3] + 1.5 and pc.y > gCoreR[2] - 1.5 and pc.y < gCoreR[4] + 1.5 then ok2 = false
		)
		ok2
	)

	/* ================= building parts ================= */
	-- Pharaonic opening: side jambs, lintel and a small cavetto above
	fn egyFrame eg a0 a1 w0 w1 z1 =
	(
		local top = amin #(z1 - 0.08, w1 + 0.45), hm
		ebox 13 eg (a0 - 0.14) a0 w0 w1 0 0.08
		ebox 13 eg a1 (a1 + 0.14) w0 w1 0 0.08
		if top > w1 + 0.15 then
		(
			hm = w1 + (top - w1) * 0.5
			ebox 13 eg (a0 - 0.2) (a1 + 0.2) w1 hm 0 0.1
			ebox 13 eg (a0 - 0.28) (a1 + 0.28) hm top 0 0.2
		)
	)
	-- wall piece (classic style: rusticated ground floor)
	fn wallPiece eg t0 t1 z0 z1 isG =
	(
		local zz, segs, sg
		-- nothing to build (an opening that fills its own bay)
		if t1 - t0 < 0.005 or z1 - z0 < 0.005 then return false
		ebox 1 eg t0 t1 z0 z1 (-bWallT) 0
		if isG and (clsFull()) and not (bFast or gFastOv or gSafe > 0) and (t1 - t0) > 0.2 then
		(
			-- rustication stops at the clean wall around the entrance
			segs = #(#(t0, t1))
			if gEnt != 5 and (isFront eg) then segs = cutSpan segs (gEntT0 - (entClear())) (gEntT1 + (entClear()))
			for sg in segs where sg[2] - sg[1] > 0.2 do
			(
				zz = z0 + 0.05
				while zz + 0.3 < z1 do (ebox 13 eg sg[1] sg[2] zz (zz + 0.3) 0 0.03; zz += 0.38)
			)
		)
	)
	-- wall around the entrance span (fills partial bays next to it)
	fn fillAround eg t0 t1 z0 z1 isG =
	(
		-- the wall around the openings of the entrances on this part (main + extra ones on the ground floor)
		local sp = #(#(t0, t1)), x, q
		if (isFront eg) and gEnt != 5 then sp = cutSpan sp gEntT0 gEntT1
		if gNF < 2 or z0 < (levelOf 2) - 0.05 then for x in gXE where x[1][1] == eg[1] and x[1][2] == eg[2] do sp = cutSpan sp x[2] x[3]
		for q in sp where q[2] - q[1] > 0.005 do wallPiece eg q[1] q[2] z0 z1 isG
	)
	-- railing along a facade line: outer face at o
	fn railRun eg t0 t1 y o st h =
	(
		local t
		if t1 - t0 > 0.05 then
		(
			if st == 4 and (bFast or gFastOv or gSafe > 0) then st = 2
			case st of
			(
				1:
				(
					-- glass held in a metal base channel, with slim posts and a handrail
					ebox 3 eg t0 t1 y (y + 0.12) (o - 0.07) (o + 0.01)
					ebox 2 eg t0 t1 (y + 0.12) (y + h - 0.05) (o - 0.045) (o - 0.025)
					ebox 3 eg t0 t1 (y + h - 0.05) (y + h) (o - 0.06) (o + 0.01)
					if not (bFast or gFastOv or gSafe > 0) then (t = t0; while t <= t1 + 0.01 do (ebox 3 eg (amax #(t0, t - 0.025)) (amin #(t1, t + 0.025)) (y + 0.12) (y + h - 0.05) (o - 0.06) (o - 0.01); t += amax #(0.9, (t1 - t0) / (amax #(1, ((t1 - t0) / 1.5) as integer)))))
				)
				3:
				(
					if not (bFast or gFastOv or gSafe > 0) then (t = t0; while t <= t1 - 0.02 do (ebox 3 eg t (t + 0.025) (y + 0.05) (y + h) (o - 0.04) (o - 0.015); t += 0.15))
					ebox 3 eg t0 t1 (y + h - 0.05) (y + h) (o - 0.06) o
					ebox 3 eg t0 t1 (y + 0.05) (y + 0.1) (o - 0.05) (o - 0.01)
				)
				4:
				(
					ebox 13 eg t0 t1 y (y + 0.12) (o - 0.2) o
					ebox 13 eg t0 t1 (y + h - 0.12) (y + h) (o - 0.22) (o + 0.02)
					t = t0 + 0.15
					while t <= t1 - 0.1 do (prism 13 (ept eg t 0 (o - 0.1)) 0.06 (y + 0.12) (y + h - 0.12) 6; t += 0.25)
				)
				default: ebox 1 eg t0 t1 y (y + h) (o - 0.15) o
			)
		)
	)
	-- door in an opening t0..t1, z0..z1, door plane at -rec
	fn doorUnit eg t0 t1 z0 z1 st rec =
	(
		local o = -rec, fr = 0.06, ti0, ti1, zt, w, m, lw, k, a, b, r, c, i
		ebox 3 eg t0 (t0 + fr) z0 z1 (o - 0.06) (o + 0.06)
		ebox 3 eg (t1 - fr) t1 z0 z1 (o - 0.06) (o + 0.06)
		ebox 3 eg t0 t1 (z1 - fr) z1 (o - 0.06) (o + 0.06)
		ti0 = t0 + fr; ti1 = t1 - fr; zt = z1 - fr; w = ti1 - ti0; m = (ti0 + ti1) / 2.0
		case st of
		(
			2:
			(
				-- French doors: two glazed leaves with muntins
				for k = 1 to 2 do
				(
					a = if k == 1 then ti0 else m; b = if k == 1 then m else ti1
					ebox 3 eg a (a + 0.08) z0 zt (o - 0.03) (o + 0.03); ebox 3 eg (b - 0.08) b z0 zt (o - 0.03) (o + 0.03)
					ebox 3 eg a b (zt - 0.08) zt (o - 0.03) (o + 0.03); ebox 3 eg a b z0 (z0 + 0.15) (o - 0.03) (o + 0.03)
					ebox 2 eg (a + 0.08) (b - 0.08) (z0 + 0.15) (zt - 0.08) (o - 0.01) (o + 0.01)
					for i = 1 to 2 do (c = z0 + 0.15 + (zt - z0 - 0.23) * i / 3.0; ebox 3 eg (a + 0.08) (b - 0.08) (c - 0.02) (c + 0.02) (o - 0.02) (o + 0.02))
				)
			)
			3:
			(
				-- single glazed leaf + fixed side light
				lw = amin #(1.0, w * 0.55)
				ebox 3 eg ti0 (ti0 + 0.07) z0 zt (o - 0.03) (o + 0.03); ebox 3 eg (ti0 + lw - 0.07) (ti0 + lw) z0 zt (o - 0.03) (o + 0.03)
				ebox 2 eg (ti0 + 0.07) (ti0 + lw - 0.07) z0 zt (o - 0.01) (o + 0.01)
				ebox 3 eg (ti0 + lw + 0.04) (ti0 + lw + 0.1) z0 zt (o - 0.04) (o + 0.04)
				ebox 2 eg (ti0 + lw + 0.1) ti1 z0 zt (o - 0.01) (o + 0.01)
				ebox 3 eg (ti0 + lw - 0.2) (ti0 + lw - 0.17) (z0 + 0.95) (z0 + 1.15) (o + 0.03) (o + 0.08)
			)
			4:
			(
				-- solid wood double door with raised panels and handles
				ebox 12 eg ti0 (m - 0.005) z0 zt (o - 0.03) (o + 0.03); ebox 12 eg (m + 0.005) ti1 z0 zt (o - 0.03) (o + 0.03)
				if not (bFast or gFastOv or gSafe > 0) then for k = 1 to 2 do
				(
					a = if k == 1 then ti0 + 0.12 else m + 0.12; b = if k == 1 then m - 0.12 else ti1 - 0.12
					ebox 12 eg a b (z0 + 0.2) (z0 + (zt - z0) * 0.45) (o + 0.03) (o + 0.05)
					ebox 12 eg a b (z0 + (zt - z0) * 0.52) (zt - 0.2) (o + 0.03) (o + 0.05)
				)
				ebox 3 eg (m - 0.12) (m - 0.09) (z0 + 0.95) (z0 + 1.25) (o + 0.03) (o + 0.09); ebox 3 eg (m + 0.09) (m + 0.12) (z0 + 0.95) (z0 + 1.25) (o + 0.03) (o + 0.09)
			)
			5:
			(
				-- large pivot door with a long handle bar
				ebox 12 eg ti0 ti1 z0 zt (o - 0.03) (o + 0.03)
				ebox 3 eg (ti0 + 0.25) (ti0 + 0.29) (z0 + 0.6) (amin #(zt - 0.3, z0 + 1.9)) (o + 0.03) (o + 0.09)
			)
			6:
			(
				-- automatic sliding glass doors under a transom box
				ebox 3 eg ti0 ti1 (zt - 0.3) zt (o - 0.06) (o + 0.06)
				ebox 2 eg ti0 (m + 0.03) z0 (zt - 0.3) (o - 0.04) (o - 0.02); ebox 2 eg (m - 0.03) ti1 z0 (zt - 0.3) o (o + 0.02)
				ebox 3 eg (m - 0.03) (m + 0.03) z0 (zt - 0.3) (o - 0.05) (o + 0.03)
			)
			7:
			(
				-- revolving door: glass drum, four wings and a top drum, fixed glass on both sides
				r = amin #(w / 2.0, 1.4)
				-- the drum is centred on the door line (half in, half out of the wall), not standing in front of it
				c = ept eg m 0 o
				prism 2 c r z0 (z0 + 2.4) 16
				prism 3 c (r + 0.05) (z0 + 2.4) (z0 + 2.7) 16
				ebox 2 eg (m - r + 0.05) (m + r - 0.05) z0 (z0 + 2.3) (o - 0.02) (o + 0.02)
				ebox 2 eg (m - 0.02) (m + 0.02) z0 (z0 + 2.3) (o - r + 0.05) (o + r - 0.05)
				ebox 3 eg (m - 0.05) (m + 0.05) z0 (z0 + 2.4) (o - 0.05) (o + 0.05)
				if m - r > ti0 + 0.05 then (ebox 2 eg ti0 (m - r) z0 zt (o - 0.01) (o + 0.01); ebox 2 eg (m + r) ti1 z0 zt (o - 0.01) (o + 0.01))
				if zt > z0 + 2.75 then ebox 2 eg ti0 ti1 (z0 + 2.75) zt (o - 0.01) (o + 0.01)
			)
			default:
			(
				-- 1: double glass doors (sliding / swing)
				ebox 2 eg ti0 (m + 0.03) z0 zt (o - 0.04) (o - 0.02); ebox 2 eg (m - 0.03) ti1 z0 zt o (o + 0.02)
				ebox 3 eg (m - 0.03) (m + 0.03) z0 zt (o - 0.05) (o + 0.03)
				ebox 3 eg (m - 0.15) (m - 0.12) (z0 + 0.9) (z0 + 1.3) (o + 0.02) (o + 0.07); ebox 3 eg (m + 0.12) (m + 0.15) (z0 + 0.9) (z0 + 1.3) (o + 0.02) (o + 0.07)
			)
		)
	)
	-- window opening with walls around it: kind 1 rectangle, 2 round arch, 3 pointed arch
	fn winOpening eg t0 t1 z0 z1 a0 a1 w0 w1 kind isG =
	(
		local rt, rz, ws, ws2, pointed = kind == 3
		wallPiece eg t0 t1 z0 w0 isG
		wallPiece eg t0 t1 w1 z1 isG
		wallPiece eg t0 a0 w0 w1 isG
		wallPiece eg a1 t1 w0 w1 isG
		if kind == 1 then (ebox 2 eg a0 a1 w0 w1 (-vReveal - 0.02) (-vReveal); ws = w1)
		else
		(
			rt = (a1 - a0) / 2.0
			rz = if pointed then amin #(rt * 1.25, (w1 - w0) * 0.5) else amin #(rt, (w1 - w0) * 0.45)
			ws = w1 - rz
			ebox 2 eg a0 a1 w0 ws (-vReveal - 0.02) (-vReveal)
			archSpandrel 1 eg a0 a1 ws rz w1 (-bWallT) 0 pointed
			archGlass 2 eg a0 a1 ws rz (-vReveal - 0.01) pointed
			-- transom at the springing line: the opening leaves below, the fixed arched light above
			if (a1 - a0) > 0.4 then
			(
				ebox 3 eg a0 a1 (ws - 0.04) (ws + 0.04) (-vReveal - 0.05) (-vReveal + 0.03)
				-- the middle bar carries on up to the crown of the fixed light
				if not (bFast or gFastOv or gSafe > 0) and (a1 - a0) > 0.7 then ebox 3 eg ((a0 + a1) / 2.0 - 0.02) ((a0 + a1) / 2.0 + 0.02) (ws + 0.04) (ws + rz * 0.97) (-vReveal - 0.04) (-vReveal + 0.01)
			)
		)
		-- frame and leaves: a thin frame, a middle mullion, and a top light above the leaves
		if vWinSplit > 1 and not (bFast or gFastOv or gSafe > 0) and (a1 - a0) > 0.6 and (w1 - w0) > 0.6 then
		(
			ebox 3 eg a0 (a0 + 0.05) w0 ws (-vReveal - 0.04) (-vReveal + 0.02)
			ebox 3 eg (a1 - 0.05) a1 w0 ws (-vReveal - 0.04) (-vReveal + 0.02)
			ebox 3 eg a0 a1 w0 (w0 + 0.05) (-vReveal - 0.04) (-vReveal + 0.02)
			if kind == 1 then ebox 3 eg a0 a1 (w1 - 0.05) w1 (-vReveal - 0.04) (-vReveal + 0.02)
			ws2 = if vWinSplit == 3 and (ws - w0) > 1.4 then ws - (ws - w0) * 0.25 else ws
			if vWinSplit == 3 and ws2 < ws then ebox 3 eg a0 a1 (ws2 - 0.025) (ws2 + 0.025) (-vReveal - 0.04) (-vReveal + 0.02)
			ebox 3 eg ((a0 + a1) / 2.0 - 0.025) ((a0 + a1) / 2.0 + 0.025) w0 ws2 (-vReveal - 0.04) (-vReveal + 0.02)
		)
	)
	-- classic window surround: architrave, sill with brackets, pediment or cornice with keystone
	-- z1 = the highest point the head may reach (headLim); each part is built only at a size that fits
	fn classicSurround eg a0 a1 w0 w1 z0 z1 b f =
	(
		local ft = 0.14, ph, tm = (a0 + a1) / 2.0, topLim = z1, hb = w1 + ft
		ebox 13 eg (a0 - ft) a0 w0 w1 0 0.06; ebox 13 eg a1 (a1 + ft) w0 w1 0 0.06
		if hb <= topLim + 0.05 then ebox 13 eg (a0 - ft) (a1 + ft) w1 hb 0 0.06
		-- sill and brackets only where there is room above the floor band
		if w0 - 0.12 >= z0 + 0.05 then ebox 13 eg (a0 - 0.2) (a1 + 0.2) (w0 - 0.1) w0 0 0.15
		if not (bFast or gFastOv or gSafe > 0) and w0 - 0.32 >= z0 + 0.05 then (ebox 13 eg (a0 - 0.1) (a0 + 0.02) (w0 - 0.3) (w0 - 0.1) 0 0.1; ebox 13 eg (a1 - 0.02) (a1 + 0.1) (w0 - 0.3) (w0 - 0.1) 0 0.1)
		-- head: pediment (every other window) or cornice cap with keystone, sized to the free space
		ph = amin #(0.6, (a1 - a0) * 0.3, topLim - (hb + 0.12))
		if (mod (b + f) 2) == 0 and ph >= 0.2 and (clsFull()) then
		(
			ebox 13 eg (a0 - 0.25) (a1 + 0.25) hb (hb + 0.12) 0 0.2
			triPrism 13 eg (a0 - 0.25) (a1 + 0.25) (hb + 0.12) ph 0 0.16
		)
		else if hb + 0.15 <= topLim then
		(
			ebox 13 eg (a0 - 0.25) (a1 + 0.25) hb (hb + 0.15) 0 0.2
			ebox 13 eg (tm - 0.12) (tm + 0.12) (w1 - 0.05) (hb + 0.05) 0 0.1
		)
	)
	-- Mediterranean shutters on both sides of a window
	-- lim0..lim1: the wall the shutters may cover (they shrink to fit, and are left out when there is no room)
	fn shutters eg a0 a1 w0 w1 lim0 lim1 =
	(
		local sw = amin #((a1 - a0) / 2.0, a0 - lim0 - 0.05, lim1 - a1 - 0.05), k, zz
		if sw < 0.2 then return false
		ebox 12 eg (a0 - sw) (a0 - 0.02) w0 w1 0.02 0.05; ebox 12 eg (a1 + 0.02) (a1 + sw) w0 w1 0.02 0.05
		if not (bFast or gFastOv or gSafe > 0) then for k = 1 to 5 do
		(
			zz = w0 + (w1 - w0) * k / 6.0
			ebox 12 eg (a0 - sw) (a0 - 0.02) (zz - 0.02) (zz + 0.02) 0.05 0.07; ebox 12 eg (a1 + 0.02) (a1 + sw) (zz - 0.02) (zz + 0.02) 0.05 0.07
		)
	)
	-- rolling shutter in front of an opening a0..a1, z0..z1 (curtain plane at o): guide rails, motor box, slats down to
	-- the open % (100 = fully rolled up), bottom bar. typ: 1 solid slats, 2 perforated, 3 open grille
	fn rollShutter eg a0 a1 z0 z1 o typ openPct =
	(
		local zc = z1 - (z1 - z0) * (1.0 - openPct / 100.0), z, z2, k = 0, t, mid = if typ == 2 then 10 else 9
		ebox 9 eg (a0 - 0.07) a0 z0 z1 (o - 0.05) (o + 0.06)
		ebox 9 eg a1 (a1 + 0.07) z0 z1 (o - 0.05) (o + 0.06)
		if bShutBox then ebox 9 eg (a0 - 0.07) (a1 + 0.07) z1 (z1 + 0.3) (o - 0.08) (o + 0.22)
		if zc < z1 - 0.03 then
		(
			if (bFast or gFastOv or gSafe > 0) then ebox mid eg a0 a1 zc z1 o (o + 0.03)
			else if typ == 3 then
			(
				t = a0 + 0.06
				while t < a1 - 0.03 do (ebox 9 eg (t - 0.008) (t + 0.008) zc z1 o (o + 0.016); t += 0.12)
				z = zc + 0.25
				while z < z1 - 0.05 do (ebox 9 eg a0 a1 (z - 0.015) (z + 0.015) (o + 0.016) (o + 0.03); z += 0.3)
			)
			else
			(
				z = zc
				while z < z1 - 0.001 do
				(
					z2 = amin #(z1, z + 0.1)
					ebox mid eg a0 a1 z (z2 - 0.006) (o + (if (mod k 2) == 0 then 0.0 else 0.006)) (o + 0.03)
					z = z2; k += 1
				)
			)
		)
		-- bottom bar with a handle
		ebox 9 eg a0 a1 (zc - 0.06) zc (o - 0.01) (o + 0.05)
		if not (bFast or gFastOv or gSafe > 0) then ebox 9 eg ((a0 + a1) / 2.0 - 0.1) ((a0 + a1) / 2.0 + 0.1) (zc - 0.05) (zc - 0.02) (o + 0.05) (o + 0.09)
	)
	-- garage doors: on the ground floor of the front, in the bays farthest from the entrance
	-- twin villa / townhouses: the houses side by side along the front, each with its own entrance (and garage),
	-- mirrored about the party wall between each pair
	fn houseN =
	(
		local n = 1
		-- (a radical form too, when its doors are cut into the form: every house gets its own)
		if gFront != undefined and bEnt != 5 then
		(
			if bType == 30 then n = 2 else if bType == 31 then n = amax #(2, (gFront[4] / 6.0 + 0.5) as integer)
			if gFront[4] < n * 5.0 then n = 1
		)
		n
	)
	-- the door of house k (0 = the first, the main entrance): #(t0, t1) along the front
	fn houseDoor k =
	(
		local nH = houseN(), hw, a, b, ev, tw, t0
		hw = gFront[4] / nH; a = k * hw; b = a + hw; ev = (k / 2) * 2 == k
		tw = amin #(bEntW, amax #(1.0, hw * 0.3))
		if bTwinLay == 2 then (t0 = if ev then a + 1.6 else b - 1.6 - tw)
		else (t0 = if ev then b - 1.45 - tw else a + 1.45)
		#(t0, t0 + tw)
	)
	-- one garage for each house: the free bay nearest its side (outside, or by the party wall)
	fn garageHouse eg b bays =
	(
		local nH = houseN(), hw, gbw = gridW eg, c, k, a, bb, ev, i, t0, t1, best = -1, bdst = 1e9, sideE, okB, d, j, cl = entClear()
		hw = eg[4] / nH
		c = gGridM + (b + 0.5) * gbw
		k = amax #(0, amin #(nH - 1, (c / hw) as integer))
		a = k * hw; bb = a + hw; ev = (k / 2) * 2 == k
		sideE = if bTwinLay == 2 then (if ev then bb else a) else (if ev then a else bb)
		for i = 0 to bays - 1 do
		(
			t0 = gGridM + i * gbw; t1 = t0 + gbw
			okB = t0 >= a + 0.15 and t1 <= bb - 0.15
			for j = 0 to nH - 1 while okB do (d = houseDoor j; if t1 > d[1] - cl and t0 < d[2] + cl then okB = false)
			if okB and (abs ((t0 + t1) / 2.0 - sideE)) < bdst then (bdst = abs ((t0 + t1) / 2.0 - sideE); best = i)
		)
		b == best
	)
	fn garageCount eg = if bGarageN > 0 and (isFront eg) and not (bGround >= 3 and bGround <= 5) then bGarageN else 0
	fn garageAt eg b bays =
	(
		local n = garageCount eg, t0 = gGridM + b * (gridW eg), t1 = t0 + (gridW eg), right
		if n == 0 or (inEntZone eg t0 t1) then false
		else if houseN() > 1 then garageHouse eg b bays
		else
		(
			right = ((gEntT0 + gEntT1) / 2.0) < eg[4] / 2.0
			if right then b >= bays - n else b < n
		)
	)
	-- ramp in front of a garage door, from the street up to the floor zf
	fn garageRamp eg a0 a1 zf =
	(
		if zf > 0.05 then profExtrude 6 eg (a0 - 0.1) (a1 + 0.1) #([0, 0.0, 0], [amin #(4.0, amax #(1.0, zf * 6.0)), 0.0, 0], [0, zf, 0])
	)
	-- a garage door in the wall bay t0..t1 of the ground floor (z0 floor level, z1 ceiling): the door stands on the ground
	fn garageWall eg t0 t1 z0 z1 isG =
	(
		local gw = amin #(bGarageW, t1 - t0 - 0.5), c = (t0 + t1) / 2.0, a0, a1, gh
		a0 = c - gw / 2.0; a1 = c + gw / 2.0
		gh = amin #(z0 + bGarageH, (headLim 1 z1) - 0.35)
		wallPiece eg t0 a0 z0 z1 isG; wallPiece eg a1 t1 z0 z1 isG
		wallPiece eg a0 a1 gh z1 isG
		-- the garage inside (dark), jambs, the door and a ramp from the street up to the floor
		ebox 15 eg a0 a1 z0 gh (-3.0) (-2.97)
		ebox 1 eg (a0 - 0.12) a0 z0 gh 0 0.06; ebox 1 eg a1 (a1 + 0.12) z0 gh 0 0.06
		rollShutter eg a0 a1 z0 (gh - (if bShutBox then 0.32 else 0.0)) (-0.12) 1 bShutOpen
		garageRamp eg a0 a1 z0
	)
	-- classic French window: tall opening from the floor, two leaves with small panes, a transom and a fixed light
	-- (square, round or segmental head), architrave, keystone, cornice or pediment, Juliet balcony and shutters
	fn frenchWin eg t0 t1 z0 z1 a0 a1 w0 w1 isG f lim0 lim1 =
	(
		local rt = (a1 - a0) / 2.0, rz = 0.0, ws, tr, c = (a0 + a1) / 2.0, k, zz, kh, ph = 0.0, crH, topZ, ro = -vReveal - 0.04, rf = -vReveal + 0.02
		-- room for the head ornaments under the floor above
		kh = if vFrHead > 1 or vFrCrown == 4 then 0.28 else 0.16
		if vFrCrown == 3 then ph = amin #(0.5, (a1 - a0 + 0.6) * 0.2)
		crH = kh + (if vFrCrown == 2 then 0.14 else if vFrCrown == 3 then 0.14 + ph else 0.0)
		w1 = amin #(w1, (headLim f z1) - crH - 0.02)
		if w1 - w0 < 1.2 then (winOpening eg t0 t1 z0 z1 a0 a1 w0 (amax #(w0 + 0.6, w1)) 1 isG; return false)
		if vFrHead == 2 then rz = amin #(rt, (w1 - w0) * 0.35) else if vFrHead == 3 then rz = amin #(rt * 0.35, (w1 - w0) * 0.2)
		ws = w1 - rz
		wallPiece eg t0 t1 z0 w0 isG; wallPiece eg t0 t1 w1 z1 isG; wallPiece eg t0 a0 w0 w1 isG; wallPiece eg a1 t1 w0 w1 isG
		ebox 2 eg a0 a1 w0 ws (-vReveal - 0.02) (-vReveal)
		if rz > 0.05 then (archSpandrel 1 eg a0 a1 ws rz w1 (-bWallT) 0 false; archGlass 2 eg a0 a1 ws rz (-vReveal - 0.01) false)
		-- frame, transom, leaves
		tr = if rz > 0.05 then ws else w1 - (amin #(0.6, (w1 - w0) * 0.2))
		ebox 3 eg a0 (a0 + 0.06) w0 ws ro rf; ebox 3 eg (a1 - 0.06) a1 w0 ws ro rf
		ebox 3 eg a0 a1 w0 (w0 + 0.08) ro rf
		if rz <= 0.05 then ebox 3 eg a0 a1 (w1 - 0.06) w1 ro rf
		ebox 3 eg a0 a1 (tr - 0.05) (tr + 0.05) ro rf
		ebox 3 eg (c - 0.035) (c + 0.035) w0 tr ro rf
		if rz > 0.05 then ebox 3 eg (c - 0.02) (c + 0.02) tr (ws + rz * 0.97) ro rf
		if vFrBars and not (bFast or gFastOv or gSafe > 0) then
		(
			for k in #(a0 + rt * 0.5, a1 - rt * 0.5) do ebox 3 eg (k - 0.015) (k + 0.015) (w0 + 0.08) (tr - 0.05) ro (rf - 0.02)
			zz = w0 + 0.55
			while zz < tr - 0.25 do (ebox 3 eg a0 a1 (zz - 0.015) (zz + 0.015) ro (rf - 0.02); zz += 0.5)
			if rz <= 0.05 then for k in #(a0 + rt * 0.5, c, a1 - rt * 0.5) do ebox 3 eg (k - 0.015) (k + 0.015) (tr + 0.05) (w1 - 0.06) ro (rf - 0.02)
		)
		-- architrave around the opening, keystone, crown
		ebox 13 eg (a0 - 0.16) a0 (w0 - (if w0 > z0 + 0.1 then 0.0 else 0.0)) ws 0 0.06
		ebox 13 eg a1 (a1 + 0.16) w0 ws 0 0.06
		if rz > 0.05 then archSpandrel 13 eg (a0 - 0.16) (a1 + 0.16) ws (rz + 0.16) (w1 + 0.16) 0 0.06 false
		else ebox 13 eg (a0 - 0.16) (a1 + 0.16) w1 (w1 + 0.16) 0 0.06
		topZ = w1 + 0.16
		if vFrHead > 1 or vFrCrown == 4 then (ebox 13 eg (c - 0.13) (c + 0.13) (w1 - 0.08) (w1 + 0.28) 0 0.11; topZ = w1 + 0.28)
		if vFrCrown == 2 or vFrCrown == 3 then
		(
			ebox 13 eg (a0 - 0.32) (a1 + 0.32) topZ (topZ + 0.14) 0 0.2
			if vFrCrown == 3 then triPrism 13 eg (a0 - 0.32) (a1 + 0.32) (topZ + 0.14) ph 0 0.18
		)
		-- Juliet balcony: a low railing in front of the opening, closed back to the wall at both ends
		if vFrJuliet then
		(
			ebox 13 eg (a0 - 0.2) (a1 + 0.2) (w0 - 0.1) w0 0 0.34
			railRun eg (a0 - 0.15) (a1 + 0.15) w0 0.3 (if vRail == 1 then 3 else vRail) 0.95
			railRun #(ept eg (a0 - 0.15) 0 0.0, eg[3], -eg[2]) 0 0.3 w0 0 (if vRail == 1 then 3 else vRail) 0.95
			railRun #(ept eg (a1 + 0.15) 0 0.0, eg[3], eg[2]) 0 0.3 w0 0 (if vRail == 1 then 3 else vRail) 0.95
		)
		else if w0 > z0 + 0.1 then ebox 13 eg (a0 - 0.22) (a1 + 0.22) (w0 - 0.08) w0 0 0.12
		if vFrShut then shutters eg (a0 - 0.16) (a1 + 0.16) w0 ws lim0 lim1
	)
	-- mashrabiya: 1 flat lattice, 2 projecting box (rawshan), 3 vertical slats, 4 horizontal slats, 5 full-height screen
	-- z1 = highest point it may reach (headLim): margin, cap and base shrink to fit; too little room = not built
	-- a straight bar from a to b ([along, height] on facade eg), w wide, from depth o0 to o1 (a closed box)
	fn barBox eg a b w o0 o1 mid =
	(
		local d = b - a, L = length d, u, n, c, p, q, k
		if L < 0.01 then return false
		u = d / L; n = [-u.y, u.x, 0] * (w / 2.0)
		c = #(a - n, b - n, b + n, a + n)
		p = for q in c collect (ept eg q.x q.y o0)
		q = for k in c collect (ept eg k.x k.y o1)
		addQuad q[1] q[2] q[3] q[4] [0, 0, 0] [L, 0, 0] [L, w, 0] [0, w, 0] mid eg[3]
		addQuad p[4] p[3] p[2] p[1] [0, 0, 0] [L, 0, 0] [L, w, 0] [0, w, 0] mid (-eg[3])
		for k = 1 to 4 do
		(
			local j = if k == 4 then 1 else k + 1, nn = normalize (cross (p[j] - p[k]) (q[k] - p[k]))
			addQuad p[k] p[j] q[j] q[k] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid nn
		)
	)
	-- the line through point pt with direction dv, cut to the rectangle t0..t1 x z0..z1: #(a, b) or undefined
	fn clipLine pt dv t0 t1 z0 z1 =
	(
		local lo = -1e9, hi = 1e9, r = undefined
		if (abs dv.x) < 1e-6 then (if pt.x < t0 or pt.x > t1 then return undefined) else (local a1 = (t0 - pt.x) / dv.x, a2 = (t1 - pt.x) / dv.x; lo = amax #(lo, amin #(a1, a2)); hi = amin #(hi, amax #(a1, a2)))
		if (abs dv.y) < 1e-6 then (if pt.y < z0 or pt.y > z1 then return undefined) else (local b1 = (z0 - pt.y) / dv.y, b2 = (z1 - pt.y) / dv.y; lo = amax #(lo, amin #(b1, b2)); hi = amin #(hi, amax #(b1, b2)))
		if hi - lo > 0.05 then r = #(pt + dv * lo, pt + dv * hi)
		r
	)
	-- an Islamic geometric screen built as real bars (not a picture): a square grid with both diagonals through
	-- its nodes (the eight-pointed star lattice), framed, on facade eg at t0..t1 x z0..z1, depth o0..o1
	fn islamicPanel eg t0 t1 z0 z1 o0 o1 mid cell =
	(
		local c = amax #(0.15, cell), w = c * 0.12, k, ln, n, dv
		if t1 - t0 < 0.3 or z1 - z0 < 0.3 then return false
		-- the frame
		barBox eg [t0, z0, 0] [t1, z0, 0] (w * 1.6) o0 o1 mid; barBox eg [t0, z1, 0] [t1, z1, 0] (w * 1.6) o0 o1 mid
		barBox eg [t0, z0, 0] [t0, z1, 0] (w * 1.6) o0 o1 mid; barBox eg [t1, z0, 0] [t1, z1, 0] (w * 1.6) o0 o1 mid
		n = ((amax #(t1 - t0, z1 - z0)) / c) as integer + 2
		for k = -n to n * 2 do
		(
			for dv in #([0, 1, 0], [1, 0, 0], normalize [1, 1, 0], normalize [1, -1, 0]) do
			(
				ln = clipLine [t0 + k * c, z0 + (if dv.x == 1 and dv.y == 0 then k * c else 0.0), 0] dv t0 t1 z0 z1
				if dv.x == 1 and dv.y == 0 then ln = clipLine [t0, z0 + k * c, 0] dv t0 t1 z0 z1
				if ln != undefined then barBox eg ln[1] ln[2] w o0 o1 mid
			)
		)
	)
	-- the entrance door height that fits the ground floor: 0.75 m stays above it for the canopy (0.2 m clear) and
	-- the beam, so no canopy or cover ever comes lower than the top of the door
	fn entDH = amax #(2.1, amin #(bEntH, (heightOf 1) - bSlabT - 0.75))
	fn mashUnit eg t0 t1 a0 a1 w0 w1 z0 z1 =
	(
		local m = vMashMargin, out = vMashOut, b0, b1, h0, h1, t, zz, capT = 0.0, baseB = 0.03
		if vMashStyle == 2 then (capT = 0.22; baseB = 0.2)
		m = amin #(m, (a0 - t0) - 0.05, (t1 - a1) - 0.05)
		m = amax #(0.0, m)
		b0 = a0 - m; b1 = a1 + m
		h1 = amin #(w1 + m, z1 - capT)
		h0 = amax #(w0 - m, z0 + baseB)
		if vMashStyle == 5 then (h0 = z0; h1 = z1)
		if h1 - h0 < 0.5 or b1 - b0 < 0.3 then return false
		-- contemporary styles: not a wooden lattice but a geometric screen (Islamic geometry in white stone / metal bars)
		if vStyle != 3 and bPatMethod == 1 and (vMashStyle == 1 or vMashStyle == 2 or vMashStyle == 5) then
		(
			islamicPanel eg b0 b1 h0 h1 out (out + 0.06) 13 (amax #(0.35, (b1 - b0) / 4.0))
			return true
		)
		case vMashStyle of
		(
			2:
			(
				ebox 5 eg (b0 - 0.05) (b1 + 0.05) (h0 - 0.18) h0 0 (out + 0.08)
				ebox 5 eg (b0 - 0.1) (b1 + 0.1) h1 (h1 + 0.22) 0 (out + 0.14)
				ebox 10 eg b0 b1 h0 h1 out (out + 0.04)
				ebox 10 eg b0 (b0 + 0.04) h0 h1 0 out; ebox 10 eg (b1 - 0.04) b1 h0 h1 0 out
			)
			3: (t = b0; while t <= b1 - 0.04 do (ebox 5 eg t (t + 0.04) h0 h1 out (out + 0.06); t += 0.12); ebox 5 eg b0 b1 (h1 - 0.05) h1 0 (out + 0.06); ebox 5 eg b0 b1 h0 (h0 + 0.05) 0 (out + 0.06))
			4: (zz = h0; while zz <= h1 - 0.04 do (ebox 5 eg b0 b1 zz (zz + 0.04) out (out + 0.06); zz += 0.12); ebox 5 eg b0 (b0 + 0.05) h0 h1 0 (out + 0.06); ebox 5 eg (b1 - 0.05) b1 h0 h1 0 (out + 0.06))
			5: (ebox 10 eg t0 t1 h0 h1 out (out + 0.04); ebox 5 eg t0 t1 (h1 - 0.06) h1 0 (out + 0.06))
			default: ebox 10 eg b0 b1 h0 h1 out (out + 0.04)
		)
	)
	-- which windows get a mashrabiya: a clear pattern, never a single one that looks misplaced
	fn mashPick b f =
	(
		local r = random 0.0 100.0, ok2 = false
		case vMashPat of
		(
			2: ok2 = true
			3: ok2 = (mod b 3) == 1
			4: ok2 = (mod b 2) == 0
			5: ok2 = r < vMashCover
			default: ok2 = (mod (b + f) 2) == 0
		)
		ok2
	)
	-- shading for one opening
	fn shading eg f a0 a1 w0 w1 isDoor =
	(
		local k, i, yy, tt, sm, h0, h1, cs, sn, om
		if f > 1 and (sideOn vShadeSides eg) then
		(
			sm = shadeMid()
			h0 = amax #(0.0, a0 - 0.2); h1 = amin #(eg[4], a1 + 0.2)
			if vOverhang > 0 then
			(
				-- overhang shapes: flat, box with side fins, full frame, sloped, slatted
				case vOverType of
				(
					2: (ebox sm eg h0 h1 (w1 + 0.05) (w1 + 0.15) 0 vOverhang; ebox sm eg h0 (h0 + 0.08) w0 (w1 + 0.05) 0 vOverhang; ebox sm eg (h1 - 0.08) h1 w0 (w1 + 0.05) 0 vOverhang)
					3: (ebox sm eg h0 h1 (w1 + 0.05) (w1 + 0.15) 0 vOverhang; ebox sm eg h0 h1 (w0 - 0.15) (w0 - 0.05) 0 vOverhang; ebox sm eg h0 (h0 + 0.08) (w0 - 0.05) (w1 + 0.05) 0 vOverhang; ebox sm eg (h1 - 0.08) h1 (w0 - 0.05) (w1 + 0.05) 0 vOverhang)
					4: profExtrude sm eg h0 h1 #([0, w1 + 0.35, 0], [0, w1 + 0.2, 0], [vOverhang, w1 + 0.02, 0], [vOverhang, w1 + 0.1, 0])
					5:
					(
						ebox sm eg h0 (h0 + 0.06) (w1 + 0.05) (w1 + 0.15) 0 vOverhang; ebox sm eg (h1 - 0.06) h1 (w1 + 0.05) (w1 + 0.15) 0 vOverhang
						yy = 0.05
						while yy < vOverhang do (ebox sm eg (h0 + 0.06) (h1 - 0.06) (w1 + 0.08) (w1 + 0.13) yy (amin #(vOverhang, yy + 0.08)); yy += 0.2)
					)
					default: ebox sm eg h0 h1 (w1 + 0.05) (w1 + 0.15) 0 vOverhang
				)
			)
			-- horizontal louvers: slats tilted by vLouvAng
			if vLouvers > 0 and not (bFast or gFastOv or gSafe > 0) and not isDoor then
			(
				k = vLouvers
				for i = 1 to k do
				(
					yy = w0 + (w1 - w0) * i / (k + 1.0)
					cs = cos vLouvAng; sn = sin vLouvAng; om = 0.05 + vLouverD / 2.0
					profExtrude sm eg a0 a1 #([om - cs * vLouverD / 2.0 + sn * 0.025, yy - sn * vLouverD / 2.0 - cs * 0.025, 0], [om + cs * vLouverD / 2.0 + sn * 0.025, yy + sn * vLouverD / 2.0 - cs * 0.025, 0], [om + cs * vLouverD / 2.0 - sn * 0.025, yy + sn * vLouverD / 2.0 + cs * 0.025, 0], [om - cs * vLouverD / 2.0 - sn * 0.025, yy - sn * vLouverD / 2.0 + cs * 0.025, 0])
				)
			)
			-- vertical louvers: blades turned by vVLouvAng
			if vVLouvers > 0 and not (bFast or gFastOv or gSafe > 0) and not isDoor then
			(
				k = vVLouvers
				for i = 0 to k do (tt = a0 + (a1 - a0) * i / (k as float); bladeAt sm eg tt w0 w1 (0.05 + vLouverD) vVLouvAng 0.05)
			)
		)
	)
	-- a room point is kept when it and its neighbours m around stand inside the floor outline
	fn roomPtIn rings eg t o m =
	(
		local p = ept eg t 0 o, q, isOk = true
		for q in #(p, p + eg[2] * m, p - eg[2] * m, p - eg[3] * m) while isOk do if not (inFoot rings q.x q.y) then isOk = false
		isOk
	)
	-- room behind an opening: back wall, and a glowing ceiling panel when lit (night views)
	-- the wall and the ceiling are cut to the longest part that stays inside every facade by bRoomIn
	fn interiorBay eg t0 t1 z0 z1 =
	(
		local d = gRoomD, lit, rings, m = amax #(0.0, bRoomIn), n, k, t, ok1, r0 = undefined, b0 = 0.0, b1 = 0.0
		-- a floor with a real interior (ITQ Interior) keeps its inside free for it
		if gLite or (gFormOn and gCurF >= 2) or (bIntFl != "" and (findString bIntFl ("," + (gCurF as string) + ",")) != undefined) then return ok
		if (vInterior or vLights) and (t1 - t0) > 0.3 then
		(
			rings = if gCurF >= 1 and gPlans != undefined and gCurF <= gPlans.count then gPlans[gCurF][1] else undefined
			if rings != undefined then
			(
				n = amax #(2, (ceil ((t1 - t0) / 0.25)) as integer)
				for k = 0 to n do
				(
					t = t0 + (t1 - t0) * k / n
					ok1 = (roomPtIn rings eg t (-d - 0.05) m) and (roomPtIn rings eg t (-bWallT - 0.02) m)
					if ok1 then (if r0 == undefined then r0 = t; if t - r0 > b1 - b0 then (b0 = r0; b1 = t))
					else r0 = undefined
				)
				t0 = b0; t1 = b1
			)
			if (t1 - t0) > 0.3 then
			(
				lit = vLights and (random 0.0 100.0) < vLitPct
				ebox 15 eg t0 t1 z0 z1 (-d - 0.05) (-d)
				ebox (if lit then 14 else 15) eg t0 t1 (z1 - 0.06) (z1 - 0.02) (-d) (-bWallT - 0.02)
			)
		)
	)
	-- corner quoins (classic)
	fn quoins eg z0 z1 =
	(
		local zz = z0, k = 0, w, hh
		while zz < z1 - 0.1 do
		(
			w = amin #((if (mod k 2) == 0 then 0.7 else 0.45), (amin #(vBay, eg[4])) * 0.15); hh = amin #(0.42, z1 - zz)
			ebox 13 eg 0 w zz (zz + hh - 0.04) 0 0.05
			ebox 13 eg (eg[4] - w) eg[4] zz (zz + hh - 0.04) 0 0.05
			zz += hh; k += 1
		)
	)
	-- slab bands / string courses
	fn bandOn = vBand > 0 or (isCls()) or (isEgy())
	-- one continuous band around the floor outline: corners meet cleanly, also on twisted / turned floors
	-- top of the corner base (+ its cap in classic / Pharaonic): corner stones and pilasters start here
	fn cornerBaseTop y = if bCornerBase then amax #(y, (levelOf 1) + bSlabT + (if (isCls()) or (isEgy()) then 0.08 else 0.0)) else y
	fn ringBand rings y =
	(
		local bo = amax #(vBand, (if (isCls()) or (isEgy()) then 0.12 else 0.0)), md = if (isCls()) or (isEgy()) then 13 else 4, outR
		if bo > 0.005 then
		(
			outR = insetRing rings[1] rings (-bo)
			slab #(bridgeHole outR rings[1]) #(outR) (y - 0.02) (bSlabT + 0.1) md
		)
	)
	-- closed glass envelope set back by rec (shop front, arcade, pilotis, curtain wall)
	-- doors: the entrance on the ground floor, and a door behind every balcony / terrace (gDoorSegs) above
	fn glassEnvelope rings rec y fh withEnt isG =
	(
		local z0 = y + bSlabT, z1 = y + fh, ins, eds, best = -1e9, fi = 0, k, eg, bays, bayW, b, t0, t1, dh, sc, drs, sg, o, sh, d0, d1, gaps, gp, dr, inDoor, dm, rd, hc
		-- set back by rec; in narrow wings (H, U, L notches) a deep set-back folds the outline over itself and leaves
		-- stray walls: the set-back gets smaller until the new outline lies inside the plan and keeps its size
		local tries = 0, okR = false, a0, a1, q
		while not okR and tries < 6 do
		(
			ins = #()
			for r in rings do append ins (insetRing r rings rec)
			okR = true
			a0 = abs (polyArea2 rings[1]); a1 = abs (polyArea2 ins[1])
			if a1 < a0 * 0.25 or ((polyArea2 ins[1]) > 0) != ((polyArea2 rings[1]) > 0) then okR = false
			if okR then for q in ins[1] while okR do if not (inRing rings[1] q.x q.y) then okR = false
			if not okR then (rec = amax #(0.15, rec * 0.6); tries += 1)
		)
		eds = edgesOf ins
		-- the entrance facade of the envelope: parallel to the front, holding the middle of the entrance
		-- (an H / U / curved front has several parallel pieces; the nearest one to the facade line that holds the
		-- entrance wins, so the door always stands under the canopy and on the steps)
		if withEnt and gFront != undefined then
		(
			local cm = (gEntT0 + gEntT1) / 2.0, offD, sh2, outD
			for k = 1 to eds.count where not eds[k][6] and (dot eds[k][2] gFront[2]) > 0.98 do
			(
				offD = abs (dot (eds[k][1] - gFront[1]) gFront[3])
				sh2 = dot (eds[k][1] - gFront[1]) gFront[2]
				outD = if cm < sh2 then sh2 - cm else if cm > sh2 + eds[k][4] then cm - (sh2 + eds[k][4]) else 0.0
				sc = -(offD + outD * 10.0)
				if sc > best then (best = sc; fi = k)
			)
		)
		for k = 1 to eds.count do
		(
			eg = eds[k]
			bays = amax #(1, (eg[4] / vBay + 0.5) as integer); bayW = eg[4] / bays
			drs = #()
			if k == fi then
			(
				-- the door sits exactly behind the entrance of the facade line (arch axis, canopy, frame)
				d0 = 0.0; d1 = 0.0
				if gFront != undefined then (sh = dot (eg[1] - gFront[1]) gFront[2]; d0 = amax #(0.2, gEntT0 - sh); d1 = amin #(eg[4] - 0.2, gEntT1 - sh))
				-- never somewhere else on the facade: a short piece keeps the door centred on the entrance
				if d1 - d0 <= 0.6 and gFront != undefined then (dm = amax #(0.5, amin #(eg[4] - 0.5, (gEntT0 + gEntT1) / 2.0 - sh)); d0 = amax #(0.2, dm - bEntW / 2.0); d1 = amin #(eg[4] - 0.2, dm + bEntW / 2.0))
				if d1 - d0 > 0.6 then append drs #(d0, d1, bEntDoor, (entDH()), true)
			)
			if isG then for x in gXE where (dot eg[2] x[1][2]) > 0.98 and (abs ((dot (eg[1] - x[1][1]) x[1][3]) + rec)) < 0.4 do
			(
				sh = dot (eg[1] - x[1][1]) x[1][2]
				d0 = amax #(0.2, x[2] - sh); d1 = amin #(eg[4] - 0.2, x[3] - sh)
				if d1 - d0 > 0.6 then append drs #(d0, d1, (if x[4] == 2 then 1 else bEntDoor), (if x[4] == 2 then 2.2 else (entDH())), false)
			)
			if not isG then for sg in gDoorSegs do
			(
				if (dot eg[2] sg[1][2]) > 0.999 then
				(
					o = dot (eg[1] - sg[1][1]) sg[1][3]
					if abs (o + rec) < 0.06 then
					(
						sh = dot (eg[1] - sg[1][1]) sg[1][2]
						d0 = amax #(0.2, sg[2] - sh); d1 = amin #(eg[4] - 0.2, sg[3] - sh)
						-- a door is at most 3 m wide, centred on its balcony
						if d1 - d0 > 3.0 then (dm = (d0 + d1) / 2.0; d0 = dm - 1.5; d1 = dm + 1.5)
						if d1 - d0 > 0.6 then append drs #(d0, d1, vDoorStyle, vDoorH, false)
					)
				)
			)
			for b = 0 to bays - 1 do
			(
				t0 = b * bayW; t1 = t0 + bayW
				gaps = #(#(t0, t1))
				for dr in drs do gaps = cutSpan gaps dr[1] dr[2]
				for gp in gaps where gp[2] - gp[1] > 0.02 do
				(
					-- the inner block behind an arcade: glass, wall + ribbon windows, solid wall, or glass + shutters
					case gInK of
					(
						2:
						(
							ebox 1 eg gp[1] gp[2] z0 (z0 + 0.9) (-0.25) 0
							ebox 2 eg gp[1] gp[2] (z0 + 0.9) (amin #(z1 - 0.4, z0 + 2.7)) (-0.14) (-0.12)
							ebox 1 eg gp[1] gp[2] (amin #(z1 - 0.4, z0 + 2.7)) z1 (-0.25) 0
						)
						3: ebox 1 eg gp[1] gp[2] z0 z1 (-0.25) 0
						default:
						(
							ebox 2 eg gp[1] gp[2] z0 z1 (-0.02) 0
							if not isG and vTransom and not (bFast or gFastOv or gSafe > 0) then ebox 3 eg gp[1] gp[2] (z0 + 1.05) (z0 + 1.11) (-0.03) 0.04
							if gInK == 4 and (gp[2] - gp[1]) > 0.8 then rollShutter eg (gp[1] + 0.08) (gp[2] - 0.08) z0 (amin #(z1 - 0.2, z0 + 3.2)) 0.12 bShutType bShutOpen
						)
					)
				)
				interiorBay eg t0 t1 z0 z1
				inDoor = false
				for dr in drs do if t0 > dr[1] - 0.05 and t0 < dr[2] + 0.05 then inDoor = true
				if not (bFast or gFastOv or gSafe > 0) and not inDoor and gInK != 3 then ebox 3 eg (t0 - 0.03) (t0 + 0.03) z0 z1 (-0.03) 0.06
			)
			ebox 3 eg 0 eg[4] (z1 - 0.1) z1 (-0.03) 0.06
			for dr in drs do
			(
				dh = amin #(z1 - z0 - 0.15, dr[4])
				if dr[5] and gEnt == 2 then
				(
					-- recessed entrance: a box cut into the building; the door fills its back wall, centred under the lintel
					rd = amax #(0.5, bEntRec); hc = amin #(z1 - 0.35, z0 + dh + 0.3)
					ebox 1 eg (dr[1] - 0.25) dr[1] z0 z1 (-rd) 0.02
					ebox 1 eg dr[2] (dr[2] + 0.25) z0 z1 (-rd) 0.02
					ebox 1 eg dr[1] dr[2] hc z1 (-rd) 0.02
					doorUnit eg dr[1] dr[2] z0 (z0 + dh) dr[3] rd
					if hc - (z0 + dh) > 0.1 then ebox 2 eg dr[1] dr[2] (z0 + dh) hc (-rd - 0.02) (-rd)
				)
				else
				(
					doorUnit eg dr[1] dr[2] z0 (z0 + dh) dr[3] 0.0
					if z1 - (z0 + dh) > 0.15 then ebox 2 eg dr[1] dr[2] (z0 + dh) (z1 - 0.1) (-0.02) 0
					if not (bFast or gFastOv or gSafe > 0) then (ebox 3 eg (dr[1] - 0.05) dr[1] z0 z1 (-0.03) 0.06; ebox 3 eg dr[2] (dr[2] + 0.05) z0 z1 (-0.03) 0.06)
				)
			)
		)
	)
	-- column shape: 2 square, 3 round, 4 octagonal, 5 fluted, 6 tapered, 7 clustered, 8 papyrus; 1 = the style's own
	fn colShape =
	(
		if bColShape > 1 then bColShape
		else if vStyle == 2 or vStyle == 5 then (if vStyle == 2 and vSub >= 2 then 2 else 5)
		else if isEgy() then 8
		else if vStyle == 3 then 4
		else if vStyle == 4 then 3
		else if bColStyle == 2 then 3
		else 2
	)
	-- upright ring of k sides from radius r0 (z0) to r1 (z1); flute = every second side set in (fluted shaft)
	fn frustum mid c r0 r1 z0 z1 k flute =
	(
		local i, a0, a1, f0, f1, p0, p1, q0, q1
		for i = 0 to k - 1 do
		(
			a0 = i * 360.0 / k; a1 = (i + 1) * 360.0 / k
			f0 = if flute and (mod i 2) == 1 then 0.9 else 1.0
			f1 = if flute and (mod (i + 1) 2) == 1 then 0.9 else 1.0
			p0 = c + [r0 * f0 * (cos a0), r0 * f0 * (sin a0), z0]; p1 = c + [r0 * f1 * (cos a1), r0 * f1 * (sin a1), z0]
			q0 = c + [r1 * f0 * (cos a0), r1 * f0 * (sin a0), z1]; q1 = c + [r1 * f1 * (cos a1), r1 * f1 * (sin a1), z1]
			addQuad p0 p1 q1 q0 [i * 0.1, z0, 0] [(i + 1) * 0.1, z0, 0] [(i + 1) * 0.1, z1, 0] [i * 0.1, z1, 0] mid [(cos a0) + (cos a1), (sin a0) + (sin a1), 0]
		)
	)
	-- column shaft of the chosen shape centred on c, radius r, never wider than rmax (stays inside its depth)
	fn colShaft eg c r z0 z1 mid rmax =
	(
		local e2 = #(c, eg[2], eg[3]), ofs, rc
		r = amin #(r, rmax)
		case (colShape()) of
		(
			2: ebox mid e2 (-r) r z0 z1 (-r) r
			4: frustum mid c r r z0 z1 8 false
			5: frustum mid c r r z0 z1 24 true
			6: frustum mid c r (r * 0.78) z0 z1 16 false
			7:
			(
				for ofs in #([1, 1, 0], [1, -1, 0], [-1, 1, 0], [-1, -1, 0]) do frustum mid (c + ofs * (r * 0.42)) (r * 0.5) (r * 0.5) z0 z1 10 false
				frustum mid c (r * 0.62) (r * 0.62) z0 z1 10 false
			)
			8:
			(
				-- papyrus: a slightly swelling shaft and an open bell capital
				rc = amin #(r * 1.55, rmax)
				frustum mid c (r * 1.0) (r * 0.82) z0 (z1 - 0.55) 12 false
				frustum mid c (r * 0.82) rc (z1 - 0.55) z1 12 false
			)
			default: frustum mid c r r z0 z1 16 false
		)
	)
	-- height of a column base from the ground (0 = auto: 40 cm above the ground-floor level, a pedestal of its own)
	fn colBaseH = if bBaseH > 0.01 then bBaseH else (levelOf 1) + bSlabT + 0.4
	-- column base (pedestal) standing on the ground, in the language of the style; it stands bBaseOut out of the
	-- facade line so it never sinks into the building. Length / width are % of the column size.
	fn colBase eg t pw dep =
	(
		local h = colBaseH(), hl = pw * bBaseL / 200.0, hd = pw * bBaseD / 200.0, oc = -dep / 2.0 + bBaseOut, mid = if (isCls()) or (isEgy()) or vStyle == 3 then 13 else 1
		if h > 0.02 then
		(
			if isCls() then
			(
				ebox mid eg (t - hl) (t + hl) 0 (amax #(0.02, h - 0.12)) (oc - hd) (oc + hd)
				ebox mid eg (t - hl * 0.85) (t + hl * 0.85) (amax #(0.02, h - 0.12)) h (oc - hd * 0.85) (oc + hd * 0.85)
			)
			else if isEgy() then
			(
				ebox mid eg (t - hl) (t + hl) 0 (amax #(0.02, h - 0.1)) (oc - hd) (oc + hd)
				ebox mid eg (t - hl * 1.08) (t + hl * 1.08) (amax #(0.02, h - 0.1)) h (oc - hd * 1.08) (oc + hd * 1.08)
			)
			else if vStyle == 3 then
			(
				ebox mid eg (t - hl) (t + hl) 0 (h * 0.6) (oc - hd) (oc + hd)
				ebox mid eg (t - hl * 0.85) (t + hl * 0.85) (h * 0.6) h (oc - hd * 0.85) (oc + hd * 0.85)
			)
			else ebox mid eg (t - hl) (t + hl) 0 h (oc - hd) (oc + hd)
		)
		-- the part of the column inside the plinth band: cut at the plinth top and pushed out so it reads in front of the plinth
		local pt = amin #((levelOf 1) + bSlabT, h), po = 0.08
		if pt > 0.05 and (oc + hd) > -0.05 and (oc + hd) < po then ebox mid eg (t - hl * 1.04) (t + hl * 1.04) 0 pt (amax #(oc - hd, -0.05)) po
	)
	-- tie rod between two points (hung canopies)
	fn rod mid p0 p1 r =
	(
		local dv = normalize (p1 - p0), ax = [0, 0, 1], s1, s2, k, c0, c1
		if (abs dv.z) > 0.9 then ax = [1, 0, 0]
		s1 = (normalize (cross dv ax)) * r
		s2 = (normalize (cross dv s1)) * r
		for k = 1 to 4 do
		(
			if k == 1 then (c0 = s1; c1 = s2)
			else if k == 2 then (c0 = s2; c1 = -s1)
			else if k == 3 then (c0 = -s1; c1 = -s2)
			else (c0 = -s2; c1 = s1)
			addQuad (p0 + c0) (p0 + c1) (p1 + c1) (p1 + c0) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid (c0 + c1)
		)
	)
	-- classical column at p from zb to zt: base, shaft and capital (sq = square pier for neo-classic / art deco)
	fn classicCol eg p r zb zt sq =
	(
		local e2 = #(p, eg[2], eg[3]), hb = amax #(0.25, colBaseH()), hc = amin #(0.3, (zt - zb) * 0.1), hl = r * bBaseL / 100.0, hd = r * bBaseD / 100.0
		ebox 13 e2 (-hl) hl zb (zb + hb) (-hd) hd
		if sq then ebox 13 e2 (-r) r (zb + hb) (zt - hc * 0.45) (-r) r
		else
		(
			colShaft eg p r (zb + hb) (zt - hc) 13 (r * 1.5)
			prism 13 p (r * 1.2) (zt - hc) (zt - hc * 0.45) 16
		)
		ebox 13 e2 (-r * 1.45) (r * 1.45) (zt - hc * 0.45) zt (-r * 1.45) (r * 1.45)
	)
	-- the entrance as a composition of its own (portico / canopy) in the language of the style, plus the steps.
	-- It never hangs on glass (a solid frame is built there) and stays under the sills of the floor above.
	-- an entrance canopy of shape cst from lo to hi along eg, bottom at ch, depth cd, thickness th (closed solids)
	fn canopyShape eg lo hi ch cd cst th cmat =
	(
		local k
		case cst of
		(
			3: profExtrude cmat eg lo hi #([0, ch, 0], [cd, ch, 0], [cd, ch - 0.12, 0], [cd + 0.12, ch - 0.12, 0], [cd + 0.12, ch + th + 0.1, 0], [0, ch + th + 0.1, 0])
			4:
			(
				-- glass on a steel frame
				ebox 3 eg lo (lo + 0.08) ch (ch + 0.12) 0 cd; ebox 3 eg (hi - 0.08) hi ch (ch + 0.12) 0 cd
				ebox 3 eg (lo + 0.08) (hi - 0.08) ch (ch + 0.12) (cd - 0.08) cd
				k = lo + 0.9
				while k < hi - 0.5 do (ebox 3 eg (k - 0.03) (k + 0.03) ch (ch + 0.1) 0 (cd - 0.08); k += 0.9)
				ebox 2 eg lo hi (ch + 0.12) (ch + 0.14) 0 cd
			)
			5: profExtrude cmat eg lo hi #([0, ch + 0.45, 0], [0, ch + 0.45 - th, 0], [cd, ch - th, 0], [cd, ch, 0])
			6: profExtrude cmat eg lo hi (crownProf cd ch th)
			7:
			(
				ebox cmat eg lo (lo + 0.1) ch (ch + 0.2) 0 cd; ebox cmat eg (hi - 0.1) hi ch (ch + 0.2) 0 cd
				k = 0.15
				while k < cd do (ebox cmat eg (lo + 0.1) (hi - 0.1) (ch + 0.04) (ch + 0.16) k (amin #(cd, k + 0.08)); k += 0.3)
			)
			8:
			(
				ebox cmat eg lo hi ch (ch + 0.1) 0 cd
				triPrism (if vStyle == 4 then 8 else cmat) eg lo hi (ch + 0.1) (amin #(0.9, (hi - lo) * 0.25)) 0 cd
			)
			9: profExtrude cmat eg lo hi #([0, ch, 0], [cd, ch + 0.03, 0], [cd, ch + 0.07, 0], [0, ch + (amax #(0.08, th)), 0])
			10:
			(
				ebox cmat eg lo hi ch (ch + th * 0.6) 0 cd
				ebox cmat eg (lo + 0.15) (hi - 0.15) (ch + th * 0.6) (ch + th * 1.1) 0 (cd * 0.7)
			)
			default: ebox cmat eg lo hi ch (ch + th) 0 cd
		)
	)
	/* ================= steps, ramps and extra entrances ================= */
	-- number of risers for a rise h: each at most bRiser (an even count when two flights meet at the same end)
	fn risersOf h even:true =
	(
		local n = amax #(2, ((ceil (h / (amax #(0.12, bRiser)))) as integer))
		if even and (mod n 2) != 0 then n += 1
		n
	)
	-- handrail from p0 to p1 (posts every ~1.2 m, a round rail on top); first post left out when it continues a rail
	fn rail2 mid p0 p1 h first:true =
	(
		local L = distance [p0.x, p0.y, 0] [p1.x, p1.y, 0], k = amax #(1, (L / 1.2 + 0.5) as integer), i, p
		for i = (if first then 0 else 1) to k do (p = p0 + (p1 - p0) * (i / (k as float)); prism mid [p.x, p.y, 0] 0.022 p.z (p.z + h) 6)
		rod mid (p0 + [0, 0, h]) (p1 + [0, 0, h]) 0.025
	)
	-- solid box with a sloping top (ramps): top from za at ta to zb at tb, standing on zBot
	fn slopeBox mid eg ta tb za zb o0 o1 zBot =
	(
		local a0 = ept eg ta za o0, a1 = ept eg ta za o1, b0 = ept eg tb zb o0, b1 = ept eg tb zb o1
		local c0 = ept eg ta zBot o0, c1 = ept eg ta zBot o1, d0 = ept eg tb zBot o0, d1 = ept eg tb zBot o1, up = [0, 0, 1]
		addQuad a0 a1 b1 b0 [ta, o0, 0] [ta, o1, 0] [tb, o1, 0] [tb, o0, 0] mid up
		addQuad c0 a0 b0 d0 [ta, zBot, 0] [ta, za, 0] [tb, zb, 0] [tb, zBot, 0] mid (-eg[3])
		addQuad c1 a1 b1 d1 [ta, zBot, 0] [ta, za, 0] [tb, zb, 0] [tb, zBot, 0] mid eg[3]
		addQuad c0 c1 a1 a0 [o0, zBot, 0] [o1, zBot, 0] [o1, za, 0] [o0, za, 0] mid (if ta < tb then -eg[2] else eg[2])
		addQuad d0 d1 b1 b0 [o0, zBot, 0] [o1, zBot, 0] [o1, zb, 0] [o0, zb, 0] mid (if ta < tb then eg[2] else -eg[2])
	)
	-- steps from the ground up to the entrance floor zt in front of t0..t1 of facade eg
	-- typ 1 straight, 2 wide steps on three sides, 3 landing + flight along the facade, 4 curved (fan)
	fn entSteps eg t0 t1 zt typ ramp:true =
	(
		local n, rise, go = bGoing, i, a = t0 - 0.5, b = t1 + 0.5, lnd, cm, hw, pts, k, ang, dirS = 0, ts, lnd2, rL, ra, rb, rs
		if zt < 0.08 then return false
		n = risersOf zt even:false; rise = zt / n
		lnd = if n >= 3 then 1.2 else 0.0
		if typ == 3 then
		(
			-- the flight runs along the facade to the side with room for it (else straight steps)
			lnd2 = amax #(1.5, amin #(2.0, (t1 - t0) * 0.5)); rL = (n - 1) * go
			if b + rL <= eg[4] - 0.2 then dirS = 1 else if a - rL >= 0.2 then dirS = -1
			if dirS == 0 then (typ = 1; warn "Entrance steps: no room along the facade for a side flight (straight steps used)")
		)
		case typ of
		(
			2: for i = 0 to n - 1 do ebox 6 eg (a - i * go) (b + i * go) 0 (zt - i * rise) 0 (lnd + (i + 1) * go)
			3:
			(
				ebox 6 eg a b 0 zt 0 lnd2
				for i = 1 to n - 1 do
				(
					ts = if dirS > 0 then b + (i - 1) * go else a - i * go
					ebox 6 eg ts (ts + go) 0 (zt - i * rise) 0 lnd2
				)
				-- rails: along the outer edge of the landing and down the flight
				rail2 3 (ept eg a zt (lnd2 - 0.06)) (ept eg b zt (lnd2 - 0.06)) 0.95
				if dirS > 0 then rail2 3 (ept eg b zt (lnd2 - 0.06)) (ept eg (b + rL) rise (lnd2 - 0.06)) 0.95 first:false
				else rail2 3 (ept eg a zt (lnd2 - 0.06)) (ept eg (a - rL) rise (lnd2 - 0.06)) 0.95 first:false
			)
			4:
			(
				cm = (t0 + t1) / 2.0; hw = (t1 - t0) / 2.0 + 0.5
				for i = 0 to n - 1 do
				(
					pts = #()
					for k = 0 to 16 do (ang = 180.0 * k / 16.0; append pts (ept eg (cm + (hw + i * go) * (cos ang)) 0 ((lnd + (i + 1) * go) * (sin ang))))
					planPrism 6 pts 0 (zt - i * rise)
				)
			)
			default:
			(
				for i = 0 to n - 1 do ebox 6 eg a b 0 (zt - i * rise) (if i == 0 then 0.0 else lnd + i * go) (lnd + (i + 1) * go)
				-- handrails: level over the landing up to the wall, then down the flight, and 30 cm level at the foot
				if n >= 3 then for ts in #(a + 0.08, b - 0.08) do
				(
					rail2 3 (ept eg ts zt 0.12) (ept eg ts zt (lnd + go)) 0.95
					rail2 3 (ept eg ts zt (lnd + go)) (ept eg ts rise (lnd + n * go - 0.1)) 0.95 first:false
					rail2 3 (ept eg ts rise (lnd + n * go - 0.1)) (ept eg ts rise (lnd + n * go + 0.2)) 0.95 first:false
				)
			)
		)
		-- ramp 1:12 along the facade, on the side away from the side flight; it meets the landing at the entrance floor
		if ramp and bRamp and zt > 0.05 then
		(
			rL = zt * 12.0
			rs = if dirS > 0 then -1 else if dirS < 0 then 1 else (if a - rL >= 0.0 then -1 else 1)
			if (rs < 0 and a - rL < -0.5) or (rs > 0 and b + rL > eg[4] + 0.5) then warn "The ramp is longer than the facade beside the entrance"
			if rs < 0 then (ra = a; rb = a - rL) else (ra = b; rb = b + rL)
			slopeBox 6 eg ra rb zt 0.02 0.0 1.5 0.0
			rail2 3 (ept eg ra zt 1.44) (ept eg rb 0.02 1.44) 0.95
		)
	)
	-- the door of an extra entrance in the ground floor wall, with its hood / shutter and steps
	fn xEntWalls eg z0 z1 isG =
	(
		local x, t0, t1, dh, zf = (levelOf 1) + bSlabT
		for x in gXE where x[1][1] == eg[1] and x[1][2] == eg[2] do
		(
			t0 = x[2]; t1 = x[3]
			case x[4] of
			(
				3:
				(
					-- garage: roller shutter from the ground and a ramp up to the floor
					dh = amin #(z1 - 0.4, 2.6)
					rollShutter eg t0 t1 0.0 dh (-0.12) 1 bShutOpen
					garageRamp eg t0 t1 z0
					wallPiece eg t0 t1 dh z1 isG
				)
				4:
				(
					-- shop front: glass with mullions, a door in the middle, a fascia above
					dh = z1 - z0 - 0.6
					local m = (t0 + t1) / 2.0, k, tt, nb = amax #(1, ((t1 - t0) / 1.4) as integer)
					ebox 2 eg t0 t1 z0 (z0 + dh) (-0.17) (-0.15)
					for k = 0 to nb do (tt = t0 + (t1 - t0) * k / nb; ebox 3 eg (tt - 0.03) (tt + 0.03) z0 (z0 + dh) (-0.2) (-0.1))
					ebox 3 eg t0 t1 (z0 + dh - 0.06) (z0 + dh) (-0.2) (-0.1)
					doorUnit eg (m - 0.6) (m + 0.6) z0 (amin #(z0 + 2.3, z0 + dh - 0.1)) 1 0.12
					wallPiece eg t0 t1 (z0 + dh) z1 isG
					ebox 13 eg (t0 - 0.2) (t1 + 0.2) (z0 + dh + 0.1) (z1 - 0.1) 0 0.08
					entSteps eg t0 t1 zf 1 ramp:false
				)
				-- the door of another house: built like the main entrance (after the wall, see groundWallEdge)
				5: dh = 0.0
				default:
				(
					-- main (second front door) or service door, with a hood
					dh = amin #(z1 - z0 - 0.3, (if x[4] == 2 then 2.2 else (entDH())))
					doorUnit eg t0 t1 z0 (z0 + dh) (if x[4] == 2 then 1 else bEntDoor) vReveal
					wallPiece eg t0 t1 (z0 + dh) z1 isG
					ebox 4 eg (t0 - 0.3) (t1 + 0.3) (z0 + dh + 0.15) (z0 + dh + 0.15 + (amax #(0.08, bCanT))) 0 (if x[4] == 2 then 0.8 else amax #(1.2, bEntCan * 0.7))
					entSteps eg t0 t1 zf 1 ramp:false
				)
			)
		)
	)
	-- a battered (sloping) block against a facade: t a..b, out 0..d at its foot; the two ends and the front lean in by k
	-- at the top (the Egyptian pylon, a battered buttress); closed on all six sides
	fn batterBox mid eg a b z0 z1 d k =
	(
		k = amax #(0.0, amin #(k, (b - a) * 0.45, d * 0.6))
		local p1 = ept eg a z0 0, p2 = ept eg b z0 0, p3 = ept eg b z0 d, p4 = ept eg a z0 d
		local q1 = ept eg (a + k) z1 0, q2 = ept eg (b - k) z1 0, q3 = ept eg (b - k) z1 (d - k), q4 = ept eg (a + k) z1 (d - k)
		local u0 = [0, 0, 0], u1 = [1, 0, 0], u2 = [1, 1, 0], u3 = [0, 1, 0]
		addQuad p4 p3 q3 q4 u0 u1 u2 u3 mid eg[3]
		addQuad p1 p4 q4 q1 u0 u1 u2 u3 mid (-eg[2])
		addQuad p3 p2 q2 q3 u0 u1 u2 u3 mid eg[2]
		addQuad q4 q3 q2 q1 u0 u1 u2 u3 mid [0, 0, 1]
		addQuad p2 p1 q1 q2 u0 u1 u2 u3 mid (-eg[3])
		addQuad p1 p2 p3 p4 u0 u1 u2 u3 mid [0, 0, -1]
	)
	fn entranceExtras z0 =
	(
		local eg = gFront, t0, t1, cd, ch, t, p, k, r, i, ceilG, room, ph, glassG, mnt, ext, nc, fr, rz, top, oc, sq, cls2, cmat, dTop, lo, hi, cst, pos, hw
		if eg != undefined and gEnt != 5 then
		(
			t0 = amax #(0.0, gEntT0); t1 = amin #(eg[4], gEntT1); cd = bEntCan
			ceilG = (levelOf 1) + (heightOf 1)
			glassG = shopG()
			dTop = z0 + (entDH())
			-- the canopy: 0.45 m over the door, never less than 0.2 m over it, at most up to the ceiling
			ch = amin #(dTop + 0.45, ceilG - 0.2)
			ch = amax #(ch, dTop + 0.2)
			-- free height above, up to the sills of the floor above
			room = if gNF >= 2 then ((levelOf 2) + bSlabT + (amin #(vSill, (heightOf 2) - 1.0))) - (ch + 0.3) - 0.1 else 2.0
			ext = 0.8
			if bGround >= 3 and bGround <= 5 then
			(
				-- arcade / pilotis: the entrance is one bay of the arcade (the door is in its axis); a raised panel marks it
				if bGround != 5 and ((isCls()) or (isEgy()) or vStyle == 3) then ebox 13 eg (t0 - 0.2) (t1 + 0.2) (ceilG - 0.55) (ceilG - 0.05) 0 0.06
			)
			else
			(
				-- glass ground floor: a solid frame around the door carries whatever is fixed to the entrance
				if glassG and gEnt != 2 and not gFormG then
				(
					ebox 1 eg (t0 - 0.45) (t0 - 0.02) 0 ceilG (-0.32) 0.12
					ebox 1 eg (t1 + 0.02) (t1 + 0.45) 0 ceilG (-0.32) 0.12
					ebox 1 eg (t0 - 0.02) (t1 + 0.02) dTop ceilG (-0.32) 0.12
					ext = 0.0
				)
				-- a portico always has depth (it stands in front of the wall), whatever canopy depth is set
				if gEnt == 4 then cd = amax #(cd, 1.5)
				if gEnt == 4 and cd > 0 then
				(
					-- the giant order: the portico (columns, pylon, arched frame) rises the whole front up to the roof, stands
					-- clear of the balconies, and its columns grow with it
					local gnt = bPorH == 2 and gNF >= 2, cR = 0.26
					if gnt then
					(
						ch = (levelOf gNF) + (heightOf gNF) - 0.05
						ceilG = ch + 1.5; room = 3.5
						cd = amax #(cd, (amax #(vBalDepth, balMin())) + 1.2, ch * 0.12)
						cR = amax #(0.26, ch / 24.0)
						-- the giant portico is as wide as its height asks (about a third of the front), centred on the door
						local wNeed = amin #(eg[4] - 2.4, amax #(t1 - t0, ch * 0.75, eg[4] * 0.28)), mC = (t0 + t1) / 2.0
						if wNeed > t1 - t0 then
						(
							mC = amax #(1.2 + wNeed / 2.0, amin #(eg[4] - 1.2 - wNeed / 2.0, mC))
							t0 = mC - wNeed / 2.0; t1 = mC + wNeed / 2.0
						)
					)
					if isCls() then
					(
						-- classical portico: columns, pilasters on the wall, entablature and (if it fits) a pediment
						sq = vStyle == 2 and vSub >= 2
						nc = amax #(2, bPorCols)
						-- a wide giant portico gets columns about every 3 m (an even number, so the door is in a bay)
						if gnt then (nc = amax #(nc, (((t1 - t0 + 1.2) / 3.0) as integer) + 1); if (mod nc 2) == 1 then nc += 1)
						oc = cd - 0.4
						for i = 0 to nc - 1 do
						(
							t = (t0 - 0.6) + (t1 - t0 + 1.2) * i / (nc - 1.0)
							classicCol eg (ept eg t 0 oc) cR 0.0 (ch - 0.05) sq
						)
						ebox 13 eg (t0 - 0.85) (t0 - 0.4) 0 ch 0 0.1
						ebox 13 eg (t1 + 0.4) (t1 + 0.85) 0 ch 0 0.1
						ebox 13 eg (t0 - 1.0) (t1 + 1.0) (ch - 0.05) (ch + 0.2) 0 (cd - 0.02)
						ebox 13 eg (t0 - 1.0) (t1 + 1.0) (ch + 0.2) (ch + 0.38) 0 (cd - 0.06)
						ebox 13 eg (t0 - 1.15) (t1 + 1.15) (ch + 0.38) (ch + 0.5) 0 (cd + 0.12)
						ph = if gnt then amin #(3.5, (t1 - t0 + 2.3) * 0.2) else amin #(1.2, (t1 - t0 + 2.3) * 0.18, room - 0.2)
						if (not sq or bPedType > 1) and ph >= 0.3 then pediment 13 eg (t0 - 1.15) (t1 + 1.15) (ch + 0.5) ph 0 (cd + 0.1) bPedType
					)
					else if vStyle == 3 then
					(
						-- pishtaq: a raised frame with an arch around the door
						top = amin #(ch + 0.9, ceilG - 0.08)
						rz = amin #((t1 - t0) / 2.0 * 1.2, top - 0.25 - dTop)
						local fw = if gnt then amax #(0.7, ch * 0.07) else 0.7
						ebox 13 eg (t0 - 0.05 - fw) (t0 - 0.05) 0 top 0 0.45
						ebox 13 eg (t1 + 0.05) (t1 + 0.05 + fw) 0 top 0 0.45
						ebox 13 eg (t0 - 0.05) (t1 + 0.05) (top - 0.25) top 0 0.45
						if rz > 0.2 then archSpandrel 13 eg (t0 - 0.05) (t1 + 0.05) (top - 0.25 - rz) rz (top - 0.25) 0 0.45 ((archKind()) == 3)
						ebox 13 eg (t0 - 0.85) (t1 + 0.85) top (top + 0.08) 0 0.55
					)
					else if isEgy() then
					(
						-- pylon gate: two massive towers with a gorge cornice, and a lintel over the door
						-- the towers are massive and battered (they lean in about 1 in 14), stand out of the balconies and carry a
						-- gorge cornice; a giant pylon grows with the front (wider, deeper towers)
						top = amin #(ch + 1.0, ch + 0.3 + (amax #(0.0, room)))
						local pw = if gnt then amax #(1.3, ch * 0.24) else 1.3, pd = if gnt then amax #(0.7, ch * 0.12, (amax #(vBalDepth, balMin())) + 0.4) else 0.7
						pw = amin #(pw, amax #(0.6, t0 - 0.1), amax #(0.6, eg[4] - t1 - 0.1))
						local kb = (top - 0.45) / 14.0, kc
						for k in #(#(t0 - 0.1 - pw, t0 - 0.1), #(t1 + 0.1, t1 + 0.1 + pw)) do
						(
							batterBox 13 eg k[1] k[2] 0 (top - 0.45) pd kb
							-- the gorge cornice sits on the narrowed top and flares out
							kc = amin #(kb, pw * 0.45)
							ebox 13 eg (k[1] + kc - 0.08) (k[2] - kc + 0.08) (top - 0.45) (top - 0.3) 0 (pd - kc + 0.1)
							ebox 13 eg (k[1] + kc - 0.16) (k[2] - kc + 0.16) (top - 0.3) (top - 0.15) 0 (pd - kc + 0.2)
							ebox 13 eg (k[1] + kc - 0.26) (k[2] - kc + 0.26) (top - 0.15) top 0 (pd - kc + 0.32)
						)
						-- the lintel over the gate (at the top of a giant pylon it bridges the two towers)
						ebox 13 eg (t0 - 0.1) (t1 + 0.1) (ch - 0.1) (ch + 0.35) 0 (if gnt then amax #(0.6, pd * 0.6) else 0.6)
					)
					else if vStyle == 4 then
					(
						-- Mediterranean: arched gate and a timber pergola on posts
						top = amin #(ch + 0.5, ceilG - 0.08)
						rz = amin #((t1 - t0) / 2.0, top - 0.2 - dTop)
						ebox 1 eg (t0 - 0.55) (t0 - 0.05) 0 top 0 0.35
						ebox 1 eg (t1 + 0.05) (t1 + 0.55) 0 top 0 0.35
						ebox 1 eg (t0 - 0.05) (t1 + 0.05) (top - 0.2) top 0 0.35
						if rz > 0.2 then archSpandrel 1 eg (t0 - 0.05) (t1 + 0.05) (top - 0.2 - rz) rz (top - 0.2) 0 0.35 false
						for t in #(t0 - 0.9, t1 + 0.9) do ebox 12 #(ept eg t 0 (cd - 0.2), eg[2], eg[3]) (-0.1) 0.1 0 ch (-0.1) 0.1
						ebox 12 eg (t0 - 1.1) (t1 + 1.1) (ch - 0.15) ch (cd - 0.3) (cd - 0.1)
						t = t0 - 1.1
						while t <= t1 + 1.1 do (ebox 12 eg (t - 0.05) (t + 0.05) ch (ch + 0.2) 0 cd; t += 0.5)
					)
					else
					(
						-- modern: a deep frame around the entrance
						ebox 5 eg (t0 - 0.9) (t0 - 0.6) 0 (ch + 0.3) 0 cd
						ebox 5 eg (t1 + 0.6) (t1 + 0.9) 0 (ch + 0.3) 0 cd
						ebox 5 eg (t0 - 0.9) (t1 + 0.9) ch (ch + 0.3) 0 cd
					)
				)
				else if gEnt == 1 and cd > 0 and bCanMount != 5 and not ((radOn()) and gRadNoCan) then
				(
					-- canopy in the material of the style; held by brackets, tie rods or posts (1 auto)
					mnt = bCanMount
					if mnt == 1 then mnt = if vStyle == 1 and (ceilG - (ch + 0.3)) > 0.5 then 3 else 2
					cls2 = (isCls()) or (isEgy())
					cmat = if cls2 then 13 else if vStyle == 3 or vStyle == 4 then 12 else 5
					-- position: on the transom (between the posts of the entrance frame) or above the whole frame
					pos = bCanPos
					if pos == 1 then pos = if glassG then 2 else 1
					if bCanDep > 0 then cd = bCanDep
					if pos == 2 and glassG then
					(
						-- inside the frame: between its two posts, on the head over the door
						lo = t0 - 0.02; hi = t1 + 0.02; ch = dTop
						mnt = 5
					)
					else if pos == 3 then
					(
						-- above the frame: on the top of the frame / the door surround
						lo = (if glassG then t0 - 0.45 else t0 - 0.3); hi = (if glassG then t1 + 0.45 else t1 + 0.3)
						ch = if glassG then ceilG + 0.005 else (amin #(ch + 0.3, ceilG - 0.36))
						mnt = if glassG then 5 else mnt
					)
					else
					(
						-- the canopy stays between the vertical elements beside the door
						if isDeco() then (k = gridW eg; lo = gGridM + (floor ((t0 - gGridM) / k)) * k + 0.16; hi = gGridM + (ceil ((t1 - gGridM) / k)) * k - 0.16)
						else (lo = t0 - ext; hi = t1 + ext)
						lo = amax #(lo, t0 - ext); hi = amin #(hi, t1 + ext)
					)
					-- width % around the middle (on the transom it never passes the posts)
					k = (lo + hi) / 2.0; hw = (hi - lo) / 2.0 * (if pos == 2 then (amin #(100.0, bCanW)) else bCanW) / 100.0
					lo = amax #(0.0, k - hw); hi = amin #(eg[4], k + hw)
					ch += bCanH
					cst = bCanStyle
					if cst == 1 then cst = if cls2 then 3 else if vStyle == 4 then 8 else if vStyle == 3 then 5 else 2
					canopyShape eg lo hi ch cd cst bCanT cmat
					if mnt == 2 then
					(
						for t in #(lo + 0.15, hi - 0.15) do
						(
							ebox cmat eg (t - 0.08) (t + 0.08) (ch - 0.45) ch 0 (cd * 0.45)
							ebox cmat eg (t - 0.08) (t + 0.08) (ch - 0.2) ch (cd * 0.45) (cd * 0.8)
						)
					)
					else if mnt == 3 then
					(
						for t in #(lo + 0.2, hi - 0.2) do rod 3 (ept eg t (ch + 0.25) (cd - 0.15)) (ept eg t (amin #(ceilG - 0.1, ch + 0.25 + cd * 0.7)) 0) 0.025
					)
					else if mnt == 4 then
					(
						for t in #(lo + 0.2, hi - 0.2) do
						(
							p = ept eg t 0 (cd - 0.25)
							if isCls() then classicCol eg p 0.16 0.0 ch false
							else ebox 3 #(p, eg[2], eg[3]) (-0.07) 0.07 0 ch (-0.07) 0.07
						)
					)
				)
			)
			-- steps up to the entrance floor (type and ramp from the Entrances, stairs & lifts rollout)
			entSteps eg t0 t1 ((levelOf 1) + bSlabT) bStepType
		)
	)
	-- the entrance cut into a wall facade (ground floor same / solid)
	fn entranceWall eg z0 z1 isG =
	(
		local t0 = amax #(0.0, gEntT0), t1 = amin #(eg[4], gEntT1), dh, rd
		if t1 - t0 >= 0.5 and gEnt != 3 then
		(
			dh = amin #(z1 - z0 - 0.2, (entDH()))
			if gEnt == 2 then
			(
				rd = bEntRec
				doorUnit eg t0 t1 z0 (z0 + dh) bEntDoor rd
				ebox 1 eg (t0 - 0.01) (t0 + 0.2) z0 z1 (-rd) 0; ebox 1 eg (t1 - 0.2) (t1 + 0.01) z0 z1 (-rd) 0
				ebox 4 eg t0 t1 (z0 + dh) (z0 + dh + 0.06) (-rd) 0
				wallPiece eg t0 t1 (z0 + dh + 0.06) z1 isG
			)
			else
			(
				doorUnit eg t0 t1 z0 (z0 + dh) bEntDoor vReveal
				wallPiece eg t0 t1 (z0 + dh) z1 isG
				-- a canopy / portico frames the door itself; the classic surround is only for a plain door
				if isCls() and gEnt != 1 and gEnt != 4 then classicSurround eg t0 t1 z0 (z0 + dh) z0 (headLim 1 z1) 0 0
			)
		)
	)
	-- double-height entrance: portal frame with glass over two floors
	fn portal =
	(
		local eg = gFront, t0, t1, zb, zt, m, dw, t, nf2, fm, zf, cd, cst, k, hw
		if eg != undefined and gEnt == 3 and gNF >= 2 then
		(
			t0 = amax #(0.0, gEntT0); t1 = amin #(eg[4], gEntT1)
			zb = (levelOf 1) + bSlabT; zt = (levelOf 2) + (heightOf 2) - 0.1
			ebox 2 eg t0 t1 zb zt 0.03 0.05
			t = t0
			while t <= t1 + 0.01 do (ebox 3 eg (t - 0.03) (t + 0.03) zb zt 0.02 0.1; t += amax #(0.6, (t1 - t0) / (amax #(1, ((t1 - t0) / 1.3) as integer))))
			ebox 3 eg t0 t1 (levelOf 2) ((levelOf 2) + bSlabT) 0.02 0.1
			fm = if (isCls()) or (isEgy()) or vStyle == 3 then 13 else 5
			-- the frame reaches the top of the second floor (the slab above): no open strip over its head
			zf = (levelOf 2) + (heightOf 2)
			ebox fm eg (t0 - 0.4) t0 0 zf 0 0.6
			ebox fm eg t1 (t1 + 0.4) 0 zf 0 0.6
			ebox fm eg t0 t1 (zt - 0.4) zf 0 0.6
			-- the wall behind the head is closed too
			ebox 1 eg t0 t1 zt zf (-0.3) 0.0
			m = (t0 + t1) / 2.0; dw = amin #(t1 - t0 - 0.2, 3.0)
			doorUnit eg (m - dw / 2.0) (m + dw / 2.0) zb (zb + (amin #((entDH()), zt - zb - 0.3))) bEntDoor (-0.06)
			if bEntCan > 0 then
			(
				cd = if bCanDep > 0 then bCanDep else 0.6 + bEntCan * 0.5
				cst = if bCanStyle == 1 then (if fm == 13 then 3 else 2) else bCanStyle
				if bCanPos == 3 then
				(
					-- above the whole frame, on its top
					k = (t0 + t1) / 2.0; hw = (t1 - t0 + 0.8) / 2.0 * bCanW / 100.0
					canopyShape eg (amax #(0.0, k - hw)) (amin #(eg[4], k + hw)) (zf + 0.005 + bCanH) cd cst bCanT fm
				)
				else
				(
					-- on the transom (the band at the second floor), between the two posts
					k = (t0 + t1) / 2.0; hw = (t1 - t0) / 2.0 * (amin #(100.0, bCanW)) / 100.0
					canopyShape eg (k - hw) (k + hw) ((levelOf 2) + bSlabT + 0.005 + bCanH) cd cst bCanT fm
				)
			)
		)
	)
	-- one facade of the ground floor when it is a wall (same as floors / solid)
	fn groundWallEdge eg y fh =
	(
		local z0 = y + bSlabT, z1 = y + fh, bays, bayW, b, t0, t1, ww, w0, w1, c, a0, a1, kind, typ, sd
		facadeStyle eg 1
		typ = if bGround == 6 then 7 else if bGround == 8 then 10 else vFacade
		if typ == 3 or typ == 2 then typ = 1
		bays = gridBays eg; bayW = gridW eg
		for b = 0 to bays - 1 do
		(
			bayStyle 1 b eg[5]
			t0 = gGridM + b * bayW; t1 = t0 + bayW
			if inEnt eg 1 t0 t1 then fillAround eg t0 t1 z0 z1 true
			else if (inEntZone eg t0 t1) then wallPiece eg t0 t1 z0 z1 true
			else if (garageAt eg b bays) and (t1 - t0) > 2.6 then garageWall eg t0 t1 z0 z1 true
			else if typ == 7 or eg[4] < 1.2 or (typ == 5 and (mod (b + 1) 2) == 1) then wallPiece eg t0 t1 z0 z1 true
			else
			(
				ww = bayW * vWinW / 100.0; w0 = z0 + (amin #(vSill, fh - 1.0)); w1 = amin #(openLim 1 z1, w0 + vWinH); c = compC t0 t1 b bays ww
				if typ == 4 then (ww = amin #(bayW * 0.8, vSlitW); w0 = z0 + 0.1; w1 = openLim 1 z1)
				if typ == 9 then (w0 = z0 + 0.05; w1 = openLim 1 z1)
				if typ == 10 then (w0 = z0 + 0.02; w1 = z0 + (z1 - z0) * vFrH / 100.0)
				if typ == 6 then (ww = bayW * (0.3 + 0.5 * ((prnd (b * 7 + 11)) + 1.0) / 2.0); c = t0 + ww / 2.0 + 0.2 + (((prnd (b * 7 + 12)) + 1.0) / 2.0) * (amax #(0.0, bayW - ww - 0.4)))
				sd = if typ == 10 then amax #(0.3, ornSide()) else ornSide()
				a0 = amax #(t0 + 0.15 + sd, (cornerM eg true) + sd, c - ww / 2.0); a1 = amin #(t1 - 0.15 - sd, eg[4] - (cornerM eg false) - sd, c + ww / 2.0)
				if (a1 - a0) < 0.45 then wallPiece eg t0 t1 z0 z1 true
				else if typ == 10 then (frenchWin eg t0 t1 z0 z1 a0 a1 w0 w1 true 1 (amax #(t0, 0.3)) (amin #(t1, eg[4] - 0.3)); interiorBay eg t0 t1 z0 z1)
				else
				(
					kind = if typ == 8 then archKind() else 1
					winOpening eg t0 t1 z0 z1 a0 a1 w0 w1 kind true
					interiorBay eg t0 t1 z0 z1
					if isCls() then classicSurround eg a0 a1 w0 w1 z0 (headLim 1 z1) b 1
					if isEgy() then egyFrame eg a0 a1 w0 w1 ((headLim 1 z1) + 0.08)
					if vStyle == 4 and vSub != 2 then shutters eg a0 a1 w0 w1 (amax #(t0, 0.3)) (amin #(t1, eg[4] - 0.3))
				)
			)
		)
		floorStyle 1
		if isFront eg then entranceWall eg z0 z1 true
		xEntWalls eg z0 z1 true
		-- the doors of the other houses (twin villa / townhouses): the same as the main entrance
		local xh, se0, se1
		for xh in gXE do if xh[4] == 5 and xh[1][1] == eg[1] and xh[1][2] == eg[2] then
		(
			se0 = gEntT0; se1 = gEntT1; gEntT0 = xh[2]; gEntT1 = xh[3]
			entranceWall eg z0 z1 true
			gEntT0 = se0; gEntT1 = se1
		)
	)
	-- exterior column at t on facade line eg: base on the ground, then the shaft up to zTop, inside the depth dep
	-- a closed solid between 4 base and 4 top points (sides + top)
	fn ptsSolid mid b t =
	(
		local k, j, cen = [0, 0, 0], fm
		for k = 1 to 4 do cen += (b[k] + t[k]) / 8.0
		for k = 1 to 4 do
		(
			j = if k == 4 then 1 else k + 1
			fm = (b[k] + b[j] + t[j] + t[k]) / 4.0
			addQuad b[k] b[j] t[j] t[k] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid (fm - cen)
		)
		addQuad t[1] t[2] t[3] t[4] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid [0, 0, 1]
	)
	fn extColumn eg t zTop pw dep =
	(
		-- the column stands proud of the facade line by 30 % of its size (never sunk into the building), and its base
		-- stands further out than the plinth under it
		local cOut = pw * 0.3
		if isDec() then
		(
			-- deconstructivist: no base, no capital: slanted square columns, every two make a V
			local o = -dep / 2.0 + cOut, hw = pw / 2.0, sg, ln, z0 = 0.0, b4, t4
			gDecColK += 1
			sg = if (mod gDecColK 2) == 0 then 1.0 else -1.0
			ln = amin #(zTop * 0.22, 1.4)
			b4 = #(ept eg (t + sg * ln - hw) z0 (o - hw), ept eg (t + sg * ln + hw) z0 (o - hw), ept eg (t + sg * ln + hw) z0 (o + hw), ept eg (t + sg * ln - hw) z0 (o + hw))
			t4 = #(ept eg (t - sg * ln - hw) zTop (o - hw), ept eg (t - sg * ln + hw) zTop (o - hw), ept eg (t - sg * ln + hw) zTop (o + hw), ept eg (t - sg * ln - hw) zTop (o + hw))
			ptsSolid 1 b4 t4
			return ok
		)
		colBase eg t pw (dep - 2.0 * cOut)
		colShaft eg (ept eg t 0 (-dep / 2.0 + cOut)) (pw / 2.0) (colBaseH()) zTop (if (isCls()) or (isEgy()) then 13 else 1) (dep / 2.0)
	)
	-- a projecting base at every outside corner, from the ground up to the top of the plinth (the building's base course):
	-- corner stones, pilasters, piers and rolls stand on it. One closed L-shaped solid per corner, mitred for any angle
	fn cornerPlan eg nx w bo =
	(
		local c = ept eg eg[4] 0 0.0, n1 = eg[3], n2 = nx[3], dn = 1.0 + (dot n1 n2), mi
		mi = c + (n1 + n2) * (bo / (amax #(0.25, dn)))
		#(ept eg (amax #(0.0, eg[4] - w)) 0 0.0, ept eg (amax #(0.0, eg[4] - w)) 0 bo, mi, ept nx (amin #(nx[4], w)) 0 bo, ept nx (amin #(nx[4], w)) 0 0.0, c)
	)
	fn cornerBases edges =
	(
		-- the base course = plinth + ground-floor slab (the whole beige band), so the corner base ends exactly at its top
		local eg, nx, h = (levelOf 1) + bSlabT, bo = (if isEgy() then 0.22 else if (clsFull()) or (isDeco()) then 0.14 else 0.1)
		local w = (if (shopG()) then 0.45 else if (clsFull()) or (isEgy()) then 0.95 else 0.7), mid = if (isCls()) or (isEgy()) or vStyle == 3 then 13 else 1, pl
		if bCornerBase and h > 0.05 then for eg in edges where eg.count >= 10 and eg[9] and not eg[6] and eg[10] > 0 do
		(
			nx = edges[eg[10]]
			-- a very sharp corner (under ~40 degrees) gets no base: its outline is cut back instead
			if (dot eg[3] nx[3]) > -0.75 then
			(
				planPrism mid (cornerPlan eg nx w bo) 0.0 h
				if (isCls()) or (isEgy()) then planPrism mid (cornerPlan eg nx (w + 0.04) (bo + 0.04)) h (h + 0.08)
			)
		)
	)
	-- mosque: the qibla wall (an outer facade on the qibla side, by the front of the building) stays closed
	fn qiblaEdge eg =
	(
		local q = false, d
		if bType == 7 and gFront != undefined and not eg[6] then
		(
			d = if bQibla == 2 then gFront[3] else if bQibla == 3 then -gFront[2] else if bQibla == 4 then gFront[2] else -gFront[3]
			q = (dot eg[3] d) > 0.9
		)
		q
	)
	fn groundFloor rings edges y fh =
	(
		local z0 = y + bSlabT, z1 = y + fh, eg, bays, bayW, b, t, tn, pw = bColW, beamH = 0.6, zTop, rt, rz, zs, pointed, p, dep = bColW * 1.3
		if wallG() then (for eg in edges do groundWallEdge eg y fh; cornerBases edges)
		else
		(
			-- structure on the facade line
			for eg in edges do
			(
				bays = gridBays eg; bayW = gridW eg
				-- a side whose inner block stands on the column line (set-back under 0.6 m) has no arcade
				if (bGround >= 3 and bGround <= 5) and not eg[6] and (arcSideD eg[3] bArcD) < 0.6 then continue
				-- the qibla wall has no arcade in front of it
				if qiblaEdge eg then continue
				if bGround == 3 or bGround == 4 then
				(
					-- arcade: beam, columns, arches and imposts share one depth dep behind the facade line
					zTop = z1 - beamH
					ebox 1 eg 0 eg[4] zTop z1 (-dep) 0
					if isCls() then ebox 13 eg 0 eg[4] (zTop - 0.05) (zTop + 0.12) (-dep) 0
					for b = 0 to bays - 1 do
					(
						t = gGridM + b * bayW; tn = t + bayW
						if bGround == 4 and (tn - t - pw) > 0.5 then
						(
							pointed = (archKind()) == 3
							rt = (tn - t - dep) / 2.0
							rz = amin #((if pointed then rt * 1.25 else rt), zTop - z0 - 1.8)
							zs = zTop - rz
							-- the arch springs from the impost on top of the column, across the full impost width
							extColumn eg t (zs - 0.18) pw dep
							ebox (if (isCls()) or (isEgy()) or vStyle == 3 then 13 else 1) eg (t - dep / 2.0) (t + dep / 2.0) (zs - 0.18) zs (-dep) 0
							if rz > 0.2 then archSpandrel 1 eg (t + dep / 2.0) (tn - dep / 2.0) zs rz zTop (-dep) 0 pointed
							else ebox 1 eg (t + dep / 2.0) (tn - dep / 2.0) zs zTop (-dep) 0
							-- pier head: the wall over the column joins the two arches (no open gap above the impost)
							ebox 1 eg (t - dep / 2.0) (t + dep / 2.0) zs zTop (-dep) 0
						)
						else
						(
							extColumn eg t zTop pw dep
							-- classical columns carry the beam on a capital
							if isCls() and not (bFast or gFastOv or gSafe > 0) then ebox 13 eg (t - dep / 2.0) (t + dep / 2.0) (zTop - 0.2) zTop (-dep) 0
						)
					)
				)
				else if bGround == 5 then
				(
					for b = 0 to bays - 1 do extColumn eg (gGridM + b * bayW) z1 pw (pw + 0.1)
				)
				-- the columns stand out of the facade line: the slab over them comes out to their outer face
				if (bGround == 3 or bGround == 4 or bGround == 5) and not eg[6] then
				(
					local cOutF = (if bGround == 5 then 0.3 * pw - 0.05 else 0.15 * pw) + 0.02
					if cOutF > 0.01 then
					(
						-- (ebox mitres the corners, so the band closes round them)
						ebox 7 eg 0 eg[4] z1 (z1 + bSlabT) 0 cOutF
					)
				)
				else
				(
					-- shop front: slim piers at the corners and a fascia under the slab
					ebox 1 eg 0 0.3 0 z1 (-0.3) 0
					ebox 1 eg (eg[4] - 0.3) eg[4] 0 z1 (-0.3) 0
					ebox 1 eg 0 eg[4] (z1 - 0.35) z1 (-0.3) 0
					-- shops with rolling shutters (and garage doors): a pier on every bay line, a shutter in every bay
					if bGround == 7 or ((garageCount eg) > 0) then
					(
						for b = 0 to bays - 1 do
						(
							t = gGridM + b * bayW; tn = t + bayW
							if b > 0 and not (inEntZone eg (t - 0.2) (t + 0.2)) then ebox 1 eg (t - 0.18) (t + 0.18) 0 z1 (-0.3) 0
							if not (inEntZone eg t tn) and not (inEnt eg 1 t tn) then
							(
								rt = amax #(t + (if b == 0 then 0.3 else 0.18), 0.3); rz = amin #(tn - (if b == bays - 1 then 0.3 else 0.18), eg[4] - 0.3)
								if (garageAt eg b bays) then (rollShutter eg rt rz z0 (z1 - 0.35 - (if bShutBox then 0.33 else 0.0)) (-0.12) 1 bShutOpen; garageRamp eg rt rz z0)
								else if bGround == 7 and (rz - rt) > 0.6 then rollShutter eg rt rz z0 (z1 - 0.35 - (if bShutBox then 0.33 else 0.0)) (-0.12) bShutType bShutOpen
							)
						)
					)
				)
			)
			-- arcades / pilotis: the inner block keeps its own set-back on each side and its own kind
			if not (shopG()) then (gSideD = true; gInK = bInType)
			glassEnvelope rings (if (shopG()) then 0.3 else bArcD) y (if (shopG()) then fh - 0.35 else fh) (gEnt != 3 and gEnt != 5) true
			gSideD = false; gInK = 1
			if shopG() then cornerBases edges
		)
		-- the qibla wall: closed from the ground to the top of this floor
		for eg in edges where qiblaEdge eg do ebox 1 eg 0 eg[4] z0 z1 (-0.02) 0.3
	)
	-- a balcony in front of t0..t1, depth d, would run into another part of the same floor (an H notch, a turned floor)
	-- two facade edges on the same line (the same facade on another floor): offset of eg along ref, or undefined
	fn lineOff eg ref = if (dot eg[2] ref[2]) > 0.999 and (abs (dot (eg[1] - ref[1]) ref[3])) < 0.05 then dot (eg[1] - ref[1]) ref[2] else undefined
	-- no balcony where a radical element passes in front of the facade
	fn radBlocked eg f t0 t1 =
	(
		local hit = false, z, k
		for z in gRadKeep while not hit do if f >= z[4] and f <= z[5] then
		(
			k = lineOff eg z[1]
			if k != undefined and k + t1 > z[2] and k + t0 < z[3] then hit = true
		)
		hit
	)
	fn radKeep eg t0 t1 f0 f1 = append gRadKeep #(eg, t0, t1, f0, f1)
	fn balBlocked eg f t0 t1 d =
	(
		local hit = false, k, p
		for k = 0 to 6 while not hit do
		(
			p = ept eg (t0 + (t1 - t0) * k / 6.0) 0 (d + 0.6)
			if inFoot gPlans[f][1] p.x p.y then hit = true
		)
		hit
	)
	-- balcony spans of one facade: per bay or continuous, kept clear of the corners, of the entrance
	-- and of terraces (the terrace itself is the balcony there); every balcony also gets a door
	-- the whole floor of a balcony is free: not over the roof of the floor below (that is a terrace), not in this
	-- floor's own outline; checked on a grid over its area (turned / slid floors leave odd shapes)
	fn balFree eg f t0 t1 d =
	(
		local isOk = true, k, n = amax #(2, ((t1 - t0) / 0.5) as integer), o, p
		for k = 0 to n while isOk do for o in #(0.15, d * 0.5, d - 0.05) while isOk do
		(
			p = ept eg (t0 + (t1 - t0) * k / (n as float)) 0 o
			if inFoot gPlans[f][1] p.x p.y then isOk = false
			else if f >= 2 and (inFoot gPlans[f - 1][1] p.x p.y) then isOk = false
		)
		isOk
	)
	fn balSpans eg f =
	(
		local bays, bayW, b, spans = #(), cut = #(), sp, out = #(), d = amax #(vBalDepth, balMin()), cm = (cornerM eg true) + 0.05, cme = (cornerM eg false) + 0.05
		if vBalcony > 1 and not eg[6] and eg[4] >= 2 and not (isTerrace eg f) and (sideOn vBalSides eg) then
		(
			bays = gridBays eg; bayW = gridW eg
			if vBalcony == 3 then (if (balconyAt eg f 0) then spans = #(#(cm, eg[4] - cme)))
			else for b = 0 to bays - 1 where (balconyAt eg f b) do append spans #(gGridM + b * bayW + 0.25, gGridM + b * bayW + bayW - 0.25)
			-- a continuous balcony is split around the space kept free above the entrance canopy
			if (entReserved eg f 0 eg[4]) then
			(
				local ez = entZoneT eg
				spans = cutSpan spans ez[1] ez[2]
			)
			for sp in spans do
			(
				sp[1] = amax #(sp[1], cm); sp[2] = amin #(sp[2], eg[4] - cme)
				-- smallest usable balcony: 2.4 m long (a door with free floor on both sides) and terrMin deep
				if sp[2] - sp[1] >= bBalMinL and (balFree eg f sp[1] sp[2] d) and not (inEnt eg f sp[1] sp[2]) and not (onTerrace eg f sp[1] sp[2] 0.3) and not (onTerrace eg f sp[1] sp[2] (d + 0.05)) and not (balBlocked eg f sp[1] sp[2] d) and not (radBlocked eg f sp[1] sp[2]) then append out sp
			)
		)
		out
	)
	-- one facade of an upper floor
	fn upperEdge eg f y fh =
	(
		local z0 = y + bSlabT, z1 = y + fh, typ = vFacade, bays, bayW, b, t0, t1, ww, w0, w1, c, a0, a1, kind, terr, door, dh, skp, sd, sp
		facadeStyle eg f
		if bMixBy == 3 and (mixedIn()) and (findItem (ovList f)[1] "bFacade") == 0 then typ = styleFacade bStyle2
		-- mosque: the qibla wall is closed (solid)
		local qib = qiblaEdge eg
		terr = isTerrace eg f
		bays = gridBays eg; bayW = gridW eg
		-- the balconies that are really built on this facade: a door is placed only inside one of them
		local bsp = balSpans eg f, spD, balD, tdr = terrDoorsOn eg f
		-- organic / deconstructivist: a different facade on every floor (repeatable with the seed)
		if bMix and ((isOrg()) or (isDec())) and typ != 3 then
		(
			local mixT = if isOrg() then #(9, 2, 6, 9) else #(1, 2, 4, 9, 6)
			typ = mixT[1 + ((mod (((prnd ((decKey f) + 37)) + 1.0) * 1000.0) mixT.count) as integer)]
		)
		if qib then typ = 7
		-- slab edge band / classic string course: built per facade only on the floor of a double-height entrance
		-- (it leaves the portal open); every other floor gets one continuous ring band (ringBand)
		if f == 2 and gEnt == 3 and (bandOn()) and not eg[6] then
		(
			local bo = amax #(vBand, (if (isCls()) or (isEgy()) then 0.12 else 0.0)), md = if (isCls()) or (isEgy()) then 13 else 4
			if f == 2 and gEnt == 3 and (isFront eg) then (ebox md eg 0 gEntT0 (y - 0.02) (y + bSlabT + 0.08) 0 bo; ebox md eg gEntT1 eg[4] (y - 0.02) (y + bSlabT + 0.08) 0 bo)
			else ebox md eg 0 eg[4] (y - 0.02) (y + bSlabT + 0.08) 0 bo
		)
		-- the bay grid starts after the corner columns of an arcade: close the wall strip at both corners
		if gGridM > 0.001 and typ != 3 then (wallPiece eg 0 gGridM z0 z1 false; wallPiece eg (eg[4] - gGridM) eg[4] z0 z1 false)
		if typ == 3 then
		(
			-- curtain wall: the glass envelope is built per floor; the slab between two floors shows as a concrete band
			ebox 4 eg 0 eg[4] (y - 0.02) (z0 + 0.02) (-0.12) 0.03
		)
		else if typ == 7 or eg[4] < (amin #(1.2, vBay * 0.4)) then
		(
			if inEnt eg f 0 eg[4] then fillAround eg 0 eg[4] z0 z1 false else wallPiece eg 0 eg[4] z0 z1 false
			-- a solid facade is articulated, never a blank box: panel joints on the bay grid (shallow pilasters)
			-- and a band at the top of the floor
			if typ == 7 and eg[4] >= 6.0 and not eg[6] and not (bFast or gFastOv or gSafe > 0) then
			(
				for b = 1 to bays - 1 do (t0 = gGridM + b * bayW; if not (inEnt eg f (t0 - 0.2) (t0 + 0.2)) then ebox 13 eg (t0 - 0.12) (t0 + 0.12) z0 z1 0 0.06)
				ebox 13 eg 0 eg[4] (z1 - 0.25) z1 0 0.05
			)
		)
		else
		(
			-- ribbon windows become separate openings where doors are needed
			if typ == 2 and not (vBalcony > 1 or (vBalDoors and (terr or (isOrg())))) then
			(
				wallPiece eg 0 eg[4] z0 (z0 + vSill) false
				wallPiece eg 0 eg[4] (amin #(openLim f z1, z0 + vSill + vWinH)) z1 false
				for b = 0 to bays - 1 do
				(
					bayStyle f b eg[5]
					t0 = gGridM + b * bayW; t1 = t0 + bayW
					if inEnt eg f t0 t1 then fillAround eg t0 t1 (z0 + vSill) (amin #(openLim f z1, z0 + vSill + vWinH)) false
					else
					(
						ebox 2 eg t0 t1 (z0 + vSill) (amin #(openLim f z1, z0 + vSill + vWinH)) (-vReveal - 0.02) (-vReveal)
						interiorBay eg t0 t1 z0 z1
						if not (bFast or gFastOv or gSafe > 0) then ebox 3 eg (t0 - 0.03) (t0 + 0.03) (z0 + vSill) (amin #(openLim f z1, z0 + vSill + vWinH)) (-vReveal - 0.03) (-vReveal + 0.06)
					)
				)
				shading eg f 0 eg[4] (z0 + vSill) (amin #(openLim f z1, z0 + vSill + vWinH)) false
			)
			else
			(
				if typ == 2 then typ = 1
				local typ0 = typ, sf2 = styleFacade bStyle2, ownF = (findItem (ovList f)[1] "bFacade") > 0
				for b = 0 to bays - 1 do
				(
					bayStyle f b eg[5]
					-- mixed by bays: a bay of the second style gets that style's window (slit, arched, French, tall)
					typ = if bMixBy == 1 and (mixedIn()) and not ownF and (findItem #(1, 4, 8, 9, 10) sf2) > 0 and (findItem #(1, 4, 8, 9, 10) typ0) > 0 then sf2 else typ0
					t0 = gGridM + b * bayW; t1 = t0 + bayW
					skp = (typ == 5 and (mod (b + f) 2) == 1) or (typ == 6 and ((prnd ((decKey f) * 53 + b * 7 + 3)) + 1.0) / 2.0 < 0.12)
					balD = false; spD = undefined
					for sp in bsp where (amin #(sp[2], t1)) - (amax #(sp[1], t0)) > 0.9 do (balD = true; spD = sp)
					door = balD or (vBalDoors and ((terrOK eg f t0 t1) or ((isOrg()) and not eg[6]))) or (eg[6] and (courtD()) > 0.1 and (mod b 2) == 0)
					-- the door every terrace gets (terraceRails): the bay that holds most of it
					if not door then for sp in tdr where (amin #(sp[2], t1)) - (amax #(sp[1], t0)) > 0.6 do (door = true; spD = sp; balD = true)
					if inEnt eg f t0 t1 then fillAround eg t0 t1 z0 z1 false
					else if skp and not door then wallPiece eg t0 t1 z0 z1 false
					else
					(
						ww = bayW * vWinW / 100.0; c = compC t0 t1 b bays ww
						w0 = z0 + (amin #(vSill, fh - 1.0)); w1 = amin #(openLim f z1, w0 + vWinH)
						if typ == 4 then (ww = amin #(bayW * 0.8, vSlitW); w0 = z0 + 0.1; w1 = openLim f z1)
						if typ == 9 then (w0 = z0 + 0.05; w1 = openLim f z1)
						if typ == 10 then (w0 = z0 + 0.02; w1 = z0 + (z1 - z0) * vFrH / 100.0)
						-- free windows: the same in every floor of a block (one over the other)
						if typ == 6 then (ww = bayW * (0.3 + 0.5 * ((prnd ((decKey f) * 53 + b * 7 + 1)) + 1.0) / 2.0); c = t0 + ww / 2.0 + 0.2 + (((prnd ((decKey f) * 53 + b * 7 + 2)) + 1.0) / 2.0) * (amax #(0.0, bayW - ww - 0.4)))
						if door then
						(
							ww = amin #(bayW - 0.3, amax #(0.9, ww)); c = (t0 + t1) / 2.0
							w0 = z0; w1 = amin #(openLim f z1, z0 + vDoorH)
						)
						if w1 - w0 < 0.6 then w0 = amax #(z0 + 0.05, w1 - 0.6)
						-- keep the opening and its side ornaments inside the bay and away from the corners
						sd = if typ == 10 then amax #(0.3, ornSide()) else ornSide()
						a0 = amax #(t0 + 0.1 + sd, (cornerM eg true) + sd, c - ww / 2.0); a1 = amin #(t1 - 0.1 - sd, eg[4] - (cornerM eg false) - sd, c + ww / 2.0)
						-- a balcony door stays inside its balcony, with free floor on both sides
						if door and balD then (a0 = amax #(a0, spD[1] + 0.25); a1 = amin #(a1, spD[2] - 0.25))
						-- too narrow for a door: a window; too narrow for a window: plain wall
						if door and (a1 - a0) < 0.8 then (door = false; w0 = z0 + (amin #(vSill, fh - 1.0)); w1 = amin #(openLim f z1, w0 + vWinH))
						if (a1 - a0) < 0.45 then wallPiece eg t0 t1 z0 z1 false
						else
						(
							if door then
							(
								wallPiece eg t0 t1 w1 z1 false; wallPiece eg t0 a0 w0 w1 false; wallPiece eg a1 t1 w0 w1 false
								doorUnit eg a0 a1 w0 w1 vDoorStyle vReveal
							)
							else if typ == 10 then frenchWin eg t0 t1 z0 z1 a0 a1 w0 w1 false f (amax #(t0, 0.3)) (amin #(t1, eg[4] - 0.3))
							else
							(
								kind = if typ == 8 then archKind() else 1
								winOpening eg t0 t1 z0 z1 a0 a1 w0 w1 kind false
							)
							interiorBay eg t0 t1 z0 z1
							if vFrames > 0 and not (bFast or gFastOv or gSafe > 0) and not (isCls()) and not (isEgy()) then
							(
								ebox 5 eg (a0 - 0.12) (a1 + 0.12) w1 (w1 + 0.12) 0 vFrames
								if not door then ebox 5 eg (a0 - 0.12) (a1 + 0.12) (w0 - 0.12) w0 0 vFrames
								ebox 5 eg (a0 - 0.12) a0 w0 w1 0 vFrames; ebox 5 eg a1 (a1 + 0.12) w0 w1 0 vFrames
							)
							if isCls() and typ != 10 then classicSurround eg a0 a1 w0 w1 z0 (headLim f z1) b f
							if isEgy() and not door and typ != 10 then egyFrame eg a0 a1 w0 w1 ((headLim f z1) + 0.08)
							if vStyle == 4 and vSub != 2 and not door and typ != 10 then shutters eg a0 a1 w0 w1 (amax #(t0, 0.3)) (amin #(t1, eg[4] - 0.3))
							shading eg f a0 a1 w0 w1 door
							if vMashSides > 1 and not door and not (entReserved eg f t0 t1) and (sideOn (vMashSides - 1) eg) and (mashPick b f) then mashUnit eg t0 t1 a0 a1 w0 w1 z0 (headLim f z1)
						)
					)
				)
			)
		)
		if (clsFull()) and not eg[6] and not (bFast or gFastOv or gSafe > 0) then quoins eg y (y + fh)
		-- art deco: slim vertical piers on every bay line
		if (isDeco()) and not eg[6] then for b = 0 to bays do ebox 13 eg ((gGridM + b * bayW) - 0.14) ((gGridM + b * bayW) + 0.14) y (y + fh) 0 0.2
		floorStyle f
	)
	fn balconies eg f y =
	(
		local d = amax #(vBalDepth, balMin()), t0, t1, ys = y + bSlabT, e1, e2, sp
		for sp in (balSpans eg f) do
		(
			t0 = sp[1]; t1 = sp[2]
			ebox 4 eg t0 t1 y ys 0 d
			if isCls() then ebox 13 eg t0 t1 (y - 0.15) y 0 (d - 0.1)
			else if bSoffit then ebox 12 eg t0 t1 (y - 0.04) y 0.02 (d - 0.02)
			railRun eg t0 t1 ys d vRail 1.1
			e1 = #(eg[1] + eg[2] * t0, eg[3], -eg[2]); e2 = #(eg[1] + eg[2] * t1, eg[3], eg[2])
			railRun e1 0 d ys 0 vRail 1.1
			railRun e2 0 d ys 0 vRail 1.1
		)
	)
	-- every part of a facade that is a door (balconies, terraces): nothing may pass in front of these
	fn doorSpansOf eg f =
	(
		local out = #(), sp, b, bays = gridBays eg, bayW = gridW eg, t0
		for sp in (balSpans eg f) do append out sp
		for b = 0 to bays - 1 do
		(
			t0 = gGridM + b * bayW
			if vBalDoors and (terrOK eg f t0 (t0 + bayW)) then append out #(t0 + 0.1, t0 + bayW - 0.1)
		)
		for sp in (terrDoorsOn eg f) do append out sp
		out
	)
	-- the terrace in front of facade e2 of floor fUp at t: free roof of the floor below, td deep, near terrace chain c
	fn terrFront e2 t fUp td c =
	(
		local isOk = true, o, p, near = false, q
		for o in #(0.3, td * 0.6, td) while isOk do
		(
			p = ept e2 t 0 o
			if not ((inFoot gPlans[fUp - 1][1] p.x p.y) and not (inFoot gPlans[fUp][1] p.x p.y)) then isOk = false
		)
		if isOk then
		(
			p = ept e2 t 0 0.6
			for q in c[1] while not near do if (distance [p.x, p.y, 0] [q.x, q.y, 0]) < c[2] + 4.0 then near = true
		)
		isOk and near
	)
	-- the doors onto a terrace chain c (#(points on the terrace, depth)): every bay of floor fUp whose whole width
	-- looks onto the terrace becomes a door (the terrace is reached through doors, not seen through windows);
	-- when no bay fits, one door in the longest stretch with terrace in front
	fn terrDoorFor c fUp =
	(
		local best = 0.0, bE = undefined, b0 = 0.0, b1 = 0.0, e2, t, s0, isOk, k, n, bwd, t0, t1, cnt = 0, td = amax #(1.2, amin #(bTerrMinD, c[2] - 0.1))
		for e2 in (edgesOf gPlans[fUp][1]) where not e2[6] and e2[4] > 1.2 do
		(
			n = gridBays e2; bwd = gridW e2
			for k = 0 to n - 1 do
			(
				t0 = gGridM + k * bwd; t1 = t0 + bwd
				if t1 - t0 >= 1.2 and not (entReserved e2 fUp t0 t1) and (terrFront e2 (t0 + 0.3) fUp td c) and (terrFront e2 ((t0 + t1) / 2.0) fUp td c) and (terrFront e2 (t1 - 0.3) fUp td c) then
				(
					append gTerrDoor #(fUp, e2[1], e2[2], t0 + 0.15, t1 - 0.15); cnt += 1
				)
			)
			s0 = -1.0; t = 0.1
			while t <= e2[4] - 0.1 do
			(
				isOk = (terrFront e2 t fUp td c) and not (entReserved e2 fUp (t - 0.1) (t + 0.1))
				if isOk then (if s0 < 0 then s0 = t; if t - s0 > best then (best = t - s0; bE = e2; b0 = s0; b1 = t))
				else s0 = -1.0
				t += 0.2
			)
		)
		if cnt == 0 and bE != undefined and best >= 1.4 then
		(
			local m = (b0 + b1) / 2.0, d0, d1
			d0 = amax #(b0, m - 0.8); d1 = amin #(b1, m + 0.8)
			if d1 - d0 >= 1.4 then append gTerrDoor #(fUp, bE[1], bE[2], d0, d1)
		)
	)
	-- railings / parapets around the open part of a roof where the floor above is smaller
	-- how deep the open roof is at t (from the edge in to the wall of the floor above), up to 6 m
	fn terrDepth eg t fUp =
	(
		local o = 0.1, p, dd = 6.0
		while o < 6.0 do
		(
			p = ept eg t 0 (-o)
			if inFoot gPlans[fUp][1] p.x p.y then (dd = o; o = 99.0) else o += 0.1
		)
		dd
	)
	fn terrRet eg t dd yTop st2 h atStart =
	(
		-- the railing turns at its end and runs back to the wall of the floor above (closed, nobody can step off)
		local re = #(ept eg t 0 0.0, -eg[3], (if atStart then -eg[2] else eg[2]))
		if dd > 0.2 then railRun re 0.0 (amin #(dd, 5.9) - 0.02) yTop 0 st2 h
	)
	-- the nearest point of the wall of floor fUp: #(point, its facade, place on it, distance)
	fn wallHit p fUp =
	(
		local best = 1e9, res = undefined, e2, tt, q, dd
		for e2 in (edgesOf gPlans[fUp][1]) do
		(
			tt = amax #(0.0, amin #(e2[4], dot (p - e2[1]) e2[2]))
			q = e2[1] + e2[2] * tt
			dd = distance [p.x, p.y, 0] [q.x, q.y, 0]
			if dd < best then (best = dd; res = #(q, e2, tt, dd))
		)
		res
	)
	-- the end of a railing at t: one turn, straight to the wall of the floor above, landing on the wall between two
	-- openings (never in a window or door). Nothing when the railing already meets the wall. Gives back the (moved) t
	fn railReturn eg t fUp yTop st2 h atStart =
	(
		local p = ept eg t 0 0.0, w = wallHit p fUp, n, bwd, k, tk, cs, tn, p2, w2, dir, ln, nrm
		if w == undefined or w[4] < 0.35 or w[4] > 6.0 then return t
		n = gridBays w[2]; bwd = gridW w[2]
		k = amax #(0, amin #(n, ((w[3] - gGridM) / bwd + 0.5) as integer))
		tk = gGridM + k * bwd
		cs = dot eg[2] w[2][2]
		if (abs cs) > 0.7 and (abs (tk - w[3])) > 0.05 then
		(
			tn = t + (tk - w[3]) / cs
			if tn > 0.05 and tn < eg[4] - 0.05 then
			(
				p2 = ept eg tn 0 0.0; w2 = wallHit p2 fUp
				if w2 != undefined and w2[4] >= 0.35 and w2[4] <= 6.0 and not (inFoot gPlans[fUp][1] p2.x p2.y) then (t = tn; p = p2; w = w2)
			)
		)
		dir = [w[1].x - p.x, w[1].y - p.y, 0]; ln = length dir
		if ln < 0.3 then return t
		dir = dir / ln
		nrm = normalize (cross dir [0, 0, 1])
		if (dot nrm eg[2]) * (if atStart then -1.0 else 1.0) < 0.0 then nrm = -nrm
		railRun #([p.x, p.y, 0], dir, nrm, ln) 0.0 (ln - 0.02) yTop 0 st2 h
		t
	)
	-- railings / parapets around the open part of a roof where the floor above is smaller:
	-- deep enough to walk on -> railing (closed back to the wall at both ends); a narrow ledge -> a low closed curb
	fn terraceRails edges fUp yTop =
	(
		local eg, t, st = 0.2, s0, c0, dd, d0, dPrev, cls, st2, h, tm = terrMin(), tt, ra, rb, own, lng
		st2 = if vBalcony > 1 then vRail else 2
		h = if vBalcony > 1 then 1.1 else bParapet
		-- turned / twisted floors leave slivers of roof: a light glass railing, no curbs on the thin parts, no stubs
		local turned = (isDec()) or bTwist != 0.0 or bLean != 0.0, lenMin = bTerrMinL
		tm = bTerrMinD
		if turned then (st2 = if vRail == 2 then 1 else vRail; h = 1.1)
		if bTerrRail > 1 then (st2 = bTerrRail - 1; h = bTerrRailH) else if vBalcony > 1 or turned then h = bTerrRailH
		-- no terraces: the moved floors leave a plain roof, set-backs keep a low parapet
		if bTerrMode == 2 then (if turned then return ok; st2 = 2; h = bParapet; lenMin = 0.9)
		-- pass 1: the open runs along every facade of the lower floor (a run = roof not covered by the floor above);
		-- inside a run only the parts at least tm deep are terrace (segs), the thin rest stays plain roof edge
		local runs = #(), ei, r, k, mx, c, pts, segs, sa, ar, q, ta, tb, cS, cE, p2
		if h > 0 then for ei = 1 to edges.count where not edges[ei][6] do
		(
			eg = edges[ei]
			s0 = -1.0; t = 0.0; mx = 0.0; segs = #(); sa = -1.0; ar = 0.0
			while t < eg[4] - 0.001 do
			(
				tt = amin #(t + st / 2.0, eg[4])
				dd = terrDepth eg tt fUp
				if dd >= 0.15 then
				(
					if s0 < 0 then (s0 = t; mx = 0.0; segs = #(); sa = -1.0; ar = 0.0)
					mx = amax #(mx, dd)
					if dd >= tm or bTerrMode == 2 then (if sa < 0 then sa = t; ar += (amin #(dd, 6.0)) * st)
					else if sa >= 0 then (append segs #(sa, t); sa = -1.0)
				)
				else if s0 >= 0 then
				(
					if sa >= 0 then (append segs #(sa, t); sa = -1.0)
					if t - s0 > 0.3 then append runs #(ei, s0, t, mx, segs, ar)
					s0 = -1.0
				)
				t += st
			)
			if s0 >= 0 then
			(
				if sa >= 0 then append segs #(sa, eg[4])
				if eg[4] - s0 > 0.3 then append runs #(ei, s0, eg[4], mx, segs, ar)
			)
		)
		-- the roof over the entrance (porch, canopy, the ground floor standing out in front) stays a plain roof:
		-- no terrace, railing or door there; a low curb closes its edge
		local ez, sl0, sl1
		if entZoneF fUp and bTerrMode != 2 then for r in runs do
		(
			ez = entZoneT edges[r[1]]
			if ez != undefined and ez[2] > r[2] and ez[1] < r[3] then
			(
				sl0 = 0.0; for q in r[5] do sl0 += q[2] - q[1]
				r[5] = cutSpan r[5] ez[1] ez[2]
				sl1 = 0.0; for q in r[5] do sl1 += q[2] - q[1]
				r[6] = if sl0 > 0.01 then r[6] * sl1 / sl0 else 0.0
				ta = amax #(r[2], ez[1]); tb = amin #(r[3], ez[2])
				if tb - ta > 0.2 then ebox 1 edges[r[1]] ta tb yTop (yTop + 0.3) (-0.2) 0
			)
		)
		-- pass 2: runs that meet round a corner are one terrace (a chain)
		local ch = #(), ci, cn, chL, chD, chS, chA, okC, cid
		for k = 1 to runs.count do append ch k
		for k = 1 to runs.count do
		(
			r = runs[k]; eg = edges[r[1]]
			if r[3] >= eg[4] - 0.01 and eg[10] > 0 then for ci = 1 to runs.count where runs[ci][1] == eg[10] and runs[ci][2] < 0.01 do
			(
				cid = ch[ci]
				for cn = 1 to ch.count where ch[cn] == cid do ch[cn] = ch[k]
			)
		)
		gTerrCh = #()
		for cid in (makeUniqueArray ch) do
		(
			chL = 0.0; chD = 0.0; chS = 0.0; chA = 0.0
			for k = 1 to runs.count where ch[k] == cid do
			(
				chD = amax #(chD, runs[k][4]); chA += runs[k][6]
				for q in runs[k][5] do (chL += q[2] - q[1]; chS = amax #(chS, q[2] - q[1]))
			)
			-- a terrace: deep enough, long enough on its longest straight side and big enough (area)
			okC = chD >= tm and chL > lenMin and chS >= (amin #(lenMin, 3.0)) and chA >= bTerrMinA
			if bTerrMode == 2 then okC = true
			if okC then
			(
				pts = #()
				for k = 1 to runs.count where ch[k] == cid do
				(
					r = runs[k]; eg = edges[r[1]]
					for ci = 1 to r[5].count do
					(
						q = r[5][ci]; ta = q[1]; tb = q[2]
						-- does the terrace go on round the corner (no railing back to the wall there)?
						cS = false; cE = false
						if ci == 1 and ta <= r[2] + 0.01 and r[2] < 0.01 then for p2 = 1 to runs.count where ch[p2] == cid and edges[runs[p2][1]][10] == r[1] and runs[p2][5].count > 0 and runs[p2][3] >= edges[runs[p2][1]][4] - 0.01 and (runs[p2][5][runs[p2][5].count])[2] >= runs[p2][3] - 0.01 do cS = true
						if ci == r[5].count and tb >= r[3] - 0.01 and r[3] >= eg[4] - 0.01 then for p2 = 1 to runs.count where ch[p2] == cid and runs[p2][1] == eg[10] and runs[p2][2] < 0.01 and runs[p2][5].count > 0 and (runs[p2][5][1])[1] <= 0.01 do cE = true
						-- where the terrace stops on the edge the railing turns back to the wall of the floor above,
						-- at a pier between two windows (never across a window)
						if bTerrMode != 2 and not cS then ta = railReturn eg ta fUp yTop st2 h true
						if bTerrMode != 2 and not cE then tb = railReturn eg tb fUp yTop st2 h false
						if tb - ta > 0.05 then railRun eg ta tb yTop 0 st2 h
						if bTerrPlant and bTerrMode != 2 and tb - ta > 1.6 then ebox 1 eg (ta + 0.3) (tb - 0.3) yTop (yTop + 0.55) (-0.65) (-0.12)
						append pts (ept eg ((ta + tb) / 2.0) 0 (-(amin #(r[4], 2.0)) / 2.0))
					)
				)
				if bTerrMode != 2 then append gTerrCh #(pts, chD)
			)
			-- a narrow ledge (not a terrace) on straight floors: a low curb so the edge reads as closed
			else if not turned and chD < tm then for k = 1 to runs.count where ch[k] == cid do (r = runs[k]; ebox 1 edges[r[1]] r[2] r[3] yTop (yTop + 0.3) (-0.2) 0)
			else if not turned and (chA < bTerrMinA or chL <= lenMin) then warn "A roof piece under a set-back is smaller than the smallest terrace: left as plain roof"
		)
		-- every terrace gets a door from the floor above: on the facade of that floor that faces the deepest free
		-- part of the terrace (the door still keeps free floor on both sides)
		if bTerrDoors and bTerrMode != 2 then for c in gTerrCh do terrDoorFor c fUp
	)
	/* ================= courtyard ================= */
	-- classic, Islamic, Mediterranean and Roman courtyards: a gallery (cloister / riwaq / loggia) on every floor
	fn courtGallery rings f y fh =
	(
		local eg, gd = courtD(), pw = 0.38, n, L, k, tk, tn, z0 = y + bSlabT, z1 = y + fh, zb, rz, zs, pointed = (archKind()) == 3, arched, st, sp, colB, mid
		if gd < 0.1 then return false
		arched = vStyle == 3 or vStyle == 5 or vStyle == 4 or vStyle == 6
		st = if (isCls()) then 4 else if vStyle == 3 then 2 else vRail
		mid = if (isCls()) or (isEgy()) then 13 else 1
		for eg in (edgesOf rings) where eg[6] do
		(
			L = eg[4]
			if (courtCols()) and L > 2.0 * pw + 1.5 then
			(
				-- columns on the court edge, a beam over them, arches between them (offsets < 0 = inside the footprint)
				zb = z1 - 0.45
				ebox 1 eg 0 L zb z1 (-pw) 0
				sp = L - pw
				n = amax #(1, (sp / vBay + 0.5) as integer)
				for k = 0 to n - 1 do
				(
					tk = pw / 2.0 + k * sp / n; tn = tk + sp / n
					if f == 1 then colBase eg tk pw pw
					colB = if f == 1 then colBaseH() else z0
					colShaft eg (ept eg tk 0 (-pw / 2.0)) (pw / 2.0) colB zb mid (pw / 2.0)
					if isCls() then ebox 13 eg (tk - pw * 0.6) (tk + pw * 0.6) (zb - 0.15) zb (-pw) 0
					if arched then
					(
						rz = amin #((tn - tk - pw) / 2.0 * (if pointed then 1.2 else 1.0), zb - z0 - 2.0)
						zs = zb - rz
						if rz > 0.25 then
						(
							archSpandrel 1 eg (tk + pw / 2.0) (tn - pw / 2.0) zs rz zb (-pw) 0 pointed
							ebox 1 eg (tk - pw / 2.0) (tk + pw / 2.0) zs zb (-pw) 0
						)
					)
					-- handrail between the columns
					if f > 1 then railRun eg (tk + pw / 2.0) (tn - pw / 2.0) z0 0 st 1.0
				)
			)
			-- other styles, and the short pieces of a curved court: a continuous handrail on the slab edge
			else if f > 1 then railRun eg 0 L z0 0 st 1.0
		)
	)
	-- the court itself: garden with crossing paths and a fountain (Islamic / classic / Roman), paved for the others
	fn courtCenter rings =
	(
		local cr, c = [0, 0, 0], xs = #(), ys = #(), w = 0.0, d = 0.0, gd = 2.2, garden, i, oct = #(), a
		cr = insetRing rings[2] rings 0.02
		for i = 1 to cr.count do (c += cr[i]; append xs cr[i].x; append ys cr[i].y)
		c /= cr.count
		garden = vStyle == 2 or vStyle == 3 or vStyle == 5
		slab #(cr) #(cr) 0.0 0.12 (if garden then 11 else 6)
		if garden then
		(
			w = (amax xs) - (amin xs); d = (amax ys) - (amin ys)
			ebox 6 #(c - [w / 2.0, 0, 0], [1, 0, 0], [0, -1, 0]) 0 w 0.12 0.16 (-0.8) 0.8
			ebox 6 #(c - [0, d / 2.0, 0], [0, 1, 0], [1, 0, 0]) 0 d 0.12 0.16 (-0.8) 0.8
		)
		-- fountain: an octagonal basin with water and a central jet
		if not garden or (amin #(w, d)) > 6.0 then
		(
			for i = 0 to 7 do (a = i * 45.0 + 22.5; append oct (c + [1.8 * (cos a), 1.8 * (sin a), 0]))
			slab #(oct) #(oct) 0.12 0.45 13
			-- water surface: built with a plain loop (a "collect" that reads the local c here hit a MAXScript
			-- closure bug: "Bad free thunk local member index when accessing local: c")
			local wat = #()
			for i = 1 to oct.count do append wat (c + (oct[i] - c) * 0.85)
			slab #(wat) #() 0.5 0.03 2
			prism 13 c 0.22 0.57 1.3 8
		)
	)
	/* ================= roof ================= */
	fn pitchedRoof ring yr =
	(
		local xs = colX ring, ys = colY ring
		local x0 = (amin xs) - bEave, x1 = (amax xs) + bEave, y0 = (amin ys) - bEave, y1 = (amax ys) + bEave
		local along = (x1 - x0) >= (y1 - y0), span = if along then y1 - y0 else x1 - x0
		local rh = span / 2.0 * (tan (pitchV())), lo = yr, hi, ym, xm, ins
		if gRoof == 6 then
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
			ins = if gRoof == 5 then amin #((y1 - y0) / 2.0, (x1 - x0) / 2.0 - 0.1) else 0.0
			addQuad [x0, y0, lo] [x1, y0, lo] [x1 - ins, ym, hi] [x0 + ins, ym, hi] [x0, y0, 0] [x1, y0, 0] [x1, ym, 0] [x0, ym, 0] 8 [0, -1, 1]
			addQuad [x0, y1, lo] [x1, y1, lo] [x1 - ins, ym, hi] [x0 + ins, ym, hi] [x0, y1, 0] [x1, y1, 0] [x1, ym, 0] [x0, ym, 0] 8 [0, 1, 1]
			addTri [x0, y0, lo] [x0, y1, lo] [x0 + ins, ym, hi] [y0, lo, 0] [y1, lo, 0] [ym, hi, 0] (if gRoof == 5 then 8 else 1) [-1, 0, 0.2]
			addTri [x1, y0, lo] [x1, y1, lo] [x1 - ins, ym, hi] [y0, lo, 0] [y1, lo, 0] [ym, hi, 0] (if gRoof == 5 then 8 else 1) [1, 0, 0.2]
			addQuad [x0, y0, lo] [x1, y0, lo] [x1, y1, lo] [x0, y1, lo] [x0, y0, 0] [x1, y0, 0] [x1, y1, 0] [x0, y1, 0] 8 [0, 0, -1]
		)
		else
		(
			hi = yr + rh; xm = (x0 + x1) / 2.0
			ins = if gRoof == 5 then amin #((x1 - x0) / 2.0, (y1 - y0) / 2.0 - 0.1) else 0.0
			addQuad [x0, y0, lo] [x0, y1, lo] [xm, y1 - ins, hi] [xm, y0 + ins, hi] [y0, x0, 0] [y1, x0, 0] [y1, xm, 0] [y0, xm, 0] 8 [-1, 0, 1]
			addQuad [x1, y0, lo] [x1, y1, lo] [xm, y1 - ins, hi] [xm, y0 + ins, hi] [y0, x1, 0] [y1, x1, 0] [y1, xm, 0] [y0, xm, 0] 8 [1, 0, 1]
			addTri [x0, y0, lo] [x1, y0, lo] [xm, y0 + ins, hi] [x0, lo, 0] [x1, lo, 0] [xm, hi, 0] (if gRoof == 5 then 8 else 1) [0, -1, 0.2]
			addTri [x0, y1, lo] [x1, y1, lo] [xm, y1 - ins, hi] [x0, lo, 0] [x1, lo, 0] [xm, hi, 0] (if gRoof == 5 then 8 else 1) [0, 1, 0.2]
			addQuad [x0, y0, lo] [x1, y0, lo] [x1, y1, lo] [x0, y1, lo] [x0, y0, 0] [x1, y0, 0] [x1, y1, 0] [x0, y1, 0] 8 [0, 0, -1]
		)
	)
	/* ================= roof generator ================= */
	-- the roof is worked out along its long side (a) and across it (c); rw turns that into x / y
	fn rw along a c z = if along then [a, c, z] else [c, a, z]
	-- a roof plane from a grid of points (G[i][j]: i along the eave, j up the slope, j = 1 the eave):
	-- the tiles on top, the soffit th lower, and the fascia along the eave
	fn roofSurf G mid ms want eaveN th =
	(
		local i, j, a, b, c, d, dn = [0, 0, th]
		for i = 1 to G.count - 1 do for j = 1 to G[1].count - 1 do
		(
			a = G[i][j]; b = G[i + 1][j]; c = G[i + 1][j + 1]; d = G[i][j + 1]
			addQuad a b c d [i, j, 0] [i + 1, j, 0] [i + 1, j + 1, 0] [i, j + 1, 0] mid want
			addQuad (a - dn) (b - dn) (c - dn) (d - dn) [i, j, 0] [i + 1, j, 0] [i + 1, j + 1, 0] [i, j + 1, 0] ms (-want)
		)
		for i = 1 to G.count - 1 do
		(
			a = G[i][1]; b = G[i + 1][1]
			addQuad a b (b - dn) (a - dn) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid eaveN
		)
	)
	-- the edge of a gable part of a plane (from row jg up): barge board between top and soffit, and the gable wall
	-- under it down to the height of row jg
	fn roofGableEdge G iE jg nrm th =
	(
		local j, a, b, zb = G[iE][jg].z, dn = [0, 0, th]
		for j = jg to G[iE].count - 1 do
		(
			a = G[iE][j]; b = G[iE][j + 1]
			addQuad a b (b - dn) (a - dn) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 8 nrm
			if b.z - dn.z > zb + 0.01 then addQuad [a.x, a.y, zb] [b.x, b.y, zb] (b - dn) (a - dn) [0, zb, 0] [1, zb, 0] [1, b.z, 0] [0, a.z, 0] 1 nrm
		)
	)
	-- one roof over the rectangle a0..a1 x c0..c1 (no eaves) from height lo; returns its rise.
	-- gable (vg 0), hip (vg 1) or hip + gable / irimoya (vg 0.5: hip planes up to half the height, a gable above);
	-- the eaves can turn up (strongest at the corners), the ridge can sit off-centre (saltbox)
	fn roofTier along a0 a1 c0 c1 lo =
	(
		local eV = bEave, xa0 = a0 - eV, xa1 = a1 + eV, xc0 = c0 - eV, xc1 = c1 + eV, cm, run, hi, insF, vg, nu = 8, nv = 6, th = amax #(0.05, bRoofThick), cv = bRoofCurve
		local i, j, u, v, k, L, R, z, lift, F = #(), B = #(), EL = #(), ER = #(), rf, rb, rl, rr, cf, cb, jg, ms, hk, vw
		ms = if bStyle >= 10 and bStyle <= 12 then 12 else 7
		cm = xc0 + (xc1 - xc0) * (amax #(15.0, amin #(85.0, bRoofAsym))) / 100.0
		run = cm - xc0
		hi = lo + run * (tan (pitchV()))
		insF = amax #(0.0, amin #((xc1 - xc0) / 2.0, (xa1 - xa0) / 2.0 - 0.1))
		vg = if gRoof == 4 then (0.0) else if gRoof == 7 then (0.5) else (1.0)
		jg = ((vg * nv) as integer) + 1
		for i = 0 to nu do
		(
			u = i / (nu as float)
			rf = #(); rb = #()
			for j = 0 to nv do
			(
				v = j / (nv as float)
				L = xa0 + insF * (amin #(v, vg)); R = xa1 - insF * (amin #(v, vg))
				lift = cv * (1.0 - v) * (1.0 - v) * (0.35 + 0.65 * (pow (abs (2.0 * u - 1.0)) 3.0))
				z = lo + v * (hi - lo) + lift
				append rf (rw along (L + (R - L) * u) (xc0 + v * (cm - xc0)) z)
				append rb (rw along (L + (R - L) * u) (xc1 - v * (xc1 - cm)) z)
			)
			append F rf; append B rb
		)
		-- the hip ends (only up to vg)
		if vg > 0.0 then for i = 0 to nu do
		(
			u = i / (nu as float)
			rl = #(); rr = #()
			for j = 0 to jg - 1 do
			(
				v = j / (nv as float)
				L = xa0 + insF * v; R = xa1 - insF * v
				cf = xc0 + v * (cm - xc0); cb = xc1 - v * (xc1 - cm)
				lift = cv * (1.0 - v) * (1.0 - v) * (0.35 + 0.65 * (pow (abs (2.0 * u - 1.0)) 3.0))
				z = lo + v * (hi - lo) + lift
				append rl (rw along L (cf + (cb - cf) * u) z)
				append rr (rw along R (cf + (cb - cf) * u) z)
			)
			append EL rl; append ER rr
		)
		roofSurf F 8 ms (rw along (0) (-1) (1)) (rw along (0) (-1) (0)) th
		roofSurf B 8 ms (rw along (0) (1) (1)) (rw along (0) (1) (0)) th
		if EL.count > 0 and EL[1].count > 1 then (roofSurf EL 8 ms (rw along (-1) (0) (1)) (rw along (-1) (0) (0)) th; roofSurf ER 8 ms (rw along (1) (0) (1)) (rw along (1) (0) (0)) th)
		-- gable part of the ends: barge boards and the gable walls
		if vg < 1.0 then
		(
			roofGableEdge F 1 jg (rw along (-1) (0) (0)) th; roofGableEdge B 1 jg (rw along (-1) (0) (0)) th
			roofGableEdge F (nu + 1) jg (rw along (1) (0) (0)) th; roofGableEdge B (nu + 1) jg (rw along (1) (0) (0)) th
		)
		-- attic wall under the roof on the building line (no open gap between the top slab and the soffit)
		vw = if run > 0.01 then amin #(1.0, eV / run) else 1.0
		hk = vw * (hi - lo) + cv * (1.0 - vw) * (1.0 - vw) * 0.35 - th - 0.02
		if insF > 0.01 and vg > 0.0 then (vw = amin #(1.0, eV / insF); hk = amin #(hk, vw * (hi - lo) + cv * (1.0 - vw) * (1.0 - vw) * 0.35 - th - 0.02))
		if hk > 0.05 then planPrism 1 #(rw along a0 c0 0, rw along a1 c0 0, rw along a1 c1 0, rw along a0 c1 0) lo (lo + hk)
		-- ridge ends (Thai chofa / Chinese ridge horns) and upturned corner horns
		if bRidgeEnds and not (bFast or gFastOv or gSafe > 0) then
		(
			L = xa0 + insF * vg; R = xa1 - insF * vg
			rod 13 (rw along L cm hi) (rw along (L - 0.5) cm (hi + 1.0)) 0.07
			rod 13 (rw along R cm hi) (rw along (R + 0.5) cm (hi + 1.0)) 0.07
			if vg > 0.0 then for k in #(F[1][1], F[nu + 1][1], B[1][1], B[nu + 1][1]) do
				rod 13 k (k + (normalize ([k.x, k.y, 0] - (rw along ((xa0 + xa1) / 2.0) ((xc0 + xc1) / 2.0) 0))) * 0.4 + [0, 0, 0.6]) 0.05
		)
		hi - lo
	)
	-- the roof over the top floor (its bounding rectangle): one tier, or several smaller tiers stacked (pagoda / Thai)
	-- one pitched roof (with its tiers and, if chim, the chimneys) over the rectangle rx0..rx1 / ry0..ry1
	fn roofRect rx0 ry0 rx1 ry1 yr chim =
	(
		local ax0 = rx0, ax1 = rx1, cx0 = ry0, cx1 = ry1, along, ac, cc, ha, hc, k, nT = amax #(1, bRoofTiers), lo = yr, prevLo = yr, rise = 0.0, sc, n, i, a, cb, zt, t0, t1
		along = (ax1 - ax0) >= (cx1 - cx0)
		if not along then (t0 = ax0; t1 = ax1; ax0 = cx0; ax1 = cx1; cx0 = t0; cx1 = t1)
		ac = (ax0 + ax1) / 2.0; cc = (cx0 + cx1) / 2.0; ha = (ax1 - ax0) / 2.0; hc = (cx1 - cx0) / 2.0
		for k = 0 to nT - 1 do
		(
			sc = amax #(0.3, 1.0 - k * 0.25)
			if k > 0 then
			(
				-- the wall between two tiers
				lo = prevLo + rise * 0.55
				planPrism 1 #(rw along (ac - ha * sc) (cc - hc * sc) 0, rw along (ac + ha * sc) (cc - hc * sc) 0, rw along (ac + ha * sc) (cc + hc * sc) 0, rw along (ac - ha * sc) (cc + hc * sc) 0) prevLo lo
			)
			rise = roofTier along (ac - ha * sc) (ac + ha * sc) (cc - hc * sc) (cc + hc * sc) lo
			prevLo = lo
		)
		-- chimneys on the back slope of the lowest tier, standing 0.8 m over the ridge
		n = if chim then amax #(0, amin #(4, bChimney)) else 0
		zt = yr + hc * (tan (pitchV())) + 0.8
		for i = 1 to n do
		(
			a = ax0 + (ax1 - ax0) * i / (n + 1.0); cb = cc + hc * 0.45
			planPrism 1 #(rw along (a - 0.45) (cb - 0.45) 0, rw along (a + 0.45) (cb - 0.45) 0, rw along (a + 0.45) (cb + 0.45) 0, rw along (a - 0.45) (cb + 0.45) 0) yr zt
			planPrism 3 #(rw along (a - 0.55) (cb - 0.55) 0, rw along (a + 0.55) (cb - 0.55) 0, rw along (a + 0.55) (cb + 0.55) 0, rw along (a - 0.55) (cb + 0.55) 0) zt (zt + 0.12)
		)
	)
	-- a plan made of straight square corners (L, U, T, H, ...) split into rectangles (its wings); any other plan: its box
	fn rectsOf ring =
	(
		local n = ring.count, i, j, p, q, okF = true, xs = #(), k, xa, xb, xm, ys, rs = #(), r, hit, x, found
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1; p = ring[i]; q = ring[j]
			if (abs (p.x - q.x)) > 0.01 and (abs (p.y - q.y)) > 0.01 then okF = false
			found = false
			for x in xs while not found do if (abs (x - p.x)) < 0.01 then found = true
			if not found then append xs p.x
		)
		if not okF or n <= 4 then return #(#(amin (colX ring), amin (colY ring), amax (colX ring), amax (colY ring)))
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
		if rs.count == 0 then rs = #(#(amin (colX ring), amin (colY ring), amax (colX ring), amax (colY ring)))
		rs
	)
	-- pitched roofs over the top floor: one per wing (L, U, T, H and courtyard plans get crossing roofs that follow
	-- the plan, so no roof hangs open over an empty notch), the biggest wing gets the chimneys
	fn roofGen ring pcs yr =
	(
		local rs = #(), pc, r, big = 0, a, best = -1.0, i
		if pcs != undefined and pcs.count > 1 then (for pc in pcs do append rs #(amin (colX pc), amin (colY pc), amax (colX pc), amax (colY pc)))
		else rs = rectsOf ring
		for i = 1 to rs.count do (r = rs[i]; a = (r[3] - r[1]) * (r[4] - r[2]); if a > best then (best = a; big = i))
		for i = 1 to rs.count do (r = rs[i]; if (r[3] - r[1]) > 0.8 and (r[4] - r[2]) > 0.8 then roofRect r[1] r[2] r[3] r[4] yr (i == big))
	)
	-- pergola on a roof terrace: cover / depth %, height, spacing, style, position
	fn pergola ring yr =
	(
		local xs = colX ring, ys = colY ring
		local rx0 = (amin xs) + 0.6, rx1 = (amax xs) - 0.6, ry0 = (amin ys) + 0.6, ry1 = (amax ys) - 0.6
		local w, d, x0, x1, y0, y1, yp = yr + bPergH, g = amax #(0.2, bPergGap), x, y, cx
		if rx1 > rx0 + 1 and ry1 > ry0 + 1 then
		(
			w = (rx1 - rx0) * bPergCover / 100.0; d = (ry1 - ry0) * bPergDepth / 100.0
			cx = (rx0 + rx1) / 2.0; x0 = cx - w / 2.0; x1 = cx + w / 2.0
			-- the asked place, else the other two, else left out (the stair core / domes keep their place)
			local pp, ord = #(bPergPos), found = false, used = bPergPos
			for pp in #(1, 2, 3) where pp != bPergPos do append ord pp
			for pp in ord while not found do
			(
				case pp of
				(
					2: (y0 = (ry0 + ry1) / 2.0 - d / 2.0; y1 = y0 + d)
					3: (y0 = ry0; y1 = ry0 + d)
					default: (y1 = ry1; y0 = ry1 - d)
				)
				if not (occHit #(x0, y0, x1, y1)) then (found = true; used = pp)
			)
			if not found then (warn "Pergola left out: the roof core / domes take its place"; return false)
			if used != bPergPos then warn "Pergola moved: the roof core / domes take its place"
			occAdd #(x0, y0, x1, y1)
			-- columns and edge beams
			for p in #([x0, y0, 0], [x1, y0, 0], [x0, y1, 0], [x1, y1, 0]) do ebox 5 #(p - [0.08, 0, 0] - [0, 0.08, 0], [1, 0, 0], [0, -1, 0]) 0 0.16 yr yp (-0.16) 0
			ebox 5 #([x0, y0, 0], [1, 0, 0], [0, -1, 0]) 0 w (yp - 0.25) yp (-0.08) 0.08
			ebox 5 #([x0, y1, 0], [1, 0, 0], [0, -1, 0]) 0 w (yp - 0.25) yp (-0.08) 0.08
			if bPergStyle == 4 then ebox 5 #([x0, y0, 0], [1, 0, 0], [0, -1, 0]) 0 w yp (yp + 0.18) (-d) 0
			else
			(
				if bPergStyle == 1 or bPergStyle == 3 then (x = x0; while x <= x1 + 0.01 do (ebox 5 #([x, y0, 0], [0, 1, 0], [1, 0, 0]) 0 d yp (yp + 0.2) (-0.04) 0.04; x += g))
				if bPergStyle == 2 or bPergStyle == 3 then (y = y0; while y <= y1 + 0.01 do (ebox 5 #([x0, y, 0], [1, 0, 0], [0, -1, 0]) 0 w (yp + (if bPergStyle == 3 then 0.2 else 0.0)) (yp + (if bPergStyle == 3 then 0.32 else 0.2)) (-0.04) 0.04; y += g))
			)
		)
	)
	-- true when the box x0..x1 / y0..y1 lies inside the plan (sampled on its outline and centre)
	fn boxIn rings x0 y0 x1 y1 =
	(
		local okF = true, i, n = 4, t
		if not (inFoot rings ((x0 + x1) / 2.0) ((y0 + y1) / 2.0)) then okF = false
		for i = 0 to n while okF do
		(
			t = i / (n as float)
			if not (inFoot rings (x0 + (x1 - x0) * t) y0) or not (inFoot rings (x0 + (x1 - x0) * t) y1) then okF = false
			if okF and (not (inFoot rings x0 (y0 + (y1 - y0) * t)) or not (inFoot rings x1 (y0 + (y1 - y0) * t))) then okF = false
		)
		okF
	)
	-- place for the roof core (w x d) nearest to cx, cy with 1 m free around it; returns #(x, y, w, d) or undefined
	fn coreFit rings cx cy w d ex:undefined =
	(
		local xs = colX rings[1], ys = colY rings[1], x0 = amin xs, x1 = amax xs, y0 = amin ys, y1 = amax ys, sc, cw, cd, st, x, y, best = 1e9, res = undefined, dd, m = 1.0
		for sc in #(1.0, 0.8, 0.6, 0.45) while res == undefined do
		(
			cw = amax #(2.0, w * sc); cd = amax #(2.0, d * sc)
			st = amax #(0.75, (amax #(x1 - x0, y1 - y0)) / 24.0)
			x = x0 + cw / 2.0 + m
			while x <= x1 - cw / 2.0 - m + 0.001 do
			(
				y = y0 + cd / 2.0 + m
				while y <= y1 - cd / 2.0 - m + 0.001 do
				(
					dd = (x - cx) * (x - cx) + (y - cy) * (y - cy)
					if dd < best and not (occHit #(x - cw / 2.0, y - cd / 2.0, x + cw / 2.0, y + cd / 2.0)) and (ex == undefined or (x + cw / 2.0 < ex[1] or x - cw / 2.0 > ex[3] or y + cd / 2.0 < ex[2] or y - cd / 2.0 > ex[4])) and (boxIn rings (x - cw / 2.0 - m) (y - cd / 2.0 - m) (x + cw / 2.0 + m) (y + cd / 2.0 + m)) then (best = dd; res = #(x, y, cw, cd))
					y += st
				)
				x += st
			)
		)
		res
	)
	-- the parapet really built: a one-floor building (a kiosk, a shop, a pavilion: its roof is not walked on) gets a
	-- parapet scaled to it, and its whole crown (the parapet and the ornament on it) stays an eighth of its height at
	-- most (0.4 m at least), so a crown never reads as a second storey; the Pharaonic gorge cornice keeps its depth.
	-- Everything that stands on or measures from the parapet uses this height.
	fn parH =
	(
		local ph = bParapet, hb, cs
		if gNF == 1 and ph > 0 then
		(
			hb = (levelOf 1) + (heightOf 1); cs = amax #(0.45, amin #(1.0, hb / 10.0)); ph = ph * cs
			if not (isEgy()) then ph = amin #(ph, amax #(0.3, (amax #(0.4, hb * 0.125)) - (if vStyle == 3 then 0.55 * cs else if (isCls()) then 0.05 else 0.0)))
		)
		ph
	)
	fn roofParts rings pcs yr =
	(
		local eg, xs, ys, cx, cy, cw, cd, pc, t, k, ph = bParapet, isl = vStyle == 3, cls = isCls(), egy = isEgy(), rr, cc, cs = 1.0
		if gCoreR != undefined then occAdd gCoreR
		-- the scale of the parapet and its ornament follows the building: a one-floor building (a kiosk, a shop, a
		-- pavilion: its roof is not walked on) gets a low parapet and small crenellations, never a cage on top
		if gNF == 1 then cs = amax #(0.45, amin #(1.0, ((levelOf 1) + (heightOf 1)) / 10.0))
		ph = parH()
		if gRoof == 6 then pitchedRoof rings[1] yr
		else if gRoof >= 4 then roofGen rings[1] pcs yr
		else
		(
			-- parapet: classic balustrade, Islamic crenellations, or a plain wall
			if ph > 0 then for eg in (edgesOf rings) do
			(
				if cls and not eg[6] then
				(
					railRun eg 0 eg[4] yr 0 4 ph
					t = 0.0; while t <= eg[4] do (ebox 13 eg (amax #(0.0, t - 0.15)) (amin #(eg[4], t + 0.15)) yr (yr + ph + 0.05) (-0.3) 0; t += 3.0)
				)
				else
				(
					-- over the courtyard (an inner void) the parapet is a guard of 0.9 - 1.0 m, the rest open
					ebox 1 eg 0 eg[4] yr (yr + (if eg[6] then (amax #(0.9, amin #(1.0, ph))) else ph)) (-0.22) 0
					if isl and not eg[6] and not (bFast or gFastOv or gSafe > 0) then
					(
						t = 0.05
						while t + 0.6 * cs <= eg[4] do
						(
							ebox 1 eg t (t + 0.6 * cs) (yr + ph) (yr + ph + 0.2 * cs) (-0.22) 0
							ebox 1 eg (t + 0.1 * cs) (t + 0.5 * cs) (yr + ph + 0.2 * cs) (yr + ph + 0.38 * cs) (-0.22) 0
							ebox 1 eg (t + 0.2 * cs) (t + 0.4 * cs) (yr + ph + 0.38 * cs) (yr + ph + 0.55 * cs) (-0.22) 0
							t += 0.75 * cs
						)
					)
				)
			)
			-- classic cornice and Islamic frieze under the roof line
			for eg in (edgesOf rings) where not eg[6] do
			(
				if cls then
				(
					if vSub == 2 then ebox 13 eg (-0.25) (eg[4] + 0.25) (yr - 0.3) yr 0 0.25
					else
					(
						ebox 13 eg (-0.2) (eg[4] + 0.2) (yr - 0.45) (yr - 0.27) 0 0.18
						ebox 13 eg (-0.35) (eg[4] + 0.35) (yr - 0.27) (yr - 0.12) 0 0.32
						ebox 13 eg (-0.45) (eg[4] + 0.45) (yr - 0.12) yr 0 0.45
						-- dentils: a row of small blocks under the cornice
						if not (bFast or gFastOv or gSafe > 0) then (t = 0.05; while t + 0.12 <= eg[4] - 0.05 do (ebox 13 eg t (t + 0.12) (yr - 0.4) (yr - 0.27) 0 0.24; t += 0.26))
					)
				)
				-- Najdi: rows of small triangular vents along the top of the walls
				if isl and vSub == 2 and not (bFast or gFastOv or gSafe > 0) then (t = 0.4; while t < eg[4] - 0.3 do (triPrism 15 eg (t - 0.14) (t + 0.14) (yr + ph * 0.35) 0.24 0.0 0.012; t += 0.55))
				-- Pharaonic: torus roll and a flared cavetto (gorge) cornice at the top of the walls
				if egy then
				(
					ebox 13 eg (-0.12) (eg[4] + 0.12) (yr - 0.2) yr 0 0.12
					rr = yr + ph
					for k = 1 to 4 do ebox 13 eg (-0.12 - k * 0.08) (eg[4] + 0.12 + k * 0.08) (rr - 0.62 + (k - 1) * 0.14) (rr - 0.48 + (k - 1) * 0.14) 0 (0.06 + k * k * 0.035)
					ebox 13 eg (-0.5) (eg[4] + 0.5) rr (rr + 0.1) 0 0.62
				)
				if isl then
				(
					ebox 13 eg 0 eg[4] (yr - 0.75 * cs) (yr - 0.35 * cs) 0 0.05
					if not (bFast or gFastOv or gSafe > 0) then (t = 0.3 * cs; while t < eg[4] - 0.2 * cs do (ebox 13 eg (t - 0.08 * cs) (t + 0.08 * cs) (yr - 0.63 * cs) (yr - 0.47 * cs) 0.05 0.1; t += 0.6 * cs))
				)
			)
			if egy and not (bFast or gFastOv or gSafe > 0) and (wallG()) and bPodium == 0 and bTwist == 0.0 and bTaper == 100.0 and bStepEvery == 0 and bShape != 7 and bShape != 9 then
				for cc in rings[1] do prism 13 cc 0.13 0 (yr + ph - 0.62) 10
			if gRoof == 3 then for pc in pcs do slab #(xfPts pc 0.96 0.0) #() yr 0.12 11
			if gRoof == 2 then
			(
				if bDeck then for pc in pcs do slab #(xfPts pc 0.97 0.0) #() yr 0.05 12
				pergola rings[1] yr
			)
			-- a mosque has no stair headhouse on its roof (the prayer hall roof carries the domes only)
			if bType == 7 then ok
			else if gCore != undefined then
			(
				-- the stair core reaches the roof: the headhouse stands on it (lifts only: their overrun)
				local ce = #(gCore[1], gCore[2], gCore[3]), lst = if gCore[4] > 0 then gCore[4] + 0.3 else 0.0
				if bCore and gCore[4] > 0 and gNF >= 3 then ebox 1 ce 0 gCore[6] yr (yr + 3.0) 0 gCore[7]
				else if gCore[8] > 0 then ebox 1 ce lst gCore[6] yr (yr + 1.8) 0 (2.5)
				if bDomeOn and bCore then warn "Domes and the stair headhouse share the roof: move the core (Entrances, stairs & lifts > Core place)"
			)
			else if bCore and gNF >= 3 then
			(
				xs = colX rings[1]; ys = colY rings[1]
				cx = ((amin xs) + (amax xs)) / 2.0; cy = ((amin ys) + (amax ys)) / 2.0
				cw = amin #(5.0, ((amax xs) - (amin xs)) * 0.3); cd = amin #(6.0, ((amax ys) - (amin ys)) * 0.35)
				if gRoof == 2 then cy = (amin ys) + cd / 2.0 + 1.0
				-- the core must stand inside the roof with 1 m free to the parapet: the nearest place that fits
				-- (an H / U / L / courtyard roof has no roof in the middle of its box), smaller if nothing fits
				-- domes take the middle of the roof: the core keeps out of their footprint (it moves, gets smaller, or goes)
				local ex = undefined
				if bDomeOn then
				(
					local dx0 = amin xs, dx1 = amax xs, dy0 = amin ys, dy1 = amax ys, dw = dx1 - dx0, dd2 = dy1 - dy0, dR = (if bDomeD > 0.5 then bDomeD else (amin #(dw, dd2)) * 0.45) / 2.0 + 0.8, dn = amax #(1, bDomeN), dl = dR * 2.3 * (dn - 1) / 2.0 + dR
					local dcx = (dx0 + dx1) / 2.0, dcy = (dy0 + dy1) / 2.0
					ex = if dw >= dd2 then #(dcx - dl, dcy - dR, dcx + dl, dcy + dR) else #(dcx - dR, dcy - dl, dcx + dR, dcy + dl)
				)
				local fit = coreFit rings cx cy cw cd ex:ex
				if fit == undefined and bDomeOn then warn "Roof core left out: no room next to the domes"
				if fit != undefined then (ebox 1 #([fit[1] - fit[3] / 2.0, fit[2] - fit[4] / 2.0, 0], [1, 0, 0], [0, -1, 0]) 0 fit[3] yr (yr + 3.0) (-fit[4]) 0; occAdd #(fit[1] - fit[3] / 2.0, fit[2] - fit[4] / 2.0, fit[1] + fit[3] / 2.0, fit[2] + fit[4] / 2.0))
			)
		)
	)

	/* ================= sign / signboard ================= */
	-- the places of the sign on the front: #(t0, t1, z0, z1, o) (o = the wall face it is fixed to)
	-- floor f has a facade on the line of eg covering t0..t1 (the same wall plane, carried on up)
	fn edgeCovers eg f t0 t1 =
	(
		local r = false, e2, sOff
		if f < 1 or f > gPlans.count then return false
		for e2 in (edgesOf gPlans[f][1]) where not e2[6] and (dot e2[2] eg[2]) > 0.999 and (abs (dot (e2[1] - eg[1]) eg[3])) < 0.05 while not r do
		(
			sOff = dot (e2[1] - eg[1]) eg[2]
			if sOff - 0.05 <= t0 and sOff + e2[4] + 0.05 >= t1 then r = true
		)
		r
	)
	-- the top of the wall on the line of eg at t0..t1: up to the last floor that still stands on that line
	fn colTop eg t0 t1 =
	(
		local z = (levelOf 1) + (heightOf 1), f, goOn = true
		for f = 2 to gNF while goOn do (if edgeCovers eg f t0 t1 then z = (levelOf f) + (heightOf f) else goOn = false)
		z
	)
	-- the front facade of floor f: its edge facing the front (the frontmost one), or undefined
	fn frontOf f =
	(
		local best = undefined, bo = -1e9, e2, o
		if gFront == undefined or f < 1 or f > gPlans.count then return undefined
		for e2 in (edgesOf gPlans[f][1]) where not e2[6] and (dot e2[2] gFront[2]) > 0.99 and e2[4] > 2.0 do
		(
			o = dot (e2[1] - gFront[1]) gFront[3]
			if o > bo then (bo = o; best = e2)
		)
		best
	)
	fn signPlaces =
	(
		local eg = gFront, out = #(), z0 = (levelOf 1) + bSlabT, ceilG = (levelOf 1) + (heightOf 1), dTop, ch, w, c, lo, hi, zb, zt, o, yr, cz0, cz1, frontO
		if eg != undefined and bSign then
		(
			dTop = z0 + (entDH())
			ch = amax #(amin #(dTop + 0.45, ceilG - 0.2), dTop + 0.2)
			frontO = if (shopG()) then 0.13 else 0.02
			-- the entrance canopy (if any) is kept free: z range it takes
			cz0 = 1e9; cz1 = -1e9
			if gEnt == 1 and bEntCan > 0 and bCanMount != 5 then (cz0 = ch - 0.5; cz1 = ch + bCanT + 0.6)
			case bSignPos of
			(
				2:
				(
					-- shop fascia: along the front, under the first slab, split around the entrance canopy
					zt = ceilG - 0.06; zb = amax #(ceilG - 1.4, zt - bSignH)
					-- arcades: the fascia stays on the beam over the arches, never in front of them
					if bGround == 3 or bGround == 4 then zb = amax #(zb, ceilG - 0.55)
					w = eg[4] * bSignW / 100.0; lo = (eg[4] - w) / 2.0; hi = lo + w
					lo = amax #(lo, cornerM eg true); hi = amin #(hi, eg[4] - (cornerM eg false))
					if gEnt != 5 and (zt > cz0 and zb < cz1 or gEnt == 3 or gEnt == 4) then
					(
						if gEntT0 - 1.1 - lo > 1.0 then append out #(lo, gEntT0 - 1.1, zb, zt, frontO)
						if hi - (gEntT1 + 1.1) > 1.0 then append out #(gEntT1 + 1.1, hi, zb, zt, frontO)
					)
					else if hi - lo > 0.6 then append out #(lo, hi, zb, zt, frontO)
				)
				3:
				(
					-- big letters on the roof edge (flat roofs), standing on the parapet
					-- (on the front edge of the top floor itself: set-backs, turns or a tower never leave it in the air)
					local et = frontOf gNF
					if gRoof < 4 and et != undefined then
					(
						yr = (levelOf gNF) + (heightOf gNF) + bSlabT + (amax #(0.0, parH()))
						local so = dot (et[1] - eg[1]) eg[2], dOf = dot (et[1] - eg[1]) eg[3]
						w = et[4] * bSignW / 100.0; lo = so + (et[4] - w) / 2.0
						append out #(lo, lo + w, yr, yr + bSignH, dOf - 0.12)
					)
					else if gRoof < 4 then warn "Roof sign left out (the top floor has no front edge to stand on)"
				)
				default:
				(
					-- over the entrance: above the canopy / door head, below the first slab
					if gEnt != 5 then
					(
						c = (gEntT0 + gEntT1) / 2.0; w = (gEntT1 - gEntT0 + 1.0) * bSignW / 100.0
						if gEnt == 3 then
						(
							-- double-height portal: on the head of the frame
							zt = (levelOf 2) + (heightOf 2) - 0.04; zb = zt - 0.34
							append out #(c - (gEntT1 - gEntT0) * bSignW / 200.0, c + (gEntT1 - gEntT0) * bSignW / 200.0, zb, zt, 0.6)
						)
						else
						(
							zb = if cz1 > 0 then ch + bCanT + 0.15 else dTop + 0.25
							if gEnt == 4 then zb = ch + 0.6
							zt = amin #(zb + bSignH, ceilG - 0.08)
							if zt - zb >= 0.25 then append out #(amax #(0.3, c - w / 2.0), amin #(eg[4] - 0.3, c + w / 2.0), zb, zt, frontO)
						)
					)
				)
			)
		)
		out
	)
	-- the sign: panel with a frame, light box or a slim rail for letters; the text area of each one is kept for the text
	fn signParts =
	(
		local eg = gFront, sp, t0, t1, z0, z1, o, fo
		gSigns = #()
		for sp in (signPlaces()) do
		(
			t0 = sp[1]; t1 = sp[2]; z0 = sp[3]; z1 = sp[4]; o = sp[5]
			case bSignStyle of
			(
				2: (ebox 9 eg t0 t1 z0 z1 o (o + 0.2); ebox 14 eg (t0 + 0.04) (t1 - 0.04) (z0 + 0.04) (z1 - 0.04) (o + 0.2) (o + 0.21); fo = o + 0.21)
				3: (ebox 9 eg t0 t1 z0 (z0 + 0.05) o (o + 0.06); fo = o + 0.03)
				default: (ebox 9 eg t0 t1 z0 z1 o (o + 0.08); ebox 5 eg (t0 + 0.05) (t1 - 0.05) (z0 + 0.05) (z1 - 0.05) (o + 0.08) (o + 0.1); fo = o + 0.1)
			)
			-- text area: centre on the face, width, height
			append gSigns #(ept eg ((t0 + t1) / 2.0) (if bSignStyle == 3 then (z0 + 0.05 + z1) / 2.0 else (z0 + z1) / 2.0) fo, eg[3], (t1 - t0) * 0.9, (z1 - z0) * (if bSignStyle == 3 then 0.92 else 0.7))
		)
	)
	-- the letters: one Text object per sign, linked to the building, scaled to fill the sign and turned to face out
	fn signText =
	(
		local nd = (refs.dependentNodes this)[1], c, old, sg, tx, bb, sw, sh, k, xa, ya, za, tm
		if nd != undefined then
		(
			-- plain loop: a "collect" whose loop variable is also a local of this function (c) hits the MAXScript
			-- "Bad free thunk local member index" bug
			old = #()
			for c in nd.children do if (matchPattern c.name pattern:"ITQ_SignText*") then append old c
			for c in old do try (delete c) catch ()
			if bSign and bSignText != "" then
			(
				for sg in gSigns do
				(
					tx = text text:bSignText font:bSignFont size:(10.0 * gM) name:(uniqueName "ITQ_SignText")
					try (tx.alignment = 2) catch ()
					-- fit: the text is measured at size 10 and scaled to fill the width or the height of the sign
					bb = nodeGetBoundingBox tx (matrix3 1)
					sw = (bb[2].x - bb[1].x) / gM; sh = (bb[2].y - bb[1].y) / gM
					if sw > 0.001 and sh > 0.001 then
					(
						k = amin #(sg[3] / sw, sg[4] / sh)
						tx.size = 10.0 * k * gM
						addModifier tx (Extrude amount:(bSignDepth * gM) capStart:true capEnd:true)
						-- local axes: x along the facade (as read from outside), y up, z out of the wall
						za = sg[2]; ya = [0, 0, 1]; xa = normalize (cross ya za)
						tm = matrix3 xa ya za ((sg[1] * gM))
						bb = nodeGetBoundingBox tx (matrix3 1)
						tx.pivot = (bb[1] + bb[2]) / 2.0
						tx.transform = tm * nd.transform
						tx.parent = nd
						tx.wirecolor = color 230 230 230
					)
					else try (delete tx) catch ()
				)
			)
		)
		gSigns.count
	)
	/* ================= smooth mass (SubD style) ================= */
	-- the skin outline at height z (tt = z / total height), with taper, twist and the flared base
	fn skinRing tt z =
	(
		local pts, s, rot, fl, sv
		if bShape == 1 or bShape == 7 or gSkinBase == undefined then pts = orgOutline bW bD tt bSkinRes
		else (sv = orgSV tt; pts = ptsXY gSkinBase sv sv (bOrgLean * tt) 0.0)
		s = 1.0 - (1.0 - bTaper / 100.0) * (xfProf tt bTpF0 bTpF1 bTpCurve bTpAfter)
		if gProf.count > 1 then s *= profAt tt
		if bSkinFlare > 0 and z < bGroundH then (fl = 1.0 - z / bGroundH; s += (bSkinFlare / (amax #(1.0, (amin #(bW, bD)) / 2.0))) * fl * fl)
		rot = bTwist * (xfProf tt bTwF0 bTwF1 bTwCurve bTwAfter)
		sv = leanVec tt
		pts = ptsXY (xfPts pts s rot) 1.0 1.0 sv.x sv.y
		-- one of several masses (twin towers, split, staggered blocks): the skin of that mass, like its floors
		if gMass != undefined then pts = (massXf #(pts))[1]
		ptsZ pts z
	)
	-- outward normal at every point of a ring
	fn ringVN r =
	(
		local out = #(), n = r.count, i, a, b, tg, nv, ccw = (polyArea2 r) > 0
		for i = 1 to n do
		(
			a = r[if i == 1 then n else i - 1]; b = r[if i == n then 1 else i + 1]
			tg = b - a
			nv = if ccw then [tg.y, -tg.x, 0] else [-tg.y, tg.x, 0]
			append out (normalize nv)
		)
		out
	)
	fn pushRing r vn o = (local out = #(), i; for i = 1 to r.count do append out (r[i] + vn[i] * o); out)
	fn scaleAbout r k =
	(
		local c = [0, 0, 0], out = #(), p
		for p in r do c += p
		c /= r.count
		for p in r do append out (c + (p - c) * k)
		out
	)
	-- surface strip between two rings (same point count); vn = outward normals
	fn skinStrip pA pB vn mid =
	(
		-- u runs along the ring in meters (patterns and maps keep their real size)
		local n = pA.count, i, j, u = 0.0, du
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			du = distance pA[i] pA[j]
			addQuad pA[i] pA[j] pB[j] pB[i] [u, pA[i].z, 0] [u + du, pA[j].z, 0] [u + du, pB[j].z, 0] [u, pB[i].z, 0] mid (vn[i] + vn[j])
			u += du
		)
	)
	-- glass strip with solid panels in a pattern (pat 1 checker, 2 diagonal ribbons), panels bSkinFinE points wide
	fn skinStripPat pA pB vn f pat =
	(
		local n = pA.count, i, j, stp = amax #(1, bSkinFinE), pc, mid, u = 0.0, du
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			pc = (i - 1) / stp
			mid = if pat == 1 then (if (mod (pc + f) 2) == 0 then 1 else 2) else (if (mod (pc + f) 3) == 0 then 1 else 2)
			du = distance pA[i] pA[j]
			addQuad pA[i] pA[j] pB[j] pB[i] [u, pA[i].z, 0] [u + du, pA[j].z, 0] [u + du, pB[j].z, 0] [u, pB[i].z, 0] mid (vn[i] + vn[j])
			u += du
		)
	)
	-- horizontal ledge between an inner and an outer ring at the same height (want: [0,0,1] up or [0,0,-1] down)
	fn skinLedge pIn pOut mid want =
	(
		local n = pIn.count, i, j
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			addQuad pIn[i] pIn[j] pOut[j] pOut[i] [pIn[i].x, pIn[i].y, 0] [pIn[j].x, pIn[j].y, 0] [pOut[j].x, pOut[j].y, 0] [pOut[i].x, pOut[i].y, 0] mid want
		)
	)
	-- flat cap (roof) over a ring of 3D points
	fn capRing r mid want =
	(
		local tr, t, a, b, c
		tr = earClip r
		for t in tr do
		(
			a = r[t[1]]; b = r[t[2]]; c = r[t[3]]
			addTri a b c [a.x, a.y, 0] [b.x, b.y, 0] [c.x, c.y, 0] mid want
		)
	)
	-- the whole building as one smooth mass: rings sampled densely up the height and joined into a continuous skin
	-- facades: 1 glass with floor lines, 2 ribbon bands, 3 glass with fins that follow the surface, 4 solid with window strips
	/* ================= pattern system: grid, fill, picture, materials ================= */
	fn patMid k = if k == 2 then (3) else if k == 3 then (12) else if k == 4 then (5) else if k == 5 then (16) else (1)
	-- a sampled surface: gPS[j][i] points (2 samples per cell each way), gPN normals, gPM cells around, gPV cells up
	fn patFromRings rings =
	(
		local r, rr
		gPS = #(); gPN = #()
		for r in rings do (rr = resampleRing r (gPM * 2); append gPS rr; append gPN (ringVN rr))
	)
	-- point and normal at x (cells along, wraps when closed) and y (cells up)
	fn patGP x y closed =
	(
		local nu = gPS[1].count, nv = gPS.count, fx, fy, i0, i1, j0, j1, a, b, p, n
		fx = x * 2.0; fy = amax #(0.0, amin #((nv - 1) as float, y * 2.0))
		if closed then (fx = mod fx nu; if fx < 0 then fx += nu) else fx = amax #(0.0, amin #((nu - 1) as float, fx))
		i0 = (floor fx) as integer; a = fx - i0; i1 = i0 + 1
		if closed then i1 = mod i1 nu else i1 = amin #(i1, nu - 1)
		j0 = (floor fy) as integer; b = fy - j0; j1 = amin #(j0 + 1, nv - 1)
		i0 += 1; i1 += 1; j0 += 1; j1 += 1
		p = (gPS[j0][i0] * (1 - a) + gPS[j0][i1] * a) * (1 - b) + (gPS[j1][i0] * (1 - a) + gPS[j1][i1] * a) * b
		n = (gPN[j0][i0] * (1 - a) + gPN[j0][i1] * a) * (1 - b) + (gPN[j1][i0] * (1 - a) + gPN[j1][i1] * a) * b
		#(p, normalize n)
	)
	-- grey 0..1 of the picture at u, v (0..1)
	fn patImg u v =
	(
		local c
		if gPBM == undefined then return 0.5
		c = (getPixels gPBM [(amax #(0, amin #(gPBM.width - 1, (u * (gPBM.width - 1)) as integer))), (amax #(0, amin #(gPBM.height - 1, ((1.0 - v) * (gPBM.height - 1)) as integer)))] 1)[1]
		if c == undefined then 0.5 else (c.r + c.g + c.b) / 765.0
	)
	fn patJP i j = [i + (if j > 0 and j < gPV then 0.3 * (prnd (i * 131 + j * 17 + 5)) else 0.0), j + (if j > 0 and j < gPV then 0.3 * (prnd (i * 71 + j * 29 + 3)) else 0.0), 0]
	-- the cells of the grid in cell units: #(#([x, y], ...), i, j)
	fn patCells =
	(
		local out = #(), i, j, k, cx, cy, jit, q
		case bPatGrid of
		(
			2: for j = 0 to gPV - 1 do for i = 0 to gPM - 1 do (q = if (mod j 2) == 1 then 0.5 else 0.0; append out #(#([i + q, j, 0], [i + 1 + q, j, 0], [i + 1 + q, j + 1, 0], [i + q, j + 1, 0]), i, j))
			3: for k = 0 to gPV * 2 do for i = 0 to gPM - 1 do
			(
				cx = i + (if (mod k 2) == 1 then 0.5 else 0.0); cy = k * 0.5
				append out #(#([cx, amax #(0.0, cy - 0.5), 0], [cx + 0.5, cy, 0], [cx, amin #(gPV as float, cy + 0.5), 0], [cx - 0.5, cy, 0]), i, k)
			)
			4: for j = 0 to gPV - 1 do for i = 0 to gPM - 1 do
			(
				if (mod (i + j) 2) == 0 then (append out #(#([i, j, 0], [i + 1, j, 0], [i + 1, j + 1, 0]), i * 2, j); append out #(#([i, j, 0], [i + 1, j + 1, 0], [i, j + 1, 0]), i * 2 + 1, j))
				else (append out #(#([i, j, 0], [i + 1, j, 0], [i, j + 1, 0]), i * 2, j); append out #(#([i + 1, j, 0], [i + 1, j + 1, 0], [i, j + 1, 0]), i * 2 + 1, j))
			)
			5: for j = 0 to gPV - 1 do for i = 0 to gPM - 1 do append out #(#(patJP i j, patJP (i + 1) j, patJP (i + 1) (j + 1), patJP i (j + 1)), i, j)
			default: for j = 0 to gPV - 1 do for i = 0 to gPM - 1 do append out #(#([i, j, 0], [i + 1, j, 0], [i + 1, j + 1, 0], [i, j + 1, 0]), i, j)
		)
		out
	)
	-- the opening of a cell (0 = solid .. 1 = open) and how much it stands out / turns (0..1)
	fn patVal i j cx cy =
	(
		local o = bPatG1 / 100.0, g, v = cy / (amax #(1, gPV)), u = cx / (amax #(1, gPM)), val, pr
		case bPatFill of
		(
			1: val = 1.0
			2: val = if (mod (i + j) 2) == 0 then 0.0 else o
			3: val = if ((prnd (i * 59 + j * 97 + 11)) + 1.0) * 50.0 < bPatRatio then 0.0 else o
			4: val = (bPatG0 + (bPatG1 - bPatG0) * v) / 100.0
			5: val = if (mod i 2) == 0 then 0.0 else o
			6: val = if (mod j 2) == 0 then 0.0 else o
			7: (g = patImg u v; val = (bPatG0 + (bPatG1 - bPatG0) * g) / 100.0)
			default: val = o
		)
		pr = if gPBM != undefined and bPatImgUse >= 2 then patImg u v else val
		if gPBM != undefined and bPatImgUse == 2 and bPatFill != 7 then pr = patImg u v
		#(amax #(0.0, amin #(1.0, val)), pr)
	)
	-- hole polygon (cell space 0..1) of size val (area share) for the opening shape
	fn patHole cen sz =
	(
		local out = #(), k, a, h = sz / 2.0
		case bPatShape of
		(
			2: for k = 0 to 15 do (a = k * 22.5; append out (cen + [h * 1.13 * (cos a), h * 1.13 * (sin a), 0]))
			3: out = #(cen + [0, -h * 1.41, 0], cen + [h * 1.41, 0, 0], cen + [0, h * 1.41, 0], cen + [-h * 1.41, 0, 0])
			4: (if gTile.count >= 3 then for a in gTile do append out (cen + a * sz) else out = #(cen + [-h, -h, 0], cen + [h, -h, 0], cen + [h, h, 0], cen + [-h, h, 0]))
			default: out = #(cen + [-h, -h, 0], cen + [h, -h, 0], cen + [h, h, 0], cen + [-h, h, 0])
		)
		for k = 1 to out.count do out[k] = [amax #(0.02, amin #(0.98, out[k].x)), amax #(0.02, amin #(0.98, out[k].y)), 0]
		out
	)
	fn patMap P s t = (P[1] * (1 - s) + P[2] * s) * (1 - t) + (P[4] * (1 - s) + P[3] * s) * t
	-- one cell: solid face with its opening, glass behind (skin) or open (screen), standing out / turned, frame bars
	fn patCell cell closed glass both edgeKeys =
	(
		local cp = cell[1], P = #(), N = #(), k, g, C = [0, 0, 0], Nc = [0, 0, 0], vv, val, pr, offV, Tg, a, d, outer, hole, poly, tr, t, q, cen, mS = patMid bPatMatS, mF = patMid bPatMatF, key, p0, p1, cx = 0.0, cy = 0.0
		for k = 1 to cp.count do (g = patGP cp[k].x cp[k].y closed; append P g[1]; append N g[2]; C += g[1]; Nc += g[2]; cx += cp[k].x; cy += cp[k].y)
		C /= cp.count; Nc = normalize Nc; cx /= cp.count; cy /= cp.count
		vv = patVal cell[2] cell[3] cx cy; val = vv[1]; pr = vv[2]
		-- out of the surface and turned round its vertical middle line (kinetic)
		offV = Nc * (bPatDepth * pr)
		Tg = normalize (cross [0, 0, 1] Nc)
		a = bPatKin * pr
		for k = 1 to P.count do
		(
			q = P[k] + offV
			if a != 0.0 then (d = dot (q - C - offV) Tg; q = q - Tg * d + (Tg * (cos a) + Nc * (sin a)) * d)
			P[k] = q
		)
		if P.count == 3 then append P P[3]
		-- glass behind the cell (smooth mass)
		if glass and val > 0.02 then addQuad (P[1] - Nc * 0.06) (P[2] - Nc * 0.06) (P[3] - Nc * 0.06) (P[4] - Nc * 0.06) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 2 Nc
		if val < 0.98 then
		(
			outer = if cp.count == 3 then #([0, 0, 0], [1, 0, 0], [1, 1, 0]) else #([0, 0, 0], [1, 0, 0], [1, 1, 0], [0, 1, 0])
			cen = if cp.count == 3 then [0.67, 0.33, 0] else [0.5, 0.5, 0]
			poly = if val <= 0.02 then outer else (bridgeHole outer (patHole cen ((sqrt val) * (if cp.count == 3 then 0.55 else 0.95))))
			tr = try (earClip poly) catch (#())
			for t in tr do
			(
				local a3 = patMap P poly[t[1]].x poly[t[1]].y, b3 = patMap P poly[t[2]].x poly[t[2]].y, c3 = patMap P poly[t[3]].x poly[t[3]].y
				addTri a3 b3 c3 [poly[t[1]].x, poly[t[1]].y, 0] [poly[t[2]].x, poly[t[2]].y, 0] [poly[t[3]].x, poly[t[3]].y, 0] mS Nc
				if both then addTri (a3 - Nc * 0.02) (b3 - Nc * 0.02) (c3 - Nc * 0.02) [0, 0, 0] [1, 0, 0] [1, 1, 0] mS (-Nc)
			)
		)
		-- frame bars on the cell edges (each edge once)
		if bPatFrame > 0.005 and not (bFast or gFastOv or gSafe > 0) then for k = 1 to cp.count do
		(
			p0 = P[k]; p1 = P[if k == cp.count then 1 else k + 1]
			key = (formattedPrint (p0.x + p1.x) format:".2f") + (formattedPrint (p0.y + p1.y) format:".2f") + (formattedPrint (p0.z + p1.z) format:".2f")
			if edgeKeys.Add key then rod mF p0 p1 bPatFrame
		)
	)
	-- the pattern over a sampled surface (gPS): every cell, with a limit on the number of cells
	fn patSurface closed glass both =
	(
		local cells = patCells(), c, keys = dotNetObject "System.Collections.Generic.HashSet`1[System.String]"
		for c in cells do patCell c closed glass both keys
	)
	-- pattern over the smooth mass between heights z0 and z1, pushed out by o (screen) or on the skin (o = 0)
	fn patSkin z0 z1 o zTopB glass both =
	(
		local per = 0.0, r0, rows = #(), k, z, r, hc, i
		r0 = skinRing (z0 / zTopB) z0
		for i = 1 to r0.count do per += distance r0[i] r0[(mod i r0.count) as integer + 1]
		gPM = amax #(3, (per / (amax #(0.3, bPatW)) + 0.5) as integer)
		hc = (amax #(1.0, (heightOf (amin #(2, gNF))))) / (amax #(1, bPatRows))
		gPV = amax #(1, ((z1 - z0) / hc + 0.5) as integer)
		if gPM * gPV > 6000 then (k = sqrt ((gPM * gPV) / 6000.0); gPM = amax #(3, (gPM / k) as integer); gPV = amax #(1, (gPV / k) as integer); warn "Pattern cells made bigger (too many for one building)")
		for k = 0 to gPV * 2 do
		(
			z = z0 + (z1 - z0) * k / (gPV * 2.0)
			r = skinRing (z / zTopB) z
			if o != 0.0 then r = pushRing r (ringVN r) o
			append rows r
		)
		patFromRings rows
		patSurface true glass both
	)
	-- pattern over one flat facade piece (floor-by-floor buildings): edge eg from z0 to z1, o out
	fn patFlat eg z0 z1 o glass both =
	(
		local i, j, row, hc
		gPM = amax #(1, (eg[4] / (amax #(0.3, bPatW)) + 0.5) as integer)
		hc = (z1 - z0) / (amax #(1, bPatRows))
		gPV = amax #(1, bPatRows)
		gPS = #(); gPN = #()
		for j = 0 to gPV * 2 do
		(
			row = #()
			for i = 0 to gPM * 2 do append row (ept eg (eg[4] * i / (gPM * 2.0)) (z0 + (z1 - z0) * j / (gPV * 2.0)) o)
			append gPS row
			row = #(); for i = 0 to gPM * 2 do append row eg[3]; append gPN row
		)
		patSurface false glass both
	)
	-- the same screen around the smooth mass (SubD): strips following the skin
	fn screenSkin zTopB =
	(
		local f, z0, z1, rA, rB
		if not bScreen then return false
		local fTo = if bScreenTo < 1 then gNF else amin #(gNF, bScreenTo)
		for f = (amax #(1, bScreenFrom)) to fTo do
		(
			z0 = (levelOf f) + bSlabT; z1 = (levelOf f) + (heightOf f)
			rA = skinRing (z0 / zTopB) z0; rA = pushRing rA (ringVN rA) bScreenOut
			rB = skinRing (z1 / zTopB) z1; rB = pushRing rB (ringVN rB) bScreenOut
			if bScreenGeo == 2 then (gCurSG = 0; patSkin z0 z1 bScreenOut zTopB false true; gCurSG = 1) else skinStrip rA rB (ringVN rA) 16
			gCurSG = 0
			-- a band at every floor (slab line) and frames every panel width around the building
			if bScreenBand then
			(
				local bA = skinRing ((z0 - bSlabT) / zTopB) (z0 - bSlabT), bB = skinRing ((z0 - bSlabT + 0.18) / zTopB) (z0 - bSlabT + 0.18), vb = ringVN bA
				skinStrip (pushRing bA vb (bScreenOut + 0.06)) (pushRing bB vb (bScreenOut + 0.06)) vb 3
				skinLedge (pushRing bA vb 0.0) (pushRing bA vb (bScreenOut + 0.06)) 3 [0, 0, -1]
				skinLedge (pushRing bB vb 0.0) (pushRing bB vb (bScreenOut + 0.06)) 3 [0, 0, 1]
			)
			if bScreenFrame and not (bFast or gFastOv or gSafe > 0) then
			(
				local acc = 0.0, i, pw = amax #(0.8, bScreenPanel)
				for i = 1 to rA.count do
				(
					if i > 1 then acc += distance rA[i] rA[i - 1]
					if i == 1 or acc >= pw then (rod 3 rA[i] rB[i] 0.04; acc = 0.0)
				)
			)
			gCurSG = 1
		)
	)
	fn skinBuilding =
	(
		local nF = gNF, zTopB, f, zf, zn, fh, hb, wh, j, nsub, base, lv = #(), rA, rB, vA, vB, z, k, i, zr, capH, top, dome, a, sc, prev, ob, mode, fd, tg, sd, q0, q1, slabR
		zTopB = (levelOf nF) + (heightOf nF)
		-- the base outline of an L / U / T / H / courtyard / spline shape, rounded and evenly divided
		gSkinBase = undefined
		if bShape != 1 and bShape != 7 then
		(
			base = if bShape == 9 then splineRings() else (if bShape == 10 and bPts.count >= 3 then #(ptsXY bPts 1.0 1.0 0.0 0.0) else shapeRings bShape bW bD bWing bSegs)
			if base.count > 0 then gSkinBase = resampleRing (roundCorners base[1] (orgRad bW bD)) bSkinRes
		)
		mode = bSkinFac
		nsub = amax #(1, bSkinSub)
		ob = 0.12
		gCurSG = 1
		-- plinth
		if bPlinth > 0.02 then
		(
			rA = skinRing 0.0 0.0; rB = skinRing 0.0 bPlinth; vA = ringVN rA
			skinStrip (pushRing rA vA 0.05) (pushRing rB vA 0.05) vA 6
		)
		for f = 1 to nF do
		(
			zf = levelOf f; fh = heightOf f; zn = zf + fh
			hb = bSlabT + (amin #(vSill, fh - 1.0))
			wh = amin #(vWinH, fh - hb - 0.3)
			-- floor slab inside the skin (seen through the glass)
			gCurSG = 0
			slabR = scaleAbout (skinRing (zf / zTopB) zf) 0.985
			capRing (ptsZ slabR (zf + bSlabT)) 4 [0, 0, 1]
			capRing (ptsZ slabR zf) 4 [0, 0, -1]
			gGfa += abs (polyArea2 slabR)
			gCurSG = 1
			if mode == 2 or mode == 4 then
			(
				-- solid band from the slab to the sill, pushed out (mode 2) or flush (mode 4)
				rA = skinRing (zf / zTopB) zf; vA = ringVN rA
				rB = skinRing ((zf + hb) / zTopB) (zf + hb); vB = ringVN rB
				sd = if mode == 2 then ob else 0.0
				skinStrip (pushRing rA vA sd) (pushRing rB vB sd) vA 1
				if mode == 2 then
				(
					gCurSG = 0
					skinLedge rA (pushRing rA vA sd) 1 [0, 0, -1]
					skinLedge rB (pushRing rB vB sd) 1 [0, 0, 1]
					gCurSG = 1
					-- glass from the sill to the next slab, in steps
					for j = 0 to nsub - 1 do
					(
						q0 = zf + hb + (fh - hb) * j / nsub; q1 = zf + hb + (fh - hb) * (j + 1) / nsub
						rA = skinRing (q0 / zTopB) q0; rB = skinRing (q1 / zTopB) q1
						skinStrip rA rB (ringVN rA) 2
					)
				)
				else
				(
					-- mode 4: recessed glass strip, solid above it
					rA = skinRing ((zf + hb) / zTopB) (zf + hb); vA = ringVN rA
					rB = skinRing ((zf + hb + wh) / zTopB) (zf + hb + wh); vB = ringVN rB
					gCurSG = 0
					skinLedge (pushRing rA vA (-0.12)) rA 1 [0, 0, 1]
					skinLedge (pushRing rB vB (-0.12)) rB 1 [0, 0, -1]
					gCurSG = 1
					skinStrip (pushRing rA vA (-0.12)) (pushRing rB vB (-0.12)) vA 2
					for j = 0 to nsub - 1 do
					(
						q0 = zf + hb + wh + (fh - hb - wh) * j / nsub; q1 = zf + hb + wh + (fh - hb - wh) * (j + 1) / nsub
						rA = skinRing (q0 / zTopB) q0; rB = skinRing (q1 / zTopB) q1
						skinStrip rA rB (ringVN rA) 1
					)
				)
			)
			else if mode == 11 then
			(
				-- pattern system: only the slab line here (the pattern covers the floors after the loop)
				rA = skinRing (zf / zTopB) zf; vA = ringVN rA
				rB = skinRing ((zf + bSlabT) / zTopB) (zf + bSlabT); vB = ringVN rB
				skinStrip (pushRing rA vA (-0.08)) (pushRing rB vB (-0.08)) vA 1
			)
			else
			(
				-- modes 1 and 3: continuous glass, with a thin solid line at every slab
				for j = 0 to nsub - 1 do
				(
					q0 = zf + fh * j / nsub; q1 = zf + fh * (j + 1) / nsub
					rA = skinRing (q0 / zTopB) q0; rB = skinRing (q1 / zTopB) q1
					if mode == 7 or mode == 10 then skinStripPat rA rB (ringVN rA) (f * nsub + j) (if mode == 7 then 1 else 2)
					else skinStrip rA rB (ringVN rA) 2
				)
				rA = skinRing (zf / zTopB) zf; vA = ringVN rA
				rB = skinRing ((zf + bSlabT) / zTopB) (zf + bSlabT); vB = ringVN rB
				skinStrip (pushRing rA vA 0.04) (pushRing rB vB 0.04) vA 1
				gCurSG = 0
				skinLedge rA (pushRing rA vA 0.04) 1 [0, 0, -1]
				skinLedge rB (pushRing rB vB 0.04) 1 [0, 0, 1]
				gCurSG = 1
			)
		)
		-- diagrid (mode 5): diagonal members crossing on the skin, one diamond per floor and every bSkinFinE points
		if mode == 5 then
		(
			gCurSG = 0
			local stp = amax #(1, bSkinFinE), dA, dB, nA, nB, i2
			lv = #()
			for f = 1 to nF do append lv (levelOf f)
			append lv zTopB
			for j = 1 to lv.count - 1 do
			(
				dA = skinRing (lv[j] / zTopB) lv[j]; nA = ringVN dA; dA = pushRing dA nA 0.1
				dB = skinRing (lv[j + 1] / zTopB) lv[j + 1]; nB = ringVN dB; dB = pushRing dB nB 0.1
				for i = 1 to dA.count by stp do
				(
					i2 = i + stp
					if i2 > dA.count then i2 -= dA.count
					rod 3 dA[i] dB[i2] 0.07
					rod 3 dA[i2] dB[i] 0.07
				)
			)
			gCurSG = 1
		)
		-- horizontal louvers (mode 6): bSkinLouvN blades per floor, bSkinDepth out of the glass
		if mode == 6 then
		(
			gCurSG = 0
			local nl = amax #(1, bSkinLouvN), lz, lA, lB, lv2, dd = amax #(0.1, bSkinDepth)
			for f = 1 to nF do
			(
				for k = 1 to nl do
				(
					lz = (levelOf f) + (heightOf f) * k / (nl + 1.0)
					lA = skinRing (lz / zTopB) lz; lv2 = ringVN lA
					lB = skinRing ((lz + 0.05) / zTopB) (lz + 0.05)
					skinLedge (pushRing lA lv2 0.05) (pushRing lA lv2 (0.05 + dd)) 9 [0, 0, -1]
					skinLedge (pushRing lB lv2 0.05) (pushRing lB lv2 (0.05 + dd)) 9 [0, 0, 1]
					skinStrip (pushRing lA lv2 (0.05 + dd)) (pushRing lB lv2 (0.05 + dd)) lv2 9
				)
			)
			gCurSG = 1
		)
		-- fins that follow the surface over the whole height (mode 3)
		-- honeycomb (mode 9): vertical sides and diagonals, rows shifted every floor
		if mode == 9 then
		(
			gCurSG = 0
			local hs = amax #(2, bSkinFinE * 2), hh = hs / 2, hz, P = #(), c0, ii, q, cnt
			for f = 1 to nF do
			(
				P = #()
				for q = 0 to 3 do (hz = (levelOf f) + (heightOf f) * q / 3.0; append P (pushRing (skinRing (hz / zTopB) hz) (ringVN (skinRing (hz / zTopB) hz)) 0.1))
				cnt = P[1].count
				c0 = if (mod f 2) == 0 then hh else 0
				ii = 1 + c0
				while ii <= cnt do
				(
					rod 3 P[2][ii] P[3][ii] 0.06
					rod 3 P[3][ii] P[4][(mod (ii + hh - 1) cnt) + 1] 0.06
					rod 3 P[3][ii] P[4][(mod (ii - hh - 1 + cnt) cnt) + 1] 0.06
					rod 3 P[2][ii] P[1][(mod (ii + hh - 1) cnt) + 1] 0.06
					rod 3 P[2][ii] P[1][(mod (ii - hh - 1 + cnt) cnt) + 1] 0.06
					ii += hs
				)
			)
			gCurSG = 1
		)
		-- fins that follow the surface over the whole height (mode 3), or dense wood slats (mode 8)
		if mode == 3 or mode == 8 then
		(
			gCurSG = 0
			fd = if mode == 8 then (amax #(0.08, bSkinDepth * 0.5)) else (amax #(0.15, (if vFins > 0 then vFins else 0.5)))
			k = nF * nsub
			prev = skinRing (bPlinth / zTopB) bPlinth
			for j = 1 to k do
			(
				z = bPlinth + (zTopB - bPlinth) * j / k
				rB = skinRing (z / zTopB) z
				vA = ringVN prev; vB = ringVN rB
				for i = 1 to prev.count by (if mode == 8 then 1 else (amax #(1, bSkinFinE))) do
				(
					tg = (normalize (cross [0, 0, 1] vA[i])) * (if mode == 8 then 0.025 else 0.04)
					local fm = if mode == 8 then 12 else 5
					addQuad (prev[i] - tg) (prev[i] - tg + vA[i] * fd) (rB[i] - tg + vB[i] * fd) (rB[i] - tg) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] fm (-tg)
					addQuad (prev[i] + tg) (prev[i] + tg + vA[i] * fd) (rB[i] + tg + vB[i] * fd) (rB[i] + tg) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] fm tg
					addQuad (prev[i] - tg + vA[i] * fd) (prev[i] + tg + vA[i] * fd) (rB[i] + tg + vB[i] * fd) (rB[i] - tg + vB[i] * fd) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] fm vA[i]
				)
				prev = rB
			)
			gCurSG = 1
		)
		if mode == 11 then (gCurSG = 0; patSkin bPlinth zTopB 0.0 zTopB bPatGlass false; gCurSG = 1)
		-- top: fascia, then a flat roof or a soft dome
		zr = zTopB
		rA = skinRing 1.0 zr; vA = ringVN rA
		rB = skinRing 1.0 (zr + bSlabT)
		skinStrip rA rB vA 1
		top = rB
		capH = bSkinCap
		if capH > 0.05 then
		(
			dome = 5
			prev = top
			for j = 1 to dome - 1 do
			(
				a = j * 90.0 / dome
				sc = cos a
				rA = ptsZ (scaleAbout top sc) (zr + bSlabT + capH * (sin a))
				skinStrip prev rA (ringVN prev) 7
				prev = rA
			)
			gCurSG = 0
			capRing prev 7 [0, 0, 1]
		)
		else
		(
			gCurSG = 0
			capRing top 7 [0, 0, 1]
		)
		gCurSG = 0
		if gSafe == 0 then screenSkin zTopB
		gH = zr + bSlabT + (amax #(0.0, capH))
	)

	-- entrance of the smooth mass: a porch standing out of the glass on the front (side walls, canopy, door, steps)
	fn skinEntrance =
	(
		local eg = gFront, t0, t1, z0, dh, d = amax #(1.2, bEntCan, gOrgCut + 0.9), w
		if eg == undefined or gEnt == 5 then return false
		-- a plain straight edge (no corner cuts of the curved panels around it): the porch is a clean box with square ends
		eg = #(eg[1], eg[2], eg[3], eg[4])
		w = amin #(gEntT1 - gEntT0, eg[4] - 0.6)
		t0 = amax #(0.3, (gEntT0 + gEntT1) / 2.0 - w / 2.0); t1 = amin #(eg[4] - 0.3, t0 + w)
		if t1 - t0 < 1.2 then return false
		z0 = (levelOf 1) + bSlabT; dh = entDH()
		-- floor of the porch and steps down to the ground
		ebox 6 eg (t0 - 0.3) (t1 + 0.3) 0.0 z0 (-0.5) d
		if z0 > 0.2 then ebox 6 eg t0 t1 0.0 (z0 * 0.5) d (d + 0.6)
		-- side walls, the canopy over them, and the door at the front of the porch
		ebox 1 eg (t0 - 0.3) t0 z0 (z0 + dh + 0.5) (-0.5) d
		ebox 1 eg t1 (t1 + 0.3) z0 (z0 + dh + 0.5) (-0.5) d
		ebox 4 eg (t0 - 0.3) (t1 + 0.3) (z0 + dh + 0.5) (z0 + dh + 0.5 + bCanT) (-0.5) (d + 0.6)
		ebox 1 eg t0 t1 (z0 + dh) (z0 + dh + 0.5) (d - 0.25) d
		doorUnit eg t0 t1 z0 (z0 + dh) bEntDoor (-(d - 0.15))
	)
	/* ================= build ================= */
	-- last resort: every floor as a plain closed mass on its own plan (always builds)
	fn plainMass =
	(
		local f, y, fh, pc
		gNF = bFloors; gMass = undefined; gMassI = 1
		gV = #(); gF = #(); gI = #(); gUV = #(); gSG = #(); gCurSG = 0; gGfa = 0.0
		gM = units.decodeValue "1m"
		calcLevels()
		loadFloor 1
		gPlans = #()
		for k = 1 to gNF do append gPlans (try (floorPlan k) catch (#(shapeRings 1 bW bD bWing bSegs, shapeRings 1 bW bD bWing bSegs)))
		if bPlinth > 0 then slab gPlans[1][2] gPlans[1][1] 0.0 bPlinth 6
		for f = 1 to gNF do
		(
			y = levelOf f; fh = heightOf f
			slab gPlans[f][2] gPlans[f][1] y bSlabT (if f == 1 then 6 else 4)
			for pc in gPlans[f][2] do try (planPrism 1 pc (y + bSlabT) (y + fh)) catch ()
		)
		slab gPlans[gNF][2] gPlans[gNF][1] ((levelOf gNF) + (heightOf gNF)) bSlabT 7
		gArea = abs (polyArea2 gPlans[1][1][1])
		gH = (levelOf gNF) + (heightOf gNF) + bSlabT
	)
	/* ================= domes, minarets, bell towers ================= */
	-- surface of revolution: prof = #([r, z, 0], ...) around the vertical axis through c, k sides
	fn revolve mid c prof k =
	(
		local i, j, a0, a1, am, r0, r1, z0, z1, p00, p01, p10, p11, nrm
		for j = 1 to prof.count - 1 do
		(
			r0 = prof[j].x; z0 = prof[j].y; r1 = prof[j + 1].x; z1 = prof[j + 1].y
			for i = 0 to k - 1 do
			(
				a0 = i * 360.0 / k; a1 = (i + 1) * 360.0 / k; am = (a0 + a1) / 2.0
				p00 = c + [r0 * (cos a0), r0 * (sin a0), z0]; p01 = c + [r0 * (cos a1), r0 * (sin a1), z0]
				p10 = c + [r1 * (cos a0), r1 * (sin a0), z1]; p11 = c + [r1 * (cos a1), r1 * (sin a1), z1]
				-- outward normal of the profile segment (dr, dz) is (dz, -dr)
				nrm = [(cos am), (sin am), 0] * (z1 - z0) + [0, 0, r0 - r1]
				if r1 < 0.0005 then addTri p00 p01 p10 [i * 0.1, z0, 0] [(i + 1) * 0.1, z0, 0] [i * 0.1, z1, 0] mid nrm
				else if r0 < 0.0005 then addTri p00 p11 p10 [i * 0.1, z0, 0] [(i + 1) * 0.1, z1, 0] [i * 0.1, z1, 0] mid nrm
				else addQuad p00 p01 p11 p10 [i * 0.1, z0, 0] [(i + 1) * 0.1, z0, 0] [(i + 1) * 0.1, z1, 0] [i * 0.1, z1, 0] mid nrm
			)
		)
	)
	-- dome profile of radius R from z = 0: 1 hemisphere, 2 onion, 3 pointed, 4 Ottoman (shallow)
	fn domeProf shp R =
	(
		local out = #(), i, t, rho, n = 10
		case shp of
		(
			2: (local qs = #([1.0, 0.0], [1.1, 0.22], [1.15, 0.42], [1.08, 0.66], [0.85, 0.92], [0.5, 1.2], [0.2, 1.45], [0.06, 1.6], [0.0, 1.68]); for i = 1 to qs.count do append out [qs[i].x * R, qs[i].y * R, 0])
			3: (rho = 1.5 * R; for i = 0 to n do (t = 70.53 * i / n; append out [amax #(0.0, rho * (cos t) - (rho - R)), rho * (sin t), 0]); out[out.count].x = 0.0)
			default: (for i = 0 to n do (t = 90.0 * i / n; append out [R * (cos t), R * (sin t) * (if shp == 4 then 0.72 else 1.0), 0]); out[out.count].x = 0.0)
		)
		out
	)
	-- a flat ornament standing in the plane x / z, thickness th along y (crescent, cross outline)
	fn vPlate mid c pts th =
	(
		local n = pts.count, i, j, tr, t, a, b, d
		tr = earClip pts
		for t in tr do
		(
			a = pts[t[1]]; b = pts[t[2]]; d = pts[t[3]]
			addTri (c + [a.x, th / 2.0, a.y]) (c + [b.x, th / 2.0, b.y]) (c + [d.x, th / 2.0, d.y]) [a.x, a.y, 0] [b.x, b.y, 0] [d.x, d.y, 0] mid [0, 1, 0]
			addTri (c + [a.x, -th / 2.0, a.y]) (c + [b.x, -th / 2.0, b.y]) (c + [d.x, -th / 2.0, d.y]) [a.x, a.y, 0] [b.x, b.y, 0] [d.x, d.y, 0] mid [0, -1, 0]
		)
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			a = pts[i]; b = pts[j]
			addQuad (c + [a.x, -th / 2.0, a.y]) (c + [b.x, -th / 2.0, b.y]) (c + [b.x, th / 2.0, b.y]) (c + [a.x, th / 2.0, a.y]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid ([b.y - a.y, 0, a.x - b.x] * (if (polyArea2 pts) > 0 then 1 else -1))
		)
	)
	-- the top ornament at c (sz = overall size): 2 crescent, 3 cross, 4 ball and spike
	fn finial c sz kind =
	(
		local pts = #(), i, a, ro = sz * 0.5, ri = sz * 0.42
		if kind < 2 then return false
		prism 3 c (sz * 0.04) 0.0 (sz * 0.7) 8
		local ball = #(), t
		for i = 0 to 6 do (t = -90.0 + 180.0 * i / 6; append ball [sz * 0.12 * (cos t), sz * 0.12 * (sin t) + sz * 0.12, 0])
		ball[1].x = 0.0; ball[7].x = 0.0
		revolve 3 (c + [0, 0, sz * 0.7]) ball 10
		case kind of
		(
			2:
			(
				-- crescent: outer circle minus an offset inner circle, horns up
				for i = 0 to 16 do (a = 200.0 + 140.0 * i / 16; append pts [ro * (cos a), ro * (sin a) + ro + sz * 0.95, 0])
				for i = 16 to 0 by -1 do (a = 210.0 + 120.0 * i / 16; append pts [ri * (cos a), ri * (sin a) + ro + sz * 1.05, 0])
				vPlate 3 c pts (sz * 0.06)
			)
			3:
			(
				planPrism 3 #(c + [-sz * 0.05, -sz * 0.05, 0], c + [sz * 0.05, -sz * 0.05, 0], c + [sz * 0.05, sz * 0.05, 0], c + [-sz * 0.05, sz * 0.05, 0]) (sz * 0.9) (sz * 1.9)
				planPrism 3 #(c + [-sz * 0.35, -sz * 0.05, 0], c + [sz * 0.35, -sz * 0.05, 0], c + [sz * 0.35, sz * 0.05, 0], c + [-sz * 0.35, sz * 0.05, 0]) (sz * 1.45) (sz * 1.6)
			)
			4: revolve 3 (c + [0, 0, sz * 0.9]) #([sz * 0.06, 0, 0], [0.0, sz * 0.9, 0]) 8
		)
	)
	fn finKind = if bFinial > 1 then bFinial else (if bType == 7 then 2 else if bType == 8 then 3 else 1)
	-- a dome on a drum standing at c: drum with windows, cornice, dome, top ornament
	-- a piece of a vertical cylinder (radius r, angles a0..a1, heights z0..z1) in n parts; sg 1 faces out, -1 in
	fn arcWall c r a0 a1 z0 z1 mid sg n =
	(
		local s, b0, b1, bm
		for s = 0 to n - 1 do
		(
			b0 = a0 + (a1 - a0) * s / n; b1 = a0 + (a1 - a0) * (s + 1) / n; bm = (b0 + b1) / 2.0
			addQuad (c + [r * (cos b0), r * (sin b0), z0]) (c + [r * (cos b1), r * (sin b1), z0]) (c + [r * (cos b1), r * (sin b1), z1]) (c + [r * (cos b0), r * (sin b0), z1]) [b0 / 30.0, z0, 0] [b1 / 30.0, z0, 0] [b1 / 30.0, z1, 0] [b0 / 30.0, z1, 0] mid ([cos bm, sin bm, 0] * sg)
		)
	)
	-- a flat ring piece at height z between r0 and r1 (angles a0..a1), facing up (1) or down (-1)
	fn arcRing c r0 r1 a0 a1 z mid sg n =
	(
		local s, b0, b1
		for s = 0 to n - 1 do
		(
			b0 = a0 + (a1 - a0) * s / n; b1 = a0 + (a1 - a0) * (s + 1) / n
			addQuad (c + [r0 * (cos b0), r0 * (sin b0), z]) (c + [r0 * (cos b1), r0 * (sin b1), z]) (c + [r1 * (cos b1), r1 * (sin b1), z]) (c + [r1 * (cos b0), r1 * (sin b0), z]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid [0, 0, sg]
		)
	)
	-- the drum: a polygon of flat faces side by side (no curved glass), each window a straight opening in the middle
	-- of its face: jambs square to the face, a sill and a head, the glass set in the middle of the wall, the inside
	-- faces too (seen through the glass and from the hall under an open dome)
	fn domeDrumOpen c R hd nWin =
	(
		local N, t = 0.3, ca, rIn, k, an0, an1, A0, A1, I0, I1, nF, tg, hasW, wf, P0, P1, Q0, Q1, G0, G1, z0w = hd * 0.25, z1w = hd * 0.85, allW, half, Lf
		if nWin <= 0 then N = 16 else if nWin >= 8 then N = amin #(nWin, 32) else N = nWin * 2
		allW = nWin >= 8
		ca = cos (180.0 / N)
		rIn = R - t / ca
		for k = 0 to N - 1 do
		(
			an0 = (k - 0.5) * 360.0 / N; an1 = (k + 0.5) * 360.0 / N
			A0 = c + [R * (cos an0), R * (sin an0), 0]; A1 = c + [R * (cos an1), R * (sin an1), 0]
			I0 = c + [rIn * (cos an0), rIn * (sin an0), 0]; I1 = c + [rIn * (cos an1), rIn * (sin an1), 0]
			nF = [cos (k * 360.0 / N), sin (k * 360.0 / N), 0]
			tg = normalize (A1 - A0)
			Lf = distance A0 A1
			half = (k / 2) * 2 == k
			hasW = nWin > 0 and (allW or half)
			if hasW then
			(
				wf = amin #(0.5, 1.6 / (amax #(0.1, Lf)))
				wf = amax #(wf, 0.3)
				P0 = A0 + (A1 - A0) * (0.5 - wf / 2.0); P1 = A0 + (A1 - A0) * (0.5 + wf / 2.0)
				Q0 = P0 - nF * t; Q1 = P1 - nF * t
				G0 = P0 - nF * (t / 2.0); G1 = P1 - nF * (t / 2.0)
				-- outside: beside the window, under the sill, over the head
				addQuad A0 P0 (P0 + [0, 0, hd]) (A0 + [0, 0, hd]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 nF
				addQuad P1 A1 (A1 + [0, 0, hd]) (P1 + [0, 0, hd]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 nF
				addQuad P0 P1 (P1 + [0, 0, z0w]) (P0 + [0, 0, z0w]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 nF
				addQuad (P0 + [0, 0, z1w]) (P1 + [0, 0, z1w]) (P1 + [0, 0, hd]) (P0 + [0, 0, hd]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 nF
				-- inside
				addQuad I0 Q0 (Q0 + [0, 0, hd]) (I0 + [0, 0, hd]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 (-nF)
				addQuad Q1 I1 (I1 + [0, 0, hd]) (Q1 + [0, 0, hd]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 (-nF)
				addQuad Q0 Q1 (Q1 + [0, 0, z0w]) (Q0 + [0, 0, z0w]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 (-nF)
				addQuad (Q0 + [0, 0, z1w]) (Q1 + [0, 0, z1w]) (Q1 + [0, 0, hd]) (Q0 + [0, 0, hd]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 (-nF)
				-- the jambs, the sill and the head: square to the face
				addQuad (P0 + [0, 0, z0w]) (Q0 + [0, 0, z0w]) (Q0 + [0, 0, z1w]) (P0 + [0, 0, z1w]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 tg
				addQuad (P1 + [0, 0, z0w]) (Q1 + [0, 0, z0w]) (Q1 + [0, 0, z1w]) (P1 + [0, 0, z1w]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 (-tg)
				addQuad (P0 + [0, 0, z0w]) (P1 + [0, 0, z0w]) (Q1 + [0, 0, z0w]) (Q0 + [0, 0, z0w]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 [0, 0, 1]
				addQuad (P0 + [0, 0, z1w]) (P1 + [0, 0, z1w]) (Q1 + [0, 0, z1w]) (Q0 + [0, 0, z1w]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 [0, 0, -1]
				-- the glass, flat, in the middle of the wall
				addQuad (G0 + [0, 0, z0w]) (G1 + [0, 0, z0w]) (G1 + [0, 0, z1w]) (G0 + [0, 0, z1w]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 2 nF
				addQuad (G0 + [0, 0, z0w]) (G1 + [0, 0, z0w]) (G1 + [0, 0, z1w]) (G0 + [0, 0, z1w]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 2 (-nF)
			)
			else
			(
				addQuad A0 A1 (A1 + [0, 0, hd]) (A0 + [0, 0, hd]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 nF
				addQuad I0 I1 (I1 + [0, 0, hd]) (I0 + [0, 0, hd]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 (-nF)
			)
			-- the top of the wall (under the cornice)
			addQuad (A0 + [0, 0, hd]) (A1 + [0, 0, hd]) (I1 + [0, 0, hd]) (I0 + [0, 0, hd]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 [0, 0, 1]
		)
		true
	)
	-- a round base under a dome bigger than the roof: it stands out of the roof and carries the dome (the parapet
	-- runs into it); open in the middle when the roof under the dome is open
	fn domeBase c Rp z0 z1 rIn =
	(
		revolve 1 c #([Rp, z0, 0], [Rp, z1, 0]) 48
		revolve 13 c #([Rp, z1 - 0.3, 0], [Rp + 0.15, z1 - 0.3, 0], [Rp + 0.15, z1, 0]) 48
		revolve 1 c #([Rp + 0.15, z1, 0], [(amax #(0.0, rIn)), z1, 0]) 48
		revolve 1 c #([(amax #(0.0, rIn)), z0, 0], [Rp, z0, 0]) 48
		if rIn > 0.0 then revolve 1 c #([rIn, z1, 0], [rIn, z0, 0]) 48
	)
	-- the circle of radius r at c stands inside the roof
	fn circIn rings c r = (local k, a, okC = true; for k = 0 to 23 do (a = k * 15.0; if okC and not (inFoot rings (c.x + r * (cos a)) (c.y + r * (sin a))) then okC = false); okC)
	-- the roof under a dome opened (a circle of radius rh at c): the faces of the roof slab are made again, cut by a
	-- round volume (the boolean of the form), and the edge of the opening is lined
	fn domeOpenRoof c rh zb zt =
	(
		local vol = #(), k, a, n, rg, i, f, p1, p2, p3, u1, u2, u3, md, sg, keep = gClipP, nfc, a0, a1
		for k = 0 to 31 do (a = (k + 0.5) * 360.0 / 32; n = [cos a, sin a, 0]; append vol #(n, rh + (dot n [c.x, c.y, 0])))
		append vol #([0, 0, 1], zt + 3.0); append vol #([0, 0, -1], -(zb - 0.5))
		gClipP = #(vol)
		for rg in gRoofFR do
		(
			nfc = gF.count
			for i = rg[1] to (amin #(rg[2], nfc)) do
			(
				f = gF[i]
				if f.x != f.y then
				(
					p1 = gV[f.x] / gM; p2 = gV[f.y] / gM; p3 = gV[f.z] / gM
					u1 = gUV[f.x]; u2 = gUV[f.y]; u3 = gUV[f.z]; md = gI[i]; sg = gCurSG; gCurSG = gSG[i]
					-- the old face made empty (left out by the mesh check), the new one cut round the opening
					gF[i] = [f.x, f.x, f.x]; gDegen += 1
					addTri p1 p2 p3 u1 u2 u3 md (cross (p2 - p1) (p3 - p1))
					gCurSG = sg
				)
			)
		)
		-- every floor under the dome (two floors and more): the same opening, lined, with a 1 m guard rail round it
		if gSlabFR.count > 0 then
		(
			vol[vol.count] = #([0, 0, -1], 1000.0)
			gClipP = #(vol)
			for rg in gSlabFR do
			(
				nfc = gF.count
				for i = rg[1] to (amin #(rg[2], nfc)) do
				(
					f = gF[i]
					if f.x != f.y then
					(
						p1 = gV[f.x] / gM; p2 = gV[f.y] / gM; p3 = gV[f.z] / gM
						u1 = gUV[f.x]; u2 = gUV[f.y]; u3 = gUV[f.z]; md = gI[i]; sg = gCurSG; gCurSG = gSG[i]
						gF[i] = [f.x, f.x, f.x]; gDegen += 1
						addTri p1 p2 p3 u1 u2 u3 md (cross (p2 - p1) (p3 - p1))
						gCurSG = sg
					)
				)
			)
			gClipP = keep
			for rg in gSlabFR do
			(
				for k = 0 to 31 do
				(
					a0 = k * 360.0 / 32; a1 = (k + 1) * 360.0 / 32
					addQuad (c + [rh * (cos a0), rh * (sin a0), rg[3] - bSlabT]) (c + [rh * (cos a1), rh * (sin a1), rg[3] - bSlabT]) (c + [rh * (cos a1), rh * (sin a1), rg[3]]) (c + [rh * (cos a0), rh * (sin a0), rg[3]]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 (-[cos ((a0 + a1) / 2.0), sin ((a0 + a1) / 2.0), 0])
					-- the rail: a post every other step, the handrail all round (on the slab, 15 cm from the edge)
					if (mod k 2) == 0 then rod 3 (c + [(rh + 0.15) * (cos a0), (rh + 0.15) * (sin a0), rg[3]]) (c + [(rh + 0.15) * (cos a0), (rh + 0.15) * (sin a0), rg[3] + 1.0]) 0.03
					rod 3 (c + [(rh + 0.15) * (cos a0), (rh + 0.15) * (sin a0), rg[3] + 1.0]) (c + [(rh + 0.15) * (cos a1), (rh + 0.15) * (sin a1), rg[3] + 1.0]) 0.035
					rod 3 (c + [(rh + 0.15) * (cos a0), (rh + 0.15) * (sin a0), rg[3] + 0.5]) (c + [(rh + 0.15) * (cos a1), (rh + 0.15) * (sin a1), rg[3] + 0.5]) 0.015
				)
			)
		)
		gClipP = keep
		-- the lining of the opening through the slab
		for k = 0 to 31 do
		(
			a0 = k * 360.0 / 32; a1 = (k + 1) * 360.0 / 32
			addQuad (c + [rh * (cos a0), rh * (sin a0), zb]) (c + [rh * (cos a1), rh * (sin a1), zb]) (c + [rh * (cos a1), rh * (sin a1), zt]) (c + [rh * (cos a0), rh * (sin a0), zt]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 (-[cos ((a0 + a1) / 2.0), sin ((a0 + a1) / 2.0), 0])
		)
	)
	fn domeAt c R hd nWin shp withFin =
	(
		local i, a, da, zc, prof, k
		gCurSG = 1
		-- an open dome (the roof under it opened): a real drum, its windows open with glass, seen from inside too
		-- the drum: flat faces with real windows (glass set in the wall); a closed dome gets a ceiling over the drum
		if hd > 0.05 then
		(
			domeDrumOpen c R hd nWin
			if not gDomeIn then revolve 1 c #([0.05, hd - 0.01, 0], [R - 0.25, hd - 0.01, 0]) 24
		)
		zc = amax #(0.0, hd)
		gCurSG = 0
		revolve 13 c #([(if hd > 0.05 then R - 0.3 else R), zc, 0], [R + 0.18, zc, 0], [R + 0.18, zc + 0.16, 0], [R, zc + 0.16, 0]) 24
		gCurSG = 1
		-- 5 glass with a rib net, 6 perforated screen, 7 gold (calligraphy relief): a hemisphere in that material
		prof = domeProf (if shp >= 5 then 1 else shp) R
		-- 6 perforated: an inner dome (white) and an outer net of real ribs (meridians, rings and both spirals) on it
		-- a gold covering (any profile of the four) takes the gold of shape 7
		revolve (if shp == 5 then 2 else if shp == 6 then (if bPatMethod == 1 then 13 else 16) else if shp == 7 or (bDomeGold and shp <= 4) then 5 else 8) (c + [0, 0, zc + 0.16]) prof 24
		-- the inside of the dome (plaster), seen from the hall through the opening in the roof
		if gDomeIn then
		(
			local profIn = #(), sclIn = (R - 0.15) / R, pi2
			for pi2 = prof.count to 1 by -1 do append profIn [prof[pi2].x * sclIn, prof[pi2].y * sclIn, 0]
			revolve 1 (c + [0, 0, zc + 0.16]) profIn 24
			-- the ring under the dome closed from below (between the drum and the shell)
			revolve 1 c #([R - 0.3, zc + 0.16, 0], [R + 0.18, zc + 0.16, 0]) 24
		)
		if shp == 6 and bPatMethod == 1 then
		(
			local nm = 24, nr = prof.count, ii, kk, pA, pB, oRs = 1.04
			for ii = 0 to nm - 1 do for kk = 1 to nr - 1 do
			(
				a = ii * 360.0 / nm
				pA = c + [prof[kk].x * oRs * (cos a), prof[kk].x * oRs * (sin a), zc + 0.16 + prof[kk].y * oRs]
				pB = c + [prof[kk + 1].x * oRs * (cos a), prof[kk + 1].x * oRs * (sin a), zc + 0.16 + prof[kk + 1].y * oRs]
				rod 5 pA pB 0.05
				-- the two spirals: from this meridian to the next one, one ring up (the lozenge net)
				pB = c + [prof[kk + 1].x * oRs * (cos (a + 360.0 / nm)), prof[kk + 1].x * oRs * (sin (a + 360.0 / nm)), zc + 0.16 + prof[kk + 1].y * oRs]
				rod 5 pA pB 0.04
				pB = c + [prof[kk + 1].x * oRs * (cos (a - 360.0 / nm)), prof[kk + 1].x * oRs * (sin (a - 360.0 / nm)), zc + 0.16 + prof[kk + 1].y * oRs]
				rod 5 pA pB 0.04
			)
		)
		gCurSG = 0
		if shp == 5 then
		(
			for i = 0 to 11 do (a = i * 30.0; for k = 1 to prof.count - 1 do rod 3 (c + [prof[k].x * (cos a), prof[k].x * (sin a), zc + 0.16 + prof[k].y]) (c + [prof[k + 1].x * (cos a), prof[k + 1].x * (sin a), zc + 0.16 + prof[k + 1].y]) 0.05)
			for k = 3 to prof.count - 2 by 3 do revolve 3 (c + [0, 0, zc + 0.16]) #([prof[k].x + 0.03, prof[k].y - 0.04, 0], [prof[k].x + 0.06, prof[k].y + 0.04, 0]) 24
		)
		-- a crown of folded gables round the dome (clerestory light, a modern muqarnas)
		if bDomeCrown and gSafe == 0 then
		(
			local ng = 12, cr = R + 0.9, gw, gh = R * 0.55, a0, a1, p0, p1, pm, nn
			gw = 2.0 * cr * (sin (180.0 / ng))
			for i = 0 to ng - 1 do
			(
				a0 = i * 360.0 / ng; a1 = a0 + 360.0 / ng
				p0 = c + [cr * (cos a0), cr * (sin a0), zc]; p1 = c + [cr * (cos a1), cr * (sin a1), zc]
				pm = (p0 + p1) / 2.0 + [0, 0, gh]; nn = normalize [((p0 + p1) / 2.0 - c).x, ((p0 + p1) / 2.0 - c).y, 0]
				addTri p0 p1 pm [0, 0, 0] [1, 0, 0] [0.5, 1, 0] 13 nn
				addTri (p0 - nn * 0.6) pm (p1 - nn * 0.6) [0, 0, 0] [0.5, 1, 0] [1, 0, 0] 2 (-nn)
				addQuad p0 pm (pm - nn * 0.6) (p0 - nn * 0.6) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 13 (normalize (cross (pm - p0) nn))
				addQuad pm p1 (p1 - nn * 0.6) (pm - nn * 0.6) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 13 (normalize (cross nn (pm - p1)))
			)
		)
		if withFin then finial (c + [0, 0, zc + 0.16 + prof[prof.count].y]) (amax #(0.8, R * 0.35)) (finKind())
	)
	-- a ring balcony around a shaft of radius r at height z
	fn ringBalcony c r z =
	(
		revolve 13 c #([r, z - 0.3, 0], [r + 0.5, z, 0], [r + 0.5, z + 0.12, 0], [r, z + 0.12, 0]) 16
		revolve 13 c #([r + 0.5, z + 0.12, 0], [r + 0.5, z + 1.0, 0], [r + 0.42, z + 1.0, 0], [r + 0.42, z + 0.12, 0]) 16
	)
	fn sqPlan c hs rot =
	(
		local out = #(), k, a
		for k = 0 to 3 do (a = rot + 45.0 + k * 90.0; append out (c + [hs * 1.41421 * (cos a), hs * 1.41421 * (sin a), 0]))
		out
	)
	-- minaret standing on the ground at c, height H: 1 Ottoman pencil, 2 Mamluk tiers, 3 Maghrebi square, 4 modern slender
	fn minaret c H st nb =
	(
		local rm = amax #(0.8, H * 0.032), k, z, zb
		case st of
		(
			2:
			(
				planPrism 1 (sqPlan c (rm * 1.3) 0.0) 0.0 (H * 0.38)
				revolve 1 c #([rm * 1.1, H * 0.38, 0], [rm * 1.1, H * 0.62, 0]) 8
				revolve 1 c #([rm * 0.8, H * 0.62, 0], [rm * 0.8, H * 0.8, 0]) 12
				ringBalcony c (rm * 1.1) (H * 0.38)
				ringBalcony c (rm * 0.8) (H * 0.62)
				gCurSG = 1
				revolve 8 (c + [0, 0, H * 0.8]) (domeProf 2 (rm * 0.75)) 12
				gCurSG = 0
				finial (c + [0, 0, H * 0.8 + rm * 1.26]) (rm * 0.8) (finKind())
			)
			3:
			(
				planPrism 1 (sqPlan c (rm * 1.45) 0.0) 0.0 (H * 0.82)
				planPrism 13 (sqPlan c (rm * 1.6) 0.0) (H * 0.82) (H * 0.84)
				planPrism 1 (sqPlan c (rm * 0.75) 0.0) (H * 0.84) (H * 0.95)
				gCurSG = 1
				revolve 8 (c + [0, 0, H * 0.95]) (domeProf 1 (rm * 0.7)) 12
				gCurSG = 0
				finial (c + [0, 0, H * 0.95 + rm * 0.7]) (rm * 0.7) (finKind())
			)
			4:
			(
				planPrism 1 (sqPlan c rm 0.0) 0.0 (H * 0.94)
				-- the slit down the front
				addQuad (c + [-rm * 0.15, -rm - 0.02, H * 0.3]) (c + [rm * 0.15, -rm - 0.02, H * 0.3]) (c + [rm * 0.15, -rm - 0.02, H * 0.9]) (c + [-rm * 0.15, -rm - 0.02, H * 0.9]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 15 [0, -1, 0]
				finial (c + [0, 0, H * 0.94]) (rm * 0.9) (finKind())
			)
			-- contemporary minarets: 5 square shaft with a glowing screen slot, 6 faceted shaft pinched in the middle,
			-- 7 twisted blade, 8 triangular blade, 9 slender cylinder with rings, 10 wide slab with a calligraphy panel
			5:
			(
				planPrism 13 (sqPlan c (rm * 1.3) 0.0) 0.0 (H * 0.96)
				for k = 0 to 3 do
				(
					local a5 = k * 90.0, n5 = [(cos a5), (sin a5), 0], t5 = [-(sin a5), (cos a5), 0], o5 = rm * 1.3 + 0.03, e5
					-- the slot: a dark recess with the geometric screen in it (bars), or the pattern material
					e5 = #(c + n5 * o5 - t5 * (rm * 0.45), t5, n5, rm * 0.9)
					addQuad (ept e5 0 (H * 0.45) (-0.01)) (ept e5 (rm * 0.9) (H * 0.45) (-0.01)) (ept e5 (rm * 0.9) (H * 0.9) (-0.01)) (ept e5 0 (H * 0.9) (-0.01)) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] (if bPatMethod == 1 then 14 else 16) n5
					if bPatMethod == 1 then islamicPanel e5 0.0 (rm * 0.9) (H * 0.45) (H * 0.9) 0.0 0.06 5 (rm * 0.3)
				)
				finial (c + [0, 0, H * 0.96]) (rm * 0.8) (finKind())
			)
			6:
			(
				-- eight faces that narrow to a waist and open again (a cut gem), white stone
				local pa = #(), pb = #(), pc = #(), pd = #(), k6, a6
				for k6 = 0 to 7 do
				(
					a6 = k6 * 45.0 + 22.5
					append pa (c + [rm * 1.4 * (cos a6), rm * 1.4 * (sin a6), 0.0]); append pb (c + [rm * 0.8 * (cos a6), rm * 0.8 * (sin a6), H * 0.55])
					append pc (c + [rm * 1.15 * (cos a6), rm * 1.15 * (sin a6), H * 0.8]); append pd (c + [rm * 0.5 * (cos a6), rm * 0.5 * (sin a6), H * 0.97])
				)
				for k6 = 1 to 8 do
				(
					local j6 = if k6 == 8 then 1 else k6 + 1
					addQuad pa[k6] pa[j6] pb[j6] pb[k6] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 13 (normalize (cross (pa[j6] - pa[k6]) (pb[k6] - pa[k6])))
					addQuad pb[k6] pb[j6] pc[j6] pc[k6] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] (if (mod k6 2) == 0 then 16 else 13) (normalize (cross (pb[j6] - pb[k6]) (pc[k6] - pb[k6])))
					addQuad pc[k6] pc[j6] pd[j6] pd[k6] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 13 (normalize (cross (pc[j6] - pc[k6]) (pd[k6] - pc[k6])))
				)
				planPrism 13 (sqPlan c (rm * 0.45) 0.0) (H * 0.97) (H * 0.98)
				finial (c + [0, 0, H * 0.98]) (rm * 0.7) (finKind())
			)
			7:
			(
				-- a shaft that turns as it rises: one smooth surface (its square section turns 90 degrees from foot to top
				-- and narrows a little), not a stack of slices
				local ns = 32, sA, sB, jq
				for k = 0 to ns - 1 do
				(
					sA = sqPlan c (rm * 1.25 * (1.0 - 0.25 * k / ns)) (k * 90.0 / ns); sB = sqPlan c (rm * 1.25 * (1.0 - 0.25 * (k + 1) / ns)) ((k + 1) * 90.0 / ns)
					for jq = 1 to 4 do
					(
						local j7 = if jq == 4 then 1 else jq + 1, pa7 = sA[jq] + [0, 0, H * 0.95 * k / ns], pb7 = sA[j7] + [0, 0, H * 0.95 * k / ns], pc7 = sB[j7] + [0, 0, H * 0.95 * (k + 1) / ns], pd7 = sB[jq] + [0, 0, H * 0.95 * (k + 1) / ns]
						gCurSG = 1
						addQuad pa7 pb7 pc7 pd7 [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 13 (normalize (cross (pb7 - pa7) (pd7 - pa7)))
						gCurSG = 0
					)
				)
				planPrism 13 (sqPlan c (rm * 0.95) 90.0) (H * 0.95) (H * 0.96)
				finial (c + [0, 0, H * 0.96]) (rm * 0.6) (finKind())
			)
			8:
			(
				-- a triangular blade that narrows to a point, a screen down one face
				local t8 = #(c + [0, rm * 1.8, 0], c + [-rm * 1.6, -rm * 1.0, 0], c + [rm * 1.6, -rm * 1.0, 0])
				planPrism 13 t8 0.0 (H * 0.7)
				for k = 1 to 3 do
				(
					local j8 = if k == 3 then 1 else k + 1, ap = c + [0, 0, H]
					addTri (t8[k] + [0, 0, H * 0.7]) (t8[j8] + [0, 0, H * 0.7]) ap [0, 0, 0] [1, 0, 0] [0.5, 1, 0] 13 (normalize (cross (t8[j8] - t8[k]) (ap - t8[k] - [0, 0, H * 0.7])))
				)
				addQuad (c + [-rm * 0.5, -rm - 0.03, H * 0.25]) (c + [rm * 0.5, -rm - 0.03, H * 0.25]) (c + [rm * 0.5, -rm - 0.03, H * 0.65]) (c + [-rm * 0.5, -rm - 0.03, H * 0.65]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] (if bPatMethod == 1 then 14 else 16) [0, -1, 0]
				if bPatMethod == 1 then islamicPanel #(c + [-rm * 0.5, -rm - 0.04, 0], [1, 0, 0], [0, -1, 0], rm) 0.0 rm (H * 0.25) (H * 0.65) 0.0 0.06 5 (rm * 0.25)
			)
			9:
			(
				gCurSG = 1
				revolve 13 c #([rm * 0.9, 0.0, 0], [rm * 0.9, H * 0.95, 0]) 16
				gCurSG = 0
				for k = 1 to 4 do revolve 5 c #([rm * 0.9, H * (0.2 * k) - 0.15, 0], [rm * 1.05, H * (0.2 * k) - 0.15, 0], [rm * 1.05, H * (0.2 * k) + 0.15, 0], [rm * 0.9, H * (0.2 * k) + 0.15, 0]) 16
				finial (c + [0, 0, H * 0.95]) (rm * 0.7) (finKind())
			)
			10:
			(
				-- a wide thin slab with a calligraphy panel on its faces (accent / gold, material 5)
				planPrism 13 #(c + [-rm * 2.2, -rm * 0.8, 0], c + [rm * 2.2, -rm * 0.8, 0], c + [rm * 2.2, rm * 0.8, 0], c + [-rm * 2.2, rm * 0.8, 0]) 0.0 (H * 0.92)
				for k = 0 to 1 do
				(
					local y10 = if k == 0 then -rm * 0.8 - 0.03 else rm * 0.8 + 0.03, n10 = if k == 0 then [0, -1, 0] else [0, 1, 0]
					addQuad (c + [-rm * 1.6, y10, H * 0.4]) (c + [rm * 1.6, y10, H * 0.4]) (c + [rm * 1.6, y10, H * 0.85]) (c + [-rm * 1.6, y10, H * 0.85]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 5 n10
				)
				finial (c + [0, 0, H * 0.92]) (rm * 0.8) (finKind())
			)
			default:
			(
				planPrism 1 (sqPlan c (rm * 1.25) 0.0) 0.0 (H * 0.14)
				gCurSG = 1
				revolve 1 c #([rm, H * 0.14, 0], [rm, H * 0.84, 0]) 12
				gCurSG = 0
				for k = 1 to nb do ringBalcony c rm (H * 0.14 + H * 0.7 * k / (nb + 0.35))
				revolve 8 c #([rm * 1.05, H * 0.84, 0], [0.0, H * 0.98, 0]) 12
				finial (c + [0, 0, H * 0.98]) (rm * 0.8) (finKind())
			)
		)
		if st == 2 or st == 3 then for k = 3 to nb do ringBalcony c rm (H * (0.2 + 0.1 * k))
	)
	-- bell tower standing on the ground at c, side bw, height H: 1 pointed spire, 2 dome cap, 3 flat with parapet
	fn bellTower c bwd H sp =
	(
		local hs = bwd / 2.0, zb = H * 0.72, zt = H * 0.86, k, a, n, d0, d1
		planPrism 1 (sqPlan c hs 0.0) 0.0 zb
		planPrism 13 (sqPlan c (hs + 0.12) 0.0) zb (zb + 0.2)
		planPrism 1 (sqPlan c hs 0.0) (zb + 0.2) zt
		-- belfry openings on the four faces
		for k = 0 to 3 do
		(
			a = k * 90.0; n = [(cos a), (sin a), 0]; d0 = [-(sin a), (cos a), 0]
			addQuad (c + n * (hs + 0.02) - d0 * (hs * 0.5) + [0, 0, zb + 0.5]) (c + n * (hs + 0.02) + d0 * (hs * 0.5) + [0, 0, zb + 0.5]) (c + n * (hs + 0.02) + d0 * (hs * 0.5) + [0, 0, zt - 0.4]) (c + n * (hs + 0.02) - d0 * (hs * 0.5) + [0, 0, zt - 0.4]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 15 n
		)
		planPrism 13 (sqPlan c (hs + 0.15) 0.0) zt (zt + 0.25)
		case sp of
		(
			2: domeAt (c + [0, 0, zt + 0.25]) (hs * 0.9) 0.0 0 1 true
			3: (for k = 0 to 3 do (a = k * 90.0; planPrism 13 (sqPlan (c + [hs * 0.85 * (cos a), hs * 0.85 * (sin a), 0]) 0.2 0.0) (zt + 0.25) (zt + 1.1)); finial (c + [0, 0, zt + 0.25]) (bwd * 0.3) (finKind()))
			default: (revolve 8 c #([hs * 1.41, zt + 0.25, 0], [0.0, zt + 0.25 + H * 0.35, 0]) 4; finial (c + [0, 0, zt + 0.25 + H * 0.35]) (bwd * 0.25) (finKind()))
		)
	)
	-- spots around a footprint: 1 all corners, 2 front corners, 3 beside the entrance, 4 back corners; out = offset from the walls
	fn religSpots ring n pos out =
	(
		local xs = #(), ys = #(), x0, x1, y0, y1, xm, ym, sp = #(), res = #(), m, i
		for i = 1 to ring.count do (append xs ring[i].x; append ys ring[i].y)
		x0 = (amin xs) - out; x1 = (amax xs) + out; y0 = (amin ys) - out; y1 = (amax ys) + out; xm = (x0 + x1) / 2.0; ym = (y0 + y1) / 2.0
		case pos of
		(
			2: sp = #([x0, y0, 0], [x1, y0, 0], [x0, ym, 0], [x1, ym, 0])
			3:
			(
				m = if gFront != undefined then ept gFront ((gEntT0 + gEntT1) / 2.0) 0 0.0 else [xm, y0, 0]
				sp = #([m.x - bEntW / 2.0 - 3.0, y0, 0], [m.x + bEntW / 2.0 + 3.0, y0, 0], [x0, y0, 0], [x1, y0, 0])
			)
			4: sp = #([x0, y1, 0], [x1, y1, 0], [x0, ym, 0], [x1, ym, 0])
			default: sp = #([x0, y0, 0], [x1, y0, 0], [x0, y1, 0], [x1, y1, 0], [x0, ym, 0], [x1, ym, 0])
		)
		for i = 1 to (amin #(n, sp.count)) do append res sp[i]
		res
	)
	-- a closed angular solid from 4 base points b and 4 top points t (top points may meet: a ridge or a point)
	fn angPrism mid b t =
	(
		local k, j, cen = [0, 0, 0], fm
		for k = 1 to 4 do cen += (b[k] + t[k]) / 8.0
		for k = 1 to 4 do
		(
			j = if k == 4 then 1 else k + 1
			fm = (b[k] + b[j] + t[j] + t[k]) / 4.0
			addQuad b[k] b[j] t[j] t[k] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid (fm - cen)
		)
		addQuad t[1] t[2] t[3] t[4] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid [0, 0, 1]
	)
	fn sqAt c hs z = (local p, o = #(); for p in (sqPlan c hs 0.0) do append o [p.x, p.y, z]; o)
	-- deconstructivist dome: a faceted crystal on a ring beam, its top cut on a slant (no smooth curve)
	fn decDome c R hd =
	(
		local zc = amax #(0.0, hd), n = 7, i, a0, a1, p0, p1, q0, q1, top, sl = R * 0.35
		if hd > 0.05 then revolve 1 c #([R, 0, 0], [R, hd, 0]) n
		revolve 13 c #([R, zc, 0], [R + 0.25, zc, 0], [R + 0.25, zc + 0.25, 0], [R, zc + 0.25, 0]) n
		zc += 0.25
		-- the facets lean in to a slanted top (higher at the back): a cut crystal
		for i = 0 to n - 1 do
		(
			a0 = i * 360.0 / n; a1 = (i + 1) * 360.0 / n
			p0 = c + [R * (cos a0), R * (sin a0), zc]; p1 = c + [R * (cos a1), R * (sin a1), zc]
			q0 = c + [R * 0.35 * (cos (a0 + 20.0)), R * 0.35 * (sin (a0 + 20.0)), zc + R * 0.85 + sl * (sin (a0 + 20.0))]
			q1 = c + [R * 0.35 * (cos (a1 + 20.0)), R * 0.35 * (sin (a1 + 20.0)), zc + R * 0.85 + sl * (sin (a1 + 20.0))]
			addQuad p0 p1 q1 q0 [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 8 (((p0 + p1) / 2.0) - c)
		)
		-- the cut top: glass
		top = c + [0, 0, zc + R * 0.85]
		for i = 0 to n - 1 do
		(
			a0 = i * 360.0 / n + 20.0; a1 = (i + 1) * 360.0 / n + 20.0
			addTri top (c + [R * 0.35 * (cos a0), R * 0.35 * (sin a0), zc + R * 0.85 + sl * (sin a0)]) (c + [R * 0.35 * (cos a1), R * 0.35 * (sin a1), zc + R * 0.85 + sl * (sin a1)]) [0, 0, 0] [1, 0, 0] [0, 1, 0] 2 [0, 0, 1]
		)
	)
	-- deconstructivist minaret: a slender tapered blade that leans, its top cut on a slant
	fn decMinaret c H rm =
	(
		local b = sqAt c (rm * 1.3) 0.0, sft = [H * 0.05, H * 0.02, 0], t = #(), p, k
		for p in (sqPlan (c + sft) (rm * 0.45) 0.0) do append t [p.x, p.y, 0]
		for k = 1 to 4 do t[k].z = H - (k - 1) * rm * 0.7
		angPrism 1 b t
		-- a lit slot up the face
		addQuad (c + [-rm * 0.12, -rm * 1.3 - 0.03, H * 0.15]) (c + [rm * 0.12, -rm * 1.3 - 0.03, H * 0.15]) (c + sft + [rm * 0.05, -rm * 0.45 - 0.03, H * 0.8]) (c + sft + [-rm * 0.05, -rm * 0.45 - 0.03, H * 0.8]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 15 [0, -1, 0]
		-- it stays a minaret: the muezzin's gallery (a sharp collar round the shaft) and the crescent on top
		local zgal = H * 0.72, cg = c + sft * 0.72, hg = rm * 1.3 + (rm * 0.45 - rm * 1.3) * 0.72 + 0.55, gb
		gb = #(cg + [-hg, -hg, zgal], cg + [hg, -hg, zgal], cg + [hg * 1.25, hg, zgal], cg + [-hg, hg, zgal])
		angPrism 13 gb #(gb[1] + [0, 0, 0.3], gb[2] + [0, 0, 0.3], gb[3] + [0, 0, 0.3], gb[4] + [0, 0, 0.3])
		finial (c + sft + [0, 0, H + 0.1]) (rm * 1.1) 2
	)
	-- deconstructivist bell tower: a leaning angular shaft with a sharp wedge on top
	fn decBell c bwd H =
	(
		local hs = bwd / 2.0, zt = H * 0.75, sft = [bwd * 0.25, 0, 0], b = sqAt c hs 0.0, t = sqAt (c + sft) (hs * 0.8) zt, w, k, a, n
		angPrism 1 b t
		-- belfry slots on the four faces
		for k = 0 to 3 do
		(
			a = k * 90.0; n = [(cos a), (sin a), 0]
			addQuad (c + sft + n * (hs * 0.8 + 0.03) - [-(sin a), (cos a), 0] * (hs * 0.3) + [0, 0, zt - 3.0]) (c + sft + n * (hs * 0.8 + 0.03) + [-(sin a), (cos a), 0] * (hs * 0.3) + [0, 0, zt - 3.0]) (c + sft + n * (hs * 0.8 + 0.03) + [-(sin a), (cos a), 0] * (hs * 0.3) + [0, 0, zt - 0.6]) (c + sft + n * (hs * 0.8 + 0.03) - [-(sin a), (cos a), 0] * (hs * 0.3) + [0, 0, zt - 0.6]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 15 n
		)
		-- the wedge: a ridge that leans further out
		w = #(t[1], t[2], t[3], t[4])
		local r0 = c + sft * 2.0 + [0, -hs * 0.8, H], r1 = c + sft * 2.0 + [0, hs * 0.8, H]
		angPrism 8 w #(r0, r0, r1, r1)
	)
	-- all religious elements of the building
	-- top of a minaret by choice (1 = the style's own): 2 cone, 3 small dome, 4 open lantern, 5 crescent on a ball
	fn minTop c H rm =
	(
		local k, a, zt = H, r = rm * 0.9
		case bMinTop of
		(
			2: (revolve 8 c #([r, zt, 0], [0.0, zt + rm * 3.5, 0]) 12; finial (c + [0, 0, zt + rm * 3.5]) (rm * 0.6) (finKind()))
			3: (gCurSG = 1; revolve 8 (c + [0, 0, zt]) (domeProf 2 r) 12; gCurSG = 0; finial (c + [0, 0, zt + r * 1.7]) (rm * 0.6) (finKind()))
			4:
			(
				for k = 0 to 5 do (a = k * 60.0; prism 13 [c.x + r * 0.85 * (cos a), c.y + r * 0.85 * (sin a), 0] 0.09 zt (zt + rm * 1.6) 6)
				revolve 13 c #([r, zt + rm * 1.6, 0], [r, zt + rm * 1.75, 0]) 12
				gCurSG = 1; revolve 8 (c + [0, 0, zt + rm * 1.75]) (domeProf 1 r) 12; gCurSG = 0
				finial (c + [0, 0, zt + rm * 1.75 + r]) (rm * 0.6) (finKind())
			)
			5: (prism 13 [c.x, c.y, 0] (r * 0.8) zt (zt + 0.3) 12; finial (c + [0, 0, zt + 0.3]) (rm * 1.1) 2)
		)
	)
	-- the spots of n towers: by the place option (ground round the building / roof corners / X, Y from the middle)
	fn towerSpots ring n place pos px py out =
	(
		local xs = colX ring, ys = colY ring, c = [((amax xs) + (amin xs)) / 2.0, ((amax ys) + (amin ys)) / 2.0, 0], res = #(), k, r
		case place of
		(
			2:
			(
				-- roof corners, 1.5 m in
				r = #([(amin xs) + 1.5, (amin ys) + 1.5, 0], [(amax xs) - 1.5, (amin ys) + 1.5, 0], [(amax xs) - 1.5, (amax ys) - 1.5, 0], [(amin xs) + 1.5, (amax ys) - 1.5, 0])
				for k = 1 to (amin #(n, 4)) do if inFoot #(ring) r[k].x r[k].y then append res r[k]
			)
			3:
			(
				-- free: the first at X, Y from the middle, the next ones mirrored
				append res (c + [px, py, 0])
				if n >= 2 then append res (c + [-px, py, 0])
				if n >= 3 then append res (c + [px, -py, 0])
				if n >= 4 then append res (c + [-px, -py, 0])
			)
			default: res = religSpots ring n pos out
		)
		res
	)
	-- all religious elements of the building
	fn religParts yr =
	(
		local top = gPlans[gNF][1][1], base = gPlans[1][1][1], xs, ys, w, d, c, R, nd, k, Hb = yr, H, sp, R2, along, step, cs, ext = facadeExt(), half, rr, tries, dc, okD, n0, zb, rm
		xs = #(); ys = #()
		for k = 1 to top.count do (append xs top[k].x; append ys top[k].y)
		w = (amax xs) - (amin xs); d = (amax ys) - (amin ys)
		c = [((amax xs) + (amin xs)) / 2.0, ((amax ys) + (amin ys)) / 2.0, 0] + [bDomeDX, bDomeDY, 0]
		local topR = gPlans[gNF][1], cover = false
		if bDomeOn then
		(
			-- the main dome in proportion: about a third of the hall wide (never a giant), and no higher over the roof
			-- than the walls are high (its drum and crown included); a big hall takes more small domes, not a bigger one
			R = (if bDomeD > 0.5 then bDomeD else (amin #(w, d)) * 0.33) / 2.0
			if bDomeD <= 0.5 then
			(
				local rise = if bDomeShape == 2 then 1.68 else if bDomeShape == 3 then 1.2 else if bDomeShape == 4 then 0.72 else 1.0
				R = amin #(R, 9.0, amax #(2.0, (Hb * 0.9 - bDrumH) / rise))
				if bDomeCrown then R *= 0.85
			)
			gDomeTop = yr + bDrumH + 0.16 + R * (if bDomeShape == 2 then 1.68 else if bDomeShape == 3 then 1.2 else if bDomeShape == 4 then 0.72 else 1.0)
			-- a courtyard under the middle: the dome covers it and its drum stands on the roof round it (never over the void)
			if topR.count > 1 and not (inFoot topR c.x c.y) and (inFoot #(top) c.x c.y) then
			(
				local hr = 0.0, hp, hx, hy
				for k = 2 to topR.count do if inRing topR[k] c.x c.y then
				(
					hx = colX topR[k]; hy = colY topR[k]
					hr = amax #(hr, 0.5 * (sqrt (((amax hx) - (amin hx)) ^ 2 + ((amax hy) - (amin hy)) ^ 2)))
				)
				if hr > 0.0 then (R = amax #(R, hr + 0.6); cover = true)
			)
			nd = amax #(1, bDomeN)
			along = if bDomeAlong == 2 then [1, 0, 0] else if bDomeAlong == 3 then [0, 1, 0] else (if w >= d then [1, 0, 0] else [0, 1, 0])
			step = R * 2.3
			-- the dome row keeps clear of the stair core / pergola: it slides along the row, then across
			half = step * (nd - 1) / 2.0 + R
			dc = [0, 0, 0]; okD = false; tries = 0
			local perp = [-along.y, along.x, 0], offs = #([0, 0, 0]), q
			for q = 1 to 8 do (append offs (along * (q * R * 0.5)); append offs (along * (-q * R * 0.5)); append offs (perp * (q * R * 0.5)); append offs (perp * (-q * R * 0.5)))
			-- a pitched roof (a church, a palace with a gable or hip roof): the dome stands at the crossing, in the middle,
			-- on a round base (a lantern tower) rising from the eaves through the roof to over its ridge
			local pitched = gRoof >= 4, rise = 0.0
			if pitched then
			(
				rise = (amin #(w, d)) / 2.0 * (tan (amin #(60.0, pitchV()))) * (if gRoof == 6 then 2.0 else 1.0)
				rise = amin #(rise, Hb)
				okD = true; rr = #(c.x - half, c.y - half, c.x + half, c.y + half)
			)
			for q in offs while not okD do
			(
				-- the dome's real size: its crown of gables, the faceted form, a margin (nothing on the roof touches it)
				local Rf = R + (if bDomeCrown then 1.6 else 0.0) + (if bDomeShape == 8 then R * 0.25 else 0.0) + 0.3
				local cc2 = c + q, hf = half - R + Rf, rbx = #(cc2.x - (abs along.x) * hf - (abs along.y) * Rf, cc2.y - (abs along.y) * hf - (abs along.x) * Rf, cc2.x + (abs along.x) * hf + (abs along.y) * Rf, cc2.y + (abs along.y) * hf + (abs along.x) * Rf)
				if not (occHit rbx) and (boxIn (if cover then #(top) else topR) rbx[1] rbx[2] rbx[3] rbx[4]) then (okD = true; dc = q; rr = rbx)
			)
			if not okD then (warn "Domes: no free place on the roof (they keep the middle)"; rr = #(c.x - half, c.y - half, c.x + half, c.y + half))
			else if (length dc) > 0.01 then warn "Domes moved on the roof to clear the core / pergola"
			c += dc
			if not okD and cover then warn "The dome over the courtyard does not fit on the roof: make the building bigger or the dome smaller"
			for k = 1 to nd do
			(
				if bDomeShape == 8 then decDome (c + along * (step * (k - (nd + 1) / 2.0)) + [0, 0, yr]) R bDrumH
				else
				(
					-- the roof under the dome is open: the dome is seen from the hall and its drum windows light it
					gDomeIn = bDomeOpen and not cover and gRoofFR.count > 0 and bDrumH > 0.3 and not pitched
					local dcn = c + along * (step * (k - (nd + 1) / 2.0)), zDm = yr, hpB
					if gDomeIn then domeOpenRoof dcn (R - 0.3) (yr - bSlabT - 0.02) yr
					if pitched then
					(
						domeBase dcn (R + 0.6) (yr - bSlabT) (yr + rise + 0.5) 0.0
						zDm = yr + rise + 0.5
						if k == 1 then gDomeTop += rise + 0.5
					)
					-- a dome bigger than the roof (or than the room inside the parapet) stands on a round base that
					-- stands out of the roof (Auto), always, or never
					if not pitched and not cover and (bDomeBase == 2 or (bDomeBase == 1 and not (circIn topR dcn (R + 0.8)))) then
					(
						hpB = if gRoof <= 3 and bParapet > 0.01 then (parH()) + 0.15 else 0.45
						domeBase dcn (R + 0.6) (yr - bSlabT) (yr + hpB) (if gDomeIn then R - 0.3 else 0.0)
						zDm = yr + hpB
						if k == 1 then gDomeTop += hpB
					)
					domeAt (dcn + [0, 0, zDm]) R bDrumH bDrumWin bDomeShape true
					gDomeIn = false
				)
			)
			occAdd rr
			if bDome2N > 0 then
			(
				R2 = amax #(0.6, R * bDome2Pct / 100.0)
				cs = #()
				if bDome2Pos == 2 then for k = 1 to bDome2N do append cs [(amin xs) + w * (k - 0.5) / bDome2N, (amin ys) + R2 + 0.6, 0]
				else if bDome2Pos == 3 then for k = 1 to bDome2N do append cs (c + [(R + R2 + 0.8) * (cos (k * 360.0 / bDome2N + 45.0)), (R + R2 + 0.8) * (sin (k * 360.0 / bDome2N + 45.0)), 0])
				else
				(
					local qs = #([-1, -1, 0], [1, -1, 0], [1, 1, 0], [-1, 1, 0], [0, -1, 0], [0, 1, 0], [-1, 0, 0], [1, 0, 0])
					for k = 1 to qs.count do append cs ([((amax xs) + (amin xs)) / 2.0, ((amax ys) + (amin ys)) / 2.0, 0] + [qs[k].x * (w / 2.0 - R2 - 0.6), qs[k].y * (d / 2.0 - R2 - 0.6), 0])
				)
				for k = 1 to (amin #(bDome2N, cs.count)) do
				(
					-- the whole small dome (its drum, its ring) stands on the roof inside the parapet: moved in toward
					-- the middle of the roof until it fits
					local r3, rMx = R2 * 1.3 + 0.45, cc0 = [((amax xs) + (amin xs)) / 2.0, ((amax ys) + (amin ys)) / 2.0, 0], pc, fit = false, fk
					for fk in #(1.0, 0.88, 0.76, 0.64, 0.52) do if not fit then
					(
						pc = cc0 + (cs[k] - cc0) * fk
						r3 = #(pc.x - rMx, pc.y - rMx, pc.x + rMx, pc.y + rMx)
						if not (occHit r3 m:0.2) and (boxIn topR r3[1] r3[2] r3[3] r3[4]) then fit = true
					)
					if not fit then warn "A small dome left out (no place for it inside the parapet)"
					else ((if bDomeShape == 8 then decDome (pc + [0, 0, yr]) R2 (amin #(0.6, R2 * 0.4)) else domeAt (pc + [0, 0, yr]) R2 (amin #(0.6, R2 * 0.4)) 0 bDomeShape true); occAdd r3)
				)
			)
		)
		if bMinN > 0 then
		(
			-- the minaret is the highest thing: 1.5 times the top of the dome
			H = if bMinH > 1.0 then bMinH else amax #(18.0, Hb * 1.8, (if bDomeOn then gDomeTop * 1.5 else 0.0))
			rm = amax #(0.8, H * 0.032)
			-- on the ground they stand clear of balconies, screens, frames and steel
			if bMinPlace == 1 and ext + rm + 0.6 > bMinOff + 1.2 then warn "Minarets moved out to clear what stands out of the facades"
			zb = if bMinPlace == 2 then yr else 0.0
			if bMinPlace == 2 then H = if bMinH > 1.0 then bMinH else amax #(10.0, Hb * 0.8)
			for sp in (towerSpots (if bMinPlace == 2 then top else base) bMinN bMinPlace bMinPos bMinX bMinY (amax #(bMinOff + 1.2, ext + rm + 0.6))) do
			(
				local rq = #(sp.x - rm * 1.5, sp.y - rm * 1.5, sp.x + rm * 1.5, sp.y + rm * 1.5)
				if bMinPlace == 2 and (occHit rq m:0.2) then (warn "A minaret on the roof left out (its place is taken)"; continue)
				if bMinPlace == 3 and (inFoot #(base) sp.x sp.y) and yr > 0 then zb = yr else if bMinPlace == 3 then zb = 0.0
				n0 = gV.count
				if isDec() then decMinaret sp H rm
				else
				(
					minaret sp H bMinStyle bMinBal
					if bMinOrn then for k = 1 to 3 do revolve 13 sp #([rm * 1.12, H * (0.3 + 0.18 * k), 0], [rm * 1.12, H * (0.3 + 0.18 * k) + 0.25, 0]) 12
					if bMinTop > 1 then minTop sp (H * (if bMinStyle == 4 then 0.94 else if bMinStyle == 3 then 0.95 else 0.98)) rm
				)
				if zb > 0.0 then (moveNew n0 sp 0.0 [0, 0, zb]; occAdd rq)
			)
		)
		if bBellN > 0 and not (gFormOn and gCross != undefined) then
		(
			H = if bBellH > 1.0 then bBellH else amax #(15.0, Hb * 1.6)
			local bwd = amax #(3.5, H * 0.13), o2 = ext + bwd / 2.0 + 0.6
			xs = #(); ys = #()
			for k = 1 to base.count do (append xs base[k].x; append ys base[k].y)
			cs = towerSpots (if bBellPlace == 2 then top else base) (amin #(bBellN, 2)) bBellPlace 1 bBellX bBellY 0.0
			if bBellPlace == 1 then cs = case bBellPos of
			(
				-- front centre: in front of the entrance, beyond its steps and canopy (the way in passes beside it)
				2: #([((amax xs) + (amin xs)) / 2.0, (amin ys) - o2 - (amax #(bEntCan, 2.5)) - 3.0, 0], [((amax xs) + (amin xs)) / 2.0 + bwd + 2.5, (amin ys) - o2 - (amax #(bEntCan, 2.5)) - 3.0, 0])
				3: #([((amax xs) + (amin xs)) / 2.0, (amax ys) + o2, 0], [((amax xs) + (amin xs)) / 2.0 + bwd + 2.5, (amax ys) + o2, 0])
				-- front corners: beside the building (never in front of its facade or its entrance), lined up with the front
				default: #([(amin xs) - o2, (amin ys) + bwd / 2.0, 0], [(amax xs) + o2, (amin ys) + bwd / 2.0, 0])
			)
			if bBellPlace == 2 then H = if bBellH > 1.0 then bBellH else amax #(8.0, Hb * 0.7)
			for k = 1 to (amin #(bBellN, cs.count)) do
			(
				sp = cs[if bBellN == 1 and bBellPos == 1 and bBellPlace == 1 then 2 else k]
				local rb = #(sp.x - bwd / 2.0, sp.y - bwd / 2.0, sp.x + bwd / 2.0, sp.y + bwd / 2.0)
				zb = if bBellPlace == 2 or (bBellPlace == 3 and (inFoot #(base) sp.x sp.y)) then yr else 0.0
				if zb > 0.0 and (occHit rb m:0.2) then (warn "A bell tower on the roof left out (its place is taken)"; continue)
				n0 = gV.count
				-- the bell tower keeps its form in every style (identity); its details follow the style
				bellTower sp (if zb > 0.0 then amax #(2.5, H * 0.18) else bwd) H bBellSpire
				if zb > 0.0 then (moveNew n0 sp 0.0 [0, 0, zb]; occAdd rb)
			)
		)
	)
	-- modern frame around bFrameBays bays of the front facade, from floor bFrameFrom up to the roof
	-- facade frames: a picture frame around a group of bays (one or more per facade). The windows, doors and the
	-- entrance stay open: the frame only takes its own edges; the fill (bands / fins / grid) is slim and starts
	-- above the entrance floor; balconies stay inside the frame depth
	fn facadeFrame =
	(
		local eds, eg, bwd, c, t0, t1, z0, z1, T = bFrameT, TT, TB, D = bFrameD, mid, i, nF2, f, zf, k, tk, bays, gw, zp0, zp1, zf0, fillFrom, eLo, eHi
		if not bFrameOn then return false
		mid = if bFrameMat == 2 then (5) else if bFrameMat == 3 then (12) else if bFrameMat == 4 then (3) else (1)
		TT = if bFrameTT > 0.01 then bFrameTT else T
		TB = if bFrameTB > 0.01 then bFrameTB else T
		if bBalcony > 1 and D < bBalDepth + 0.15 then (D = bBalDepth + 0.15; warn "Facade frame made deeper so the balconies stay inside it")
		z0 = levelOf (amax #(1, amin #(gNF, bFrameFrom)))
		z1 = (levelOf gNF) + (heightOf gNF) + bSlabT
		fillFrom = amax #(2, bFrameFrom)
		eds = #()
		if bFrameSides == 1 then (if gFront != undefined then append eds gFront)
		else for eg in (edgesOf (facadeRings (courtRings gPlans[1][1]))) where not eg[6] and eg[4] >= 4.0 and (sideOn (if bFrameSides == 2 then 1 else bFrameSides) eg) do append eds eg
		for eg in eds do
		(
			gw = gridW eg
			nF2 = amax #(1, bFrameN)
			bwd = gw * (amax #(1, bFrameBays))
			if nF2 * (bwd + 2.0 * T) > eg[4] - 0.4 then (bwd = (eg[4] - 0.4) / nF2 - 2.0 * T; if nF2 > 1 then warn "Facade frames made narrower to fit the facade")
			if bwd < 1.0 then continue
			for i = 1 to nF2 do
			(
				c = if nF2 == 1 then eg[4] * bFramePos / 100.0 else eg[4] * (i - 0.5) / nF2
				-- the frame edges sit on the bay lines (between the windows), never across a window
				t0 = gGridM + (floor ((c - bwd / 2.0 - gGridM) / gw + 0.5)) * gw - T
				t1 = t0 + T + (amax #(1, (bwd / gw + 0.5) as integer)) * gw + T
				if t0 < 0.0 then (t1 -= t0; t0 = 0.0)
				if t1 > eg[4] then (t0 -= t1 - eg[4]; t1 = eg[4])
				t0 = amax #(0.0, t0)
				-- the frame closes at the top of the facade it stands on (a set-back above never leaves it in the air)
				z1 = amin #((levelOf gNF) + (heightOf gNF) + bSlabT, (colTop eg t0 t1) + bSlabT)
				-- a frame post over the entrance is lifted to the first floor up
				eLo = z0; eHi = z0
				zp0 = z0; zp1 = z0
				if (isFront eg) and gEnt != 5 and bFrameFrom <= 1 then
				(
					if t0 + T > gEntT0 - 0.3 and t0 < gEntT1 + 0.3 then (zp0 = levelOf 2; warn "Facade frame: the post over the entrance starts on the first floor")
					if t1 > gEntT0 - 0.3 and t1 - T < gEntT1 + 0.3 then (zp1 = levelOf 2; warn "Facade frame: the post over the entrance starts on the first floor")
				)
				ebox mid eg t0 (t0 + T) zp0 (z1 + TT) 0 D
				ebox mid eg (t1 - T) t1 zp1 (z1 + TT) 0 D
				ebox mid eg (t0 + T) (t1 - T) z1 (z1 + TT) 0 D
				if bFrameFrom > 1 then ebox mid eg (t0 + T) (t1 - T) (z0 - TB) z0 0 D
				-- accent lining on the inner faces of the frame only (never over the openings)
				if bFramePanel then
				(
					ebox 5 eg (t0 + T) (t0 + T + 0.03) zp0 z1 0.02 (D - 0.02)
					ebox 5 eg (t1 - T - 0.03) (t1 - T) zp1 z1 0.02 (D - 0.02)
					ebox 5 eg (t0 + T) (t1 - T) (z1 - 0.03) z1 0.02 (D - 0.02)
				)
				-- the fill: slim floor bands at the slabs, fins on the bay lines, or both (from the first floor up)
				zf0 = levelOf (amin #(gNF, fillFrom))
				if bFrameFill == 2 or bFrameFill == 4 then for f = fillFrom to gNF do
				(
					zf = levelOf f
					ebox mid eg (t0 + T) (t1 - T) zf (zf + bSlabT) (D * 0.35) (D - 0.02)
				)
				if bFrameFill == 3 or bFrameFill == 4 then
				(
					bays = ((t1 - t0 - 2.0 * T) / gw + 0.5) as integer
					for k = 1 to bays - 1 do (tk = t0 + T + k * gw; ebox mid eg (tk - 0.06) (tk + 0.06) zf0 z1 (D * 0.35) (D - 0.02))
				)
			)
		)
	)
	-- carport: a cantilevered slab in front of one end of the front facade, at the top of the ground floor
	fn carport =
	(
		local eg = gFront, L, t0, t1, zs, D = bCarportD, right, k
		if eg == undefined or not bCarport then return false
		L = eg[4]
		right = if bCarportSide == 2 then false else if bCarportSide == 3 then true else ((gEntT0 + gEntT1) / 2.0) < L / 2.0
		if right then (t1 = L; t0 = amax #(0.0, L - bCarportW)) else (t0 = 0.0; t1 = amin #(L, bCarportW))
		zs = if gNF > 1 then levelOf 2 else (levelOf 1) + (heightOf 1)
		ebox 4 eg t0 t1 zs (zs + 0.35) 0 D
		if bSoffit then ebox 12 eg t0 t1 (zs - 0.04) zs 0.02 (D - 0.02)
		if bCarportCol then for k in #(t0 + 0.3, t1 - 0.3) do ebox 3 #(ept eg k 0 (D - 0.3), eg[2], eg[3]) (-0.12) 0.12 0.0 zs (-0.12) 0.12
	)
	-- inscription band: a panel high on the front facade; its text (a Text object) is placed by inscrText
	local gInscr = undefined
	-- where the band is: #(edge, t0, t1, zb, zt) on the front facade of the top floor, or undefined
	fn inscrZone =
	(
		local eg = frontOf gNF, w, c, zt
		if eg == undefined or not bInscr then return undefined
		w = eg[4] * bInscrW / 100.0; c = eg[4] / 2.0
		zt = (levelOf gNF) + (heightOf gNF) - (topGap gNF) - 0.05
		#(eg, c - w / 2.0, c + w / 2.0, zt - bInscrH - 0.2, zt)
	)
	-- a vertical part (fin, pier, strip) at tF on the facade eg: the height it must stop at so it never crosses the
	-- band, or undefined when it does not meet it
	fn inscrStop eg tF =
	(
		local Z = inscrZone(), P, t
		if Z == undefined then return undefined
		if (dot eg[3] Z[1][3]) < 0.99 or (abs (dot (eg[1] - Z[1][1]) Z[1][3])) > 0.1 then return undefined
		P = ept eg tF 0 0.0
		t = dot (P - Z[1][1]) Z[1][2]
		if t > Z[2] - 0.15 and t < Z[3] + 0.15 then Z[4] else undefined
	)
	fn inscrBand =
	(
		local Z = inscrZone(), eg, o = 0.0, px = 0.0
		gInscr = undefined
		-- (on the front facade of the top floor, where it really is)
		if Z == undefined then return false
		eg = Z[1]
		if vFacade == 3 then o = 0.15
		-- the band stands in front of every part that runs the full height through it (frame piers, screen,
		-- facets): it becomes a solid band out to their face. Fins stop under it (inscrStop), so they never
		-- run through the letters
		if bFrameOn then px = amax #(px, bFrameD)
		if bScreen then px = amax #(px, bScreenOut + 0.1)
		if bFacet then px = amax #(px, bFacetD)
		if px > o then
		(
			o = px + 0.02
			ebox 13 eg Z[2] Z[3] Z[4] Z[5] 0.0 (o + 0.04)
		)
		else ebox 13 eg Z[2] Z[3] Z[4] Z[5] o (o + 0.04)
		gInscr = #(ept eg ((Z[2] + Z[3]) / 2.0) ((Z[4] + Z[5]) / 2.0) (o + 0.04), eg[3], Z[3] - Z[2] - 0.3, bInscrH)
	)
	-- glowing LED strips running up the front facade on the piers between the bays
	fn ledStrips =
	(
		local eg = gFront, bays, bwd, k, tk, z1
		if eg == undefined or bLedN < 1 then return false
		bays = gridBays eg; bwd = gridW eg
		z1 = (levelOf gNF) + (heightOf gNF)
		for k = 1 to bLedN do
		(
			tk = gGridM + (floor (bays * k / (bLedN + 1.0) + 0.5)) * bwd
			-- the strip runs up only as far as the facade it lies on goes (never past a set-back into the air)
			z1 = colTop eg (tk - 0.05) (tk + 0.05)
			-- under the inscription band, never across its letters
			local zS = inscrStop eg tk
			if zS != undefined and z1 > zS then z1 = zS
			if not (inEntZone eg (tk - 0.3) (tk + 0.3)) then ebox 14 eg (tk - 0.03) (tk + 0.03) (bPlinth + 0.1) z1 0.0 0.02
		)
	)
	fn inscrText =
	(
		local nd = (refs.dependentNodes this)[1], old = #(), ch, tx, bb, sw, sh, k, xa, ya, za, tm
		if nd != undefined then
		(
			for ch in nd.children do if matchPattern ch.name pattern:"ITQ_Inscription*" then append old ch
			for ch in old do try (delete ch) catch ()
			if bInscr and bInscrText != "" and gInscr != undefined then
			(
				tx = text text:bInscrText font:bInscrFont size:(10.0 * gM) name:(uniqueName "ITQ_Inscription")
				try (tx.alignment = 2) catch ()
				bb = nodeGetBoundingBox tx (matrix3 1)
				sw = (bb[2].x - bb[1].x) / gM; sh = (bb[2].y - bb[1].y) / gM
				if sw > 0.001 and sh > 0.001 then
				(
					k = amin #(gInscr[3] / sw, gInscr[4] / sh)
					tx.size = 10.0 * k * gM
					addModifier tx (Extrude amount:(0.04 * gM) capStart:true capEnd:true)
					za = gInscr[2]; ya = [0, 0, 1]; xa = normalize (cross ya za)
					tm = matrix3 xa ya za (gInscr[1] * gM)
					bb = nodeGetBoundingBox tx (matrix3 1)
					tx.pivot = (bb[1] + bb[2]) / 2.0
					tx.transform = tm * nd.transform
					tx.parent = nd
					tx.wirecolor = color 200 160 60
					-- the letters in the building's gold (material 5), so they read on any wall
					try (tx.material = nd.material; addModifier tx (Materialmodifier materialID:5)) catch ()
				)
				else try (delete tx) catch ()
			)
		)
	)
	/* ================= shell roofs (organic) ================= */
	-- a thick surface from a grid of points (rows of equal length): top, underside th lower, and the rim
	fn gridShell mid G th =
	(
		local nu = G.count, nv = G[1].count, i, j, a, b, c, d, n, dn = [0, 0, th], ctr = [0, 0, 0], cnt = 0, e1, e2
		for i = 1 to nu do for j = 1 to nv do (ctr += G[i][j]; cnt += 1)
		ctr /= cnt
		for i = 1 to nu - 1 do for j = 1 to nv - 1 do
		(
			a = G[i][j]; b = G[i + 1][j]; c = G[i + 1][j + 1]; d = G[i][j + 1]
			n = cross (b - a) (d - a)
			if n.z < 0 then n = -n
			addQuad a b c d [i, j, 0] [i + 1, j, 0] [i + 1, j + 1, 0] [i, j + 1, 0] mid n
			addQuad (a - dn) (b - dn) (c - dn) (d - dn) [i, j, 0] [i + 1, j, 0] [i + 1, j + 1, 0] [i, j + 1, 0] mid (-n)
		)
		-- rim: the four borders closed between the top and the underside
		for i = 1 to nu - 1 do for j in #(1, nv) do
		(
			a = G[i][j]; b = G[i + 1][j]
			addQuad a b (b - dn) (a - dn) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid ((a + b) / 2.0 - ctr)
		)
		for j = 1 to nv - 1 do for i in #(1, nu) do
		(
			a = G[i][j]; b = G[i][j + 1]
			addQuad a b (b - dn) (a - dn) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid ((a + b) / 2.0 - ctr)
		)
	)
	-- part of a surface of revolution between the angles a0 and a1 (sail shells); flip = faces turned inwards
	fn revolvePart mid c prof a0 a1 k flip =
	(
		local i, j, b0, b1, bm, r0, r1, z0, z1, nrm, sg = if flip then -1.0 else 1.0
		for j = 1 to prof.count - 1 do
		(
			r0 = prof[j].x; z0 = prof[j].y; r1 = prof[j + 1].x; z1 = prof[j + 1].y
			for i = 0 to k - 1 do
			(
				b0 = a0 + (a1 - a0) * i / k; b1 = a0 + (a1 - a0) * (i + 1) / k; bm = (b0 + b1) / 2.0
				nrm = ([(cos bm), (sin bm), 0] * (z1 - z0) + [0, 0, r0 - r1]) * sg
				if r1 < 0.0005 then addTri (c + [r0 * (cos b0), r0 * (sin b0), z0]) (c + [r0 * (cos b1), r0 * (sin b1), z0]) (c + [0, 0, z1]) [0, 0, 0] [1, 0, 0] [0, 1, 0] mid nrm
				else addQuad (c + [r0 * (cos b0), r0 * (sin b0), z0]) (c + [r0 * (cos b1), r0 * (sin b1), z0]) (c + [r1 * (cos b1), r1 * (sin b1), z1]) (c + [r1 * (cos b0), r1 * (sin b0), z1]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid nrm
			)
		)
	)
	-- tree column: a trunk that branches into four arms carrying the roof at height zt (organic, Gaudi-like)
	fn treeColumn c z0 zt r =
	(
		local zb = z0 + (zt - z0) * 0.62, sp = amax #(1.0, (zt - z0) * 0.22), k, a
		gCurSG = 1
		revolve 3 c #([r * 1.25, z0, 0], [r, z0 + (zb - z0) * 0.5, 0], [r * 0.9, zb, 0]) 10
		gCurSG = 0
		for k = 0 to 3 do (a = 45.0 + k * 90.0; rod 3 (c + [0, 0, zb - 0.05]) (c + [sp * (cos a), sp * (sin a), zt]) (r * 0.45))
		rod 3 (c + [0, 0, zb - 0.05]) (c + [0, 0, zt]) (r * 0.5)
	)
	-- a post of the free roof at p stands on the roof (after the roof's own shift / turn)
	fn shellOnRoof top p sc0 =
	(
		local q = [p.x, p.y, 0] - sc0, ca = cos bShellRot, sa = sin bShellRot
		q = sc0 + [q.x * ca - q.y * sa, q.x * sa + q.y * ca, 0] + [bShellDX, bShellDY, 0]
		inFoot #(top) q.x q.y
	)
	fn shellRoof yr =
	(
		local top = gPlans[gNF][1][1], base = gPlans[1][1][1], xs = #(), ys = #(), x0, x1, y0, y1, w, d, alongX, nu = 28, nv = 14, G, row, i, j, u, v, z, pz, k, R, c, prof, inner, th = 0.25, A = bShellAmp, sh
		-- size: the roof it covers (or the ground floor; ground-to-roof types always the whole building)
		local src = if bShellSize == 2 or bShellType == 4 or bShellType == 5 then base else top, n0 = gV.count, sc0, hh = 0.0
		for i = 1 to src.count do (append xs src[i].x; append ys src[i].y)
		x0 = (amin xs) - bShellOver - bShellXL; x1 = (amax xs) + bShellOver + bShellXR; y0 = (amin ys) - bShellOver - bShellXF; y1 = (amax ys) + bShellOver + bShellXB
		w = x1 - x0; d = y1 - y0; alongX = w >= d
		sc0 = [(x0 + x1) / 2.0, (y0 + y1) / 2.0, 0]
		-- a free roof over a stair headhouse starts above it
		if gCore != undefined and bCore and gNF >= 3 and bShellType != 4 and bShellType != 5 then hh = 2.4
		if bDomeOn and bShellType != 4 and bShellType != 5 then warn "A free roof over domes: lift it with the wave height or turn the domes off"
		yr += hh
		gCurSG = 1
		case bShellType of
		(
			2:
			(
				-- wave canopy: waves along the long side, highest in the middle across, on slim posts
				G = #()
				for i = 0 to nu do
				(
					row = #()
					for j = 0 to nv do
					(
						u = i / (nu as float); v = j / (nv as float)
						pz = if alongX then u else v
						z = yr + 1.2 + A * (0.5 + 0.5 * (sin (pz * 360.0 * bShellWaves - 90.0))) * (0.35 + 0.65 * (sin ((if alongX then v else u) * 180.0)))
						append row [x0 + w * u, y0 + d * v, z]
					)
					append G row
				)
				gridShell 7 G th
				gCurSG = 0
				for i = 1 to nu by 6 do for j = 3 to nv - 1 by 5 where (shellOnRoof top G[i + 1][j] sc0) do
				(
					if bTreeCols then treeColumn [G[i + 1][j].x, G[i + 1][j].y, yr] 0.0 (G[i + 1][j].z - th - yr) 0.22
					else prism 3 [G[i + 1][j].x, G[i + 1][j].y, 0] 0.12 yr (G[i + 1][j].z - th) 8
				)
			)
			3:
			(
				-- sail shells: pointed half domes open to the front, getting smaller towards the back
				R = (amin #(w, d)) * 0.42
				sh = amax #(1, bShellN)
				for k = 0 to sh - 1 do
				(
					c = [(x0 + x1) / 2.0, (amin ys) + R * 0.15 + k * R * 0.8, yr]
					prof = domeProf 3 (R * (1.0 - 0.17 * k))
					revolvePart 1 c prof 0.0 180.0 16 false
					inner = #()
					for i = 1 to prof.count do append inner [prof[i].x * 0.96, prof[i].y * 0.96, 0]
					revolvePart 1 c inner 0.0 180.0 16 true
					-- the open edge, closed between the outer and the inner surface
					for i = 1 to prof.count - 1 do for j in #(1.0, -1.0) do
						addQuad (c + [prof[i].x * j, 0, prof[i].y]) (c + [prof[i + 1].x * j, 0, prof[i + 1].y]) (c + [inner[i + 1].x * j, 0, inner[i + 1].y]) (c + [inner[i].x * j, 0, inner[i].y]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 [0, -1, 0]
				)
			)
			5:
			(
				-- sweep (Heydar Aliyev-like): one surface rising from the ground in front of the building, carried over it as
				-- the roof and dropping a little at the back; it waves along the front
				G = #()
				local hgt = yr + 1.5, run = hgt * 1.3, yb = (amin ys), ty, t
				for i = 0 to nu do
				(
					row = #()
					for j = 0 to nv do
					(
						u = i / (nu as float); v = j / (nv as float)
						ty = yb - run + (y1 - yb + run) * v
						t = (ty - (yb - run)) / run
						z = if t < 1.0 then hgt * (sin (t * 90.0)) * (sin (t * 90.0)) else hgt - 0.6 * ((ty - yb) / (amax #(1.0, y1 - yb))) * ((ty - yb) / (amax #(1.0, y1 - yb)))
						z += A * 0.3 * (sin (u * 360.0 * bShellWaves)) * (amin #(1.0, t))
						append row [x0 + w * u, ty, z]
					)
					append G row
				)
				gridShell 1 G th
			)
			4:
			(
				-- vault from the ground: an arch across the short side, waving along the long side, over the whole building
				G = #()
				local hgt = yr + 2.0 + A
				for i = 0 to nu do
				(
					row = #()
					for j = 0 to nv do
					(
						u = i / (nu as float); v = j / (nv as float)
						pz = if alongX then v else u
						z = (hgt + A * 0.4 * (sin ((if alongX then u else v) * 360.0 * bShellWaves))) * (pow (sin (pz * 180.0)) 0.45)
						append row [x0 + w * u, y0 + d * v, z]
					)
					append G row
				)
				gridShell 1 G th
			)
			6:
			(
				-- folded plate (origami): ridges and valleys across the short side, the plate rising along the long side;
				-- sharp folds (no smoothing), on posts under the valleys
				local nf = (amax #(1, bShellWaves)) * 2, hgt = yr + 1.0, zz
				gCurSG = 0
				G = #()
				for i = 0 to nf do
				(
					u = i / (nf as float)
					zz = hgt + (if (mod i 2) == 1 then A else 0.0) + A * 0.6 * u
					row = #()
					for j = 0 to 1 do
					(
						v = j as float
						append row (if alongX then [x0 + w * u, y0 + d * v, zz + v * A * 0.25] else [x0 + w * v, y0 + d * u, zz + v * A * 0.25])
					)
					append G row
				)
				gridShell 7 G th
				gCurSG = 0
				for i = 1 to nf + 1 by 2 do for j = 1 to 2 where (shellOnRoof top G[i][j] sc0) do prism 3 [G[i][j].x, G[i][j].y, 0] 0.12 yr (G[i][j].z - th) 8
			)
			7:
			(
				-- pillow dome on posts round its edge
				G = #()
				local hb = yr + 1.2, hd = amax #(1.0, A * 1.5), xu, yv
				for i = 0 to nu do (row = #(); for j = 0 to nv do (u = i / (nu as float); v = j / (nv as float); xu = 2.0 * u - 1.0; yv = 2.0 * v - 1.0; append row [x0 + w * u, y0 + d * v, hb + hd * (1.0 - xu * xu) * (1.0 - yv * yv)]); append G row)
				gridShell 7 G th
				gCurSG = 0
				for i = 1 to nu + 1 by 7 do for j in #(1, nv + 1) where (shellOnRoof top G[i][j] sc0) do prism 3 [G[i][j].x, G[i][j].y, 0] 0.12 yr (G[i][j].z - th) 8
				for j = 1 to nv + 1 by 7 do for i in #(1, nu + 1) where (shellOnRoof top G[i][j] sc0) do prism 3 [G[i][j].x, G[i][j].y, 0] 0.12 yr (G[i][j].z - th) 8
			)
			8:
			(
				-- hypar (saddle): two corners up, two down, on posts under the low corners
				G = #()
				local hb = yr + 1.5 + A * 0.6
				for i = 0 to nu do (row = #(); for j = 0 to nv do (u = i / (nu as float); v = j / (nv as float); append row [x0 + w * u, y0 + d * v, hb + A * (2.0 * u - 1.0) * (2.0 * v - 1.0)]); append G row)
				gCurSG = 1
				gridShell 7 G th
				gCurSG = 0
				for q in #(G[1][nv + 1], G[nu + 1][1], G[(nu / 2) + 1][(nv / 2) + 1]) where (shellOnRoof top q sc0) do prism 3 [q.x, q.y, 0] 0.15 yr (q.z - th) 8
			)
			9:
			(
				-- lotus: petals opening round a central stem
				local np = amax #(4, bShellN * 2), Rl = (amin #(w, d)) * 0.5, cL = sc0 + [0, 0, 0], pk, ang, du, dv2, hb = yr + 1.0
				for pk = 0 to np - 1 do
				(
					ang = pk * 360.0 / np; du = [(cos ang), (sin ang), 0]; dv2 = [-du.y, du.x, 0]
					G = #()
					for i = 0 to 10 do (u = i / 10.0; row = #(); for j = 0 to 6 do (v = j / 6.0 * 2.0 - 1.0; append row (cL + du * (Rl * u) + dv2 * (Rl * 0.42 * (sin (u * 180.0)) * v) + [0, 0, hb + A * (pow u 1.6) + 0.25 * (sin (u * 180.0)) * (1.0 - v * v)])); append G row)
					gCurSG = 1
					gridShell 7 G (th * 0.6)
				)
				gCurSG = 0
				prism 3 [cL.x, cL.y, 0] 0.35 yr (hb + 0.1) 12
			)
			10:
			(
				-- blade: one thin plane rising along the long side, on posts at the low end only
				G = #()
				local hb = yr + 1.2
				for i = 0 to nu do (row = #(); for j = 0 to 2 do (u = i / (nu as float); v = j / 2.0; append row [x0 + w * (if alongX then u else v), y0 + d * (if alongX then v else u), hb + A * 1.2 * u + 0.15 * (sin (u * 180.0))]); append G row)
				gCurSG = 0
				gridShell 7 G (th * 0.6)
				for i = 1 to 7 by 3 do for j in #(1, 3) where (shellOnRoof top G[i][j] sc0) do prism 3 [G[i][j].x, G[i][j].y, 0] 0.1 yr (G[i][j].z - th * 0.6) 8
			)
			11:
			(
				-- grid shell: a glass skin carried by a steel lattice, pillow shape
				G = #()
				local hb = yr + 1.2, hd = amax #(1.0, A * 1.5), xu, yv
				for i = 0 to nu do (row = #(); for j = 0 to nv do (u = i / (nu as float); v = j / (nv as float); xu = 2.0 * u - 1.0; yv = 2.0 * v - 1.0; append row [x0 + w * u, y0 + d * v, hb + hd * (1.0 - xu * xu) * (1.0 - yv * yv)]); append G row)
				gCurSG = 1
				gridShell 2 G 0.03
				gCurSG = 0
				for i = 1 to nu + 1 by 2 do for j = 1 to nv do rod 3 (G[i][j] + [0, 0, 0.06]) (G[i][j + 1] + [0, 0, 0.06]) 0.04
				for j = 1 to nv + 1 by 2 do for i = 1 to nu do rod 3 (G[i][j] + [0, 0, 0.06]) (G[i + 1][j] + [0, 0, 0.06]) 0.04
				for i = 1 to nu + 1 by 7 do for j in #(1, nv + 1) where (shellOnRoof top G[i][j] sc0) do prism 3 [G[i][j].x, G[i][j].y, 0] 0.12 yr (G[i][j].z) 8
			)
			12:
			(
				-- perforated canopy: the screen pattern (material 16) in a gentle wave, edged in steel
				G = #()
				for i = 0 to nu do (row = #(); for j = 0 to nv do (u = i / (nu as float); v = j / (nv as float); append row [x0 + w * u, y0 + d * v, yr + 1.6 + A * 0.4 * (sin (u * 360.0 * bShellWaves))]); append G row)
				gridShell 16 G 0.06
				gCurSG = 0
				for i = 1 to nu do for j in #(1, nv + 1) do rod 3 G[i][j] G[i + 1][j] 0.06
				for j = 1 to nv do for i in #(1, nu + 1) do rod 3 G[i][j] G[i][j + 1] 0.06
				for i = 1 to nu + 1 by 7 do for j = 3 to nv - 1 by 5 where (shellOnRoof top G[i][j] sc0) do prism 3 [G[i][j].x, G[i][j].y, 0] 0.1 yr (G[i][j].z - 0.06) 8
			)
		)
		gCurSG = 0
		-- shift and turn the whole free roof (posts included)
		if bShellRot != 0.0 or bShellDX != 0.0 or bShellDY != 0.0 then moveNew n0 sc0 bShellRot [bShellDX, bShellDY, 0]
	)
	-- perforated screen standing bScreenOut in front of the facades of one floor (material ID 16, pattern in the material)
	fn screenFloor edges f y fh =
	(
		local eg
		if not bScreen or f < bScreenFrom or (bScreenTo >= 1 and f > bScreenTo) then return false
		local n, w, i, t, z0 = y + bSlabT, z1 = y + fh, o = bScreenOut, bh = 0.18
		for eg in edges where not eg[6] and (sideOn bScreenSides eg) do
		(
			if bScreenGeo == 2 then patFlat eg z0 z1 (o + 0.015) false true else ebox 16 eg 0 eg[4] z0 z1 o (o + 0.03)
			-- panels in frames (mullions every panel width) and a band at every floor
			if bScreenFrame and not (bFast or gFastOv or gSafe > 0) then
			(
				n = amax #(1, (eg[4] / (amax #(0.8, bScreenPanel)) + 0.5) as integer); w = eg[4] / n
				for i = 0 to n do (t = i * w; ebox 3 eg (amax #(0.0, t - 0.04)) (amin #(eg[4], t + 0.04)) z0 z1 (o - 0.03) (o + 0.08))
				-- arms back to the slab edge, so the screen is held, not floating
				for i = 0 to n do (t = i * w; ebox 3 eg (amax #(0.0, t - 0.03)) (amin #(eg[4], t + 0.03)) z0 (z0 + 0.08) 0.0 o)
			)
			if bScreenBand then (ebox 3 eg 0 eg[4] (z0 - bSlabT) (z0 - bSlabT + bh) (o - 0.03) (o + 0.08); ebox 3 eg 0 eg[4] (z1 - 0.04) z1 (o - 0.03) (o + 0.08))
		)
	)
	-- basement levels under the ground floor plan: retaining walls and a slab per level (seen in sections and cut views)
	fn basements =
	(
		local k, z, pc, ring, i, j, p, q, dz = amax #(2.4, bBasementH)
		for k = 1 to bBasement do
		(
			z = -k * dz
			slab gPlans[1][2] gPlans[1][1] z bSlabT 4
			for ring in gPlans[1][1] do for i = 1 to ring.count do
			(
				j = if i == ring.count then 1 else i + 1
				p = ring[i]; q = ring[j]
				if (distance p q) > 0.05 then planPrism 6 #(p, q, q + (normalize (cross [0, 0, 1] (q - p))) * 0.3, p + (normalize (cross [0, 0, 1] (q - p))) * 0.3) z (z + dz)
			)
		)
	)
	-- the facade that takes the entrance: bEntSide 1 auto (longest front), 2 front, 3 back, 4 right, 5 left, 6 notch.
	-- A facade that is missing or too short for the entrance gives way to the nearest facade that fits
	fn edgesNoHole rings = (local o = #(), eV; for eV in (edgesOf rings) do if not eV[6] then append o eV; o)
	-- a direction of the building's own plan turned with its mass / street lot (the front stays the front)
	fn mDir v = if gMass == undefined then v else (local a = gMass[5]; [v.x * (cos a) - v.y * (sin a), v.x * (sin a) + v.y * (cos a), 0])
	fn pickFront rings =
	(
		local eds = edgesNoHole rings, eg, sc, best = -1e9, res = undefined, need = bEntW + 1.6
		local dirs = #([0, -1, 0], [0, -1, 0], [0, 1, 0], [1, 0, 0], [-1, 0, 0]), want, xs, ys, x0, x1, y0, y1, m, inNotch
		if bEntSide == 6 then
		(
			-- a notch facade looks onto a cavity: a point 1 m out of it is still inside the bounding box of the plan
			xs = colX rings[1]; ys = colY rings[1]
			x0 = amin xs; x1 = amax xs; y0 = amin ys; y1 = amax ys
			for eg in eds where eg[4] >= need do
			(
				m = ept eg (eg[4] / 2.0) 0 1.0
				inNotch = m.x > x0 + 0.05 and m.x < x1 - 0.05 and m.y > y0 + 0.05 and m.y < y1 - 0.05
				if inNotch and eg[4] > best then (best = eg[4]; res = eg)
			)
		)
		else if bEntSide >= 2 and bEntSide <= 5 then
		(
			want = mDir dirs[bEntSide]
			for eg in eds where eg[4] >= need do (sc = (dot eg[3] want) * 100.0 + eg[4] * 0.01; if sc > best then (best = sc; res = eg))
		)
		if res == undefined then
		(
			best = -1e9
			want = mDir [0, -1, 0]
			for eg in eds do (sc = (dot eg[3] want) * 100.0 + eg[4] + (if eg[4] >= need then 1000.0 else 0.0); if sc > best then (best = sc; res = eg))
		)
		res
	)
	/* ================= exposed structure (high-tech) ================= */
	-- steel columns standing bBraceOut in front of the facade with arms to every slab, a beam at every floor,
	-- and bracing in the panels between the columns
	fn braceFloor edges f y fh =
	(
		local eg, n, w, i, t, o, zt, top, r = 0.07
		-- replaced by braceAll (one connected structure)
		if true then return false
		o = amax #(0.3, bBraceOut)
		for eg in edges where not eg[6] and (sideOn bBraceSides eg) and eg[4] > 2.0 do
		(
			n = amax #(1, (eg[4] / (amax #(2.0, bBraceW)) + 0.5) as integer); w = eg[4] / n
			for i = 0 to n do
			(
				t = i * w
				ebox 3 eg (amax #(0.0, t - 0.15)) (amin #(eg[4], t + 0.15)) y (y + fh) (o - 0.15) (o + 0.15)
				ebox 3 eg (amax #(0.0, t - 0.06)) (amin #(eg[4], t + 0.06)) (y + bSlabT - 0.2) (y + bSlabT) 0.0 (o - 0.15)
			)
			ebox 3 eg 0.0 eg[4] (y + bSlabT - 0.22) (y + bSlabT) (o - 0.1) (o + 0.1)
			case bBraceType of
			(
				1:
				(
					-- X bracing over two floors (starts on floor 2, 4, 6 ...)
					if (mod (f - 2) 2) == 0 then
					(
						top = amin #(f + 2, gNF + 1); zt = levelOf top
						for i = 0 to n - 1 do
						(
							rod 3 (ept eg (i * w + 0.15) (y + bSlabT) o) (ept eg ((i + 1) * w - 0.15) zt o) r
							rod 3 (ept eg ((i + 1) * w - 0.15) (y + bSlabT) o) (ept eg (i * w + 0.15) zt o) r
						)
					)
				)
				2:
				(
					for i = 0 to n - 1 do
					(
						rod 3 (ept eg (i * w + 0.15) (y + bSlabT) o) (ept eg ((i + 0.5) * w) (y + fh) o) r
						rod 3 (ept eg ((i + 1) * w - 0.15) (y + bSlabT) o) (ept eg ((i + 0.5) * w) (y + fh) o) r
					)
				)
			)
		)
	)
	-- side code of an outward normal (1 front, 2 back, 3 right, 4 left, 5 slanted) as edgesOf gives it
	fn sideCode n = if n.y < -0.7 then 1 else if n.y > 0.7 then 2 else if n.x > 0.7 then 3 else if n.x < -0.7 then 4 else 5
	-- outward normal of edge k of ring R (ccw = the ring turns anticlockwise)
	fn ringN R k ccw = (local a = R[k], b = R[(mod k R.count) as integer + 1], u = normalize [b.x - a.x, b.y - a.y, 0]; if ccw then [u.y, -u.x, 0] else [-u.y, u.x, 0])
	-- point of ring R at edge k, fraction tf, pushed out by o (mitred at the corners)
	fn ringOut R k tf o ccw =
	(
		local n = R.count, a = R[k], b = R[(mod k n) as integer + 1], p, nk, np, nb, sc
		p = a + (b - a) * tf; p = [p.x, p.y, 0]
		nk = ringN R k ccw
		if tf < 0.0001 then
		(
			np = ringN R ((mod (k - 2 + n) n) as integer + 1) ccw
			nb = nk + np
			if (length nb) < 0.01 then nb = nk else nb = normalize nb
			sc = 1.0 / (amax #(0.35, dot nb nk))
			p + nb * (o * sc)
		)
		else p + nk * o
	)
	-- edge and fraction of the point at perimeter fraction u of R
	fn ringAt R u =
	(
		local n = R.count, P = 0.0, i, L = #(), acc = 0.0, d, k = 1, tf = 0.0
		for i = 1 to n do (d = distance [R[i].x, R[i].y, 0] [R[(mod i n) as integer + 1].x, R[(mod i n) as integer + 1].y, 0]; append L d; P += d)
		d = u * P
		k = n; tf = 0.9999
		for i = 1 to n do (if acc + L[i] >= d then (k = i; tf = if L[i] > 1e-6 then (d - acc) / L[i] else 0.0; exit); acc += L[i])
		#(k, amin #(0.9999, tf))
	)
	-- exposed steel structure as ONE frame: columns run from node to node of every floor (they lean and turn with
	-- the floors), a ring beam goes round every floor, the braces join real nodes, struts tie it to the slabs.
	-- It stands out beyond the furthest thing on the facades (balconies, screen, facets, floating slabs, frame).
	fn braceAll =
	(
		local o, ext = 0.3, Rb, nb, ccw, i, k, j, n, run, runs = #(), defs = #(), Lr, kc, nodes, lv = #(), R, z, f, P, q, en, a, b, m, d, cnt, uu = 0.0, Ptot = 0.0, seg = #(), kk, pairs, cR = 0.16, bR = 0.12, ok2
		if not bBrace then return false
		if bBalcony > 1 then ext = amax #(ext, bBalDepth)
		if bScreen then ext = amax #(ext, bScreenOut + 0.25)
		if bFacet then ext = amax #(ext, bFacetD + 0.2)
		if bFloatSlab > 1 then ext = amax #(ext, bFloatOut)
		if bFrameOn then ext = amax #(ext, bFrameD)
		o = amax #(bBraceOut, ext + 0.4)
		if o > bBraceOut + 0.01 then warn ("Steel structure stands " + (formattedPrint o format:".1f") + " m out (clear of balconies / screen / frame)")
		-- the nodes, set on a typical floor: every real corner + equal steps (~ column spacing) between corners
		Rb = gPlans[amin #(2, gNF)][1][1]; nb = Rb.count; ccw = (polyArea2 Rb) > 0
		for i = 1 to nb do (d = distance [Rb[i].x, Rb[i].y, 0] [Rb[(mod i nb) as integer + 1].x, Rb[(mod i nb) as integer + 1].y, 0]; append seg d; Ptot += d)
		local corner = #()
		for i = 1 to nb do append corner ((dot (ringN Rb ((mod (i - 2 + nb) nb) as integer + 1) ccw) (ringN Rb i ccw)) < 0.906)
		local firstC = findItem corner true
		if firstC == 0 then (firstC = 1; corner[1] = true)
		-- walk the ring from the first corner, run by run
		i = firstC; cnt = 0
		while cnt < nb do
		(
			-- one run: from corner i over the edges up to the next corner
			run = #(); Lr = 0.0; k = i
			do (append run k; Lr += seg[k]; k = (mod k nb) as integer + 1; cnt += 1) while cnt < nb and not corner[k]
			n = amax #(1, (Lr / (amax #(2.0, bBraceW)) + 0.5) as integer)
			for j = 0 to n - 1 do
			(
				d = Lr * j / n
				-- edge of the run holding distance d
				local acc = 0.0, eV = run[run.count], tf = 0.9999, rr
				for rr in run do (if d >= acc - 1e-6 and d <= acc + seg[rr] + 1e-6 then (eV = rr; tf = if seg[rr] > 1e-6 then (d - acc) / seg[rr] else 0.0; exit); acc += seg[rr])
				-- perimeter fraction (for floors with another number of points)
				local up = 0.0
				for rr = 1 to eV - 1 do up += seg[rr]
				up = (up + tf * seg[eV]) / Ptot
				append defs #(eV, (if j == 0 then 0.0 else amin #(0.9999, tf)), up, sideCode (ringN Rb eV ccw))
			)
			i = k
		)
		-- the levels: ground, then the slab of every floor from the first floor up, then the roof
		append lv #(0.0, gPlans[1][1][1])
		for f = 2 to gNF + 1 do append lv #((if f <= gNF then levelOf f else (levelOf gNF) + (heightOf gNF)) + bSlabT * 0.5, gPlans[amin #(f, gNF)][1][1])
		nodes = #()
		for k = 1 to lv.count do
		(
			R = lv[k][2]; z = lv[k][1]; P = #(); ccw = (polyArea2 R) > 0
			for q in defs do
			(
				local kt = if R.count == nb then #(q[1], q[2]) else ringAt R q[3]
				append P ((ringOut R kt[1] kt[2] o ccw) + [0, 0, z])
			)
			append nodes P
			-- ring beam (on the chosen facades) and struts to the slab edge
			if k > 1 then
			(
				local ringO = #(), ii
				for ii = 1 to R.count do append ringO ((ringOut R ii 0.0 o ccw) + [0, 0, z])
				for ii = 1 to R.count do if sideOn bBraceSides #(0, 0, 0, 0, sideCode (ringN R ii ccw)) then rod 3 ringO[ii] ringO[(mod ii R.count) as integer + 1] bR
				for j = 1 to defs.count where sideOn bBraceSides #(0, 0, 0, 0, defs[j][4]) do
				(
					local kt2 = if R.count == nb then #(defs[j][1], defs[j][2]) else ringAt R defs[j][3]
					rod 3 ((ringOut R kt2[1] kt2[2] 0.0 ccw) + [0, 0, z]) P[j] 0.06
				)
			)
		)
		-- columns from node to node, floor by floor (one line through the whole height)
		for k = 1 to lv.count - 1 do for j = 1 to defs.count where sideOn bBraceSides #(0, 0, 0, 0, defs[j][4]) do
		(
			rod 3 nodes[k][j] nodes[k + 1][j] cR
			if k == 1 then ebox 3 #(nodes[1][j] - [0.3, 0.3, 0], [1, 0, 0], [0, 1, 0]) 0 0.6 0.0 0.06 0 0.6
		)
		-- braces between neighbouring nodes of the same facade side
		m = defs.count
		for k = 2 to lv.count - 1 do for j = 1 to m do
		(
			a = j; b = (mod j m) as integer + 1
			ok2 = (sideOn bBraceSides #(0, 0, 0, 0, defs[a][4])) and defs[a][4] == defs[b][4] and m > 1
			if ok2 then case bBraceType of
			(
				1:
				(
					-- X over two floors
					if (mod k 2) == 0 then
					(
						kk = amin #(k + 2, lv.count)
						rod 3 nodes[k][a] nodes[kk][b] 0.07
						rod 3 nodes[k][b] nodes[kk][a] 0.07
					)
				)
				2:
				(
					-- chevron: both lower nodes up to the middle of the beam above
					q = (nodes[k + 1][a] + nodes[k + 1][b]) / 2.0
					rod 3 nodes[k][a] q 0.07
					rod 3 nodes[k][b] q 0.07
				)
			)
		)
	)
	-- roof masts at the corners of the top floor, with cables down to the roof (high-tech)
	fn braceMasts rings z =
	(
		local r1 = rings[1], p, x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9, cx, cy, h, c, cs = #()
		if not bBrace or not bBraceMast then return false
		for p in r1 do (x0 = amin #(x0, p.x); x1 = amax #(x1, p.x); y0 = amin #(y0, p.y); y1 = amax #(y1, p.y))
		cx = (x0 + x1) / 2.0; cy = (y0 + y1) / 2.0
		h = amax #(4.0, amin #(14.0, (x1 - x0 + y1 - y0) * 0.15))
		for p in #([x0 + 0.8, y0 + 0.8, 0], [x1 - 0.8, y0 + 0.8, 0], [x1 - 0.8, y1 - 0.8, 0], [x0 + 0.8, y1 - 0.8, 0]) do if inFoot rings p.x p.y then append cs p
		for c in cs where not (occHit #(c.x - 0.4, c.y - 0.4, c.x + 0.4, c.y + 0.4) m:0.2) do
		(
			prism 3 c 0.2 z (z + h) 8
			rod 3 (c + [0, 0, z + h]) [c.x + (cx - c.x) * 0.45, c.y, z + 0.3] 0.025
			rod 3 (c + [0, 0, z + h]) [c.x, c.y + (cy - c.y) * 0.45, z + 0.3] 0.025
			rod 3 (c + [0, 0, z + h]) [c.x + (cx - c.x) * 0.9, c.y + (cy - c.y) * 0.9, z + 0.3] 0.025
		)
	)
	/* ================= for other tools (ITQ Interior) ================= */
	-- the plan rings (meters, object space), the level and the height of floor f, as built (single mass)
	/* ================= floating slabs and faceted cladding ================= */
	-- repeatable 0..1 number from three values (same input -> same number, so shared corners get the same fold)
	fn hsh a b c =
	(
		local v = (sin (a * 127.1 + b * 311.7 + c * 74.7 + bSeed * 17.3)) * 43758.5453
		v - (floor v)
	)
	-- outline of the floating slab of floor f (f = gNF + 1: the roof)
	fn floatRing rings f =
	(
		local base = rings[1], d = amax #(0.2, bFloatOut), R, out = #(), i, j, k, n, p, a, b, cx = 0.0, cy = 0.0, ang, sx, sy, md = bFloatSlab, per = 0.0, L = 0.0, ln, kk
		-- a courtyard ring cannot turn: the drifting slab becomes an even one
		if rings.count > 1 and md == 4 then md = 2
		R = insetRing base rings (-d)
		case md of
		(
			3:
			(
				-- shifting: every floor pushes its slab further out on one side, turning round the building floor by floor
				k = ((mod (f - 2) 4) as integer)
				sx = if k == 0 then (0.6) else if k == 2 then (-0.6) else (0.0)
				sy = if k == 1 then (0.6) else if k == 3 then (-0.6) else (0.0)
				out = shiftPts R 1.0 (sx * d) (sy * d)
			)
			4:
			(
				-- drifting: each slab turned and slid a little (repeatable with the seed)
				for p in base do (cx += p.x; cy += p.y)
				cx /= base.count; cy /= base.count
				ang = ((hsh f 1.0 2.0) - 0.5) * 2.0 * (amax #(3.0, bDecRot * 0.6))
				sx = ((hsh f 3.0 4.0) - 0.5) * d * 0.8; sy = ((hsh f 5.0 6.0) - 0.5) * d * 0.8
				for p in R do (a = p.x - cx; b = p.y - cy; append out [cx + a * (cos ang) - b * (sin ang) + sx, cy + a * (sin ang) + b * (cos ang) + sy, 0])
			)
			5:
			(
				-- waves: the edge comes and goes between a third of the overhang and the whole overhang
				for i = 1 to base.count do (j = if i == base.count then 1 else i + 1; L += distance base[i] base[j])
				for i = 1 to base.count do
				(
					j = if i == base.count then 1 else i + 1
					ln = distance base[i] base[j]
					n = amax #(1, (ln / 0.8) as integer)
					for k = 0 to n - 1 do
					(
						kk = (k as float) / n
						a = base[i] + (base[j] - base[i]) * kk
						b = R[i] + (R[j] - R[i]) * kk
						append out (a + (b - a) * (0.35 + 0.65 * (0.5 + 0.5 * (sin ((per + ln * kk) / (amax #(1.0, L)) * 360.0 * (amax #(1, bOrgWaves)) + f * 40.0)))))
					)
					per += ln
				)
			)
			default: out = R
		)
		out
	)
	-- how far from c, in the direction of angle a, the ring's outline is (its farthest crossing; 0 if none)
	fn ringReach ring c a =
	(
		local dv = [cos a, sin a, 0], best = 0.0, i, j, p, q, ev, den, t, u
		for i = 1 to ring.count do
		(
			j = if i == ring.count then 1 else i + 1
			p = ring[i]; q = ring[j]; ev = q - p
			den = dv.x * ev.y - dv.y * ev.x
			if (abs den) > 1e-9 then
			(
				t = ((p.x - c.x) * ev.y - (p.y - c.y) * ev.x) / den
				u = ((p.x - c.x) * dv.y - (p.y - c.y) * dv.x) / den
				if t > 0.0 and u >= -1e-6 and u <= 1.0 + 1e-6 then best = amax #(best, t)
			)
		)
		best
	)
	-- the helix: the slab out past the facade climbs round the building, one floor a turn (a spiral ribbon from floor
	-- f at y0 to the next at y1), its start at the same side on every floor so the turns join
	fn helixRib rings y0 y1 mid =
	(
		local base = rings[1], d = amax #(0.3, bFloatOut), c = [0, 0, 0], p, n = 96, k, a, ri, ro, inn = #(), out = #(), z, t = bSlabT, k1, nrm, qA, qB, qC, qD
		for p in base do c += p
		c /= base.count; c.z = 0.0
		for k = 0 to n do
		(
			a = -90.0 + 360.0 * k / n
			ri = ringReach base c a
			if ri < 0.1 then return false
			-- 5 cm into the facade (no gap), d out of it
			z = y0 + (y1 - y0) * k / n
			append inn (c + [(ri - 0.05) * (cos a), (ri - 0.05) * (sin a), z])
			append out (c + [(ri + d) * (cos a), (ri + d) * (sin a), z])
		)
		for k = 1 to n do
		(
			k1 = k + 1
			qA = inn[k]; qB = out[k]; qC = out[k1]; qD = inn[k1]
			nrm = normalize (cross (qC - qA) (qB - qA)); if nrm.z < 0 then nrm = -nrm
			addQuad qA qB qC qD [0, k, 0] [1, k, 0] [1, k1, 0] [0, k1, 0] mid nrm
			addQuad (qA - [0, 0, t]) (qB - [0, 0, t]) (qC - [0, 0, t]) (qD - [0, 0, t]) [0, k, 0] [1, k, 0] [1, k1, 0] [0, k1, 0] mid (-nrm)
			-- the outer edge of the ribbon
			nrm = (qB + qC) / 2.0 - c; nrm.z = 0.0; nrm = normalize nrm
			addQuad qB qC (qC - [0, 0, t]) (qB - [0, 0, t]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid nrm
		)
		true
	)
	-- the floating slab: 2 mm inside the real slab (no flicker where they overlap); railing only where it is out of the floor
	fn floatSlab rings f y mid =
	(
		local R = floatRing rings f, pcs, eg, t, t0, t1, ln, st, inside, q, k
		if R.count < 3 then return false
		pcs = if rings.count > 1 then #(bridgeHole R rings[2]) else #(R)
		slab pcs #(R) (y + 0.002) (bSlabT - 0.004) mid
		if bFloatRail and f <= gNF then for eg in (edgesOf #(R)) do
		(
			ln = eg[4]; st = amax #(1, (ln / 0.4) as integer); t0 = -1.0
			for k = 0 to st do
			(
				t = ln * k / st
				q = ept eg t 0 (-0.35)
				inside = inFoot rings q.x q.y
				if not inside and t0 < 0 then t0 = t
				if (inside or k == st) and t0 >= 0 then
				(
					t1 = if inside then amax #(t0, t - ln / st) else t
					if t1 - t0 > 0.6 then railRun eg t0 t1 (y + bSlabT) 0 vRail 1.1
					t0 = -1.0
				)
			)
		)
	)
	-- one facet, seen from both sides
	fn facetTri a b c mid nrm =
	(
		addTri a b c [a.x + a.y, a.z, 0] [b.x + b.y, b.z, 0] [c.x + c.y, c.z, 0] mid nrm
		addTri a b c [a.x + a.y, a.z, 0] [b.x + b.y, b.z, 0] [c.x + c.y, c.z, 0] mid (-nrm)
	)
	-- faceted cladding of one floor: a grid of points in front of the facade, each pushed out by its own amount and
	-- split into triangles (a folded surface). The points depend on their place only, so floors meet without gaps;
	-- the facade ends fold back to the corner. Some facets are glass (slit windows), the rest metal (ID 5 Accent)
	fn facetFloor edges f y fh =
	(
		local eg, n, m, dt, dz, i, j, G, row, t, z, o, p, a, b, c, d, mid, o0 = 0.15, dep = bFacetD, sz = amax #(0.8, bFacetSz)
		if not bFacet or f < bFacetFrom then return false
		if bScreen and f >= bScreenFrom then warn "Screen and faceted cladding on the same facades: the screen is kept there"
		for eg in edges where not eg[6] and (sideOn bFacetSides eg) and not (bScreen and f >= bScreenFrom and (sideOn bScreenSides eg)) and not (f == 1 and gFront != undefined and eg[1] == gFront[1] and eg[2] == gFront[2]) do
		(
			n = amax #(1, (eg[4] / sz + 0.5) as integer); dt = eg[4] / n
			m = amax #(1, (fh / sz + 0.5) as integer); dz = fh / m
			G = #()
			for i = 0 to n do
			(
				row = #()
				for j = 0 to m do
				(
					t = i * dt; z = y + j * dz
					p = ept eg t 0 0.0
					o = if i == 0 or i == n then o0 else o0 + dep * (hsh ((floor (p.x * 20.0 + 0.5)) / 20.0) ((floor (p.y * 20.0 + 0.5)) / 20.0) ((floor (z * 20.0 + 0.5)) / 20.0))
					append row (ept eg t z o)
				)
				append G row
			)
			for i = 1 to n do for j = 1 to m do
			(
				a = G[i][j]; b = G[i + 1][j]; c = G[i + 1][j + 1]; d = G[i][j + 1]
				mid = if (hsh (i * 1.0) (j * 1.0 + f * 7.0) (eg[1].x + eg[1].y)) * 100.0 < bFacetGlass then 2 else 5
				if (hsh (i * 3.0) (j * 5.0) (f * 1.0 + eg[1].x)) > 0.5 then (facetTri a b c mid eg[3]; facetTri a c d mid eg[3])
				else (facetTri a b d mid eg[3]; facetTri b c d mid eg[3])
			)
		)
	)
	/* ================= organic front, extra entrances, stairs and lifts ================= */
	-- organic ground floor: the curve is cut by a straight piece at the entrance (full entrance width, centred on the
	-- chosen position), so the door, canopy and steps always get a straight wall; gOrgCut = how deep the cut is
	fn orgFlatFront =
	(
		local rings = gPlans[1][1], R = rings[1], eg0, need, w, n, u, dirs = #([0, -1, 0], [0, -1, 0], [0, 1, 0], [1, 0, 0], [-1, 0, 0])
		local cnt = R.count, i, pu, umin = 1e9, umax = -1e9, nmin = 1e9, c, ofr = -1e9, o, k, best, bi, jb, jf, gb, gf, A, B, p, q, nr, okF = false, r2
		eg0 = pickFront (facadeRings (courtRings rings))
		if (eg0 != undefined and eg0[4] >= bEntW + 1.6) or cnt < 6 or bEnt == 5 then return false
		n = mDir (if bEntSide >= 2 and bEntSide <= 5 then dirs[bEntSide] else [0, -1, 0])
		u = [-n.y, n.x, 0]
		for p in R do (pu = dot p u; umin = amin #(umin, pu); umax = amax #(umax, pu); nmin = amin #(nmin, dot p n))
		-- a bigger building gets a wider entrance (never smaller than the width asked for)
		w = amin #((umax - umin) * 0.45, amax #(bEntW, (umax - umin) * 0.08))
		need = w + 1.6
		c = umin + (umax - umin) * bEntPos / 100.0
		c = amax #(umin + need / 2.0, amin #(umax - need / 2.0, c))
		for p in R where (abs ((dot p u) - c)) < need / 2.0 + 0.5 do ofr = amax #(ofr, dot p n)
		if ofr < -1e8 then return false
		for k = 1 to 60 while not okF do
		(
			o = ofr - k * 0.1
			if (ofr - o) > (amax #(1.2, (ofr - nmin) * 0.25)) then exit
			best = 1e9; bi = 0
			for i = 1 to cnt do (p = R[i]; if (dot p n) > o and (abs ((dot p u) - c)) < best then (best = abs ((dot p u) - c); bi = i))
			if bi > 0 then
			(
				jb = bi; gb = 0
				while gb < cnt and (dot R[(mod (jb - 2 + cnt) cnt) as integer + 1] n) > o do (jb = (mod (jb - 2 + cnt) cnt) as integer + 1; gb += 1)
				jf = bi; gf = 0
				while gf < cnt and (dot R[(mod jf cnt) as integer + 1] n) > o do (jf = (mod jf cnt) as integer + 1; gf += 1)
				if gb + gf < cnt - 3 then
				(
					p = R[(mod (jb - 2 + cnt) cnt) as integer + 1]; q = R[jb]
					A = p + (q - p) * ((o - (dot p n)) / ((dot q n) - (dot p n)))
					p = R[jf]; q = R[(mod jf cnt) as integer + 1]
					B = p + (q - p) * (((dot p n) - o) / ((dot p n) - (dot q n)))
					if (amin #(dot A u, dot B u)) <= c - need / 2.0 and (amax #(dot A u, dot B u)) >= c + need / 2.0 then okF = true
				)
			)
		)
		if not okF then (warn "Organic front too curved for a straight entrance: the entrance was kept small"; return false)
		nr = #([A.x, A.y, 0], [B.x, B.y, 0]); i = (mod jf cnt) as integer + 1
		while i != jb do (append nr R[i]; i = (mod i cnt) as integer + 1)
		r2 = deepCopy rings; r2[1] = nr
		gPlans[1][1] = r2
		gPlans[1][2] = if r2.count > 1 then #(bridgeHole nr r2[2]) else #(nr)
		gOrgCut = ofr - o; gOrgW = w
		true
	)
	-- extra entrances from the list (bXEnt): each on the best facade of its side, never on the main entrance
	fn xEntList =
	(
		local out = #(), it, f, a, b, c, d
		for it in (filterString bXEnt ";") do
		(
			f = filterString it ","
			if f.count >= 4 then
			(
				a = f[1] as integer; b = f[2] as float; c = f[3] as float; d = f[4] as integer
				if a != undefined and b != undefined and c != undefined and d != undefined then append out #(a, b, c, d)
			)
		)
		out
	)
	fn xEntSetup =
	(
		local L = xEntList(), it, eds, want, eg, best, sc, res, w, c, t0, t1, clash, x, dirs = #([0, -1, 0], [0, 1, 0], [1, 0, 0], [-1, 0, 0]), nm = #("front", "back", "right", "left"), sd, k2, hd
		gXE = #()
		-- the doors of the other houses (twin villa / townhouses): the same entrance as the main one, mirrored
		for k2 = 1 to (houseN()) - 1 do (hd = houseDoor k2; append gXE #(gFront, hd[1], hd[2], 5))
		if L.count == 0 then return false
		eds = edgesNoHole (facadeRings (courtRings gPlans[1][1]))
		for it in L do
		(
			sd = amax #(1, amin #(4, it[1])); w = amax #(0.9, it[3]); want = mDir dirs[sd]; best = -1e9; res = undefined
			for eg in eds where eg[4] >= w + 0.8 and (dot eg[3] want) > 0.5 do (sc = (dot eg[3] want) * 100.0 + eg[4] * 0.01; if sc > best then (best = sc; res = eg))
			if res == undefined then (warn ("Extra entrance (" + nm[sd] + "): no straight facade wide enough"); continue)
			c = amax #(w / 2.0 + 0.4, amin #(res[4] - w / 2.0 - 0.4, res[4] * it[2] / 100.0))
			t0 = c - w / 2.0; t1 = c + w / 2.0
			if (isFront res) and gEnt != 5 and t1 > gEntT0 - 1.5 and t0 < gEntT1 + 1.5 then
			(
				if gEntT1 + 1.5 + w + 0.4 <= res[4] then (t0 = gEntT1 + 1.5; t1 = t0 + w)
				else if gEntT0 - 1.5 - w >= 0.4 then (t1 = gEntT0 - 1.5; t0 = t1 - w)
				else (warn "Extra entrance on the front left out: no room beside the main entrance"; continue)
				warn "Extra entrance moved beside the main entrance"
			)
			clash = false
			for x in gXE where x[1][1] == res[1] and x[1][2] == res[2] and t1 > x[2] - 0.6 and t0 < x[3] + 0.6 do clash = true
			if clash then (warn ("Two extra entrances at the same place (" + nm[sd] + "): one left out"); continue)
			append gXE #(res, t0, t1, amax #(1, amin #(4, it[4])))
		)
	)
	-- size of the stair block and of the whole core (stairs + lifts): #(Ls, Ws, Lc, Wc, n riser of the tallest floor)
	-- the space between two flights side by side: the open well, else the wall (0.15)
	fn stGap = if bStDiv == 2 then bStGap else 0.15
	-- the kind of stair built (a spiral when no other fits: a building never stands without its stairs)
	fn stKind = if gStOv > 0 then gStOv else bStIn
	fn coreDims =
	(
		local h = 0.0, f, n, n1, w = bStW, go = bGoing, Ls = 0.0, Ws = 0.0, tw = 0.15, nl = if gNF >= 3 then amax #(0, bLifts) else 0, Lc, Wc
		for f = 1 to gNF - 1 do h = amax #(h, heightOf f)
		n = risersOf h; n1 = n / 2
		case (stKind()) of
		(
			2: (Ls = 2.0 * w + n1 * go; Ws = 2.0 * w + (stGap()))
			3: (Ls = 2.0 * w + n1 * go; Ws = Ls)
			4: (Ls = 2.0 * w + n * go; Ws = 2.0 * w + (stGap()))
			5: (Ls = 2.0 * (w + 0.25); Ws = Ls)
			6: (Ls = 2.0 * w + n * go; Ws = 2.0 * w + (stGap()))
			default: (Ls = 0.0; Ws = 0.0)
		)
		Lc = (if Ls > 0 then Ls + 2.0 * tw else 0.0) + nl * (2.0 + tw) + (if nl > 0 then tw else 0.0)
		Wc = amax #((if Ls > 0 then Ws + 2.0 * tw else 0.0), (if nl > 0 then 2.2 + 2.0 * tw else 0.0))
		#(Ls, Ws, Lc, Wc, nl)
	)
	fn cmpZ a b = if a.z < b.z then -1 else if a.z > b.z then 1 else 0
	-- the place of the core (ex x ey) nearest to tx, ty that every floor holds with 0.3 m around it
	fn coreSpot ex ey tx ty avoid:undefined adist:0.0 =
	(
		local vm, gx, gy, f, x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9, p, st, cands = #(), x, y, c, okC, res = undefined
		for p in gPlans[1][1][1] do (x0 = amin #(x0, p.x); y0 = amin #(y0, p.y); x1 = amax #(x1, p.x); y1 = amax #(y1, p.y))
		st = amax #(0.5, (amax #(x1 - x0, y1 - y0)) / 25.0)
		x = x0 + ex / 2.0 + 0.3
		while x <= x1 - ex / 2.0 - 0.3 + 0.001 do
		(
			y = y0 + ey / 2.0 + 0.3
			while y <= y1 - ey / 2.0 - 0.3 + 0.001 do (append cands [x, y, (x - tx) * (x - tx) + (y - ty) * (y - ty)]; y += st)
			x += st
		)
		qsort cands cmpZ
		for c in cands while res == undefined do
		(
			okC = true
			-- the lobby behind the entrance stays free (the door never opens onto the stairs)
			-- (measured from the nearest edge of the core to the door)
			if avoid != undefined and (sqrt ((amax #(0.0, (abs (avoid.x - c.x)) - ex / 2.0)) ^ 2 + (amax #(0.0, (abs (avoid.y - c.y)) - ey / 2.0)) ^ 2)) < adist then okC = false
			-- nor inside a carved void of the form (the stairs run through every floor)
			if okC then for vm in gMs do if okC and vm[10] == 4 then for gx = -1 to 1 do for gy = -1 to 1 do if okC and (inFoot #(vm[1]) (c.x + gx * ex / 2.0) (c.y + gy * ey / 2.0)) then okC = false
			for f = gNF to 1 by -1 while okC do if not (boxIn gPlans[f][1] (c.x - ex / 2.0 - 0.3) (c.y - ey / 2.0 - 0.3) (c.x + ex / 2.0 + 0.3) (c.y + ey / 2.0 + 0.3)) then okC = false
			if okC then res = c
		)
		res
	)
	-- core: frame #(corner, u, v, Ls, Ws, Lc, Wc, lifts) + its rectangle (the hole in the slabs)
	-- a core rectangle #(x0, y0, x1, y1) stands inside the plan of every floor (all four corners)
	fn coreFits r =
	(
		local f, ok2 = true, q
		for f = 1 to gNF do if gPlans[f] != undefined then
			for q in #([r[1], r[2]], [r[3], r[2]], [r[3], r[4]], [r[1], r[4]]) do if ok2 and not (inFoot gPlans[f][1] q.x q.y) then ok2 = false
		ok2
	)
	fn coreSetup =
	(
		local d, along, ex, ey, x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9, p, tx, ty, c = undefined, k, nH, hw, tj, j, sh, gc, gr
		gCore = undefined; gCoreR = undefined; gStOv = 0; gCoreAll = #()
		if gNF < 2 then return false
		d = coreDims()
		if d[3] < 0.5 then return false
		for p in gPlans[1][1][1] do (x0 = amin #(x0, p.x); y0 = amin #(y0, p.y); x1 = amax #(x1, p.x); y1 = amax #(y1, p.y))
		tx = (x0 + x1) / 2.0; ty = (y0 + y1) / 2.0
		case bStPos of
		(
			2: ty = y1
			3: tx = x0
			4: tx = x1
			5: ty = y0
			6:
			(
				-- auto: the corner of the plan farthest from the entrance (a quiet corner, not the middle)
				local bst = -1.0, cn, ep = if gEntPt != undefined then gEntPt else [(x0 + x1) / 2.0, y0, 0]
				for cn in #([x0, y0, 0], [x1, y0, 0], [x0, y1, 0], [x1, y1, 0]) do if (distance cn [ep.x, ep.y, 0]) > bst then (bst = distance cn [ep.x, ep.y, 0]; tx = cn.x; ty = cn.y)
			)
			7: (tx = x0; ty = y1)
			8: (tx = x1; ty = y1)
			9: (tx = x0; ty = y0)
			10: (tx = x1; ty = y0)
			11: (tx = x0 + (x1 - x0) * bStX / 100.0; ty = y0 + (y1 - y0) * bStY / 100.0)
		)
		along = (x1 - x0) >= (y1 - y0)
		if bStTurn then along = not along
		for k = 1 to 2 while c == undefined do
		(
			if k == 2 then along = not along
			ex = if along then d[3] else d[4]; ey = if along then d[4] else d[3]
			c = coreSpot ex ey tx ty avoid:gEntPt adist:bStLobby
			if c == undefined and gEntPt != undefined then (c = coreSpot ex ey tx ty; if c != undefined then warn "The stair core stands near the entrance (no other place for it)")
		)
		if c == undefined and d[5] > 0 and d[1] > 0 then
		(
			-- no room for stairs + lifts together: the stairs alone
			warn "No room for the lifts beside the stairs on every floor: lifts left out"
			d[3] = d[1] + 0.3; d[4] = d[2] + 0.3; d[5] = 0
			ex = if along then d[3] else d[4]; ey = if along then d[4] else d[3]
			c = coreSpot ex ey tx ty
		)
		if c == undefined and (stKind()) != 5 then
		(
			-- still no room: a spiral stair (the smallest) without lifts, so the building keeps its stairs
			gStOv = 5; d = coreDims(); d[5] = 0
			d[3] = d[1] + 0.3; d[4] = d[2] + 0.3
			ex = d[3]; ey = d[4]
			c = coreSpot ex ey tx ty
			if c != undefined then warn "Small floors: a spiral stair takes the place of the stair core"
		)
		if c == undefined then (gStOv = 0; warn "No room for the stair core on every floor (floors too small / turned): left out"; return false)
		gCore = #([c.x - ex / 2.0, c.y - ey / 2.0, 0], (if along then [1, 0, 0] else [0, 1, 0]), (if along then [0, 1, 0] else [1, 0, 0]), d[1], d[2], d[3], d[4], d[5])
		gCoreR = #(c.x - ex / 2.0, c.y - ey / 2.0, c.x + ex / 2.0, c.y + ey / 2.0)
		gCoreAll = #(#(gCore, gCoreR))
		-- twin villa / townhouses: every house has its own stairs (the same core, moved into each house)
		nH = houseN()
		if nH > 1 then
		(
			hw = gFront[4] / nH
			tj = dot ([c.x, c.y, 0] - [gFront[1].x, gFront[1].y, 0]) gFront[2]
			j = amax #(0, amin #(nH - 1, (tj / hw) as integer))
			for k = 0 to nH - 1 do if k != j then
			(
				-- moved into house k; it must stand inside the building on every floor (a radical form, a floor that
				-- slides): else it is moved in depth / along the house until it does (never stairs out in the air)
				-- (mirrored about each party wall: house k is the mirror image of its neighbour, the core too)
				local okC = false, dd2, dt2, tcC = (dot ([c.x, c.y, 0] - [gFront[1].x, gFront[1].y, 0]) gFront[2]), uC, sh0
				uC = tcC - j * hw
				if (mod (abs (k - j)) 2) > 0.5 then uC = hw - uC
				sh0 = gFront[2] * (k * hw + uC - tcC)
				for dd2 in #(0.0, -1.0, 1.0, -2.0, 2.0, -3.0, 3.0, -4.0, 4.0, -6.0, 6.0, -8.0, 8.0) do for dt2 in #(0.0, -1.0, 1.0, -2.0, 2.0) do if not okC then
				(
					sh = sh0 + gFront[3] * dd2 + gFront[2] * dt2; sh.z = 0.0
					gr = #(gCoreR[1] + sh.x, gCoreR[2] + sh.y, gCoreR[3] + sh.x, gCoreR[4] + sh.y)
					if coreFits gr then
					(
						okC = true
						gc = deepCopy gCore; gc[1] = gc[1] + sh
						append gCoreAll #(gc, gr)
					)
				)
			)
		)
		true
	)
	-- slab pieces with the hole of the core cut out (the piece holding the core)
	fn coreHole pcs =
	(
		local r, h, i, out, ca, all
		if gCoreR == undefined then return pcs
		all = if gCoreAll.count > 0 then gCoreAll else #(#(gCore, gCoreR))
		out = deepCopy pcs
		for ca in all do
		(
			r = ca[2]
			h = #([r[1], r[2], 0], [r[3], r[2], 0], [r[3], r[4], 0], [r[1], r[4], 0])
			for i = 1 to out.count do if inFoot #(out[i]) ((r[1] + r[3]) / 2.0) ((r[2] + r[4]) / 2.0) then (try (out[i] = bridgeHole out[i] h) catch ())
		)
		out
	)
	-- a stair handrail from p0 to p1 (points on the line of the treads), h high; kind 1 metal tube on posts,
	-- 2 glass panels, 3 wooden balusters, 4 solid (a wall up to the rail)
	fn stRail p0 p1 h kind =
	(
		local L = distance [p0.x, p0.y, 0] [p1.x, p1.y, 0], k, i, p, nr, a0, a1, b0, b1, up = [0, 0, 1]
		if L < 0.05 then return false
		nr = normalize (cross (p1 - p0) up)
		case kind of
		(
			2:
			(
				a0 = p0 + [0, 0, 0.1]; a1 = p1 + [0, 0, 0.1]; b0 = p0 + [0, 0, h - 0.06]; b1 = p1 + [0, 0, h - 0.06]
				addQuad (a0 + nr * 0.008) (a1 + nr * 0.008) (b1 + nr * 0.008) (b0 + nr * 0.008) [0, 0, 0] [L, 0, 0] [L, h, 0] [0, h, 0] 2 nr
				addQuad (a0 - nr * 0.008) (a1 - nr * 0.008) (b1 - nr * 0.008) (b0 - nr * 0.008) [0, 0, 0] [L, 0, 0] [L, h, 0] [0, h, 0] 2 (-nr)
				k = amax #(1, (L / 1.2 + 0.5) as integer)
				for i = 0 to k do (p = p0 + (p1 - p0) * (i / (k as float)); prism 3 [p.x, p.y, 0] 0.02 p.z (p.z + h) 6)
				rod 3 (p0 + [0, 0, h]) (p1 + [0, 0, h]) 0.025
			)
			3:
			(
				k = amax #(2, (L / 0.13) as integer)
				for i = 0 to k do (p = p0 + (p1 - p0) * (i / (k as float)); prism 12 [p.x, p.y, 0] 0.018 p.z (p.z + h) 6)
				rod 12 (p0 + [0, 0, h]) (p1 + [0, 0, h]) 0.035
			)
			4:
			(
				a0 = p0 - nr * 0.06; a1 = p1 - nr * 0.06; b0 = p0 + nr * 0.06; b1 = p1 + nr * 0.06
				addQuad a0 a1 (a1 + up * h) (a0 + up * h) [0, 0, 0] [L, 0, 0] [L, h, 0] [0, h, 0] 1 (-nr)
				addQuad b0 b1 (b1 + up * h) (b0 + up * h) [0, 0, 0] [L, 0, 0] [L, h, 0] [0, h, 0] 1 nr
				addQuad (a0 + up * h) (a1 + up * h) (b1 + up * h) (b0 + up * h) [0, 0, 0] [L, 0, 0] [L, 0.12, 0] [0, 0.12, 0] 1 up
				addQuad a0 b0 (b0 + up * h) (a0 + up * h) [0, 0, 0] [0.12, 0, 0] [0.12, h, 0] [0, h, 0] 1 (normalize (p0 - p1))
				addQuad a1 b1 (b1 + up * h) (a1 + up * h) [0, 0, 0] [0.12, 0, 0] [0.12, h, 0] [0, h, 0] 1 (normalize (p1 - p0))
			)
			default:
			(
				rail2 3 p0 p1 h
				rod 3 (p0 + [0, 0, h * 0.5]) (p1 + [0, 0, h * 0.5]) 0.012
			)
		)
		true
	)
	-- the low wall between two flights: its top follows the line of the flight (za at ta, zb at tb) and carries the
	-- handrail (0.9 m over that line); solid rail: the wall itself rises to 0.9 m
	fn stDivWall ce ta tb za zb o0 o1 zBot =
	(
		if bStRail == 4 then slopeBox 1 ce ta tb (za + 0.9) (zb + 0.9) o0 o1 zBot
		else
		(
			slopeBox 1 ce ta tb (za + 0.15) (zb + 0.15) o0 o1 zBot
			stRail (ept ce ta (za + 0.15) ((o0 + o1) / 2.0)) (ept ce tb (zb + 0.15) ((o0 + o1) / 2.0)) 0.75 bStRail
		)
	)
	-- one tread: solid (stepped slab under it) or thin (floating / steel)
	fn treadBox mid ce t0 t1 o0 o1 zt rise thin =
		if thin then ebox mid ce t0 t1 (zt - 0.05) zt o0 o1 else ebox mid ce t0 t1 (zt - rise - 0.18) zt o0 o1
	-- U stair (two flights and a half landing) from z to z + h; landing at the floor on the t = 0 end
	fn uStair mid ce z h w go thin midWall gap:0.15 =
	(
		local n = risersOf h, n1, rise, i, zm, oB0 = w + gap, oB1 = 2.0 * w + gap, tF, lt = if thin then 0.08 else bSlabT, z1a, z1b, z2a, z2b
		n1 = n / 2; rise = h / n
		ebox mid ce 0 w (z - lt) z 0 oB1
		for i = 1 to n1 do treadBox mid ce (w + (i - 1) * go) (w + i * go) 0 w (z + i * rise) rise thin
		tF = w + n1 * go; zm = z + n1 * rise
		ebox mid ce tF (tF + w) (zm - lt) zm 0 oB1
		for i = 1 to n1 do treadBox mid ce (tF - i * go) (tF - (i - 1) * go) oB0 oB1 (zm + i * rise) rise thin
		-- between the flights (the stairs of the core): low wall + rail, open well with a rail on both flights that
		-- turns round the end of the well at the half landing, or a full wall
		if midWall != undefined then
		(
			z1a = z + rise * 0.5; z1b = zm + rise * 0.5; z2a = zm + rise * 0.5; z2b = z + h + rise * 0.5
			case bStDiv of
			(
				3: ebox midWall ce w tF z (z + h) w oB0
				2:
				(
					stRail (ept ce w z1a (w - 0.05)) (ept ce tF z1b (w - 0.05)) 0.9 bStRail
					stRail (ept ce tF z2a (oB0 + 0.05)) (ept ce w z2b (oB0 + 0.05)) 0.9 bStRail
					stRail (ept ce (tF + 0.05) zm (w - 0.05)) (ept ce (tF + 0.05) zm (oB0 + 0.05)) 1.0 bStRail
				)
				default:
				(
					stDivWall ce w tF z1a z1b w oB0 (z - lt)
					stRail (ept ce tF z2a (oB0 + 0.05)) (ept ce w z2b (oB0 + 0.05)) 0.9 bStRail
				)
			)
		)
		#(tF, zm, n1, rise)
	)
	-- L stair around an open well (square S): odd floors use the t = 0 / far sides, even floors the other two
	fn lStair mid ce z h w go odd S =
	(
		local n = risersOf h, n1, rise, i, zm, ce2
		n1 = n / 2; rise = h / n; zm = z + n1 * rise
		-- a lower floor: fewer risers, the same square (a slightly longer going)
		go = (S - 2.0 * w) / n1
		if odd then
		(
			ebox mid ce 0 w (z - bSlabT) z 0 w
			for i = 1 to n1 do treadBox mid ce (w + (i - 1) * go) (w + i * go) 0 w (z + i * rise) rise false
			ebox mid ce (S - w) S (zm - 0.2) zm 0 w
			for i = 1 to n1 do treadBox mid #(ce[1] + ce[2] * S, -ce[3], ce[2]) (-(w + i * go)) (-(w + (i - 1) * go)) (-w) 0 (zm + i * rise) rise false
			-- the rails on the side of the well (0.9 m over the flights)
			stRail (ept ce w (z + rise * 0.5) (w - 0.05)) (ept ce (S - w) (zm + rise * 0.5) (w - 0.05)) 0.9 bStRail
			ce2 = #(ce[1] + ce[2] * S, -ce[3], ce[2])
			stRail (ept ce2 (-w) (zm + rise * 0.5) (-w + 0.05)) (ept ce2 (-(S - w)) (z + h + rise * 0.5) (-w + 0.05)) 0.9 bStRail
		)
		else
		(
			ebox mid ce (S - w) S (z - bSlabT) z (S - w) S
			for i = 1 to n1 do treadBox mid ce (S - w - i * go) (S - w - (i - 1) * go) (S - w) S (z + i * rise) rise false
			ebox mid ce 0 w (zm - 0.2) zm (S - w) S
			for i = 1 to n1 do treadBox mid #(ce[1], ce[3], -ce[2]) (S - w - i * go) (S - w - (i - 1) * go) (-w) 0 (zm + i * rise) rise false
			stRail (ept ce (S - w) (z + rise * 0.5) (S - w + 0.05)) (ept ce w (zm + rise * 0.5) (S - w + 0.05)) 0.9 bStRail
			ce2 = #(ce[1], ce[3], -ce[2])
			stRail (ept ce2 (S - w) (zm + rise * 0.5) (-w + 0.05)) (ept ce2 w (z + h + rise * 0.5) (-w + 0.05)) 0.9 bStRail
		)
	)
	-- straight flight per floor, landings at the floors, lanes alternating (odd floors forward, even floors back)
	fn sStair mid ce z h w go odd L thin gap:0.15 =
	(
		local n = risersOf h even:false, rise = h / n, i, goF = (L - 2.0 * w) / (risersOf h even:false), oA1 = w, oB0 = w + gap, oB1 = 2.0 * w + gap, lt = if thin then 0.08 else bSlabT, p0, p1, oc, ta, tb, oi
		go = goF
		if odd then
		(
			ebox mid ce 0 w (z - lt) z 0 oB1
			for i = 1 to n do treadBox mid ce (w + (i - 1) * go) (w + i * go) 0 oA1 (z + i * rise) rise thin
			oc = w / 2.0; p0 = ept ce (w + go / 2.0) (z + rise - 0.12) oc; p1 = ept ce (w + (n - 0.5) * go) (z + h - 0.12) oc
		)
		else
		(
			ebox mid ce (L - w) L (z - lt) z 0 oB1
			for i = 1 to n do treadBox mid ce (L - w - i * go) (L - w - (i - 1) * go) oB0 oB1 (z + i * rise) rise thin
			oc = oB0 + w / 2.0; p0 = ept ce (L - w - go / 2.0) (z + rise - 0.12) oc; p1 = ept ce (L - w - (n - 0.5) * go) (z + h - 0.12) oc
		)
		-- floating stair: one steel spine under the treads and a glass-like rail on the open side
		if thin then
		(
			rod 3 p0 p1 0.07
			stRail (ept ce (if odd then w else L - w) (z + rise * 0.5) (if odd then 0.05 else oB1 - 0.05)) (ept ce (if odd then w + n * go else L - w - n * go) (z + h + rise * 0.5) (if odd then 0.05 else oB1 - 0.05)) 0.9 bStRail
		)
		-- between the two lanes (this floor's flight beside the void over the flight below): wall / rail
		ta = if odd then w else L - w; tb = if odd then L - w else w
		oi = if odd then w - 0.05 else oB0 + 0.05
		case bStDiv of
		(
			3: ebox 15 ce w (L - w) (z - lt) (z + h) w oB0
			2: stRail (ept ce ta (z + rise * 0.5) oi) (ept ce tb (z + h + rise * 0.5) oi) 0.9 bStRail
			default: stDivWall ce ta tb (z + rise * 0.5) (z + h + rise * 0.5) w oB0 (z - lt)
		)
	)
	fn dirOf ce ang = ce[2] * (cos ang) + ce[3] * (sin ang)
	-- spiral stair around a column at c: a quarter landing at the floor, the treads go round 270 degrees
	fn spiralStair mid ce c z h w top =
	(
		local n = risersOf h even:false, rise = h / n, a = 270.0 / n, i, k, a0, a1, pts, R = w + 0.15, ri = 0.13, p, pPrev = undefined, ang
		pts = #()
		for k = 0 to 6 do append pts (c + (dirOf ce (-45.0 + 90.0 * k / 6.0)) * R)
		append pts (c + (dirOf ce 45.0) * ri); append pts (c + (dirOf ce (-45.0)) * ri)
		planPrism mid pts (z - bSlabT) z
		if not top then
		(
			prism 3 [c.x, c.y, 0] ri z (z + h) 12
			for i = 1 to n do
			(
				a0 = 45.0 + (i - 1) * a; a1 = a0 + a
				pts = #()
				for k = 0 to 3 do append pts (c + (dirOf ce (a0 + (a1 - a0) * k / 3.0)) * R)
				append pts (c + (dirOf ce a1) * ri); append pts (c + (dirOf ce a0) * ri)
				planPrism mid pts (z + i * rise - 0.06) (z + i * rise)
				ang = (a0 + a1) / 2.0
				p = c + (dirOf ce ang) * (R - 0.06) + [0, 0, z + i * rise]
				prism 3 [p.x, p.y, 0] 0.018 p.z (p.z + 0.9) 6
				if pPrev != undefined then rod 3 (pPrev + [0, 0, 0.9]) (p + [0, 0, 0.9]) 0.022
				pPrev = p
			)
		)
	)
	-- a wall of the core (side 1 t = 0, 2 t = L, 3 o = 0, 4 o = W) with an opening a..b up to dz (none when b <= a)
	fn cWall mid ce side L W zb zt a b dz =
	(
		local tw = 0.15, t0, t1, o0, o1
		if side <= 2 then
		(
			t0 = if side == 1 then 0.0 else L - tw; t1 = t0 + tw
			if b <= a then ebox mid ce t0 t1 zb zt 0 W
			else (if a > 0.01 then ebox mid ce t0 t1 zb zt 0 a; if b < W - 0.01 then ebox mid ce t0 t1 zb zt b W; if zt > dz then ebox mid ce t0 t1 dz zt a b)
		)
		else
		(
			o0 = if side == 3 then 0.0 else W - tw; o1 = o0 + tw
			if b <= a then ebox mid ce tw (L - tw) zb zt o0 o1
			else (if a > tw + 0.01 then ebox mid ce tw a zb zt o0 o1; if b < L - tw - 0.01 then ebox mid ce b (L - tw) zb zt o0 o1; if zt > dz then ebox mid ce a b dz zt o0 o1)
		)
	)
	-- the core on every floor: stairs (with their walls) and lift shafts with their doors
	fn coreBuild1 =
	(
		local ce, cs, Ls, Ws, Lc, Wc, nl, tw = 0.15, f, z, h, zb, zt, odd, w = bStW, go = bGoing, Lst, Wl, k, cx, L2, W2, r, sp
		if gCore == undefined then return false
		ce = #(gCore[1], gCore[2], gCore[3]); Ls = gCore[4]; Ws = gCore[5]; Lc = gCore[6]; Wc = gCore[7]; nl = gCore[8]
		cs = #(gCore[1] + gCore[2] * tw + gCore[3] * tw, gCore[2], gCore[3])
		L2 = Ls + 2.0 * tw; W2 = Ws + 2.0 * tw
		for f = 1 to gNF do
		(
			z = (levelOf f) + bSlabT; zb = levelOf f; zt = (levelOf f) + (heightOf f)
			h = if f < gNF then ((levelOf (f + 1)) + bSlabT) - z else 0.0
			odd = (mod f 2) == 1
			if Ls > 0 then
			(
				case (stKind()) of
				(
					2:
					(
						if f < gNF then uStair 6 cs z h w ((Ls - 2.0 * w) / ((risersOf h) / 2)) false 15 gap:(stGap())
						else
						(
							ebox 6 cs 0 w (z - bSlabT) z 0 Ws
							-- the last floor: the rail turns and closes the edge of the hole over the flights
							stRail (ept cs (w + 0.05) z 0.05) (ept cs (w + 0.05) z (w + (stGap()) + 0.05)) 1.0 bStRail
							if bStDiv == 3 then stRail (ept cs w z (w + (stGap()) / 2.0)) (ept cs (Ls - w) z (w + (stGap()) / 2.0)) 1.0 bStRail
						)
						cWall 15 ce 1 L2 W2 zb zt (tw + 0.1) (tw + Ws - 0.1) (z + 2.2)
						cWall 15 ce 2 L2 W2 zb zt 0 0 0; cWall 15 ce 3 L2 W2 zb zt 0 0 0; cWall 15 ce 4 L2 W2 zb zt 0 0 0
					)
					3:
					(
						if f < gNF then lStair 6 cs z h w go odd Ls
						else
						(
							-- the last floor: the landing and the rail closing the hole beside it
							if odd then (ebox 6 cs 0 w (z - bSlabT) z 0 w; stRail (ept cs (w + 0.05) z 0.05) (ept cs (w + 0.05) z w) 1.0 bStRail)
							else (ebox 6 cs (Ls - w) Ls (z - bSlabT) z (Ls - w) Ls; stRail (ept cs (Ls - w - 0.05) z (Ls - w)) (ept cs (Ls - w - 0.05) z (Ls - 0.05)) 1.0 bStRail)
						)
						if odd then (cWall 15 ce 1 L2 W2 zb zt tw (tw + w) (z + 2.2); cWall 15 ce 2 L2 W2 zb zt 0 0 0)
						else (cWall 15 ce 1 L2 W2 zb zt 0 0 0; cWall 15 ce 2 L2 W2 zb zt (tw + Ws - w) (tw + Ws) (z + 2.2))
						cWall 15 ce 3 L2 W2 zb zt 0 0 0; cWall 15 ce 4 L2 W2 zb zt 0 0 0
					)
					5:
					(
						-- open spiral: a rail round the hole in the slab (the landing side stays open)
						spiralStair 6 cs (ept cs (Ls / 2.0) 0 (Ws / 2.0)) z h w (f == gNF)
						if f > 1 then (railRun #(cs[1] + cs[3] * Ws, cs[2], cs[3]) 0 Ls z 0.0 1 1.0; railRun #(cs[1], cs[2], -cs[3]) 0 Ls z 0.0 1 1.0; railRun #(cs[1], cs[3], -cs[2]) 0 Ws z 0.0 1 1.0)
					)
					default:
					(
						-- straight flights (4) and the floating stair (6, open, a rail along the hole)
						if f < gNF then sStair 6 cs z h w go odd Ls ((stKind()) == 6) gap:(stGap())
						else
						(
							-- the last floor: the landing, and a rail that turns and closes the edge of the hole beside it
							if odd then
							(
								ebox 6 cs 0 w (z - bSlabT) z 0 Ws
								stRail (ept cs (w + 0.05) z 0.05) (ept cs (w + 0.05) z (w + (stGap()) + 0.05)) 1.0 bStRail
							)
							else
							(
								ebox 6 cs (Ls - w) Ls (z - bSlabT) z 0 Ws
								stRail (ept cs (Ls - w - 0.05) z (w - 0.05)) (ept cs (Ls - w - 0.05) z (Ws - 0.05)) 1.0 bStRail
							)
						)
						if (stKind()) == 4 then
						(
							if odd then (cWall 15 ce 1 L2 W2 zb zt (tw + 0.1) (tw + Ws - 0.1) (z + 2.2); cWall 15 ce 2 L2 W2 zb zt 0 0 0)
							else (cWall 15 ce 1 L2 W2 zb zt 0 0 0; cWall 15 ce 2 L2 W2 zb zt (tw + 0.1) (tw + Ws - 0.1) (z + 2.2))
							cWall 15 ce 3 L2 W2 zb zt 0 0 0; cWall 15 ce 4 L2 W2 zb zt 0 0 0
						)
						else if f > 1 then (railRun #(cs[1] + cs[3] * Ws, cs[2], cs[3]) w (Ls - w) z 0.0 1 1.0; railRun #(cs[1], cs[2], -cs[3]) w (Ls - w) z 0.0 1 1.0)
					)
				)
			)
			-- open stairs (spiral, floating): the edge of the slab round the hole
			if Ls > 0 and ((stKind()) == 5 or (stKind()) == 6) then for k = 1 to 4 do cWall 6 ce k L2 W2 zb z 0 0 0
			-- lift shafts beside the stairs: walls, a door on every floor
			if nl > 0 then
			(
				Lst = if Ls > 0 then L2 else 0.0; Wl = 2.2 + 2.0 * tw
				local cl = #(ce[1] + ce[2] * Lst, ce[2], ce[3]), Ll = Lc - Lst
				cWall 15 cl 3 Ll Wl zb zt 0 0 0
				cWall 15 cl 4 Ll Wl zb zt 0 0 0
				cWall 15 cl 1 Ll Wl zb zt 0 0 0; cWall 15 cl 2 Ll Wl zb zt 0 0 0
				for k = 1 to nl do
				(
					cx = tw + (k - 1) * (2.0 + tw) + 1.0
					if k > 1 then ebox 15 cl (cx - 1.0 - tw) (cx - 1.0) zb zt tw (Wl - tw)
					-- the door: an opening in the o = 0 wall with closed steel leaves
					ebox 3 cl (cx - 0.5) (cx + 0.5) z (z + 2.1) (-0.04) 0.0
					ebox 3 cl (cx - 0.6) (cx + 0.6) (z + 2.1) (z + 2.2) (-0.05) 0.0
				)
			)
		)
	)
	-- every core (one, or one in each house of a twin villa / townhouses)
	fn coreBuild =
	(
		local ca, c0 = gCore, r0 = gCoreR
		if gCoreAll.count < 2 then return coreBuild1()
		for ca in gCoreAll do (gCore = ca[1]; gCoreR = ca[2]; coreBuild1())
		gCore = c0; gCoreR = r0
		true
	)
	-- panoramic lift: a glass shaft on the outside of the chosen facade, ground to roof
	fn panoLift =
	(
		local dirs = #([-1, 0, 0], [1, 0, 0], [0, 1, 0], [0, -1, 0]), want, eds, eg, best = -1e9, res = undefined, sc, tc, zT, f, z, o0 = 0.35, o1 = 2.35, k, t, a, b
		if bLiftPan < 2 or gNF < 2 then return false
		want = dirs[bLiftPan - 1]
		eds = edgesNoHole (facadeRings (courtRings gPlans[1][1]))
		for eg in eds where eg[4] >= 3.4 and (dot eg[3] want) > 0.5 do (sc = (dot eg[3] want) * 100.0 + eg[4] * 0.01; if sc > best then (best = sc; res = eg))
		if res == undefined then (warn "Panoramic lift: no straight facade of 3.4 m on that side"; return false)
		eg = #(res[1], res[2], res[3], res[4])
		tc = res[4] / 2.0
		if (isFront res) and gEnt != 5 then tc = if gEntT0 > res[4] - gEntT1 then amax #(1.4, gEntT0 / 2.0) else amin #(res[4] - 1.4, (gEntT1 + res[4]) / 2.0)
		if bTwist != 0.0 or bLean != 0.0 or (isDec()) then warn "Panoramic lift stands on the ground floor line (the turned floors above may reach it)"
		if vBalcony > 1 then warn "Panoramic lift: balconies of that facade may touch it"
		a = tc - 1.1; b = tc + 1.1
		zT = (levelOf gNF) + (heightOf gNF) + 1.4
		ebox 6 eg (a - 0.1) (b + 0.1) (-0.05) 0.1 (o0 - 0.1) (o1 + 0.1)
		for t in #(a, b - 0.12) do (ebox 3 eg t (t + 0.12) 0.1 zT o0 (o0 + 0.12); ebox 3 eg t (t + 0.12) 0.1 zT (o1 - 0.12) o1)
		ebox 2 eg (a + 0.12) (b - 0.12) 0.1 (zT - 1.4) (o1 - 0.08) (o1 - 0.06)
		ebox 2 eg a (a + 0.02) 0.1 (zT - 1.4) (o0 + 0.12) (o1 - 0.12)
		ebox 2 eg (b - 0.02) b 0.1 (zT - 1.4) (o0 + 0.12) (o1 - 0.12)
		ebox 3 eg a b (zT - 1.4) zT o0 o1
		for f = 1 to gNF do
		(
			z = (levelOf f) + bSlabT
			ebox 3 eg a b (z - 0.15) z (o1 - 0.12) o1
			ebox 3 eg a (a + 0.12) (z - 0.15) z o0 o1; ebox 3 eg (b - 0.12) b (z - 0.15) z o0 o1
			if f > 1 then ebox 3 eg (tc - 0.6) (tc + 0.6) (z - 0.15) z 0 o0
		)
		-- the cab, waiting on the ground floor
		z = (levelOf 1) + bSlabT
		ebox 3 eg (tc - 0.8) (tc + 0.8) (z - 0.1) z (o0 + 0.2) (o1 - 0.2)
		ebox 3 eg (tc - 0.8) (tc + 0.8) (z + 2.3) (z + 2.4) (o0 + 0.2) (o1 - 0.2)
		ebox 2 eg (tc - 0.8) (tc + 0.8) z (z + 2.3) (o1 - 0.24) (o1 - 0.22)
	)
	-- steel fire escape on the chosen side: U flights from the ground to every floor, landings at the floors
	fn fireStair =
	(
		local dirs = #([-1, 0, 0], [1, 0, 0], [0, 1, 0]), want, eds, eg, best = -1e9, res = undefined, sc, w = 1.0, go = 0.28, L, zs = #(0.0), f, k, fe, r, ts, oB1 = 2.15, t
		if bFire < 2 or gNF < 2 then return false
		want = dirs[bFire - 1]
		for f = 2 to gNF do append zs ((levelOf f) + bSlabT)
		r = risersOf (amax #(zs[2] - zs[1], heightOf 2))
		L = 2.0 * w + (r / 2) * go + 0.2
		eds = edgesNoHole (facadeRings (courtRings gPlans[1][1]))
		for eg in eds where eg[4] >= L + 0.6 and (dot eg[3] want) > 0.5 do (sc = (dot eg[3] want) * 100.0 + eg[4] * 0.01; if sc > best then (best = sc; res = eg))
		if res == undefined then (warn ("Fire escape: no straight facade of " + (formattedPrint (L + 0.6) format:".1f") + " m on that side"); return false)
		if bTwist != 0.0 or bLean != 0.0 or (isDec()) then warn "Fire escape stands on the ground floor line (the turned floors above may reach it)"
		ts = res[4] - L - 0.3
		if (isFront res) and gEnt != 5 and ts < gEntT1 + 1.0 then ts = 0.3
		fe = #(ept res ts 0 0.25, res[2], res[3])
		for k = 1 to zs.count - 1 do
		(
			local u = uStair 3 fe zs[k] (zs[k + 1] - zs[k]) w go true undefined
			-- rails: outer side of both flights, the far landing and the floor landing
			rail2 3 (ept fe u[1] u[2] (oB1 - 0.04)) (ept fe w zs[k + 1] (oB1 - 0.04)) 0.95
			rail2 3 (ept fe 0.04 zs[k] 0.04) (ept fe 0.04 zs[k] (oB1 - 0.04)) 0.95
			rail2 3 (ept fe (u[1] + w) u[2] 0.04) (ept fe (u[1] + w) u[2] (oB1 - 0.04)) 0.95
			rail2 3 (ept fe w (zs[k] + 0.05) (w + 0.075)) (ept fe u[1] u[2] (w + 0.075)) 0.95
		)
		-- the landing at the top floor and the steel columns at the corners
		ebox 3 fe 0 w (zs[zs.count] - 0.08) zs[zs.count] 0 oB1
		rail2 3 (ept fe 0 zs[zs.count] (oB1 - 0.04)) (ept fe w zs[zs.count] (oB1 - 0.04)) 0.95
		for t in #(0.0, L - 0.2 - 0.1) do for k in #(0.0, oB1 - 0.1) do ebox 3 fe t (t + 0.1) 0 zs[zs.count] k (k + 0.1)
	)
	-- what the Interior tool needs of floor f: plan, level, height, slab, wall, the window bay lines of every facade
	-- (#(start, along, out, length, #(t ...))), the style #(style, sub, floor style), the stair core box, curtain wall
	fn itqFloorInfo f =
	(
		local pl, eds, eg, g, n, k, ts, lines = #(), cr = undefined
		gM = units.decodeValue "1m"
		gNF = bFloors; gMass = undefined; gMassI = 1
		calcLevels()
		-- the core needs every floor of the building
		gPlans = #()
		for k = 1 to bFloors do (floorStyle k; loadFloor k; append gPlans (floorPlan k))
		gCore = undefined; gCoreR = undefined; gCoreAll = #()
		if bStIn > 1 or bLifts > 0 then (try (coreSetup()) catch (); cr = gCoreR)
		floorStyle f; loadFloor f
		pl = gPlans[f]
		eds = edgesOf (facadeRings (courtRings pl[1]))
		for eg in eds where not eg[6] do
		(
			g = gridW eg; n = gridBays eg; ts = #()
			for k = 0 to n do append ts (gGridM + k * g)
			append lines #(eg[1], eg[2], eg[3], eg[4], ts)
		)
		#(pl[1], levelOf f, heightOf f, bSlabT, bWallT, lines, #(bStyle, bSub, vStyle), cr, vFacade == 3)
	)
	/* ================= radical deconstructivist: level floors inside a broken outer body ================= */
	-- material of a move: 1 concrete (walls), 2 dark metal, 3 accent, 4 wood, 5 stone, 6 white stone
	fn radMat k = if k == 2 then 3 else if k == 3 then 5 else if k == 4 then 12 else if k == 5 then 6 else if k == 6 then 13 else 1
	-- a planar polygon (3D points) made thick along nv by th: a closed solid (caps + sides)
	fn polyExtrude mid pts nv th =
	(
		local n = pts.count, i, j, e1, e2, nn = normalize nv, p2 = #(), tr, t, a, b, c, top = #(), sg, d
		if n < 3 then return false
		e1 = normalize (pts[2] - pts[1]); e2 = normalize (cross nn e1)
		for i = 1 to n do (append p2 [dot (pts[i] - pts[1]) e1, dot (pts[i] - pts[1]) e2, 0]; append top (pts[i] + nn * th))
		sg = if (polyArea2 p2) > 0 then 1.0 else -1.0
		tr = earClip p2
		for t in tr do
		(
			a = t[1]; b = t[2]; c = t[3]
			addTri pts[a] pts[b] pts[c] p2[a] p2[b] p2[c] mid (-nn)
			addTri top[a] top[b] top[c] p2[a] p2[b] p2[c] mid nn
		)
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			d = (cross (pts[j] - pts[i]) nn) * sg
			addQuad pts[i] pts[j] top[j] top[i] [0, 0, 0] [length (pts[j] - pts[i]), 0, 0] [length (pts[j] - pts[i]), th, 0] [0, th, 0] mid d
		)
	)
	-- a thin glowing strip from p0 to p1 (closed: four sides and two ends)
	fn ledBar p0 p1 r =
	(
		local dv = normalize (p1 - p0), ax = [0, 0, 1], s1, s2
		if (abs dv.z) > 0.9 then ax = [1, 0, 0]
		s1 = (normalize (cross dv ax)) * r; s2 = (normalize (cross dv s1)) * r
		rod 14 p0 p1 r
		addQuad (p0 + s1) (p0 + s2) (p0 - s1) (p0 - s2) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 14 (-dv)
		addQuad (p1 + s1) (p1 + s2) (p1 - s1) (p1 - s2) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 14 dv
	)
	-- a number 0..1 that only the idea (seed), the building type and k decide
	fn radRnd k = (local v = (sin (k * 91.73 + bRSeed * 417.31 + bType * 7.7 + 3.1)) * 43758.5453; v - (floor v))
	-- the angle family: one main angle, the second moves use 0.6 of it (lines stay related, never random)
	fn radAngle =
	(
		-- never under 12 degrees: a smaller angle reads as a mistake, not as a move
		local a = if bRInt == 1 then 12.0 else if bRInt == 3 then 26.0 else 18.0
		a
	)
	-- the polygon without points that repeat the one before (a zero side breaks the solid)
	fn radClean pl =
	(
		local o = #(), q
		for q in pl do if o.count == 0 or (distance q o[o.count]) > 0.002 then append o q
		if o.count > 1 and (distance o[1] o[o.count]) < 0.002 then deleteItem o o.count
		o
	)
	-- a section [s, z] in the plane of facade eg at depth d0, made thick out to d1
	fn secPrism mid eg sec d0 d1 =
	(
		local pts = #(), q
		sec = radClean sec
		if (d1 - d0) < 0.005 or sec.count < 3 or (abs (polyArea2 sec)) < 0.01 then return false
		for q in sec do append pts (ept eg q.x q.y d0)
		polyExtrude mid pts eg[3] (d1 - d0)
	)
	-- a plan polygon [s, d] of facade eg from z0 to z1
	fn fPlanPrism mid eg pl z0 z1 =
	(
		local pts = #(), q
		pl = radClean pl
		if (z1 - z0) < 0.005 or pl.count < 3 or (abs (polyArea2 pl)) < 0.01 then return false
		for q in pl do append pts (ept eg q.x z0 q.y)
		polyExtrude mid pts [0, 0, 1] (z1 - z0)
	)
	-- outward normal of the piece a-b of a section, away from the point c inside
	fn bandNrm a b c =
	(
		local dv = b - a, n = normalize [dv.y, -dv.x, 0], m = (a + b) / 2.0
		if (dot n (m - c)) < 0.0 then n = -n
		n
	)
	-- a thick folded band: the line pl [s, z] (open or closed) made T thick away from c, from depth d0 to d1;
	-- the pieces meet on the bisector (mitre). Gives back the offsets of the outer line (for light lines)
	fn radBand mid eg pl closed c T d0 d1 =
	(
		local n = pl.count, ns = #(), offs = #(), i, j, nA, nB, dn, o, segN
		if n < 2 then return #()
		segN = if closed then n else n - 1
		for i = 1 to segN do (j = if i == n then 1 else i + 1; append ns (bandNrm pl[i] pl[j] c))
		for i = 1 to n do
		(
			if not closed and i == 1 then o = ns[1] * T
			else if not closed and i == n then o = ns[segN] * T
			else
			(
				nA = ns[(if i == 1 then segN else i - 1)]; nB = ns[(if i > segN then segN else i)]
				dn = 1.0 + (dot nA nB)
				o = (nA + nB) * (T / (amax #(0.35, dn)))
			)
			append offs o
		)
		for i = 1 to segN do
		(
			j = if i == n then 1 else i + 1
			secPrism mid eg #(pl[i], pl[j], pl[j] + offs[j], pl[i] + offs[i]) d0 d1
		)
		offs
	)
	-- light lines on the outer edges of a band, on its front face
	fn radLeds eg pl offs closed d =
	(
		local n = pl.count, i, j, segN = if closed then n else n - 1
		if not bRLed or gSafe > 0 or offs.count != n then return false
		for i = 1 to segN do
		(
			j = if i == n then 1 else i + 1
			ledBar (ept eg (pl[i] + offs[i]).x (pl[i] + offs[i]).y d) (ept eg (pl[j] + offs[j]).x (pl[j] + offs[j]).y d) 0.025
		)
	)
	-- the box round all floors seen from the front: #(s0, s1, d back, d front, top of the top floor)
	fn radCtx =
	(
		local s0 = 1e9, s1 = -1e9, dB = 1e9, dF = -1e9, f, p, s, d
		for f = 1 to gPlans.count do for p in gPlans[f][1][1] do
		(
			s = dot (p - gFront[1]) gFront[2]; d = dot (p - gFront[1]) gFront[3]
			s0 = amin #(s0, s); s1 = amax #(s1, s); dB = amin #(dB, d); dF = amax #(dF, d)
		)
		gRC = #(s0, s1, dB, dF, (levelOf gNF) + (heightOf gNF))
	)
	-- one side of that box as a facade edge: #(start, along, out, length)
	fn radFace zs =
	(
		local U = gFront[2], N = gFront[3], s0 = gRC[1], s1 = gRC[2], dB = gRC[3], dF = gRC[4], o = gFront[1]
		if zs == "B" then #(o + U * s1 + N * dB, -U, -N, s1 - s0)
		else if zs == "L" then #(o + U * s0 + N * dB, N, -U, dF - dB)
		else if zs == "R" then #(o + U * s1 + N * dF, -N, U, dF - dB)
		else #(o + U * s0 + N * dF, U, N, s1 - s0)
	)
	-- something at t0..t1 of facade eg near the ground would stand in front of a door (main, service, garage, portal)
	/* ================= radical deconstructivist: the form engine (sculpted masses) ================= */
	-- The building is composed first, as a few sculpted masses designed from the real plan: bars turned and slid out
	-- (cantilevers with prows), two parts leaning away from a glass slot, folded faces with a roof falling into a wall,
	-- stacked blocks turned against each other, a tower of turned blocks with a blade, long bars over a glass base.
	-- Every mass is one body with one skin (solid with slashes or slots, or glass); the floors are level sections
	-- inside the masses; the roof is the top of the mass (flat or tilted); the entrance is cut into the form or sits
	-- under an overhang. Then floors, terraces, doors and openings are derived from it.
	-- Mass: #(base ring, z0, zT (top before the tilt), zc (crease, -1 none), crease offsets, top offsets, tilt
	-- direction, tilt slope, skin (1 solid, 2 glass), role (1 floors inside, 2 body without floors, 3 blade), holes)
	-- 2D cross product of the x / y parts
	fn fCross a b = a.x * b.y - a.y * b.x
	-- two segments a-b and c-d cross (not just touch)
	fn fSegX a b c d =
	(
		local d1 = fCross (b - a) (c - a), d2 = fCross (b - a) (d - a), d3 = fCross (d - c) (a - c), d4 = fCross (d - c) (b - c)
		(d1 * d2 < -1e-6) and (d3 * d4 < -1e-6)
	)
	-- a moved ring is usable: same turning, at least 35 % of the area, no edges crossing each other
	fn fRingOK r0 r1 =
	(
		local a0 = polyArea2 r0, a1 = polyArea2 r1, n = r1.count, i, j, k, l, isOk
		isOk = (a0 * a1 > 0) and (abs a1) >= 0.35 * (abs a0)
		for i = 1 to n while isOk do
		(
			j = if i == n then 1 else i + 1
			for k = i + 2 to n while isOk do
			(
				l = if k == n then 1 else k + 1
				if l != i and (fSegX r1[i] r1[j] r1[k] r1[l]) then isOk = false
			)
		)
		isOk
	)
	-- one polygon (keyhole) for an outer ring with holes: each hole joined by a thin cut to the nearest corner
	fn fKeyhole rings =
	(
		local out = deepCopy rings[1], h, k, best, bi, bj, i, j, d, pre, hs
		for k = 2 to rings.count do
		(
			h = rings[k]; best = 1e9; bi = 1; bj = 1
			for i = 1 to out.count do for j = 1 to h.count do (d = distance out[i] h[j]; if d < best then (best = d; bi = i; bj = j))
			hs = #()
			for j = 0 to h.count do append hs h[1 + (mod (bj - 1 + j) h.count)]
			pre = #(); for i = 1 to bi do append pre out[i]
			join pre hs
			append pre out[bi]
			for i = bi + 1 to out.count do append pre out[i]
			out = pre
		)
		out
	)
	fn fPieces rings = if rings.count == 1 then #(rings[1]) else #(fKeyhole rings)
	fn formFloor f = gFormOn and (f >= 2 or gFormG)
	-- a new mass (the base ring turned counter-clockwise, all offsets zero)
	fn scMass base z0 zT skin role holes:#() =
	(
		local b, i
		local o1 = #(), o2 = #()
		b = #()
		if (polyArea2 base) > 0 then (for i = 1 to base.count do append b [base[i].x, base[i].y, 0]) else (for i = base.count to 1 by -1 do append b [base[i].x, base[i].y, 0])
		for i = 1 to b.count do (append o1 [0, 0, 0]; append o2 [0, 0, 0])
		#(b, z0, zT, -1.0, o1, o2, [0, 0, 0], 0.0, skin, role, holes)
	)
	-- ================= your own masses: objects you placed become the bodies of the form =================
	fn cmpXY a b = if a.x < b.x then -1 else if a.x > b.x then 1 else if a.y < b.y then -1 else if a.y > b.y then 1 else 0
	-- the convex outline (counter-clockwise) of points (their z kept)
	fn hull2 pts =
	(
		local p = deepCopy pts, lo = #(), up = #(), i, q, n, out = #()
		if p.count < 3 then return p
		qsort p cmpXY
		for i = 1 to p.count do
		(
			q = p[i]
			while lo.count >= 2 and (fCross (lo[lo.count] - lo[lo.count - 1]) (q - lo[lo.count])) <= 1e-9 do deleteItem lo lo.count
			append lo q
		)
		for i = p.count to 1 by -1 do
		(
			q = p[i]
			while up.count >= 2 and (fCross (up[up.count] - up[up.count - 1]) (q - up[up.count])) <= 1e-9 do deleteItem up up.count
			append up q
		)
		n = lo.count - 1
		for i = 1 to n do append out lo[i]
		for i = 1 to up.count - 1 do append out up[i]
		out
	)
	-- one placed object as a body: its base outline, its top outline (a lean / a prow: the corners move up to it),
	-- its top plane (a tilted roof); the name says what it is: glass / solid, blade (a thin wall), body (no floors)
	fn scFromNode nd btm =
	(
		local msh, i, v, vs = #(), z0 = 1e9, z1 = -1e9, zm, bt = #(), tp = #(), hb, ht, nm, skin, role, m, n, sh, best, d, k, j
		local sx = 0.0, sy = 0.0, sz = 0.0, sxx = 0.0, syy = 0.0, sxy = 0.0, sxz = 0.0, syz = 0.0, cnt, det, a, b, c, gr, zt
		msh = snapshotAsMesh nd
		for i = 1 to msh.numverts do (v = ((getVert msh i) * btm) / gM; append vs v; z0 = amin #(z0, v.z); z1 = amax #(z1, v.z))
		delete msh
		if vs.count < 4 or z1 - z0 < 0.5 then return undefined
		zm = (z0 + z1) / 2.0
		for v in vs do (if v.z < z0 + 0.05 then append bt v; if v.z > zm then append tp v)
		hb = hull2 bt; ht = hull2 tp
		if hb.count < 3 or (abs (polyArea2 hb)) < 0.5 then return undefined
		nm = toLower nd.name
		skin = if (findString nm "glass") != undefined then 2 else 1
		role = if (findString nm "void") != undefined or (findString nm "cut") != undefined then 4 else if (findString nm "blade") != undefined then 3 else if (findString nm "body") != undefined then 2 else 1
		-- the top plane z = a x + b y + c (least squares over the top outline)
		cnt = ht.count
		for v in ht do (sx += v.x; sy += v.y; sz += v.z; sxx += v.x * v.x; syy += v.y * v.y; sxy += v.x * v.y; sxz += v.x * v.z; syz += v.y * v.z)
		a = 0.0; b = 0.0
		if cnt >= 3 then
		(
			sxx -= sx * sx / cnt; syy -= sy * sy / cnt; sxy -= sx * sy / cnt; sxz -= sx * sz / cnt; syz -= sy * sz / cnt
			det = sxx * syy - sxy * sxy
			if (abs det) > 1e-6 then (a = (sxz * syy - syz * sxy) / det; b = (syz * sxx - sxz * sxy) / det)
		)
		zt = 1e9; for v in ht do zt = amin #(zt, v.z)
		gr = sqrt (a * a + b * b)
		if gr < 0.02 then (zt = 0.0; for v in ht do zt = amax #(zt, v.z))
		m = scMass hb z0 zt skin role
		-- the top corners: the same count as the base -> each base corner moves to its top corner (lean, prow)
		n = m[1].count
		if ht.count == n then
		(
			best = 1e18; sh = 0
			for k = 0 to n - 1 do
			(
				d = 0.0
				for i = 1 to n do (j = 1 + (mod (i - 1 + k) n); d += distance [m[1][i].x, m[1][i].y, 0] [ht[j].x, ht[j].y, 0])
				if d < best then (best = d; sh = k)
			)
			for i = 1 to n do
			(
				j = 1 + (mod (i - 1 + sh) n)
				c = ([ht[j].x, ht[j].y, 0] - [m[1][i].x, m[1][i].y, 0]) * ((zt - z0) / (amax #(0.01, ht[j].z - z0)))
				m[6][i] = c
			)
		)
		if gr >= 0.02 then (m[7] = [a / gr, b / gr, 0]; m[8] = gr)
		m
	)
	fn scManual =
	(
		local out = #(), nd, btm, m, bn
		bn = (refs.dependentNodes this)[1]
		if bn == undefined then return out
		btm = inverse bn.transform
		for nd in bRNodes do if nd != undefined and (isValidNode nd) then
		(
			m = try (scFromNode nd btm) catch undefined
			if m != undefined then append out m else warn ("Radical: " + nd.name + " cannot be a body (it needs a height and a base)")
		)
		out
	)
	-- corner i of mass m at height z (the corners move in straight lines: base -> crease -> top)
	fn scPt m i z =
	(
		local b = m[1][i], f, o
		if m[4] > m[2] then
		(
			if z <= m[4] then (f = (z - m[2]) / (m[4] - m[2]); o = m[5][i] * f)
			else (f = (z - m[4]) / (amax #(0.001, m[3] - m[4])); o = m[5][i] + (m[6][i] - m[5][i]) * f)
		)
		else (f = (z - m[2]) / (amax #(0.001, m[3] - m[2])); o = m[6][i] * f)
		[b.x + o.x, b.y + o.y, 0]
	)
	fn scRing m z = (local out = #(), i; for i = 1 to m[1].count do append out (scPt m i z); out)
	fn scRings m z = (local out = #(scRing m z), h; for h in m[11] do append out h; out)
	-- the plan of a floor inside a leaning / folded body: each corner taken at the floor or at the top of its slab,
	-- whichever is further in (so no slab edge stands out of a leaning face)
	fn scRingsIn m z =
	(
		local r0 = scRing m z, r1 = scRing m (amin #(m[3], z + bSlabT)), c = [0, 0, 0], p, i, out = #(), h
		for p in r0 do c += p
		c /= r0.count
		for i = 1 to r0.count do append out (if (distance [r0[i].x, r0[i].y, 0] c) <= (distance [r1[i].x, r1[i].y, 0] c) then r0[i] else r1[i])
		out = #(out)
		for h in m[11] do append out h
		out
	)
	-- the roof: a plane rising along the tilt direction from the lowest corner (flat when there is no tilt)
	fn scMn m = (local mn = 1e9, p; for p in (scRing m m[3]) do mn = amin #(mn, dot p m[7]); mn)
	fn scTopZ m p mn = if (length m[7]) < 0.01 then m[3] else m[3] + m[8] * ((dot [p.x, p.y, 0] m[7]) - mn)
	-- the roof corners: a tilted roof sits where each leaning face really reaches it (the face goes on straight
	-- up to the roof, one plane, and the floors inside meet it at every height)
	fn scTop m =
	(
		local mn = scMn m, p, out = #(), i, z, k
		for i = 1 to m[1].count do
		(
			p = scPt m i m[3]; z = scTopZ m p mn
			if (length m[7]) >= 0.01 then for k = 1 to 4 do (p = scPt m i z; z = amax #(m[3], scTopZ m p mn))
			p = scPt m i z
			append out [p.x, p.y, z]
		)
		out
	)
	fn scRot p c a = (local ca = cos a, sa = sin a, x = p.x - c.x, y = p.y - c.y; [c.x + x * ca - y * sa, c.y + x * sa + y * ca, 0])
	-- a bar of length L along its own axis and depth dd, turned a degrees about c; tp < 1 narrows its far end (wedge)
	fn scBar c L dd a tp = (local out = #(), q, c0 = [c.x, c.y, 0]; for q in #([-L / 2.0, -dd / 2.0, 0], [L / 2.0, -dd / 2.0 * tp, 0], [L / 2.0, dd / 2.0 * tp, 0], [-L / 2.0, dd / 2.0, 0]) do append out (scRot (c0 + q) c0 a); out)
	fn scAxis m = normalize ([m[1][2].x, m[1][2].y, 0] - [m[1][1].x, m[1][1].y, 0])
	-- moves: the end of a bar leans out (a prow: the overhang grows upward); the whole mass leans; the roof tilts
	fn scProw m en t =
	(
		local u = scAxis m, h = m[3] - m[2], sg = if en == 1 then 1.0 else -1.0, ids = if en == 1 then #(2, 3) else #(1, 4), i
		if m[1].count != 4 then return false
		for i in ids do m[6][i] = m[6][i] + u * (t * h * sg)
		true
	)
	fn scLean m v = (local i; for i = 1 to m[6].count do m[6][i] = m[6][i] + [v.x, v.y, 0])
	fn scTilt m d k = (m[7] = [d.x, d.y, 0]; m[8] = k)
	-- the move of a mass is made smaller (0.7 each try) until every floor inside it stays usable; never crossing
	-- the glass slot between two leaning parts: each of its corners moves with the nearest corner of the part beside it
	-- (the same slide at every height), so no wedge of air opens between the slot and the parts; where the lower part
	-- ends, the slot folds there and goes on straight on that side
	fn scSlotFollow =
	(
		local m1, m2, g, k, j, best, bdist, zS = 1e9, mm, p, cj = #(), tops
		if gSlotPair.count != 3 or gSlotPair[3] > gMs.count then return false
		m1 = gMs[gSlotPair[1]]; m2 = gMs[gSlotPair[2]]; g = gMs[gSlotPair[3]]
		if g[10] != 2 or g[1].count != 4 then return false
		-- each slot corner: the part on its side and that part's nearest corner
		for k = 1 to 4 do
		(
			best = undefined; bdist = 1e9
			for mm in #(m1, m2) do for j = 1 to mm[1].count do if (distance mm[1][j] g[1][k]) < bdist then (bdist = distance mm[1][j] g[1][k]; best = #(mm, j))
			append cj best
		)
		-- the slot rises to where the lower of the two parts really ends beside it (its tilted roof, its leaning face),
		-- so no valley of air opens between the parts above the slot; the taller part goes on above it with its own face
		for k = 1 to 4 do (tops = scTop cj[k][1]; zS = amin #(zS, tops[cj[k][2]].z))
		g[3] = amax #(g[2] + 3.0, zS); g[4] = -1.0
		-- every corner slides with the neighbour's corner (its own line, carried up to the slot's top)
		for k = 1 to 4 do (p = scPt cj[k][1] cj[k][2] g[3]; g[6][k] = [p.x - cj[k][1][1][cj[k][2]].x, p.y - cj[k][1][1][cj[k][2]].y, 0])
		true
	)
	fn scFix m =
	(
		local tries = 0, isOk = false, z, zs, i, r0 = m[1], bx0 = 1e9, bx1 = -1e9, by0 = 1e9, by1 = -1e9, p, cap, ln
		-- a lean or a prow never runs further than a third of the body's width (a tall tower leans, it does not fall)
		for p in r0 do (bx0 = amin #(bx0, p.x); bx1 = amax #(bx1, p.x); by0 = amin #(by0, p.y); by1 = amax #(by1, p.y))
		cap = amax #(2.5, 0.35 * (amin #(bx1 - bx0, by1 - by0)))
		if m[10] <= 2 then for i = 1 to m[6].count do
		(
			ln = length m[6][i]; if ln > cap then m[6][i] = m[6][i] * (cap / ln)
			ln = length m[5][i]; if ln > cap then m[5][i] = m[5][i] * (cap / ln)
		)
		zs = #(m[2], m[3]); if m[4] > m[2] then append zs m[4]
		for i = 1 to gNF do if (levelOf i) > m[2] and (levelOf i) < m[3] then append zs (levelOf i)
		while not isOk and tries < 6 do
		(
			isOk = true
			for z in zs while isOk do if not (fRingOK r0 (scRing m z)) then isOk = false
			if not isOk then (for i = 1 to m[5].count do (m[5][i] *= 0.7; m[6][i] *= 0.7); tries += 1)
		)
		if not isOk then (for i = 1 to m[5].count do (m[5][i] = [0, 0, 0]; m[6][i] = [0, 0, 0]); warn "Radical: a body could not take its move and stays straight")
		if tries > 2 then warn "Radical: a move was made smaller so the floors stay usable"
	)
	-- the composition (see the design study): the concept by the building type, its size and the idea (seed)
	-- FREE: a new composition for every idea number, from a grammar of moves (not a fixed concept): a spine that
	-- holds all floors, then pieces of free kinds (bar, block, cantilevered plate, free prism), each placed, turned,
	-- lifted onto a run of floors, leaning, with a prow or a tilted roof by chance; sometimes a glass podium, a blade
	fn scFree plan C W D H ang tA sA sB =
	(
		local pod, z0b, ax0, aL, aD, np, i, k, fl0, fl1, kind, a, ctr, base, m, sk, hB, r, ldir, b2, nPt, pts, j, rx, ry, ra, spine = undefined, hid, p, zb, spA = 0.0, nv, sc0, tw, mc, fd, zc, q, fE, okB, epB, nC, nT, cr
		pod = gNF >= 3 and (radRnd 601) < 0.55
		z0b = if pod then 2 else 1
		-- no glass podium: the form starts from the ground and the entrance is cut into it
		gFormG = not pod
		if pod then append gMs (scMass plan 0.0 ((levelOf 1) + (heightOf 1)) 2 1)
		ax0 = (if W >= D then 0.0 else 90.0) + ((radRnd 603) - 0.5) * 40.0
		aL = amax #(W, D); aD = amin #(W, D)
		np = if bRBlocks > 0 then (amax #(2, amin #(6, bRBlocks))) else (2 + (((radRnd 602) * 3.99) as integer))
		for i = 1 to np do
		(
			k = 610 + i * 17
			if i == 1 then (fl0 = z0b; fl1 = gNF)
			else
			(
				fl0 = amin #(gNF, z0b + (((radRnd (k + 1)) * (gNF - z0b + 0.99)) as integer))
				fl1 = amin #(gNF, fl0 + 1 + (((radRnd (k + 2)) * (gNF - fl0 + 0.5)) as integer))
			)
			kind = 1 + (((radRnd (k + 3)) * 4.99) as integer)
			if i == 1 and kind == 3 then kind = 1
			-- a plate is one or two floors, cantilevered
			if kind == 3 then fl1 = amin #(gNF, fl0 + (((radRnd (k + 9)) * 1.99) as integer))
			a = ax0 + ((radRnd (k + 4)) - 0.5) * 3.0 * ang
			ctr = if i == 1 then C + [((radRnd (k + 5)) - 0.5) * W * 0.15, ((radRnd (k + 6)) - 0.5) * D * 0.15, 0] else C + [((radRnd (k + 5)) - 0.5) * W * 0.6, ((radRnd (k + 6)) - 0.5) * D * 0.6, 0]
			r = radRnd (k + 7)
			case kind of
			(
				1: base = scBar ctr (aL * (0.6 + 0.45 * r)) (aD * (0.32 + 0.3 * (radRnd (k + 8)))) a (0.75 + 0.25 * (radRnd (k + 10)))
				2: (hB = aD * (0.45 + 0.35 * r); base = scBar ctr hB (hB * (0.7 + 0.3 * (radRnd (k + 8)))) a 1.0)
				3: base = scBar ctr (aL * (0.75 + 0.4 * r)) (aD * (0.5 + 0.3 * (radRnd (k + 8)))) a 1.0
				5:
				(
					-- a curved body: a smooth oval / rounded bar (16 sides), its faces read as one curve
					rx = aL * (0.3 + 0.18 * r); ry = aD * (0.25 + 0.15 * (radRnd (k + 10)))
					pts = #()
					for j = 0 to 15 do (ra = j * 22.5; append pts (scRot (ctr + [rx * (cos ra), ry * (sin ra), 0]) ctr a))
					base = pts
				)
				default:
				(
					-- a free prism: points round an ellipse, jittered, their outline
					nPt = 5 + (((radRnd (k + 8)) * 2.99) as integer)
					rx = aL * (0.28 + 0.15 * r); ry = aD * (0.3 + 0.15 * (radRnd (k + 10)))
					pts = #()
					for j = 0 to nPt - 1 do
					(
						ra = j * 360.0 / nPt + ((radRnd (k + 20 + j)) - 0.5) * (300.0 / nPt)
						append pts (scRot (ctr + [rx * (cos ra), ry * (sin ra), 0]) ctr a)
					)
					base = hull2 pts
				)
			)
			if base.count >= 3 and (abs (polyArea2 base)) > 4.0 then
			(
				sk = if i == 1 then sA else (if (radRnd (k + 11)) < 0.5 then sA else sB)
				zb = if fl0 <= 1 then 0.0 else levelOf fl0
				m = scMass base zb ((levelOf fl1) + (heightOf fl1)) sk 1
				hB = m[3] - m[2]
				if (radRnd (k + 12)) < 0.5 then (b2 = (radRnd (k + 13)) * 360.0; ldir = [cos b2, sin b2, 0]; scLean m (ldir * (tA * hB * (if i == 1 then 0.15 else (0.2 + 0.4 * (radRnd (k + 14)))))))
				if m[1].count == 4 and (radRnd (k + 15)) < 0.35 then scProw m (if (radRnd (k + 16)) < 0.5 then 1 else 2) (tA * 0.8)
				if (radRnd (k + 17)) < 0.4 then (b2 = (radRnd (k + 18)) * 360.0; scTilt m [cos b2, sin b2, 0] (tan (ang * 0.6)))
				-- a twist: the top turns against the base (8 - 18 deg)
				mc = [0, 0, 0]; for p in m[1] do mc += p; mc /= m[1].count
				if i > 1 and (radRnd (k + 30)) < 0.3 then
				(
					tw = (8.0 + 10.0 * (radRnd (k + 31))) * (if (radRnd (k + 32)) < 0.5 then 1.0 else -1.0)
					for j = 1 to m[1].count do m[6][j] = m[6][j] + ((scRot m[1][j] mc tw) - m[1][j])
				)
				-- a fold: one side of the body breaks out at mid height (the face folds)
				else if i > 1 and (radRnd (k + 33)) < 0.3 and hB > 7.0 then
				(
					b2 = (radRnd (k + 34)) * 360.0; fd = [cos b2, sin b2, 0]
					zc = m[2] + hB * (0.4 + 0.2 * (radRnd (k + 35)))
					m[4] = zc
					for j = 1 to m[1].count do if (dot (m[1][j] - mc) fd) > 0.0 then (m[5][j] = fd * (tA * (zc - m[2])); m[6][j] = m[6][j] + fd * (tA * (zc - m[2]) * 0.3))
				)
				-- a piece hidden in the spine (its base inside it, its floors inside it) is left out
				hid = false
				for q in gMs do if not hid and q[10] <= 2 and m[3] <= q[3] and m[2] >= q[2] then (hid = true; for p in m[1] do if not (inFoot #(q[1]) p.x p.y) then hid = false)
				-- a lifted piece stands at least half on what is under it (no piece hangs in the air)
				if not hid and m[2] > 0.5 and i > 1 then
				(
					nC = 0; nT = 0
					for p in m[1] do
					(
						nT += 1; cr = false
						for q in gMs do if not cr and q[10] <= 2 and q[2] < m[2] - 0.05 and q[3] >= m[2] - 0.05 and (inFoot (scRings q (m[2] - 0.05)) p.x p.y) then cr = true
						if cr then nC += 1
					)
					if nC * 2 < nT then hid = true
				)
				if not hid then append gMs m
				if i == 1 then (spine = m; spA = a; gSpineK = gMs.count)
			)
		)
		-- carved voids: a corner notch over a few floors, or a hole right through the spine (a frame, a gate in the sky)
		if spine != undefined and gNF >= 4 then
		(
			nv = ((radRnd 680) * 2.6) as integer
			for i = 1 to nv do
			(
				k = 680 + i * 13
				fl0 = amin #(gNF - 1, z0b + 1 + (((radRnd (k + 1)) * (amax #(1, gNF - z0b - 1))) as integer))
				fl1 = amin #(gNF, fl0 + 1 + (((radRnd (k + 2)) * 2.0) as integer))
				if (radRnd (k + 3)) < 0.6 then
				(
					p = spine[1][1 + (((radRnd (k + 4)) * (spine[1].count - 0.01)) as integer)]
					hB = aD * (0.35 + 0.2 * (radRnd (k + 5)))
					base = scBar p hB hB (spA + ((radRnd (k + 6)) - 0.5) * 30.0) 1.0
				)
				else
				(
					sc0 = [0, 0, 0]; for p in spine[1] do sc0 += p; sc0 /= spine[1].count
					-- (off the middle of the spine: the middle keeps the stairs)
					sc0 += [cos spA, sin spA, 0] * (aL * 0.28 * (if (radRnd (k + 6)) < 0.5 then 1.0 else -1.0))
					base = scBar [sc0.x, sc0.y, 0] (4.0 + 3.0 * (radRnd (k + 5))) (aL * 2.0) spA 1.0
				)
				append gMs (scMass base (levelOf fl0) ((levelOf fl1) + (heightOf fl1)) 1 4)
			)
		)
		-- a blade crossing the form
		if (radRnd 690) < 0.55 then
		(
			a = ax0 + 60.0 + (radRnd 691) * 60.0
			ctr = C + [((radRnd 692) - 0.5) * W * 0.5, ((radRnd 693) - 0.5) * D * 0.5, 0]
			m = scMass (scBar ctr (aL * (0.5 + 0.4 * (radRnd 694))) 0.6 a 1.0) 0.0 (H * (0.75 + 0.4 * (radRnd 695))) 1 3
			scLean m ([cos (a + 90.0), sin (a + 90.0), 0] * (tA * (m[3] - m[2]) * 0.3))
			-- never in front of the entrance (the real entrance edge and its door)
			fE = pickFront (facadeRings (courtRings gPlans[1][1]))
			okB = true
			if fE != undefined then
			(
				epB = ept fE (fE[4] * bEntPos / 100.0) 0 0.0
				for j = 0 to 10 do (p = m[1][1] + (m[1][2] - m[1][1]) * (j / 10.0); if (distance [p.x, p.y, 0] [epB.x, epB.y, 0]) < bEntW / 2.0 + 5.0 then okB = false)
			)
			if okB then append gMs m
		)
	)
	-- the nearest point of segment a-b to p (plan)
	fn clPt p a b =
	(
		local ab = [b.x - a.x, b.y - a.y, 0], t = 0.0, L2
		L2 = dot ab ab
		if L2 > 1e-9 then t = amax #(0.0, amin #(1.0, (dot [p.x - a.x, p.y - a.y, 0] ab) / L2))
		[a.x, a.y, 0] + ab * t
	)
	-- closes the narrow gaps between bodies standing side by side (see scDesign)
	-- the point of body m on its edge i -> j at u (0..1) and height z (the edge's own line: faces are ruled)
	fn scEdgeP m i j u z = (local a = scPt m i z, b = scPt m j z; [a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u, 0])
	-- the top of body m above that edge point (its tilted roof)
	fn scEdgeTop m i j u = (local t = scTop m; t[i].z + (t[j].z - t[i].z) * u)
	-- the bond of touching bodies: wherever a corner of one body stands against a face of another (side by side, at an
	-- angle, a wing on a core, a bar crossing a bar), that contact holds at every height: the corner moves with the
	-- face (the smaller body gives way), or, when the corner is the larger body's, the smaller body's face moves to
	-- keep passing through it. The gap at the foot (touching or a little overlapping) stays the same all the way up.
	-- (a body whose floors stay usable after the move; used to accept or undo a bond)
	fn scBodyOK m =
	(
		local zs = #(m[2], m[3]), i, z, isOk = true
		if m[4] > m[2] then append zs m[4]
		for i = 1 to gNF do if (levelOf i) > m[2] and (levelOf i) < m[3] then append zs (levelOf i)
		for z in zs while isOk do if not (fRingOK m[1] (scRing m z)) then isOk = false
		isOk
	)
	-- a copy of the moving parts of a body (crease, crease and top offsets) and its restore
	fn scMoveSave m = (local a5 = #(), a6 = #(), k; for k = 1 to m[1].count do (append a5 m[5][k]; append a6 m[6][k]); #(m[4], a5, a6))
	fn scMoveBack m sv = (local k; m[4] = sv[1]; for k = 1 to m[1].count do (m[5][k] = sv[2][k]; m[6][k] = sv[3][k]))
	-- the follower takes the leader's crease when the leader folds inside the follower's height (each of its corners
	-- is cut at the crease where it already passes, so its shape stays the same)
	fn scTakeCrease F L =
	(
		local k, q
		if F[4] <= F[2] and L[4] > L[2] and L[4] > F[2] + 0.5 and L[4] < F[3] - 0.5 then
		(
			for k = 1 to F[1].count do (q = scPt F k L[4]; F[5][k] = [q.x - F[1][k].x, q.y - F[1][k].y, 0])
			F[4] = L[4]
		)
	)
	-- how far a corner (body X, corner v) leaves the face (body Y, edge i -> i2, place u, outward normal nA) between
	-- the foot zj and height z (0 = the contact holds)
	fn scLeave X v Y i i2 u nA zj z = (dot ((scPt X v z) - (scEdgeP Y i i2 u z)) nA) - (dot ((scPt X v zj) - (scEdgeP Y i i2 u zj)) nA)
	fn scBond =
	(
		local cts = #(), ord, x, y, mX, mY, zlo, zhi, zj, rx, ry, v, i, i2, a, b, ln, eD, nA, u, q, d, k, best, aTop, ct, zt, zm, lv, sv, okB, c4, c6, tied = #(), nB = 0, cy, cx, own
		-- every contact at the foot: a corner of mX within 0.6 m of a face of mY
		for x = 1 to gMs.count do for y = 1 to gMs.count do if x != y and gMs[x][10] <= 2 and gMs[y][10] <= 2 then
		(
			mX = gMs[x]; mY = gMs[y]
			zlo = amax #(mX[2], mY[2]); zhi = amin #(mX[3], mY[3])
			if zhi - zlo > 2.0 then
			(
				zj = zlo + 0.05; rx = scRing mX zj; ry = scRing mY zj
				for v = 1 to rx.count do
				(
					best = undefined; aTop = 0.6
					for i = 1 to ry.count do
					(
						i2 = if i == ry.count then 1 else i + 1
						a = [ry[i].x, ry[i].y, 0]; b = [ry[i2].x, ry[i2].y, 0]; ln = length (b - a)
						if ln > 0.5 then
						(
							eD = (b - a) / ln; u = (dot ([rx[v].x, rx[v].y, 0] - a) eD) / ln
							if u >= -0.02 and u <= 1.02 then
							(
								d = abs (dot ([rx[v].x, rx[v].y, 0] - a) [-eD.y, eD.x, 0])
								if d < aTop then (aTop = d; best = #(i, i2, u, [-eD.y, eD.x, 0]))
							)
						)
					)
					if best != undefined then append cts #(amax #(abs (polyArea2 mX[1]), abs (polyArea2 mY[1])), x, v, y, best[1], best[2], best[3], best[4], zj)
				)
			)
		)
		-- the largest bodies first (a middle body settles against the largest before smaller ones settle against it)
		ord = #()
		while cts.count > 0 do
		(
			k = 1; aTop = -1.0
			for i = 1 to cts.count do if cts[i][1] > aTop then (aTop = cts[i][1]; k = i)
			append ord cts[k]; deleteItem cts k
		)
		for ct in ord do
		(
			x = ct[2]; v = ct[3]; y = ct[4]; i = ct[5]; i2 = ct[6]; u = ct[7]; nA = ct[8]; zj = ct[9]
			mX = gMs[x]; mY = gMs[y]
			zt = (amin #(mX[3], mY[3])) - 0.1; zm = (zj + zt) / 2.0
			lv = amax #(abs (scLeave mX v mY i i2 u nA zj zt), abs (scLeave mX v mY i i2 u nA zj zm))
			if lv > 0.1 then
			(
				own = (abs (polyArea2 mX[1])) <= (abs (polyArea2 mY[1]))
				if own then
				(
					-- the corner of the smaller body moves with the face
					if (findItem tied (x * 1000 + v)) == 0 then
					(
						sv = scMoveSave mX
						scTakeCrease mX mY
						q = (scEdgeP mY i i2 u mX[3]) - (scEdgeP mY i i2 u mX[2]); mX[6][v] = [q.x, q.y, 0]
						if mX[4] > mX[2] then (q = (scEdgeP mY i i2 u mX[4]) - (scEdgeP mY i i2 u mX[2]); mX[5][v] = [q.x, q.y, 0])
						okB = scBodyOK mX
						if okB then (append tied (x * 1000 + v); nB += 1; append gBonds #(y, x)) else scMoveBack mX sv
					)
				)
				else
				(
					-- the corner is the larger body's: the smaller body's face moves (square to itself) to keep
					-- passing through it
					if (findItem tied (y * 1000 + i)) == 0 and (findItem tied (y * 1000 + i2)) == 0 then
					(
						sv = scMoveSave mY
						scTakeCrease mY mX
						c6 = scLeave mX v mY i i2 u nA zj mY[3]
						if mY[4] > mY[2] then c4 = scLeave mX v mY i i2 u nA zj mY[4]
						for k in #(i, i2) do
						(
							mY[6][k] = mY[6][k] + nA * c6
							if mY[4] > mY[2] then mY[5][k] = mY[5][k] + nA * c4
						)
						okB = scBodyOK mY
						if okB then (append tied (y * 1000 + i); append tied (y * 1000 + i2); nB += 1; append gBonds #(x, y)) else scMoveBack mY sv
					)
				)
			)
			-- a contact that holds already: its corner stays as it is (no later contact moves it away)
			else if (abs (polyArea2 mX[1])) <= (abs (polyArea2 mY[1])) then append tied (x * 1000 + v)
		)
		nB
	)
	-- glass joints: two bodies whose facing faces touch low down and part higher up get a glass body between them,
	-- its four corners on the two faces (each moving with its own face), up to the lower of the two roofs there
	fn scJoints =
	(
		local ia, ib, A, B, zlo, zhi, ra, rb, i, j, i2, j2, da, db, eD, nA, ok3, k, m, best, bdist, cand, tB0, tB1, t0, t1, pA0, pA1, pB0, pB1, uB0, uB1, ln, zT, zj, g, base, top, q, mid, gapH, ar, dl
		for ia = 1 to gMs.count do for ib = ia + 1 to gMs.count do if gMs[ia][10] <= 2 and gMs[ib][10] <= 2 and (findItem gJoints ia) == 0 and (findItem gJoints ib) == 0 and not (gSlotPair.count == 3 and ((findItem gSlotPair ia) > 0 and (findItem gSlotPair ib) > 0)) then
		(
			A = gMs[ia]; B = gMs[ib]
			zlo = amax #(A[2], B[2]); zhi = amin #(A[3], B[3])
			if zhi - zlo > 2.0 then
			(
				zj = zlo + 0.05
				ra = scRing A zj; rb = scRing B zj
				-- the facing edges: nearly parallel, close together, side by side over a metre at least
				best = undefined; bdist = 0.6
				for i = 1 to ra.count do for j = 1 to rb.count do
				(
					i2 = if i == ra.count then 1 else i + 1; j2 = if j == rb.count then 1 else j + 1
					da = ra[i2] - ra[i]; db = rb[j2] - rb[j]; ln = length da
					if ln > 0.5 and (length db) > 0.5 and (abs (dot (normalize da) (normalize db))) > 0.97 then
					(
						eD = normalize da; nA = [-eD.y, eD.x, 0]
						dl = abs (dot ((rb[j] + rb[j2]) / 2.0 - ra[i]) nA)
						-- B's edge on A's edge line: the stretch they share
						tB0 = (dot (rb[j] - ra[i]) eD) / ln; tB1 = (dot (rb[j2] - ra[i]) eD) / ln
						t0 = amax #(0.0, amin #(tB0, tB1)); t1 = amin #(1.0, amax #(tB0, tB1))
						if dl < bdist and (t1 - t0) * ln > 1.0 then (bdist = dl; best = #(i, i2, j, j2, t0, t1, tB0, tB1))
					)
				)
				if best != undefined then
				(
					i = best[1]; i2 = best[2]; j = best[3]; j2 = best[4]; t0 = best[5]; t1 = best[6]
					-- the same stretch on B's edge (its own parameter)
					uB0 = if (abs (best[8] - best[7])) > 1e-4 then (t0 - best[7]) / (best[8] - best[7]) else 0.0
					uB1 = if (abs (best[8] - best[7])) > 1e-4 then (t1 - best[7]) / (best[8] - best[7]) else 1.0
					uB0 = amax #(0.0, amin #(1.0, uB0)); uB1 = amax #(0.0, amin #(1.0, uB1))
					-- the top of the joint: the lower of the two roofs along the stretch
					zT = amin #(scEdgeTop A i i2 t0, scEdgeTop A i i2 t1, scEdgeTop B j j2 uB0, scEdgeTop B j j2 uB1)
					-- do they part higher up (and nothing else fills the gap)?
					pA0 = scEdgeP A i i2 ((t0 + t1) / 2.0) (zT - 0.3); pB0 = scEdgeP B j j2 ((uB0 + uB1) / 2.0) (zT - 0.3)
					gapH = distance pA0 pB0
					mid = (pA0 + pB0) / 2.0; ok3 = false
					for k = 1 to gMs.count do (m = gMs[k]; if k != ia and k != ib and m[10] <= 2 and zT - 0.3 >= m[2] and zT - 0.3 <= m[3] then (if inFoot #(scRing m (zT - 0.3)) mid.x mid.y then ok3 = true))
					if gapH > 0.3 and not ok3 and zT - zj > 2.0 then
					(
						-- the four corners at the bottom (A's two, then B's two), turned counter-clockwise
						base = #(scEdgeP A i i2 t0 zj, scEdgeP A i i2 t1 zj, scEdgeP B j j2 uB1 zj, scEdgeP B j j2 uB0 zj)
						top = #(scEdgeP A i i2 t0 zT, scEdgeP A i i2 t1 zT, scEdgeP B j j2 uB1 zT, scEdgeP B j j2 uB0 zT)
						-- B's corners may be further than A's along the edge in the other order: keep the outline untwisted
						if (distance base[2] base[3]) > (distance base[2] base[4]) then (q = base[3]; base[3] = base[4]; base[4] = q; q = top[3]; top[3] = top[4]; top[4] = q)
						ar = polyArea2 base
						if (abs ar) > 0.02 then
						(
							if ar < 0 then (base = #(base[4], base[3], base[2], base[1]); top = #(top[4], top[3], top[2], top[1]))
							g = scMass base zj zT 2 2
							for k = 1 to 4 do g[6][k] = [top[k].x - base[k].x, top[k].y - base[k].y, 0]
							append gMs g; append gJoints gMs.count
						)
					)
				)
			)
		)
		true
	)
	-- the check after the bond and the joints: two bodies that touch low down and part higher up with nothing between
	-- them (an open gap no rule closed); the count of such pairs
	fn scRingGap ra rb =
	(
		local best = 1e9, mid = [0, 0, 0], i, j, v, q, d, n1 = ra.count, n2 = rb.count
		for i = 1 to n2 do for j = 1 to n1 do
		(
			v = [rb[i].x, rb[i].y, 0]; q = clPt v [ra[j].x, ra[j].y, 0] [ra[if j == n1 then 1 else j + 1].x, ra[if j == n1 then 1 else j + 1].y, 0]; d = distance v q
			if d < best then (best = d; mid = (v + q) / 2.0)
			v = [ra[j].x, ra[j].y, 0]; q = clPt v [rb[i].x, rb[i].y, 0] [rb[if i == n2 then 1 else i + 1].x, rb[if i == n2 then 1 else i + 1].y, 0]; d = distance v q
			if d < best then (best = d; mid = (v + q) / 2.0)
		)
		#(best, mid)
	)
	fn scOpenGaps =
	(
		local a, b, za, zb, z, dl, dh, k, m, ok3, n = 0, hit
		for a = 1 to gMs.count do for b = a + 1 to gMs.count do if gMs[a][10] <= 2 and gMs[b][10] <= 2 then
		(
			za = amax #(gMs[a][2], gMs[b][2]); zb = amin #(gMs[a][3], gMs[b][3]); hit = false
			if zb - za > 2.0 then
			(
				dl = scRingGap (scRing gMs[a] (za + 0.3)) (scRing gMs[b] (za + 0.3))
				for z in #(za + (zb - za) * 0.5, zb - 0.3) while not hit do
				(
					dh = scRingGap (scRing gMs[a] z) (scRing gMs[b] z)
					if dl[1] < 0.3 and dh[1] > 0.6 then
					(
						ok3 = false
						for k = 1 to gMs.count do (m = gMs[k]; if k != a and k != b and m[10] <= 2 and z >= m[2] and z <= m[3] then (if inFoot #(scRing m z) dh[2].x dh[2].y then ok3 = true))
						if not ok3 then hit = true
					)
				)
			)
			if hit then n += 1
		)
		n
	)
	fn scCloseGaps =
	(
		local ia, ib, A, B, zlo, zhi, zq, ra, rb, dmin, pa, pb, i, j, v, q, d, ovl, mv, k, r, m, mid, filled, aA, aB
		for ia = 1 to gMs.count do for ib = 1 to gMs.count do if ib != ia and gMs[ia][10] <= 2 and gMs[ib][10] <= 2 then
		(
			A = gMs[ia]; B = gMs[ib]
			aA = abs (polyArea2 A[1]); aB = abs (polyArea2 B[1])
			-- the smaller one moves (ties: the later one)
			if aB < aA or (aB == aA and ib > ia) then
			(
				zlo = amax #(A[2], B[2]); zhi = amin #(A[3], B[3])
				if zhi - zlo > 1.0 then for zq in #(zlo + 0.1, (zlo + zhi) / 2.0, zhi - 0.1) do
				(
					ra = scRing A zq; rb = scRing B zq
					ovl = false
					for v in rb do if inFoot #(ra) v.x v.y then ovl = true
					for v in ra do if inFoot #(rb) v.x v.y then ovl = true
					dmin = 1e9; pa = undefined; pb = undefined
					if not ovl then
					(
						for i = 1 to rb.count do for j = 1 to ra.count do
						(
							v = rb[i]; q = clPt v ra[j] ra[if j == ra.count then 1 else j + 1]; d = distance [v.x, v.y, 0] q
							if d < dmin then (dmin = d; pb = [v.x, v.y, 0]; pa = q)
							v = ra[j]; q = clPt v rb[i] rb[if i == rb.count then 1 else i + 1]; d = distance [v.x, v.y, 0] q
							if d < dmin then (dmin = d; pa = [v.x, v.y, 0]; pb = q)
						)
						if dmin > 0.05 and dmin < 3.0 and pa != undefined then
						(
							mid = (pa + pb) / 2.0; filled = false
							for k = 1 to gMs.count do (m = gMs[k]; if k != ia and k != ib and m[10] <= 2 and zq >= m[2] and zq <= m[3] then (if inFoot #(scRing m zq) mid.x mid.y then filled = true))
							if not filled then
							(
								mv = (normalize (pa - pb)) * (dmin + 0.4)
								for k = 1 to B[1].count do B[1][k] = B[1][k] + [mv.x, mv.y, 0]
								if B[11] != undefined then for r in B[11] do for k = 1 to r.count do r[k] = r[k] + [mv.x, mv.y, 0]
							)
						)
					)
				)
			)
		)
		true
	)
	fn scDesign =
	(
		local plan, holes, H, xs, ys, x0, y0, x1, y1, W, D, C, area, big, entX, ang, tA, cpt, cant = 3.0, cptL = #(0, 1, 2, 3, 4, 5, 7, 8, 9, 10), cpt4 = #(1, 2, 3, 1), sA, sB, k, g, m, bi, nb, cuts, f0, f1, a, L, dd, bc, side = 1.0, bx, bl, sx, gs, kk, a1, a2, h2, m1, m2, t, b, cc, dr, rest, sz, fa, fb, sc, pod, yc, xc, pw, lp, rp, nbU, ax, sgq, onF, nv, f, best, ba, oth, aa, rr, sup, n2, p, hit, q, gp, j, sp0, sp1, rs, ii, pn, pv, outv, tg, ft, hz, okP, mm, manOn = false, rcR, nwW, wAng, wDir, wLen, wDep, fTop, kMid, cOrg, fEg, tc, sh, fE, epD = undefined, nSupM, nHitA, pin, tq, pq, chAx, chPv, chLn, chSh, chAp, chR, chP, chT, chTw, chH, chB, chN, chS, chQ, chZ
		gCross = undefined; gRose = undefined
		gMs = #(); gMsF = #(); gScStr = #(); gSlotPair = #(); gJoints = #(); gBonds = #(); gAudRed = #(); gReg = #(); gFormOn = false; gFormG = false; gFormTilt = false; gSpineK = 0
		plan = gPlans[1][1][1]; holes = #(); for k = 2 to gPlans[1][1].count do append holes gPlans[1][1][k]
		if plan.count < 3 then return false
		H = (levelOf gNF) + (heightOf gNF)
		xs = #(); ys = #(); for p in plan do (append xs p.x; append ys p.y)
		x0 = amin xs; x1 = amax xs; y0 = amin ys; y1 = amax ys; W = x1 - x0; D = y1 - y0
		C = [0, 0, 0]; for p in plan do C += [p.x, p.y, 0]; C /= plan.count
		area = abs (polyArea2 plan)
		big = area > 1500.0 and gNF <= 5
		entX = x0 + W * bEntPos / 100.0
		ang = radAngle(); tA = tan ang
		-- the concept: chosen (Idea list) or by the building type, its height and size, and the idea number
		cpt = cptL[amax #(1, amin #(10, bRConcept))]
		if cpt == 0 then
		(
			if bType == 7 then cpt = 6
			else if gNF >= 10 or bType == 4 then cpt = 5
			else if big then cpt = 7
			else if gNF >= 5 then cpt = 4
			else (kk = ((radRnd 1) * 4.0) as integer; cpt = cpt4[1 + (amin #(3, kk))])
		)
		-- a mosque keeps its identity whatever concept is chosen: the prayer hall straight on the qibla side
		if bType == 7 then cpt = 6
		-- a church keeps its identity: a long nave to the altar, the apse, the bell tower with its cross
		if bType == 8 and holes.count == 0 then cpt = 11
		-- a courtyard stays open through the form: the folded form on the real plan keeps it
		if holes.count > 0 and cpt != 3 and cpt != 6 then (cpt = 3; warn "Radical: the plan has a courtyard; the folded form keeps it open")
		if cpt == 2 and plan.count != 4 then cpt = 3
		-- contrast: one skin for the main bodies, the other for the second ones (solid % decides the main one)
		sA = if bRSolid >= 30.0 then 1 else 2
		sB = 3 - sA
		gFormG = cpt == 2 or cpt == 3 or cpt == 6 or (cpt == 1 and gNF == 1)
		case cpt of
		(
			1:
			(
				-- TURNED BARS: a glass ground floor; one or two bars above, turned against it, one sliding out with a
				-- prow; a leaning blade carries the overhang
				if gNF == 1 then
				(
					g = scMass plan 0.0 H sA 1
					scProw g (if (radRnd 3) < 0.5 then 1 else 2) tA
					scTilt g [0, -1, 0] (tA * 0.8)
					append gMs g
					bx = if (radRnd 4) < 0.5 then x0 - 0.9 else x1 + 0.9
					bl = scMass (scBar [bx, C.y, 0] 0.45 (D + 6.0) (90.0 + ang * 0.5 * (if (radRnd 5) < 0.5 then 1 else -1)) 1.0) 0.0 (H + 3.0) 1 3
					scLean bl [(if bx < C.x then 1.0 else -1.0) * tA * (H + 3.0) * 0.5, 0, 0]
					append gMs bl
				)
				else
				(
					append gMs (scMass plan 0.0 ((levelOf 1) + (heightOf 1)) 2 1)
					nb = if bRBlocks > 0 then (amin #(bRBlocks, gNF - 1)) else (if gNF <= 3 then 1 else 2)
					nb = amax #(1, amin #(2, nb))
					cuts = if nb == 1 then #(gNF) else #(1 + (gNF - 1) / 2, gNF)
					f0 = 2
					for bi = 1 to cuts.count do
					(
						f1 = cuts[bi]
						a = (10.0 + 10.0 * (radRnd (4 + bi))) * (if (radRnd (6 + bi)) < 0.5 then 1.0 else -1.0) * (if bi == 1 then 1.0 else -1.0)
						L = W * (1.05 + 0.2 * (radRnd (8 + bi))); dd = D * (0.55 + 0.2 * (radRnd (10 + bi)))
						cant = amax #(3.0, L * 0.18)
						if bi == 1 then
						(
							side = if (radRnd 12) < 0.5 then 1.0 else -1.0
							bc = [C.x + side * cant, y0 + dd * 0.45, 0]
						)
						else bc = [C.x - side * cant * 0.6, C.y + D * 0.1, 0]
						m = scMass (scBar bc L dd a (if (radRnd (14 + bi)) < 0.5 then 1.0 else 0.65)) (levelOf f0) ((levelOf f1) + (heightOf f1)) (if bi == 1 then sA else sB) 1
						scProw m (if side > 0 then 1 else 2) (tA * (if bi == 1 then 1.2 else 0.8))
						if bi == cuts.count then scTilt m [side, 0, 0] (tan (ang * 0.6))
						append gMs m
						f0 = f1 + 1
					)
					bx = C.x + side * (W / 2.0 + cant * 0.6)
					bl = scMass (scBar [bx, C.y, 0] 0.45 (D * 0.8) 90.0 1.0) 0.0 ((levelOf cuts[1]) + (heightOf cuts[1])) 1 3
					scLean bl [-side * tA * ((levelOf cuts[1]) + (heightOf cuts[1])) * 0.8, 0, 0]
					append gMs bl
				)
			)
			2:
			(
				-- LEANING PAIR: the plan split by a slanted glass slot; the two parts lean away from it, the roofs fall
				-- toward the slot; the lower part leaves a terrace
				sx = x0 + W * (0.4 + 0.2 * (radRnd 6)); gs = 1.6; kk = W * 0.12 * (if (radRnd 7) < 0.5 then 1.0 else -1.0)
				a1 = #([x0, y0, 0], [sx - gs / 2.0, y0, 0], [sx - gs / 2.0 + kk, y1, 0], [x0, y1, 0])
				a2 = #([sx + gs / 2.0, y0, 0], [x1, y0, 0], [x1, y1, 0], [sx + gs / 2.0 + kk, y1, 0])
				h2 = if gNF >= 2 and (radRnd 8) < 0.6 then (levelOf gNF) else H
				m1 = scMass a1 0.0 H sA 1; m2 = scMass a2 0.0 h2 sB 1
				scLean m1 [-tA * H, 0, 0]; scLean m2 [tA * h2 * 0.8, 0, 0]
				scTilt m1 [1, 0, 0] (tA * 0.9); scTilt m2 [-1, 0, 0] (tA * 0.6)
				append gMs m1; append gMs m2
				-- the glass slot follows the lean of the two parts on either side (scSlotFollow, after their moves are fixed);
				-- it runs the full depth, flush with their front and back faces (no notch of air between them)
				append gMs (scMass #([sx - gs / 2.0, y0, 0], [sx + gs / 2.0, y0, 0], [sx + gs / 2.0 + kk, y1, 0], [sx - gs / 2.0 + kk, y1, 0]) 0.0 (H + 0.5) 2 2)
				gSlotPair = #(gMs.count - 2, gMs.count - 1, gMs.count)
			)
			3:
			(
				-- FOLDED: the long faces fold out at a crease and back; the roof falls steeply to one end (a roof that
				-- becomes a wall); a glass prism wedged into its low end
				g = scMass plan 0.0 H sA 1 holes:holes
				g[4] = H * (0.35 + 0.25 * (radRnd 8)); t = tA * g[4] * 1.3
				b = g[1]; cc = [0, 0, 0]; for p in b do cc += p; cc /= b.count
				for k = 1 to b.count do
				(
					g[5][k] = if b[k].y < cc.y then [0, -t, 0] else [0, t * 0.5, 0]
					g[6][k] = if b[k].y < cc.y then [0, -t * 0.2, 0] else [0, t * 0.2, 0]
				)
				dr = if (radRnd 9) < 0.5 then 1.0 else -1.0
				scTilt g [dr, 0, 0] (amin #((tan 40.0), H * 0.8 / (amax #(1.0, W))))
				append gMs g
				if holes.count == 0 then
				(
					bx = if dr > 0 then x0 else x1
					append gMs (scMass (scBar [bx + dr * W * 0.15, C.y + D * 0.1, 0] (W * 0.35) (D * 0.5) (ang * (if (radRnd 10) < 0.5 then 1.0 else -1.0)) 1.0) (if gNF > 1 then (levelOf gNF) else H * 0.5) (H + 2.5) 2 2)
				)
			)
			7:
			(
				-- LONG BARS: a glass base; two or three thick bars across it, turned, sliding past its ends with
				-- prows; the bar over the entrance hangs out in front of it (the canopy is the building)
				append gMs (scMass plan 0.0 ((levelOf 1) + (heightOf 1)) 2 1)
				nb = if bRBlocks > 0 then (amin #(3, amax #(2, bRBlocks))) else (if gNF <= 2 then 2 else 3)
				for bi = 1 to nb do
				(
					L = W * (0.75 + 0.3 * (radRnd (20 + bi))); dd = D * (0.38 + 0.1 * (radRnd (22 + bi)))
					yc = if bi == 1 then y0 + dd * 0.35 else y0 + D * (0.45 + 0.45 * (bi - 1.0) / (amax #(1, nb - 1))) - dd * 0.5
					xc = C.x + W * 0.22 * (if (mod bi 2) == 0 then 1.0 else -1.0) * (radRnd (24 + bi))
					a = (6.0 + 8.0 * (radRnd (26 + bi))) * (if (mod bi 2) == 1 then 1.0 else -1.0)
					if gNF == 1 then m = scMass (scBar [xc, yc, 0] L dd a 0.7) (H - 1.0) (H + 5.0) sA 2
					else m = scMass (scBar [xc, yc, 0] L dd a (if bi == 1 then 0.7 else 1.0)) (levelOf 2) ((levelOf (if (mod bi 2) == 1 then gNF else amax #(2, gNF - 1))) + (heightOf gNF)) (if (mod bi 2) == 1 then sA else sB) 1
					scProw m (if (mod bi 2) == 1 then 1 else 2) (tA * 1.2)
					scTilt m (if (mod bi 2) == 1 then [1, 0, 0] else [-1, 0, 0]) (tan (ang * 0.5))
					append gMs m
				)
			)
			6:
			(
				-- MOSQUE: the prayer hall stays straight on the qibla side; the entrance side folds out over the
				-- entrance; a leaning gate of two blades and a tilted plate marks the entrance on its axis
				g = scMass plan 0.0 H 1 1 holes:holes
				g[4] = H * 0.5; t = tA * g[4]
				b = g[1]; cc = [0, 0, 0]; for p in b do cc += p; cc /= b.count
				-- the folding side: opposite the qibla (1 back, 2 front, 3 left, 4 right)
				ax = if bQibla == 3 or bQibla == 4 then 1 else 2
				sgq = if bQibla == 1 or bQibla == 4 then -1.0 else 1.0
				for k = 1 to b.count do
				(
					onF = if ax == 2 then ((b[k].y - cc.y) * sgq > 0.0) else ((b[k].x - cc.x) * sgq > 0.0)
					nv = if ax == 2 then [0, sgq, 0] else [sgq, 0, 0]
					g[5][k] = if onF then nv * t else [0, 0, 0]
					g[6][k] = if onF then nv * (t * 0.3) else [0, 0, 0]
				)
				append gMs g
				-- the gate stands on the real entrance (the same front edge and position the door takes, any plan shape)
				fEg = pickFront (facadeRings (courtRings gPlans[1][1]))
				if fEg != undefined then
				(
					pw = amax #(bEntW + 3.0, fEg[4] * 0.3)
					tc = amax #(pw / 2.0 + 0.4, amin #(fEg[4] - pw / 2.0 - 0.4, fEg[4] * bEntPos / 100.0))
					lp = tc - pw / 2.0; rp = tc + pw / 2.0
					sh = fEg[3] * (tA * (H + 3.0) * 0.5)
					for bx in #(lp, rp) do
					(
						bl = scMass #(ept fEg (bx - 0.35) 0 (-0.3), ept fEg (bx + 0.35) 0 (-0.3), ept fEg (bx + 0.35) 0 4.0, ept fEg (bx - 0.35) 0 4.0) 0.0 (H + 3.0) 1 3
						scLean bl sh; scTilt bl fEg[3] tA
						append gMs bl
					)
					bl = scMass #((ept fEg (lp - 0.35) 0 (-0.3)) + sh, (ept fEg (rp + 0.35) 0 (-0.3)) + sh, (ept fEg (rp + 0.35) 0 4.0) + sh, (ept fEg (lp - 0.35) 0 4.0) + sh) (H + 2.4) (H + 3.0) 1 3
					scTilt bl fEg[3] tA
					append gMs bl
				)
			)
			8:
			(
				-- RADIAL: a glass ground floor, a tall core in the middle, wings radiating from it (turned, the far
				-- ends leaning out, heights stepping round the core)
				append gMs (scMass plan 0.0 ((levelOf 1) + (heightOf 1)) 2 1)
				if gNF >= 2 then
				(
					rcR = (amin #(W, D)) / 2.0
					cOrg = #(); for k = 0 to 7 do append cOrg [C.x + rcR * 0.32 * (cos (22.5 + 45.0 * k)), C.y + rcR * 0.32 * (sin (22.5 + 45.0 * k)), 0]
					m = scMass cOrg (levelOf 2) (H + (amin #(6.0, H * 0.2))) sA 1
					append gMs m
					nwW = if bRBlocks > 0 then (amax #(3, amin #(5, bRBlocks + 2))) else (3 + (((radRnd 40) * 2.99) as integer))
					for k = 0 to nwW - 1 do
					(
						wAng = 90.0 + k * 360.0 / nwW + ((radRnd (41 + k)) - 0.5) * ang
						wDir = [cos wAng, sin wAng, 0]
						wLen = rcR * 1.05; wDep = rcR * (0.38 + 0.12 * (radRnd (43 + k)))
						fTop = amax #(2, gNF - (mod k 3))
						m = scMass (scBar (C + wDir * (rcR * 0.5)) wLen wDep wAng (if (mod k 2) == 0 then 1.0 else 0.8)) (levelOf 2) ((levelOf fTop) + (heightOf fTop)) (if (mod k 2) == 0 then sB else sA) 1
						scProw m 1 (tA * 0.8)
						if (mod k 2) == 1 then scTilt m wDir (tan (ang * 0.6))
						append gMs m
					)
				)
			)
			9:
			(
				-- ORGANIC: a glass ground floor; bars side by side turning like a fan along the long side of the plan,
				-- their heights in a wave (highest in the middle), each leaning a little more than the one before
				append gMs (scMass plan 0.0 ((levelOf 1) + (heightOf 1)) 2 1)
				if gNF >= 2 then
				(
					nwW = if bRBlocks > 0 then (amax #(3, amin #(6, bRBlocks + 2))) else (4 + (((radRnd 50) * 1.99) as integer))
					kMid = (nwW - 1) / 2.0
					for k = 0 to nwW - 1 do
					(
						wAng = (k - kMid) / (amax #(1.0, kMid)) * ang * 1.2
						bc = if W >= D then [x0 + W * (k + 0.5) / nwW, C.y, 0] else [C.x, y0 + D * (k + 0.5) / nwW, 0]
						wLen = (if W >= D then D else W) * 1.0
						wDep = (if W >= D then W else D) / nwW * 1.05
						fTop = amax #(2, gNF - (((abs (k - kMid)) + 0.5) as integer))
						m = scMass (scBar bc wDep wLen ((if W >= D then 0.0 else 90.0) + wAng) (if (mod k 2) == 0 then 1.0 else 0.85)) (levelOf 2) ((levelOf fTop) + (heightOf fTop)) (if (mod k 2) == 0 then sA else sB) 1
						scLean m ((if W >= D then [1, 0, 0] else [0, 1, 0]) * (tA * ((levelOf fTop) + (heightOf fTop) - (levelOf 2)) * 0.25 * (k - kMid) / (amax #(1.0, kMid))))
						if (abs (k - kMid)) < 0.6 then scTilt m (if W >= D then [0, 1, 0] else [1, 0, 0]) (tan (ang * 0.6))
						append gMs m
					)
				)
			)
			10: scFree plan C W D H ang tA sA sB
			11:
			(
				-- CHURCH: the nave along the long side of the plan, its roof rising to the altar; the apse (a half
				-- round) behind the altar; a slender tower at the front corner, its top cut on a slant, a cross on it
				gFormG = true
				chAx = if D >= W then [0, 1, 0] else [1, 0, 0]; chPv = if D >= W then [1, 0, 0] else [0, 1, 0]
				chLn = amax #(W, D); chSh = amin #(W, D)
				-- the nave: solid, its roof rising gently to the altar (at most a third of its height)
				g = scMass plan 0.0 H 1 1
				scTilt g chAx ((amin #(H * 0.35, 6.0)) / chLn)
				append gMs g
				chAp = C + chAx * (chLn / 2.0 - 0.3); chR = chSh * 0.36; chP = #()
				for k = 0 to 10 do (chT = -90.0 + 18.0 * k; append chP (chAp + chPv * (chR * (sin chT)) + chAx * (chR * (cos chT))))
				append gMs (scMass chP 0.0 (H * 0.72) 1 2)
				-- the tower stands free of the nave (3 m) and rises well over it
				chTw = amax #(3.5, chSh * 0.2); chH = amax #(H * 2.3, H + (amin #(H * 0.35, 6.0)) + 12.0)
				chB = C - chAx * (chLn / 2.0 - chTw / 2.0) + chPv * (chSh / 2.0 + chTw / 2.0 + 3.0)
				-- the rose window over the entrance (the front face of the nave)
				gRose = #(C - chAx * (chLn / 2.0) + [0, 0, H * 0.62], -chAx, amin #(2.6, chSh * 0.16))
				m = scMass (scBar chB chTw chTw (if D >= W then 0.0 else 90.0) 1.0) 0.0 chH 1 2
				scTilt m chAx (tan (ang * 1.2))
				append gMs m
				gCross = chB + [0, 0, chH]
				-- the gestures that make it a church of its idea (two at least, chosen by the idea number): a lantern of
				-- light across the nave at the altar, rising out of the roof; a low side aisle with a roof falling
				-- outward; a glass narthex joining the tower to the nave; a thin canopy cantilevered over the entrance
				chZ = H + (amin #(H * 0.35, 6.0)); chN = 0
				chQ = #((radRnd 701) < 0.7, (radRnd 702) < 0.6, (radRnd 703) < 0.6, bRBlade and (radRnd 704) < 0.6)
				for k = 1 to 4 do if chQ[k] then chN += 1
				if chN < 2 then (chQ[1] = true; chQ[3] = true)
				if chQ[1] then
				(
					m = scMass (scBar (C + chAx * (chLn / 2.0 - 2.4)) chSh 1.8 (if D >= W then 0.0 else 90.0) 1.0) 0.0 (chZ + (amax #(3.0, H * 0.15))) 2 2
					append gMs m
				)
				if chQ[2] then
				(
					chS = if (radRnd 705) < 0.5 then 1.0 else -1.0
					for k in (if chSh > 16.0 and (radRnd 706) < 0.35 then #(1.0, -1.0) else #(chS)) do
					(
						chT = amax #(3.0, chSh * 0.22)
						m = scMass (scBar (C + chAx * (chLn * 0.1) + chPv * (k * (chSh / 2.0 + chT / 2.0 - 0.2))) (chLn * 0.72) chT (if D >= W then 90.0 else 0.0) 1.0) 0.0 (amax #(4.5, H * 0.5)) 1 2
						scTilt m (-chPv * k) (amin #(0.35, (amax #(4.5, H * 0.5)) * 0.25 / chT))
						append gMs m
					)
				)
				if chQ[3] then
				(
					m = scMass (scBar (C - chAx * (chLn / 2.0 - chTw / 2.0) + chPv * (chSh / 2.0 + 1.5)) 3.4 (chTw * 0.8) (if D >= W then 0.0 else 90.0) 1.0) 0.0 (amax #(4.0, H * 0.3)) 2 2
					append gMs m
				)
				if chQ[4] then
				(
					chT = amin #(4.0, chLn * 0.15)
					m = scMass (scBar (C - chAx * (chLn / 2.0 + chT / 2.0 - 0.3)) (chSh * 0.55) chT (if D >= W then 0.0 else 90.0) 1.0) 3.6 3.9 1 3
					scTilt m chAx 0.06
					append gMs m
				)
			)
			default:
			(
				-- STACKED (4) / TOWER (5): blocks of floors turned alternately and slid; towers stand on a glass podium
				-- with a blade beside them; the top block's roof tilts
				f0 = 1
				if cpt == 5 then (pod = amax #(1, amin #(3, gNF / 6)); append gMs (scMass plan 0.0 ((levelOf pod) + (heightOf pod)) 2 1); f0 = pod + 1)
				else (append gMs (scMass plan 0.0 ((levelOf 1) + (heightOf 1)) 2 1); f0 = 2)
				rest = gNF - f0 + 1
				if rest >= 1 then
				(
					nb = if bRBlocks > 0 then (amin #(bRBlocks, rest)) else (if rest >= 9 then 3 else if rest >= 4 then 2 else 1)
					sz = rest / (nb as float)
					for bi = 0 to nb - 1 do
					(
						fa = f0 + ((bi * sz + 0.5) as integer); fb = f0 + (((bi + 1) * sz + 0.5) as integer) - 1
						fb = amax #(fa, amin #(gNF, fb)); if bi == nb - 1 then fb = gNF
						sc = if cpt == 5 then 0.78 else 0.95
						a = ang * (0.5 + 0.5 * (radRnd (30 + bi))) * (if (mod bi 2) == 0 then 1.0 else -1.0)
						bc = [C.x + W * 0.1 * (if (mod bi 2) == 0 then 1.0 else -1.0), C.y + D * 0.08 * (if (radRnd (32 + bi)) < 0.5 then 1.0 else -1.0), 0]
						m = scMass (scBar bc (W * sc * (if (mod bi 2) == 1 then 1.1 else 0.9)) (D * sc * (if (mod bi 2) == 1 then 0.9 else 1.1)) a (if (radRnd (34 + bi)) < 0.4 then 0.75 else 1.0)) (levelOf fa) ((levelOf fb) + (heightOf fb)) (if (mod bi 2) == 0 then sA else sB) 1
						if cpt == 5 then scLean m [tA * ((levelOf fb) + (heightOf fb) - (levelOf fa)) * 0.3 * (if (mod bi 2) == 0 then 1.0 else -1.0), 0, 0]
						else scProw m (if (mod bi 2) == 0 then 1 else 2) tA
						if bi == nb - 1 then scTilt m (if (radRnd 15) < 0.5 then [0, 1, 0] else [1, 0, 0]) (tan ang)
						append gMs m
					)
				)
				if cpt == 5 then
				(
					bx = if (radRnd 16) < 0.5 then x0 - 0.6 else x1 + 0.6
					bl = scMass #([bx - 0.4, C.y - D * 0.35, 0], [bx + 0.4, C.y - D * 0.35, 0], [bx + 0.4, C.y + D * 0.35, 0], [bx - 0.4, C.y + D * 0.35, 0]) 0.0 (H + (amin #(8.0, H * 0.15))) 1 3
					scLean bl [0, tA * H * 0.15, 0]
					append gMs bl
				)
			)
		)
		-- blade walls and gates only when you ask for them (Blade walls); otherwise the composition stands on its bodies
		if not bRBlade then (aa = #(); for m in gMs do if m[10] != 3 then append aa m; gMs = aa)
		-- your own masses: the objects you placed replace the concept (their leans, prows and tilted tops are kept)
		manOn = false
		if bRManual then
		(
			mm = scManual()
			if mm.count > 0 then
			(
				gMs = mm; cpt = 0; manOn = true; gFormG = false
				for m in gMs do if m[10] <= 2 and m[2] < 0.5 then gFormG = true
			)
			else warn "Radical: no object picked as your masses (the concept was used)"
		)
		gMsC = cpt
		-- the roof choice: flat everywhere (roof items, domes, shells need it), or the top bodies tilted
		if bRRoof == 2 or bDomeOn or bShellType > 1 then (for m in gMs do (if m[10] <= 2 then m[7] = [0, 0, 0]))
		else if bRRoof == 3 then for m in gMs do if m[10] <= 2 and m[3] >= H - 0.05 and (length m[7]) < 0.01 then scTilt m [0, 1, 0] (tan (ang * 0.6))
		if not manOn then for m in gMs do scFix m
		if not manOn then scSlotFollow()
		-- a tilted roof rises at most a floor and a half (never a ramp tens of metres high on a long body)
		if not manOn then for m in gMs do if (length m[7]) > 0.01 then
		(
			sp0 = 1e9; sp1 = -1e9
			for p in (scRing m m[3]) do (sp0 = amin #(sp0, dot p m[7]); sp1 = amax #(sp1, dot p m[7]))
			rs = amax #(2.5, amin #(0.6 * (m[3] - m[2]), 7.0))
			if (sp1 - sp0) * m[8] > rs then m[8] = rs / (amax #(0.1, sp1 - sp0))
		)
		if not manOn then
		(
			-- a small building (a kiosk, a pod, under 80 m2) carries one body: the plan itself, one gesture (a prow
			-- and a falling roof); several bodies, blades and slots on a few square metres read as nonsense
			if area < 80.0 then
			(
				g = scMass plan 0.0 H sA 1 holes:holes
				scProw g (if (radRnd 3) < 0.5 then 1 else 2) (tA * 0.6)
				if bRRoof != 2 and not bDomeOn and bShellType <= 1 then scTilt g [0, -1, 0] (tA * 0.6)
				scFix g
				gMs = #(g); gSpineK = 0; gFormG = true
			)
			-- bodies never stand a narrow slit apart (a gap under 3 m reads as a split, unbuilt building): the smaller
			-- one moves in to touch the other; a gap that a third body fills (a glass slot) is kept
			scCloseGaps()
			-- the bond of touching bodies (the rule every composition obeys): where two bodies stand face to face, the
			-- face of the smaller one moves with the face of the larger at every height, so they lean together and no
			-- gap can open between them
			scBond()
			-- what a bond cannot carry (a corner held by two bodies, a face that would fold the body in on itself): a glass
			-- joint between the two faces, up to the lower roof
			scJoints()
		)
		gFormG = gFormG or (gMs.count == 1 and gMs[1][2] < 0.5)
		-- the floors: each level belongs to the mass that holds it (largest section): its plan is the floor plan
		for f = 1 to gNF do
		(
			best = 0; ba = 0.0; oth = #()
			for k = 1 to gMs.count do if gMs[k][10] == 1 and (levelOf f) >= gMs[k][2] - 0.01 and (levelOf f) + (heightOf f) <= gMs[k][3] + 0.01 then
			(
				aa = abs (polyArea2 (scRing gMs[k] (levelOf f)))
				append oth k
				if aa > ba then (ba = aa; best = k)
			)
			-- the spine of a free composition holds every floor it reaches (the stairs run through it)
			if gSpineK > 0 and gSpineK <= gMs.count and (findItem oth gSpineK) > 0 then best = gSpineK
			aa = #(); for k in oth do (if k != best then append aa k); oth = aa
			append gMsF #(best, oth)
			if best > 0 then (rr = scRingsIn gMs[best] (levelOf f); gPlans[f] = #(rr, fPieces rr))
			else warn ("Radical: floor " + (f as string) + " is outside every body (kept as its plan)")
		)
		-- structural plausibility: a corner of a body that nothing carries gets a support (Supports group: none, an
		-- inclined column, a V pair, a vertical column, a leaning blade wall; its section and size); a body standing
		-- out more than half beyond what carries it is named in the Notes (it needs an engineering check)
		for m in gMs do if m[10] <= 2 and m[2] > 0.5 then
		(
			sup = 0; n2 = 0; nSupM = 0
			-- a body that nothing carries at all gets its supports anyway (structure); otherwise they are your choice
			nHitA = 0
			for ii = 1 to m[1].count do (p = m[1][ii]; hit = false; for q in gMs do if q != m and q[10] <= 2 and q[2] < m[2] - 0.05 and q[3] >= m[2] - 0.05 and not hit then if inFoot (scRings q (m[2] - 0.05)) p.x p.y then hit = true; if hit then nHitA += 1)
			for ii = 1 to m[1].count do
			(
				p = m[1][ii]; n2 += 1; hit = false
				for q in gMs do if q != m and q[10] <= 2 and q[2] < m[2] - 0.05 and q[3] >= m[2] - 0.05 and not hit then if inFoot (scRings q (m[2] - 0.05)) p.x p.y then hit = true
				if hit then sup += 1
				else if gSafe == 0 and (bRStr or nHitA == 0) then
				(
					pn = m[1][if ii == m[1].count then 1 else ii + 1]; pv = m[1][if ii == 1 then m[1].count else ii - 1]
					outv = normalize ([p.x, p.y, 0] - [C.x, C.y, 0]); tg = normalize [-outv.y, outv.x, 0]
					hz = m[2] - 0.05
					ft = case bRStrT of
					(
						3: [p.x, p.y, 0] - outv * (bRStrD + 0.3)
						default: [p.x, p.y, 0] + outv * (amin #(bRStrO, m[2] * 0.6))
					)
					-- never in front of the entrance (the real entrance edge); a foot that lands on a lower body (a
					-- podium) stands on its roof; inside a body that rises past the overhang: no support there
					if epD == undefined then (fE = pickFront (facadeRings (courtRings gPlans[1][1])); epD = if fE != undefined then ept fE (fE[4] * bEntPos / 100.0) 0 0.0 else [entX, y0, 0])
					okP = (distance [ft.x, ft.y, 0] [epD.x, epD.y, 0]) > bEntW / 2.0 + 2.5
					for q in gMs do if okP and q != m and q[10] <= 2 and q[2] < m[2] - 0.05 and (inFoot (scRings q (amax #(q[2], amin #(q[3], m[2])) - 0.05)) ft.x ft.y) then
					(
						if q[3] < m[2] - 1.0 then ft = [ft.x, ft.y, amax #(ft.z, scTopZ q ft (scMn q))] else okP = false
					)
					-- a short cantilever (carried 2.5 m inside the corner) needs no support; a support rises at least
					-- 2.5 m (no flat stub out of a face); it never runs through a body; at most 4 for one body
					pin = [p.x, p.y, 0] + (normalize ([C.x, C.y, 0] - [p.x, p.y, 0])) * 2.5
					for q in gMs do if okP and q != m and q[10] <= 2 and q[2] < m[2] - 0.05 and q[3] >= m[2] - 0.05 and (inFoot (scRings q (m[2] - 0.05)) pin.x pin.y) then okP = false
					if okP and hz - ft.z < 2.5 then okP = false
					-- (checked all along it, with 0.8 m of clearance: a support never runs through a face nor stands
					-- pressed against one, a leaning face included)
					if okP then for tq in #(0.05, 0.15, 0.25, 0.35, 0.45, 0.55, 0.65, 0.75, 0.85, 0.95) do
					(
						pq = ft + ([p.x, p.y, hz] - ft) * tq
						for q in gMs do if okP and q != m and q[10] <= 2 and pq.z > q[2] + 0.05 and pq.z < q[3] - 0.05 then
						(
							rr = scRing q pq.z
							if (inFoot #(rr) pq.x pq.y) then okP = false
							else for kk = 1 to rr.count do if okP and (segDist pq rr[kk] rr[if kk == rr.count then 1 else kk + 1]) < 0.8 then okP = false
						)
					)
					if okP and nSupM >= 4 then okP = false
					if okP then nSupM += 1
					if okP then case bRStrT of
					(
						2: (append gScStr #(ft, [p.x, p.y, hz] + (normalize (pn - p)) * 1.8, 1); append gScStr #(ft, [p.x, p.y, hz] + (normalize (pv - p)) * 1.8, 1))
						3: append gScStr #(ft, [ft.x, ft.y, hz], 1)
						4: append gScStr #(ft, [p.x, p.y, hz], 2, tg)
						default: append gScStr #(ft, [p.x, p.y, hz], 1)
					)
				)
			)
			if n2 > 0 and sup * 2 < n2 then warn ("Radical: a body stands out more than half beyond what carries it (" + (if bRStr then "supports added; " else "no supports; ") + "needs an engineering check)")
		)
		gFormOn = true
	)
	-- the point of face a0 a1 b1 b0 at u along it and height z (z >= 1e8: on the top edge)
	fn scFP a0 a1 b1 b0 u z =
	(
		local A = a0 + (a1 - a0) * u, B = b0 + (b1 - b0) * u, v
		v = if z >= 1e8 then 1.0 else if z <= -1e8 then 0.0 else (if (B.z - A.z) < 0.001 then 0.0 else amax #(0.0, amin #(1.0, (z - A.z) / (B.z - A.z))))
		A + (B - A) * v
	)
	fn scUV a0 a1 b1 b0 u v = (local A = a0 + (a1 - a0) * u, B = b0 + (b1 - b0) * u; A + (B - A) * v)
	-- the openings cut out of a face: the entrance (cut into the form) and the doors onto terraces: #(u0, u1, z0, z1)
	-- the spans of the front doors: the main one and those of the other houses (kind 5 in gXE)
	fn entSpans =
	(
		local out = #(#(gEntT0, gEntT1)), x
		for x in gXE do if x[4] == 5 then append out #(x[2], x[3])
		out
	)
	-- a point of face a0 a1 b1 b0 at height z that lies on the line t (along gFront): a vertical line drawn on a face
	-- that leans or slides sideways
	fn faceAtT a0 a1 b1 b0 t z =
	(
		local A = scFP a0 a1 b1 b0 0.0 z, B = scFP a0 a1 b1 b0 1.0 z, g1 = [gFront[1].x, gFront[1].y, 0], ta, tb, p
		ta = dot ([A.x, A.y, 0] - g1) gFront[2]; tb = dot ([B.x, B.y, 0] - g1) gFront[2]
		p = if (abs (tb - ta)) < 0.01 then A else scFP a0 a1 b1 b0 ((t - ta) / (tb - ta)) z
		[p.x, p.y, z]
	)
	-- the opening of a door in a face (u0, u1 along the face): wide enough for the vertical door jambs t0..t1 at every
	-- height up to zH, on a face that slides sideways or narrows too (the door never stands behind the face)
	fn entHoleU a0 a1 b1 b0 tj0 tj1 zH =
	(
		local g1 = [gFront[1].x, gFront[1].y, 0], z, A, B, ta, tb, u0 = 1e9, u1 = -1e9
		for z in #(a0.z, zH) do
		(
			A = scFP a0 a1 b1 b0 0.0 z; B = scFP a0 a1 b1 b0 1.0 z
			ta = dot ([A.x, A.y, 0] - g1) gFront[2]; tb = dot ([B.x, B.y, 0] - g1) gFront[2]
			if (abs (tb - ta)) > 0.01 then (u0 = amin #(u0, (tj0 - ta) / (tb - ta)); u1 = amax #(u1, (tj1 - ta) / (tb - ta)))
		)
		#(u0, u1)
	)
	fn scHoles a0 a1 b0 b1 m =
	(
		local out = #(), L = distance [a0.x, a0.y, 0] [a1.x, a1.y, 0], ef, tA0, u0, u1, d, z, p0, p1, Lz, t0, zH, sp
		if L < 0.2 then return out
		ef = normalize ([a1.x, a1.y, 0] - [a0.x, a0.y, 0])
		if gFormG and m[2] < 0.5 and gFront != undefined and gEnt != 5 and (dot ef gFront[2]) > 0.99 and (abs (dot ([a0.x, a0.y, 0] - gFront[1]) gFront[3])) < 0.9 then
		(
			tA0 = dot ([a0.x, a0.y, 0] - gFront[1]) gFront[2]
			zH = (levelOf 1) + bSlabT + (entDH()) + 0.6
			-- the main door and the doors of the other houses (twin villa / townhouses)
			for sp in (entSpans()) do
			(
				local hu = entHoleU a0 a1 b1 b0 (sp[1] - 0.3) (sp[2] + 0.3) zH
				u0 = hu[1]; u1 = hu[2]
				if u1 > 0.0 and u0 < 1.0 then append out #(amax #(0.0, u0), amin #(1.0, u1), -1e9, zH)
			)
		)
		for d in gTerrDoor do if formFloor d[1] then
		(
			z = levelOf d[1]
			if z > a0.z + 0.05 and z < (amin #(b0.z, b1.z)) - 0.5 then
			(
				p0 = scFP a0 a1 b1 b0 0.0 z; p1 = scFP a0 a1 b1 b0 1.0 z
				Lz = distance p0 p1
				if Lz > 0.2 and (dot (normalize (p1 - p0)) (normalize d[3])) > 0.999 and (abs (fCross (normalize (p1 - p0)) ([d[2].x, d[2].y, 0] - [p0.x, p0.y, 0]))) < 0.15 then
				(
					t0 = (dot ([d[2].x, d[2].y, 0] - [p0.x, p0.y, 0]) (normalize (p1 - p0))) + d[4]
					u0 = t0 / Lz; u1 = (t0 + d[5] - d[4]) / Lz
					if u1 > 0.0 and u0 < 1.0 then append out #(amax #(0.0, u0), amin #(1.0, u1), z, z + bSlabT + 2.5)
				)
			)
		)
		out
	)
	-- one part of a face (u0..u1, z0..z1): solid panels with tall slots, or glass with mullions
	-- horizontal bands: solid bands with a glass band between them (slots on) or one solid piece (slots off)
	fn scBands a0 a1 b1 b0 ua ub z0 z1 nOu mid =
	(
		local um = (ua + ub) / 2.0, zLo = (scFP a0 a1 b1 b0 um z0).z, zHi = (scFP a0 a1 b1 b0 um z1).z, nb, st, k, zs, ze, zm, sh = nOu * 0.12
		nb = amax #(1, ((zHi - zLo) / 1.4 + 0.5) as integer); st = (zHi - zLo) / nb
		if not bRSlots then (polyExtrude mid #((scFP a0 a1 b1 b0 ua z0), (scFP a0 a1 b1 b0 ub z0), (scFP a0 a1 b1 b0 ub z1), (scFP a0 a1 b1 b0 ua z1)) (-nOu) 0.25; return true)
		for k = 0 to nb - 1 do
		(
			zs = if k == 0 then z0 else zLo + k * st
			ze = if k == nb - 1 then z1 else zLo + (k + 1) * st
			zm = zLo + k * st + st * 0.7
			polyExtrude mid #((scFP a0 a1 b1 b0 ua zs), (scFP a0 a1 b1 b0 ub zs), (scFP a0 a1 b1 b0 ub zm), (scFP a0 a1 b1 b0 ua zm)) (-nOu) 0.25
			polyExtrude 2 #((scFP a0 a1 b1 b0 ua zm) - sh, (scFP a0 a1 b1 b0 ub zm) - sh, (scFP a0 a1 b1 b0 ub ze) - sh, (scFP a0 a1 b1 b0 ua ze) - sh) (-nOu) 0.03
			-- the solid closes behind the glass band (no hole through the wall)
			polyExtrude mid #((scFP a0 a1 b1 b0 ua zm) - sh * 2.0, (scFP a0 a1 b1 b0 ub zm) - sh * 2.0, (scFP a0 a1 b1 b0 ub ze) - sh * 2.0, (scFP a0 a1 b1 b0 ua ze) - sh * 2.0) (-nOu) 0.01
		)
		true
	)
	-- a perforated panel: the solid piece, and small glass squares punched in a grid (at most 300 per piece)
	fn scPerf a0 a1 b1 b0 ua ub z0 z1 nOu mid =
	(
		local L = distance [a0.x, a0.y, 0] [a1.x, a1.y, 0], um = (ua + ub) / 2.0, zLo = (scFP a0 a1 b1 b0 um z0).z, zHi = (scFP a0 a1 b1 b0 um z1).z, nu, nz, i, k, u, z, p, cnt = 0, gp = 0.6
		polyExtrude mid #((scFP a0 a1 b1 b0 ua z0), (scFP a0 a1 b1 b0 ub z0), (scFP a0 a1 b1 b0 ub z1), (scFP a0 a1 b1 b0 ua z1)) (-nOu) 0.25
		if not bRSlots then return true
		nu = amax #(1, ((ub - ua) * L / gp) as integer); nz = amax #(1, ((zHi - zLo) / gp) as integer)
		for i = 0 to nu - 1 do for k = 0 to nz - 1 do if cnt < 300 then
		(
			u = ua + (ub - ua) * (i + 0.5) / nu; z = zLo + (zHi - zLo) * (k + 0.5) / nz
			if (mod (i + k) 2) == 0 or (radRnd (300 + i * 7 + k)) < 0.35 then
			(
				p = scFP a0 a1 b1 b0 u z
				rod 2 (p - nOu * 0.01) (p + nOu * 0.015) 0.11
				cnt += 1
			)
		)
		true
	)
	fn scPart a0 a1 b1 b0 u0 u1 z0 z1 skin nOu =
	(
		local L = distance a0 a1, n, j, ua, ub, us, mid = radMat bRMat, q, sh, md
		if (u1 - u0) * L < 0.05 then return false
		-- nothing left between the two heights (an opening reaching the top of the face)
		if ((scFP a0 a1 b1 b0 u0 z1).z - (scFP a0 a1 b1 b0 u0 z0).z) < 0.05 and ((scFP a0 a1 b1 b0 u1 z1).z - (scFP a0 a1 b1 b0 u1 z0).z) < 0.05 then return false
		-- the rhythm of the strips grows with the face (a long face keeps a calm rhythm, no moire)
		md = if L < 20.0 then 1.6 else amin #(4.0, 1.6 + (L - 20.0) * 0.04)
		n = amax #(1, ((u1 - u0) * L / md + 0.5) as integer)
		for j = 0 to n - 1 do
		(
			ua = u0 + (u1 - u0) * j / n; ub = u0 + (u1 - u0) * (j + 1) / n
			if skin == 1 and bRPat == 2 then scBands a0 a1 b1 b0 ua ub z0 z1 nOu mid
			else if skin == 1 and bRPat == 3 then scPerf a0 a1 b1 b0 ua ub z0 z1 nOu mid
			else if skin == 1 and bRPat == 4 then
			(
				-- displaced panels: each strip steps out by its own depth (the back stays in the wall)
				sh = nOu * (bRDisp * (radRnd (200 + j + ((ua * 997.0) as integer))))
				q = #((scFP a0 a1 b1 b0 ua z0) + sh, (scFP a0 a1 b1 b0 ub z0) + sh, (scFP a0 a1 b1 b0 ub z1) + sh, (scFP a0 a1 b1 b0 ua z1) + sh)
				polyExtrude mid q (-nOu) (0.25 + (length sh))
			)
			else if skin == 1 then
			(
				us = ua + (ub - ua) * 0.72
				polyExtrude mid #((scFP a0 a1 b1 b0 ua z0), (scFP a0 a1 b1 b0 us z0), (scFP a0 a1 b1 b0 us z1), (scFP a0 a1 b1 b0 ua z1)) (-nOu) 0.25
				q = #((scFP a0 a1 b1 b0 us z0), (scFP a0 a1 b1 b0 ub z0), (scFP a0 a1 b1 b0 ub z1), (scFP a0 a1 b1 b0 us z1))
				if bRSlots then (sh = nOu * 0.12; polyExtrude 2 #(q[1] - sh, q[2] - sh, q[3] - sh, q[4] - sh) (-nOu) 0.03) else polyExtrude mid q (-nOu) 0.25
			)
			else
			(
				polyExtrude 2 #((scFP a0 a1 b1 b0 ua z0), (scFP a0 a1 b1 b0 ub z0), (scFP a0 a1 b1 b0 ub z1), (scFP a0 a1 b1 b0 ua z1)) (-nOu) 0.03
				rod 3 ((scFP a0 a1 b1 b0 ua z0) + nOu * 0.03) ((scFP a0 a1 b1 b0 ua z1) + nOu * 0.03) 0.04
			)
		)
		if skin != 1 then rod 3 ((scFP a0 a1 b1 b0 u1 z0) + nOu * 0.03) ((scFP a0 a1 b1 b0 u1 z1) + nOu * 0.03) 0.04
	)
	-- a solid face with slashes: long glass cuts slanting with the angle of the form, solid pieces between
	fn scSlash a0 a1 b1 b0 nOu sk =
	(
		local L = distance [a0.x, a0.y, 0] [a1.x, a1.y, 0], hf = ((b0.z + b1.z) / 2.0) - a0.z, n, w, s, k, lo, hi, uc, lb = #(), rb = #(), mid = radMat bRMat, pa, pb, sh
		n = amax #(1, (L / 7.0) as integer); w = 0.75 / (amax #(0.1, L))
		s = (amin #(0.3, (tan (radAngle())) * hf / (amax #(0.1, L)))) * sk
		lo = 0.06 + w / 2.0 + (amax #(0.0, -s)); hi = 0.94 - w / 2.0 - (amax #(0.0, s))
		if hi <= lo or L < 3.0 then return false
		for k = 1 to n do
		(
			uc = lo + (hi - lo) * (if n == 1 then 0.5 else (k - 1.0) / (n - 1.0))
			append lb uc; append rb (uc + w)
		)
		-- the solid pieces: from the left end to the first cut, between the cuts, from the last cut to the right end
		pa = #(0.0, 0.0)
		for k = 1 to n + 1 do
		(
			pb = if k <= n then #(lb[k] - w / 2.0, lb[k] - w / 2.0 + s) else #(1.0, 1.0)
			polyExtrude mid #((scUV a0 a1 b1 b0 pa[1] 0.0), (scUV a0 a1 b1 b0 pb[1] 0.0), (scUV a0 a1 b1 b0 pb[2] 1.0), (scUV a0 a1 b1 b0 pa[2] 1.0)) (-nOu) 0.25
			if k <= n then
			(
				sh = nOu * 0.12
				polyExtrude 2 #((scUV a0 a1 b1 b0 pb[1] 0.0) - sh, (scUV a0 a1 b1 b0 (pb[1] + w) 0.0) - sh, (scUV a0 a1 b1 b0 (pb[2] + w) 1.0) - sh, (scUV a0 a1 b1 b0 pb[2] 1.0) - sh) (-nOu) 0.03
				pa = #(pb[1] + w, pb[2] + w)
			)
		)
		true
	)
	-- one face: the openings (entrance, terrace doors) are left out; the rest is the skin of the mass
	fn scFace a0 a1 b1 b0 skin nOu holes useSlash sk =
	(
		local us = #(0.0, 1.0), h, k, ua, ub, zr, cut, z0, i, j, tq, u2, q, hd, q0, q1, q2, q3, sh2, zd0, zd1, um
		if (distance a0 a1) < 0.05 or (distance a0 b0) < 0.05 then return false
		if holes.count == 0 and skin == 1 and useSlash then (if scSlash a0 a1 b1 b0 nOu sk then return true)
		for h in holes do (append us h[1]; append us h[2])
		u2 = #(); for q in us do append u2 ((floor (q * 10000.0 + 0.5)) / 10000.0); us = makeUniqueArray u2
		sort us
		for k = 1 to us.count - 1 do if us[k + 1] - us[k] > 0.0005 then
		(
			ua = us[k]; ub = us[k + 1]
			-- the heights of this column that stay closed (bottom .. top minus the openings over the whole column)
			cut = #(); for h in holes do (if h[1] <= ua + 0.0005 and h[2] >= ub - 0.0005 then append cut #(h[3], h[4]))
			for i = 2 to cut.count do (j = i; while j > 1 and cut[j - 1][1] > cut[j][1] do (tq = cut[j]; cut[j] = cut[j - 1]; cut[j - 1] = tq; j -= 1))
			z0 = -1e9
			for h in cut do (if h[1] > z0 + 0.05 then scPart a0 a1 b1 b0 ua ub z0 h[1] skin nOu; z0 = amax #(z0, h[2]))
			scPart a0 a1 b1 b0 ua ub z0 1e9 skin nOu
		)
		-- the doors onto the terraces sit in their openings, in the plane of the face (also on a leaning face)
		sh2 = nOu * 0.08
		for hd in holes do if hd[3] > -1e8 then
		(
			zd0 = hd[3] + bSlabT; zd1 = zd0 + 2.4; um = (hd[1] + hd[2]) / 2.0
			q0 = scFP a0 a1 b1 b0 hd[1] hd[3]; q1 = scFP a0 a1 b1 b0 hd[2] hd[3]; q2 = scFP a0 a1 b1 b0 hd[2] hd[4]; q3 = scFP a0 a1 b1 b0 hd[1] hd[4]
			polyExtrude 2 #(q0 - sh2, q1 - sh2, q2 - sh2, q3 - sh2) (-nOu) 0.03
			rod 3 ((scFP a0 a1 b1 b0 hd[1] zd0) - sh2) ((scFP a0 a1 b1 b0 hd[1] zd1) - sh2) 0.05
			rod 3 ((scFP a0 a1 b1 b0 hd[2] zd0) - sh2) ((scFP a0 a1 b1 b0 hd[2] zd1) - sh2) 0.05
			rod 3 ((scFP a0 a1 b1 b0 um zd0) - sh2) ((scFP a0 a1 b1 b0 um zd1) - sh2) 0.035
			rod 3 ((scFP a0 a1 b1 b0 hd[1] zd1) - sh2) ((scFP a0 a1 b1 b0 hd[2] zd1) - sh2) 0.05
		)
		true
	)
	-- a blade: a closed thin solid (dark metal or the solid material)
	fn scBlade m =
	(
		local n = m[1].count, top = scTop m, i, j, a, b, mid = if bRMat == 1 then 3 else radMat bRMat, cc = [0, 0, 0], bt
		for i = 1 to n do cc += top[i]; cc /= n
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			a = (scPt m i m[2]) + [0, 0, m[2]]; b = (scPt m j m[2]) + [0, 0, m[2]]
			addQuad a b top[j] top[i] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid ((a + b) / 2.0 - [cc.x, cc.y, (a.z + b.z) / 2.0])
		)
		polyExtrude mid top [0, 0, 1] 0.02
		if m[2] > 0.01 then (bt = #(); for i = 1 to n do append bt ((scPt m i m[2]) + [0, 0, m[2]]); polyExtrude mid bt [0, 0, -1] 0.02)
	)
	-- the space in front of a front door (the door, its steps, its canopy) as #(t0, t1, o1, z1) along gFront
	fn doorZones =
	(
		local out = #(), sp, zT = (levelOf 1) + bSlabT + (entDH()) + 1.2
		if gFront == undefined then return out
		for sp in (entSpans()) do append out #(sp[1] - 1.3, sp[2] + 1.3, 4.5, zT)
		out
	)
	fn inDoorZone p zs =
	(
		local t = dot ([p.x, p.y, 0] - [gFront[1].x, gFront[1].y, 0]) gFront[2], o = dot ([p.x, p.y, 0] - [gFront[1].x, gFront[1].y, 0]) gFront[3], z, hit = false
		for z in zs do if not hit and t > z[1] and t < z[2] and o > -1.0 and o < z[3] and p.z < z[4] then hit = true
		hit
	)
	fn strutHitsDoor a b =
	(
		local zs = doorZones(), k, hit = false
		for k = 0 to 12 do if not hit and (inDoorZone (a + (b - a) * (k / 12.0)) zs) then hit = true
		hit
	)
	-- the foot of a support moved along the front just past the door zone (the nearer side), or undefined
	fn strutClearFoot a b =
	(
		local zs = doorZones(), z, t = dot ([a.x, a.y, 0] - [gFront[1].x, gFront[1].y, 0]) gFront[2], best = undefined, bdS = 1e9, c, d
		for z in zs do for c in #(z[1] - 0.2, z[2] + 0.2) do
		(
			d = abs (c - t)
			if d < bdS and d < 6.0 and not (strutHitsDoor (a + gFront[2] * (c - t)) b) then (bdS = d; best = a + gFront[2] * (c - t))
		)
		best
	)
	-- the entrance cut into the form (forms that start from the ground): a recess with the door at its back,
	-- side walls and a head that reaches the face above
	fn scEntrance1 =
	(
		local eg = gFront, t0 = gEntT0, t1 = gEntT1, rd = 1.6, zf, zh, zTop, eg2, oT = 0.0, m, k, i, j, a0, a1, b0, b1, p, top, found = false, L, hu, u0, u1, oA0, oA1, oB0, oB1, iA0, iA1, iB0, iB1, fl, mF, tJ0, tJ1, oMin, nF, fmid, fth, pts, q, pk, side
		if eg == undefined or gEnt == 5 then return false
		zf = (levelOf 1) + bSlabT; zh = zf + (entDH()); zTop = zh + 0.6
		-- a small building (a kiosk, a pod): a shallow recess (a quarter of its depth at most)
		L = 0.0; for p in gPlans[1][1][1] do L = amax #(L, dot ([p.x, p.y, 0] - eg[1]) (-eg[3]))
		rd = amin #(1.6, amax #(0.4, L * 0.25))
		-- the face that holds the door (the same face scHoles opened): its corners
		for m in gMs do if not found and m[2] < 0.5 and m[10] <= 2 then for i = 1 to m[1].count do if not found then
		(
			j = if i == m[1].count then 1 else i + 1
			a0 = scPt m i m[2]; a1 = scPt m j m[2]
			if (dot (normalize (a1 - a0)) eg[2]) > 0.99 and (abs (dot (a0 - eg[1]) eg[3])) < 0.9 then
			(
				found = true; mF = m
				a0 = a0 + [0, 0, m[2]]; a1 = a1 + [0, 0, m[2]]
				if m[4] > m[2] + 0.05 and m[4] < m[3] - 0.05 then (b0 = (scPt m i m[4]) + [0, 0, m[4]]; b1 = (scPt m j m[4]) + [0, 0, m[4]])
				else (top = scTop m; b0 = top[i]; b1 = top[j])
			)
		)
		tJ0 = t0 - 0.3; tJ1 = t1 + 0.3
		if found then
		(
			-- the same opening scHoles cut (wide enough for vertical jambs on a face that leans or slides sideways)
			hu = entHoleU a0 a1 b1 b0 tJ0 tJ1 zTop
			u0 = amax #(0.0, hu[1]); u1 = amin #(1.0, hu[2])
			if (u1 - u0) * (distance [a0.x, a0.y, 0] [a1.x, a1.y, 0]) < 1.0 then found = false
		)
		if found then
		(
			-- the recess stands upright whatever the face does: its jambs are vertical lines on the face (a face that
			-- leans out or in, or slides sideways), the side walls and the head run straight in from there to the door
			oA0 = faceAtT a0 a1 b1 b0 tJ0 0.0; oA1 = faceAtT a0 a1 b1 b0 tJ0 zTop
			oB0 = faceAtT a0 a1 b1 b0 tJ1 0.0; oB1 = faceAtT a0 a1 b1 b0 tJ1 zTop
			-- a face leaning in deeper than the recess: the door goes deeper (never in front of the face)
			oMin = amin #(dot (oA1 - eg[1]) eg[3], dot (oB1 - eg[1]) eg[3], dot (oA0 - eg[1]) eg[3], dot (oB0 - eg[1]) eg[3])
			rd = amax #(rd, 0.4 - oMin)
			iA0 = ept eg tJ0 0.0 (-rd); iA1 = ept eg tJ0 zTop (-rd)
			iB0 = ept eg tJ1 0.0 (-rd); iB1 = ept eg tJ1 zTop (-rd)
			addQuad oA0 iA0 iA1 oA1 [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 eg[2]
			addQuad iB0 oB0 oB1 iB1 [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 (-eg[2])
			addQuad oA1 iA1 iB1 oB1 [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 [0, 0, -1]
			-- the back wall beside the door (from the side walls to the door frame), up to the head
			addQuad iA0 (ept eg t0 0.0 (-rd)) (ept eg t0 zTop (-rd)) iA1 [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 eg[3]
			addQuad (ept eg t1 0.0 (-rd)) iB0 iB1 (ept eg t1 zTop (-rd)) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 1 eg[3]
			-- the floor of the recess, from the face to the back
			fl = #(faceAtT a0 a1 b1 b0 tJ0 zf, faceAtT a0 a1 b1 b0 tJ1 zf, ept eg tJ1 zf (-rd), ept eg tJ0 zf (-rd))
			for k = 1 to 4 do fl[k].z = zf
			polyExtrude 6 fl [0, 0, -1] zf
			-- where the face slides past the jambs, the part of the opening beside them is closed by a solid jamb piece in
			-- the plane of the face (a glass face: a metal frame piece), so the opening is exactly the upright recess
			nF = normalize (cross (a1 - a0) (b0 - a0)); if (dot nF eg[3]) < 0 then nF = -nF
			fmid = if mF[9] == 2 then 3 else 1; fth = if mF[9] == 2 then 0.08 else 0.25
			for side = 1 to 2 do
			(
				pk = if side == 1 then u0 else u1
				pts = if side == 1 then #(scFP a0 a1 b1 b0 pk 0.0, oA0, oA1, scFP a0 a1 b1 b0 pk zTop) else #(oB0, scFP a0 a1 b1 b0 pk 0.0, scFP a0 a1 b1 b0 pk zTop, oB1)
				pts[1].z = 0.0; pts[2].z = 0.0; pts[3].z = zTop; pts[4].z = zTop
				q = #(); for p in pts do if q.count == 0 or (distance p q[q.count]) > 0.02 then append q p
				if q.count >= 3 and (distance q[1] q[q.count]) < 0.02 then deleteItem q q.count
				if q.count >= 3 and ((distance pts[1] pts[2]) > 0.03 or (distance pts[3] pts[4]) > 0.03) then polyExtrude fmid q (-nF) fth
			)
		)
		else
		(
			ebox 1 eg (t0 - 0.3) t0 0 zTop (-rd) oT
			ebox 1 eg t1 (t1 + 0.3) 0 zTop (-rd) oT
			ebox 6 eg t0 t1 0 zf (-rd) 0
			ebox 12 eg t0 t1 (zTop - 0.02) zTop (-rd) (oT - 0.02)
		)
		eg2 = deepCopy eg; eg2[1] = eg[1] - eg[3] * rd
		doorUnit eg2 t0 t1 zf zh bEntDoor 0.05
		ebox 2 eg2 t0 t1 zh zTop (-0.03) 0
	)
	-- the recess of every front door (the main one, and one for each other house)
	fn scEntrance =
	(
		local sp, s0 = gEntT0, s1 = gEntT1
		for sp in (entSpans()) do (gEntT0 = sp[1]; gEntT1 = sp[2]; scEntrance1())
		gEntT0 = s0; gEntT1 = s1
		true
	)
	-- all the masses: their faces, roofs, soffits, the slabs of the bodies that do not hold the floor plan, the doors
	-- onto terraces, inclined columns, light lines
	-- the volume of a body as planes (for the boolean): bottom, top (flat or tilted), each side (and each part of
	-- a folded side). Only convex bodies are used as cutters; 3 cm inside the faces, so bodies that only touch
	-- (a bar standing on the base) cut nothing.
	fn scVol m mnW:undefined =
	(
		local b = m[1], n = b.count, i, j, k, s0 = 0.0, cr, isCv = true, out = #(), top, zs, a, c, d2, nv, cen = [0, 0, 0], mn, kk, dd, mnT, p, e2
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1; k = if j == n then 1 else j + 1
			cr = fCross (b[j] - b[i]) (b[k] - b[j])
			if s0 == 0.0 then s0 = cr else if cr * s0 < -1e-6 then isCv = false
		)
		if not isCv or m[11].count > 0 then return undefined
		-- the roof plane of the whole body (a piece of an L keeps the roof of the L)
		mnT = if mnW != undefined then mnW else scMn m
		top = #(); for p in (scRing m m[3]) do append top [p.x, p.y, scTopZ m p mnT]
		for i = 1 to n do cen += (b[i] + [0, 0, m[2]]) + top[i]
		cen /= (2.0 * n)
		append out #([0, 0, -1], -m[2] - 0.03)
		if (length m[7]) < 0.01 then append out #([0, 0, 1], m[3] - 0.03)
		else
		(
			mn = mnT; kk = m[8]
			nv = [-kk * m[7].x, -kk * m[7].y, 1.0]; dd = m[3] - kk * mn
			append out #(nv / (length nv), dd / (length nv) - 0.03)
		)
		zs = #(m[2]); if m[4] > m[2] then append zs m[4]
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			for k = 1 to zs.count do
			(
				a = (scPt m i zs[k]) + [0, 0, zs[k]]; c = (scPt m j zs[k]) + [0, 0, zs[k]]
				d2 = if k < zs.count then (scPt m i zs[k + 1]) + [0, 0, zs[k + 1]] else top[i]
				nv = cross (c - a) (d2 - a)
				if (length nv) > 1e-6 then
				(
					nv = normalize nv
					if (dot nv (cen - a)) > 0.0 then nv = -nv
					-- a twisted face (its 4th corner off the plane): the plane goes in to that corner, so the volume
					-- stays inside the real face (it never cuts a face of another body that is still in view)
					e2 = if k < zs.count then (scPt m j zs[k + 1]) + [0, 0, zs[k + 1]] else top[j]
					append out #(nv, (amin #(dot nv a, dot nv e2)) - 0.03)
				)
			)
		)
		out
	)
	-- one support member from p0 (foot) to p1 (head): square, round or a flat fin of size sz
	fn scMember p0 p1 shp sz =
	(
		local dv = normalize (p1 - p0), s1, s2, k, a0, a1, c0, c1, n = 12
		if shp == 1 then rod 3 p0 p1 (sz / 2.0)
		else
		(
			s1 = cross dv [0, 0, 1]; if (length s1) < 0.01 then s1 = [1, 0, 0]
			s1 = normalize s1; s2 = normalize (cross dv s1)
			if shp == 3 then (s1 *= sz * 1.6; s2 *= sz * 0.25; n = 4) else (s1 *= sz / 2.0; s2 *= sz / 2.0)
			for k = 0 to n - 1 do
			(
				a0 = k * 360.0 / n + (if n == 4 then 45.0 else 0.0); a1 = (k + 1) * 360.0 / n + (if n == 4 then 45.0 else 0.0)
				c0 = s1 * (cos a0) + s2 * (sin a0); c1 = s1 * (cos a1) + s2 * (sin a1)
				addQuad (p0 + c0) (p0 + c1) (p1 + c1) (p1 + c0) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 3 (c0 + c1)
			)
		)
	)
	-- a body as convex pieces (for the boolean): itself when convex, else the triangles of its plan (an L, a U, a
	-- ring round a courtyard), each with the same moves and the same roof plane as the whole body
	fn scVolsOf m =
	(
		local v = scVol m, out = #(), kh, tr, t, i, j, ids, pc, mnW, n = m[1].count, sub, c5, c6, p, q, k
		if v != undefined then return #(v)
		mnW = scMn m
		kh = fKeyhole (scRings m m[2])
		tr = earClip kh
		for t in tr do
		(
			ids = #(t[1], t[2], t[3])
			pc = #(kh[ids[1]], kh[ids[2]], kh[ids[3]])
			if (polyArea2 pc) < 0 then (pc = #(pc[1], pc[3], pc[2]); ids = #(ids[1], ids[3], ids[2]))
			if (abs (polyArea2 pc)) > 0.01 then
			(
				c5 = #(); c6 = #()
				for k = 1 to 3 do
				(
					p = pc[k]; q = 0
					for i = 1 to n do if q == 0 and (distance [p.x, p.y, 0] [m[1][i].x, m[1][i].y, 0]) < 0.001 then q = i
					if q > 0 then (append c5 m[5][q]; append c6 m[6][q]) else (append c5 [0, 0, 0]; append c6 [0, 0, 0])
				)
				sub = #(#([pc[1].x, pc[1].y, 0], [pc[2].x, pc[2].y, 0], [pc[3].x, pc[3].y, 0]), m[2], m[3], m[4], c5, c6, m[7], m[8], m[9], m[10], #())
				v = scVol sub mnW:mnW
				if v != undefined then append out v
			)
		)
		out
	)
	-- the cutters for building mass mi: the other bodies (with floors or without) whose box meets its box
	fn scCutters mi =
	(
		local out = #(), k, v, m, q, x0, x1, y0, y1, p, ox0, ox1, oy0, oy1
		x0 = 1e9; x1 = -1e9; y0 = 1e9; y1 = -1e9
		-- mi = 0: every body (for the inclined columns)
		if mi == 0 then (x0 = -1e9; x1 = 1e9; y0 = -1e9; y1 = 1e9; m = #(#(), 0.0, 0.0, -1.0, #(), #(), [0, 0, 0], 0.0, 1, 1, #())) else m = gMs[mi]
		if mi > 0 then for p in (scTop m) do (x0 = amin #(x0, p.x - 8.0); x1 = amax #(x1, p.x + 8.0); y0 = amin #(y0, p.y - 8.0); y1 = amax #(y1, p.y + 8.0))
		if mi > 0 then for p in m[1] do (x0 = amin #(x0, p.x - 8.0); x1 = amax #(x1, p.x + 8.0); y0 = amin #(y0, p.y - 8.0); y1 = amax #(y1, p.y + 8.0))
		for k = 1 to gMs.count do if k != mi and gMs[k][10] <= 2 then
		(
			q = gMs[k]
			ox0 = 1e9; ox1 = -1e9; oy0 = 1e9; oy1 = -1e9
			for p in (scTop q) do (ox0 = amin #(ox0, p.x); ox1 = amax #(ox1, p.x); oy0 = amin #(oy0, p.y); oy1 = amax #(oy1, p.y))
			for p in q[1] do (ox0 = amin #(ox0, p.x); ox1 = amax #(ox1, p.x); oy0 = amin #(oy0, p.y); oy1 = amax #(oy1, p.y))
			if ox1 > x0 and ox0 < x1 and oy1 > y0 and oy0 < y1 then
			(
				join out (scVolsOf q)
			)
		)
		join out gVoidV
		out
	)
	-- the bodies between heights z0 and z1 as volumes, each a thin slice (its faces are flat there, also on a
	-- twisted or folded body), 4 cm wider than the faces: what a slab may fill (nothing of it outside the form)
	fn keepAt z0 z1 =
	(
		local out = #(), m, za, zb, ra, rb, sub, i, v, w, pl, zr = #(), allOk = true
		for m in gMs do if m[10] <= 2 and m[2] < z1 - 0.001 and m[3] > z0 + 0.001 then
		(
			za = amax #(m[2], z0); zb = amin #(m[3], z1)
			if zb - za > 0.001 then
			(
				ra = scRing m za; rb = scRing m zb
				zr = #(); for i = 1 to ra.count do append zr [0, 0, 0]
				sub = #(ra, za, zb, za, deepCopy zr, #(), [0, 0, 0], 0.0, m[9], m[10], m[11])
				for i = 1 to ra.count do append sub[6] [rb[i].x - ra[i].x, rb[i].y - ra[i].y, 0]
				v = #()
				try (v = scVolsOf sub) catch (v = #())
				if v.count == 0 then allOk = false
				for w in v do (pl = #(); for i = 1 to w.count do append pl #(w[i][1], w[i][2] + 0.04); append out pl)
			)
		)
		-- a body that gives no volume: nothing is cut (never a missing floor)
		if not allOk then out = #()
		out
	)
	-- the carved voids (role 4: bodies that are taken away from the others) as cutting volumes
	fn scVoidSetup =
	(
		local k, q, hmax, pt
		gVoidV = #()
		for k = 1 to gMs.count do if gMs[k][10] == 4 then
		(
			-- a void that reaches the roof of the body it cuts goes through that roof (open to the sky): no strip of
			-- roof, parapet or edge left over it
			hmax = -1.0
			for q in gMs do if q[10] <= 2 and (abs (q[3] - gMs[k][3])) < 0.1 then for pt in (scTop q) do hmax = amax #(hmax, pt.z)
			if hmax > 0.0 then (gMs[k][3] = hmax + bSlabT + 2.0; gMs[k][7] = [0, 0, 0]; gMs[k][8] = 0.0)
			join gVoidV (scVolsOf gMs[k])
		)
		if gVoidV.count > 0 then warn ("Radical: " + (gVoidV.count as string) + " carved void part(s)")
	)
	-- the inside faces of a carved void: its faces kept where they run inside a body, facing into the void, in the
	-- material of that body
	fn scVoidFaces =
	(
		local v, k, q, vs, vol, n, i, j, bt, tp, faces, fc, poly, pl, cen, md, want, p, mn, ctr
		for v in gMs do if v[10] == 4 then
		(
			n = v[1].count; mn = scMn v
			bt = scRing v v[2]; tp = #(); for p in (scRing v v[3]) do append tp [p.x, p.y, scTopZ v p mn]
			cen = [0, 0, 0]; for p in bt do cen += p; for p in tp do cen += p; cen /= (2.0 * n)
			faces = #(bt, tp)
			for i = 1 to n do (j = if i == n then 1 else i + 1; append faces #(bt[i], bt[j], tp[j], tp[i]))
			for q in gMs do if q[10] <= 2 then
			(
				md = if q[9] == 1 then radMat bRMat else 2
				vs = scVolsOf q
				for fc in faces do for vol in vs do
				(
					poly = #(); for p in fc do append poly #(p, [p.x * 0.25, p.z * 0.25 + p.y * 0.25, 0])
					for pl in vol while poly.count >= 3 do poly = clipHalf poly pl[1] pl[2] true
					if poly.count >= 3 then
					(
						ctr = [0, 0, 0]; for p in fc do ctr += p; ctr /= fc.count
						want = cen - ctr
						clipEmit poly md want
					)
				)
			)
		)
	)
	-- the courtyard at the roof: the underside of the roof at p (a radical mass: its tilted top; else flat gCrtZ)
	-- the court edge of the radical floors: 2 atrium (rail only), 3 gallery (rail + glass set back), 4 glass walls
	fn crtMode = if bCrtE == 1 then (if bCrtTop == 2 or bCrtTop == 3 then 2 else 3) else bCrtE
	fn crtZ p = if gCrtM == undefined then gCrtZ else scTopZ gCrtM p gCrtMn
	fn crtP p dz = [p.x, p.y, (crtZ p) + dz]
	-- a closed prism from a convex plan pts (2D) between zb and the underside of the roof (its top takes the slope)
	fn crtPost mid pts zb =
	(
		local n = pts.count, i, j, bt = #(), tp = #(), sg, d, c = [0, 0, 0], L
		for i = 1 to n do (append bt [pts[i].x, pts[i].y, zb]; append tp (crtP pts[i] (-0.003)); c += pts[i])
		c /= n
		sg = if (polyArea2 pts) > 0 then 1.0 else -1.0
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			d = (cross (bt[j] - bt[i]) [0, 0, 1]) * sg
			L = length (bt[j] - bt[i])
			addQuad bt[i] bt[j] tp[j] tp[i] [0, zb, 0] [L, zb, 0] [L, tp[j].z, 0] [0, tp[i].z, 0] mid d
		)
		for i = 2 to n - 1 do
		(
			addTri tp[1] tp[i] tp[i + 1] [pts[1].x, pts[1].y, 0] [pts[i].x, pts[i].y, 0] [pts[i + 1].x, pts[i + 1].y, 0] mid [0, 0, 1]
			addTri bt[1] bt[i] bt[i + 1] [pts[1].x, pts[1].y, 0] [pts[i].x, pts[i].y, 0] [pts[i + 1].x, pts[i + 1].y, 0] mid [0, 0, -1]
		)
	)
	-- a column in every corner of the court rr, standing in the floor beside the corner (under the roof, all of it)
	fn crtCols rr zb =
	(
		local c = [0, 0, 0], p, i, j, k, u, e1, e2, ctr, pts, r = bCrtCD / 2.0, a
		for p in rr do c += p
		c /= rr.count
		for i = 1 to rr.count do
		(
			j = if i == rr.count then 1 else i + 1
			p = [rr[i].x, rr[i].y, 0]
			u = normalize [p.x - c.x, p.y - c.y, 0]
			e1 = normalize [rr[j].x - p.x, rr[j].y - p.y, 0]; e2 = [-e1.y, e1.x, 0]
			pts = #()
			if bCrtCS == 2 then
			(
				ctr = p + u * (r * 1.05)
				for k = 0 to 11 do (a = 30.0 * k; append pts (ctr + [r * (cos a), r * (sin a), 0]))
			)
			else
			(
				-- the square follows the court edge; its inner corner on the corner of the court
				ctr = p + u * (r * 1.42)
				append pts (ctr - e1 * r - e2 * r); append pts (ctr + e1 * r - e2 * r); append pts (ctr + e1 * r + e2 * r); append pts (ctr - e1 * r + e2 * r)
			)
			crtPost 1 pts zb
		)
	)
	-- slats over the court rr, running along d1, spaced sp (4 metal fins, 5 wooden slats, 6 round tubes, 8 glass bars)
	fn crtSlats rr d1 kind sp =
	(
		local o = [-d1.y, d1.x, 0], omin = 1e9, omax = -1e9, p, q, s, i, j, da, db, ts, k, t0, t1, P0, P1, w, dp, pts, n, tk
		for p in rr do (omin = amin #(omin, dot [p.x, p.y, 0] o); omax = amax #(omax, dot [p.x, p.y, 0] o))
		n = amax #(1, ((omax - omin) / sp) as integer)
		for k = 1 to n do
		(
			s = omin + (omax - omin) * (k - 0.5) / n
			ts = #()
			for i = 1 to rr.count do
			(
				j = if i == rr.count then 1 else i + 1
				p = [rr[i].x, rr[i].y, 0]; q = [rr[j].x, rr[j].y, 0]
				da = (dot p o) - s; db = (dot q o) - s
				if da * db < 0 then append ts (dot (p + (q - p) * (da / (da - db))) d1)
			)
			sort ts
			j = 1
			while j + 1 <= ts.count do
			(
				-- each slat rests 0.15 m on the roof at both ends
				t0 = ts[j] - 0.15; t1 = ts[j + 1] + 0.15
				P0 = d1 * t0 + o * s; P1 = d1 * t1 + o * s
				case kind of
				(
					4: (w = 0.025; dp = 0.32; tk = 9)
					5: (w = 0.06; dp = 0.05; tk = 12)
					default: (w = 0.0; dp = 0.0; tk = 3)
				)
				if kind == 6 then rod 3 (crtP P0 (bSlabT - 0.05)) (crtP P1 (bSlabT - 0.05)) 0.04
				else if kind == 8 then rod 3 (crtP P0 (bSlabT - 0.02)) (crtP P1 (bSlabT - 0.02)) 0.025
				else
				(
					pts = #(crtP (P0 - o * w) (bSlabT - dp), crtP (P1 - o * w) (bSlabT - dp), crtP (P1 + o * w) (bSlabT - dp), crtP (P0 + o * w) (bSlabT - dp))
					polyExtrude tk pts [0, 0, 1] dp
				)
				j += 2
			)
		)
	)
	-- the cover of the court rr at the roof (bCrtTop: 1 open, 2 slab, 3 glass, 4 louvers, 5 slats, 6 tubes, 7 pergola)
	fn crtCover rr =
	(
		local pts = #(), p, i, j, d1 = [1, 0, 0], L = 0.0, ev
		if bCrtTop <= 1 or rr.count < 3 then return false
		for i = 1 to rr.count do
		(
			j = if i == rr.count then 1 else i + 1
			ev = [rr[j].x - rr[i].x, rr[j].y - rr[i].y, 0]
			if (length ev) > L then (L = length ev; d1 = normalize ev)
		)
		if bCrtDir == 2 then d1 = [-d1.y, d1.x, 0]
		case bCrtTop of
		(
			2: (for p in rr do append pts (crtP p 0.0); polyExtrude 7 pts [0, 0, 1] bSlabT)
			3:
			(
				for p in rr do append pts (crtP p (bSlabT - 0.06)); polyExtrude 2 pts [0, 0, 1] 0.03
				-- the frame: round the edge and a bar every 1.5 m
				for i = 1 to rr.count do (j = if i == rr.count then 1 else i + 1; rod 3 (crtP rr[i] (bSlabT - 0.02)) (crtP rr[j] (bSlabT - 0.02)) 0.035)
				crtSlats rr d1 8 1.5
			)
			7: (crtSlats rr d1 5 bCrtSp; crtSlats rr [-d1.y, d1.x, 0] 5 bCrtSp)
			default: crtSlats rr d1 bCrtTop bCrtSp
		)
		true
	)
	-- one mass: its faces (the skin, the openings), courtyard walls, roof, soffit, light lines
	fn scEnvMass m mi =
	(
		local n = m[1].count, top = scTop m, i, j, zs, zb, k, a0, a1, b0, b1, nOu, holes, f, rr, mn, pts, useSlash, sk, sg2, r2, p, r, cg
			zb = m[2]
		-- the glass ground floor under the bodies is built as usual (its doors, shop fronts, entrance)
		if not gFormG and m[2] < 0.5 and gNF >= 2 then zb = levelOf 2
		-- the ground floor under it closed on top: where the face above stands back (a body leaning in), the strip
		-- between the ground floor walls and the face is a roof, not an opening (inside the body it stays hidden)
		if zb > m[2] + 0.05 and gMsF.count > 0 and gMsF[1][1] == mi and gPlans.count > 0 and gPlans[1] != undefined then
			slab gPlans[1][2] gPlans[1][1] ((levelOf 2) + 0.002) (bSlabT - 0.004) 7
		if zb < m[3] - 0.05 then
		(
			zs = #(zb); if m[4] > zb + 0.05 and m[4] < m[3] - 0.05 then append zs m[4]
			useSlash = m[9] == 1 and ((bRSlots and (radRnd (40 + mi)) < 0.6 and bRPat == 1) or bRPat == 5)
			for i = 1 to n do
			(
				j = if i == n then 1 else i + 1
				nOu = normalize [(m[1][j] - m[1][i]).y, -(m[1][j] - m[1][i]).x, 0]
				sk = if (radRnd (50 + mi * 7 + i)) < 0.5 then 1.0 else -1.0
				for k = 1 to zs.count do
				(
					a0 = (scPt m i zs[k]) + [0, 0, zs[k]]; a1 = (scPt m j zs[k]) + [0, 0, zs[k]]
					if k < zs.count then (b0 = (scPt m i zs[k + 1]) + [0, 0, zs[k + 1]]; b1 = (scPt m j zs[k + 1]) + [0, 0, zs[k + 1]])
					else (b0 = top[i]; b1 = top[j])
					holes = scHoles a0 a1 b0 b1 m
					-- the skin stands 12 mm out of the floor edges (no slab edge on the outer face: no flicker, no floor lines)
					scFace (a0 + nOu * 0.012) (a1 + nOu * 0.012) (b1 + nOu * 0.012) (b0 + nOu * 0.012) m[9] nOu holes useSlash sk
					-- glass: a transom on every floor (the solid skins show no floor lines)
					-- (the other bodies taken 12 cm wider: no transom left on a face that another body covers)
					if m[9] == 2 then
					(
						local cp0 = gClipP, cpW = #(), cv, cw, cpl
						for cv in cp0 do (cw = #(); for cpl in cv do append cw #(cpl[1], cpl[2] + 0.12); append cpW cw)
						gClipP = cpW
						for f = 1 to gNF do (if (levelOf f) > a0.z + 0.1 and (levelOf f) < (amin #(b0.z, b1.z)) - 0.1 then rod 3 ((scFP a0 a1 b1 b0 0.0 (levelOf f)) + nOu * 0.04) ((scFP a0 a1 b1 b0 1.0 (levelOf f)) + nOu * 0.04) 0.05)
						gClipP = cp0
					)
				)
			)
			-- courtyard walls: glass, straight, up to the roof at every point (a tilted roof: they meet it, no gap and
			-- no edge of the roof hanging over the court)
			-- (open court: the floors look onto it over their 1 m handrails, see courtGallery)
			mn = scMn m
			cg = #()
			if (crtMode()) == 4 then cg = m[11]
			else if (crtMode()) == 3 then for rr in m[11] do (try (append cg (insetRing rr (scRings m zb) (courtD()))) catch ())
			for rr in cg do
			(
				sg2 = if (polyArea2 rr) > 0 then -1.0 else 1.0
				for i = 1 to rr.count do
				(
					j = if i == rr.count then 1 else i + 1
					nOu = normalize [(rr[j] - rr[i]).y, -(rr[j] - rr[i]).x, 0] * sg2
					scPart (rr[i] + [0, 0, zb]) (rr[j] + [0, 0, zb]) [rr[j].x, rr[j].y, scTopZ m rr[j] mn] [rr[i].x, rr[i].y, scTopZ m rr[i] mn] 0.0 1.0 (-1e9) 1e9 2 nOu
				)
			)
		)
		-- the roof: flat (2 mm under the slab of a floor above it) or tilted with the form; courtyards stay open
		rr = scRings m m[3]
		if (length m[7]) < 0.01 then (f = gF.count; slab (fPieces rr) rr (m[3] + 0.002) (bSlabT - 0.004) 7; append gRoofFR #(f + 1, gF.count))
		else
		(
			mn = scMn m
			pts = #()
			for r in rr do (r2 = #(); for p in r do append r2 [p.x, p.y, scTopZ m p mn]; append pts r2)
			polyExtrude 7 (fKeyhole pts) [0, 0, 1] bSlabT
			gFormTilt = true
		)
		-- the court: columns in its corners carry the roof (their tops take its slope), and its cover at the roof
		if m[11].count > 0 and gSafe == 0 then
		(
			gCrtM = m; gCrtMn = scMn m
			for rr in m[11] do
			(
				if bCrtCol and m[3] - m[2] > 2.5 then crtCols rr (if m[2] > 0.5 then m[2] else 0.0)
				crtCover rr
			)
			gCrtM = undefined
		)
		-- a body standing above the ground: its soffit
		if m[2] > 0.5 then (pts = #(); for p in m[1] do append pts [p.x, p.y, m[2] - 0.01]; polyExtrude 4 pts [0, 0, -1] 0.3)
		-- light lines on the crease and along a tilted roof
		if bRLed and gSafe == 0 then
		(
			if m[4] > m[2] then (pts = scRing m m[4]; for i = 1 to n do (j = if i == n then 1 else i + 1; ledBar (pts[i] + [0, 0, m[4]]) (pts[j] + [0, 0, m[4]]) 0.03))
			if (length m[7]) > 0.01 then for i = 1 to n do (j = if i == n then 1 else i + 1; ledBar (top[i] + [0, 0, bSlabT + 0.03]) (top[j] + [0, 0, bSlabT + 0.03]) 0.03)
		)
	)
	-- ================= the rules of the styles: what each style keeps (the Notes list what is off; the button
	-- "Apply the style rules" sets it) =================
	fn sIss arr txt prop val = (append arr #(txt, prop, val); arr)
	fn sFac arr okL nm = (if (findItem okL bFacade) == 0 then sIss arr (nm + ": its facades are " + (if okL[1] == 1 then "punched windows" else if okL[1] == 3 then "curtain wall" else if okL[1] == 2 then "ribbon windows" else if okL[1] == 10 then "French windows" else "the style's windows")) "bFacade" okL[1]; arr)
	fn sPitch arr lo hi nm = (if bRoof >= 4 and (bPitch < lo or bPitch > hi) then sIss arr (nm + ": roof pitch " + (lo as integer) as string + "-" + (hi as integer) as string + " deg") "bPitch" ((lo + hi) / 2.0); arr)
	fn styleIssues =
	(
		local a = #(), flat = bRoof <= 3, pitched = bRoof >= 4
		-- every style: a parapet round a flat roof keeps people safe (0.9 m and up)
		if flat and bParapet > 0.01 and bParapet < 0.9 then sIss a "Parapet under 0.9 m (unsafe)" "bParapet" 1.0
		case bStyle of
		(
			1:
			(
				if bSub == 1 then (if not flat then sIss a "Modern minimal: a flat roof" "bRoof" 1; sFac a #(2, 3, 9, 1) "Modern minimal")
				if bSub == 4 then sFac a #(3, 9, 2) "Parametric"
			)
			2:
			(
				-- classic: symmetry, base - middle - top, tall windows, balusters
				if (abs (bEntPos - 50.0)) > 0.5 then sIss a "Classic: the entrance on the axis (symmetry)" "bEntPos" 50.0
				if bPlinth < 0.6 then sIss a "Classic: a base (plinth) of 0.6 m and more" "bPlinth" 0.9
				sFac a #(10, 1, 8) "Classic"
				if bRail != 4 then sIss a "Classic: balusters on the balconies" "bRail" 4
				sPitch a 18.0 35.0 "Classic"
			)
			3:
			(
				if (abs (bEntPos - 50.0)) > 0.5 then sIss a "Islamic: the entrance on the axis" "bEntPos" 50.0
				if not flat then sIss a "Islamic: a flat roof (terrace)" "bRoof" 1
				sFac a #(8, 1) "Islamic"
			)
			4:
			(
				if not pitched then sIss a "Mediterranean: a hipped / gable tiled roof" "bRoof" 5
				sPitch a 18.0 30.0 "Mediterranean"
				sFac a #(1, 8, 10) "Mediterranean"
				if bRail != 3 then sIss a "Mediterranean: metal bars on the balconies" "bRail" 3
			)
			5:
			(
				if (abs (bEntPos - 50.0)) > 0.5 then sIss a "Roman: the entrance on the axis (symmetry)" "bEntPos" 50.0
				if bPlinth < 0.6 then sIss a "Roman: a podium base of 0.6 m and more" "bPlinth" 1.2
				sFac a #(8, 1, 10) "Roman"
				sPitch a 15.0 25.0 "Roman"
			)
			6:
			(
				if (abs (bEntPos - 50.0)) > 0.5 then sIss a "Pharaonic: the entrance on the axis" "bEntPos" 50.0
				if not flat then sIss a "Pharaonic: a flat roof" "bRoof" 1
				sFac a #(7, 1, 4) "Pharaonic"
			)
			7:
			(
				if not flat then sIss a "Brutalist: a flat roof" "bRoof" 1
				sFac a #(1, 4, 7) "Brutalist"
				if bRail != 2 then sIss a "Brutalist: solid concrete railings" "bRail" 2
			)
			8:
			(
				if not flat then sIss a "High-tech: a flat roof" "bRoof" 1
				sFac a #(3, 2, 9) "High-tech"
				if bRail == 4 then sIss a "High-tech: glass railings" "bRail" 1
			)
			9:
			(
				if not flat then sIss a "Neo-futurist: a flat roof" "bRoof" 1
				sFac a #(3, 9) "Neo-futurist"
				if bRail != 1 then sIss a "Neo-futurist: glass railings" "bRail" 1
			)
			10:
			(
				if bRoof != 7 and bRoof != 5 then sIss a "Japanese: a hip + gable (irimoya) roof" "bRoof" 7
				sPitch a 20.0 35.0 "Japanese"
				if pitched and bEave < 0.9 then sIss a "Japanese: deep eaves (0.9 m and more)" "bEave" 1.2
			)
			11:
			(
				if bRoof != 7 and bRoof != 5 then sIss a "East Asian: a hip / irimoya roof" "bRoof" 7
				sPitch a 25.0 40.0 "East Asian"
				if pitched and bEave < 1.0 then sIss a "East Asian: deep eaves (1 m and more)" "bEave" 1.4
			)
			12:
			(
				if not pitched then sIss a "Tropical: a pitched roof that sheds the rain" "bRoof" 5
				sPitch a 20.0 35.0 "Tropical"
				if pitched and bEave < 1.0 then sIss a "Tropical: deep eaves for shade (1 m and more)" "bEave" 1.2
			)
			13:
			(
				if bRoof != 4 then sIss a "Scandinavian: a steep gable roof" "bRoof" 4
				sPitch a 30.0 45.0 "Scandinavian"
				if pitched and bEave > 0.5 then sIss a "Scandinavian: short eaves (0.5 m and less)" "bEave" 0.3
				sFac a #(1, 9) "Scandinavian"
			)
		)
		a
	)
	-- ================= roles and collisions: what each part is, and the rules between the parts =================
	-- a point inside one of the convex volumes vs (out of the 3 cm margin the cutters keep)
	fn inVols p vs =
	(
		local v, pl, inV, res = false
		for v in vs do if not res then
		(
			inV = true
			for pl in v do if inV and (dot pl[1] p) > pl[2] + 0.02 then inV = false
			if inV then res = true
		)
		res
	)
	-- the register: #(role, id, text); roles: "floors" (a body that holds floors), "body", "blade", "support",
	-- "core", "court"
	fn regAdd role id txt = append gReg #(role, id, txt)
	fn regCount role = (local k = 0, r; for r in gReg do if r[1] == role then k += 1; k)
	fn audRed txt = (if (findItem gAudRed txt) == 0 then append gAudRed txt; warn ("RED: " + txt))
	-- the radical rules: no body floats (what is under it or a support carries it), no body hidden in another, the
	-- supports stand on the ground and do not run inside a body
	fn scAudit =
	(
		local k, m, q, vs, j, b, x0, x1, y0, y1, nx = 8, i, ii, p, z, inB, carried, tot, frac, sup, s, nIn, t, pc, hid, roleT, vols, vMax, kMax, nS1, nS2, nBig
		for k = 1 to gMs.count do
		(
			m = gMs[k]
			roleT = if m[10] == 1 then "floors" else if m[10] == 2 then "body" else if m[10] == 4 then "void" else "blade"
			regAdd roleT k ("body " + (k as string) + " (" + roleT + ")")
		)
		for k = 1 to gScStr.count do regAdd "support" k ""
		-- the intent of the composition: the main body (the biggest), the others answer it; aesthetic rules: a clear
		-- hierarchy (no second body as big as the main one) and a contrast of skins (solid against glass)
		vols = #(); vMax = 0.0; kMax = 0; nS1 = 0; nS2 = 0; nBig = 0
		for k = 1 to gMs.count do
		(
			m = gMs[k]
			append vols (if m[10] <= 2 then (abs (polyArea2 m[1])) * (m[3] - m[2]) else 0.0)
			if vols[k] > vMax then (vMax = vols[k]; kMax = k)
			if m[10] <= 2 and m[3] - m[2] > 4.0 and (findItem gJoints k) == 0 then (if m[9] == 1 then nS1 += 1 else nS2 += 1)
		)
		if kMax > 0 then
		(
			regAdd "main" kMax ("body " + (kMax as string) + " leads the composition")
			for k = 1 to gMs.count do if k != kMax and vols[k] > vMax * 0.85 then nBig += 1
			if nBig > 0 and gMs.count > 2 then warn "Composition: two bodies of the same size compete (no clear main body); try another idea"
			if nS1 + nS2 >= 3 and (nS1 == 0 or nS2 == 0) then warn "Composition: one skin only (no contrast of solid and glass); change Solid %"
		)
		-- the bond of the bodies: no open gap between two bodies that touch (the bond and the joints close them all)
		if gMs.count > 1 and (scOpenGaps()) > 0 then audRed "Radical: an open gap between two bodies (they touch low down and part higher up)"
		for k = 1 to gMs.count do if gMs[k][10] <= 2 then
		(
			m = gMs[k]
			-- the other bodies as volumes
			vs = #()
			for j = 1 to gMs.count do if j != k and gMs[j][10] <= 2 then join vs (scVolsOf gMs[j])
			-- hidden: every corner, every middle of an edge (at its foot, half way up and at its top) and the middle of the
			-- body inside the others (a link between two bodies has its corners in them but its faces in the open)
			hid = true
			for p in m[1] do if hid and not (inVols [p.x, p.y, m[2] + 0.1] vs) then hid = false
			for p in (scTop m) do if hid and not (inVols (p - [0, 0, 0.1]) vs) then hid = false
			for j = 1 to m[1].count do for z in #(m[2] + 0.1, (m[2] + m[3]) / 2.0, m[3] - 0.1) do if hid then
			(
				p = ((scPt m j z) + (scPt m (if j == m[1].count then 1 else j + 1) z)) / 2.0
				if not (inVols [p.x, p.y, z] vs) then hid = false
			)
			if hid then (p = [0, 0, 0]; for q in (scRing m ((m[2] + m[3]) / 2.0)) do p += q; p /= m[1].count; if not (inVols [p.x, p.y, (m[2] + m[3]) / 2.0] vs) then hid = false)
			-- (the glass slot between two leaning parts stands on their faces by design: its corners touch them, it is not hidden)
			if hid and vs.count > 0 and not (gSlotPair.count == 3 and k == gSlotPair[3]) and (findItem gJoints k) == 0 then audRed ("Radical: body " + (k as string) + " is hidden inside the others")
			-- carried: a body above the ground stands on what is under it (sampled on its base) or on supports
			if m[2] > 0.5 then
			(
				x0 = 1e9; x1 = -1e9; y0 = 1e9; y1 = -1e9
				for p in m[1] do (x0 = amin #(x0, p.x); x1 = amax #(x1, p.x); y0 = amin #(y0, p.y); y1 = amax #(y1, p.y))
				carried = 0; tot = 0
				for i = 0 to nx do for ii = 0 to nx do
				(
					p = [x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * ii / nx, m[2] - 0.15]
					if inFoot #(m[1]) p.x p.y then (tot += 1; if inVols p vs then carried += 1)
				)
				frac = if tot > 0 then carried / (tot as float) else 1.0
				sup = 0
				for s in gScStr do
				(
					inB = false
					if (abs (s[2].z - m[2])) < 0.6 and inFoot #(m[1]) s[2].x s[2].y then inB = true
					if inB then sup += 1
				)
				if frac < 0.05 and sup == 0 then audRed ("Radical: body " + (k as string) + " floats (nothing under it, no support)")
				else if frac < 0.5 and sup == 0 then warn ("Radical: body " + (k as string) + " stands out " + (((1.0 - frac) * 100) as integer) as string + "% with no support (engineering check)")
			)
		)
		-- the supports: the foot on the ground, the member not inside a body
		vs = #()
		for j = 1 to gMs.count do if gMs[j][10] <= 2 then join vs (scVolsOf gMs[j])
		for k = 1 to gScStr.count do
		(
			s = gScStr[k]
			inB = s[1].z <= 0.3
			if not inB then for q in gMs do if not inB and q[10] <= 2 and (abs ((scTopZ q s[1] (scMn q)) - s[1].z)) < 0.25 and (inFoot (scRings q q[3]) s[1].x s[1].y) then inB = true
			if not inB then warn ("Radical: support " + (k as string) + " stands on nothing (neither the ground nor a body)")
			nIn = 0
			for t = 1 to 5 do (pc = s[1] + (s[2] - s[1]) * ((t - 0.5) / 5.0); if inVols pc vs then nIn += 1)
			if nIn >= 3 then warn ("Radical: support " + (k as string) + " runs inside a body (most of it is cut away)")
		)
	)
	-- every style: the stair core stays out of the courtyard (and of a court cover's columns), a short summary of the
	-- parts in the Notes
	fn bldAudit =
	(
		local r, k, hole, cs, inH, p, c
		if gCoreR != undefined and gCore != undefined then
		(
			regAdd "core" 1 ""
			r = gCoreR
			cs = #([r[1], r[2], 0], [r[3], r[2], 0], [r[3], r[4], 0], [r[1], r[4], 0], [(r[1] + r[3]) / 2.0, (r[2] + r[4]) / 2.0, 0])
			if gPlans.count > 0 and gPlans[1][1].count > 1 then for k = 2 to gPlans[1][1].count do
			(
				hole = gPlans[1][1][k]
				regAdd "court" k ""
				inH = false
				for p in cs do if inFoot #(hole) p.x p.y then inH = true
				if inH then audRed "The stair core stands in the courtyard"
			)
		)
		c = ""
		for p in #("floors", "body", "blade", "void", "support", "core", "court") do (k = regCount p; if k > 0 then c += (if c == "" then "" else ", ") + (k as string) + " " + p)
		c
	)
	fn scEnvelope =
	(
		local mi, m, n, i, j, zs, zb, top, k, a0, a1, b0, b1, nOu, holes, z, f, rr, mn, pts, useSlash, sk, d, u, nD, tA, tB, tm, zD0, zD1, pp, s, rc, rn, rr2, rt, rk, ra0, ra1, rp0, rp1
		for mi = 1 to gMs.count do
		(
			gClipP = scCutters mi
			if gMs[mi][10] == 3 then scBlade gMs[mi] else if gMs[mi][10] <= 2 then scEnvMass gMs[mi] mi
			gClipP = gVoidV
		)
		-- the slabs of the bodies that hold a floor but not the floor plan (2 bodies at one level)
		for f = 1 to gMsF.count do for k in gMsF[f][2] do
		(
			rr = scRingsIn gMs[k] (levelOf f)
			if gSafe == 0 then gKeepV = keepAt ((levelOf f) - 0.05) ((levelOf f) + bSlabT + 0.05)
			slab (fPieces rr) rr ((levelOf f) + 0.003) (bSlabT - 0.006) (if f == 1 then 6 else 4)
			gKeepV = #()
		)
		-- inclined columns under the overhangs
		gClipP = scCutters 0
		for s in gScStr do
		(
			-- never through a door or its steps (the doors of every house): the foot slides along the front out of the
			-- way; if the member still crosses a door it is left out (named in the Notes)
			if gFront != undefined and (strutHitsDoor s[1] s[2]) then
			(
				local sft = strutClearFoot s[1] s[2]
				if sft != undefined then s[1] = sft
				else (warn "Radical: a support in front of a door was left out"; continue)
			)
			if s[3] == 1 then scMember s[1] s[2] bRStrS bRStrD
			-- a leaning blade wall: a plate from its foot on the ground to the corner, 2.4 m wide
			else polyExtrude 3 #(s[1] - s[4] * 1.2, s[1] + s[4] * 1.2, s[2] + s[4] * 1.2, s[2] - s[4] * 1.2) (normalize (cross s[4] (s[2] - s[1]))) bRStrD
		)
		gClipP = #()
		-- the inside faces of the carved voids
		try (scVoidFaces()) catch (warn "Radical: the faces of a carved void failed")
		-- the rose window of the church: a round glass in a stone ring, set in the front face
		if gRose != undefined then
		(
			rc = gRose[1]; rn = gRose[2]; rr2 = gRose[3]; rt = normalize (cross rn [0, 0, 1])
			for rk = 0 to 23 do
			(
				ra0 = rk * 15.0; ra1 = (rk + 1) * 15.0
				rp0 = rc + rt * (rr2 * (cos ra0)) + [0, 0, rr2 * (sin ra0)]; rp1 = rc + rt * (rr2 * (cos ra1)) + [0, 0, rr2 * (sin ra1)]
				addTri (rc + rn * 0.05) (rp0 + rn * 0.05) (rp1 + rn * 0.05) [0, 0, 0] [1, 0, 0] [1, 1, 0] 2 rn
				rod 13 (rp0 + rn * 0.12) (rp1 + rn * 0.12) 0.14
				if (mod rk 3) == 0 then rod 3 (rc + rn * 0.1) (rp0 + rn * 0.1) 0.04
			)
		)
		-- the cross on the church tower
		if gCross != undefined then
		(
			polyExtrude 13 #(gCross + [-0.12, -0.12, 0], gCross + [0.12, -0.12, 0], gCross + [0.12, 0.12, 0], gCross + [-0.12, 0.12, 0]) [0, 0, 1] 3.2
			polyExtrude 13 #(gCross + [-0.9, -0.12, 2.0], gCross + [0.9, -0.12, 2.0], gCross + [0.9, 0.12, 2.0], gCross + [-0.9, 0.12, 2.0]) [0, 0, 1] 0.24
		)
		if gFormG then scEntrance()
		try (scAudit()) catch (warn "Radical: the check of the parts failed")
		if gFormTilt then warn "Radical: tilted roofs (roof items, domes and shells need the flat top of the last floor)"
	)
	-- where a body ends under another one (its flat top at the next level): its roof is a terrace with railings
	-- and doors from the floor above
	fn scMeet f =
	(
		local k, m, keep, tr, yT
		if f >= gNF then return false
		yT = levelOf (f + 1)
		for k = 1 to gMs.count do if gMs[k][10] == 1 and (length gMs[k][7]) < 0.01 and (abs (gMs[k][3] - yT)) < 0.02 then
		(
			m = gMs[k]; tr = scRings m m[3]
			keep = gPlans[f]; gPlans[f] = #(tr, fPieces tr)
			gClipP = scCutters k
			if not (isOrg()) then terraceRails (edgesOf tr) (f + 1) (yT + bSlabT)
			gClipP = gVoidV
			gPlans[f] = keep
		)
		true
	)
	-- mosque: the mihrab stands out of the middle of the qibla wall (half hexagon, a gold band, a small cap)
	fn mihrabParts =
	(
		local eg = undefined, e2, m, h, w = 3.2, dp = 1.8, z0 = levelOf 1, pts
		for e2 in (edgesOf gPlans[1][1]) where (qiblaEdge e2) and (eg == undefined or e2[4] > eg[4]) do eg = e2
		if eg == undefined or eg[4] < w + 1.0 then return false
		m = eg[4] / 2.0; h = amin #(6.0, (heightOf 1) * 0.85)
		pts = #(ept eg (m - w / 2.0) 0 (-0.05), ept eg (m + w / 2.0) 0 (-0.05), ept eg (m + w * 0.3) 0 dp, ept eg (m - w * 0.3) 0 dp)
		planPrism 13 pts z0 (z0 + h)
		planPrism 5 #(ept eg (m - w / 2.0 - 0.1) 0 (-0.05), ept eg (m + w / 2.0 + 0.1) 0 (-0.05), ept eg (m + w * 0.3 + 0.1) 0 (dp + 0.1), ept eg (m - w * 0.3 - 0.1) 0 (dp + 0.1)) (z0 + h) (z0 + h + 0.25)
		planPrism 13 #(ept eg (m - w * 0.4) 0 0.0, ept eg (m + w * 0.4) 0 0.0, ept eg (m + w * 0.2) 0 (dp * 0.8), ept eg (m - w * 0.2) 0 (dp * 0.8)) (z0 + h + 0.25) (z0 + h + 0.9)
	)
	/* ================= landmarks of the public building types ================= */
	-- a world rectangle (s0..s1 along the front, d0..d1 out of it) as a plan polygon
	fn frontRect s0 s1 d0 d1 = #(ept gFront s0 0 d0, ept gFront s1 0 d0, ept gFront s1 0 d1, ept gFront s0 0 d1)
	-- twin villa / townhouses: the party walls between the houses stand out of the facades (front and back).
	-- They follow the building: on every floor they start from where the facade really is at that line (a floor
	-- that turns / slides, a leaning face of a radical form), so they never run through it.
	-- the depth (along the front normal) where the line t = x meets the outside of a ring (front: the farthest out)
	fn partyFace ring x front =
	(
		local res = undefined, i, A, B, ta, tb, oa, ob, o, g1 = [gFront[1].x, gFront[1].y, 0], e2 = gFront[2], e3 = gFront[3]
		for i = 1 to ring.count do
		(
			A = [ring[i].x, ring[i].y, 0]; B = ring[if i == ring.count then 1 else i + 1]; B = [B.x, B.y, 0]
			ta = dot (A - g1) e2; tb = dot (B - g1) e2; oa = dot (A - g1) e3; ob = dot (B - g1) e3
			if (ta - x) * (tb - x) <= 0.0 and (abs (tb - ta)) > 1e-6 then
			(
				o = oa + (ob - oa) * (x - ta) / (tb - ta)
				if res == undefined or (front and o > res) or ((not front) and o < res) then res = o
			)
		)
		res
	)
	-- the plan of floor f at height z (a radical form: its body at that height)
	fn partyRing f z =
	(
		local m
		if gFormOn and gMsF.count >= f and gMsF[f] != undefined and gMsF[f][1] > 0 then
		(
			m = gMs[gMsF[f][1]]
			scRing m (amax #(m[2], amin #(m[3], z)))
		)
		else gPlans[f][1][1]
	)
	-- the highest point of a body's roof
	fn partyTopZ m = (local zt = m[3], p; for p in (scTop m) do zt = amax #(zt, p.z); zt)
	-- where the facade is at line t = x and height z: a radical form takes the outermost of all its bodies there
	-- (the face that is seen), a floor plan its own outline
	fn partyAt f z x fr =
	(
		local res = undefined, m, d
		if gFormOn and gMs.count > 0 then
		(
			-- (above m[3] a leaning face goes on in the same plane up to its tilted roof: scTop)
			for m in gMs do if m[10] <= 2 and z >= m[2] - 0.01 and z <= (partyTopZ m) + 0.01 then
			(
				d = partyFace (scRing m (amax #(m[2], z))) x fr
				if d != undefined and (res == undefined or (fr and d > res) or ((not fr) and d < res)) then res = d
			)
			if res == undefined then res = partyFace (partyRing f z) x fr
		)
		else res = partyFace (partyRing f z) x fr
		res
	)
	-- the facade at line t = x and height z, with the body it belongs to: #(d, body index) (0: the floor plan)
	fn partyHit f z x fr =
	(
		local res = undefined, mi = 0, k, m, d
		if gFormOn then for k = 1 to gMs.count do
		(
			m = gMs[k]
			if m[10] <= 2 and z >= m[2] - 0.01 and z <= (partyTopZ m) + 0.01 then
			(
				d = partyFace (scRing m (amax #(m[2], z))) x fr
				if d != undefined and (res == undefined or (fr and d > res) or ((not fr) and d < res)) then (res = d; mi = k)
			)
		)
		if res == undefined then (res = partyFace (partyRing f z) x fr; mi = 0)
		if res == undefined then undefined else #(res, mi)
	)
	-- how far a body's faces have slid along the front at height z (a face that leans sideways, a prow): the party
	-- wall slides with it, like the mullions of that face
	fn partyShear mi z =
	(
		local m, i, o = [0, 0, 0], p
		if mi < 1 or mi > gMs.count then return 0.0
		m = gMs[mi]
		for i = 1 to m[1].count do (p = scPt m i (amax #(m[2], z)); o += [p.x - m[1][i].x, p.y - m[1][i].y, 0])
		o /= m[1].count
		dot o gFront[2]
	)
	-- a party wall that slides with a leaning face never crosses a door opening below its head: there it keeps beside
	-- the jamb (the nearer side)
	fn partyAvoidDoor x z =
	(
		local zT = (levelOf 1) + bSlabT + (entDH()) + 0.9, sp, lo, hi
		if z > zT then return x
		for sp in (entSpans()) do
		(
			lo = sp[1] - 0.3 - 0.35; hi = sp[2] + 0.3 + 0.35
			if x > lo and x < hi then x = if (x - lo) < (hi - x) then lo else hi
		)
		x
	)
	-- where a party wall stands at height z on the face of body mi: it slides with a leaning face; on the front, a wall
	-- whose slide would cross a door stands upright up to the door head and leans from there (one straight run, no jog)
	fn partyLeanX x z mi fr =
	(
		local sh = partyShear mi z, zD = (levelOf 1) + bSlabT + (entDH()) + 0.9, shD, lo, hi, near = false, sp
		if not fr then return x + sh
		shD = partyShear mi zD
		lo = amin #(x, x + shD); hi = amax #(x, x + shD)
		for sp in (entSpans()) do if hi > sp[1] - 0.65 and lo < sp[2] + 0.65 then near = true
		if not near then return x + sh
		partyAvoidDoor (if z <= zD then x else x + sh - shD) z
	)
	-- builds the party walls (drawIt) and gives, for every floor, the volumes outside the facades where they stand
	-- (balconies, canopies, steps and cornices stop at them)
	fn partyWork drawIt =
	(
		local out = #(), s0, s1, dB, dF, W, n, k, x, f, z0, z1, side, fr, sg, d0, d1, pts, e2 = gFront[2], e3 = gFront[3], g1, vol, lo, hi, zTopR
		if not bTypeParts or gFront == undefined or not (bType == 30 or bType == 31) or gNF < 1 then return out
		radCtx()
		s0 = gRC[1]; s1 = gRC[2]; dB = gRC[3]; dF = gRC[4]; W = s1 - s0
		n = if bType == 30 then 2 else amax #(2, (W / 6.0 + 0.5) as integer)
		-- the houses are measured along the front (where their doors are): the party walls stand on the same lines,
		-- so a wall never lands on a door or its steps
		local nHs = houseN(), onFront = nHs >= 2
		if onFront then n = nHs
		g1 = [gFront[1].x, gFront[1].y, 0]
		zTopR = (levelOf gNF) + (heightOf gNF) + bSlabT + 0.6
		for f = 1 to gNF do append out #()
		for k = 1 to n - 1 do for f = 1 to gNF do for side = 1 to 2 do
		(
			x = if onFront then gFront[4] * k / n else s0 + W * k / n
			fr = side == 1; sg = if fr then 1.0 else -1.0
			z0 = if f == 1 then 0.0 else levelOf f
			z1 = if f == gNF then zTopR else levelOf (f + 1)
			-- a radical form: the wall runs up to the roof of the face it stands on (a tilted roof too), never stops
			-- half way up the facade
			if f == gNF and gFormOn then
			(
				local hT = partyHit f (levelOf gNF) x fr
				if hT != undefined and hT[2] > 0 then
				(
					local mT = gMs[hT[2]], xT = x + (partyShear hT[2] mT[3]), dTop = partyFace (scRing mT mT[3]) xT fr
					if dTop != undefined then z1 = scTopZ mT (ept gFront xT 0.0 dTop) (scMn mT)
				)
			)
			d0 = partyAt f z0 x fr; d1 = partyAt f z1 x fr
			if d0 != undefined and d1 != undefined then
			(
				-- drawn in steps of about 1 m, each following the facade there: a leaning face is followed closely; where
				-- the facade jumps (another body) the wall breaks instead of running across (no wall crossing a face)
				if drawIt then
				(
					local nS = amax #(1, ((z1 - z0) / 1.0 + 0.5) as integer), iS, za, zb, da, dbS, ha, hb, xa, xb
					for iS = 0 to nS - 1 do
					(
						za = z0 + (z1 - z0) * iS / nS; zb = z0 + (z1 - z0) * (iS + 1) / nS
						-- the face it stands on there, and the slide of that face at both heights
						ha = partyHit f za x fr; hb = partyHit f zb x fr
						xa = x; xb = x
						if ha != undefined then (xa = partyLeanX x za ha[2] fr; ha = partyHit f za xa fr)
						if hb != undefined then (xb = partyLeanX x zb hb[2] fr; hb = partyHit f zb xb fr)
						-- one piece only on one face (where the facade changes body the wall breaks)
						if ha != undefined and hb != undefined and ha[2] == hb[2] and (abs (ha[1] - hb[1])) < 1.2 then
						(
							da = ha[1]; dbS = hb[1]
							pts = #(ept gFront (xa - 0.15) za (da - sg * 0.6), ept gFront (xa - 0.15) za (da + sg * 0.8), ept gFront (xb - 0.15) zb (dbS + sg * 0.8), ept gFront (xb - 0.15) zb (dbS - sg * 0.6))
							-- the same turn of the outline on both sides (a solid seen from outside, never from inside)
							if not fr then pts = #(pts[4], pts[3], pts[2], pts[1])
							polyExtrude 1 pts e2 0.3
						)
					)
				)
				-- the volume outside the facade at the wall (2 cm off the facade, 8 m out)
				if fr then (lo = (amax #(d0, d1)) + 0.02; hi = lo + 8.0) else (hi = (amin #(d0, d1)) - 0.02; lo = hi - 8.0)
				vol = #(#(-e2, -(x - 0.17) - (dot e2 g1)), #(e2, (x + 0.17) + (dot e2 g1)), #(-e3, -lo - (dot e3 g1)), #(e3, hi + (dot e3 g1)), #([0, 0, -1], -(z0 - 0.5)), #([0, 0, 1], z1 + 0.6))
				append out[f] vol
			)
		)
		out
	)
	fn rectBox pts = (local x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9, q; for q in pts do (x0 = amin #(x0, q.x); y0 = amin #(y0, q.y); x1 = amax #(x1, q.x); y1 = amax #(y1, q.y)); #(x0, y0, x1, y1))
	-- hospital helipad, theatre fly tower, museum north-light (sawtooth) roof on the roof; government flagpoles,
	-- station platform canopies and the university lecture hall on the ground. zr = top of the roof slab
	fn typeParts zr isRad =
	(
		local s0, s1, dB, dF, W, D, c = [0, 0, 0], p, r, pts, k, n, q, rc, h, eg, pitch, t0, cm, dq, x
		if not bTypeParts or gFront == undefined or gSafe > 0 or gMassI != 1 then return false
		radCtx()
		s0 = gRC[1]; s1 = gRC[2]; dB = gRC[3]; dF = gRC[4]; W = s1 - s0; D = dF - dB
		for p in gPlans[gNF][1][1] do c += p
		c /= gPlans[gNF][1][1].count
		-- hospital: helipad on posts over the middle of the roof (4 floors or more)
		if bType == 12 and gNF >= 4 and not isRad then
		(
			r = amin #(8.0, 0.4 * (amin #(W, D)))
			rc = #(c.x - r, c.y - r, c.x + r, c.y + r)
			if r < 5.0 or (occHit rc m:0.3) then warn "Helipad left out (the roof is too small or taken)"
			else
			(
				pts = for k = 0 to 23 collect (c + [r * (cos (k * 15.0)), r * (sin (k * 15.0)), 0])
				planPrism 4 pts (zr + 1.4) (zr + 1.65)
				for k = 0 to 3 do rod 3 (c + [r * 0.6 * (cos (k * 90.0 + 45.0)), r * 0.6 * (sin (k * 90.0 + 45.0)), zr]) (c + [r * 0.6 * (cos (k * 90.0 + 45.0)), r * 0.6 * (sin (k * 90.0 + 45.0)), zr + 1.4]) 0.15
				-- the H and the touch-down circle (white)
				planPrism 13 #(c + [-2.2, -3.0, 0], c + [-1.4, -3.0, 0], c + [-1.4, 3.0, 0], c + [-2.2, 3.0, 0]) (zr + 1.65) (zr + 1.67)
				planPrism 13 #(c + [1.4, -3.0, 0], c + [2.2, -3.0, 0], c + [2.2, 3.0, 0], c + [1.4, 3.0, 0]) (zr + 1.65) (zr + 1.67)
				planPrism 13 #(c + [-1.4, -0.4, 0], c + [1.4, -0.4, 0], c + [1.4, 0.4, 0], c + [-1.4, 0.4, 0]) (zr + 1.65) (zr + 1.67)
				for k = 0 to 23 do (q = k * 15.0; planPrism 5 #(c + [(r - 0.6) * (cos q), (r - 0.6) * (sin q), 0], c + [(r - 0.6) * (cos (q + 15.0)), (r - 0.6) * (sin (q + 15.0)), 0], c + [(r - 0.3) * (cos (q + 15.0)), (r - 0.3) * (sin (q + 15.0)), 0], c + [(r - 0.3) * (cos q), (r - 0.3) * (sin q), 0]) (zr + 1.65) (zr + 1.67))
				occAdd rc
			)
		)
		-- theatre: the fly tower over the stage at the back of the roof
		if bType == 16 and not isRad then
		(
			pts = frontRect (s0 + W * 0.2) (s1 - W * 0.2) (dB + 0.6) (dB + D * 0.4)
			rc = rectBox pts
			h = amax #(8.0, zr * 0.6)
			if occHit rc m:0.2 then warn "Fly tower left out (that part of the roof is taken)"
			else (planPrism 1 pts zr (zr + h); planPrism 7 (frontRect (s0 + W * 0.2 - 0.3) (s1 - W * 0.2 + 0.3) (dB + 0.3) (dB + D * 0.4 + 0.3)) (zr + h) (zr + h + 0.4); occAdd rc)
		)
		-- museum: north-light (sawtooth) roof: rows of glass to the back, solid slopes to the front
		if bType == 14 and not isRad then
		(
			rc = rectBox (frontRect (s0 + 0.6) (s1 - 0.6) (dB + 0.6) (dF - 0.6))
			if occHit rc m:0.1 then warn "Sawtooth roof left out (roof items are in the way)"
			else
			(
				eg = #(ept gFront (s1 - 0.6) 0 (dB + 0.6), gFront[3], gFront[2], D - 1.2)
				pitch = 5.0; h = 2.0; n = amax #(1, ((D - 1.2) / pitch) as integer); pitch = (D - 1.2) / n
				for k = 0 to n - 1 do
				(
					t0 = k * pitch
					secPrism 7 eg #([t0, zr, 0], [t0 + pitch - 0.06, zr, 0], [t0 + pitch - 0.06, zr + h, 0]) (-(W - 1.2)) 0.0
					secPrism 2 eg #([t0 + pitch - 0.06, zr, 0], [t0 + pitch, zr, 0], [t0 + pitch, zr + h, 0], [t0 + pitch - 0.06, zr + h, 0]) (-(W - 1.2)) 0.0
				)
				occAdd rc
			)
		)
		-- government: three flagpoles in front of the entrance, beyond the steps
		if bType == 17 and gEnt != 5 then
		(
			cm = (gEntT0 + gEntT1) / 2.0; dq = amax #(6.0, bEntCan + 4.0)
			for k = -1 to 1 do
			(
				x = cm + k * 3.0
				planPrism 6 (frontRect (x - 0.5) (x + 0.5) (dq - 0.5) (dq + 0.5)) 0.0 0.3
				rod 3 (ept gFront x 0.3 dq) (ept gFront x 12.0 dq) 0.06
				secPrism 5 gFront #([x + 0.08, 10.4, 0], [x + 2.4, 10.4, 0], [x + 2.4, 11.9, 0], [x + 0.08, 11.9, 0]) dq (dq + 0.02)
			)
		)
		-- station: two platform canopies on columns behind the building
		if bType == 19 then
		(
			for k = 0 to 1 do
			(
				dq = dB - 4.0 - k * 12.0
				planPrism 7 (frontRect (s0 - 10.0) (s1 + 10.0) (dq - 7.0) dq) 4.6 4.9
				n = amax #(2, ((W + 20.0) / 8.0) as integer)
				for q = 0 to n do rod 3 (ept gFront (s0 - 10.0 + (W + 20.0) * q / n) 0.0 (dq - 3.5)) (ept gFront (s0 - 10.0 + (W + 20.0) * q / n) 4.6 (dq - 3.5)) 0.18
				planPrism 6 (frontRect (s0 - 10.0) (s1 + 10.0) (dq - 6.5) (dq - 0.5)) 0.0 0.9
			)
		)
		-- university: a lecture hall on the right side, its roof rising to the back (the seats inside)
		if bType == 11 then
		(
			eg = #(ept gFront s1 0 dF, -gFront[3], gFront[2], D)
			k = amin #(18.0, D)
			secPrism 1 eg #([0.0, 0.0, 0], [k, 0.0, 0], [k, 12.0, 0], [0.0, 7.0, 0]) 0.0 14.0
			secPrism 2 eg #([0.4, 0.4, 0], [k - 0.4, 0.4, 0], [k - 0.4, 2.8, 0], [0.4, 2.8, 0]) 14.0 14.04
		)
		-- mall: a long glass skylight (a glazed gable on a low curb) over the middle of the roof: the atrium
		if bType == 18 and not isRad then
		(
			local sw = amin #(W * 0.25, 14.0), sl = D * 0.6, sh = sw * 0.35, e18
			rc = rectBox (frontRect ((s0 + s1) / 2.0 - sw / 2.0 - 0.5) ((s0 + s1) / 2.0 + sw / 2.0 + 0.5) (dB + (D - sl) / 2.0) (dB + (D + sl) / 2.0))
			if occHit rc m:0.2 then warn "Mall skylight left out (roof items are in the way)"
			else
			(
				planPrism 4 (frontRect ((s0 + s1) / 2.0 - sw / 2.0) ((s0 + s1) / 2.0 + sw / 2.0) (dB + (D - sl) / 2.0) (dB + (D + sl) / 2.0)) zr (zr + 0.6)
				e18 = #(ept gFront ((s0 + s1) / 2.0 - sw / 2.0) 0 (dB + (D - sl) / 2.0), gFront[2], -gFront[3], sw)
				secPrism 2 e18 #([0.0, zr + 0.6, 0], [sw, zr + 0.6, 0], [sw / 2.0, zr + 0.6 + sh, 0]) (-sl) 0.0
				for k = 0 to (sl / 3.0) as integer do rod 3 (ept e18 0.0 (zr + 0.6) (-k * 3.0)) (ept e18 (sw / 2.0) (zr + 0.6 + sh) (-k * 3.0)) 0.06
				for k = 0 to (sl / 3.0) as integer do rod 3 (ept e18 sw (zr + 0.6) (-k * 3.0)) (ept e18 (sw / 2.0) (zr + 0.6 + sh) (-k * 3.0)) 0.06
				occAdd rc
			)
		)
		-- church: the apse (a half round end) behind the altar at the far end, a rose window over the entrance
		if bType == 8 and not isRad then
		(
			local ra = amin #(W * 0.32, 5.0), ha = (heightOf 1) * 0.85, cb = ept gFront ((s0 + s1) / 2.0) 0 dB, ap = #(), q2
			for k = 0 to 12 do (q2 = k * 15.0; append ap (cb + gFront[2] * (ra * (cos q2)) - gFront[3] * (ra * (sin q2))))
			planPrism 1 ap 0.0 ha
			planPrism 7 ap ha (ha + 0.3)
			if gEnt != 5 then
			(
				cm = (gEntT0 + gEntT1) / 2.0; h = (levelOf 2) + (heightOf 2) * 0.45
				local rr2 = amin #(1.8, W * 0.12), rp = for k = 0 to 23 collect [cm + rr2 * (cos (k * 15.0)), h + rr2 * (sin (k * 15.0)), 0]
				secPrism 2 gFront rp 0.01 0.06
				for k = 0 to 7 do rod 13 (ept gFront cm h 0.07) (ept gFront (cm + rr2 * (cos (k * 45.0))) (h + rr2 * (sin (k * 45.0))) 0.07) 0.05
				for k = 0 to 23 do rod 13 (ept gFront (cm + rr2 * (cos (k * 15.0))) (h + rr2 * (sin (k * 15.0))) 0.07) (ept gFront (cm + rr2 * (cos ((k + 1) * 15.0))) (h + rr2 * (sin ((k + 1) * 15.0))) 0.07) 0.08
			)
		)
		-- gas station: the pump canopy on four columns in front of the shop, three pump islands under it
		if bType == 21 then
		(
			local cw = amax #(20.0, W + 8.0), c0 = (s0 + s1) / 2.0 - cw / 2.0, d0 = dF + 5.0, d1 = dF + 19.0
			planPrism 4 (frontRect c0 (c0 + cw) d0 d1) 5.2 5.5
			planPrism 5 (frontRect (c0 - 0.1) (c0 + cw + 0.1) (d0 - 0.1) (d1 + 0.1)) 5.5 6.3
			planPrism 4 (frontRect c0 (c0 + cw) d0 d1) 6.3 6.4
			for x in #(c0 + 2.0, c0 + cw - 2.0) do for dq in #(d0 + 2.5, d1 - 2.5) do planPrism 3 (frontRect (x - 0.25) (x + 0.25) (dq - 0.25) (dq + 0.25)) 0.0 5.2
			for k = 1 to 3 do
			(
				x = c0 + cw * k / 4.0
				planPrism 6 (frontRect (x - 0.6) (x + 0.6) (d0 + 3.0) (d1 - 3.0)) 0.0 0.2
				for dq in #(d0 + 5.0, d1 - 5.0) do planPrism 5 (frontRect (x - 0.3) (x + 0.3) (dq - 0.4) (dq + 0.4)) 0.2 2.0
			)
		)
		-- pharmacy: the green cross sign over the entrance, standing out of the facade
		if bType == 23 and gEnt != 5 then
		(
			cm = (gEntT0 + gEntT1) / 2.0; h = (heightOf 1) + 0.9
			secPrism 14 gFront #([cm - 0.2, h - 0.6, 0], [cm + 0.2, h - 0.6, 0], [cm + 0.2, h + 0.6, 0], [cm - 0.2, h + 0.6, 0]) 0.05 0.3
			secPrism 14 gFront #([cm - 0.6, h - 0.2, 0], [cm + 0.6, h - 0.2, 0], [cm + 0.6, h + 0.2, 0], [cm - 0.6, h + 0.2, 0]) 0.05 0.3
		)
		-- restaurant / cafe: an outdoor terrace under a pergola in front
		if bType == 25 then
		(
			-- the pergola stands 0.2 m over the top of the doors (never lower)
			local pw = W * 0.7, p0 = (s0 + s1) / 2.0 - pw / 2.0, zp = amax #(3.0, (levelOf 1) + bSlabT + (entDH()) + 0.4)
			for x in #(p0 + 0.15, p0 + pw - 0.15) do for dq in #(dF + 0.5, dF + 4.5) do planPrism 3 (frontRect (x - 0.1) (x + 0.1) (dq - 0.1) (dq + 0.1)) 0.0 zp
			for dq in #(dF + 0.5, dF + 4.5) do planPrism 3 (frontRect p0 (p0 + pw) (dq - 0.1) (dq + 0.1)) (zp - 0.2) zp
			n = amax #(4, (pw / 0.5) as integer)
			for k = 0 to n do (x = p0 + pw * k / n; planPrism 12 (frontRect (x - 0.04) (x + 0.04) dF (dF + 5.0)) zp (zp + 0.2))
			planPrism 6 (frontRect p0 (p0 + pw) dF (dF + 5.0)) 0.0 0.15
		)
		-- kiosk: an awning over its front with the door (a radical form gets its door cut into the form instead)
		-- (on the pavement, no steps; the awning 0.2 m over the top of the service window)
		if bType == 26 and not gFormG then (local za = (levelOf 1) + bSlabT + (entDH()) + 0.2; planPrism 5 (frontRect (s0 - 0.3) (s1 + 0.3) dF (dF + 1.2)) za (za + 0.12))
		-- a radical kiosk: the awning over its door starts from the face where it really is at that height (it is
		-- cut to the face, it never floats in front of it nor runs into it)
		if bType == 26 and gFormG and gEnt != 5 then
		(
			local zk = (levelOf 1) + bSlabT + (entDH()) + 0.75, dk0, dk1, rk = partyRing 1 zk
			dk0 = partyFace rk (gEntT0 - 0.3) true; dk1 = partyFace rk (gEntT1 + 0.3) true
			if dk0 != undefined and dk1 != undefined then planPrism 5 (frontRect (gEntT0 - 0.5) (gEntT1 + 0.5) ((amin #(dk0, dk1)) - 0.3) ((amax #(dk0, dk1)) + 1.2)) zk (zk + 0.12)
		)
		-- twin villa / townhouses: party walls that stand out of the facades between the houses
		-- (they follow the facade on every floor: a floor that turns / slides, a leaning radical face)
		if bType == 30 or bType == 31 then
		(
			partyWork true
			if bType == 30 then warn "Twin villa: two mirrored houses, each with its own entrance and garage"
		)
	)
	-- ================= DRAWN FACADES: the openings you draw on an elevation are built as they are (every style) ======
	-- the openings of a spline drawn in the Front (front facades) or the Left view (side facades): #(a0, a1, z0, z1)
	fn openRects spl side =
	(
		local rr = shapeNodeRings spl (bldTm()), r, p, out = #(), a0, a1, z0, z1
		for r in rr do
		(
			a0 = 1e9; a1 = -1e9; z0 = 1e9; z1 = -1e9
			for p in r do (a0 = amin #(a0, (if side then p.y else p.x)); a1 = amax #(a1, (if side then p.y else p.x)); z0 = amin #(z0, p.z); z1 = amax #(z1, p.z))
			if a1 - a0 > 0.2 and z1 - z0 > 0.2 then append out #(a0, a1, z0, z1)
		)
		out
	)
	-- 1 a front facade, 2 a side facade, 0 the style draws it
	fn drawnKind eg = if gOpF.count > 0 and eg[3].y < -0.7 then 1 else if gOpS.count > 0 and (abs eg[3].x) > 0.7 then 2 else 0
	-- a facade from your openings: the wall round them (25 cm), the glass and the frame in each opening
	fn openFacade eg f y fh =
	(
		local kd = drawnKind eg, ops = #(), o, a, b, z0 = y + bSlabT, z1 = y + fh, L = eg[4], ts = #(0.0, L), i, ta, tb, tm, zs, zz, k, ins, za, zb, md = 1, dw = 0.25
		-- each opening along this facade (t from the corner of the edge), cut to this floor
		for o in (if kd == 1 then gOpF else gOpS) do
		(
			if kd == 1 then (a = (o[1] - eg[1].x) / eg[2].x; b = (o[2] - eg[1].x) / eg[2].x) else (a = (o[1] - eg[1].y) / eg[2].y; b = (o[2] - eg[1].y) / eg[2].y)
			if a > b then (k = a; a = b; b = k)
			a = amax #(0.0, a); b = amin #(L, b); za = amax #(z0, o[3]); zb = amin #(z1, o[4])
			if b - a > 0.1 and zb - za > 0.1 then (append ops #(a, b, za, zb); append ts a; append ts b)
		)
		sort ts
		-- the wall: between every two breaks, the heights that no opening takes
		for i = 1 to ts.count - 1 do
		(
			ta = ts[i]; tb = ts[i + 1]
			if tb - ta > 0.005 then
			(
				tm = (ta + tb) / 2.0
				zs = #(z0)
				for o in ops do if tm > o[1] and tm < o[2] then (append zs o[3]; append zs o[4])
				append zs z1
				sort zs
				-- the solid runs: z0..first opening, between openings, last opening..z1 (zs comes in pairs)
				k = 1
				while k < zs.count do
				(
					za = zs[k]; zb = zs[k + 1]
					ins = false
					for o in ops do if tm > o[1] and tm < o[2] and za >= o[3] - 0.001 and zb <= o[4] + 0.001 then ins = true
					if not ins and zb - za > 0.005 then ebox md eg ta tb za zb (-dw) 0
					k += 1
				)
			)
		)
		-- every opening dressed as the style dresses its own (the same parts as the generated facades): an opening
		-- that stands on the floor is a door (with the balcony in front of it when the style has balconies, a railing
		-- across it when not); any other is a window, arched in the arched styles, with the style's frame, surround,
		-- shutters and shading
		local a0, a1, w0, w1, dr, bDep, kw
		for o in ops do
		(
			a0 = o[1]; a1 = o[2]; w0 = o[3]; w1 = o[4]
			dr = w0 <= z0 + 0.15 and (a1 - a0) >= 0.7
			if dr then
			(
				doorUnit eg a0 a1 w0 w1 (if vDoorStyle > 0 then vDoorStyle else 2) vReveal
				if f > 1 then
				(
					if vBalcony > 0 then
					(
						bDep = amax #(vBalDepth, balMin())
						ebox 4 eg (amax #(0.0, a0 - 0.4)) (amin #(L, a1 + 0.4)) y z0 0 bDep
						railRun eg (amax #(0.0, a0 - 0.4)) (amin #(L, a1 + 0.4)) z0 bDep vRail 1.1
						railRun #(eg[1] + eg[2] * (amax #(0.0, a0 - 0.4)), eg[3], -eg[2]) 0 bDep z0 0 vRail 1.1
						railRun #(eg[1] + eg[2] * (amin #(L, a1 + 0.4)), eg[3], eg[2]) 0 bDep z0 0 vRail 1.1
					)
					else railRun eg a0 a1 z0 0.12 vRail 1.0
				)
			)
			else
			(
				kw = if vFacade == 8 then archKind() else 1
				winOpening eg a0 a1 w0 w1 a0 a1 w0 w1 kw false
				if vFrames > 0 and not (bFast or gFastOv or gSafe > 0) and not (isCls()) and not (isEgy()) then
				(
					ebox 5 eg (a0 - 0.12) (a1 + 0.12) w1 (w1 + 0.12) 0 vFrames; ebox 5 eg (a0 - 0.12) (a1 + 0.12) (w0 - 0.12) w0 0 vFrames
					ebox 5 eg (a0 - 0.12) a0 w0 w1 0 vFrames; ebox 5 eg a1 (a1 + 0.12) w0 w1 0 vFrames
				)
				if isCls() then classicSurround eg a0 a1 w0 w1 z0 z1 1 f
				if isEgy() then egyFrame eg a0 a1 w0 w1 (z1 + 0.08)
				if vStyle == 4 and vSub != 2 then shutters eg a0 a1 w0 w1 0.3 (L - 0.3)
			)
			shading eg f a0 a1 w0 w1 dr
		)
	)
	-- ================= SPECIAL ELEMENTS (every style): entrance canopy, exoskeleton, spiral ramp, roof shell =========
	fn specCanopy =
	(
		local eg = gFront, t, w = bSpCanW, d = bSpCanD, z = (heightOf 1) - 0.6, k, a0, a1, n = 12, pts
		if eg == undefined then return false
		t = eg[4] * bEntPos / 100.0
		case bSpCan of
		(
			2: ebox 4 eg (t - w / 2.0) (t + w / 2.0) z (z + 0.25) 0 d
			3:
			(
				-- a curved shell: a quarter circle out from the wall
				for k = 0 to n - 1 do
				(
					a0 = 90.0 * k / n; a1 = 90.0 * (k + 1) / n
					pts = #(ept eg (t - w / 2.0) (z + d * 0.5 * (sin a0)) (d * (1.0 - (cos a0))), ept eg (t + w / 2.0) (z + d * 0.5 * (sin a0)) (d * (1.0 - (cos a0))), ept eg (t + w / 2.0) (z + d * 0.5 * (sin a1)) (d * (1.0 - (cos a1))), ept eg (t - w / 2.0) (z + d * 0.5 * (sin a1)) (d * (1.0 - (cos a1))))
					polyExtrude 1 pts [0, 0, -1] 0.12
				)
			)
			4:
			(
				-- glass on steel arms
				ebox 2 eg (t - w / 2.0) (t + w / 2.0) z (z + 0.04) 0 d
				for k = 0 to 3 do (a0 = t - w / 2.0 + w * k / 3.0; rod 3 (ept eg a0 (z + 0.8) 0) (ept eg a0 z d) 0.05)
			)
		)
		true
	)
	fn specExo =
	(
		local f, eg, y, h, n, k, t0, t1, o = bSpExoO
		for f = 1 to gNF do
		(
			y = levelOf f; h = heightOf f
			for eg in (edgesOf (facadeRings gPlans[f][1])) do if not eg[6] and eg[4] > 2.0 then
			(
				n = amax #(1, (eg[4] / bSpExoS + 0.5) as integer)
				for k = 0 to n - 1 do
				(
					t0 = eg[4] * k / n; t1 = eg[4] * (k + 1) / n
					case bSpExo of
					(
						2: (rod 3 (ept eg t0 y o) (ept eg t1 (y + h) o) 0.12; rod 3 (ept eg t1 y o) (ept eg t0 (y + h) o) 0.12)
						3: ebox 3 eg (t0 - 0.12) (t0 + 0.12) y (y + h) 0 (o + 0.4)
						default: (rod 3 (ept eg t0 y o) (ept eg t0 (y + h) o) 0.12; rod 3 (ept eg t0 (y + h) o) (ept eg t1 (y + h) o) 0.1)
					)
				)
			)
		)
	)
	fn specRamp =
	(
		local bb = gBB, c, R = bSpRampR, w = 2.4, z0 = 0.0, z1 = (levelOf gNF), n, k, a0, a1, za, zb, p, turns, r0
		if bb == undefined then return false
		c = [bb[3] + R + 1.0, bb[2] - R - 1.0, 0]
		if bSpRampAt == 2 then c = [bb[1] - R - 1.0, bb[2] - R - 1.0, 0]
		if bSpRampAt == 3 then c = [bb[3] + R + 1.0, bb[4] + R + 1.0, 0]
		if bSpRampAt == 4 then c = [bb[1] - R - 1.0, bb[4] + R + 1.0, 0]
		turns = amax #(1.0, (z1 - z0) / 4.5)
		n = (turns * 24) as integer
		r0 = R - w
		for k = 0 to n - 1 do
		(
			a0 = 360.0 * turns * k / n; a1 = 360.0 * turns * (k + 1) / n
			za = z0 + (z1 - z0) * k / n; zb = z0 + (z1 - z0) * (k + 1) / n
			polyExtrude 4 #(c + [r0 * (cos a0), r0 * (sin a0), za], c + [R * (cos a0), R * (sin a0), za], c + [R * (cos a1), R * (sin a1), zb], c + [r0 * (cos a1), r0 * (sin a1), zb]) [0, 0, -1] 0.3
			rod 3 (c + [R * (cos a0), R * (sin a0), za + 1.0]) (c + [R * (cos a1), R * (sin a1), zb + 1.0]) 0.03
		)
		-- the round core it winds about
		prism 1 c (r0 - 0.05) 0.0 (z1 + 1.2) 24
	)
	fn specShell =
	(
		local r = gPlans[gNF][1][1], x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9, p, zt = (levelOf gNF) + (heightOf gNF) + bSlabT, n = 16, k, a0, a1, rise, hw, cx
		for p in r do (x0 = amin #(x0, p.x); x1 = amax #(x1, p.x); y0 = amin #(y0, p.y); y1 = amax #(y1, p.y))
		hw = (y1 - y0) / 2.0; cx = (y0 + y1) / 2.0
		rise = hw * (if bSpShell == 2 then 0.6 else 0.25)
		for k = 0 to n - 1 do
		(
			a0 = 180.0 * k / n; a1 = 180.0 * (k + 1) / n
			if bSpShell == 3 then
			(
				-- a wave: the shell rises and falls along the building
				polyExtrude 1 #([x0 + (x1 - x0) * k / n, y0, zt + rise * (1.0 + (sin (360.0 * k / n)))], [x0 + (x1 - x0) * (k + 1) / n, y0, zt + rise * (1.0 + (sin (360.0 * (k + 1) / n)))], [x0 + (x1 - x0) * (k + 1) / n, y1, zt + rise * (1.0 + (sin (360.0 * (k + 1) / n)))], [x0 + (x1 - x0) * k / n, y1, zt + rise * (1.0 + (sin (360.0 * k / n)))]) [0, 0, -1] 0.15
			)
			else polyExtrude 1 #([x0, cx - hw * (cos a0), zt + rise * (sin a0)], [x1, cx - hw * (cos a0), zt + rise * (sin a0)], [x1, cx - hw * (cos a1), zt + rise * (sin a1)], [x0, cx - hw * (cos a1), zt + rise * (sin a1)]) [0, 0, -1] 0.15
		)
	)
	fn specialParts =
	(
		if bSpCan > 1 then try (specCanopy()) catch (warn "Special: the canopy failed")
		if bSpExo > 1 then try (specExo()) catch (warn "Special: the exoskeleton failed")
		if bSpRamp then try (specRamp()) catch (warn "Special: the ramp failed")
		if bSpShell > 1 then try (specShell()) catch (warn "Special: the roof shell failed")
	)
	-- the drawings read before the floors: the elevations (and from them the number of floors), the plans per floor
	-- the sloped tops of your elevations (a gable, a pointed front, a sloping roof line): every top edge that is not
	-- level cuts the building above it (a volume taken away, the same way as a carved void), and a sloped roof is laid
	-- on the cut. The floors are made from the outline boxed up to the top of each slope (a slope becomes a step up to
	-- its high end), so every floor under the slope is built and then cut by it.
	fn elevBoxed poly =
	(
		local out = #(), i, j, a, b, dx, dz, ln, s2 = (if (polyArea2 poly) >= 0 then 1.0 else -1.0), nz
		for i = 1 to poly.count do
		(
			j = if i == poly.count then 1 else i + 1
			a = poly[i]; b = poly[j]
			append out a
			dx = b.x - a.x; dz = b.y - a.y; ln = sqrt (dx * dx + dz * dz); nz = -s2 * dx
			if ln > 0.3 and (abs dx) > 0.3 and nz > 0.1 * ln and (abs dz) > 0.05 * (abs dx) then
			(
				if dz > 0 then append out [a.x, b.y, 0] else append out [b.x, a.y, 0]
			)
		)
		out
	)
	fn elevSlopes =
	(
		local poly, ax, i, j, a, b, dx, dz, ln, s2, nx, nz, k, x0, x1, nv, d, vol, pMn, pMx, xa, xb, uv, za, eE
		gElSlV = #(); gElCaps = #()
		for poly in #(#(gElF, 1), #(gElS, 2)) where poly[1].count >= 3 do
		(
			ax = poly[2]
			pMn = 1e9; pMx = -1e9
			for a in poly[1] do (pMn = amin #(pMn, a.x); pMx = amax #(pMx, a.x))
			s2 = if (polyArea2 poly[1]) >= 0 then 1.0 else -1.0
			for i = 1 to poly[1].count do
			(
				j = if i == poly[1].count then 1 else i + 1
				a = poly[1][i]; b = poly[1][j]
				dx = b.x - a.x; dz = b.y - a.y; ln = sqrt (dx * dx + dz * dz)
				-- the outward side of the edge (the outline turns either way)
				nx = s2 * dz; nz = -s2 * dx
				if ln > 0.3 and (abs dx) > 0.3 and nz > 0.1 * ln and (abs dz) > 0.05 * (abs dx) then
				(
					k = dz / dx
					x0 = amin #(a.x, b.x); x1 = amax #(a.x, b.x)
					nv = if ax == 1 then [k, 0, -1] else [0, k, -1]
					d = k * a.x - a.y
					-- the cut reaches a hair past its own ends (no uncut sliver where two slopes meet); at the outer end of the
					-- outline it also takes what stands out of the side walls (fins, frames, parapets) above the eave there
					xa = x0 - 0.02; xb = x1 + 0.02
					uv = if ax == 1 then [1, 0, 0] else [0, 1, 0]
					vol = #(#(-uv, -xa), #(uv, xb), #(nv / (length nv), d / (length nv)))
					append gElSlV vol
					for eE in #(#(x0, pMn, -1.0), #(x1, pMx, 1.0)) where (abs (eE[1] - eE[2])) < 0.05 do
					(
						za = a.y + k * (eE[1] - a.x)
						append gElSlV #(#(-uv * eE[3], -eE[3] * eE[1] + 0.02), #(uv * eE[3], eE[3] * eE[1] + 6.0), #([0, 0, -1], -za))
					)
					append gElCaps #(ax, x0, x1, a.y + k * (x0 - a.x), a.y + k * (x1 - a.x), k)
				)
			)
		)
		-- the floors follow the boxed outlines
		if gElCaps.count > 0 then (if gElF.count >= 3 then gElF = elevBoxed gElF; if gElS.count >= 3 then gElS = elevBoxed gElS)
		gElCaps.count
	)
	-- the sloped roofs on the cuts: across the whole depth of the plan (a front slope runs back to the back wall)
	fn elevCaps =
	(
		local c, lo = 1e9, hi = -1e9, p, q, w, t = 0.25, o
		if gElCaps.count == 0 then return false
		for c in gElCaps do
		(
			lo = 1e9; hi = -1e9
			for p in gPlans[1][1][1] do (q = if c[1] == 1 then p.y else p.x; lo = amin #(lo, q); hi = amax #(hi, q))
			lo -= 0.05; hi += 0.05
			if c[1] == 1 then
			(
				w = normalize [-c[6], 0, 1]; o = w * t
				addQuad [c[2], lo, c[4]] [c[3], lo, c[5]] [c[3], hi, c[5]] [c[2], hi, c[4]] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 7 w
				addQuad ([c[2], lo, c[4]] - o) ([c[3], lo, c[5]] - o) ([c[3], hi, c[5]] - o) ([c[2], hi, c[4]] - o) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 7 (-w)
				-- the two ends of the roof slab (front and back edges)
				addQuad [c[2], lo, c[4]] [c[3], lo, c[5]] ([c[3], lo, c[5]] - o) ([c[2], lo, c[4]] - o) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 7 [0, -1, 0]
				addQuad [c[2], hi, c[4]] [c[3], hi, c[5]] ([c[3], hi, c[5]] - o) ([c[2], hi, c[4]] - o) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 7 [0, 1, 0]
			)
			else
			(
				w = normalize [0, -c[6], 1]; o = w * t
				addQuad [lo, c[2], c[4]] [lo, c[3], c[5]] [hi, c[3], c[5]] [hi, c[2], c[4]] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 7 w
				addQuad ([lo, c[2], c[4]] - o) ([lo, c[3], c[5]] - o) ([hi, c[3], c[5]] - o) ([hi, c[2], c[4]] - o) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 7 (-w)
				addQuad [lo, c[2], c[4]] [lo, c[3], c[5]] ([lo, c[3], c[5]] - o) ([lo, c[2], c[4]] - o) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 7 [-1, 0, 0]
				addQuad [hi, c[2], c[4]] [hi, c[3], c[5]] ([hi, c[3], c[5]] - o) ([hi, c[2], c[4]] - o) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 7 [1, 0, 0]
			)
		)
		true
	)
	fn drawSetup =
	(
		local ztop = -1e9, p, n, f, nd, rr, zf, k, ring, best, bi, i, a, rr2, hr, msh, tm, vs, fs, zlo, zhi
		gElF = #(); gElS = #(); gPlanSp = #(); gSecP = #(); gOpF = #(); gOpS = #()
		if bOpenF != undefined and (isValidNode bOpenF) then gOpF = openRects bOpenF false
		if bOpenS != undefined and (isValidNode bOpenS) then gOpS = openRects bOpenS true
		-- a modelled mass: cut at the middle of every floor (the floors from its height)
		if bSecNode != undefined and (isValidNode bSecNode) and gMass == undefined then
		(
			msh = snapshotAsMesh bSecNode
			tm = bldTm(); vs = #(); fs = #(); zlo = 1e9; zhi = -1e9
			for i = 1 to msh.numverts do (p = ((getVert msh i) * tm) / gM; append vs p; zlo = amin #(zlo, p.z); zhi = amax #(zhi, p.z))
			for i = 1 to msh.numfaces do (p = getFace msh i; append fs #(p.x as integer, p.y as integer, p.z as integer))
			delete msh
			if bElevFloors then
			(
				gNF = 200; calcLevels(); n = 0
				for f = 1 to 199 do if (levelOf f) + (heightOf f) <= zhi + 0.3 then n = f
				gNF = amax #(1, n); calcLevels()
			)
			for f = 1 to gNF do
			(
				rr = secRings (meshSection vs fs ((levelOf f) + (heightOf f) * 0.5))
				-- a floor the mass does not reach keeps the floor below (and a note)
				if rr.count == 0 then (rr = if gSecP.count > 0 then deepCopy gSecP[gSecP.count] else #(); if f > 1 then warn ("Your mass does not reach floor " + (f as string)))
				append gSecP rr
			)
		)
		if bElevF != undefined and (isValidNode bElevF) then gElF = elevPoly bElevF false
		if bElevS != undefined and (isValidNode bElevS) then gElS = elevPoly bElevS true
		elevSlopes()
		-- the floors that fit under the top of the elevations
		if bElevFloors and (gElF.count > 0 or gElS.count > 0) and gMass == undefined then
		(
			for p in gElF do ztop = amax #(ztop, p.y)
			for p in gElS do ztop = amax #(ztop, p.y)
			gNF = 200; calcLevels(); n = 0
			-- under a sloped top (a gable, a pointed front) a floor counts while a metre of it stands under the top: the slope
			-- cuts what rises above it, so the space under the apex is built, not left open
			for f = 1 to 199 do if (if gElCaps.count > 0 then (levelOf f) <= ztop - 1.0 else (levelOf f) + (heightOf f) <= ztop + 0.3) then n = f
			gNF = amax #(1, n); calcLevels()
		)
		-- the plans: each closed spline is the plan from the floor at its height up (until the next one)
		for nd in bPlanNodes do if nd != undefined and (isValidNode nd) then
		(
			rr = shapeNodeRings nd (bldTm())
			if rr.count > 0 then
			(
				best = 0.0; bi = 1
				for i = 1 to rr.count do (a = abs (polyArea2 rr[i]); if a > best then (best = a; bi = i))
				ring = #(); zf = 0.0
				for p in rr[bi] do (append ring [p.x, p.y, 0]; zf += p.z)
				zf /= rr[bi].count
				k = 1; for f = 1 to gNF do if (levelOf f) <= zf + 0.3 then k = f
				if (polyArea2 ring) < 0 then ring = revPts ring
				rr2 = #(ring)
				for i = 1 to rr.count do if i != bi and rr2.count < 2 and (inRing ring rr[i][1].x rr[i][1].y) then (hr = #(); for p in rr[i] do append hr [p.x, p.y, 0]; append rr2 hr)
				append gPlanSp #(k, rr2)
			)
		)
	)
	fn genMass =
	(
		local rings, pcs, y, fh, edges, best, sc, yr, eg, f, sp, dsp, hit, tF, fmid, rT, p
		seed (bSeed + gMassI - 1)
		calcLevels()
		try (drawSetup()) catch (gElF = #(); gElS = #(); gPlanSp = #(); warn "Your drawings (plans / elevations) could not be read")
		loadFloor 1
		gPlans = #()
		for k = 1 to gNF do (floorStyle k; append gPlans (floorPlan k))
		-- organic floors stay inside the slab edge of the floor below
		for k = 2 to gNF do (floorStyle k; if isOrg() then clampInside k)
		floorStyle 1
		-- radical deconstructivist: a sharp prow on one corner of the floors from floor F up
		-- radical deconstructivist: the form is designed first; the floors are its level sections
		gMs = #(); gMsF = #(); gScStr = #(); gSlotPair = #(); gJoints = #(); gBonds = #(); gAudRed = #(); gReg = #(); gRoofFR = #(); gSlabFR = #(); gFormOn = false; gFormG = false; gFormTilt = false
		gVoidV = #()
		if (radOn()) and gSafe == 0 and gMassI == 1 then (scDesign(); scVoidSetup())
		-- the sloped tops of your elevations are taken away like carved voids (every floor part above them)
		if not (radOn()) then for cv0 in gElSlV do append gVoidV cv0
		-- organic: a straight piece of front for the entrance (the curve cut at the entrance)
		gOrgCut = 0.0; gOrgW = 0.0; gXE = #(); gCore = undefined; gCoreR = undefined; gCoreAll = #(); gRoofOcc = #()
		if (isOrg()) and gSafe == 0 then orgFlatFront()
		-- entrance on the longest front facade of the ground floor
		gFront = pickFront (facadeRings (courtRings gPlans[1][1]))
		for p in gPlans[1][1][1] do (if gBB == undefined then gBB = #(p.x, p.y, p.x, p.y) else (gBB[1] = amin #(gBB[1], p.x); gBB[2] = amin #(gBB[2], p.y); gBB[3] = amax #(gBB[3], p.x); gBB[4] = amax #(gBB[4], p.y)))
		if gFront != undefined then (gEntT0 = amax #(0.3, gFront[4] * bEntPos / 100.0 - bEntW / 2.0); gEntT1 = amin #(gFront[4] - 0.3, gEntT0 + bEntW)) else (gEntT0 = 0.0; gEntT1 = 0.0)
		-- the cut organic front: the entrance fills the straight piece, centred
		if gOrgCut > 0.0 and gFront != undefined then (gEntT0 = amax #(0.3, (gFront[4] - gOrgW) / 2.0); gEntT1 = amin #(gFront[4] - 0.3, gEntT0 + gOrgW))
		-- twin villa / townhouses: the main entrance is the door of the first house (the others: see xEntSetup)
		if houseN() > 1 then (local hd0 = houseDoor 0; gEntT0 = hd0[1]; gEntT1 = hd0[2])
		if gMassI == 1 and gFront != undefined then (gEntPt = ept gFront ((gEntT0 + gEntT1) / 2.0) 0 0.0; gFront1 = gFront; gE0 = gEntT0; gE1 = gEntT1)
		append gGround gPlans[1][1][1]
		-- facade grid: arcades / pilotis keep a column on every corner, so all floors start their bays after it
		gGridM = if bGround == 3 or bGround == 4 then bColW * 0.65 else if bGround == 5 then (bColW + 0.1) / 2.0 else 0.0
		-- entrance actually built: a double-height portal needs the same front wall on floors 1 and 2
		gEnt = bEnt
		-- organic buildings never get a sharp pitched roof
		gRoof = if gMRoof != undefined then gMRoof else if (isOrg()) and bRoof >= 4 then 3 else bRoof
		if gEnt == 3 and not (frontAligned()) then gEnt = 1
		-- arcade: the entrance takes the arch bay nearest to the chosen position, centred on it
		if gFront != undefined and (bGround == 3 or bGround == 4) and gEnt != 5 then
		(
			local gb = gridBays gFront, gw = gridW gFront, kb, cc, hw
			kb = amax #(0, amin #(gb - 1, (((gFront[4] * bEntPos / 100.0) - gGridM) / gw) as integer))
			cc = gGridM + (kb + 0.5) * gw; hw = (amin #(bEntW, gw - bColW - 0.4)) / 2.0
			gEntT0 = cc - hw; gEntT1 = cc + hw
		)
		gDoorSegs = #(); gTerrDoor = #(); gTerrCh = #()
		if gMassI == 1 and gSafe == 0 then xEntSetup()
		gRadKeep = #(); gRadNoCan = false
		-- radical forms from the ground: the entrance is cut into the form (a plain door, no canopy, no portico)
		if gFormG and gEnt != 5 then (gEnt = 1; gRadNoCan = true)
		if gSafe == 0 and not gLite and (bStIn > 1 or bLifts > 0) and not ((isOrg()) and bSkin and not gNoSkin and not bMix2) then coreSetup()
		if (isOrg()) and bSkin and not gNoSkin and not bMix2 then
		(
			skinBuilding()
			yr = (levelOf gNF) + (heightOf gNF)
			if gSafe == 0 and gMassI == 1 then skinEntrance()
			-- floating slabs around the smooth mass, following its curves, twist and lean
			if gSafe == 0 and bFloatSlab > 1 then
			(
				local fz, fr
				for f = 2 to gNF + 1 do
				(
					fz = if f > gNF then yr else levelOf f
					fr = ptsXY (skinRing (fz / yr) fz) 1.0 1.0 0.0 0.0
					floatSlab #(fr) f fz (if f > gNF then 7 else 4)
				)
			)
			if bFacet then warn "Faceted cladding works on floor-by-floor facades (turn the smooth mass off)"
			if gSafe == 0 and bShellType > 1 then shellRoof (yr + bSlabT)
			if gSafe == 0 and gMassI == 1 and (bDomeOn or bMinN > 0 or bBellN > 0) then religParts (yr + bSlabT)
		)
		else
		(
			-- (a part of a study standing on another part has no plinth and no basement)
			if bPlinth > 0 and gMZ0 < 0.05 then slab gPlans[1][2] gPlans[1][1] 0.0 bPlinth 6
			if gSafe == 0 and gMZ0 < 0.05 then basements()
			-- carved voids of the form cut every floor part inside them (and the party walls of houses side by side)
			gPartyF = partyWork false
			gPartyV = if gPartyF.count > 0 then gPartyF[1] else #()
			gClipP = gVoidV
			for f = 1 to gNF do
			(
				loadFloor f
				-- the party walls of houses side by side: what stands out of the facade on this floor stops at them
				gClipP = #(); for cv0 in gVoidV do append gClipP cv0; if gPartyF.count >= f then (for cv0 in gPartyF[f] do append gClipP cv0)
				rings = gPlans[f][1]; pcs = gPlans[f][2]; y = levelOf f; fh = heightOf f
				-- room depth never reaches the middle of the floor
				local rx = #(), ry = #()
				for p in rings[1] do (append rx p.x; append ry p.y)
				gRoomD = amax #(0.8, amin #(vRoomD, ((amin #((amax rx) - (amin rx), (amax ry) - (amin ry))) * 0.42)))
				gGfa += amax #(0.0, (abs (polyArea2 rings[1])) - (if rings.count > 1 then abs (polyArea2 rings[2]) else 0.0))
				-- organic: the slab of every upper floor is a wavy balcony around the floor
				if (isOrg()) and f > 1 and rings.count == 1 and not (bFloatSlab > 1 and gSafe == 0) then
				(
					local wav = orgRing rings[1] rings f
					slab (coreHole #(wav)) #(wav) y bSlabT 4
					for eg in (edgesOf #(wav)) do railRun eg 0 eg[4] (y + bSlabT) 0 vRail 1.1
				)
				else
				(
					local sf0 = gF.count
					-- radical: the slab never stands out of the faces of the form
					if gFormOn and gSafe == 0 then gKeepV = keepAt (y - 0.05) (y + bSlabT + 0.05)
					slab (coreHole pcs) rings y bSlabT (if f == 1 then 6 else 4)
					gKeepV = #()
					-- (a floor under a dome: the opening of the dome runs through it)
					if f > 1 and bDomeOn and bDomeOpen then append gSlabFR #(sf0 + 1, gF.count, y + bSlabT)
				)
				-- floating slabs (organic floors too: they take the place of the wavy balconies)
				if gSafe == 0 and f > 1 and bFloatSlab > 1 then
				(
					-- the helix climbs from this floor to the next (the roof over the last)
					if bFloatSlab == 6 then helixRib rings y (if f < gNF then levelOf (f + 1) else (levelOf gNF) + (heightOf gNF)) 4
					else floatSlab rings f y 4
				)
				-- courtyard: the court facade stands behind the corridor (courtRings); the slab still reaches the court
				local frings = facadeRings (courtRings rings)
				edges = edgesOf frings
				-- radical: the faces of the form are the facades of its floors (the ground floor too when the form starts there)
				if formFloor f then ok
				else if f == 1 and gMZ0 < 0.05 then groundFloor frings edges y fh
				else
				(
					if (isOrg()) and rings.count == 1 then glassEnvelope frings 0.05 y fh false false
					else for eg in edges do (if (drawnKind eg) > 0 then openFacade eg f y fh else upperEdge eg f y fh)
					if (bandOn()) and not (f == 2 and gEnt == 3) and not ((isOrg()) and rings.count == 1) then ringBand rings y
					gDoorSegs = #()
					if vFacade == 3 then for eg in edges do for sp in (doorSpansOf eg f) do append gDoorSegs #(eg, sp[1], sp[2])
					if vFacade == 3 then glassEnvelope frings 0.1 y fh false false
					if not (isOrg()) then (if bFloatSlab > 1 and gSafe == 0 then warn "Balconies replaced by the floating slabs" else for eg in edges do balconies eg f y)
				)
				-- the floors look onto the court over a 1 m handrail (radical too, unless glass walls close the court)
				if gSafe == 0 and courtOn rings and not ((formFloor f) and (crtMode()) == 4) then courtGallery rings f y fh
				if gSafe == 0 and not (formFloor f) then screenFloor edges f y fh
				if gSafe == 0 and not (formFloor f) then facetFloor edges f y fh
				if gSafe == 0 and not (formFloor f) then braceFloor edges f y fh
				if (vFins > 0 or (isPar())) and f > 1 and not (formFloor f) then for eg in edges where (sideOn vFinSides eg) do
				(
					local bays = gridBays eg, bayW = gridW eg, ev = amax #(1, vFinEvery), fd = if vFins > 0 then vFins else 0.6, dd
					if isPar() then ev = amax #(2, ev)
					dsp = doorSpansOf eg f
					for b = 0 to bays * ev do
					(
						tF = gGridM + b * bayW / ev
						-- no fin in front of a door or a balcony
						hit = false
						for sp in dsp do if tF > sp[1] - 0.12 and tF < sp[2] + 0.12 then hit = true
						if not hit then
						(
						-- parametric: the fin depth follows a wave along the facade and up the building
						dd = if isPar() then fd * (0.25 + 0.75 * (abs (sin ((tF / eg[4]) * 180.0 + f * 9.0)))) else fd
						fmid = if vFinMat == 2 then 12 else if vFinMat == 3 then 1 else 9
						-- the inscription band: the fin ends under it
						local fTop = y + fh, zS = if f == gNF then inscrStop eg tF else undefined
						if zS != undefined then fTop = amin #(fTop, zS)
						if fTop > y + 0.3 then case vFinShape of
						(
							2: planPrism fmid #(ept eg (tF - 0.12) 0 0.0, ept eg (tF + 0.12) 0 0.0, ept eg (tF + 0.03) 0 dd, ept eg (tF - 0.03) 0 dd) y fTop
							3: (rT = amin #(0.2, amax #(0.05, dd / 2.0)); planPrism fmid (finCirc eg tF rT) y fTop)
							4: bladeAt fmid eg tF y fTop dd vFinAng 0.08
							5: bladeAt fmid eg tF y fTop dd (if (mod b 2) == 0 then vFinAng else -vFinAng) 0.08
							default: ebox fmid eg (tF - 0.08) (tF + 0.08) y fTop 0 dd
						)
						)
					)
				)
				if f == 1 and (clsFull()) and not (bFast or gFastOv or gSafe > 0) and (wallG()) then for eg in edges where not eg[6] do quoins eg (cornerBaseTop y) (y + fh)
				-- the floor above does not cover this one (podium, terraces, taper, penthouse, shifted floors):
				-- roof slab over this floor + railings on the open part
				local cover = true
				-- radical: inside a block the faces cover every floor; where two blocks meet, the meeting builds the
				-- lower roof, its terrace, railings and doors
				if gFormOn then (scMeet f)
				else if f < gNF then
				(
					local cxx = 0.0, cyy = 0.0
					for p in rings[1] do (cxx += p.x; cyy += p.y)
					cxx /= rings[1].count; cyy /= rings[1].count
					for p in rings[1] while cover do (local q = p + ([cxx, cyy, 0] - p) * 0.02; if not (inFoot gPlans[f + 1][1] q.x q.y) then cover = false)
					-- also along the edges (a notch or a step of the floor above can lie between two corners)
					local ci, cj, ck, cn, cp
					for ci = 1 to rings[1].count while cover do
					(
						cj = if ci == rings[1].count then 1 else ci + 1
						cn = amax #(1, ((distance rings[1][ci] rings[1][cj]) / 1.0) as integer)
						for ck = 1 to cn - 1 while cover do
						(
							cp = rings[1][ci] + (rings[1][cj] - rings[1][ci]) * ck / cn
							cp = cp + ([cxx, cyy, 0] - cp) * 0.02
							if not (inFoot gPlans[f + 1][1] cp.x cp.y) then cover = false
						)
					)
				)
				if f < gNF and not cover then
				(
					-- 2 mm thinner than the slab above, so the two never overlap (no flickering faces)
					slab (coreHole pcs) rings ((levelOf (f + 1)) + 0.002) (bSlabT - 0.004) 7
					if not (isOrg()) and (bTwist == 0.0 or ((abs (polyArea2 rings[1])) - (abs (polyArea2 gPlans[f + 1][1][1]))) > 1.0 or (isDec())) then terraceRails edges (f + 1) ((levelOf (f + 1)) + bSlabT)
				)
			)
			gClipP = #()
			loadFloor 1
			if gSafe == 0 then coreBuild()
			if gSafe == 0 and gMassI == 1 and not gLite then (panoLift(); fireStair())
			-- radical: nothing built in front of the form (porch, columns, frames, posts) runs into a leaning face
			if gFormOn and gSafe == 0 then (gClipP = scCutters 0; for cv0 in gPartyV do append gClipP cv0) else gClipP = gPartyV
			if gSafe == 0 and gMassI == 1 then entranceExtras ((levelOf 1) + bSlabT)
			-- the entrances of the other houses (twin villa / townhouses): steps, canopy / portico, the same as the main one
			if gSafe == 0 and gMassI == 1 then for xh in gXE do if xh[4] == 5 then
			(
				local se0 = gEntT0, se1 = gEntT1
				gEntT0 = xh[2]; gEntT1 = xh[3]
				entranceExtras ((levelOf 1) + bSlabT)
				gEntT0 = se0; gEntT1 = se1
			)
			if gSafe == 0 and courtOn gPlans[1][1] then courtCenter gPlans[1][1]
			if gSafe == 0 and gMassI == 1 then portal()
			gClipP = #()
			loadFloor gNF
			yr = (levelOf gNF) + (heightOf gNF)
			-- radical: the faces of the form, then its top as the roof (flat: the usual roof works on it)
			local fTop = undefined
			if gFormOn then
			(
				-- radical: the masses (faces, roofs, soffits, terrace doors, the entrance); the usual roof items only on a
				-- flat top of the body that holds the last floor
				scEnvelope()
				local hm = if gMsF.count >= gNF and gMsF[gNF][1] > 0 then gMs[gMsF[gNF][1]] else undefined
				if hm != undefined and (length hm[7]) < 0.01 and (abs (hm[3] - yr)) < 0.05 then (fTop = scRings hm hm[3]; gFormTilt = false) else gFormTilt = true
			)
			else (local rf0 = gF.count; gClipP = gElSlV; slab gPlans[gNF][2] gPlans[gNF][1] yr bSlabT 7; append gRoofFR #(rf0 + 1, gF.count))
			-- the cover of the courtyard at the roof (every style)
			if not gFormOn and gSafe == 0 and bCrtTop > 1 and courtOn gPlans[gNF][1] then
			(
				gCrtM = undefined; gCrtZ = yr
				for k = 2 to gPlans[gNF][1].count do crtCover gPlans[gNF][1][k]
			)
			if gSafe == 0 and bFloatSlab > 1 and bFloatSlab != 6 then floatSlab gPlans[gNF][1] (gNF + 1) yr 7
			-- radical with a tilted roof: no parapet, no roof items
			local radRf = gFormOn and gFormTilt
			if not radRf then
			(
				local rp0 = gF.count
				if gFormOn then roofParts (facadeRings fTop) (fPieces fTop) (yr + bSlabT)
				else roofParts (facadeRings gPlans[gNF][1]) gPlans[gNF][2] (yr + bSlabT)
				-- (the parapets too: an opening under a dome cuts them)
				if gRoofFR.count > 0 then append gRoofFR #(rp0 + 1, gF.count)
			)
			gClipP = #()
			-- the sloped roofs on the cuts of your elevations
			if not gFormOn then elevCaps()
			if gSafe == 0 and not radRf then (braceAll(); braceMasts gPlans[gNF][1] (yr + bSlabT))
			if gSafe == 0 and bShellType > 1 and not radRf then shellRoof (yr + bSlabT)
			-- the special elements you chose (canopy, exoskeleton, spiral ramp, roof shell)
			if gSafe == 0 and gMassI == 1 then specialParts()
			if gSafe == 0 and gMassI == 1 and (bDomeOn or bMinN > 0 or bBellN > 0) and not radRf then religParts (yr + bSlabT + (if gRoof < 4 then 0.0 else 0.0))
			-- radical: nothing of the type parts runs into a leaning face of the form
			if gFormOn and gSafe == 0 then gClipP = scCutters 0
			if gSafe == 0 and gMassI == 1 then typeParts (yr + bSlabT) radRf
			gClipP = #()
			if gSafe == 0 and gMassI == 1 and bType == 7 and bMihrab then mihrabParts()
			if gMassI == 1 and bType == 7 and bQibla == 2 and gEnt != 5 then warn "Mosque: the qibla wall is the front, where the main entrance is (the entrance should face the qibla from the opposite side)"
			if gFormOn and gSafe == 0 then gClipP = scCutters 0
			if gSafe == 0 then (facadeFrame(); if gMassI == 1 then (inscrBand(); carport()); ledStrips())
			gClipP = #()
			loadFloor 1
			if gSafe == 0 and gMassI == 1 then signParts()
		)
		gArea = abs (polyArea2 gPlans[1][1][1]) - (if gPlans[1][1].count > 1 then abs (polyArea2 gPlans[1][1][2]) else 0.0)
		if not ((isOrg()) and bSkin and not gNoSkin and not bMix2) then gH = yr + bSlabT + (if gRoof < 4 then (parH()) else 0.0)
	)

	/* ================= site & landscape ================= */
	fn rectPts x0 y0 x1 y1 = #([x0, y0, 0], [x1, y0, 0], [x1, y1, 0], [x0, y1, 0])
	-- box along one side of a rectangle: side edge arrays like the facades (point, along, out)
	fn sideEg x0 y0 x1 y1 k = case k of
	(
		1: #([x0, y0, 0], [1, 0, 0], [0, -1, 0])
		2: #([x1, y0, 0], [0, 1, 0], [1, 0, 0])
		3: #([x1, y1, 0], [-1, 0, 0], [0, 1, 0])
		default: #([x0, y1, 0], [0, -1, 0], [-1, 0, 0])
	)
	-- sloping ground: height of the ground at x, y. The building base (z = 0) meets the ground on its high side;
	-- bSlope % grade, rising to the back / front / right / left
	fn zg x y =
	(
		local g = bSlope / 100.0, d
		if g < 0.0001 or gBB == undefined then return 0.0
		d = if bSlopeDir == 2 then (gBB[2] - y) * g else if bSlopeDir == 3 then (x - gBB[3]) * g else if bSlopeDir == 4 then (gBB[1] - x) * g else (y - gBB[4]) * g
		gZOff + d
	)
	-- the building level on the slope: on the high side (all fill), the middle (half cut, half fill) or the low side (dug in)
	fn slopeLevel =
	(
		local g = bSlope / 100.0, D
		gZOff = 0.0
		if g < 0.0001 or gBB == undefined then return 0.0
		D = if bSlopeDir <= 2 then gBB[4] - gBB[2] else gBB[3] - gBB[1]
		gZOff = if bSlopeLvl == 2 then (g * D / 2.0) else if bSlopeLvl == 3 then (g * D) else (0.0)
	)
	fn inRect r x y = r != undefined and x > r[1] - 1e-4 and x < r[3] + 1e-4 and y > r[2] - 1e-4 and y < r[4] + 1e-4
	-- distance from x, y to the rectangle r (0 inside)
	fn rectDist r x y = (local dx = amax #(r[1] - x, 0.0, x - r[3]), dy = amax #(r[2] - y, 0.0, y - r[4]); sqrt (dx * dx + dy * dy))
	-- what the ground is at x, y: #(kind, level) - kind 0 natural, 1 pad, 2 flat deck, 3 hole (stairs), 4 terrace, 5 path
	fn zoneAt x y =
	(
		local nat
		if inRect gPad x y then return #(1, 0.0)
		if inRect gStairZ x y then return #(3, -0.3)
		if inRect gDeck x y then return #(2, gDeckZ)
		if inRect gParkZ x y then return #(2, gParkL)
		nat = zg x y
		if inRect gPathZ x y then return #(5, nat)
		if bTerr and gPad != undefined and bSlope > 0.01 and (rectDist gPad x y) <= bTerrN * (amax #(1.0, bTerrW)) then return #(4, (floor ((nat / (amax #(0.3, bTerrH))) + 0.5)) * (amax #(0.3, bTerrH)))
		#(0, nat)
	)
	-- height of the finished ground at x, y (what fences, trees and paths stand on)
	fn zGround x y = (local zn = zoneAt x y; if zn[1] == 0 or zn[1] == 5 then zg x y else zn[2])
	-- a tree: trunk and a soft round crown, standing on the ground at zb
	fn siteTree c h zb =
	(
		prism 12 [c.x, c.y, 0] 0.14 zb (zb + h * 0.45) 8
		revolve 11 [c.x, c.y, zb] #([0.01, h * 0.38, 0], [h * 0.26, h * 0.5, 0], [h * 0.3, h * 0.68, 0], [h * 0.2, h * 0.88, 0], [0.01, h, 0]) 10
	)
	-- true when x, y is under one of the building footprints
	fn underBuilding x y = (local r, hit = false; for r in gGround while not hit do if inFoot #(r) x y then hit = true; hit)
	-- grid lines from x0 to x1 about cs apart, with the edges of the given rectangles added (cells never cross them)
	fn gridLines a b cs rects ax =
	(
		local L = #(), n = amax #(1, ((b - a) / cs + 0.5) as integer), i, r, v, out = #(), last = -1e9
		for i = 0 to n do append L (a + (b - a) * i / n)
		for r in rects where r != undefined do for v in (if ax == 1 then #(r[1], r[3]) else #(r[2], r[4])) where v > a + 0.05 and v < b - 0.05 do append L v
		sort L
		for v in L where v - last > 0.05 do (append out v; last = v)
		out
	)
	-- height of a cell corner from its zone (natural / path follow the slope, the others are flat)
	fn cellZ zn x y = if zn[1] == 0 or zn[1] == 5 then zg x y else zn[2]
	-- the ground of the plot (x0..x1, y0..y1): flat pad, decks, terraces and the natural slope as one surface, holes for
	-- the pool / stairs / outside the plot outline, and a retaining wall wherever two neighbours stand at other levels
	fn groundGrid x0 y0 x1 y1 cs plot mid =
	(
		local xs, ys, i, j, nx, ny, Z = #(), cx, cy, zn, a, b, c, d, za, zb, wa, wb, row, k, okF, ea, eb, hA, hB, lo1, hi1, lo2, hi2
		xs = gridLines x0 x1 cs #(gPad, gDeck, gStairZ, gPathZ, gParkZ) 1
		ys = gridLines y0 y1 cs #(gPad, gDeck, gStairZ, gPathZ, gParkZ) 2
		nx = xs.count - 1; ny = ys.count - 1
		-- zones of all cells first
		for i = 1 to nx do
		(
			row = #()
			for j = 1 to ny do
			(
				cx = (xs[i] + xs[i + 1]) / 2.0; cy = (ys[j] + ys[j + 1]) / 2.0
				zn = zoneAt cx cy
				if plot != undefined and not (inFoot #(plot) cx cy) then zn = #(-1, 0.0)
				append row zn
			)
			append Z row
		)
		for i = 1 to nx do for j = 1 to ny do
		(
			zn = Z[i][j]
			if zn[1] >= 0 and zn[1] != 3 then
			(
				a = [xs[i], ys[j], cellZ zn xs[i] ys[j]]; b = [xs[i + 1], ys[j], cellZ zn xs[i + 1] ys[j]]
				c = [xs[i + 1], ys[j + 1], cellZ zn xs[i + 1] ys[j + 1]]; d = [xs[i], ys[j + 1], cellZ zn xs[i] ys[j + 1]]
				addQuad a b c d [xs[i], ys[j], 0] [xs[i + 1], ys[j], 0] [xs[i + 1], ys[j + 1], 0] [xs[i], ys[j + 1], 0] (if zn[1] == 1 or zn[1] == 2 then 6 else mid) [0, 0, 1]
			)
			-- walls to the right and to the back neighbour (stone), where the levels differ
			for k = 1 to 2 do
			(
				local ni = if k == 1 then i + 1 else i, nj = if k == 1 then j else j + 1
				if ni <= nx and nj <= ny then
				(
					local zo = Z[ni][nj]
					if zn[1] >= 0 and zo[1] >= 0 then
					(
						ea = if k == 1 then [xs[i + 1], ys[j], 0] else [xs[i], ys[j + 1], 0]
						eb = if k == 1 then [xs[i + 1], ys[j + 1], 0] else [xs[i + 1], ys[j + 1], 0]
						hA = #(cellZ zn ea.x ea.y, cellZ zn eb.x eb.y); hB = #(cellZ zo ea.x ea.y, cellZ zo eb.x eb.y)
						if (abs (hA[1] - hB[1])) > 0.03 or (abs (hA[2] - hB[2])) > 0.03 then
						(
							lo1 = amin #(hA[1], hB[1]); hi1 = amax #(hA[1], hB[1]); lo2 = amin #(hA[2], hB[2]); hi2 = amax #(hA[2], hB[2])
							-- the wall faces the lower side
							local wantN = if (hA[1] + hA[2]) > (hB[1] + hB[2]) then (if k == 1 then [1, 0, 0] else [0, 1, 0]) else (if k == 1 then [-1, 0, 0] else [0, -1, 0])
							addQuad [ea.x, ea.y, lo1] [eb.x, eb.y, lo2] [eb.x, eb.y, hi2] [ea.x, ea.y, hi1] [0, lo1, 0] [1, lo2, 0] [1, hi2, 0] [0, hi1, 0] 6 wantN
						)
					)
				)
			)
		)
		-- the edge of the plot: a skirt down, so the ground reads as a solid block
		for i = 1 to nx do for j in #(1, ny) where Z[i][j][1] >= 0 and Z[i][j][1] != 3 do
		(
			local yy = if j == 1 then ys[1] else ys[ny + 1], za2 = cellZ Z[i][j] xs[i] yy, zb2 = cellZ Z[i][j] xs[i + 1] yy, zbot = (amin #(za2, zb2)) - 0.6
			addQuad [xs[i], yy, zbot] [xs[i + 1], yy, zbot] [xs[i + 1], yy, zb2] [xs[i], yy, za2] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 6 (if j == 1 then [0, -1, 0] else [0, 1, 0])
		)
		for j = 1 to ny do for i in #(1, nx) where Z[i][j][1] >= 0 and Z[i][j][1] != 3 do
		(
			local xx = if i == 1 then xs[1] else xs[nx + 1], za3 = cellZ Z[i][j] xx ys[j], zb3 = cellZ Z[i][j] xx ys[j + 1], zbot2 = (amin #(za3, zb3)) - 0.6
			addQuad [xx, ys[j], zbot2] [xx, ys[j + 1], zbot2] [xx, ys[j + 1], zb3] [xx, ys[j], za3] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 6 (if i == 1 then [-1, 0, 0] else [1, 0, 0])
		)
	)
	-- the building on the slope: a base wall from the ground up to the base (1), or columns (stilts, 2)
	fn slopeBase ring =
	(
		local n = ring.count, i, j, p, q, zp, zq, dx, dy, ln, nrm, eg, k, st, x, y, xs = colX ring, ys = colY ring
		if bSlopeMode == 2 then
		(
			for eg in (edgesOf #(ring)) do
			(
				st = amax #(1, (eg[4] / 4.0 + 0.5) as integer)
				for k = 0 to st - 1 do (p = ept eg (k * eg[4] / st + 0.3) 0 (-0.3); zp = zg p.x p.y; if zp < -0.05 then prism 1 [p.x, p.y, 0] 0.18 zp 0.0 8)
			)
			x = (amin xs) + 4.0
			while x < (amax xs) - 2.0 do
			(
				y = (amin ys) + 4.0
				while y < (amax ys) - 2.0 do (zp = zg x y; if zp < -0.05 and (inFoot #(ring) x y) then prism 1 [x, y, 0] 0.18 zp 0.0 8; y += 4.0)
				x += 4.0
			)
		)
		else for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			p = ring[i]; q = ring[j]
			zp = amin #(0.0, zg p.x p.y); zq = amin #(0.0, zg q.x q.y)
			dx = q.x - p.x; dy = q.y - p.y; ln = sqrt (dx * dx + dy * dy)
			if ln > 0.01 and (zp < -0.01 or zq < -0.01) then
			(
				nrm = [dy / ln, -dx / ln, 0]
				if inFoot #(ring) ((p.x + q.x) / 2.0 + nrm.x * 0.05) ((p.y + q.y) / 2.0 + nrm.y * 0.05) then nrm = -nrm
				addQuad [p.x, p.y, zp] [q.x, q.y, zq] [q.x, q.y, 0.0] [p.x, p.y, 0.0] [0, zp, 0] [ln, zq, 0] [ln, 0, 0] [0, 0, 0] 6 nrm
			)
		)
	)
	-- stairs from the entrance down to the ground in front of it (when the ground drops there)
	-- the stairs from the entrance to the ground in front of it: down (ground lower) or up (ground higher than the pad)
	-- plan: #(eg, t0, t1, o0, n, rise, dir, run); also sets the zone the ground leaves open for them
	fn stairPlan =
	(
		local eg = gFront1, t0, t1, o0, go = bGoing, n, nl, run, zEnd, k, p, m, dir, fl = 14, pts, q, x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9
		gStairZ = undefined
		if eg == undefined or gEnt == 5 or bSlope < 0.01 then return undefined
		t0 = amax #(0.0, gE0 - 0.3); t1 = amin #(eg[4], gE1 + 0.3); m = (t0 + t1) / 2.0
		o0 = if bSlopeMode == 1 then (amax #(0.5, bPad)) else 1.6
		p = ept eg m 0 (o0 + 1.0); zEnd = zg p.x p.y
		if (abs zEnd) < 0.15 then return undefined
		dir = if zEnd < 0 then -1.0 else 1.0
		for k = 1 to 4 do
		(
			n = (ceil ((abs zEnd) / bRiser)) as integer
			nl = (n - 1) / fl
			run = n * go + nl * 1.5
			p = ept eg m 0 (o0 + run); zEnd = zg p.x p.y
			if dir < 0 then zEnd = amin #(-0.15, zEnd) else zEnd = amax #(0.15, zEnd)
		)
		n = (ceil ((abs zEnd) / bRiser)) as integer; nl = (n - 1) / fl; run = n * go + nl * 1.5
		-- up: the ground is cut open for them (walls on both sides come with the ground)
		if dir > 0 then
		(
			for q in #(ept eg t0 0 o0, ept eg t1 0 o0, ept eg t0 0 (o0 + run), ept eg t1 0 (o0 + run)) do (x0 = amin #(x0, q.x); y0 = amin #(y0, q.y); x1 = amax #(x1, q.x); y1 = amax #(y1, q.y))
			gStairZ = #(x0, y0, x1, y1)
		)
		#(eg, t0, t1, o0, n, (abs zEnd) / n, dir, run)
	)
	fn slopeStairs sp =
	(
		local eg, t0, t1, o0, go = bGoing, rise, n, k, i, z, o, fl = 14, nodes, zB, dir, p
		if sp == undefined then return undefined
		eg = sp[1]; t0 = sp[2]; t1 = sp[3]; o0 = sp[4]; n = sp[5]; rise = sp[6]; dir = sp[7]
		zB = if dir < 0 then -(n * rise) - 0.3 else -0.3
		if bSlopeMode != 1 then ebox 6 eg t0 t1 zB 0.0 0.0 o0
		o = o0; z = 0.0; nodes = #([o0 - 0.3, 0, 0])
		for i = 1 to n do
		(
			if i > 1 and (mod (i - 1) fl) == 0 then (append nodes [o, z, 0]; ebox 6 eg t0 t1 zB z o (o + 1.5); o += 1.5; append nodes [o, z, 0])
			z += dir * rise
			ebox 6 eg t0 t1 zB z o (o + go)
			o += go
		)
		append nodes [o, z, 0]
		for k = 1 to nodes.count - 1 do for p in #(t0 + 0.08, t1 - 0.08) do rail2 3 (ept eg p nodes[k].y nodes[k].x) (ept eg p nodes[k + 1].y nodes[k + 1].x) 0.95 first:(k == 1)
		-- the far end, where the path starts
		ept eg ((t0 + t1) / 2.0) z o
	)
	-- the pool outline: shape, size, turn, centred on c
	fn poolPoly c L W shp rot =
	(
		local pts = #(), k, a, h = L / 2.0, v = W / 2.0, out = #(), ca = cos rot, sa = sin rot, p
		case shp of
		(
			2: pts = roundCorners #([-h, -v, 0], [h, -v, 0], [h, v, 0], [-h, v, 0]) (amin #(v * 0.9, 1.6))
			3: for k = 0 to 31 do (a = k * 360.0 / 32; append pts [h * (cos a), v * (sin a), 0])
			4: pts = #([-h, -v, 0], [h, -v, 0], [h, v, 0], [h - W, v, 0], [h - W, v + W * 0.9, 0], [-h, v + W * 0.9, 0])
			5: for k = 0 to 31 do (a = k * 360.0 / 32; append pts [h * (cos a), v * (sin a) * (1.0 - 0.45 * (exp (-(((a - 90.0) / 38.0) ^ 2)))), 0])
			default: pts = #([-h, -v, 0], [h, -v, 0], [h, v, 0], [-h, v, 0])
		)
		for p in pts do append out (c + [p.x * ca - p.y * sa, p.x * sa + p.y * ca, 0])
		out
	)
	-- a garden bench at c facing direction ang (degrees)
	fn bench c ang zb =
	(
		local u = [(cos ang), (sin ang), 0], n = [-(sin ang), (cos ang), 0], eg
		eg = #(c - u * 0.9, u, n)
		ebox 12 eg 0 1.8 (zb + 0.42) (zb + 0.47) (-0.22) 0.22
		ebox 12 eg 0 1.8 (zb + 0.55) (zb + 0.85) 0.2 0.24
		for k in #(0.1, 1.6) do ebox 3 eg k (k + 0.1) zb (zb + 0.42) (-0.2) 0.2
	)
	-- a light: bollard (low) or pole (high)
	fn siteLight c zb high =
	(
		if high then (prism 3 [c.x, c.y, 0] 0.06 zb (zb + 3.6) 8; prism 14 [c.x, c.y, 0] 0.22 (zb + 3.6) (zb + 3.8) 10)
		else (prism 3 [c.x, c.y, 0] 0.08 zb (zb + 0.75) 8; prism 14 [c.x, c.y, 0] 0.09 (zb + 0.75) (zb + 0.9) 8)
	)
	-- a fence run from ta to tb of eg, standing on the ground (the top follows it); typ 3 solid, 4 low wall + bars, 5 hedge
	fn fenceRun eg ta tb typ h =
	(
		local ns = amax #(1, ((tb - ta) / 1.5 + 0.5) as integer), i, a, b, pa, pb, za, zb, zlo, t, k, nb
		for i = 0 to ns - 1 do
		(
			a = ta + (tb - ta) * i / ns; b = ta + (tb - ta) * (i + 1) / ns
			pa = ept eg a 0 (-0.12); pb = ept eg b 0 (-0.12)
			za = zGround pa.x pa.y; zb = zGround pb.x pb.y; zlo = (amin #(za, zb)) - 0.3
			case typ of
			(
				3: slopeBox 1 eg a b (za + h) (zb + h) (-0.25) 0.0 zlo
				4:
				(
					slopeBox 1 eg a b (za + 0.5) (zb + 0.5) (-0.3) 0.0 zlo
					-- upright bars (they stay vertical on a slope) and a top rail that follows the ground
					nb = amax #(1, ((b - a) / 0.13) as integer)
					for k = 0 to nb - 1 do (t = a + (b - a) * (k + 0.5) / nb; ebox 3 eg (t - 0.012) (t + 0.012) (za + (zb - za) * (k + 0.5) / nb + 0.5) (za + (zb - za) * (k + 0.5) / nb + h) (-0.14) (-0.105))
					rod 3 (ept eg a (za + h) (-0.1225)) (ept eg b (zb + h) (-0.1225)) 0.03
					if (mod i 2) == 0 then ebox 3 eg (a - 0.04) (a + 0.04) (za + 0.5) (za + h + 0.05) (-0.165) (-0.08)
				)
				5: slopeBox 11 eg a b (za + h) (zb + h) (-0.7) 0.0 zlo
			)
		)
	)
	fn siteParts =
	(
		local x0, y0, x1, y1, m = bSiteM, slope = bSlope > 0.01, r, plot = undefined, pc, nd, k, eg, eds, ex, ey, gw, h, poly = undefined, pz = 0.0
		local pcx, pcy, L, W, sp, pe = undefined, t, i, c, n, typ, fh, side, gates = #(), okF, gx, ta, tb, q, len, deckR, outer, a, e2
		if gBB == undefined then return false
		slopeLevel()
		gPad = undefined; gDeck = undefined; gStairZ = undefined; gPathZ = undefined; gParkZ = undefined
		gScTree = #(); gScPath = #(); gScLawn = #(); gScPool = #()
		-- the plot: rectangle round the building, or the picked closed spline
		if bSite then
		(
			x0 = gBB[1] - m; x1 = gBB[3] + m; y0 = gBB[2] - (amax #(m, bSiteFront)); y1 = gBB[4] + m
			if bPlotNode != undefined and isValidNode bPlotNode and (superClassOf bPlotNode) == Shape then try
			(
				nd = (refs.dependentNodes this)[1]
				plot = #()
				for k = 0 to 63 do (q = (interpCurve3D bPlotNode 1 (k / 64.0)) * (inverse nd.transform) / gM; append plot [q.x, q.y, 0])
				x0 = amin (colX plot); x1 = amax (colX plot); y0 = amin (colY plot); y1 = amax (colY plot)
				if not (inFoot #(plot) ((gBB[1] + gBB[3]) / 2.0) ((gBB[2] + gBB[4]) / 2.0)) then warn "The plot spline does not hold the building"
			) catch (plot = undefined; warn "The plot spline could not be read (pick a closed spline)")
		)
		else (x0 = gBB[1] - 6.0; x1 = gBB[3] + 6.0; y0 = gBB[2] - 6.0; y1 = gBB[4] + 6.0)
		-- flat pad round the building on a slope (base wall mode); stilts keep the natural ground under it
		if slope and bSlopeMode == 1 then gPad = #(gBB[1] - bPad, gBB[2] - bPad, gBB[3] + bPad, gBB[4] + bPad)
		if slope and bSlopeMode == 2 then for r in gGround do slopeBase r
		ex = if gEntPt != undefined then gEntPt.x else (gBB[1] + gBB[3]) / 2.0
		ey = if gEntPt != undefined then gEntPt.y else gBB[2]
		gw = amax #(1.5, bGateW)
		sp = stairPlan()
		-- pool: shape, place (strip + shift), turn; on a slope it sits on a flat deck at its own level
		if bSite and bPool then
		(
			L = bPoolL; W = bPoolW
			case bPoolPos of
			(
				2: (pcx = gBB[3] + 1.5 + W / 2.0 + (if gPad != undefined then bPad else 0.0); pcy = (gBB[2] + gBB[4]) / 2.0; swap L W)
				3: (pcx = gBB[1] - 1.5 - W / 2.0 - (if gPad != undefined then bPad else 0.0); pcy = (gBB[2] + gBB[4]) / 2.0; swap L W)
				4: (pcx = (gBB[1] + gBB[3]) / 2.0 + L * 0.3; pcy = gBB[2] - 1.5 - W / 2.0 - (if gPad != undefined then bPad else 0.0))
				default: (pcx = (gBB[1] + gBB[3]) / 2.0; pcy = gBB[4] + 1.5 + W / 2.0 + (if gPad != undefined then bPad else 0.0))
			)
			poly = poolPoly [pcx + bPoolX, pcy + bPoolY, 0] L W bPoolShape bPoolRot
			local px = colX poly, py = colY poly
			deckR = #((amin px) - 1.2, (amin py) - 1.2, (amax px) + 1.2, (amax py) + 1.2)
			okF = true
			for q in poly while okF do if (inFoot gGround q.x q.y) or q.x < x0 + 0.5 or q.x > x1 - 0.5 or q.y < y0 + 0.5 or q.y > y1 - 0.5 then okF = false
			if not okF then (warn "Pool left out: it would stand under the building or out of the plot (move it with Shift X / Y)"; poly = undefined)
			else
			(
				pz = if slope then (if gPad != undefined and deckR[1] < gPad[3] and deckR[3] > gPad[1] and deckR[2] < gPad[4] and deckR[4] > gPad[2] then 0.0 else (floor ((zg ((deckR[1] + deckR[3]) / 2.0) ((deckR[2] + deckR[4]) / 2.0)) / 0.3 + 0.5)) * 0.3) else 0.0
				if slope then (gDeck = deckR; gDeckZ = pz)
			)
		)
		-- parking in the front garden, beside the path
		if bSite and bPark > 0 then
		(
			local need = bPark * 2.5, room = (amin #(gBB[2], ey)) - y0 - (if gPad != undefined then bPad else 0.0) - 0.8
			if room < 5.6 then warn "Parking left out: the front garden is less than 5.6 m deep"
			else
			(
				local px0 = ex - gw / 2.0 - 1.0 - need, px1 = ex - gw / 2.0 - 1.0
				if px0 < x0 + 0.5 then (px0 = ex + gw / 2.0 + 1.0; px1 = px0 + need)
				if px1 > x1 - 0.5 then (px1 = x1 - 0.5; warn "Parking made smaller to fit the front garden")
				gParkZ = #(px0, y0 + 0.4, px1, y0 + 5.8)
				gParkL = if slope then (floor ((zg ((px0 + px1) / 2.0) (y0 + 3.0)) / 0.3 + 0.5)) * 0.3 else 0.0
			)
		)
		-- the path from the gate to the entrance (or to the top / foot of the stairs)
		if bSite and ey > y0 + 0.5 then gPathZ = #(ex - gw / 2.0, y0, ex + gw / 2.0, (if gPad != undefined then gPad[2] else ey))
		-- the ground: one graded surface (or a flat lawn)
		if slope then groundGrid x0 y0 x1 y1 (amax #(1.0, (amax #(x1 - x0, y1 - y0)) / 70.0)) plot 11
		else if bSite then
		(
			outer = if plot != undefined then plot else rectPts x0 y0 x1 y1
			slab (if poly != undefined then #(bridgeHole outer (rectPts deckR[1] deckR[2] deckR[3] deckR[4])) else #(outer)) #(outer) (-0.06) 0.06 11
			if poly != undefined then slab #(bridgeHole (rectPts deckR[1] deckR[2] deckR[3] deckR[4]) poly) #(rectPts deckR[1] deckR[2] deckR[3] deckR[4]) (-0.06) 0.08 6
			if gParkZ != undefined then planPrism 6 (rectPts gParkZ[1] gParkZ[2] gParkZ[3] gParkZ[4]) (-0.06) 0.03
		)
		if slope and poly != undefined then slab #(bridgeHole (rectPts deckR[1] deckR[2] deckR[3] deckR[4]) poly) #(rectPts deckR[1] deckR[2] deckR[3] deckR[4]) (pz - 0.12) 0.12 6
		pe = slopeStairs sp
		if not bSite then return true
		-- paving of the path (follows the ground; stops at the stairs)
		if gPathZ != undefined then
		(
			local yE = if pe != undefined then pe.y else gPathZ[4], ns, ya, yb
			ns = amax #(1, ((yE - y0) / 1.0) as integer)
			for k = 0 to ns - 1 do
			(
				ya = y0 + (yE - y0) * k / ns; yb = y0 + (yE - y0) * (k + 1) / ns
				addQuad [ex - gw / 2.0, ya, (zGround ex ya) + 0.02] [ex + gw / 2.0, ya, (zGround ex ya) + 0.02] [ex + gw / 2.0, yb, (zGround ex yb) + 0.02] [ex - gw / 2.0, yb, (zGround ex yb) + 0.02] [ex - gw / 2.0, ya, 0] [ex + gw / 2.0, ya, 0] [ex + gw / 2.0, yb, 0] [ex - gw / 2.0, yb, 0] 6 [0, 0, 1]
			)
			for k = 0 to ((yE - y0) / 3.0) as integer do for q in #(-1.0, 1.0) do append gScPath [ex + q * (gw / 2.0 + 0.7), y0 + 1.5 + k * 3.0, 0]
		)
		-- parking stalls
		if gParkZ != undefined then for k = 0 to bPark do (gx = gParkZ[1] + k * 2.5; if gx <= gParkZ[3] + 0.01 then ebox 1 #([gx - 0.05, gParkZ[2], 0], [1, 0, 0], [0, -1, 0]) 0 0.1 (gParkL + 0.02) (gParkL + 0.04) (-5.2) 0)
		-- the pool basin: walls along its outline, floor, water, coping
		if poly != undefined then
		(
			eds = edgesOf #(poly)
			for eg in eds do
			(
				ebox 6 eg (-0.02) (eg[4] + 0.02) (pz - 0.02) (pz + 0.05) (-0.02) 0.35
				ebox 6 eg 0.0 eg[4] (pz - 1.4) (pz - 0.02) (-0.2) 0.0
			)
			planPrism 6 poly (pz - 1.6) (pz - 1.4)
			local ccwP = (polyArea2 poly) > 0, wpoly = #()
			for k = 1 to poly.count do append wpoly (ringOut poly k 0.0 (-0.2) ccwP)
			planPrism 2 wpoly (pz - 0.25) (pz - 0.2)
			for k = 0 to 7 do (a = k * 45.0; append gScPool [(deckR[1] + deckR[3]) / 2.0 + ((deckR[3] - deckR[1]) / 2.0 - 0.5) * (cos a), (deckR[2] + deckR[4]) / 2.0 + ((deckR[4] - deckR[2]) / 2.0 - 0.5) * (sin a), 0])
		)
		-- fence: per side type and height, gates (main on the path + the extra ones), on the plot outline
		h = amax #(0.4, bFenceH)
		if plot != undefined then eds = edgesOf #(plot)
		else
		(
			eds = #()
			for k = 1 to 4 do (e2 = sideEg x0 y0 x1 y1 k; append eds #(e2[1], e2[2], e2[3], (if k == 1 or k == 3 then x1 - x0 else y1 - y0), (if k == 1 then 1 else if k == 2 then 3 else if k == 3 then 2 else 4), false))
		)
		append gates [ex, y0, gw]
		case bGate2 of
		(
			2: if gParkZ != undefined then append gates [(gParkZ[1] + gParkZ[3]) / 2.0, y0, amin #(5.0, gParkZ[3] - gParkZ[1])] else append gates [x0 + (x1 - x0) * 0.2, y0, 4.0]
			3: append gates [(x0 + x1) / 2.0, y1, 1.5]
			4: (append gates [x0, (y0 + y1) / 2.0, 1.5]; append gates [x1, (y0 + y1) / 2.0, 1.5])
		)
		for eg in eds do
		(
			side = eg[5]
			typ = if side == 2 then bFenceTB else if side == 3 then bFenceTR else if side == 4 then bFenceTL else bFenceTF
			if typ == 1 then typ = bFence + 1
			fh = if side == 2 then bFenceHB else if side == 3 then bFenceHR else if side == 4 then bFenceHL else bFenceHF
			if fh < 0.3 then fh = h
			if typ <= 2 then continue
			-- the gaps of the gates on this edge
			local spans = #(#(0.0, eg[4])), gq
			for gq in gates do
			(
				t = dot ([gq.x, gq.y, 0] - eg[1]) eg[2]
				if (abs (dot ([gq.x, gq.y, 0] - eg[1]) eg[3])) < 0.6 and t > 0.0 and t < eg[4] then
				(
					spans = cutSpan spans (t - gq.z / 2.0 - 0.3) (t + gq.z / 2.0 + 0.3)
					-- gate posts and a bar leaf (open gates on the paths)
					for q in #(t - gq.z / 2.0 - 0.3, t + gq.z / 2.0) do (local pp = ept eg (q + 0.15) 0 (-0.15), zp = zGround pp.x pp.y; ebox 1 eg q (q + 0.3) (zp - 0.3) (zp + fh + 0.3) (-0.35) 0.05)
				)
			)
			for q in spans where q[2] - q[1] > 0.2 do fenceRun eg q[1] q[2] typ fh
		)
		-- seats and lights
		if bSeats then
		(
			if gPathZ != undefined then for k = 1 to ((gPathZ[4] - y0) / 8.0) as integer do bench [ex + (if (mod k 2) == 0 then 1 else -1) * (gw / 2.0 + 1.2), y0 + k * 8.0 - 2.0, 0] (if (mod k 2) == 0 then 270.0 else 90.0) (zGround (ex + (if (mod k 2) == 0 then 1 else -1) * (gw / 2.0 + 1.2)) (y0 + k * 8.0 - 2.0))
			if poly != undefined then for q in #([(deckR[1] + deckR[3]) / 2.0, deckR[2] + 0.5, 0], [(deckR[1] + deckR[3]) / 2.0, deckR[4] - 0.5, 0]) do bench q (if q.y > (deckR[2] + deckR[4]) / 2.0 then 180.0 else 0.0) pz
		)
		if bSiteLights then
		(
			for q in gScPath do siteLight q (zGround q.x q.y) false
			for q in #([x0 + 0.8, y0 + 0.8, 0], [x1 - 0.8, y0 + 0.8, 0], [x1 - 0.8, y1 - 0.8, 0], [x0 + 0.8, y1 - 0.8, 0]) where plot == undefined or (inFoot #(plot) q.x q.y) do siteLight q (zGround q.x q.y) true
		)
		-- trees inside the fence: on the natural ground / terraces only, crowns clear of fence, building, pool, path
		n = amax #(0, bTrees)
		if n > 0 then
		(
			local per = 2.0 * ((x1 - x0) + (y1 - y0)), stp = per / n, th = amax #(3.0, bTreeH), rc, ins, gap = amin #((x1 - x0), (y1 - y0)) / 2.0, zk
			if th * 0.3 + 0.4 > gap * 0.45 then (th = amax #(2.5, (gap * 0.45 - 0.4) / 0.3); warn "Trees made smaller to fit the plot")
			rc = th * 0.3; ins = amax #(1.8, rc + 0.4)
			t = 0.0
			for i = 1 to n do
			(
				q = t
				c = if q < (x1 - x0) then [x0 + q, y0 + ins, 0] else if q < (x1 - x0) + (y1 - y0) then [x1 - ins, y0 + (q - (x1 - x0)), 0] else if q < 2.0 * (x1 - x0) + (y1 - y0) then [x1 - (q - (x1 - x0) - (y1 - y0)), y1 - ins, 0] else [x0 + ins, y1 - (q - 2.0 * (x1 - x0) - (y1 - y0)), 0]
				c.x = amax #(x0 + ins, amin #(x1 - ins, c.x)); c.y = amax #(y0 + ins, amin #(y1 - ins, c.y))
				zk = (zoneAt c.x c.y)[1]
				okF = (zk == 0 or zk == 4) and not (c.x > gBB[1] - rc - 0.5 and c.x < gBB[3] + rc + 0.5 and c.y > gBB[2] - rc - 0.5 and c.y < gBB[4] + rc + 0.5)
				if okF and plot != undefined then okF = inFoot #(plot) c.x c.y
				if okF and gPathZ != undefined and (abs (c.x - ex)) < gw / 2.0 + rc and c.y < gPathZ[4] then okF = false
				if okF and gParkZ != undefined and (inRect #(gParkZ[1] - rc, gParkZ[2] - rc, gParkZ[3] + rc, gParkZ[4] + rc) c.x c.y) then okF = false
				if okF and gDeck != undefined and (inRect #(gDeck[1] - rc, gDeck[2] - rc, gDeck[3] + rc, gDeck[4] + rc) c.x c.y) then okF = false
				if okF and poly != undefined and (inRect #(deckR[1] - rc, deckR[2] - rc, deckR[3] + rc, deckR[4] + rc) c.x c.y) then okF = false
				if okF then (append gScTree c; if not bTreeModel then siteTree c th (zGround c.x c.y))
				t += stp
			)
		)
		-- spots on the lawn for scattered models (repeatable)
		for k = 1 to 300 do
		(
			c = [x0 + (x1 - x0) * ((prnd (k * 13 + 1)) + 1.0) / 2.0, y0 + (y1 - y0) * ((prnd (k * 29 + 7)) + 1.0) / 2.0, 0]
			if ((zoneAt c.x c.y)[1] == 0 or (zoneAt c.x c.y)[1] == 4) and not (inRect #(gBB[1] - 1.0, gBB[2] - 1.0, gBB[3] + 1.0, gBB[4] + 1.0) c.x c.y) and (plot == undefined or (inFoot #(plot) c.x c.y)) then append gScLawn c
		)
		true
	)
	/* ================= masses (split / staggered / free) ================= */
	-- one entry per mass: #(cx, cy, sx, sy, turn, ox, oy, floors, along pos, across pos, half length, half depth, long side is X)
	fn massList =
	(
		local res = #(), r1, p, x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9, L, crossL, cx, cy, along, g, n, i, lb, sA, sC, a, c, rot, fl, md = bMassMode
		-- towers on a podium: the podium stays one mass; the tower above it is split (twin towers, staggered towers)
		local pod = bPodium > 0 and bPodium < bFloors, zPod = 0.0, nT = bFloors
		gNF = bFloors; gMass = undefined
		calcLevels(); floorStyle 1; loadFloor 1
		if pod then (zPod = levelOf (bPodium + 1); nT = bFloors - bPodium; gTwrM = true)
		r1 = (floorPlan 1)[1][1]
		gTwrM = false
		for p in r1 do (x0 = amin #(x0, p.x); x1 = amax #(x1, p.x); y0 = amin #(y0, p.y); y1 = amax #(y1, p.y))
		cx = (x0 + x1) / 2.0; cy = (y0 + y1) / 2.0
		along = (x1 - x0) >= (y1 - y0)
		L = if along then x1 - x0 else y1 - y0
		crossL = if along then y1 - y0 else x1 - x0
		n = if md == 2 then 2 else amax #(2, amin #(6, bMassN))
		g = amax #(0.0, amin #(bMassGap, L * 0.6 / n))
		lb = (L - (n - 1) * g) / n
		for i = 0 to n - 1 do
		(
			sA = lb / L; sC = 1.0; rot = 0.0
			a = -L / 2.0 + lb / 2.0 + i * (lb + g); c = 0.0
			-- the first mass keeps all the floors; the others are lower by up to the variation
			fl = if i == 0 then nT else amax #(1, (nT * (1.0 - bMassVar / 100.0 * (hsh (i * 1.0) 9.0 3.0)) + 0.5) as integer)
			case md of
			(
				2: fl = if i == 0 then nT else amax #(1, (nT * bMassH2 / 100.0 + 0.5) as integer)
				3: (sC = bMassCross / 100.0; c = (if (mod i 2) == 0 then -1.0 else 1.0) * bMassStag)
				4:
				(
					-- free: blocks of different sizes, turned and pushed off the line
					sA = sA * (1.0 + 0.5 * (hsh (i * 1.0) 4.0 7.0))
					sC = (bMassCross / 100.0) * (0.6 + 0.4 * (hsh (i * 1.0) 5.0 1.0))
					c = ((hsh (i * 1.0) 6.0 2.0) - 0.5) * 2.0 * bMassStag
					rot = ((hsh (i * 1.0) 8.0 5.0) - 0.5) * 2.0 * bMassRot
				)
			)
			append res #(cx, cy, (if along then sA else sC), (if along then sC else sA), rot, (if along then a else c), (if along then c else a), fl, a, c, L * sA / 2.0, crossL * sC / 2.0, along, zPod, false)
		)
		-- the podium first (the entrance, the type's parts and the sign are on it), whole
		if pod then insertItem #(cx, cy, 1.0, 1.0, 0.0, 0.0, 0.0, bPodium, 0.0, 0.0, L / 2.0, crossL / 2.0, along, 0.0, true) res 1
		res
	)
	-- glass bridges across the gaps (split / staggered), every N floors
	fn massBridges ms =
	(
		local i, k, A, B, a0, a1, c0, hw = 1.6, z, h, poly, nf, pt, q
		if bMassMode != 2 and bMassMode != 3 then return false
		-- towers on a podium: the bridges join the towers (their floors from the podium up)
		if ms.count > 0 and ms[1].count >= 15 and ms[1][15] then ms = for i = 2 to ms.count collect ms[i]
		for i = 1 to ms.count - 1 do
		(
			A = ms[i]; B = ms[i + 1]
			a0 = A[9] + A[11] - 0.3; a1 = B[9] - B[11] + 0.3
			if a1 - a0 > 1.0 then
			(
				c0 = (A[10] + B[10]) / 2.0
				nf = amin #(A[8], B[8])
				k = bMassBridge
				while k <= nf - 1 do
				(
					z = levelOf (k + 1); h = heightOf (k + 1)
					poly = #()
					for pt in #([a0, c0 - hw, 0], [a1, c0 - hw, 0], [a1, c0 + hw, 0], [a0, c0 + hw, 0]) do
						append poly (if A[13] then [A[1] + pt.x, A[2] + pt.y, 0] else [A[1] + pt.y, A[2] + pt.x, 0])
					planPrism 4 poly z (z + bSlabT)
					q = #()
					for pt in poly do append q (pt + ([(A[1] + (if A[13] then (a0 + a1) / 2.0 else c0)), (A[2] + (if A[13] then c0 else (a0 + a1) / 2.0)), 0] - pt) * 0.03)
					planPrism 2 q (z + bSlabT) (z + h)
					planPrism 4 poly (z + h) (z + h + bSlabT)
					k += amax #(1, bMassBridge)
				)
			)
		)
	)
	/* ================= street: this building repeated along a spline (one live object) ================= */
	fn srnd k = (local v = (sin (k * 12.9898 + bStrSeed * 78.233)) * 43758.5453; v - (floor v))
	-- the buildings of the street, in this object's space (m):
	-- #(centre, angle, width, depth, floors, style or undefined, facade or undefined, curved outline or undefined, x axis, y axis)
	fn streetList =
	(
		local nd = (refs.dependentNodes this)[1], spl = bStrNode, path, pts = #(), lens = #(), p, itm, acc = 0.0, i, total, sides, sd, d, dEnd, k = 0
		local wM, dM, fl, pa, pb, pm, ang, tg, nl, ns, yAx, xAx, ctr, res = #(), facs = #(1, 2, 3, 5, 8, 9), sty, fac, outl, bl, n, q, cp, sp2, front, back, tm, live, path2
		if nd == undefined or spl == undefined or not (isValidNode spl) or (superClassOf spl) != Shape then return res
		path = try (ITQ_SamplePath spl 1 (0.5 * gM)) catch (undefined)
		if path == undefined then return res
		itm = inverse nd.transform
		for p in path[1] do (p = (p * itm) / gM; append pts [p.x, p.y, 0])
		for i = 1 to pts.count do (if i > 1 then acc += distance pts[i] pts[i - 1]; append lens acc)
		path2 = #(pts, lens)
		total = lens[lens.count]
		sides = if bStrSide == 1 then #(1) else if bStrSide == 2 then #(-1) else #(1, -1)
		for sd in sides do
		(
			d = bStrMargin; dEnd = total - bStrMargin; live = true
			while live and k < 400 do
			(
				k += 1
				wM = bW * (1.0 + (2.0 * (srnd (k * 3 + 1)) - 1.0) * bStrWv / 100.0)
				dM = bD * (1.0 + (2.0 * (srnd (k * 5 + 2)) - 1.0) * bStrDv / 100.0)
				fl = amax #(1, bFloors + (((2.0 * (srnd (k * 7 + 3)) - 1.0) * bStrFl) + 0.5 * (if (srnd (k * 7 + 3)) >= 0.5 then 1 else -1)) as integer)
				if d + wM > dEnd then live = false
				else
				(
					pa = ITQ_PathAt path2 d; pb = ITQ_PathAt path2 (d + wM); pm = ITQ_PathAt path2 (d + wM / 2.0)
					ang = acos (amax #(-1.0, amin #(1.0, dot pa[2] pb[2])))
					tg = pm[2]; nl = [-tg.y, tg.x, 0]; ns = nl * sd
					yAx = if (sd == 1 and bStrAwayL) or (sd == -1 and bStrAwayR) then -ns else ns
					xAx = normalize (cross yAx [0, 0, 1])
					ctr = pm[1] + ns * (bStrDist + dM / 2.0)
					sty = if bStrSty then 1 + (((srnd (k * 11 + 4)) * 5.999) as integer) else undefined
					fac = if bStrFac then facs[1 + (((srnd (k * 13 + 5)) * (facs.count - 0.001)) as integer)] else undefined
					outl = undefined
					if bStrMode > 1 and ang >= bStrThr then
					(
						-- curved outline: the front follows the line, the back follows it at the building depth
						bl = if bStrMode == 2 then 1.0 else bStrBlend / 100.0
						n = amax #(2, (wM / (amax #(1.0, bBay)) + 0.5) as integer)
						front = #(); back = #()
						for i = 0 to n do
						(
							q = ITQ_PathAt path2 (d + wM * i / n)
							cp = q[1] + ns * bStrDist
							sp2 = pm[1] + ns * bStrDist + tg * (wM * (i as float / n - 0.5))
							append front (sp2 + (cp - sp2) * bl)
							cp = q[1] + ([-q[2].y, q[2].x, 0] * sd) * (bStrDist + dM)
							sp2 = sp2 + ns * dM
							append back (sp2 + (cp - sp2) * bl)
						)
						for i = back.count to 1 by -1 do append front back[i]
						tm = inverse (matrix3 xAx yAx [0, 0, 1] ctr)
						outl = #()
						for p in front do (q = p * tm; append outl [q.x, q.y, 0])
					)
					append res #(ctr, atan2 xAx.y xAx.x, wM, dM, fl, sty, fac, outl, xAx, yAx)
					d += wM + bStrGap
				)
			)
		)
		res
	)
	fn genStreet ms =
	(
		local i, eV, tA = 0.0, tH = 0.0, s0 = gSafe
		-- a long street is heavy: light / fast detail while designing (Make separate buildings gives full detail)
		gFastOv = bStrLOD == 2
		gLite = bStrLOD <= 2
		for i = 1 to ms.count do
		(
			eV = ms[i]
			gMassI = 1; gNF = eV[5]
			gMass = #(0.0, 0.0, 1.0, 1.0, eV[2], eV[1].x, eV[1].y, eV[5], 0.0, 0.0, 0.0, 0.0, true)
			gMW = eV[3]; gMD = eV[4]; gMPts = eV[8]; gMSty = eV[6]; gMFac = eV[7]
			genMass()
			tA += gArea; tH = amax #(tH, gH)
		)
		gMW = undefined; gMD = undefined; gMPts = undefined; gMSty = undefined; gMFac = undefined
		gSafe = s0; gFastOv = false; gLite = false
		gArea = tA; gH = tH
		gNF = bFloors; gMass = undefined; gMassI = 1
		calcLevels()
	)
	/* ================= building study: exact parts ================= */
	-- A building study (photos analysed into masses) gives the building as parts with their real sizes; each part is
	-- built exactly where and as big as it is given, and the style only dresses it (facades, openings, ornament).
	-- One part a line:  kind | key=value | key=value ...
	--   kinds: block (any plan), cylinder, tower (= block), dome, cone, pyramid, vault
	--   at=x,y  rot=deg  z0=m  plan=x,y x,y ... (around at)  w=m d=m  r=m  seg=n  h=m  floors=n  gh=m  fh=m
	--   roof=flat|terrace|green|gable|hip|shed|irimoya|pyramid|dome|vault  pitch=deg  facade=n  style=n  main=1
	--   bays=n (openings along the front) or bay=m, winw=% of the bay, winh=m, id=A (named by its zones)
	--   zone | id=A | face=front|right|back|left | pts=u,v u,v ... (u from the face's left corner seen from outside,
	--   v up from the part's foot) | facade=n (4 slits, 3/9 glass) | depth=m | mat=id
	--   a block with roof=dome takes dome_r (else the largest that fits), drum and shape for its dome
	--   dome: r, drum (drum height), shape (1 half, 2 onion, 3 pointed, 4 shallow); cone: r, rtop, h; pyramid: plan or
	--   w,d, h, top (0 = apex .. 1); vault: plan or w,d, rise; mat = material id of a primitive
	fn stNum s def = (local v = if s == undefined then undefined else (s as float); if v == undefined then def else v)
	fn stParse =
	(
		local out = #(), ln, fs, i, k, p, kd
		for ln in (filterString bStudy "\n\r") do
		(
			fs = filterString ln "|"
			if fs.count == 0 then continue
			kd = toLower (trimLeft (trimRight fs[1]))
			if kd == "" or kd[1] == "#" or (findString kd "--") == 1 then continue
			p = #(kd, #())
			for i = 2 to fs.count do
			(
				k = findString fs[i] "="
				if k != undefined then append p[2] #(toLower (trimLeft (trimRight (substring fs[i] 1 (k - 1)))), trimLeft (trimRight (substring fs[i] (k + 1) (-1))))
			)
			append out p
		)
		out
	)
	fn stGet p key = (local r = undefined, q; for q in p[2] where q[1] == key do r = q[2]; r)
	fn stPts s =
	(
		local out = #(), g, c, a, b
		if s == undefined then return out
		for g in (filterString s " ;") do
		(
			c = filterString g ","
			if c.count >= 2 then (a = c[1] as float; b = c[2] as float; if a != undefined and b != undefined then append out [a, b, 0])
		)
		out
	)
	-- the plan of a part around its own centre (counter-clockwise)
	fn stOutline p kd =
	(
		local pts = stPts (stGet p "plan"), r, n, i, w, d
		if pts.count < 3 then
		(
			r = stNum (stGet p "r") 0.0
			if kd == "cylinder" then
			(
				r = amax #(0.5, r); n = amax #(12, (stNum (stGet p "seg") 32) as integer)
				pts = #(); for i = 0 to n - 1 do append pts [r * (cos (i * 360.0 / n)), r * (sin (i * 360.0 / n)), 0]
			)
			else
			(
				w = amax #(1.0, stNum (stGet p "w") 10.0); d = amax #(1.0, stNum (stGet p "d") 10.0)
				pts = #([-w / 2.0, -d / 2.0, 0], [w / 2.0, -d / 2.0, 0], [w / 2.0, d / 2.0, 0], [-w / 2.0, d / 2.0, 0])
			)
		)
		if (polyArea2 pts) < 0 then pts = revPts pts
		pts
	)
	-- the outline placed: turned by rot, moved to at
	fn stPlace pts c rot = (local out = #(), q; for q in pts do append out [c.x + q.x * (cos rot) - q.y * (sin rot), c.y + q.x * (sin rot) + q.y * (cos rot), 0]; out)
	fn stRoofIdx s =
	(
		case (if s == undefined then "flat" else toLower s) of
		(
			"terrace": 2
			"green": 3
			"gable": 4
			"hip": 5
			"pyramid": 5
			"shed": 6
			"irimoya": 7
			default: 1
		)
	)
	-- a ring lofted to the same ring scaled by sc around its middle (pyramid, tapered block); closed
	fn stLoft mid ring z0 z1 sc =
	(
		local n = ring.count, c = [0, 0, 0], i, j, top = #(), d, tr, t
		for i = 1 to n do c += ring[i]
		c /= n
		for i = 1 to n do append top (c + (ring[i] - c) * sc)
		for i = 1 to n do
		(
			j = if i == n then 1 else i + 1
			d = ring[j] - ring[i]
			if sc < 0.002 then addTri (ring[i] + [0, 0, z0]) (ring[j] + [0, 0, z0]) (c + [0, 0, z1]) [0, 0, 0] [1, 0, 0] [0.5, 1, 0] mid ([d.y, -d.x, 0] + [0, 0, (length d) * 0.3])
			else addQuad (ring[i] + [0, 0, z0]) (ring[j] + [0, 0, z0]) (top[j] + [0, 0, z1]) (top[i] + [0, 0, z1]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid ([d.y, -d.x, 0] + [0, 0, (length d) * 0.3])
		)
		tr = earClip ring
		for t in tr do
		(
			addTri (ring[t[1]] + [0, 0, z0]) (ring[t[2]] + [0, 0, z0]) (ring[t[3]] + [0, 0, z0]) [0, 0, 0] [1, 0, 0] [0, 1, 0] mid [0, 0, -1]
			if sc >= 0.002 then addTri (top[t[1]] + [0, 0, z1]) (top[t[2]] + [0, 0, z1]) (top[t[3]] + [0, 0, z1]) [0, 0, 0] [1, 0, 0] [0, 1, 0] mid [0, 0, 1]
		)
	)
	-- a barrel vault over a ring (its long side is the axis of the vault), rise = height / half the span
	fn stVault mid ring z0 rise =
	(
		local i, j, best = 0.0, u = [1, 0, 0], v, a0 = 1e9, a1 = -1e9, b0 = 1e9, b1 = -1e9, q, n = 16, k, t, rr, hh, cb, pA = #(), pB = #(), ev
		for i = 1 to ring.count do
		(
			j = if i == ring.count then 1 else i + 1
			ev = ring[j] - ring[i]
			if (length ev) > best then (best = length ev; u = normalize ev)
		)
		v = [-u.y, u.x, 0]
		for q in ring do (a0 = amin #(a0, dot q u); a1 = amax #(a1, dot q u); b0 = amin #(b0, dot q v); b1 = amax #(b1, dot q v))
		rr = (b1 - b0) / 2.0; cb = (b0 + b1) / 2.0; hh = rr * (amax #(0.2, rise))
		for k = 0 to n do
		(
			t = 180.0 * k / n
			append pA (u * a0 + v * (cb + rr * (cos t)) + [0, 0, z0 + hh * (sin t)])
			append pB (u * a1 + v * (cb + rr * (cos t)) + [0, 0, z0 + hh * (sin t)])
		)
		for k = 1 to n do
		(
			t = 180.0 * (k - 0.5) / n
			addQuad pA[k] pB[k] pB[k + 1] pA[k + 1] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid (v * (cos t) + [0, 0, sin t])
			addTri pA[1] pA[k + 1] pA[k] [0, 0, 0] [1, 0, 0] [0, 1, 0] mid (-u)
			addTri pB[1] pB[k] pB[k + 1] [0, 0, 0] [1, 0, 0] [0, 1, 0] mid u
		)
	)
	-- a cladding zone on a face of a part: a free outline (u along the face from its left corner seen from outside,
	-- v up from the part's foot) laid on the face as a panel standing out by depth; facade 4 = narrow vertical slits,
	-- 3 / 9 = glass, others solid (material mat, accent by default)
	fn stZone poly A t n zb depth fac mid =
	(
		local inner = #(), outer = #(), q, i, j, tr, uu, u0 = 1e9, u1 = -1e9, qa, qb, v, xs, k, w2 = 0.12, o, p0, p1, d
		depth = amax #(0.03, depth)
		if (polyArea2 poly) < 0 then poly = revPts poly
		for q in poly do
		(
			append inner (A + t * q.x + [0, 0, zb + q.y] + n * 0.01)
			append outer (A + t * q.x + [0, 0, zb + q.y] + n * depth)
			u0 = amin #(u0, q.x); u1 = amax #(u1, q.x)
		)
		if fac == 3 or fac == 9 then mid = 2
		tr = earClip poly
		for k in tr do
		(
			addTri outer[k[1]] outer[k[2]] outer[k[3]] [0, 0, 0] [1, 0, 0] [0, 1, 0] mid n
			addTri inner[k[1]] inner[k[3]] inner[k[2]] [0, 0, 0] [1, 0, 0] [0, 1, 0] mid (-n)
		)
		for i = 1 to poly.count do
		(
			j = if i == poly.count then 1 else i + 1
			d = poly[j] - poly[i]
			addQuad inner[i] inner[j] outer[j] outer[i] [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] mid (t * d.y + [0, 0, -d.x])
		)
		-- narrow vertical slits in the panel (every 1.2 m), cut to the outline
		if fac == 4 then
		(
			uu = u0 + 0.6
			while uu < u1 - 0.3 do
			(
				xs = #()
				for i = 1 to poly.count do
				(
					j = if i == poly.count then 1 else i + 1
					qa = poly[i]; qb = poly[j]
					if (qa.x - uu) * (qb.x - uu) < 0 then append xs (qa.y + (qb.y - qa.y) * (uu - qa.x) / (qb.x - qa.x))
				)
				sort xs
				for k = 1 to xs.count - 1 by 2 do
				(
					v = #(xs[k] + 0.4, xs[k + 1] - 0.4)
					if v[2] - v[1] > 0.6 then
					(
						o = n * (depth + 0.005)
						p0 = A + t * (uu - w2) + [0, 0, zb + v[1]] + o; p1 = A + t * (uu + w2) + [0, 0, zb + v[1]] + o
						addQuad p0 p1 (p1 + [0, 0, v[2] - v[1]]) (p0 + [0, 0, v[2] - v[1]]) [0, 0, 0] [1, 0, 0] [1, 1, 0] [0, 1, 0] 2 n
					)
				)
				uu += 1.2
			)
		)
	)
	fn stRotV v cs sn = [v.x * cs - v.y * sn, v.x * sn + v.y * cs, 0]
	-- the zones of a block part (its faces from its width and depth, turned and placed like the part)
	fn stZones zs c rot w d zb =
	(
		local zn, fc, pts, A, t, n, cs = cos rot, sn = sin rot, fcs, f
		fcs = #(#("front", [-w / 2.0, -d / 2.0, 0], [1, 0, 0], [0, -1, 0]), #("right", [w / 2.0, -d / 2.0, 0], [0, 1, 0], [1, 0, 0]), #("back", [w / 2.0, d / 2.0, 0], [-1, 0, 0], [0, 1, 0]), #("left", [-w / 2.0, d / 2.0, 0], [0, -1, 0], [-1, 0, 0]))
		for zn in zs do
		(
			fc = toLower (if (stGet zn "face") == undefined then "front" else stGet zn "face")
			pts = stPts (stGet zn "pts")
			if pts.count < 3 then continue
			for f in fcs where f[1] == fc do
			(
				A = (stRotV f[2] cs sn) + [c.x, c.y, 0]; t = stRotV f[3] cs sn; n = stRotV f[4] cs sn
				stZone pts A t n zb (stNum (stGet zn "depth") 0.05) ((stNum (stGet zn "facade") 7) as integer) ((stNum (stGet zn "mat") 5) as integer)
			)
		)
	)
	-- one part of the study
	fn stBuildPart p mainI zs:#() =
	(
		local kd = p[1], c = [0, 0, 0], q0 = stPts (stGet p "at"), rot = stNum (stGet p "rot") 0.0
		if q0.count > 0 then c = q0[1]
		local z0 = stNum (stGet p "z0") 0.0, mid = (stNum (stGet p "mat") 13) as integer, ring, h, r, nf, gh, fh, yTop, rf, x0, x1, y0, y1, q, top
		case kd of
		(
			"dome":
			(
				r = amax #(0.5, stNum (stGet p "r") 5.0)
				domeAt [c.x, c.y, z0] r (amax #(0.0, stNum (stGet p "drum") 0.0)) 8 ((amax #(1, amin #(4, (stNum (stGet p "shape") 1) as integer))) as integer) false
			)
			"cone":
			(
				r = amax #(0.2, stNum (stGet p "r") 3.0); h = amax #(0.3, stNum (stGet p "h") 5.0)
				revolve mid [c.x, c.y, z0] #([0, 0, 0], [r, 0, 0], [amax #(0.0, stNum (stGet p "rtop") 0.0), h, 0], [0, h, 0]) 24
			)
			"pyramid":
			(
				ring = stPlace (stOutline p kd) c rot
				stLoft mid ring z0 (z0 + (amax #(0.3, stNum (stGet p "h") 5.0))) (amax #(0.0, amin #(1.0, stNum (stGet p "top") 0.0)))
			)
			"vault": stVault mid (stPlace (stOutline p kd) c rot) z0 (stNum (stGet p "rise") 1.0)
			default:
			(
				-- a block of floors (cylinder and tower too): the plan, its own floor heights, the roof; the style dresses it
				ring = stOutline p kd
				x0 = 1e9; x1 = -1e9; y0 = 1e9; y1 = -1e9
				for q in ring do (x0 = amin #(x0, q.x); x1 = amax #(x1, q.x); y0 = amin #(y0, q.y); y1 = amax #(y1, q.y))
				gh = amax #(2.2, stNum (stGet p "gh") bGroundH); fh = amax #(2.2, stNum (stGet p "fh") bFloorH)
				h = stNum (stGet p "h") (-1.0)
				nf = (stNum (stGet p "floors") 0) as integer
				-- a given height is kept exactly: the floors are counted from it and their heights fitted to it
				if h > 0 then
				(
					-- the height given is to the top of the roof slab (where a part on it starts)
					h -= bSlabT
					if z0 < 0.05 then h -= bPlinth
					if nf < 1 then nf = if h <= gh + 1.0 then 1 else (((h - gh) / fh + 0.5) as integer) + 1
					nf = amax #(1, nf)
					if nf == 1 then gh = amax #(1.0, h) else (if h - gh < (nf - 1) * 2.2 then gh = amax #(2.2, h / nf); fh = amax #(1.0, (h - gh) / (nf - 1)))
				)
				nf = amax #(1, nf)
				gMPts = ring; gMW = x1 - x0; gMD = y1 - y0
				gMass = #(0.0, 0.0, 1.0, 1.0, rot, c.x, c.y, nf, 0.0, 0.0, 0.0, 0.0, true)
				gMZ0 = z0; gMGH = gh; gMFH = fh
				rf = toLower (if (stGet p "roof") == undefined then "flat" else stGet p "roof")
				gMRoof = stRoofIdx rf
				gMPitch = if (stGet p "pitch") != undefined then stNum (stGet p "pitch") bPitch else if rf == "pyramid" then 35.0 else undefined
				gMFac = if (stGet p "facade") != undefined then (stNum (stGet p "facade") 1) as integer else undefined
				gMSty = if (stGet p "style") != undefined then (stNum (stGet p "style") 1) as integer else undefined
				-- the openings: bay (m) or the number of bays on the front (bays=n), window width % and height (m)
				gMBay = if (stGet p "bays") != undefined then (x1 - x0) / (amax #(1, (stNum (stGet p "bays") 1) as integer)) else if (stGet p "bay") != undefined then amax #(1.2, stNum (stGet p "bay") bBay) else undefined
				gMWinW = if (stGet p "winw") != undefined then amax #(10.0, amin #(95.0, stNum (stGet p "winw") bWinW)) else undefined
				gMWinH = if (stGet p "winh") != undefined then amax #(0.4, stNum (stGet p "winh") bWinH) else undefined
				gNF = nf
				genMass()
				calcLevels()
				yTop = (levelOf gNF) + (heightOf gNF) + bSlabT
				-- a dome or a vault on the roof of the part
				if rf == "dome" then
				(
					r = stNum (stGet p "dome_r") (stNum (stGet p "r") 0.0)
					r = if r > 0.3 and kd != "cylinder" then r else (amin #(x1 - x0, y1 - y0)) / 2.0 * (if kd == "cylinder" then 0.98 else 0.85)
					domeAt [c.x, c.y, yTop] r (amax #(0.0, stNum (stGet p "drum") 0.0)) 8 ((amax #(1, amin #(4, (stNum (stGet p "shape") 1) as integer))) as integer) false
				)
				if rf == "vault" then stVault 13 (stPlace ring c rot) yTop (stNum (stGet p "rise") 1.0)
				-- its cladding zones (a rectangular plan: faces front, right, back, left)
				if zs.count > 0 and (stGet p "plan") == undefined and kd != "cylinder" then stZones zs c rot (x1 - x0) (y1 - y0) (if z0 < 0.05 then 0.0 else z0)
				gMPts = undefined; gMW = undefined; gMD = undefined; gMass = undefined; gMSty = undefined; gMFac = undefined
				gMZ0 = 0.0; gMGH = undefined; gMFH = undefined; gMRoof = undefined; gMPitch = undefined; gMBay = undefined; gMWinW = undefined; gMWinH = undefined
			)
		)
		true
	)
	-- the whole study: the main part first (it carries the entrance and the type parts), then the others
	fn genStudy sp =
	(
		local i, mi = 1, ord = #(), tA = 0.0, tH = 0.0, p, k = 0, blocks = #("block", "cylinder", "tower"), zones = #(), zz
		-- the cladding zones are not parts: they go to the part they name (id=)
		for p in sp where p[1] == "zone" do append zones p
		sp = for p in sp where p[1] != "zone" collect p
		if sp.count == 0 then return false
		for i = 1 to sp.count where (stGet sp[i] "main") == "1" do mi = i
		if (stGet sp[mi] "main") != "1" then (mi = 0; for i = 1 to sp.count where mi == 0 and (findItem blocks sp[i][1]) > 0 do mi = i; if mi == 0 then mi = 1)
		append ord mi
		for i = 1 to sp.count where i != mi do append ord i
		for i in ord do
		(
			p = sp[i]
			k += 1
			gMassI = k
			gArea = 0.0
			zz = for q in zones where (stGet q "id") != undefined and (stGet q "id") == (stGet p "id") collect q
			stBuildPart p mi zs:zz
			tA += gArea; tH = amax #(tH, gH)
		)
		gArea = tA; gH = tH
		gNF = bFloors; gMass = undefined; gMassI = 1
		calcLevels()
		warn ("Building study: " + (sp.count as string) + " part(s) built at their given sizes")
	)
	fn genBuilding =
	(
		local ms = #(), i, tA = 0.0, tH = 0.0
		gV = #(); gF = #(); gI = #(); gUV = #(); gSG = #(); gCurSG = 0; gGfa = 0.0; gH = 0.0; gArea = 0.0
		gM = units.decodeValue "1m"
		gDecColK = 0
		gNF = bFloors; gMass = undefined; gMassI = 1; gBB = undefined; gEntPt = undefined; gGround = #(); gFront1 = undefined; gTwrM = false
		gMW = undefined; gMD = undefined; gMPts = undefined; gMSty = undefined; gMFac = undefined
		-- street mode: the whole row of buildings along the spline, in this one object
		if bStrOn and bStrNode != undefined then
		(
			ms = streetList()
			if ms.count > 0 then (genStreet ms; return true)
			warn "Street: no building fits on the spline (check the spline, the margins and the building width)"
		)
		-- a building study: the parts at their real sizes
		if bStudy != "" then
		(
			local sp = stParse()
			if sp.count > 0 then (genStudy sp; if gSafe == 0 then siteParts(); return true)
		)
		if bMassMode > 1 and gSafe == 0 then ms = massList()
		if ms.count < 2 then (gNF = bFloors; gMass = undefined; genMass())
		else
		(
			for i = 1 to ms.count do
			(
				gMassI = i; gMass = ms[i]; gNF = ms[i][8]
				-- towers on a podium: a tower starts on the podium's roof, all its floors tower floors (no ground floor)
				if ms[i].count >= 15 and not ms[i][15] and ms[i][14] > 0.001 then (gTwrM = true; gMZ0 = ms[i][14]; gMGH = bFloorH) else (gTwrM = false; gMZ0 = 0.0; gMGH = undefined)
				genMass()
				tA += gArea; tH = amax #(tH, gH)
			)
			gArea = tA; gH = tH
			gNF = bFloors; gMass = undefined; gMassI = 1
			calcLevels()
			if bMassBridge > 0 then massBridges ms
			gTwrM = false; gMZ0 = 0.0; gMGH = undefined
		)
		if gSafe == 0 then siteParts()
	)
	/* ================= user interface ================= */


	-- style database: the defaults of the newer styles (7..13) and their sub-styles; every value stays editable
	fn styleDB st sb =
	(
		-- start clean: no special parts of other styles
		bMashSides = 1; bShellType = 1; bScreen = false; bFacet = false; bFloatSlab = 1; bBrace = false; bBraceMast = false; bSkin = false
		bMassMode = 1; bFins = 0.0; bVLouvers = 0; bLouvers = 0; bBand = 0.0; bFrames = 0.0; bReveal = 0.15; bOverhang = 0.0
		bEnt = 1; bEntDoor = 1; bDoorStyle = 1; bBalcony = 1; bStepEvery = 0; bTaper = 100.0; bTwist = 0.0; bParapet = 1.1; bWallT = 0.25
		bRoofTiers = 1; bRoofCurve = 0.0; bRoofThick = 0.15; bRoofAsym = 50.0; bRidgeEnds = false; bChimney = 0
		case st of
		(
			7:
			(
				-- brutalist: raw concrete, deep openings, heavy grid of slabs and fins
				bFacade = 1; bWinW = 40.0; bWinH = 1.6; bReveal = 0.5; bBand = 0.45; bFins = 0.45; bFinMat = 3; bFinEvery = 1; bFinSides = 1; bFinShape = 1
				bGround = 5; bRoof = 1; bParapet = 1.4; bPlinth = 0.3; bRail = 2; bWallT = 0.4; bEnt = 2
				case sb of
				(
					2: (bFacade = 9; bFins = 0.8; bBand = 0.6; bReveal = 0.3)
					3: (bMassMode = 3; bMassN = 3; bMassGap = 0.0; bMassStag = 4.0; bMassVar = 45.0; bMassCross = 80.0; bGround = 6)
				)
			)
			8:
			(
				-- high-tech: glass box, structure outside, bright steel
				bFacade = 3; bGround = 1; bRoof = 1; bParapet = 0.4; bRail = 1; bBrace = true; bBraceType = 1; bBraceSides = 1; bBraceW = 7.2; bBraceOut = 0.8; bEnt = 1; bEntDoor = 6
				case sb of
				(
					2: (bBraceMast = true; bBraceType = 3)
					3: (bBraceType = 3; bBraceW = 3.6; bBraceOut = 0.6)
				)
			)
			9:
			(
				-- neo-futurist: one smooth flowing mass (Modern organic)
				bFacade = 9; bRail = 1; bRoof = 3; bGround = 1; bOrgPlan = true; bSkin = true; bSkinFac = 2
				case sb of
				(
					2: (bSkinFac = 5)
					3: (bSkin = false; bFloatSlab = 5; bFloatOut = 1.8)
				)
			)
			10:
			(
				-- Japanese: wood lattice screens (koshi), deep eaves, raised floor
				bFacade = 9; bGround = 2; bRoof = 7; bPitch = 28.0; bEave = 1.4; bPlinth = 0.6; bRail = 3; bDoorStyle = 2; bRoofCurve = 0.3; bRoofThick = 0.25
				bMashSides = 2; bMashStyle = 3; bMashCover = 45.0; bMashOut = 0.15
				case sb of
				(
					2: (bRoof = 1; bParapet = 0.3; bMashSides = 1; bFins = 0.12; bFinMat = 2; bFinEvery = 6; bFinSides = 1; bFacade = 2)
					3: (bRoof = 5; bPitch = 30.0; bEave = 2.0; bRoofTiers = 3; bRoofCurve = 0.6; bRidgeEnds = true)
				)
			)
			11:
			(
				-- East Asian: colonnade, red walls, steep tiled roof with deep eaves
				bFacade = 10; bGround = 3; bRoof = 7; bPitch = 45.0; bEave = 1.8; bPlinth = 0.9; bRail = 3; bDoorStyle = 4; bEntDoor = 4
				bRoofTiers = 3; bRoofCurve = 0.8; bRidgeEnds = true; bRoofThick = 0.2
				case sb of
				(
					2: (bRoof = 5; bPitch = 30.0; bEave = 1.6; bRoofTiers = 1; bRoofCurve = 1.0)
					3: (bRoof = 7; bPitch = 28.0; bEave = 1.5; bRoofTiers = 1; bRoofCurve = 0.6; bRidgeEnds = false; bGround = 2; bMashSides = 2; bMashStyle = 1; bMashCover = 40.0)
				)
			)
			12:
			(
				-- tropical: big roof, deep shade, timber
				bFacade = 9; bGround = 2; bRoof = 5; bPitch = 35.0; bEave = 1.8; bFins = 0.2; bFinMat = 2; bFinEvery = 6; bFinSides = 1; bShadeMat = 2
				bBalcony = 3; bBalDepth = 1.8; bRail = 3; bPlinth = 0.5; bRoofThick = 0.6; bRoofTiers = 2
				case sb of
				(
					2: (bRoof = 3; bParapet = 0.6; bFloatSlab = 2; bFloatOut = 1.2; bMashSides = 2; bMashStyle = 3; bMashCover = 35.0; bMashOut = 0.5; bRoofTiers = 1)
					3: (bGround = 5; bRoof = 4; bPitch = 35.0; bFins = 0.0; bRoofThick = 0.4; bRoofTiers = 1)
				)
			)
			13:
			(
				-- Scandinavian: steep gable without eaves, plain walls, few big windows
				bFacade = 1; bWinW = 35.0; bWinH = 2.0; bReveal = 0.05; bGround = 2; bRoof = 4; bPitch = 40.0; bEave = 0.1; bParapet = 0.0; bPlinth = 0.3; bRail = 1
				bRoofThick = 0.12; bChimney = 1
				case sb of
				(
					2: (bWinW = 60.0; bFacade = 9)
					3: (bW = 30.0; bD = 8.0; bPitch = 45.0)
				)
			)
		)
	)
	-- the look of a style / sub-style (openings, ground floor, roof, entrance); geometry stays
	fn styleLook i =
	(
		-- matching defaults for the chosen style (every value stays editable)
		case i of
		(
			1: (bFacade = 1; bGround = 1; bRoof = 1; bParapet = 1.1; bEnt = 1; bEntDoor = 1; bRail = 1; bMashSides = 1; bDoorStyle = 1; bPlinth = 0.45; bFrames = 0.0; bBand = 0.0)
			2: (bFacade = 1; bWinW = 42.0; bWinH = 2.0; bSill = 0.8; bGround = 2; bPlinth = 0.9; bRoof = 1; bParapet = 1.0; bEnt = 4; bEntDoor = 4; bEntW = 3.0; bRail = 4; bBalcony = 5; bBalDepth = 0.9; bDoorStyle = 2; bMashSides = 1; bFrames = 0.0; bBand = 0.0)
			3: (bFacade = 8; bWinW = 40.0; bWinH = 2.0; bGround = 4; bColStyle = 1; bRoof = 1; bParapet = 1.3; bEnt = 2; bEntDoor = 4; bMashSides = 3; bMashStyle = 2; bMashCover = 40.0; bMashOut = 0.5; bRail = 2; bDoorStyle = 4)
			4: (bFacade = 8; bWinW = 38.0; bWinH = 1.9; bGround = 2; bRoof = 5; bPitch = 22.0; bEave = 0.7; bEnt = 1; bEntDoor = 2; bEntCan = 1.6; bBalcony = 2; bBalDepth = 1.0; bRail = 3; bDoorStyle = 2; bMashSides = 1)
			5: (bFacade = 8; bWinW = 40.0; bWinH = 2.1; bSill = 0.8; bGround = 4; bColStyle = 2; bPlinth = 0.9; bRoof = 1; bParapet = 1.0; bEnt = 4; bEntDoor = 4; bEntW = 4.0; bRail = 4; bBalcony = 1; bDoorStyle = 2; bMashSides = 1; bFrames = 0.0; bBand = 0.0)
			6: (bFacade = 4; bSlitW = 0.6; bWinW = 30.0; bGround = 3; bColStyle = 2; bPlinth = 0.6; bRoof = 1; bParapet = 0.9; bEnt = 4; bEntDoor = 4; bEntW = 4.0; bEntCan = 2.5; bBalcony = 1; bMashSides = 1; bFrames = 0.0; bBand = 0.0)
			default: styleDB i 1
		)
	)
	fn subLook i =
	(
		-- matching defaults for the sub-style
		if bStyle >= 7 then styleDB bStyle i
		else if bStyle == 1 then
		(
			case i of
			(
				2: (bFacade = 9; bRail = 1; bBalcony = 1; bRoof = 3; bGround = 1; bBand = 0.0; bFins = 0.0; bSkin = true; bSkinFac = 2; bMix = false; bOrgPlan = true)
				3: (bFacade = 2; bGround = (if bGround == 4 or bGround == 8 or bGround == 2 then 5 else bGround); bRoof = 1; bBalcony = 1; bFins = 0.0; bOverhang = 0.0)
				4: (bFacade = 3; bFins = 0.6; bFinSides = 1; bFinEvery = 2; bGround = 1)
				default: (bFacade = 1; bFins = 0.0)
			)
		)
		else if bStyle == 2 then
		(
			case i of
			(
				2: (bGround = 2; bRail = 4; bEntDoor = 4; bFrames = 0.0)
				3: (bFacade = 1; bWinW = 50.0; bGround = 1; bRail = 2; bEnt = 3; bEntDoor = 1)
				default: (bGround = 2; bRail = 4)
			)
		)
		else if bStyle == 3 then
		(
			case i of
			(
				2: (bFacade = 4; bSlitW = 0.45; bGround = 2; bMashSides = 1; bParapet = 1.5; bEnt = 2; bEntDoor = 4)
				3: (bFacade = 8; bGround = 4; bMashSides = 1; bEntDoor = 4)
				4: (bFacade = 8; bMashSides = 3; bMashStyle = 2; bMashCover = 85.0; bMashOut = 0.6; bGround = 2)
				default: (bFacade = 8; bGround = 4; bMashSides = 3; bMashStyle = 2; bMashCover = 40.0)
			)
		)
		else if bStyle == 5 then
		(
			case i of
			(
				2: (bFacade = 1; bWinW = 30.0; bGround = 2; bRoof = 5; bPitch = 20.0; bEave = 0.6; bEnt = 1; bEntDoor = 4)
				3: (bFacade = 1; bWinW = 40.0; bGround = 3; bColStyle = 2; bRoof = 1; bEnt = 4; bEntW = 6.0)
				default: (bFacade = 8; bGround = 4; bRoof = 1; bEnt = 4)
			)
		)
		else if bStyle == 6 then
		(
			case i of
			(
				2: (bFacade = 4; bSlitW = 0.45; bGround = 2; bEnt = 2; bEntW = 3.0; bParapet = 1.4)
				3: (bFacade = 1; bWinW = 45.0; bGround = 2; bEnt = 4; bParapet = 0.9)
				default: (bFacade = 4; bSlitW = 0.6; bGround = 3; bColStyle = 2; bEnt = 4)
			)
		)
		else
		(
			case i of
			(
				2: (bFacade = 1; bWinW = 35.0; bRoof = 1; bParapet = 0.6; bGround = 2; bBalcony = 1)
				3: (bFacade = 1; bWinW = 38.0; bRoof = 5; bPitch = 20.0; bEave = 0.6; bGround = 2)
				default: (bFacade = 8; bRoof = 5; bBalcony = 2; bRail = 3)
			)
		)
	)
	-- apply mode: the values the user changed by hand since the last type / preset / style (compared with the
	-- snapshot taken right after that apply, or with the plugin defaults when there is none)
	fn applyEx = #("bsign", "bsigntext", "bsignpos", "bsignstyle", "bsignw", "bsignh", "bsignfont", "bsigndepth", "binscr", "binscrtext", "binscrfont", "binscrh", "binscrw", "bdomeon", "bdomen", "bdomed", "bdomeshape", "bdrumh", "bdrumwin", "bdome2n", "bdome2pct", "bdome2pos", "bminn", "bminh", "bminstyle", "bminbal", "bminpos", "bminoff", "bbelln", "bbellh", "bbellspire", "bbellpos", "bfinial", "bminplace", "bminx", "bminy", "bmintop", "bminorn", "bbellplace", "bbellx", "bbelly", "bdomedx", "bdomedy", "bdomealong", "bsite", "bsitem", "bsitefront", "bpool", "bpooll", "bpoolw", "bpoolpos", "bfence", "bfenceh", "bgatew", "btrees", "btreeh", "bslope", "bslopedir", "bslopemode", "bintfl", "bpad", "bslopelvl", "bterr", "bterrh", "bterrn", "bterrw", "bplotnode", "bfencetf", "bfencetb", "bfencetl", "bfencetr", "bfencehf", "bfencehb", "bfencehl", "bfencehr", "bgate2", "bpoolshape", "bpoolx", "bpooly", "bpoolrot", "bseats", "bsitelights", "bpark", "btreemodel", "bscatnodes", "bscatwhere", "bscatn", "bscatrot", "bscatsc", "bintprog", "bintf0", "bintf1", "bintlobby", "bstron", "bstrnode", "bstrside", "bstrdist", "bstrgap", "bstrmargin", "bstrawayl", "bstrawayr", "bstrmode", "bstrblend", "bstrthr", "bstrfl", "bstrwv", "bstrdv", "bstrfac", "bstrsty", "bstrseed", "bstrtick", "bstrlod", "bstrshowdet", "bstrsrc", "btype", "bstyle", "bsub", "bstyle2", "bsub2", "bapplymode", "bapplysnap", "bdectype", "bstartready", "btypeparts", "bpattile", "bprofnode", "bpatimg", "bintfl")
	fn applyNames =
	(
		local o = #(), n, v
		for n in (getPropNames this) where (findItem (applyEx()) (toLower (n as string))) == 0 do
		(
			v = try (getProperty this n) catch (undefined)
			if v != undefined and (findItem #(Integer, Float, BooleanClass, String, Color, Point3) (classOf v)) > 0 then append o n
		)
		o
	)
	fn applySnap =
	(
		local ss = stringStream "", n
		for n in (applyNames()) do format "%\t%\n" (n as string) ((getProperty this n) as string) to:ss
		bApplySnap = ss as string
	)
	fn applyChanged =
	(
		local nms = #(), vls = #(), out = #(), ln, k, n, cur, base, defs = undefined
		if bApplySnap != "" then for ln in (filterString bApplySnap "\n") do
		(
			k = findString ln "\t"
			if k != undefined then (append nms (substring ln 1 (k - 1)); append vls (substring ln (k + 1) (-1)))
		)
		if nms.count == 0 then defs = try (createInstance ITQ_Building) catch (undefined)
		for n in (applyNames()) do
		(
			cur = (getProperty this n) as string
			k = findItem nms (n as string)
			base = if k > 0 then vls[k] else (if defs != undefined then (try ((getProperty defs n) as string) catch (cur)) else cur)
			if cur != base then append out #(n, getProperty this n)
		)
		out
	)
	-- standard: every value back to the plugin default (style, type and the tools' own settings stay)
	fn applyReset =
	(
		local defs = try (createInstance ITQ_Building) catch (undefined), n
		if defs != undefined then for n in (applyNames()) do try (setProperty this n (getProperty defs n)) catch ()
	)
	fn applyRestore lst = (local q; for q in lst do try (setProperty this q[1] q[2]) catch ())
	fn keepStyle = if bStyle != 1 or bSub != 1 then (local sb = bSub; styleLook bStyle; bSub = sb; if sb > 1 then subLook sb)
	-- matching defaults for building type i (prev: the type it had before; what that one added goes)
	-- leaving type prev: what that type added goes (domes, minarets, bells, its plan, ground floor, shell, sign)
	fn typeLeave prev =
	(
		-- leaving a mosque / church: what that type added goes (domes, minarets, bells, its plan and ground floor)
		bDomeOn = false; bDome2N = 0; bMinN = 0; bBellN = 0
		if prev == 7 then (bShape = 1; bW = 24.0; bD = 16.0; bWing = 7.0; bGround = 1; bMashSides = 1; bGroundH = 4.5; bFloorH = 3.3; bFloors = 6)
		if prev == 8 then (bFacade = 1; bGround = 1; bRoof = 1; bPitch = 25.0; bGroundH = 4.5; bFloorH = 3.3; bFloors = 6)
		-- leaving one of the public building types: its mass, shell, sign and podium go back to the general defaults
		if prev >= 10 then (bShape = 1; bW = 24.0; bD = 16.0; bWing = 7.0; bFloors = 6; bGroundH = 4.5; bFloorH = 3.3; bPlinth = 0.45; bPodium = 0; bShellType = 1; bSign = false; bFacade = 1; bGround = 1; bRoof = 1; bEnt = 1; bEntW = 4.0; bEntCan = 2.5; bSill = 0.9; bWinW = 55.0; bWinH = 1.8; bBay = 3.6; bFins = 0.0; bBand = 0.0; bGarageN = 0; bOverhang = 0.0; bComp = 1)
	)
	-- the identity of building type i (floors, heights, plan, ground floor, entrance, roof, its elements); set after
	-- the style, so no style default takes it away
	fn typeSet i =
	(
		-- matching defaults for the building type (the style stays; every value stays editable)
		case i of
		(
			2: (bFloors = 2; bGroundH = 3.6; bFloorH = 3.4; bGround = 2; bBalcony = 5; bEnt = 4; bEntW = 3.5; bEntDoor = 4; bRoof = (if bStyle == 4 then 5 else 1); bGarageN = 1)
			3: (bFloors = 8; bGround = 7; bBalcony = 2; bBalSides = 3; bEnt = 1; bEntW = 3.0)
			4: (bFloors = 24; bGroundH = 6.0; bFloorH = 3.8; bFacade = 3; bGround = 1; bEnt = 3; bEntW = 8.0; bEntDoor = 7; bBalcony = 1)
			5: (bFloors = 3; bGroundH = 5.0; bFloorH = 4.2; bGround = 1; bFacade = 3; bEnt = 1; bEntW = 6.0; bEntDoor = 6; bSign = true; bSignPos = 2)
			6: (bFloors = 10; bGroundH = 6.0; bFloorH = 3.3; bGround = 1; bBalcony = 2; bEnt = 1; bEntW = 8.0; bEntDoor = 7; bCanMount = 4; bSign = true; bSignPos = 3)
			-- mosque: one prayer hall, wider than deep, the qibla wall on its long back side (no inner court: the sahn is
			-- outside, in front of the entrance)
			7: (bFloors = 2; bGroundH = 6.0; bFloorH = 5.0; bShape = 1; bW = 36.0; bD = 24.0; bGround = 4; bEnt = 2; bEntDoor = 4; bMashSides = 2; bRoof = 1; bDomeOn = true; bDome2N = 4; bMinN = 2; bMinPos = 2; bBellN = 0; bQibla = 1)
			-- church: a long nave (entrance on the short front, the apse at the far end), a steep gable roof, one bell
			-- tower beside the front
			8: (bFloors = 2; bShape = 1; bW = 16.0; bD = 34.0; bGroundH = 7.0; bFloorH = 6.0; bFacade = 8; bGround = 2; bEnt = 4; bEntDoor = 4; bEntPos = 50.0; bRoof = 4; bPitch = 40.0; bBellN = 1; bBellPos = 1; bBellPlace = 1; bMinN = 0; bDomeOn = false; bCore = false)
			9: (bFloors = 1; bW = 8.0; bD = 5.0; bGroundH = 3.0; bGround = 2; bFacade = 9; bRoof = 4; bPitch = 35.0; bEnt = 1; bEntW = 1.8; bEntCan = 1.2; bPlinth = 0.6)
			-- public buildings (see the design study): one floor height, plan, ground floor, entrance and facade each
			10:
			(
				-- temple: long plan, entrance on the axis of the short front, by the style
				bFloors = 1; bShape = 1; bW = 20.0; bD = 40.0; bBalcony = 1; bComp = 1; bEntPos = 50.0
				if bStyle == 6 then (bGroundH = 9.0; bGround = 6; bFacade = 7; bEnt = 3; bEntW = 5.0; bEntDoor = 4; bRoof = 1; bPlinth = 0.9)
				else if bStyle == 10 or bStyle == 11 then (bGroundH = 6.0; bGround = 2; bFacade = 9; bRoof = 7; bPitch = 30.0; bEave = 2.0; bEnt = 1; bEntW = 4.0; bEntDoor = 4; bPlinth = 1.0)
				else (bGroundH = 9.0; bGround = 3; bArcD = 3.0; bFacade = 7; bEnt = 4; bEntW = 8.0; bEntDoor = 4; bRoof = 4; bPitch = 18.0; bPlinth = 1.5)
			)
			11: (bFloors = 5; bShape = 6; bW = 60.0; bD = 45.0; bWing = 16.0; bGroundH = 6.0; bFloorH = 4.2; bBay = 7.8; bFacade = 2; bWinH = 2.2; bOverhang = 0.6; bGround = 1; bEnt = 3; bEntW = 8.0; bEntDoor = 6; bBalcony = 1; bComp = 1)
			12: (bFloors = 10; bShape = 1; bW = 60.0; bD = 40.0; bPodium = 4; bTowerW = 70.0; bTowerD = 45.0; bTowerPos = 0.0; bGroundH = 5.0; bFloorH = 3.8; bBay = 3.9; bFacade = 1; bWinW = 45.0; bGround = 1; bEnt = 1; bEntW = 8.0; bEntCan = 4.0; bEntDoor = 6; bBalcony = 1)
			13: (bFloors = 3; bShape = 3; bW = 60.0; bD = 40.0; bWing = 10.0; bGroundH = 4.2; bFloorH = 3.8; bBay = 7.2; bFacade = 1; bWinW = 60.0; bSill = 0.9; bGround = 2; bEnt = 1; bEntW = 6.0; bEntCan = 3.0; bEntDoor = 1; bBalcony = 1; bParapet = 1.2)
			14: (bFloors = 2; bShape = 1; bW = 50.0; bD = 35.0; bGroundH = 8.0; bFloorH = 6.0; bFacade = 7; bGround = 6; bEnt = 2; bEntW = 8.0; bEntDoor = 1; bBalcony = 1; bRoof = 1)
			15: (bFloors = 3; bShape = 1; bW = 40.0; bD = 30.0; bGroundH = 5.5; bFloorH = 4.5; bFacade = 3; bFins = 0.6; bFinEvery = 1; bGround = 1; bEnt = 1; bEntW = 6.0; bEntCan = 3.0; bEntDoor = 1; bRoof = 2; bBalcony = 1)
			16: (bFloors = 4; bShape = 1; bW = 40.0; bD = 60.0; bPodium = 3; bTowerW = 45.0; bTowerD = 30.0; bTowerPos = 70.0; bGroundH = 8.0; bFloorH = 6.0; bFacade = 7; bGround = 1; bEnt = 1; bEntW = 16.0; bEntCan = 4.0; bEntDoor = 6; bBalcony = 1; bSign = true; bSignPos = 1; bGarageN = 1)
			17:
			(
				-- government: symmetric, raised on a base, a formal entrance on the axis
				bFloors = 5; bShape = 1; bW = 50.0; bD = 30.0; bGroundH = 5.5; bFloorH = 4.0; bPlinth = 1.5; bFacade = 1; bWinW = 45.0; bComp = 1; bEntPos = 50.0; bGround = 2; bBalcony = 1; bBand = 0.3; bEntW = 10.0; bEntDoor = 4
				bEnt = if bStyle == 1 or bStyle >= 7 then 3 else 4
			)
			-- mall: glass shop fronts all round the ground floor, a tall glazed main entrance with a deep canopy, solid
			-- upper walls (signs, screens), a glass skylight over the middle (the atrium)
			18: (bFloors = 3; bShape = 1; bW = 120.0; bD = 80.0; bBay = 9.0; bGroundH = 6.0; bFloorH = 5.5; bFacade = 7; bGround = 1; bEnt = 3; bEntW = 14.0; bEntCan = 4.0; bEntDoor = 6; bBalcony = 1; bSign = true; bSignPos = 3)
			19: (bFloors = 1; bShape = 1; bW = 40.0; bD = 120.0; bGroundH = 12.0; bFacade = 3; bGround = 1; bShellType = 2; bEnt = 3; bEntW = 12.0; bEntDoor = 6; bBalcony = 1; bRoof = 1)
			20: (bFloors = 1; bShape = 1; bW = 48.0; bD = 30.0; bGroundH = 11.0; bGround = 2; bFacade = 2; bSill = 4.0; bWinH = 2.5; bShellType = 7; bEnt = 1; bEntW = 10.0; bEntCan = 3.0; bEntDoor = 6; bBalcony = 1)
			-- small everyday buildings
			21: (bFloors = 1; bShape = 1; bW = 14.0; bD = 9.0; bGroundH = 4.0; bFacade = 3; bGround = 1; bEnt = 1; bEntW = 3.0; bEntDoor = 6; bSign = true; bSignPos = 2; bBalcony = 1; bRoof = 1; bPlinth = 0.3; bCore = false)
			22: (bFloors = 2; bShape = 1; bW = 36.0; bD = 22.0; bGroundH = 6.5; bFloorH = 4.5; bFacade = 3; bGround = 1; bEnt = 3; bEntW = 8.0; bEntDoor = 6; bSign = true; bSignPos = 3; bBalcony = 1; bRoof = 1)
			23: (bFloors = 2; bShape = 1; bW = 10.0; bD = 12.0; bGroundH = 4.5; bFloorH = 3.4; bGround = 1; bFacade = 1; bEnt = 1; bEntW = 3.0; bEntDoor = 6; bSign = true; bSignPos = 2; bBalcony = 1; bRoof = 1)
			24: (bFloors = 3; bShape = 1; bW = 18.0; bD = 14.0; bGroundH = 4.5; bFloorH = 3.6; bGround = 1; bFacade = 2; bEnt = 1; bEntW = 4.0; bEntCan = 3.0; bEntDoor = 6; bSign = true; bSignPos = 2; bBalcony = 1; bRoof = 1)
			25: (bFloors = 1; bShape = 1; bW = 16.0; bD = 12.0; bGroundH = 4.5; bGround = 1; bFacade = 3; bEnt = 1; bEntW = 3.0; bEntDoor = 6; bSign = true; bSignPos = 2; bBalcony = 1; bRoof = 1)
			26: (bFloors = 1; bShape = 1; bW = 4.0; bD = 3.0; bGroundH = 3.4; bBay = 2.0; bFacade = 3; bGround = 1; bEnt = 1; bEntW = 1.0; bEntCan = 0.0; bPlinth = 0.0; bCore = false; bBalcony = 1; bRoof = 1)
			27: (bFloors = 3; bShape = 1; bW = 20.0; bD = 16.0; bGroundH = 5.0; bFloorH = 3.8; bGround = 2; bFacade = 1; bWinW = 35.0; bEnt = 3; bEntW = 5.0; bEntDoor = 4; bSign = true; bSignPos = 2; bBalcony = 1; bPlinth = 0.9; bRoof = 1)
			28: (bFloors = 1; bShape = 1; bW = 45.0; bD = 32.0; bBay = 6.0; bGroundH = 6.5; bGround = 1; bFacade = 2; bSill = 4.0; bEnt = 1; bEntW = 8.0; bEntCan = 3.5; bEntDoor = 6; bSign = true; bSignPos = 3; bBalcony = 1; bRoof = 1)
			29: (bFloors = 1; bShape = 1; bW = 50.0; bD = 30.0; bBay = 7.5; bGroundH = 9.0; bFacade = 2; bSill = 6.5; bWinH = 1.2; bGround = 2; bRoof = 4; bPitch = 8.0; bEnt = 1; bEntW = 3.0; bGarageN = 3; bBalcony = 1)
			30: (bFloors = 2; bShape = 1; bW = 26.0; bD = 13.0; bGroundH = 3.6; bFloorH = 3.4; bGround = 2; bBalcony = 5; bEnt = 4; bEntW = 1.6; bEntDoor = 4; bGarageN = 2; bRoof = 1)
			31: (bFloors = 3; bShape = 1; bW = 36.0; bD = 11.0; bGroundH = 3.4; bFloorH = 3.2; bGround = 2; bBalcony = 2; bBalSides = 1; bEnt = 1; bEntW = 2.0; bRoof = 1)
		)
		-- deconstructivist: no arcades or arched windows, a modern glass ground floor
		-- deconstructivist: no arcades or arched windows; a mosque keeps its solid walls, a church gets a glass ground floor
		if bStyle == 1 and bSub == 3 and i == 7 then (bGround = 2; bFacade = 7; bRoof = 1)
		if bStyle == 1 and bSub == 3 and i == 8 then (bGround = 2; bFacade = 7; bRoof = 4; bPitch = 45.0)
	)
	-- ready mass k (the old presets): sizes, plan, floors, facade and roof
	-- the reset part of a ready mass: geometry back to the defaults (the style stays)
	fn presetBase =
	(
		bShape = 1; bW = 24.0; bD = 16.0; bWing = 7.0; bFloors = 6; bGroundH = 4.5; bFloorH = 3.3; bPlinth = 0.45; bPodium = 0
		bTowerW = 60.0; bTowerD = 60.0; bTowerPos = 0.0; bTowerShape = 1; bStepEvery = 0; bStepDepth = 2.5; bTaper = 100.0; bTwist = 0.0; bPent = false
		bFacade = 1; bGround = 1; bBay = 3.6; bWinW = 55.0; bWinH = 1.8; bSill = 0.9; bSlitW = 0.7; bBand = 0.0; bFrames = 0.0
		bBalcony = 1; bBalSides = 2; bBalDepth = 1.5; bRail = 1; bShadeSides = 1; bOverhang = 0.0; bLouvers = 0; bVLouvers = 0; bFins = 0.0; bFinSides = 1; bFinEvery = 1; bMashSides = 1
		bRoof = 1; bParapet = 1.1; bPitch = 25.0; bEave = 0.6; bCore = true; bEnt = 1; bEntPos = 50.0; bEntW = 4.0; bEntCan = 2.5; bEntRec = 1.5; bBaseH = 0.0
	)
	-- the own values of ready mass k (a variant): set after the type, so they win over its generic values
	fn presetCase k =
	(
		case k of
		(
			1: (bW = 18.0; bD = 14.0; bFloors = 2; bGroundH = 3.6; bFloorH = 3.4; bGround = 2; bWinW = 50.0; bFrames = 0.15; bBalcony = 5; bBalSides = 2; bParapet = 1.2; bEnt = 4; bEntW = 3.5; bEntDoor = 4)
			2: (bW = 22.0; bD = 18.0; bFloors = 6; bBalcony = 2; bBalSides = 3; bBand = 0.15)
			3: (bW = 30.0; bD = 30.0; bFloors = 24; bGroundH = 6.0; bFloorH = 3.8; bFacade = 3; bFins = (if bStyle == 1 then 0.45 else 0.0); bFinEvery = 2; bEnt = 3; bEntW = 8.0; bEntDoor = 7)
			4: (bW = 50.0; bD = 40.0; bFloors = 20; bPodium = 4; bTowerW = 45.0; bTowerD = 55.0; bTowerPos = 30.0; bFacade = 3; bBand = 0.3; bEnt = 3; bEntW = 10.0; bEntDoor = 6)
			5: (bShape = 2; bW = 50.0; bD = 40.0; bWing = 12.0; bFloors = 3; bGroundH = 3.8; bFloorH = 3.8; bFacade = 2; bWinH = 1.6; bGround = 2; bOverhang = 0.8; bEntW = 6.0)
			6: (bShape = 6; bW = 40.0; bD = 40.0; bWing = 12.0; bFloors = 3; bGroundH = 4.0; bGround = 4; bMashSides = 3; bMashCover = 60.0; bParapet = 1.4; bEnt = 2)
			7: (bW = 26.0; bD = 26.0; bFloors = 32; bFloorH = 3.6; bFacade = 3; bTwist = 90.0; bBand = 0.4; bEnt = 3)
			8: (bW = 40.0; bD = 30.0; bFloors = 8; bStepEvery = 2; bStepDepth = 3.0; bFacade = 1; bBalcony = 2; bBalSides = 2; bRail = 1; bRoof = 3)
			9: (bW = 20.0; bD = 16.0; bFloors = 2; bGroundH = 3.8; bFloorH = 3.6; bFacade = 4; bSlitW = 0.5; bGround = 2; bParapet = 1.6; bMashSides = 3; bMashCover = 40.0; bEnt = 2; bEntW = 2.5; bPlinth = 0.3)
			10: (bW = 14.0; bD = 10.0; bFloors = 2; bGroundH = 3.2; bFloorH = 3.0; bGround = 2; bWinW = 45.0; bRoof = 4; bPitch = 30.0; bEave = 0.7; bEntW = 2.5; bEntCan = 1.5)
		)
	)
	fn presetLook k = (presetBase(); presetCase k)
	-- the ready building of a type: the old ready masses for villa, residential block and office tower
	fn readyPreset ty = if ty == 2 then 1 else if ty == 3 then 2 else if ty == 4 then 3 else 0
	-- a ready building: everything back to the plugin's, then style, sub-style, ready mass pr (0: the type's own) and
	-- type ty; it stays an ordinary ITQ Building (used by the Ready buildings tool and Start from a ready building)
	fn applyReady st sb ty pr =
	(
		applyReset()
		bGenDone = true
		bStyle = st; bSub = 1; styleLook st
		if sb > 1 then (bSub = sb; subLook sb)
		-- order: style, then the type's identity, then the variant's own values (a gable house keeps its gable)
		if pr > 0 then presetBase()
		typeSet ty
		if pr > 0 then presetCase pr
		bType = ty
		applySnap()
	)
	-- the mass values (plan, sizes, floors): kept when a type is chosen for the user's own building
	fn massNames = #(#bShape, #bW, #bD, #bWing, #bFloors, #bGroundH, #bFloorH, #bPodium, #bTowerW, #bTowerD, #bTowerPos, #bTowerShape, #bStepEvery, #bStepDepth, #bTaper, #bTwist, #bPent)
	-- after a new style / sub-style: the building type keeps its identity; the mass stays when it is the user's own
	fn typeKeep chg =
	(
		local massV = #(), q, cn = for q in chg collect (toLower (q[1] as string))
		if bType > 1 then
		(
			for q in (massNames()) where bShape == 9 or (findItem cn (toLower (q as string))) > 0 do append massV #(q, getProperty this q)
			typeSet bType
			applyRestore massV
		)
	)

	rollout rStyle "ITQ Building"
	(
		local lastType = 0
		label lTop "All sizes in meters" align:#center
		dropdownlist ddStyle "1. Building style:" items:#("Modern", "Classic", "Islamic / Arabic", "Mediterranean", "Roman", "Pharaonic (Ancient Egyptian)", "Brutalist", "High-tech", "Neo-futurist", "Japanese", "East Asian (Thai / Chinese)", "Tropical", "Scandinavian")
		dropdownlist ddSub "2. Sub-style:" items:#("Minimal", "Organic", "Deconstructivist", "Parametric")
		button btnStyRules "Apply the style rules" width:150 tooltip:"Sets what the style keeps (symmetry, roof, pitch, eaves, windows, railings); the Notes list what is off"
		dropdownlist ddDecKind "   Deconstructivist type:" items:#("Modern (blocks turn / slide)", "Radical (broken outer body)") tooltip:"Radical: level floors inside, a broken outer body made of leaning and folded parts (rollout Deconstructivist - radical)"
		group "Mix with a second style"
		(
			checkbox chkMix2 "Mix two styles" tooltip:"With the smooth mass on, mixing builds the floors one by one (the mix needs separate floors)"
			dropdownlist ddStyle2 "Second style:" items:#("Modern", "Classic", "Islamic / Arabic", "Mediterranean", "Roman", "Pharaonic (Ancient Egyptian)", "Brutalist", "High-tech", "Neo-futurist", "Japanese", "East Asian (Thai / Chinese)", "Tropical", "Scandinavian")
			dropdownlist ddSub2 "Its sub-style:" items:#("Minimal")
			dropdownlist ddMixBy "Second style takes:" items:#("Details of Mix % of the bays", "The upper Mix % of the floors", "Every facade except the front", "The crown (top floor + roof)")
			spinner spMixPct "Mix %:" type:#float range:[0,100,50] fieldwidth:46
		)
		dropdownlist ddType "3. Building type:" items:#("General", "Villa", "Residential block", "Office tower", "Commercial", "Hotel", "Mosque", "Church", "Cabin / pod", "Temple", "University", "Hospital", "School", "Museum", "Library", "Theatre / cultural centre", "Government building", "Mall", "Station", "Sports centre", "Gas station", "Car showroom", "Pharmacy", "Clinic", "Restaurant / cafe", "Kiosk", "Bank", "Supermarket", "Warehouse", "Twin villa", "Townhouses") tooltip:"Sets matching defaults (floors, ground floor, entrance, roof); every value stays editable"
		dropdownlist ddApplyMode "   A type / preset / style is applied:" items:#("Standard (all values back to the plugin's)", "Keep the values I changed") tooltip:"Standard: every value goes back to the plugin defaults, then the type or preset is applied. Keep: the values you changed by hand since the last type / preset / style stay as they are"
		checkbox chkStartReady "Start from a ready building" tooltip:"On: choosing a type builds its standard ready building (plan, sizes, floors) to start from. Off: set the main values first (a light preview of the mass), then press Generate; after that every change rebuilds it"
		button btnGen "Generate the building" width:150 tooltip:"Builds the full building from the values set so far; then edit it freely"
		label lGen "" align:#center
		dropdownlist ddPatMethod "Screens / patterns drawn as:" items:#("Real geometry (bars)", "Material (opacity / displacement map)") tooltip:"Mashrabiya, perforated screens, minaret slots, perforated domes: built as real geometric bars, or as one panel with the pattern material (lighter)"
		checkbox chkTypeParts "Landmarks of the type" tooltip:"Helipad (hospital), fly tower (theatre), north-light roof (museum), flagpoles (government), platform canopies (station), lecture hall (university)"
		label lSt1 "Choosing a style sets matching defaults" align:#left
		label lSt2 "and ornaments; then adjust the rest." align:#left
		group "Organic"
		(
			spinner spOrgAmp "Wave out (m):" type:#float range:[0.3,6,1.6] fieldwidth:46
			spinner spOrgWaves "Waves around:" type:#integer range:[1,20,3] fieldwidth:46
			spinner spOrgVar "Floor variation %:" type:#float range:[0,100,60] fieldwidth:46
			checkbox chkOrgPlan "Soft organic outline"
			spinner spOrgSoft "Softness %:" type:#float range:[0,100,60] fieldwidth:46 tooltip:"0 = boxy with rounded corners, 100 = fully rounded"
			spinner spOrgLobes "Lobes:" type:#integer range:[0,12,3] fieldwidth:46 tooltip:"Bulges around the outline"
			spinner spOrgLobeAmp "Lobe depth %:" type:#float range:[0,40,8] fieldwidth:46
			spinner spOrgBulge "Bulge / waist %:" type:#float range:[-60,60,10] fieldwidth:46 tooltip:"+ = wider in the middle of the height, - = waist"
			spinner spOrgVW "Waves up height:" type:#float range:[0,10,0] fieldwidth:46
			spinner spOrgVA "Wave size %:" type:#float range:[0,40,6] fieldwidth:46
			spinner spOrgLean "Lean at top (m):" type:#float range:[-50,50,0] fieldwidth:46
		)
		group "Smooth mass (SubD style)"
		(
			checkbox chkSkin "One smooth continuous mass" tooltip:"Organic only: the building becomes one smooth skin (like Rhino SubD / Zaha Hadid), sampled densely up the height"
			dropdownlist ddSkinFac "Skin facade:" items:#("Glass + floor lines", "Ribbon bands", "Glass + fins", "Solid + window strips", "Diagrid (diagonal grid)", "Horizontal louvers", "Solid + glass checker", "Dense wood slats", "Honeycomb (hexagons)", "Diagonal solid ribbons", "Pattern system (rollout below)")
			spinner spSkinLouvN "Louvers per floor:" type:#integer range:[1,8,3] fieldwidth:40
			label lbx_spSkinDepth "Louver / slat depth (m):" align:#left
			spinner spSkinDepth "" type:#float range:[0.1,3,0.5] fieldwidth:40 align:#right
			label lSkTw "Twist and top size: Plan & Floors > Form" align:#left
			label lbx_spSkinSub "Smoothness (steps/floor):" align:#left
			spinner spSkinSub "" type:#integer range:[1,12,3] fieldwidth:40 align:#right
			spinner spSkinRes "Points around:" type:#integer range:[16,256,64] fieldwidth:40
			spinner spSkinFinE "Fin every (points):" type:#integer range:[1,32,2] fieldwidth:40
			spinner spSkinFlare "Base flare (m):" type:#float range:[0,30,0] fieldwidth:40
			spinner spSkinCap "Dome on top (m):" type:#float range:[0,40,0] fieldwidth:40
		)
		group "Shell roof"
		(
			dropdownlist ddShellType "Shell:" items:#("None", "Wave canopy on posts", "Sail shells (open to the front)", "Vault from the ground", "Sweep (ground to roof)", "Folded plate (origami)", "Pillow dome", "Hypar (saddle)", "Lotus (petals)", "Blade (one plane)", "Grid shell (glass + steel)", "Perforated canopy") tooltip:"A free-form roof over the building, any style"
			checkbox chkTreeCols "Tree columns (branching)"
			spinner spShellN "Sails:" type:#integer range:[1,6,3] fieldwidth:40
			spinner spShellAmp "Wave height (m):" type:#float range:[0,20,2] fieldwidth:40
			spinner spShellWaves "Waves:" type:#integer range:[1,8,2] fieldwidth:40
			spinner spShellOver "Overhang (m):" type:#float range:[0,20,2.5] fieldwidth:40
			dropdownlist ddShellSize "Size from:" items:#("The roof (top floor)", "The ground floor")
			spinner spShellXF "+ front (m):" type:#float range:[-20,40,0] fieldwidth:34
			spinner spShellXB "+ back (m):" type:#float range:[-20,40,0] fieldwidth:34
			spinner spShellXL "+ left (m):" type:#float range:[-20,40,0] fieldwidth:34
			spinner spShellXR "+ right (m):" type:#float range:[-20,40,0] fieldwidth:34
			spinner spShellDX "Shift X (m):" type:#float range:[-100,100,0] fieldwidth:34
			spinner spShellDY "Shift Y (m):" type:#float range:[-100,100,0] fieldwidth:34
			spinner spShellRot "Turn (deg):" type:#float range:[-180,180,0] fieldwidth:40
			label lShPost "Posts stand only on the roof." align:#left
		)
		group "Perforated screen"
		(
			checkbox chkScreen "Screen in front of the"
			label lbx_chkScreen "facades" align:#left offset:[18,-4]
			dropdownlist ddScreenPat "Pattern:" items:#("Voronoi cells", "Woven grid", "Hexagons")
			spinner spScreenOut "Distance out (m):" type:#float range:[0.1,4,0.6] fieldwidth:40
			dropdownlist ddScreenSides "Facades:" items:#("All facades", "Front only", "Front + back", "Left + right", "All except front")
			label lbx_spScreenFrom "From floor (1 = ground):" align:#left
			spinner spScreenFrom "" type:#integer range:[1,150,2] fieldwidth:40 align:#right
			spinner spScreenScale "Pattern size (m):" type:#float range:[0.2,10,1.2] fieldwidth:40 tooltip:"Size of one pattern repeat; smaller = finer"
			checkbox chkScreenFrame "Panels in frames"
			spinner spScreenPanel "Panel width (m):" type:#float range:[0.8,12,3] fieldwidth:40
			checkbox chkScreenBand "Band at every floor"
			label lScr "Pattern and size update the material" align:#left
			label lScr2 "of the selected building at once" align:#left
		)
		group "Floating slabs"
		(
			dropdownlist ddFloatSlab "Slabs out past the facade:" items:#("Off", "Even all around", "Shifting (stacked)", "Drifting (turned)", "Waves", "Helix (spiral ribbon)") tooltip:"Upper slabs and the roof run out as open balconies, any style"
			spinner spFloatOut "Overhang (m):" type:#float range:[0.2,8,1.5] fieldwidth:40
			checkbox chkFloatRail "Railing on the slab edge" checked:true
		)
		group "Faceted cladding"
		(
			checkbox chkFacet "Folded crystal facets over"
			label lbx_chkFacet "the facades" align:#left offset:[18,-4]
			spinner spFacetD "Fold depth (m):" type:#float range:[0.05,4,0.8] fieldwidth:40
			spinner spFacetSz "Facet size (m):" type:#float range:[0.8,12,3] fieldwidth:40
			spinner spFacetGlass "Glass facets (%):" type:#float range:[0,100,20] fieldwidth:40
			dropdownlist ddFacetSides "Facades:" items:#("All facades", "Front only", "Front + back", "Left + right", "All except front")
			label lbx_spFacetFrom "From floor (1 = ground):" align:#left
			spinner spFacetFrom "" type:#integer range:[1,150,2] fieldwidth:40 align:#right
		)
		group "Deconstructivist"
		(
			label lbx_spDecRot "Floor turn +/- (deg):" align:#left
			spinner spDecRot "" type:#float range:[0,45,10] fieldwidth:46 align:#right
			spinner spDecShift "Floor slide +/- (m):" type:#float range:[0,10,2] fieldwidth:46
			dropdownlist ddDecLevel "Intensity:" items:#("Custom (the two values above)", "Controlled", "Expressive", "Experimental") tooltip:"Controlled 8 deg / 15 %, Expressive 15 deg / 25 %, Experimental 25 deg / 35 % of the building depth. Custom uses Floor turn and Floor slide"
			checkbox chkDecContrast "Contrast: glass / solid" tooltip:"Every other block gets a curtain wall (or punched windows if the building is glass)"
			label lbx_chkDecContrast "blocks" align:#left offset:[18,-4]
			dropdownlist ddDecGroup "The move changes:" items:#("Every N floors (below)", "Auto (a main block + smaller ones)") tooltip:"Auto: the first block over the base is the biggest and moves least"
			spinner spDecEvery "N floors:" type:#integer range:[1,50,2] fieldwidth:40 tooltip:"1 = every floor turns / slides, 2 = every two floors together, ..."
			checkbox chkDecX1 "Exception 1 (floors):"
			spinner spDecX1F "from floor:" type:#integer range:[2,200,4] fieldwidth:40
			spinner spDecX1T "to floor:" type:#integer range:[2,200,8] fieldwidth:40
			dropdownlist ddDecX1M "" items:#("Straight (no move)", "Hold (as the floor under)", "Reverse (other way)", "Own amount (%)") tooltip:"Reverse and Own amount use the % below"
			spinner spDecX1P "amount %:" type:#float range:[0,300,50] fieldwidth:40
			checkbox chkDecX2 "Exception 2 (floors):"
			spinner spDecX2F "from floor:" type:#integer range:[2,200,10] fieldwidth:40
			spinner spDecX2T "to floor:" type:#integer range:[2,200,12] fieldwidth:40
			dropdownlist ddDecX2M "" items:#("Straight (no move)", "Hold (as the floor under)", "Reverse (other way)", "Own amount (%)")
			spinner spDecX2P "amount %:" type:#float range:[0,300,100] fieldwidth:40
		)
		checkbox chkMix "Mix facade types per floor"
		button btnMat "Assign ITQ materials (all 16)" width:150 tooltip:"Multi/Sub-Object with all 15 building parts (use Scene Converter for Corona / V-Ray)"
		button btnMatUsed "Multi/Sub of used parts only" width:150 tooltip:"Creates a Multi/Sub-Object with one slot for each part that exists in the building right now, assigns it and puts it in the Material Editor"
		label lInfo1 "" align:#left
		label lInfo2 "" align:#left
		label lInfo3 "" align:#left
		label lInfo4 "" align:#left
		label lInfo5 "" align:#left
		button btnNotes "Show all notes" width:150 enabled:false tooltip:"What was replaced or skipped while building, and why"
		label lTools "Tools for this building:" align:#left
		button btnToSite "Site" width:48 across:3 tooltip:"Site & landscape (its own window)"
		button btnToInt "Rooms" width:48 tooltip:"Interior rooms (its own window)"
		button btnToExt "Extras" width:48 tooltip:"Sign, domes, minarets, bells (its own window)"
		-- the screen pattern / size: the material of the selected buildings follows at once
		fn scrMat =
		(
			local o, mt, sm, k, usr = try (getDir #userScripts) catch (""), dir
			dir = usr + "\\ITQAN\\maps\\"
			if not (doesFileExist (dir + "ITQ_Voronoi.png")) then (lScr.text = "Pattern pictures missing:"; lScr2.text = dir; return false)
			mt = ITQ_BuildingMaterial ids:#(16) screenPat:bScreenPat screenScale:bScreenScale style:bStyle sub:bSub
			k = findItem mt.materialIDList 16
			if k == 0 then return false
			sm = mt.materialList[k]
			for o in selection where classOf o == ITQ_Building and o.material != undefined and classOf o.material == Multimaterial do
			(
				k = findItem o.material.materialIDList 16
				if k > 0 then o.material.materialList[k] = sm
			)
			redrawViews()
		)
		on ddScreenPat selected i do scrMat()
		on spScreenScale changed v do scrMat()
		on btnNotes pressed do
		(
			local t = "", w
			for w in gWarn do t += "- " + w + "\n"
			messageBox (if t == "" then "No notes." else t) title:"ITQ Building - notes"
		)
		fn subItems st = case st of
		(
			2: #("Classic", "Neo-classic", "Art Deco")
			3: #("Traditional (pointed arches)", "Najdi", "Andalusian", "Hejazi (rawshan)")
			4: #("Spanish", "Greek", "Tuscan")
			5: #("Imperial (arches)", "Villa (domus)", "Temple front")
			6: #("Temple (colonnade)", "Pylon (massive)", "Egyptian revival")
			7: #("Beton brut (punched)", "Waffle grid", "Stacked blocks (cantilevers)")
			8: #("X-braced frame", "Mast + cables", "Columns out of the glass")
			9: #("Flowing skin", "Diagrid shell", "Ribbon slabs")
			10: #("Traditional (minka)", "Modern Japanese (slats)", "Temple (tiered)")
			11: #("Thai (steep)", "Chinese (curved eaves)", "Korean hanok")
			12: #("Bali (big roof)", "Modern tropical (screens)", "Stilt house")
			13: #("Black cabin (gable)", "White modern", "Long house")
			default: #("Minimal", "Organic", "Deconstructivist", "Parametric")
		)
		fn sync =
		(
			ddSub.items = subItems bStyle
			if bSub > ddSub.items.count then bSub = 1
			ddSub.selection = bSub
			-- second style: never the same as the main one (its name is marked and cannot be kept)
			local nms = #("Modern", "Classic", "Islamic / Arabic", "Mediterranean", "Roman", "Pharaonic (Ancient Egyptian)", "Brutalist", "High-tech", "Neo-futurist", "Japanese", "East Asian (Thai / Chinese)", "Tropical", "Scandinavian")
			nms[bStyle] = nms[bStyle] + "  (main style)"
			ddStyle2.items = nms
			if bStyle2 == bStyle then bStyle2 = (mod bStyle 13) + 1
			ddStyle2.selection = bStyle2
			ddSub2.items = subItems bStyle2
			if bSub2 > ddSub2.items.count then bSub2 = 1
			ddSub2.selection = bSub2
			ddStyle2.enabled = bMix2; ddSub2.enabled = bMix2; ddMixBy.enabled = bMix2
			spMixPct.enabled = bMix2 and (bMixBy == 1 or bMixBy == 2)
			local og = (bStyle == 1 and bSub == 2) or bStyle == 9
			spOrgAmp.enabled = og and not bSkin; spOrgWaves.enabled = spOrgAmp.enabled; spOrgVar.enabled = og; chkOrgPlan.enabled = spOrgAmp.enabled
			local orgShape = og and (bOrgPlan or bSkin)
			spOrgSoft.enabled = orgShape; spOrgLobes.enabled = orgShape; spOrgLobeAmp.enabled = orgShape; spOrgBulge.enabled = orgShape
			spOrgVW.enabled = orgShape; spOrgVA.enabled = orgShape and bOrgVWaves > 0; spOrgLean.enabled = orgShape
			chkSkin.enabled = og
			local sk = chkSkin.enabled and bSkin
			ddSkinFac.enabled = sk; spSkinLouvN.enabled = sk and bSkinFac == 6; spSkinDepth.enabled = sk and (bSkinFac == 6 or bSkinFac == 8); spSkinSub.enabled = sk; spSkinRes.enabled = sk; spSkinFinE.enabled = sk and (bSkinFac == 3 or bSkinFac == 5 or bSkinFac == 7 or bSkinFac == 9 or bSkinFac == 10); spSkinFlare.enabled = sk; spSkinCap.enabled = sk
			ddDecKind.enabled = bStyle == 1 and bSub == 3
			-- shown only for Modern > Deconstructivist (an option that does not apply is hidden, not just greyed)
			ddDecKind.visible = ddDecKind.enabled
			ddDecKind.selection = bDecType
			spDecRot.enabled = bStyle == 1 and bSub == 3 and (bDecType == 1 or bRMove); spDecShift.enabled = spDecRot.enabled
			try (rRad.open = ddDecKind.enabled and bDecType == 2) catch ()
			chkMix.enabled = bStyle == 1 and (bSub == 2 or bSub == 3)
		)
		on rStyle open do (lastType = bType; sync())
		-- a typed turn / slide is used at once: the intensity goes to Custom (the levels use their own values)
		on spDecRot changed v do (if bDecLevel != 1 then bDecLevel = 1)
		on spDecShift changed v do (if bDecLevel != 1 then bDecLevel = 1)
		on chkSkin changed st do sync()
		on chkMix2 changed st do sync()
		on ddShellType selected i do (spShellN.enabled = i == 3 or i == 9; spShellAmp.enabled = i == 2 or i >= 4; spShellWaves.enabled = spShellAmp.enabled; spShellOver.enabled = i != 1 and i != 3)
		on ddMixBy selected i do sync()
		on ddFloatSlab selected i do (spFloatOut.enabled = i > 1; chkFloatRail.enabled = i > 1)
		on chkFacet changed st do (spFacetD.enabled = st; spFacetSz.enabled = st; spFacetGlass.enabled = st; ddFacetSides.enabled = st; spFacetFrom.enabled = st)
		on ddSub2 selected i do sync()
		on ddStyle2 selected i do
		(
			-- the main style cannot be the second one: the next style is taken instead
			if i == bStyle then bStyle2 = (mod i 13) + 1
			bSub2 = 1
			sync()
		)
		on btnGen pressed do (bGenDone = true; lGen.text = "")
		on ddType selected i do
		(
			local keepV = if bApplyMode == 2 then applyChanged() else #()
			local massV = #(), q
			if bStartReady then
			(
				-- start from the ready building of this type
				applyReady bStyle bSub i (readyPreset i)
				lastType = i
			)
			else
			(
				-- the mass stays only when it is the user's own: a picked outline, or sizes / floors changed by hand
				local chg = applyChanged(), cn = for q in chg collect (toLower (q[1] as string))
				for q in (massNames()) where bShape == 9 or (findItem cn (toLower (q as string))) > 0 do append massV #(q, getProperty this q)
				if bApplyMode == 1 then applyReset()
				typeLeave lastType
				-- the style first, then the identity of the type (it wins)
				keepStyle()
				typeSet i
				lastType = i
				applyRestore massV
			)
			if bApplyMode == 2 then applyRestore keepV
			applySnap()
			sync()
			if floorsUI != undefined then (floorsUI.fillList(); floorsUI.refresh())
		)
		on chkOrgPlan changed st do sync()
		on ddSkinFac selected i do sync()
		on spOrgVW changed v do sync()
		on ddDecKind selected i do
		(
			bDecType = i
			-- radical: a glass ground floor under the bodies, a plain door (the overhang of the form is the canopy)
			if i == 2 and bType != 7 then (bGround = 1; bEnt = 1)
			sync()
			try (rRad.sync()) catch ()
		)
		on btnStyRules pressed do
		(
			local r, n = 0
			for r in (styleIssues()) do (try (setProperty this (r[2] as name) r[3]; n += 1) catch ())
			bRev += 1
			if n == 0 then messageBox "The building already keeps the rules of its style." title:"ITQ Building"
		)
		on ddSub selected i do
		(
			local keepV = if bApplyMode == 2 then applyChanged() else #(), chg = applyChanged()
			subLook i
			typeKeep chg
			if bApplyMode == 2 then applyRestore keepV
			applySnap()
			sync()
			try (rRad.sync()) catch ()
			if floorsUI != undefined then (floorsUI.fillList(); floorsUI.refresh())
		)
		on btnToSite pressed do (if ITQ_SiteOpen != undefined then ITQ_SiteOpen nd:((refs.dependentNodes this)[1]))
		on btnToInt pressed do (if ITQ_BuildingInteriorOpen != undefined then ITQ_BuildingInteriorOpen nd:((refs.dependentNodes this)[1]))
		on btnToExt pressed do (if ITQ_ExtrasOpen != undefined then ITQ_ExtrasOpen nd:((refs.dependentNodes this)[1]))
		on btnMat pressed do
		(
			local mt = ITQ_BuildingMaterial lightCol:bLightCol lightMult:bLightMult screenPat:bScreenPat style:bStyle sub:bSub screenScale:bScreenScale
			for o in selection where classOf o == ITQ_Building do o.material = mt
			try (meditMaterials[activeMeditSlot] = mt) catch ()
		)
		on btnMatUsed pressed do
		(
			-- read the material IDs that the building uses at this moment
			local ids = #{}, msh, i, lst, mt, cnt = 0
			for o in selection where classOf o == ITQ_Building do
			(
				msh = o.mesh
				for i = 1 to (getNumFaces msh) do ids[getFaceMatID msh i] = true
			)
			lst = #()
			for i in ids do if i >= 1 and i <= 16 then append lst i
			if lst.count == 0 then messageBox "Select an ITQ Building first." title:"ITQ Building"
			else
			(
				mt = ITQ_BuildingMaterial ids:lst lightCol:bLightCol lightMult:bLightMult screenPat:bScreenPat style:bStyle sub:bSub screenScale:bScreenScale
				for o in selection where classOf o == ITQ_Building do (o.material = mt; cnt += 1)
				try (meditMaterials[activeMeditSlot] = mt) catch ()
				messageBox ("Multi/Sub-Object with " + (lst.count as string) + " materials assigned to " + (cnt as string) + " building(s).\nIt is also in the active Material Editor slot.") title:"ITQ Building"
			)
		)
		on ddStyle selected i do
		(
			local keepV = if bApplyMode == 2 then applyChanged() else #(), chg = applyChanged()
			bSub = 1
			if bStartReady then applyReady i 1 bType (readyPreset bType) else (styleLook i; typeKeep chg)
			if bApplyMode == 2 then applyRestore keepV
			applySnap()
			sync()
			try (rRad.sync()) catch ()
			if floorsUI != undefined then (floorsUI.fillList(); floorsUI.refresh())
		)

	)
	rollout rPlan "Plan & Floors"
	(
		fn shapeFilt o = superClassOf o == Shape
		dropdownlist ddShape "Plan shape:" items:#("Rectangle", "L shape", "U shape", "T shape", "H shape", "Courtyard (O)", "Circle / oval", "Triangle", "From closed spline", "Custom (from scatter)", "Octagon", "Free composition (a new one every idea)")
		pickbutton pbSpline "Pick closed spline" width:150 filter:shapeFilt tooltip:"One closed spline = outline; two closed splines in one shape (one inside the other) = outline + courtyard"
		label lSpl "" align:#left
		spinner spSplSeg "Curve division (m):" type:#float range:[0.3,50,3.6] fieldwidth:52
		button btnSplUpd "Update from spline" width:150
		spinner spBW "Width (m):" type:#float range:[2,1000,24] fieldwidth:52
		spinner spBD "Depth (m):" type:#float range:[2,1000,16] fieldwidth:52
		spinner spWing "Wing / court width:" type:#float range:[1,200,7] fieldwidth:52 tooltip:"Width of the wings (L, U, T, H) or the ring around the courtyard"
		checkbox chkMirX "Mirror left / right" tooltip:"Flips the plan left to right: an L gets its wing on the other side; entrance, facades and every part follow"
		checkbox chkMirY "Mirror front / back" tooltip:"Flips the plan front to back"
		spinner spSegs "Circle sides:" type:#integer range:[8,96,32] fieldwidth:52
		spinner spFreeSeed "Composition idea:" type:#integer range:[1,99999,1] fieldwidth:52 tooltip:"Free composition: every number is another building made from a spine, a podium, wings, a cantilever and a set-back crown, by the style, the type, the site and the floors"
		button btnFreeNext "Next composition" width:150
		group "Free composition: your choices (Auto = by the idea)"
		(
			dropdownlist ddFcParti "Idea of the plan:" items:#("Auto", "Bar", "L", "U", "T", "H", "Courtyard ring", "Tower on a podium", "Terraced (steps back)", "Staggered bars")
			dropdownlist ddFcSym "Symmetry:" items:#("Auto (by the style)", "Symmetric", "Free")
			dropdownlist ddFcPod "Podium:" items:#("Auto", "None", "One floor", "Two floors")
			dropdownlist ddFcCrown "Set-back crown:" items:#("Auto", "None", "1 floor", "2 floors", "3 floors")
			dropdownlist ddFcCant "Cantilever:" items:#("Auto (modern styles)", "None", "Yes")
			spinner spFcCantD "Cantilever depth (m):" type:#float range:[0.5,8,3] fieldwidth:40
			spinner spFcWingH "Wings height (% floors, 0 = auto):" type:#float range:[0,100,0] fieldwidth:40
			spinner spFcMinW "Narrowest part (m):" type:#float range:[4,20,6.5] fieldwidth:40
		)
		group "Draw it yourself (splines in the scene)"
		(
			button btnPlAdd "Floor plans: add selected splines" width:170 tooltip:"Each closed spline is the plan from the floor at its height up to the next one (put a spline at the height of the floor it starts)"
			button btnPlClr "Clear the plans" width:170
			pickbutton pbSec "Your mass: pick any object" width:170 tooltip:"Any closed object you model (any shape: curved, leaning, twisted, carved): it is cut at every floor and becomes the building in the style you choose"
			button btnSecClr "Clear the mass" width:170
			pickbutton pbElF "Front elevation: pick spline" width:170 tooltip:"A closed spline drawn in the Front view where the building stands: the outline of the building from the street"
			pickbutton pbElS "Side elevation: pick spline" width:170 tooltip:"A closed spline drawn in the Left view: the outline from the side"
			button btnElClr "Clear the elevations" width:170
			pickbutton pbOpF "Front openings: pick spline" width:170 tooltip:"Closed shapes drawn in the Front view on the elevation: each is a window / opening of the front facades, built as it is (floors 2 and up)"
			pickbutton pbOpS "Side openings: pick spline" width:170 tooltip:"The same in the Left view, for the side facades"
			button btnOpClr "Clear the openings" width:170
			checkbox chkElPlan "Plan from the elevations (no plan drawn)" checked:true
			checkbox chkElFl "Floors from the height of the elevation" checked:true
			label lDraw "" align:#left
		)
		group "Building study (exact parts from photos)"
		(
			label lStudy "" align:#left
			edittext etStudy "" height:110 width:165 tooltip:"The parts of the study, one a line (kind | key=value ...): every part is built exactly at its size and place; the style only dresses it"
			button btnStClr "Clear the study" width:170
		)
		group "Special elements (every style)"
		(
			dropdownlist ddSpCan "Entrance canopy:" items:#("None", "Flat cantilever", "Curved shell", "Glass on steel arms")
			spinner spSpCanW "Canopy width (m):" type:#float range:[2,40,8] fieldwidth:40
			spinner spSpCanD "Canopy depth (m):" type:#float range:[1,15,3.5] fieldwidth:40
			dropdownlist ddSpExo "Exoskeleton:" items:#("None", "Diagrid", "Vertical fins", "Frame grid")
			spinner spSpExoS "Exoskeleton bay (m):" type:#float range:[1.5,15,4] fieldwidth:40
			spinner spSpExoO "Off the facade (m):" type:#float range:[0.1,3,0.6] fieldwidth:40
			checkbox chkSpRamp "Spiral ramp (outside)"
			spinner spSpRampR "Ramp radius (m):" type:#float range:[4,20,7] fieldwidth:40
			dropdownlist ddSpRampAt "Ramp at:" items:#("Front-right", "Front-left", "Back-right", "Back-left")
			dropdownlist ddSpShell "Roof shell:" items:#("None", "Barrel vault", "Wave", "Low vault")
		)
		spinner spBasement "Basement levels:" type:#integer range:[0,6,0] fieldwidth:52
		spinner spBasementH "h:" type:#float range:[2.4,6,3.2] fieldwidth:40
		label lbx_spCourtD "Court corridor (0=auto):" align:#left
		spinner spCourtD "" type:#float range:[0,6,0] fieldwidth:52 tooltip:"Open corridor around the courtyard on every floor: the rooms step back by this width and a handrail runs along the court. 0 = auto (1.5 m, 2 m in deep wings)" align:#right
		group "The courtyard"
		(
			dropdownlist ddCrtTop "Opening in the roof:" items:#("Open", "Closed (roof slab)", "Glass skylight", "Metal louvers", "Wooden slats", "Round metal tubes", "Wooden pergola grid") tooltip:"What covers the courtyard at the roof (every style; Radical follows a tilted roof)"
			dropdownlist ddCrtDir "Slats run:" items:#("Along the long side", "Across") tooltip:"Louvers, slats and tubes"
			spinner spCrtSp "Slat spacing (m):" type:#float range:[0.15,3,0.6] fieldwidth:40
			dropdownlist ddCrtE "Floors on the court (Radical):" items:#("Auto (by the opening)", "Open atrium: a 1 m rail only", "Gallery: 1 m rail, glass set back", "Glass walls on the edge") tooltip:"Every floor looks onto the court over a handrail 1.0 m high. Auto: an atrium under a slab / glass cover, a gallery (the glass of the rooms set back by the court corridor) under an open or slatted roof"
			checkbox chkCrtCol "Corner columns up to the roof (Radical)" checked:true tooltip:"A column in every corner of the court, its top cut to the slope of the roof it carries"
			dropdownlist ddCrtCS "Column section:" items:#("Square", "Round")
			spinner spCrtCD "Column size (m):" type:#float range:[0.2,1.5,0.45] fieldwidth:40
		)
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
			label lbx_spStepE "Terrace every (floors):" align:#left
			spinner spStepE "" type:#integer range:[0,50,0] fieldwidth:52 tooltip:"The front steps back every N floors; the terraces use the balcony railing and balcony doors" align:#right
			spinner spStepD "Terrace depth (m):" type:#float range:[0.2,20,2.5] fieldwidth:52
			spinner spTaper "Top size %:" type:#float range:[20,150,100] fieldwidth:52
			spinner spTwist "Twist (deg):" type:#float range:[-360,360,0] fieldwidth:52
			checkbox chkPent "Penthouse (set back top)"
			spinner spPent "Penthouse size %:" type:#float range:[30,95,75] fieldwidth:52
		)
		group "Masses"
		(
			dropdownlist ddMassMode "Masses:" items:#("One mass", "Split in two (gap)", "Staggered blocks", "Free blocks (turned)") tooltip:"The plan is cut into separate blocks, each with its own floors, facades and roof"
			spinner spMassN "Blocks:" type:#integer range:[2,6,3] fieldwidth:52
			spinner spMassGap "Gap between (m):" type:#float range:[0,40,6] fieldwidth:52
			label lbx_spMassH2 "Second mass floors %:" align:#left
			spinner spMassH2 "" type:#float range:[10,200,60] fieldwidth:52 align:#right
			spinner spMassVar "Height variation %:" type:#float range:[0,90,40] fieldwidth:52
			spinner spMassStag "Side offset (m):" type:#float range:[0,40,3] fieldwidth:52
			spinner spMassCross "Block depth %:" type:#float range:[20,100,85] fieldwidth:52
			spinner spMassRot "Turn +/- (deg):" type:#float range:[0,45,12] fieldwidth:52
			label lbx_spMassBridge "Bridge every (floors):" align:#left
			spinner spMassBridge "" type:#integer range:[0,50,0] fieldwidth:52 tooltip:"Glass bridges across the gap (split / staggered); 0 = none" align:#right
		)
		fn sync =
		(
			lSpl.text = if bSpline != undefined and (isValidNode bSpline) then ("Spline: " + bSpline.name) else "No spline picked"
			spSplSeg.enabled = bShape == 9; btnSplUpd.enabled = bShape == 9
			spBW.enabled = bShape < 9 or bShape == 11; spBD.enabled = spBW.enabled
			spWing.enabled = bShape >= 2 and bShape <= 6
			spSegs.enabled = bShape == 7
			spFreeSeed.enabled = bShape == 12
			spTW.enabled = bPodium > 0; spTD.enabled = bPodium > 0; spTP.enabled = bPodium > 0; ddTShape.enabled = bPodium > 0
			spStepD.enabled = bStepEvery > 0
			spPent.enabled = bPent
			spMassN.enabled = bMassMode >= 3; spMassGap.enabled = bMassMode > 1; spMassH2.enabled = bMassMode == 2
			spMassVar.enabled = bMassMode >= 3; spMassStag.enabled = bMassMode >= 3; spMassCross.enabled = bMassMode >= 3
			spMassRot.enabled = bMassMode == 4; spMassBridge.enabled = bMassMode == 2 or bMassMode == 3
		)
		fn studyLbl = (local n = 0, ln; for ln in (filterString bStudy "\n\r") where (trimLeft ln) != "" and (trimLeft ln)[1] != "#" do n += 1; lStudy.text = if n == 0 then "No study (the building follows the settings)" else (n as string) + " exact part(s) from a study")
		on rPlan open do (sync(); studyLbl())
		on ddShape selected i do sync()
		on btnFreeNext pressed do (bFreeSeed = bFreeSeed + 1; if bShape != 12 then bShape = 12)
		fn drawLbl = (lDraw.text = (if bSecNode != undefined then "mass + " else "") + (bPlanNodes.count as string) + " plans, elevations: " + (if bElevF != undefined then "front " else "") + (if bElevS != undefined then "side" else ""))
		-- the building follows your drawings: moving / editing one rebuilds it
		fn drawWatch =
		(
			local o, all = #()
			deleteAllChangeHandlers id:#ITQBuildingDraw
			for o in bPlanNodes do if o != undefined and (isValidNode o) then append all o
			if bElevF != undefined and (isValidNode bElevF) then append all bElevF
			if bElevS != undefined and (isValidNode bElevS) then append all bElevS
			if bSecNode != undefined and (isValidNode bSecNode) then append all bSecNode
			if bOpenF != undefined and (isValidNode bOpenF) then append all bOpenF
			if bOpenS != undefined and (isValidNode bOpenS) then append all bOpenS
			for o in all do
			(
				when transform o changes id:#ITQBuildingDraw handleAt:#redrawViews do (for b in objects where classOf b == ITQ_Building do b.bRev += 1)
				when geometry o changes id:#ITQBuildingDraw handleAt:#redrawViews do (for b in objects where classOf b == ITQ_Building do b.bRev += 1)
			)
			drawLbl()
		)
		on btnPlAdd pressed do
		(
			local o
			for o in selection do if superClassOf o == Shape and (findItem bPlanNodes o) == 0 then append bPlanNodes o
			drawWatch(); bRev += 1
		)
		on btnPlClr pressed do (bPlanNodes = #(); drawWatch(); bRev += 1)
		on btnStClr pressed do (bStudy = ""; studyLbl(); bRev += 1)
		on etStudy changed t do studyLbl()
		on pbSec picked o do (if superClassOf o == GeometryClass and classOf o != ITQ_Building then (bSecNode = o; drawWatch(); bRev += 1))
		on btnSecClr pressed do (bSecNode = undefined; drawWatch(); bRev += 1)
		on pbElF picked o do (if superClassOf o == Shape then (bElevF = o; drawWatch(); bRev += 1))
		on pbElS picked o do (if superClassOf o == Shape then (bElevS = o; drawWatch(); bRev += 1))
		on pbOpF picked o do (if superClassOf o == Shape then (bOpenF = o; drawWatch(); bRev += 1))
		on pbOpS picked o do (if superClassOf o == Shape then (bOpenS = o; drawWatch(); bRev += 1))
		on btnOpClr pressed do (bOpenF = undefined; bOpenS = undefined; drawWatch(); bRev += 1)
		on btnElClr pressed do (bElevF = undefined; bElevS = undefined; drawWatch(); bRev += 1)
		on pbSpline picked obj do
		(
			local nds = refs.dependentNodes this
			bSpline = obj; bShape = 9
			-- the building takes the spline position so the outline matches exactly
			for nd in nds do nd.transform = obj.transform
			deleteAllChangeHandlers id:#ITQBuildingSpline
			when geometry obj changes id:#ITQBuildingSpline handleAt:#redrawViews sp do
			(
				for o in objects where classOf o == ITQ_Building and o.bSpline == sp do o.bRev += 1
			)
			sync()
		)
		on btnSplUpd pressed do (bRev += 1)
		on spPodium changed v do sync()
		on spFloors changed v do (if floorsUI != undefined then floorsUI.fillList())
		on spStepE changed v do sync()
		on chkPent changed s do sync()
		on ddMassMode selected i do sync()
	)
	rollout rPat "Pattern skin & screen"
	(
		dropdownlist ddPatPre "Ready patterns:" items:#("(choose to fill the settings)", "Glass grid", "Solid + glass checker", "Perforated gradient", "Random pixels", "Kinetic panels", "Brick screen", "Diamond lattice", "Triangles", "Jittered cells")
		group "1. Division"
		(
			dropdownlist ddPatGrid "Grid:" items:#("Rectangles", "Brick (offset rows)", "Diamonds", "Triangles", "Jittered (free)")
			spinner spPatW "Cell width (m):" type:#float range:[0.3,20,1.5] fieldwidth:40
			spinner spPatRows "Rows per floor:" type:#integer range:[1,12,2] fieldwidth:40
		)
		group "2. Fill rule"
		(
			dropdownlist ddPatFill "Fill:" items:#("All open (frames only)", "Checker", "Random", "Gradient (bottom to top)", "Vertical stripes", "Horizontal stripes", "Black & white picture")
			spinner spPatRatio "Solid cells (%):" type:#float range:[0,100,50] fieldwidth:40
			label lbx_spPatG0 "Opening bottom / dark (%):" align:#left
			spinner spPatG0 "" type:#float range:[0,100,20] fieldwidth:40 align:#right
			label lbx_spPatG1 "Opening top / light (%):" align:#left
			spinner spPatG1 "" type:#float range:[0,100,80] fieldwidth:40 align:#right
			dropdownlist ddPatShape "Opening shape:" items:#("Rectangle", "Circle", "Diamond", "Picked spline (tile)")
			pickbutton pbPatTile "Pick tile spline" width:150 autoDisplay:true
		)
		group "3. Black & white picture"
		(
			button btnPatImg "Choose picture..." width:150
			label lPatImg "No picture" align:#left
			dropdownlist ddPatImgUse "Picture drives:" items:#("Openings", "Standing out / turning", "Both")
			spinner spPatDepth "Stand out max (m):" type:#float range:[0,3,0] fieldwidth:40
			label lbx_spPatKin "Turn max (deg, kinetic):" align:#left
			spinner spPatKin "" type:#float range:[-90,90,0] fieldwidth:40 align:#right
		)
		group "4. Materials"
		(
			dropdownlist ddPatMatF "Frame bars:" items:#("Wall", "Metal", "Wood", "Accent")
			spinner spPatFrame "Bar size (m):" type:#float range:[0,0.3,0.04] fieldwidth:40
			dropdownlist ddPatMatS "Panels:" items:#("Wall", "Metal", "Wood", "Accent", "Screen pattern (ID 16)")
			checkbox chkPatGlass "Glass behind the openings"
			label lbx_chkPatGlass "(skin)" align:#left offset:[18,-4]
		)
		group "Screen"
		(
			dropdownlist ddScreenGeo "Screen made as:" items:#("Material (picture map)", "Real geometry (this pattern)")
			spinner spScreenTo "To floor (0 = top):" type:#integer range:[0,200,0] fieldwidth:40
		)
		group "Drawn section (any style)"
		(
			pickbutton pbProf "Pick section spline" width:150 autoDisplay:true tooltip:"A spline drawn in the Front view: X = half width, Y = height. The building follows its outline up the height"
			button btnProfClr "Clear section" width:150
		)
		label lPat1 "Skin: Style > Skin facade > Pattern system." align:#left
		label lPat2 "Screen: tick it, then Real geometry." align:#left
		fn showImg = lPatImg.text = if bPatImg == "" then "No picture" else (filenameFromPath bPatImg)
		on rPat open do showImg()
		on pbPatTile picked o do (bPatTile = o; bPatShape = 4)
		on pbProf picked o do bProfNode = o
		on btnProfClr pressed do (bProfNode = undefined; redrawViews())
		on btnPatImg pressed do
		(
			local f = getOpenFileName caption:"Black & white picture" types:"Pictures|*.png;*.jpg;*.jpeg;*.bmp;*.tif;*.tga|All|*.*"
			if f != undefined then (bPatImg = f; bPatFill = 7; showImg())
		)
		on ddPatPre selected i do if i > 1 then undo "ITQ pattern" on
		(
			case i of
			(
				2: (bPatGrid = 1; bPatFill = 1; bPatW = 1.5; bPatRows = 1; bPatDepth = 0.0; bPatKin = 0.0; bPatFrame = 0.05; bPatMatF = 2)
				3: (bPatGrid = 1; bPatFill = 2; bPatG1 = 100.0; bPatDepth = 0.0; bPatKin = 0.0)
				4: (bPatGrid = 1; bPatFill = 4; bPatG0 = 10.0; bPatG1 = 85.0; bPatShape = 2; bPatW = 0.8; bPatRows = 4; bPatMatS = 2)
				5: (bPatGrid = 1; bPatFill = 3; bPatRatio = 45.0; bPatG1 = 100.0; bPatW = 1.0; bPatRows = 3)
				6: (bPatGrid = 1; bPatFill = 4; bPatG0 = 30.0; bPatG1 = 90.0; bPatKin = 45.0; bPatDepth = 0.4; bPatW = 0.9; bPatRows = 1; bPatMatS = 2)
				7: (bPatGrid = 2; bPatFill = 3; bPatRatio = 30.0; bPatG1 = 60.0; bPatShape = 1; bPatW = 1.2; bPatRows = 6; bPatMatS = 1)
				8: (bPatGrid = 3; bPatFill = 1; bPatW = 2.0; bPatRows = 2; bPatFrame = 0.07; bPatMatF = 2)
				9: (bPatGrid = 4; bPatFill = 2; bPatG1 = 100.0; bPatW = 2.0; bPatRows = 2)
				10: (bPatGrid = 5; bPatFill = 3; bPatRatio = 40.0; bPatG1 = 70.0; bPatW = 1.6; bPatRows = 2)
			)
			-- the pattern shows at once: on the skin (organic) when the skin is on, else as a real-geometry screen
			if ((bStyle == 1 and bSub == 2) or bStyle == 9) and bSkin then
			(
				bSkinFac = 11
				lPat1.text = "Shown on the skin (Pattern system)."
			)
			else
			(
				bScreen = true; bScreenGeo = 2
				lPat1.text = "Shown as a screen (Real geometry)."
			)
			lPat2.text = "Screen sides / floors: first rollout."
			ddPatPre.selection = 1
		)
	)
	rollout rXform "Form transforms (range, curve)"
	(
		group "Twist (angle in Plan & Floors)"
		(
			spinner spTwF0 "From floor:" type:#integer range:[1,200,1] fieldwidth:40
			spinner spTwF1 "To (0=top):" type:#integer range:[0,200,0] fieldwidth:40
			dropdownlist ddTwCurve "Curve:" items:#("Even", "Slow start", "Slow end", "S-curve") width:120
			dropdownlist ddTwAfter "After:" items:#("Holds", "Back at once", "Back smoothly", "Turns back") width:120
		)
		group "Taper (top size in Plan & Floors)"
		(
			spinner spTpF0 "From floor:" type:#integer range:[1,200,1] fieldwidth:40
			spinner spTpF1 "To (0=top):" type:#integer range:[0,200,0] fieldwidth:40
			dropdownlist ddTpCurve "Curve:" items:#("Even", "Slow start", "Slow end", "S-curve") width:120
			dropdownlist ddTpAfter "After:" items:#("Holds", "Back at once", "Back smoothly", "Turns back") width:120
		)
		group "Lean (slabs and roof stay level)"
		(
			spinner spLean "Angle (deg):" type:#float range:[-30,30,0] fieldwidth:40
			spinner spLeanDir "Direction:" type:#float range:[0,360,90] fieldwidth:40 tooltip:"0 = right, 90 = back, 180 = left, 270 = front"
			spinner spLnF0 "From floor:" type:#integer range:[1,200,1] fieldwidth:40
			spinner spLnF1 "To (0=top):" type:#integer range:[0,200,0] fieldwidth:40
			dropdownlist ddLnCurve "Curve:" items:#("Even", "Slow start", "Slow end", "S-curve") width:120
			dropdownlist ddLnAfter "After:" items:#("Holds", "Back at once", "Back smoothly", "Turns back") width:120
		)
		group "Deconstructivist rules"
		(
			spinner spDecMax "Max overhang (m):" type:#float range:[0,20,3] fieldwidth:40 tooltip:"Intensity Custom only: how far a block may stand out of the floor below; 0 = no limit. The other levels use a share of the depth"
			dropdownlist ddDecPivot "Turns on:" items:#("Its middle", "One corner (all floors)", "A corner per floor") tooltip:"On a corner the floors stay standing on the floor below (no slide)"
			label lDec1 "Used by the Deconstructivist style." align:#left
		)
		-- the limit is the Custom intensity's: typing it switches to Custom so it is used at once
		on spDecMax changed v do (if bDecLevel != 1 then bDecLevel = 1)
	)
	rollout rRad "Deconstructivist - radical"
	(
		label lRad0 "" align:#left
		label lRad1 "" align:#left
		checkbox chkRMove "Floors turn / slide too" tooltip:"Radical keeps the floors level; tick to add the Modern turn / slide (first rollout)"
		group "The form"
		(
			dropdownlist ddRConcept "Concept:" items:#("Auto (by building type)", "Turned bars (cantilevers)", "Leaning pair (glass slot)", "Folded faces (roof into a wall)", "Stacked blocks (turned)", "Tower (podium, blocks, blade)", "Long bars over a glass base", "Radial (wings round a core)", "Organic (a fan of bars on a curve)", "Free (a new composition every idea)") tooltip:"The building is composed of sculpted masses first; floors, facades, terraces and the entrance are derived from them"
			spinner spRBlocks "Bodies (0 = auto):" type:#integer range:[0,3,0] fieldwidth:40 tooltip:"How many bars / blocks above the base (turned bars, stacked blocks, tower, long bars)"
			dropdownlist ddRInt "Angles:" items:#("Clear (12 deg)", "Strong (18 deg)", "Extreme (26 deg)") tooltip:"One family of angles for every lean, turn and tilt (never under 12 deg)"
			dropdownlist ddRRoof "Roof:" items:#("By the concept", "Flat (roof items, domes)", "Tilted with the form")
			spinner spRSeed "Idea (variant):" type:#integer range:[1,9999,1] fieldwidth:40
			button btnRNext "Next idea" width:150
		)
		group "Faces"
		(
			spinner spRSolid "Solid faces (%):" type:#float range:[0,100,45] fieldwidth:40 tooltip:"How much of the form is solid; the rest is glass"
			checkbox chkRSlots "Slots of glass in the solid faces" checked:true
			dropdownlist ddRPat "Pattern of the solid faces:" items:#("Vertical strips", "Horizontal bands", "Perforated (punched squares)", "Displaced panels (relief)", "Diagonal cuts") tooltip:"How the solid skin is divided; the slots / bands of glass follow the Slots tick"
			spinner spRDisp "Relief depth (m):" type:#float range:[0.02,1.0,0.2] fieldwidth:40 tooltip:"Displaced panels: how far the panels step out of the face"
			dropdownlist ddRMat "Solid material:" items:#("Concrete (walls)", "Dark metal", "Accent", "Wood", "Stone", "White stone")
			checkbox chkRLed "Light lines on the creases" checked:true
		)
		group "Supports under the overhangs"
		(
			checkbox chkRStr "Supports (where a body stands out)" checked:false tooltip:"A body standing out more than half beyond what carries it gets supports; off: none (Notes still say it needs an engineering check)"
			dropdownlist ddRStrT "Type:" items:#("Inclined column", "V pair (two struts)", "Vertical column", "Leaning blade wall") tooltip:"How the overhang is carried"
			dropdownlist ddRStrS "Section:" items:#("Square", "Round", "Flat fin") tooltip:"The section of the columns / struts (the blade wall is always flat)"
			spinner spRStrD "Size (m):" type:#float range:[0.12,1.5,0.35] fieldwidth:40 tooltip:"The section size of a column / strut (the blade wall: its thickness)"
			spinner spRStrO "Out from the corner (m):" type:#float range:[0,8,2] fieldwidth:40 tooltip:"How far out the foot stands from the corner it carries (inclined, V pair, blade)"
		)
		checkbox chkRBlade "Blade walls / gates (thin leaning walls)" checked:false tooltip:"Off: the composition stands on its bodies only. On: the concepts may add a leaning blade wall or the mosque gate"
		group "Your own masses"
		(
			checkbox chkRMan "Build from my masses" tooltip:"Boxes / prisms you placed become the bodies (lean, slide, tilt them as you like). Name: glass = a glass skin, blade = a thin wall, body = no floors inside"
			button btnRMAdd "Add selected objects" width:150
			button btnRMClr "Clear the list" width:150
			button btnRMHide "Hide / show my masses" width:150
			label lRMn "" align:#left
		)
		label lRad2 "The form comes first (from your plan);" align:#left
		label lRad3 "floors, faces, terraces and the entrance" align:#left
		label lRad4 "come from it. What was built: Notes." align:#left
		fn sync =
		(
			local on2 = bStyle == 1 and bSub == 3, rad = on2 and bDecType == 2
			lRad0.text = if rad then "Radical is on." else if on2 then "Choose Radical under Sub-style" else "Style Modern > Deconstructivist"
			lRad1.text = if rad then "" else "(first rollout); these settings wait."
		)
		fn manLbl = (lRMn.text = (bRNodes.count as string) + " objects in the list")
		on rRad open do (sync(); manLbl())
		on btnRNext pressed do bRSeed = bRSeed + 1
		on btnRMAdd pressed do
		(
			local o, sel = #(), bn = (refs.dependentNodes this)[1]
			for o in selection do if superClassOf o == GeometryClass and classOf o != ITQ_Building and (findItem bRNodes o) == 0 then append sel o
			for o in sel do append bRNodes o
			bRManual = true
			-- the building follows its masses: moving / editing one rebuilds it
			deleteAllChangeHandlers id:#ITQBuildingMasses
			for o in bRNodes do if o != undefined and (isValidNode o) then
			(
				when transform o changes id:#ITQBuildingMasses handleAt:#redrawViews do (for b in objects where classOf b == ITQ_Building and b.bRManual do b.bRev += 1)
				when geometry o changes id:#ITQBuildingMasses handleAt:#redrawViews do (for b in objects where classOf b == ITQ_Building and b.bRManual do b.bRev += 1)
			)
			bRev += 1
			manLbl()
		)
		on btnRMClr pressed do (bRNodes = #(); bRManual = false; deleteAllChangeHandlers id:#ITQBuildingMasses; bRev += 1; manLbl())
		on btnRMHide pressed do (local o, hd = true; for o in bRNodes do if o != undefined and (isValidNode o) and o.isHidden then hd = false; for o in bRNodes do if o != undefined and (isValidNode o) then o.isHidden = hd)
	)
	rollout rFloors "Floors - facade, balconies, shading"
	(
		local edF = 0
		dropdownlist ddEdit "Edit:" items:#("All floors (building)") tooltip:"All floors = the building values. Pick one floor to give it its own values; the rest keep the building values"
		label lOv1 "" align:#left
		label lOv2 "" align:#left
		label lbx_spFloorH "This floor height (m):" align:#left
		spinner spFloorH "" type:#float range:[2,20,3.3] fieldwidth:46 align:#right
		label lbx_spFdx "Shift left/right (m):" align:#left
		spinner spFdx "" type:#float range:[-50,50,0] fieldwidth:46 tooltip:"Moves this floor: stacked and shifted boxes, cantilevers" align:#right
		label lbx_spFdy "Shift front/back (m):" align:#left
		spinner spFdy "" type:#float range:[-50,50,0] fieldwidth:46 align:#right
		spinner spFsc "Size %:" type:#float range:[30,200,100] fieldwidth:46
		button btnReset "Reset this floor to building" width:180
		spinner spCpFrom "Copy to floor:" type:#integer range:[0,150,1] fieldwidth:34 tooltip:"Floor numbers: 0 = ground floor"
		spinner spCpTo "to:" type:#integer range:[0,150,1] fieldwidth:34
		button btnCopy "Copy this floor to that range" width:180
		group "Facade"
		(
			dropdownlist ddFacade "Facade type:" items:#("Punched windows", "Ribbon windows", "Curtain wall", "Vertical slits", "Checker windows", "Random windows", "Solid", "Arched windows", "Floor-to-ceiling windows", "French windows (tall, classic)")
			spinner spBay "Bay / module (m):" type:#float range:[0.8,20,3.6] fieldwidth:52
			spinner spWinW "Window width %:" type:#float range:[10,95,55] fieldwidth:52
			spinner spWinH "Window height:" type:#float range:[0.4,6,1.8] fieldwidth:52
			spinner spSill "Sill height:" type:#float range:[0,3,0.9] fieldwidth:52
			spinner spSlitW "Slit width:" type:#float range:[0.15,3,0.7] fieldwidth:52
			spinner spReveal "Glass recess:" type:#float range:[0.01,1,0.15] fieldwidth:52
			spinner spBand "Slab bands out:" type:#float range:[0,3,0] fieldwidth:52
			spinner spFrames "Window frames out:" type:#float range:[0,1,0] fieldwidth:52
			checkbox chkTransom "Curtain wall transom"
			dropdownlist ddComp "Facade composition:" items:#("Symmetric (centred)", "Golden section (mirrored)", "Paired openings", "Asymmetric rhythm (3:5)")
			dropdownlist ddWinSplit "Window leaves:" items:#("Single pane", "Two leaves", "Two leaves + top light")
		)
		group "French windows"
		(
			label lbx_spFrH "Height % of the floor:" align:#left
			spinner spFrH "" type:#float range:[50,95,85] fieldwidth:46 align:#right
			dropdownlist ddFrHead "Head:" items:#("Square", "Round (half circle)", "Segmental (flat arch)")
			dropdownlist ddFrCrown "Crown over the window:" items:#("None", "Cornice", "Triangular pediment", "Keystone only")
			checkbox chkFrBars "Glazing bars (small panes)"
			checkbox chkFrJul "Juliet balcony (low railing)"
			checkbox chkFrShut "Wooden shutters"
		)
		group "Balconies & doors"
		(
			dropdownlist ddBal "Balconies:" items:#("None", "Per bay", "Continuous", "Every 2nd floor", "Checker")
			dropdownlist ddBalS "Balcony facades:" items:#("All facades", "Front only", "Front + back", "Left + right", "All except front")
			spinner spBalD "Balcony depth:" type:#float range:[0.3,6,1.5] fieldwidth:52
			dropdownlist ddRail "Railing (balconies):" items:#("Glass", "Solid", "Metal bars", "Balusters (classic)")
			checkbox chkBalDoors "Doors to balconies /" checked:true
			label lbx_chkBalDoors "terraces" align:#left offset:[18,-4]
			dropdownlist ddDoor "Balcony door:" items:#("Sliding glass", "French doors", "Single + side light", "Wood double", "Pivot door", "Glass with transom")
			spinner spDoorH "Balcony door height:" type:#float range:[1.8,4,2.4] fieldwidth:52
		)
		group "Terraces (where a floor steps back)"
		(
			dropdownlist ddTerrMode "Terraces:" items:#("Terrace (only real ones)", "Plain roof (no terrace)") tooltip:"Not the balconies: the roof that shows where the floor above is smaller or moved. Pieces smaller than the sizes below stay plain roof"
			spinner spTerrMinL "Smallest length (m):" type:#float range:[0.9,50,4.5] fieldwidth:40 tooltip:"4.5 m = about three doors"
			spinner spTerrMinD "Smallest depth (m):" type:#float range:[0.6,10,1.5] fieldwidth:40
			spinner spTerrMinA "Smallest area (m2):" type:#float range:[1,500,6] fieldwidth:40 tooltip:"A smaller piece stays plain roof: no railing, no doors"
			dropdownlist ddTerrRail "Railing:" items:#("As the balconies", "Glass", "Solid", "Metal bars", "Balusters (classic)")
			spinner spTerrRailH "Railing height (m):" type:#float range:[0.3,2,1.1] fieldwidth:40
			checkbox chkTerrDoors "Doors onto terraces" checked:true
			label lbx_spTerrDoorFree "Free floor beside a door (m):" align:#left
			spinner spTerrDoorFree "" type:#float range:[0,5,1.5] fieldwidth:40 tooltip:"A door is made only where the terrace runs on this far at both sides" align:#right
			checkbox chkTerrPlant "Planters along the railing"
		)
		group "Shading & fins"
		(
			dropdownlist ddShadeS "Shading facades:" items:#("All facades", "Front only", "Front + back", "Left + right", "All except front")
			spinner spOver "Overhang depth:" type:#float range:[0,4,0] fieldwidth:52
			dropdownlist ddOverType "Window shade (overhang):" items:#("Flat slab", "Slab + side fins (box)", "Full frame", "Sloped slab", "Slatted")
			spinner spLouv "Horizontal louvers:" type:#integer range:[0,20,0] fieldwidth:52
			spinner spVLouv "Vertical louvers:" type:#integer range:[0,30,0] fieldwidth:52
			spinner spLouvD "Louver depth:" type:#float range:[0.03,1.5,0.25] fieldwidth:52
			label lbx_spLouvAng "H. louver tilt (deg):" align:#left
			spinner spLouvAng "" type:#float range:[-75,75,0] fieldwidth:46 align:#right
			label lbx_spVLouvAng "V. louver angle (deg):" align:#left
			spinner spVLouvAng "" type:#float range:[-75,75,0] fieldwidth:46 align:#right
			spinner spFins "Fins depth (0=off):" type:#float range:[0,4,0] fieldwidth:52
			dropdownlist ddFinS "Fin facades:" items:#("All facades", "Front only", "Front + back", "Left + right", "All except front")
			spinner spFinE "Fins per bay:" type:#integer range:[1,8,1] fieldwidth:52
			dropdownlist ddFinShape "Fin shape:" items:#("Rectangular", "Tapered", "Round tubes", "Angled blades", "Zigzag blades")
			spinner spFinAng "Blade angle (deg):" type:#float range:[0,75,30] fieldwidth:46
			dropdownlist ddFinMat "Fin material:" items:#("Metal", "Wood", "Concrete / wall")
			dropdownlist ddShadeMat "Shading material:" items:#("Metal", "Wood", "Concrete", "Accent colour")
		)
		group "Mashrabiya"
		(
			dropdownlist ddMashS "Facades:" items:#("None", "All facades", "Front only", "Front + back", "Left + right", "All except front")
			dropdownlist ddMashSt "Style:" items:#("Flat lattice", "Projecting box (rawshan)", "Vertical slats", "Horizontal slats", "Full-height screen")
			dropdownlist ddMashPat "Distribution:" items:#("Alternate windows", "Whole facade", "Vertical stacks", "Every 2nd bay", "Random %")
			spinner spMash "Windows covered %:" type:#float range:[5,100,50] fieldwidth:52
			spinner spMashOut "Projection:" type:#float range:[0,2,0.15] fieldwidth:52
			label lbx_spMashM "Margin around window:" align:#left
			spinner spMashM "" type:#float range:[0,1,0.1] fieldwidth:52 align:#right
		)
		group "Interior & lights"
		(
			checkbox chkInterior "Rooms behind the windows" tooltip:"A room wall behind every opening, so the glass does not look through the whole building"
			spinner spRoomD "Room depth (m):" type:#float range:[0.8,20,4] fieldwidth:52
			label lbx_spRoomIn "Keep in from facades (m):" align:#left
			spinner spRoomIn "" type:#float range:[0,3,0.3] fieldwidth:52 align:#right tooltip:"Room walls and ceilings stop this far inside every facade and corner, so they never show outside the building"
			checkbox chkLights "Lights on (night view)"
			spinner spLitPct "Lit rooms %:" type:#float range:[0,100,65] fieldwidth:52
		)
		group "Whole building"
		(
			spinner spWallT "Wall thickness:" type:#float range:[0.05,1,0.25] fieldwidth:52
			spinner spSeed "Random seed:" type:#integer range:[1,99999,7] fieldwidth:52
			checkbox chkFast "Fast preview (no small"
			label lbx_chkFast "details)" align:#left offset:[18,-4]
			label lbx_spBalMinL "Smallest balcony length (m):" align:#left
			spinner spBalMinL "" type:#float range:[1.2,12,2.4] fieldwidth:52 tooltip:"A balcony shorter than this is not built (the window stays); depth: Min. railing distance or 1.2 m" align:#right
			label lbx_spRailMin "Min. railing distance:" align:#left
			spinner spRailMin "" type:#float range:[0.3,4,1.0] fieldwidth:52 tooltip:"Smallest depth between the building and any railing (balconies, terraces, organic slabs); narrower ledges get no railing and no door" align:#right
			dropdownlist ddLightCol "Light colour:" items:#("Warm (3000K)", "Neutral (4000K)", "Cool (6000K)")
			spinner spLightMult "Brightness x:" type:#float range:[0.05,20,1] fieldwidth:52
			label lL1 "Glowing ceilings (material ID 14)" align:#left
			label lL2 "follow the colour at once." align:#left
		)
		-- night light colour / brightness: the glowing material (ID 14) of this building follows at once
		fn litMat =
		(
			local o, mt, sm, k, nds = for o in selection where classOf o == ITQ_Building collect o, nd = (refs.dependentNodes this)[1]
			if nd != undefined and (findItem nds nd) == 0 then append nds nd
			mt = ITQ_BuildingMaterial ids:#(14) lightCol:bLightCol lightMult:bLightMult style:bStyle sub:bSub
			k = findItem mt.materialIDList 14
			if k > 0 then
			(
				sm = mt.materialList[k]
				for o in nds where o.material != undefined and classOf o.material == Multimaterial do
				(
					k = findItem o.material.materialIDList 14
					if k > 0 then o.material.materialList[k] = sm
				)
			)
		)
		on ddLightCol selected i do litMat()
		on spLightMult changed v do litMat()
		fn fName f = if f == 1 then "Ground floor" else ("Floor " + ((f - 1) as string))
		fn effV nm = if edF == 0 then getProperty this nm else ovVal (ovList edF) (nm as string) (getProperty this nm)
		fn fillList =
		(
			local its = #("All floors (building)"), f, ov
			for f = 1 to bFloors do (ov = ovList f; append its ((fName f) + (if ov[1].count > 0 then "  *" else "")))
			ddEdit.items = its
			if edF > bFloors then edF = 0
			ddEdit.selection = edF + 1
		)
		fn ovNames =
		(
			local ov = ovList edF, out = "", k, nm
			local ks = #("bFacade", "bBay", "bWinW", "bWinH", "bSill", "bSlitW", "bReveal", "bBand", "bFrames", "bTransom", "bComp", "bWinSplit", "bFrH", "bFrHead", "bFrCrown", "bFrBars", "bFrJuliet", "bFrShut", "bBalcony", "bBalSides", "bBalDepth", "bRail", "bBalDoors", "bDoorStyle", "bDoorH", "bShadeSides", "bOverhang", "bOverType", "bLouvers", "bVLouvers", "bLouverD", "bLouvAng", "bVLouvAng", "bFins", "bFinSides", "bFinEvery", "bFinShape", "bFinAng", "bFinMat", "bShadeMat", "bMashSides", "bMashStyle", "bMashPat", "bMashCover", "bMashOut", "bMashMargin", "bInterior", "bRoomD", "bLights", "bLitPct", "h", "dx", "dy", "sc")
			local ls = #("Facade type", "Bay / module (m)", "Window width %", "Window height", "Sill height", "Slit width", "Glass recess", "Slab bands out", "Window frames out", "Curtain wall transom", "Facade composition", "Window leaves", "Height % of the floor", "Head", "Crown over the window", "Glazing bars (small panes)", "Juliet balcony (low railing)", "Wooden shutters", "Balconies", "Balcony facades", "Balcony depth", "Railing (balconies + terraces)", "Doors to balconies / terraces", "Balcony door", "Balcony door height", "Shading facades", "Overhang depth", "Window shade (overhang)", "Horizontal louvers", "Vertical louvers", "Louver depth", "H. louver tilt (deg)", "V. louver angle (deg)", "Fins depth (0=off)", "Fin facades", "Fins per bay", "Fin shape", "Blade angle (deg)", "Fin material", "Shading material", "Mashrabiya facades", "Mashrabiya style", "Mashrabiya pattern", "Mashrabiya cover %", "Mashrabiya projection", "Mashrabiya margin", "Rooms behind the windows", "Room depth (m)", "Lights on (night view)", "Lit rooms %", "Height", "Shift", "Shift", "Size")
			for k = 1 to ov[1].count do (nm = findItem ks ov[1][k]; if nm > 0 then out += (if out == "" then "" else ", ") + ls[nm])
			out
		)
		fn sync =
		(
			local fac = effV #bFacade, bal = effV #bBalcony, fins = effV #bFins, mash = effV #bMashSides, lit = effV #bLights, inr = effV #bInterior, nm
			spWinW.enabled = fac == 1 or fac == 5 or fac == 8 or fac == 9 or fac == 10 or bGround == 8
			spWinH.enabled = fac == 1 or fac == 2 or fac == 5 or fac == 6 or fac == 8; spSill.enabled = spWinH.enabled
			spSlitW.enabled = fac == 4; chkTransom.enabled = fac == 3; spFrames.enabled = fac != 3 and fac != 7
			ddBalS.enabled = bal > 1; spBalD.enabled = bal > 1
			ddDoor.enabled = effV #bBalDoors; spDoorH.enabled = ddDoor.enabled
			ddFinS.enabled = fins > 0; spFinE.enabled = fins > 0; ddFinShape.enabled = fins > 0; spFinAng.enabled = fins > 0 and (effV #bFinShape) >= 4
			ddFinMat.enabled = fins > 0 or (bStyle == 1 and bSub == 4)
			spLouvD.enabled = (effV #bLouvers) > 0 or (effV #bVLouvers) > 0; spLouvAng.enabled = (effV #bLouvers) > 0; spVLouvAng.enabled = (effV #bVLouvers) > 0
			ddMashSt.enabled = mash > 1; ddMashPat.enabled = mash > 1; spMash.enabled = mash > 1 and (effV #bMashPat) == 5; spMashOut.enabled = mash > 1; spMashM.enabled = mash > 1
			spRoomD.enabled = inr or lit; spRoomIn.enabled = spRoomD.enabled; spLitPct.enabled = lit
			spFloorH.enabled = edF > 0; btnReset.enabled = edF > 0; btnCopy.enabled = edF > 0; spCpFrom.enabled = edF > 0; spCpTo.enabled = edF > 0
			if edF > 0 then spFloorH.value = ovVal (ovList edF) "h" (if edF == 1 then bGroundH else bFloorH)
			spFdx.enabled = edF > 0; spFdy.enabled = edF > 0; spFsc.enabled = edF > 0
			if edF > 0 then (spFdx.value = ovVal (ovList edF) "dx" 0.0; spFdy.value = ovVal (ovList edF) "dy" 0.0; spFsc.value = ovVal (ovList edF) "sc" 100.0)
			nm = if edF == 0 then "" else ovNames()
			lOv1.text = if edF == 0 then "Changes apply to every floor" else if nm == "" then "Same as the building" else "Own values (*):"
			lOv2.text = if nm.count > 44 then (substring nm 1 42) + "..." else nm
		)
		fn refresh =
		(
			ddFacade.selection = effV #bFacade
			spBay.value = effV #bBay
			spWinW.value = effV #bWinW
			spWinH.value = effV #bWinH
			spSill.value = effV #bSill
			spSlitW.value = effV #bSlitW
			spReveal.value = effV #bReveal
			spBand.value = effV #bBand
			spFrames.value = effV #bFrames
			chkTransom.checked = effV #bTransom
			ddComp.selection = effV #bComp
			ddWinSplit.selection = effV #bWinSplit
			spFrH.value = effV #bFrH
			ddFrHead.selection = effV #bFrHead
			ddFrCrown.selection = effV #bFrCrown
			chkFrBars.checked = effV #bFrBars
			chkFrJul.checked = effV #bFrJuliet
			chkFrShut.checked = effV #bFrShut
			ddBal.selection = effV #bBalcony
			ddBalS.selection = effV #bBalSides
			spBalD.value = effV #bBalDepth
			ddRail.selection = effV #bRail
			chkBalDoors.checked = effV #bBalDoors
			ddDoor.selection = effV #bDoorStyle
			spDoorH.value = effV #bDoorH
			ddShadeS.selection = effV #bShadeSides
			spOver.value = effV #bOverhang
			ddOverType.selection = effV #bOverType
			spLouv.value = effV #bLouvers
			spVLouv.value = effV #bVLouvers
			spLouvD.value = effV #bLouverD
			spLouvAng.value = effV #bLouvAng
			spVLouvAng.value = effV #bVLouvAng
			spFins.value = effV #bFins
			ddFinS.selection = effV #bFinSides
			spFinE.value = effV #bFinEvery
			ddFinShape.selection = effV #bFinShape
			spFinAng.value = effV #bFinAng
			ddFinMat.selection = effV #bFinMat
			ddShadeMat.selection = effV #bShadeMat
			ddMashS.selection = effV #bMashSides
			ddMashSt.selection = effV #bMashStyle
			ddMashPat.selection = effV #bMashPat
			spMash.value = effV #bMashCover
			spMashOut.value = effV #bMashOut
			spMashM.value = effV #bMashMargin
			chkInterior.checked = effV #bInterior
			spRoomD.value = effV #bRoomD
			chkLights.checked = effV #bLights
			spLitPct.value = effV #bLitPct
			sync()
		)
		fn setV nm v =
		(
			undo "ITQ floor setting" on
			(
				if edF == 0 then setProperty this nm v else ovSet edF (nm as string) v
			)
			if edF > 0 then fillList()
			sync()
			redrawViews()
		)
		on rFloors open do (floorsUI = rFloors; ITQ_FloorsUIRef = rFloors; edF = 0; fillList(); refresh())
		on rFloors close do (floorsUI = undefined; ITQ_FloorsUIRef = undefined)
		on ddEdit selected i do (edF = i - 1; refresh())
		on spFloorH changed v do (if edF > 0 then (undo "ITQ floor height" on ovSet edF "h" v; fillList(); sync(); redrawViews()))
		on spFdx changed v do (if edF > 0 then (undo "ITQ floor shift" on ovSet edF "dx" v; fillList(); sync(); redrawViews()))
		on spFdy changed v do (if edF > 0 then (undo "ITQ floor shift" on ovSet edF "dy" v; fillList(); sync(); redrawViews()))
		on spFsc changed v do (if edF > 0 then (undo "ITQ floor size" on ovSet edF "sc" v; fillList(); sync(); redrawViews()))
		on btnReset pressed do (if edF > 0 then (undo "ITQ reset floor" on ovClear edF; fillList(); refresh(); redrawViews()))
		on btnCopy pressed do
		(
			local a = (amin #(spCpFrom.value, spCpTo.value)) + 1, b = (amax #(spCpFrom.value, spCpTo.value)) + 1, f
			if edF > 0 then undo "ITQ copy floor" on for f = a to (amin #(b, bFloors)) where f != edF do ovCopy edF f
			fillList(); redrawViews()
		)
		on ddFacade selected i do setV #bFacade i
		on spBay changed v do setV #bBay v
		on spWinW changed v do setV #bWinW v
		on spWinH changed v do setV #bWinH v
		on spSill changed v do setV #bSill v
		on spSlitW changed v do setV #bSlitW v
		on spReveal changed v do setV #bReveal v
		on spBand changed v do setV #bBand v
		on spFrames changed v do setV #bFrames v
		on chkTransom changed st do setV #bTransom st
		on ddComp selected i do setV #bComp i
		on ddWinSplit selected i do setV #bWinSplit i
		on spFrH changed v do setV #bFrH v
		on ddFrHead selected i do setV #bFrHead i
		on ddFrCrown selected i do setV #bFrCrown i
		on chkFrBars changed st do setV #bFrBars st
		on chkFrJul changed st do setV #bFrJuliet st
		on chkFrShut changed st do setV #bFrShut st
		on ddBal selected i do setV #bBalcony i
		on ddBalS selected i do setV #bBalSides i
		on spBalD changed v do setV #bBalDepth v
		on ddRail selected i do setV #bRail i
		on chkBalDoors changed st do setV #bBalDoors st
		on ddDoor selected i do setV #bDoorStyle i
		on spDoorH changed v do setV #bDoorH v
		on ddShadeS selected i do setV #bShadeSides i
		on spOver changed v do setV #bOverhang v
		on ddOverType selected i do setV #bOverType i
		on spLouv changed v do setV #bLouvers v
		on spVLouv changed v do setV #bVLouvers v
		on spLouvD changed v do setV #bLouverD v
		on spLouvAng changed v do setV #bLouvAng v
		on spVLouvAng changed v do setV #bVLouvAng v
		on spFins changed v do setV #bFins v
		on ddFinS selected i do setV #bFinSides i
		on spFinE changed v do setV #bFinEvery v
		on ddFinShape selected i do setV #bFinShape i
		on spFinAng changed v do setV #bFinAng v
		on ddFinMat selected i do setV #bFinMat i
		on ddShadeMat selected i do setV #bShadeMat i
		on ddMashS selected i do setV #bMashSides i
		on ddMashSt selected i do setV #bMashStyle i
		on ddMashPat selected i do setV #bMashPat i
		on spMash changed v do setV #bMashCover v
		on spMashOut changed v do setV #bMashOut v
		on spMashM changed v do setV #bMashMargin v
		on chkInterior changed st do setV #bInterior st
		on spRoomD changed v do setV #bRoomD v
		on chkLights changed st do setV #bLights st
		on spLitPct changed v do setV #bLitPct v
	)
	rollout rGround "Ground floor & Entrance"
	(
		dropdownlist ddGround "Ground floor:" items:#("Shop front glass", "Same as upper floors", "Arcade (colonnade)", "Arched arcade", "Pilotis (open columns)", "Solid", "Shops with rolling shutters", "French windows (tall, classic)")
		label lbx_spArcD "Arcade / pilotis depth:" align:#left
		spinner spArcD "" type:#float range:[0.5,10,2.5] fieldwidth:52 align:#right
		group "Behind the columns (inner block)"
		(
			dropdownlist ddInType "Inner block:" items:#("Glass (shop front)", "Wall + ribbon windows", "Solid wall", "Glass + rolling shutters") tooltip:"Arcade, arched arcade and pilotis ground floors: what stands behind the columns"
			label lIn0 "Set back per side (-1 = depth above," align:#left
			label lIn1 "0 = on the column line, no arcade):" align:#left
			spinner spArcF "Front (-Y):" type:#float range:[-1,20,-1] fieldwidth:44
			spinner spArcB "Back (+Y):" type:#float range:[-1,20,-1] fieldwidth:44
			spinner spArcL "Left (-X):" type:#float range:[-1,20,-1] fieldwidth:44
			spinner spArcR "Right (+X):" type:#float range:[-1,20,-1] fieldwidth:44
		)
		spinner spColW "Column size:" type:#float range:[0.2,2,0.5] fieldwidth:52
		dropdownlist ddEnt "Entrance:" items:#("Door + canopy", "Recessed", "Double height (portal)", "Portico (columns)", "None")
		dropdownlist ddEntSide "Entrance on:" items:#("Auto (longest front)", "Front", "Back", "Right", "Left", "Inside the notch (L / U / T / H)") tooltip:"If that facade is missing or too short, the nearest facade that fits is used, so there is always an entrance"
		dropdownlist ddEntDoor "Entrance door:" items:#("Double glass", "French (glazed leaves)", "Single + side light", "Wood double", "Pivot door", "Automatic sliding", "Revolving door")
		spinner spEntPos "Position on front %:" type:#float range:[3,97,50] fieldwidth:52
		spinner spEntW "Entrance width:" type:#float range:[1,40,4] fieldwidth:52
		spinner spEntH "Door height:" type:#float range:[2,8,2.8] fieldwidth:52
		spinner spEntCan "Canopy depth:" type:#float range:[0,10,2.5] fieldwidth:52
		spinner spEntRec "Recess depth:" type:#float range:[0.3,10,1.5] fieldwidth:52 tooltip:"Only for the Recessed entrance"
		dropdownlist ddCanMount "Canopy held by:" items:#("Auto", "Brackets / frame", "Tie rods to the wall", "Posts", "No canopy")
		spinner spPorCols "Portico columns:" type:#integer range:[2,8,2] fieldwidth:52
		group "Rolling shutters & garage doors"
		(
			spinner spShutOpen "Shutters open %:" type:#float range:[0,100,35] fieldwidth:46
			dropdownlist ddShutType "Shutter type:" items:#("Solid slats", "Perforated slats", "Open grille")
			checkbox chkShutBox "Motor box visible"
			label lbx_spGarageN "Garage doors (front):" align:#left
			spinner spGarageN "" type:#integer range:[0,6,0] fieldwidth:46 align:#right
			spinner spGarageW "Garage door width:" type:#float range:[2.2,8,3.0] fieldwidth:46
			dropdownlist ddTwinLay "Twin villa / townhouses:" items:#("Entrances by the party walls, garages outside", "Garages by the party walls, entrances outside") tooltip:"Each house has its own entrance and its own garage, mirrored about the party wall"
			spinner spGarageH "Garage door height:" type:#float range:[2,5,2.6] fieldwidth:46
		)
		dropdownlist ddPed "Portico pediment:" items:#("Triangular", "Segmental (curved)", "Broken", "Broken + cartouche") tooltip:"Classic / Roman portico entrance"
		dropdownlist ddPorH "Portico / portal height:" items:#("At the door", "The whole front (giant order)") tooltip:"Portico entrance: columns, pylon or arched frame at door height, or up the whole front to the roof (a palace, a temple front, a pishtaq / iwan, a pylon gate)"
		group "Carport, soffit & LED"
		(
			checkbox chkCarport "Carport slab"
			spinner spCarW "Width (m):" type:#float range:[2.5,20,6] fieldwidth:46
			spinner spCarD "Depth out (m):" type:#float range:[1,15,6] fieldwidth:46
			dropdownlist ddCarSide "Side:" items:#("Auto (away from the entrance)", "Left end", "Right end")
			checkbox chkCarCol "Posts at the outer corners"
			checkbox chkSoffit "Wood soffit under slabs /"
			label lbx_chkSoffit "balconies" align:#left offset:[18,-4]
			label lbx_spLedN "LED strips on the front:" align:#left
			spinner spLedN "" type:#integer range:[0,8,0] fieldwidth:46 align:#right
		)
		fn sync =
		(
			spArcD.enabled = bGround >= 3 and bGround <= 5
			spColW.enabled = spArcD.enabled or bEnt == 4
			ddEntDoor.enabled = bEnt != 5; ddEntSide.enabled = bEnt != 5; spEntPos.enabled = bEnt != 5; spEntW.enabled = bEnt != 5; spEntH.enabled = bEnt != 5
			spEntCan.enabled = bEnt == 1 or bEnt == 3 or bEnt == 4
			spEntRec.enabled = bEnt == 2 and (wallG())
			ddCanMount.enabled = bEnt == 1; spPorCols.enabled = bEnt == 4 and (bStyle == 2 or bStyle == 5)
		)
		on rGround open do sync()
		on ddGround selected i do sync()
		on ddEnt selected i do sync()
	)
	rollout rCols "Columns, Arches & Frames"
	(
		dropdownlist ddCol "Column shape:" items:#("Auto (by style)", "Square piers", "Round", "Octagonal", "Fluted (classical)", "Tapered", "Clustered", "Papyrus (Egyptian)")
		label lColHint "Used by arcades, pilotis, porticos" align:#left
		label lColHint2 "and courtyard galleries." align:#left
		group "Column base"
		(
			spinner spBaseH "Height (0 = auto):" type:#float range:[0,5,0] fieldwidth:46 tooltip:"0 = auto: 40 cm above the ground-floor level"
			spinner spBaseL "Length % of column:" type:#float range:[100,300,150] fieldwidth:46
			spinner spBaseD "Width % of column:" type:#float range:[100,300,150] fieldwidth:46
			spinner spBaseOut "Offset out (m):" type:#float range:[0,1,0.05] fieldwidth:46 tooltip:"How far the base stands out of the facade line, so it never sinks into the building"
		)
		dropdownlist ddArch "Arch shape:" items:#("Auto (by style)", "Round", "Pointed", "Cusped (multifoil)") tooltip:"Arched windows, arcades, court galleries and gates"
		group "Facade frame (modern)"
		(
			checkbox chkFrameOn "Frame on the front facade"
			spinner spFrameBays "Bays inside:" type:#integer range:[1,20,2] fieldwidth:46
			label lbx_spFramePos "Centre at % of front:" align:#left
			spinner spFramePos "" type:#float range:[0,100,50] fieldwidth:46 align:#right
			spinner spFrameT "Frame thickness:" type:#float range:[0.1,2,0.45] fieldwidth:46
			spinner spFrameD "Frame depth out:" type:#float range:[0.1,4,0.7] fieldwidth:46
			label lbx_spFrameFrom "From floor (1 = ground):" align:#left
			spinner spFrameFrom "" type:#integer range:[1,150,1] fieldwidth:46 align:#right
			dropdownlist ddFrameMat "Material:" items:#("Walls", "Accent", "Wood", "Dark metal")
			checkbox chkFramePanel "Accent lining inside the"
			label lbx_chkFramePanel "frame" align:#left offset:[18,-4]
			spinner spFrameN "Frames per facade:" type:#integer range:[1,6,1] fieldwidth:46
			dropdownlist ddFrameSides "Facades:" items:#("Front (entrance facade)", "All facades", "Front + back", "Left + right", "All except front")
			label lbx_spFrameTT "Top thickness (0 = sides):" align:#left
			spinner spFrameTT "" type:#float range:[0,5,0] fieldwidth:46 align:#right
			label lbx_spFrameTB "Bottom thickness (0 = sides):" align:#left
			spinner spFrameTB "" type:#float range:[0,5,0] fieldwidth:46 align:#right
			dropdownlist ddFrameFill "Fill:" items:#("Open (windows show)", "Floor bands", "Vertical fins", "Bands + fins")
		)
		group "Exposed structure (high-tech)"
		(
			checkbox chkBrace "Steel structure out of the"
			label lbx_chkBrace "facades" align:#left offset:[18,-4]
			dropdownlist ddBraceType "Bracing:" items:#("X over two floors", "Chevron (V) per floor", "Columns only")
			dropdownlist ddBraceSides "Facades:" items:#("All facades", "Front only", "Front + back", "Left + right", "All except front")
			spinner spBraceW "Column spacing (m):" type:#float range:[2,30,7.2] fieldwidth:46
			spinner spBraceOut "Distance out (m):" type:#float range:[0.3,4,0.8] fieldwidth:46
			checkbox chkBraceMast "Roof masts + cables"
			label lBraceOff "Tick the steel structure to use these" align:#left
		)
		checkbox chkCornerBase "Corner bases on the ground" tooltip:"A projecting base at every outside corner, so corner stones, pilasters and rolls stand on the ground"
		fn braceSync = (local st = chkBrace.checked; ddBraceType.enabled = st; ddBraceSides.enabled = st; spBraceW.enabled = st; spBraceOut.enabled = st; chkBraceMast.enabled = st; lBraceOff.visible = not st)
		on rCols open do braceSync()
		on chkBrace changed st do braceSync()
	)
	rollout rRoof "Roof"
	(
		dropdownlist ddRoof "Roof:" items:#("Flat + parapet", "Terrace + pergola", "Green roof", "Gable", "Hip", "Shed (mono pitch)", "Hip + gable (irimoya)")
		spinner spPar "Parapet h:" type:#float range:[0,4,1.1] fieldwidth:52
		spinner spPitch "Roof pitch (deg):" type:#float range:[3,60,25] fieldwidth:52
		spinner spEave "Eave overhang:" type:#float range:[0,3,0.6] fieldwidth:52
		checkbox chkCore "Stair / service core on roof"
		group "Pitched roof"
		(
			spinner spRoofTiers "Tiers:" type:#integer range:[1,5,1] fieldwidth:46 tooltip:"Smaller roofs stacked over the first one (pagoda, Thai temple)"
			spinner spRoofCurve "Upturned eaves (m):" type:#float range:[0,3,0] fieldwidth:46 tooltip:"The eaves rise, most at the corners (Chinese, Thai, Japanese)"
			spinner spRoofThick "Thickness (m):" type:#float range:[0.05,1.5,0.15] fieldwidth:46 tooltip:"0.5 m and more reads as thatch (Bali)"
			spinner spRoofAsym "Ridge position %:" type:#float range:[15,85,50] fieldwidth:46 tooltip:"50 = centre; other values give a long and a short slope"
			checkbox chkRidgeEnds "Ridge ends + corner horns"
			spinner spChimney "Chimneys:" type:#integer range:[0,4,0] fieldwidth:46
		)
		group "Roof terrace"
		(
			checkbox chkDeck "Wood deck floor"
			dropdownlist ddPergSt "Pergola style:" items:#("Slats front-back", "Slats left-right", "Grid", "Solid canopy")
			dropdownlist ddPergPos "Position:" items:#("Back", "Center", "Front")
			spinner spPergW "Pergola width %:" type:#float range:[10,100,60] fieldwidth:52
			spinner spPergD "Pergola depth %:" type:#float range:[10,100,50] fieldwidth:52
			spinner spPergH "Pergola height:" type:#float range:[2,6,2.8] fieldwidth:52
			spinner spPergGap "Slat spacing:" type:#float range:[0.2,3,0.6] fieldwidth:52
		)
		fn sync =
		(
			spPar.enabled = bRoof <= 3; chkCore.enabled = bRoof <= 3
			spPitch.enabled = bRoof >= 4; spEave.enabled = bRoof >= 4
			local pr = bRoof == 4 or bRoof == 5 or bRoof == 7
			spRoofTiers.enabled = pr; spRoofCurve.enabled = pr; spRoofThick.enabled = pr; spRoofAsym.enabled = pr; chkRidgeEnds.enabled = pr; spChimney.enabled = pr
			chkDeck.enabled = bRoof == 2; ddPergSt.enabled = bRoof == 2; ddPergPos.enabled = bRoof == 2
			spPergW.enabled = bRoof == 2; spPergD.enabled = bRoof == 2; spPergH.enabled = bRoof == 2; spPergGap.enabled = bRoof == 2 and bPergStyle != 4
		)
		on rRoof open do sync()
		on ddRoof selected i do sync()
		on ddPergSt selected i do sync()
	)
	rollout rShade "Entrance canopy"
	(
		group "Entrance canopy"
		(
			dropdownlist ddCanStyle "Shape:" items:#("Auto (by style)", "Flat slab", "Slab with deep fascia", "Glass on steel frame", "Sloped", "Curved", "Louvred (slats)", "Gable (pitched)", "Thin blade", "Stepped (two slabs)")
			dropdownlist ddCanPos "Position:" items:#("Auto (by entrance)", "On the transom (between posts)", "Above the whole frame")
			spinner spCanT "Thickness (m):" type:#float range:[0.05,1,0.25] fieldwidth:46
			spinner spCanH "Raise / lower (m):" type:#float range:[-1.5,1.5,0] fieldwidth:46
			spinner spCanW "Width %:" type:#float range:[30,140,100] fieldwidth:46 tooltip:"On the transom: % of the space between the posts (max 100). Above the frame: % of the whole frame"
			label lbx_spCanDep "Depth (0 = entrance setting):" align:#left
			spinner spCanDep "" type:#float range:[0,6,0] fieldwidth:46 align:#right
		)
		label lSh1 "Window shading and fins are set" align:#left
		label lSh2 "per floor in the Floors rollout." align:#left
	)

	rollout rStairs "Entrances, stairs & lifts"
	(
		group "More entrances"
		(
			listbox lbXE "" height:4
			dropdownlist ddXSide "Facade:" items:#("Front", "Back", "Right", "Left", "All other facades (back, right, left)") width:200
			spinner spXPos "Position (%):" type:#float range:[0,100,50] fieldwidth:46
			spinner spXW "Width (m):" type:#float range:[0.9,12,1.2] fieldwidth:46
			dropdownlist ddXKind "Kind:" items:#("Main door", "Service door", "Garage", "Shop front") width:200
			button btnXAdd "Add" width:62
			button btnXSet "Update" width:62
			button btnXDel "Remove" width:62
		)
		group "Steps & ramp at the entrance"
		(
			dropdownlist ddStepType "Steps:" items:#("Straight", "Wide (three sides)", "Landing + side flight", "Curved (fan)")
			checkbox chkRamp "Ramp 1:12 beside the steps"
			spinner spRiser "Riser max (m):" type:#float range:[0.14,0.19,0.16] fieldwidth:46 tooltip:"Every flight is divided into equal risers not higher than this"
			spinner spGoing "Going (m):" type:#float range:[0.26,0.36,0.3] fieldwidth:46
		)
		group "Inner stairs & lifts"
		(
			dropdownlist ddStIn "Stairs:" items:#("None", "U (two flights)", "L round an open well", "Straight flights", "Spiral", "Floating (one spine)")
			spinner spStW "Flight width (m):" type:#float range:[0.9,2.5,1.2] fieldwidth:46
			dropdownlist ddStDiv "Between the flights:" items:#("Low wall (the handrail base, sloped)", "Open well", "Full wall") tooltip:"U and straight stairs: a low wall that follows the slope of the stair and carries the handrail, an open well between the flights, or a full-height wall"
			spinner spStGap "Well width (m):" type:#float range:[0.1,2,0.3] fieldwidth:46 tooltip:"The open well between the flights"
			dropdownlist ddStRail "Handrail:" items:#("Metal tube on posts", "Glass panels", "Wooden balusters", "Solid (the wall is the rail)") tooltip:"0.9 m over the flights, 1.0 m at the landings; on the last floor it turns and closes the edge of the stair hole"
			dropdownlist ddStPos "Core place:" items:#("Middle", "Back", "Left", "Right", "Front", "Auto (a corner away from the entrance)", "Back-left corner", "Back-right corner", "Front-left corner", "Front-right corner", "Custom (X / Y %)") tooltip:"Where the stairs and lifts stand; the core always keeps the lobby behind the entrance free"
			spinner spStX "Core X %:" type:#float range:[0,100,85] fieldwidth:40 tooltip:"Custom: 0 = left edge, 100 = right edge"
			spinner spStY "Core Y %:" type:#float range:[0,100,85] fieldwidth:40 tooltip:"Custom: 0 = front edge, 100 = back edge"
			checkbox chkStTurn "Turn the core 90 deg"
			spinner spStLobby "Free lobby at the entrance (m):" type:#float range:[0,30,5] fieldwidth:40 tooltip:"Nothing of the core stands nearer than this to the entrance door"
			spinner spLifts "Lifts:" type:#integer range:[0,6,1] fieldwidth:46 tooltip:"From 3 floors up"
			label lSt1 "Steps follow each floor height. The core" align:#left
			label lSt2 "goes where every floor has room for it." align:#left
		)
		group "Outside"
		(
			dropdownlist ddLiftPan "Panoramic lift:" items:#("None", "Left facade", "Right facade", "Back facade", "Front facade")
			dropdownlist ddFire "Fire escape:" items:#("None", "Left facade", "Right facade", "Back facade")
		)
		local sides = #("Front", "Back", "Right", "Left"), kinds = #("Main", "Service", "Garage", "Shop")
		fn xItems =
		(
			local L = #(), it, f
			for it in (filterString bXEnt ";") do
			(
				f = filterString it ","
				if f.count >= 4 then append L (sides[amax #(1, amin #(4, f[1] as integer))] + "  " + f[2] + " %  " + f[3] + " m  " + kinds[amax #(1, amin #(4, f[4] as integer))])
			)
			lbXE.items = L
		)
		fn xEntry sd = (sd as string) + "," + (formattedPrint spXPos.value format:".0f") + "," + (formattedPrint spXW.value format:".2f") + "," + (ddXKind.selection as string)
		fn xSave L = (local t = "", i; for i = 1 to L.count do t += (if i > 1 then ";" else "") + L[i]; undo "ITQ entrances" on bXEnt = t; xItems(); redrawViews())
		on rStairs open do xItems()
		on btnXAdd pressed do
		(
			local L = filterString bXEnt ";", sd
			if ddXSide.selection == 5 then (for sd in #(2, 3, 4) do append L (xEntry sd)) else append L (xEntry ddXSide.selection)
			xSave L
			lbXE.selection = lbXE.items.count
		)
		on btnXSet pressed do
		(
			local L = filterString bXEnt ";", k = lbXE.selection
			if k > 0 and k <= L.count then (L[k] = xEntry (amin #(4, ddXSide.selection)); xSave L; lbXE.selection = k)
		)
		on btnXDel pressed do
		(
			local L = filterString bXEnt ";", k = lbXE.selection
			if k > 0 and k <= L.count then (deleteItem L k; xSave L)
		)
		on lbXE selected k do
		(
			local L = filterString bXEnt ";", f
			if k > 0 and k <= L.count then
			(
				f = filterString L[k] ","
				if f.count >= 4 then (ddXSide.selection = amax #(1, amin #(4, f[1] as integer)); spXPos.value = f[2] as float; spXW.value = f[3] as float; ddXKind.selection = amax #(1, amin #(4, f[4] as integer)))
			)
		)
	)
	on buildMesh do
	(
		local nf, lvl = 0
		gErr = ""; gWarn = #(); gAudRed = #(); gReg = #(); gHeavy = false
		gM = units.decodeValue "1m"
		patCaches()
		gSafe = 0
		gClipP = #(); gKeepV = #(); gPartyV = #(); gPartyF = #(); gVoidV = #(); gDegen = 0
		-- before Generate: a light preview of the mass (every floor a plain block on its plan) while the main values are set
		if not bGenDone then
		(
			try (plainMass()) catch (gV = #(); gF = #(); gI = #(); gUV = #(); gSG = #())
			warn "Preview: set the main values (type, style, plan, sizes, floors), then press Generate the building"
		)
		else
			try (genBuilding()) catch (gClipP = #(); gKeepV = #(); gErr = getCurrentException(); gErrStack = (try (substring (getCurrentExceptionStackTrace()) 1 3000) catch ""); gV = #(); gF = #(); gI = #(); gUV = #(); gSG = #(); format "ITQ Building: %\n" gErr)
		-- the size guard: a building too heavy for the computer (over 1.5 million faces: a very tall tower with its
		-- details, a long street) is never left to fill the memory; it is made again without the small details, and
		-- if it is still too heavy, as plain floor masses. Nothing is lost: a note says how to get the full detail.
		if gHeavy or (findString gErr "ITQ_TOO_HEAVY") != undefined then
		(
			gErr = ""; gErrStack = ""; gClipP = #(); gKeepV = #(); gV = #(); gF = #(); gI = #(); gUV = #(); gSG = #(); gc light:true
			gFastOv = true; gLite = true
			gHeavy = false
			try (genBuilding(); lvl = 0) catch (gHeavy = true)
			if gHeavy then (gV = #(); gF = #(); gI = #(); gUV = #(); gSG = #(); gc light:true; gSafe = 2; gFaceCap = 1e9; try (plainMass()) catch (); gFaceCap = 1500000)
			gFastOv = false; gLite = false; gSafe = 0; gHeavy = false
			warn ("Size guard: the building passed " + (gFaceCap as string) + " faces, so it was made without the small details (a lighter model). For the full detail split it (fewer floors per object, or Make separate buildings).")
		)
		-- the smooth mass failed: build the same organic building floor by floor instead of showing nothing
		if gF.count == 0 and (isOrg()) and bSkin then
		(
			gNoSkin = true
			try (genBuilding()) catch (gV = #(); gF = #(); gI = #(); gUV = #(); gSG = #())
			gNoSkin = false
		)
		-- any style: rebuild without small details, courtyard, sign and entrance extras; then as plain floor masses
		if gF.count == 0 then
		(
			gSafe = 1; gNoSkin = true
			try (genBuilding(); lvl = 1) catch (format "ITQ Building (simplified): %\n" (getCurrentException()); gV = #(); gF = #(); gI = #(); gUV = #(); gSG = #())
			if gF.count == 0 then (gSafe = 2; try (plainMass(); lvl = 2) catch (gV = #(); gF = #(); gI = #(); gUV = #(); gSG = #()))
			gSafe = 0; gNoSkin = false
		)
		if gPBM != undefined then (try (close gPBM) catch (); gPBM = undefined)
		-- geometry check (hard rules): no face without area, no face on a broken point (NaN), no face using one point
		-- twice; such faces are taken out, and the result is graded GREEN / YELLOW / RED in the Notes
		local bad = 0, fk, a, b, c, v, okF, nF2 = #(), nI2 = #(), nS2 = #(), sgOn = gSG != undefined and gSG.count == gF.count, tolA = 1e-9 * gM * gM
		for v = 1 to gV.count where not (gV[v].x == gV[v].x and gV[v].y == gV[v].y and gV[v].z == gV[v].z) do gV[v] = [0, 0, 0]
		for fk = 1 to gF.count do
		(
			okF = gF[fk].x != gF[fk].y and gF[fk].y != gF[fk].z and gF[fk].x != gF[fk].z
			if okF then (a = gV[gF[fk].x]; b = gV[gF[fk].y]; c = gV[gF[fk].z]; okF = (length (cross (b - a) (c - a))) > tolA and (a != [0, 0, 0] or b != [0, 0, 0] or c != [0, 0, 0]))
			if okF then (append nF2 gF[fk]; append nI2 gI[fk]; if sgOn then append nS2 gSG[fk]) else bad += 1
		)
		if bad > 0 then (gF = nF2; gI = nI2; if sgOn then gSG = nS2)
		-- (faces emptied on purpose: the roof remade round an opening) are not faults
		bad = amax #(0, bad - gDegen)
		local partsT = try (bldAudit()) catch ""
		local grade = if gErr != "" or lvl > 0 or gAudRed.count > 0 then "RED" else if gWarn.count > 0 or bad > 0 then "YELLOW" else "GREEN"
		insertItem ("Check: " + grade + (if bad > 0 then (" - " + (bad as string) + " faces without area were taken out") else " - the geometry is valid") + (if gErr != "" then " - a part failed (see the Listener); the rest was kept" else "")) gWarn 1
		if partsT != "" then append gWarn ("Parts: " + partsT)
		-- the rules of the style (notes only: "Apply the style rules" sets them)
		local sti = try (styleIssues()) catch #(), sr
		for sr in sti do append gWarn ("Style rule: " + sr[1])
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
			-- flat shading: setMesh puts every face in smoothing group 1, which blends the welded
			-- neighbours into dark gradients; clearing the groups keeps every face flat and clean
			for i = 1 to nf do setFaceSmoothGroup mesh i 0
			-- the smooth mass (SubD style) keeps its curved skin smooth
			if gSG != undefined and gSG.count == nf then for i = 1 to nf where gSG[i] == 1 do setFaceSmoothGroup mesh i 1
		)
		try
		(
			rStyle.lInfo1.text = if gErr != "" then ((if lvl == 1 then "Simplified - " else if lvl == 2 then "Plain mass - " else "") + "Error: " + (substring gErr 1 120)) else ("Floors: " + (bFloors as string) + "   Height: " + (formattedPrint gH format:".1f") + " m")
			rStyle.lInfo2.text = "Ground floor: " + (formattedPrint gArea format:".0f") + " m2"
			rStyle.lInfo3.text = "GFA: " + (formattedPrint gGfa format:".0f") + " m2   Faces: " + (gF.count as string)
			rStyle.lInfo4.text = activeExtras()
			rStyle.lInfo5.text = if gWarn.count == 0 then "" else ("Notes (" + (gWarn.count as string) + "): " + gWarn[1])
			rStyle.btnNotes.enabled = gWarn.count > 0
		) catch ()
	)

	-- a building always comes with its material (made from the Create panel, a script or another tool)
	on attachedToNode nd do
	(
		if nd != undefined then try (if nd.material == undefined then nd.material = ITQ_BuildingMaterial lightCol:bLightCol lightMult:bLightMult screenPat:bScreenPat style:bStyle sub:bSub screenScale:bScreenScale) catch ()
	)
	tool create
	(
		on mousePoint click do
		(
			case click of
			(
				1: (nodeTM.translation = gridPoint; if not bStartReady then bGenDone = false; #stop)
			)
		)
	)
)

-- creates a building with ITQ materials and opens the Modify panel
fn ITQ_NewBuilding =
(
	local b = ITQ_Building()
	-- a new building without a ready start: the main values first (a light preview), then Generate
	if not b.bStartReady then b.bGenDone = false
	b.material = ITQ_BuildingMaterial()
	b.name = uniqueName "ITQ_Building_"
	select b
	max modify mode
	b
)

macroScript ITQ_Building_MS category:"ITQAN Tools" buttonText:"Building" tooltip:"ITQ Building - parametric massing, facades and styles"
( ITQ_NewBuilding() )

/* ================= Buildings along a spline (streets, cities) ================= */
global ITQ_BScatter
global ITQ_BuildingScatterOpen
global ITQ_SamplePath
global ITQ_PathAt

-- spline -> dense polyline (world): #(points, cumulative lengths)
fn ITQ_SamplePath spl idx stepW =
(
	local pts = #(), lens = #(), nSeg, seg, n, i, prev, q, segLen, acc = 0.0
	nSeg = numSegments spl idx
	for seg = 1 to nSeg do
	(
		segLen = 0.0; prev = interpBezier3D spl idx seg 0.0
		for i = 1 to 8 do (q = interpBezier3D spl idx seg (i / 8.0); segLen += distance prev q; prev = q)
		n = amax #(1, (segLen / stepW) as integer)
		for i = 0 to n - 1 do append pts (interpBezier3D spl idx seg ((i as float) / n))
	)
	if isClosed spl idx then append pts pts[1] else append pts (getKnotPoint spl idx (numKnots spl idx))
	for i = 1 to pts.count do (if i > 1 then acc += distance pts[i] pts[i - 1]; append lens acc)
	#(pts, lens)
)
-- point and flat tangent at distance d along a sampled path
fn ITQ_PathAt path d =
(
	local pts = path[1], lens = path[2], i = 2, t, a, b, tg
	d = amax #(0.0, amin #(d, lens[lens.count]))
	while i < lens.count and lens[i] < d do i += 1
	a = pts[i - 1]; b = pts[i]
	t = if lens[i] - lens[i - 1] > 1e-6 then (d - lens[i - 1]) / (lens[i] - lens[i - 1]) else 0.0
	tg = [b.x - a.x, b.y - a.y, 0]
	if length tg < 1e-6 then tg = [1, 0, 0]
	#(a + (b - a) * t, normalize tg)
)

-- =====================================================================
-- ITQ Street: real copies of the ORIGINAL building placed along a spline.
-- The street only decides placement, direction and size; every detail comes
-- from the original, and any change to the original is copied to the street.
-- With no size variation the buildings are instances of the original (lightest).
-- =====================================================================
global ITQ_StreetBusy = false, ITQ_StreetNeedWatch = false
global ITQ_StreetCA, ITQ_StreetLayout, ITQ_StreetWatch2, ITQ_SCA
fn ITQ_SCA h = try (h.baseObject.ITQStreet) catch (undefined)
-- per-building settings that the street decides (everything else is the original's)
global ITQ_StreetOwn = #("bw", "bd", "bfloors", "bfacade", "bstyle", "bshape", "bpts")
fn ITQ_StreetSame a b = if classOf a == Array or classOf b == Array then (a as string) == (b as string) else a == b
fn ITQ_StreetCopy src b own =
(
	local nm, v, k
	for nm in (getPropNames src) do
	(
		k = toLower (nm as string)
		if (findItem own k) == 0 and (findItem ITQ_StreetSkip k) == 0 then
		(
			v = try (getProperty src nm) catch (undefined)
			if v != undefined then try (if not (ITQ_StreetSame (getProperty b nm) v) then setProperty b nm v) catch ()
		)
	)
	try (if b.material != src.material then b.material = src.material) catch ()
)
fn ITQ_StreetLayout ca =
(
	if ITQ_StreetBusy or ca == undefined then return 0
	local src = ca.sSrc, pn = ca.sPath, k
	-- the original was deleted: one of the street's own buildings takes its place (the design is the same)
	if src == undefined or not (isValidNode src) then
	(
		src = undefined
		for k in ca.sBld while src == undefined do (if k != undefined and isValidNode k and classOf k == ITQ_Building then src = k)
		if src != undefined then (ca.sSrc = src; ITQ_StreetNeedWatch = true)
	)
	if src == undefined or pn == undefined or not (isValidNode src) or not (isValidNode pn) then return 0
	if classOf src != ITQ_Building or superClassOf pn != Shape then return 0
	ITQ_StreetBusy = true
	-- the base sizes: from the real original while it is not part of the street, else the stored ones
	local bW0 = src.bW, bD0 = src.bD, bF0 = src.bFloors
	try
	(
		if (findItem (ca.sBld as array) src) == 0 or ca.sBaseW <= 0.0 then (ca.sBaseW = bW0; ca.sBaseD = bD0; ca.sBaseF = bF0)
		else (bW0 = ca.sBaseW; bD0 = ca.sBaseD; bF0 = ca.sBaseF)
	) catch ()
	local gm = units.decodeValue "1m", path, total, sides, sd, d, dEnd, wM, dM, fl, fc, sy, pa, pb, pm, ang, tg, nl, ns, yAx, xAx, ctr
	local n, i, q, sp, cp, bl, ring, front, back, tm, lots = #(), facs = #(1, 2, 3, 5, 8, 9), goOn, useInst, prev, res = #(), b, lt, own, fits
	try
	(
		path = ITQ_SamplePath pn 1 (0.5 * gm)
		total = path[2][path[2].count]
		sides = if ca.sSide == 1 then #(1) else if ca.sSide == 2 then #(-1) else #(1, -1)
		useInst = ca.sFl == 0 and ca.sWv < 0.01 and ca.sDv < 0.01 and not ca.sFac and not ca.sSty
		seed ca.sSeed
		for sd in sides do
		(
			d = ca.sMargin * gm; dEnd = total - ca.sMargin * gm; goOn = true
			while goOn do
			(
				wM = bW0 * (1.0 + (random (-ca.sWv) ca.sWv) / 100.0)
				dM = bD0 * (1.0 + (random (-ca.sDv) ca.sDv) / 100.0)
				fl = amax #(1, bF0 + (random (-ca.sFl) ca.sFl))
				fc = facs[random 1 facs.count]; sy = random 1 6
				if not useInst then (wM = wM; dM = dM) else (wM = bW0; dM = bD0; fl = bF0)
				if d + wM * gm > dEnd or wM < 0.5 then goOn = false
				else
				(
					pa = ITQ_PathAt path d; pb = ITQ_PathAt path (d + wM * gm); pm = ITQ_PathAt path (d + wM * gm / 2.0)
					ang = acos (amax #(-1.0, amin #(1.0, dot pa[2] pb[2])))
					tg = pm[2]; nl = [-tg.y, tg.x, 0]; ns = nl * sd
					-- -Y (the front with the entrance) faces the street, or away from it
					yAx = if (sd == 1 and ca.sAwayL) or (sd == -1 and ca.sAwayR) then -ns else ns
					xAx = normalize (cross yAx [0, 0, 1])
					ctr = pm[1] + ns * (ca.sDist * gm + dM * gm / 2.0)
					ctr.z = src.pos.z
					tm = matrix3 xAx yAx [0, 0, 1] ctr
					ring = undefined
					if ca.sMode != 1 and ang >= ca.sThr and not useInst then
					(
						-- curved outline: the front follows the line, the back follows it at the building depth
						bl = if ca.sMode == 2 then 1.0 else ca.sBlend / 100.0
						n = amax #(2, (wM / (amax #(1.0, src.bBay)) + 0.5) as integer)
						front = #(); back = #()
						for i = 0 to n do
						(
							q = ITQ_PathAt path (d + wM * gm * i / n)
							cp = q[1] + ns * (ca.sDist * gm)
							sp = pm[1] + ns * (ca.sDist * gm) + tg * (wM * gm * (i as float / n - 0.5))
							append front (sp + (cp - sp) * bl)
							cp = q[1] + ([-q[2].y, q[2].x, 0] * sd) * (ca.sDist * gm + dM * gm)
							sp = sp + ns * (dM * gm)
							append back (sp + (cp - sp) * bl)
						)
						(for i = back.count to 1 by -1 do append front back[i])
						local itm = inverse tm; ring = #()
						for p in front do (local v = (p * itm) / gm; append ring [v.x, v.y, 0])
					)
					append lots #(tm, wM, dM, fl, fc, sy, ring)
					d += wM * gm + ca.sGap * gm
				)
			)
		)
		with redraw off
		(
			prev = for o in ca.sBld where o != undefined and isValidNode o collect o
			-- the street's own source stays first, so it keeps a place in the street
			if (findItem prev src) > 1 then (deleteItem prev (findItem prev src); insertItem src prev 1)
			for i = 1 to lots.count do
			(
				lt = lots[i]
				b = undefined
				if i <= prev.count then
				(
					-- an instance can't take its own sizes, a copy shouldn't follow by instancing
					fits = prev[i] == src or (areNodesInstances prev[i] src) == useInst
					if fits then b = prev[i]
				)
				if b == undefined then
				(
					b = if useInst then instance src else copy src
					b.name = uniqueName ((try (ca.sName) catch ("ITQ_Street")) + "_")
					setUserProp b "ITQ_StreetPart" true
				)
				if not useInst then
				(
					own = #()
					if ca.sFac then append own "bfacade"
					if ca.sSty then append own "bstyle"
					if lt[7] != undefined then (append own "bshape"; append own "bpts")
					if b != src then ITQ_StreetCopy src b (#("bw", "bd", "bfloors") + own)
					if b.bW != lt[2] then b.bW = lt[2]
					if b.bD != lt[3] then b.bD = lt[3]
					if b.bFloors != lt[4] then b.bFloors = lt[4]
					if ca.sFac and b.bFacade != lt[5] then b.bFacade = lt[5]
					if ca.sSty and b.bStyle != lt[6] then b.bStyle = lt[6]
					if lt[7] != undefined then (if b.bShape != 10 then b.bShape = 10; if not (ITQ_StreetSame (b.bPts as array) lt[7]) then b.bPts = lt[7])
				)
				else (try (if b.material != src.material then b.material = src.material) catch ())
				b.transform = lt[1]
				append res b
			)
			for o in prev where (findItem res o) == 0 and o != src do delete o
		)
		ca.sBld = res
		ca.sInfo = (res.count as string) + (if useInst then " buildings (instances of the original)" else " buildings (copies of the original)")
	) catch (format "ITQ Street: %\n" (getCurrentException()))
	ITQ_StreetBusy = false
	redrawViews()
	res.count
)
fn ITQ_StreetsOf o kind =
(
	local h, ca, res = #()
	for h in helpers do
	(
		ca = ITQ_SCA h
		if ca != undefined then
		(
			if kind == 1 then (if ca.sPath == o then append res ca)
			else (if ca.sSrc == o then append res ca)
		)
	)
	res
)
fn ITQ_StreetOnPath o =
(
	local ca
	for ca in (ITQ_StreetsOf o 1) do (if ca.sLive then (undo off (ITQ_StreetLayout ca)))
	ok
)
fn ITQ_StreetOnSrc o =
(
	local ca
	for ca in (ITQ_StreetsOf o 2) do (if ca.sLive then (undo off (ITQ_StreetLayout ca)))
	ok
)
fn ITQ_StreetWatch2 =
(
	local h, ca, ps = #(), ss = #()
	deleteAllChangeHandlers id:#ITQStreet2
	for h in helpers do
	(
		ca = ITQ_SCA h
		if ca != undefined then
		(
			if ca.sPath != undefined and isValidNode ca.sPath then appendIfUnique ps ca.sPath
			if ca.sSrc != undefined and isValidNode ca.sSrc then appendIfUnique ss ca.sSrc
		)
	)
	if ps.count > 0 then
	(
		when geometry ps changes id:#ITQStreet2 handleAt:#redrawViews o do ITQ_StreetOnPath o
		when transform ps changes id:#ITQStreet2 handleAt:#redrawViews o do ITQ_StreetOnPath o
	)
	if ss.count > 0 then
	(
		when parameters ss changes id:#ITQStreet2 handleAt:#redrawViews o do ITQ_StreetOnSrc o
	)
	ps.count + ss.count
)

-- the street object: a small helper that holds the placement settings only
ITQ_StreetCA = attributes ITQStreet
(
	parameters main rollout:roStreet
	(
		sSrc type:#node
		sPath type:#node
		sBld type:#nodeTab tabSizeVariable:true
		sName type:#string default:"ITQ_Street"
		sInfo type:#string default:""
		sBaseW type:#float default:0.0
		sBaseD type:#float default:0.0
		sBaseF type:#integer default:0
		sLive type:#boolean ui:chkLive default:true
		sSide type:#integer ui:ddSide default:3
		sDist type:#float ui:spDist default:6.0
		sGap type:#float ui:spGap default:3.0
		sMargin type:#float ui:spMargin default:2.0
		sAwayL type:#boolean ui:chkAwayL default:false
		sAwayR type:#boolean ui:chkAwayR default:false
		sMode type:#integer ui:ddMode default:1
		sBlend type:#float ui:spBlend default:50.0
		sThr type:#float ui:spThr default:4.0
		sFl type:#integer ui:spFl default:0
		sWv type:#float ui:spWv default:0.0
		sDv type:#float ui:spDv default:0.0
		sFac type:#boolean ui:chkFac default:false
		sSty type:#boolean ui:chkSty default:false
		sSeed type:#integer ui:spSeed default:1
	)
	rollout roStreet "ITQ Street (placement only)"
	(
		fn bldFilt o = classOf o == ITQ_Building and (getUserProp o "ITQ_StreetPart") != true
		fn shpFilt o = superClassOf o == Shape
		label l1 "The buildings are the original:" align:#left
		label l2 "edit the ORIGINAL building." align:#left
		label lSrc "" align:#left
		pickbutton pbSrc "Pick the original building" width:140 filter:bldFilt
		label lPath "" align:#left
		pickbutton pbPath "Pick the spline" width:140 filter:shpFilt
		dropdownlist ddSide "Sides of the line:" items:#("Left", "Right", "Both sides")
		spinner spDist "Distance from line:" type:#float range:[0,500,6] fieldwidth:45
		spinner spGap "Gap between:" type:#float range:[0,200,3] fieldwidth:45
		spinner spMargin "Start / end margin:" type:#float range:[0,1000,2] fieldwidth:45
		checkbox chkAwayL "Left side faces away"
		checkbox chkAwayR "Right side faces away"
		dropdownlist ddMode "On curves:" items:#("Keep straight", "Follow the curve", "Blend between both")
		spinner spBlend "Bend amount %:" type:#float range:[0,100,50] fieldwidth:45
		spinner spThr "Bend above (deg):" type:#float range:[0,90,4] fieldwidth:45
		label lV "Variation (0 = exact instances):" align:#left
		spinner spFl "Floors +/-:" type:#integer range:[0,50,0] fieldwidth:45
		spinner spWv "Width +/- %:" type:#float range:[0,80,0] fieldwidth:45
		spinner spDv "Depth +/- %:" type:#float range:[0,80,0] fieldwidth:45
		checkbox chkFac "Random facade type"
		checkbox chkSty "Random style"
		spinner spSeed "Seed:" type:#integer range:[1,99999,1] fieldwidth:45
		checkbox chkLive "Live update" checked:true
		button btnUpd "Update now" width:140
		button btnDet "Detach (keep as separate buildings)" width:140 height:30
		label lInfo "" align:#left
		fn showTxt =
		(
			lSrc.text = "Original: " + (if sSrc != undefined and isValidNode sSrc then (sSrc.name + (if (findItem (sBld as array) sSrc) > 0 then " (in the street)" else "")) else "(none)")
			lPath.text = "Spline: " + (if sPath != undefined and isValidNode sPath then sPath.name else "(none)")
			lInfo.text = sInfo
		)
		fn upd =
		(
			undo "ITQ Street" on ITQ_StreetLayout this
			if ITQ_StreetNeedWatch then (ITQ_StreetNeedWatch = false; try (ITQ_StreetWatch2()) catch ())
			showTxt()
		)
		on roStreet open do (try (ITQ_StreetWatch2()) catch (); showTxt())
		on pbSrc picked o do (sSrc = o; try (ITQ_StreetWatch2()) catch (); upd())
		on pbPath picked o do (sPath = o; try (ITQ_StreetWatch2()) catch (); upd())
		on ddSide selected v do upd()
		on spDist changed v do upd()
		on spGap changed v do upd()
		on spMargin changed v do upd()
		on chkAwayL changed v do upd()
		on chkAwayR changed v do upd()
		on ddMode selected v do upd()
		on spBlend changed v do upd()
		on spThr changed v do upd()
		on spFl changed v do upd()
		on spWv changed v do upd()
		on spDv changed v do upd()
		on chkFac changed v do upd()
		on chkSty changed v do upd()
		on spSeed changed v do upd()
		on btnUpd pressed do upd()
		on btnDet pressed do
		(
			local bs = #(), hn = undefined, okDet = false
			for o in sBld do (if o != undefined and isValidNode o then append bs o)
			if bs.count > 0 then okDet = queryBox ("Keep the " + (bs.count as string) + " buildings as separate buildings and remove the street?\n(They will no longer follow the original.)") title:"ITQ Street"
			if okDet then
			(
				undo "ITQ Street detach" on
				(
					hn = refs.dependentNodes (custAttributes.getOwner this) firstOnly:true
					for o in bs do (setUserProp o "ITQ_StreetPart" false; try (InstanceMgr.MakeObjectsUnique o #individual) catch ())
					sBld = #()
					if hn != undefined then delete hn
				)
				try (ITQ_StreetWatch2()) catch ()
				select bs
			)
		)
	)
)
-- makes a street from an original building and a spline; settings: #(side, dist, gap, margin, awayL, awayR, mode, blend, thr, fl, wv, dv, fac, sty, seed)
fn ITQ_StreetMake src pn st =
(
	local h = Point name:(uniqueName "ITQ_Street_") size:(units.decodeValue "3m") box:true cross:false centermarker:false wirecolor:(color 255 160 40)
	local ca
	h.pos = try (getKnotPoint pn 1 1) catch (pn.pos)
	custAttributes.add h.baseObject ITQ_StreetCA
	ca = ITQ_SCA h
	ca.sName = h.name
	ca.sSrc = src; ca.sPath = pn
	ca.sSide = st[1]; ca.sDist = st[2]; ca.sGap = st[3]; ca.sMargin = st[4]; ca.sAwayL = st[5]; ca.sAwayR = st[6]
	ca.sMode = st[7]; ca.sBlend = st[8]; ca.sThr = st[9]; ca.sFl = st[10]; ca.sWv = st[11]; ca.sDv = st[12]
	ca.sFac = st[13]; ca.sSty = st[14]; ca.sSeed = st[15]
	ITQ_StreetLayout ca
	ITQ_StreetWatch2()
	h
)

rollout ITQ_BScatter "ITQ Buildings along Spline" width:270
(
	local tpls = #(), pathNode = undefined
	fn shapeFilt o = superClassOf o == Shape
	group "1. Source"
	(
		button btnTpl "Use selected buildings" width:230 tooltip:"Select one or more ITQ Buildings: each new building copies one of them at random"
		label lTpl "No buildings chosen" align:#left
		pickbutton pbPath "Pick path spline" width:230 filter:shapeFilt
		label lPath "No spline" align:#left
	)
	group "2. Placement"
	(
		dropdownlist ddSide "Sides of the line:" items:#("Left", "Right", "Both sides") selection:3
		spinner spOff "Distance from line (m):" type:#float range:[0,500,6] fieldwidth:50
		spinner spGap "Gap between (m):" type:#float range:[0,200,3] fieldwidth:50
		spinner spStart "Start / end margin (m):" type:#float range:[0,1000,2] fieldwidth:50
		checkbox chkAwayL "Left side faces away"
		checkbox chkAwayR "Right side faces away"
	)
	group "3. On curves"
	(
		dropdownlist ddMode "Buildings:" items:#("Keep straight (take the direction only)", "Follow the curve", "Blend between both")
		spinner spBlend "Bend amount %:" type:#float range:[0,100,50] fieldwidth:50
		spinner spThr "Bend only above (deg):" type:#float range:[0,90,4] fieldwidth:50
	)
	group "4. Random variation"
	(
		spinner spFl "Floors +/-:" type:#integer range:[0,50,2] fieldwidth:50
		spinner spWv "Width +/- %:" type:#float range:[0,80,15] fieldwidth:50
		spinner spDv "Depth +/- %:" type:#float range:[0,80,10] fieldwidth:50
		checkbox chkFac "Random facade type"
		checkbox chkSty "Random style"
		spinner spSeed "Seed:" type:#integer range:[1,99999,1] fieldwidth:50
	)
	checkbox chkRep "Replace the previous result" checked:true
	button btnLive "Create live street (follows the original)" width:230 height:26 tooltip:"Copies of the original building along the spline. Edit the original: the street follows. Select the orange street box to change the placement"
	button btnGo "Create separate buildings" width:230 height:30
	label lRes "" align:#left

	on btnTpl pressed do
	(
		tpls = for o in selection where classOf o == ITQ_Building collect o
		lTpl.text = if tpls.count > 0 then ((tpls.count as string) + " building(s) chosen") else "Select ITQ Buildings first"
	)
	on pbPath picked obj do (pathNode = obj; lPath.text = obj.name)
	on btnLive pressed do
	(
		local h
		tpls = for o in tpls where isValidNode o collect o
		if tpls.count == 0 then messageBox "Choose the original building first (select it, then press Use selected buildings)." title:"ITQ Buildings"
		else if pathNode == undefined or not (isValidNode pathNode) then messageBox "Pick the path spline first." title:"ITQ Buildings"
		else
		(
			if tpls.count > 1 then messageBox "A live street repeats one building (the first chosen).\nFor a mix of different buildings use Create separate buildings." title:"ITQ Buildings"
			undo "ITQ live street" on (h = ITQ_StreetMake tpls[1] pathNode #(ddSide.selection, spOff.value, spGap.value, spStart.value, chkAwayL.checked, chkAwayR.checked, ddMode.selection, spBlend.value, spThr.value, spFl.value, spWv.value, spDv.value, chkFac.checked, chkSty.checked, spSeed.value))
			select h
			lRes.text = "Street: " + h.name + " (" + (ITQ_SCA h).sInfo + ")"
		)
	)
	on btnGo pressed do
	(
		local gm = units.decodeValue "1m", path, total, sides, sd, d, dEnd, tp, wM, dM, fl, pa, pb, pm, ang, tg, nl, ns, yAx, xAx, ctr, b, n, i, q, sp, cp, bl, ring, front, back, tm, mode, res = #(), facs = #(1, 2, 3, 5, 8, 9), live
		tpls = for o in tpls where isValidNode o collect o
		if tpls.count == 0 then messageBox "Choose the source building(s) first (select them, then press Use selected buildings)." title:"ITQ Buildings"
		else if pathNode == undefined or not (isValidNode pathNode) then messageBox "Pick the path spline first." title:"ITQ Buildings"
		else
		(
			seed spSeed.value
			if chkRep.checked then (local old = for o in objects where (getUserProp o "ITQ_Scatter") == true and (findItem tpls o) == 0 collect o; delete old)
			path = ITQ_SamplePath pathNode 1 (0.5 * gm)
			total = path[2][path[2].count]
			sides = if ddSide.selection == 1 then #(1) else if ddSide.selection == 2 then #(-1) else #(1, -1)
			mode = ddMode.selection
			undo "ITQ Buildings along Spline" on
			(
				with redraw off
				(
					for sd in sides do
					(
						d = spStart.value * gm; dEnd = total - spStart.value * gm; live = true
						while live do
						(
							tp = tpls[random 1 tpls.count]
							wM = tp.bW * (1.0 + (random (-spWv.value) spWv.value) / 100.0)
							dM = tp.bD * (1.0 + (random (-spDv.value) spDv.value) / 100.0)
							fl = amax #(1, tp.bFloors + (random (-spFl.value) spFl.value))
							if d + wM * gm > dEnd then live = false
							else
							(
								pa = ITQ_PathAt path d; pb = ITQ_PathAt path (d + wM * gm); pm = ITQ_PathAt path (d + wM * gm / 2.0)
								ang = acos (amax #(-1.0, amin #(1.0, dot pa[2] pb[2])))
								tg = pm[2]; nl = [-tg.y, tg.x, 0]; ns = nl * sd
								-- local frame: -Y faces the street (or away from it)
								yAx = if (sd == 1 and chkAwayL.checked) or (sd == -1 and chkAwayR.checked) then -ns else ns
								xAx = normalize (cross yAx [0, 0, 1])
								ctr = pm[1] + ns * (spOff.value * gm + dM * gm / 2.0)
								tm = matrix3 xAx yAx [0, 0, 1] ctr
								b = copy tp
								b.bW = wM; b.bD = dM; b.bFloors = fl; b.bSeed = random 1 99999
								if chkFac.checked then b.bFacade = facs[random 1 facs.count]
								if chkSty.checked then b.bStyle = random 1 6
								if mode == 1 or ang < spThr.value then
								(
									if b.bShape == 9 or b.bShape == 10 then b.bShape = 1
									b.transform = tm
								)
								else
								(
									-- curved outline: the front follows the line, the back follows it at the building depth
									bl = if mode == 2 then 1.0 else spBlend.value / 100.0
									n = amax #(2, (wM / (amax #(1.0, tp.bBay)) + 0.5) as integer)
									front = #(); back = #()
									for i = 0 to n do
									(
										q = ITQ_PathAt path (d + wM * gm * i / n)
										cp = q[1] + ns * (spOff.value * gm)
										sp = pm[1] + ns * (spOff.value * gm) + tg * (wM * gm * (i as float / n - 0.5))
										append front (sp + (cp - sp) * bl)
										cp = q[1] + ([-q[2].y, q[2].x, 0] * sd) * (spOff.value * gm + dM * gm)
										sp = sp + ns * (dM * gm)
										append back (sp + (cp - sp) * bl)
									)
									(for i = back.count to 1 by -1 do append front back[i]); ring = front
									b.transform = tm
									b.bShape = 10
									(local itm = inverse tm, bp = #(); for p in ring do (local v = (p * itm) / gm; append bp [v.x, v.y, 0]); b.bPts = bp)
								)
								b.name = uniqueName "ITQ_Building_"
								setUserProp b "ITQ_Scatter" true
								append res b
								d += wM * gm + spGap.value * gm
							)
						)
					)
				)
			)
			select res
			redrawViews()
			lRes.text = (res.count as string) + " buildings created"
		)
	)
)
fn ITQ_BuildingScatterOpen =
(
	if ITQ_Open != undefined then ITQ_Open ITQ_BScatter w:270
	else (try (destroyDialog ITQ_BScatter) catch (); createDialog ITQ_BScatter width:270 style:#(#style_titlebar, #style_border, #style_sysmenu))
)
macroScript ITQ_BuildingScatter_MS category:"ITQAN Tools" buttonText:"Buildings on Spline" tooltip:"Place ITQ Buildings along a spline (streets, cities)"
( ITQ_BuildingScatterOpen() )

callbacks.removeScripts id:#ITQ_StreetCB
callbacks.addScript #filePostOpen "try (ITQ_StreetWatch()) catch (); try (ITQ_StreetWatch2()) catch ()" id:#ITQ_StreetCB
callbacks.addScript #systemPostReset "try (ITQ_StreetWatch()) catch ()" id:#ITQ_StreetCB
-- undo / redo: the Floors rollout reads its values again (they live in the per-floor list, not in bound parameters)
fn ITQ_FloorsUndoRefresh = (try (if ITQ_FloorsUIRef != undefined then (ITQ_FloorsUIRef.fillList(); ITQ_FloorsUIRef.refresh())) catch ())
callbacks.removeScripts id:#ITQ_FloorsUndo
callbacks.addScript #sceneUndo "ITQ_FloorsUndoRefresh()" id:#ITQ_FloorsUndo
callbacks.addScript #sceneRedo "ITQ_FloorsUndoRefresh()" id:#ITQ_FloorsUndo

try (ITQ_StreetWatch2()) catch ()
