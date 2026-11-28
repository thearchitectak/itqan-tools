-- ITQAN Tools | Launcher panel and macroScripts (Customize > Toolbars > Category "ITQAN Tools")
-- Supported: 3ds Max 2016 - 2027 (any renderer: Corona, V-Ray, Arnold, Scanline)
global ITQ_Launcher
global ITQ_Version
global ITQ_LicName
if ITQ_Version == undefined then ITQ_Version = "1.0"

fn ITQ_Open r w:240 =
(
	try (destroyDialog r) catch ()
	createDialog r width:w style:#(#style_titlebar, #style_border, #style_sysmenu, #style_minimizebox)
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
	button bCam "Camera Tools + Guides" width:190 height:26
	button bRand "Randomizer" width:190 height:26
	button bRen "Batch Rename" width:190 height:26
	button bScene "Scene Tools" width:190 height:26
	button bViz "Send to ITQAN Viz" width:190 height:26
	hyperlink hl "itqan tools website" address:"https://itqan-tools.pages.dev" align:#center
	button bUn "Uninstall" width:90 align:#right
	on ITQ_Launcher open do
	(
		lVer.text = "v" + ITQ_Version + (if ITQ_LicName != undefined and ITQ_LicName != "" then " - " + ITQ_LicName else "")
	)
	on bFloor pressed do ITQ_AddFloorGen()
	on bBuild pressed do ITQ_NewBuilding()
	on bCam pressed do ITQ_Open ITQ_CameraTools
	on bRand pressed do ITQ_Open ITQ_Randomizer
	on bRen pressed do ITQ_Open ITQ_Rename
	on bScene pressed do ITQ_Open ITQ_SceneTools
	on bViz pressed do ITQ_Open ITQ_VizPanel w:220
	on bUn pressed do
	(
		if queryBox "Remove ITQAN Tools? Max must be restarted after this.\nScenes that use ITQ Floor Generator will show a missing plugin." title:"ITQAN Tools" then
		(
			deleteFile ((getDir #userStartupScripts) + "\\ITQAN_Tools_Startup.ms")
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
