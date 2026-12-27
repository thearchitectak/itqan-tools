-- ITQAN Tools | Launcher panel and macroScripts (Customize > Toolbars > Category "ITQAN Tools")
-- Supported: 3ds Max 2016 - 2027 (any renderer: Corona, V-Ray, Arnold, Scanline)
global ITQ_Launcher
global ITQ_Version
global ITQ_LicName
global ITQ_NewBuilding
global ITQ_BuildingScatterOpen
global ITQ_InteriorOpen
global ITQ_SiteOpen, ITQ_BuildingInteriorOpen, ITQ_ExtrasOpen
global ITQ_CheckMatStartup, ITQ_SetMatLibrary
global ITQ_ROOT, ITQ_SYNC_ONLY
-- the startup script of the material library, written as UTF-8 with BOM so folder names in Arabic (or any
-- language) stay correct; an ANSI file turns them into "????" and the library is not found
fn ITQ_WriteUtf8 p txt =
(
	local res = true
	try ((dotNetClass "System.IO.File").WriteAllText p txt (dotNetObject "System.Text.UTF8Encoding" true)) catch (res = false)
	res
)
fn ITQ_SetMatLibrary =
(
	local d = getSavePath caption:"ITQAN material library folder (the one holding ITQAN_Materials_Setup.ms)", s, txt
	if d == undefined then return false
	if d[d.count] != "\\" then d += "\\"
	if not (doesFileExist (d + "ITQAN_Materials_Setup.ms")) then (messageBox ("ITQAN_Materials_Setup.ms is not in:\n" + d) title:"ITQAN Tools"; return false)
	s = (getDir #userStartupScripts) + "\\ITQAN_Materials_Startup.ms"
	txt = "-- ITQAN Tools: syncs the ITQAN material library when 3ds Max starts (UTF-8)\r\nglobal ITQ_ROOT = @\"" + d + "\"\r\nglobal ITQ_SYNC_ONLY = true\r\nif doesFileExist (ITQ_ROOT + \"ITQAN_Materials_Setup.ms\") do (try (fileIn (ITQ_ROOT + \"ITQAN_Materials_Setup.ms\")) catch (format \"ITQAN: sync failed\\n\"))\r\n"
	if ITQ_WriteUtf8 s txt then
	(
		ITQ_ROOT = d
		ITQ_SYNC_ONLY = true
		try (fileIn (d + "ITQAN_Materials_Setup.ms")) catch ()
		messageBox ("Material library set:\n" + d) title:"ITQAN Tools"
		true
	)
	else (messageBox ("Could not write:\n" + s) title:"ITQAN Tools"; false)
)
-- at startup: a library path with "?" in it (written in the wrong encoding) or a missing folder
fn ITQ_CheckMatStartup =
(
	local s = (getDir #userStartupScripts) + "\\ITQAN_Materials_Startup.ms", f, ln, bad = false
	if not (doesFileExist s) then return false
	if ITQ_ROOT != undefined and (doesFileExist (ITQ_ROOT + "ITQAN_Materials_Setup.ms")) then return false
	f = openFile s
	if f != undefined then (while not (eof f) do (ln = readLine f; if (findString ln "ITQ_ROOT") != undefined and (findString ln "?") != undefined then bad = true); close f)
	if bad or ITQ_ROOT != undefined then format "ITQAN Tools: the material library folder was not found (%). Open the ITQAN launcher > Material library folder... to set it again.\n" (if ITQ_ROOT != undefined then ITQ_ROOT else "?")
	bad
)
global ITQ_NewRoad
global ITQ_NewTerrain
global ITQ_NewWater
global ITQ_NewHorizon
if ITQ_Version == undefined then ITQ_Version = "1.0"
global ITQ_PlanBuildOpen
global ITQ_DrawingsOpen

-- every ITQAN window opens as a floater: drag its edges to make it bigger or smaller, it scrolls when it is
-- shorter than its content (mouse wheel or drag the empty part up and down)
global ITQ_FloaterList = #()
fn ITQ_Open r w:240 =
(
	local k, f, mx, h
	for k = ITQ_FloaterList.count to 1 by -1 where ITQ_FloaterList[k][1] == r.name do (try (closeRolloutFloater ITQ_FloaterList[k][2]) catch (); deleteItem ITQ_FloaterList k)
	try (destroyDialog r) catch ()
	mx = try (((getMAXWindowSize()).y - 120) as integer) catch (800)
	local err = undefined
	try (if r.open then (try (removeRollout r) catch ()); try (destroyDialog r) catch ()) catch ()
	f = newRolloutFloater r.title (w + 26) mx
	try (addRollout r f) catch (err = getCurrentException())
	if err != undefined or not r.open then
	(
		-- the floater could not take the tool: open it as a normal window, and show why
		try (closeRolloutFloater f) catch ()
		format "ITQ_Open % could not open in a floater: %\n" r.name err
		try (destroyDialog r) catch ()
		createDialog r (w + 10) style:#(#style_titlebar, #style_border, #style_sysmenu, #style_minimizebox)
		return undefined
	)
	-- as tall as the tool (no more than the Max window)
	h = try (r.height + 52) catch (mx)
	try (f.size = [w + 26, amax #(140, amin #(mx, h))]) catch ()
	append ITQ_FloaterList #(r.name, f)
	f
)

-- loads ITQ_Building.ms on demand; shows the exact error if it cannot load
fn ITQ_EnsureBuilding =
(
	if ITQ_NewBuilding != undefined and ITQ_BuildingScatterOpen != undefined then return true
	local p = (getDir #userScripts) + "\\ITQAN\\ITQ_Building.ms"
	if not (doesFileExist p) then (messageBox ("File not found:\n" + p) title:"ITQ Building"; return false)
	local err = undefined
	try (fileIn p) catch (err = getCurrentException())
	if err != undefined then
	(
		messageBox ("ITQ_Building.ms could not load:\n\n" + err + "\n\nSend a screenshot of this message to ITQAN support.") title:"ITQ Building"
		return false
	)
	ITQ_NewBuilding != undefined
)

-- loads ITQ_Interior.ms on demand (and the building, whose floors it divides)
fn ITQ_EnsureInterior =
(
	if ITQ_InteriorOpen != undefined then return true
	ITQ_EnsureBuilding()
	local p = (getDir #userScripts) + "\\ITQAN\\ITQ_Interior.ms"
	if not (doesFileExist p) then (messageBox ("File not found:\n" + p) title:"ITQ Interior"; return false)
	local err = undefined
	try (fileIn p) catch (err = getCurrentException())
	if err != undefined then
	(
		messageBox ("ITQ_Interior.ms could not load:\n\n" + err + "\n\nSend a screenshot of this message to ITQAN support.") title:"ITQ Interior"
		return false
	)
	ITQ_InteriorOpen != undefined
)

-- loads ITQ_Environment.ms on demand; shows the exact error if it cannot load
fn ITQ_EnsureEnv =
(
	if ITQ_NewRoad != undefined and ITQ_NewHorizon != undefined then return true
	local p = (getDir #userScripts) + "\\ITQAN\\ITQ_Environment.ms"
	if not (doesFileExist p) then (messageBox ("File not found:\n" + p) title:"ITQ Environment"; return false)
	local err = undefined
	try (fileIn p) catch (err = getCurrentException())
	if err != undefined then
	(
		messageBox ("ITQ_Environment.ms could not load:\n\n" + err + "\n\nSend a screenshot of this message to ITQAN support.") title:"ITQ Environment"
		return false
	)
	ITQ_NewRoad != undefined
)

fn ITQ_AddFloorGen =
(
	local objs = for o in selection where superClassOf o == GeometryClass collect o
	if objs.count == 0 then (messageBox "Select a flat floor object (Plane or Editable Poly) first." title:"ITQ Floor Generator"; return false)
	undo "ITQ Floor Generator" on for o in objs do addModifier o (ITQ_FloorGenerator())
	max modify mode
	true
)

rollout ITQ_Launcher "ITQAN Tools" width:220
(
	label lTitle "ITQAN Tools for 3ds Max"
	label lVer "" 
	label lSup "3ds Max 2016 - 2027" 
	button bFloor "Floor Generator (modifier)" width:190 height:26
	button bBuild "Building Generator" width:190 height:26
	button bReady "Ready buildings" width:190 height:26 tooltip:"A ready building (villa, tower, mosque, school, gas station ...) in the style you choose; every setting stays editable"
	button bDesc "Building from a description file" width:190 height:26 tooltip:"Build from an .itqb description file (the base of the building-from-pictures tool), or save a building to one"
	button bScat "Buildings along Spline" width:190 height:26
	button bInt "Interior (rooms, CAD plans)" width:190 height:26 tooltip:"Divide the floors of an ITQ Building or a CAD plan into rooms"
	button bPlan "Building from CAD plans (DXF)" width:190 height:26 tooltip:"A whole building (walls, openings, slabs, stairs, classic or modern facade) from plans drawn on the ITQ layers and saved as DXF"
	button bDrw "2D Elevations & Sections" width:190 height:26 tooltip:"Hidden-line elevations and hatched sections of the model, as splines and DXF for the shop drawings"
	group "For a picked ITQ Building"
	(
		button bSiteT "Site & landscape" width:190 height:24 tooltip:"Plot, garden, pool, fence, trees, sloping ground, models"
		button bIntT "Rooms inside this building" width:190 height:24 tooltip:"Rooms on the floors of the picked building, seen through its windows. For full interior design use Interior (rooms, CAD plans)"
		button bExtT "Sign, domes, minarets, bells" width:190 height:24 tooltip:"Sign, inscription band, domes, minarets and bell towers"
	)
	group "City & Environment"
	(
		button bRoad "Road from Spline" width:190 height:26 tooltip:"Select a spline first (Line / Editable Spline)"
		button bTerr "Terrain & Mountains" width:190 height:26
		button bWater "Water (lake / sea / river)" width:190 height:26 tooltip:"Select a spline first: closed = lake / sea, open = river"
		button bHor "Horizon & City Edge" width:190 height:26 tooltip:"Distant skyline, tree belt and mountains around the scene"
	)
	button bCam "Camera Tools + Guides" width:190 height:26
	button bRand "Randomizer" width:190 height:26
	button bRen "Batch Rename" width:190 height:26
	button bScene "Scene Tools" width:190 height:26
	button bViz "Send to ITQAN Viz" width:190 height:26
	button bMatLib "Material library folder..." width:190 height:22 tooltip:"Point to the ITQAN material library (folder names in Arabic are kept)"
	hyperlink hl "itqan tools website" address:"https://itqan-tools.pages.dev" align:#center
	button bUn "Uninstall" width:90 align:#right
	on ITQ_Launcher open do
	(
		lVer.text = "v" + ITQ_Version + (if ITQ_LicName != undefined and ITQ_LicName != "" then " - " + ITQ_LicName else "")
	)
	on bFloor pressed do ITQ_AddFloorGen()
	on bBuild pressed do (if ITQ_EnsureBuilding() then ITQ_NewBuilding())
	on bReady pressed do (if ITQ_EnsureBuilding() and ITQ_ReadyOpen != undefined then ITQ_ReadyOpen() else messageBox "ITQ_BuildingTools.ms is not loaded." title:"ITQAN Tools")
	on bDesc pressed do (if ITQ_EnsureBuilding() and ITQ_DescOpen != undefined then ITQ_DescOpen() else messageBox "ITQ_BuildingTools.ms is not loaded." title:"ITQAN Tools")
	on bScat pressed do (if ITQ_EnsureBuilding() then ITQ_BuildingScatterOpen())
	on bInt pressed do (if ITQ_EnsureInterior() then ITQ_InteriorOpen())
	on bPlan pressed do (if ITQ_PlanBuildOpen != undefined then ITQ_PlanBuildOpen() else messageBox "ITQ_PlanBuild.ms is not loaded." title:"ITQAN Tools")
	on bDrw pressed do (if ITQ_DrawingsOpen != undefined then ITQ_DrawingsOpen() else messageBox "ITQ_Drawings.ms is not loaded." title:"ITQAN Tools")
	on bSiteT pressed do (if ITQ_SiteOpen != undefined then ITQ_SiteOpen() else messageBox "ITQ_BuildingTools.ms is not loaded." title:"ITQAN Tools")
	on bIntT pressed do (if ITQ_BuildingInteriorOpen != undefined then ITQ_BuildingInteriorOpen() else messageBox "ITQ_BuildingTools.ms is not loaded." title:"ITQAN Tools")
	on bExtT pressed do (if ITQ_ExtrasOpen != undefined then ITQ_ExtrasOpen() else messageBox "ITQ_BuildingTools.ms is not loaded." title:"ITQAN Tools")
	on bRoad pressed do (if ITQ_EnsureEnv() then undo "ITQ Road" on ITQ_NewRoad())
	on bTerr pressed do (if ITQ_EnsureEnv() then undo "ITQ Terrain" on ITQ_NewTerrain())
	on bWater pressed do (if ITQ_EnsureEnv() then undo "ITQ Water" on ITQ_NewWater())
	on bHor pressed do (if ITQ_EnsureEnv() then undo "ITQ Horizon" on ITQ_NewHorizon())
	on bCam pressed do ITQ_Open ITQ_CameraTools
	on bRand pressed do ITQ_Open ITQ_Randomizer
	on bRen pressed do ITQ_Open ITQ_Rename
	on bScene pressed do ITQ_Open ITQ_SceneTools
	on bViz pressed do ITQ_Open ITQ_VizPanel w:220
	on bMatLib pressed do ITQ_SetMatLibrary()
	on bUn pressed do
	(
		if queryBox "Remove ITQAN Tools? Max must be restarted after this.\nScenes that use ITQ Floor Generator will show a missing plugin." title:"ITQAN Tools" then
		(
			local su = (getDir #userStartupScripts) + "\\"
			deleteFile (su + "ITQAN_Tools_Startup.ms")
			deleteFile (su + "ITQAN_PM_Startup.ms")
			-- the material library sync belongs to the material library: asked separately
			if doesFileExist (su + "ITQAN_Materials_Startup.ms") and queryBox "Also stop syncing the ITQAN material library when 3ds Max starts?" title:"ITQAN Tools" then
				deleteFile (su + "ITQAN_Materials_Startup.ms")
			messageBox "Removed. Restart 3ds Max." title:"ITQAN Tools"
		)
	)
)

macroScript ITQ_Launcher_MS category:"ITQAN Tools" buttonText:"ITQAN" tooltip:"ITQAN Tools launcher"
( ITQ_Open ITQ_Launcher w:220 )
macroScript ITQ_FloorGen_MS category:"ITQAN Tools" buttonText:"Floor Gen" tooltip:"Add ITQ Floor Generator to the selection"
( ITQ_AddFloorGen() )
macroScript ITQ_Camera_MS category:"ITQAN Tools" buttonText:"Camera" tooltip:"ITQ Camera Tools"
( ITQ_Open ITQ_CameraTools )
macroScript ITQ_Guides_MS category:"ITQAN Tools" buttonText:"Guides" tooltip:"Toggle composition guides"
( ITQ_ToggleGuides(); displaySafeFrames = true )
macroScript ITQ_Random_MS category:"ITQAN Tools" buttonText:"Random" tooltip:"ITQ Randomizer"
( ITQ_Open ITQ_Randomizer )
macroScript ITQ_Rename_MS category:"ITQAN Tools" buttonText:"Rename" tooltip:"ITQ Batch Rename"
( ITQ_Open ITQ_Rename )
macroScript ITQ_Scene_MS category:"ITQAN Tools" buttonText:"Scene" tooltip:"ITQ Scene Tools"
( ITQ_Open ITQ_SceneTools )
macroScript ITQ_Ready_MS category:"ITQAN Tools" buttonText:"Ready" tooltip:"ITQ Ready buildings"
(
	on execute do (if ITQ_ReadyOpen != undefined then ITQ_ReadyOpen())
)
macroScript ITQ_Site_MS category:"ITQAN Tools" buttonText:"Site" tooltip:"ITQ Site: site & landscape of the selected ITQ Building"
(
	on execute do (if ITQ_SiteOpen != undefined then ITQ_SiteOpen())
)
macroScript ITQ_BldInterior_MS category:"ITQAN Tools" buttonText:"Bld Interior" tooltip:"Rooms on the floors of the selected ITQ Building"
(
	on execute do (if ITQ_BuildingInteriorOpen != undefined then ITQ_BuildingInteriorOpen())
)
macroScript ITQ_Extras_MS category:"ITQAN Tools" buttonText:"Extras" tooltip:"Sign, domes, minarets and bells of the selected ITQ Building"
(
	on execute do (if ITQ_ExtrasOpen != undefined then ITQ_ExtrasOpen())
)

macroScript ITQ_Drawings_MS category:"ITQAN Tools" buttonText:"2D Draw" tooltip:"ITQ: 2D elevations and sections from the model"
(
	on execute do (if ITQ_DrawingsOpen != undefined then ITQ_DrawingsOpen())
)
macroScript ITQ_PlanBuild_MS category:"ITQAN Tools" buttonText:"CAD Build" tooltip:"ITQ: a building from CAD plans (DXF)"
(
	on execute do (if ITQ_PlanBuildOpen != undefined then ITQ_PlanBuildOpen())
)
