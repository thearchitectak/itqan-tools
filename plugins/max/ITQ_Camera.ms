-- ITQAN Tools | Camera tools: create from view, eye height, vertical correction, focal and aspect presets
global ITQ_CameraTools

fn ITQ_SetProp obj names val =
(
	local done = false
	for n in names while not done do
	(
		if isProperty obj n then (try (setProperty obj n val; done = true) catch ())
	)
	done
)

fn ITQ_SelCam =
(
	local c = undefined
	for o in selection where superClassOf o == camera do (c = o; exit)
	if c == undefined then (local v = viewport.getCamera(); if v != undefined then c = v)
	c
)

fn ITQ_SetEyeHeight cam hCm =
(
	if cam == undefined then return false
	local u = units.decodeValue "1cm"
	local dz = hCm * u - cam.pos.z
	local t = try (cam.target) catch undefined
	cam.pos.z = hCm * u
	if t != undefined then t.pos.z += dz
	true
)

fn ITQ_CamFromView eyeH:160.0 =
(
	if viewport.getType() == #view_camera then (local v = viewport.getCamera(); if v != undefined then return v)
	local tm = inverse (getViewTM())
	local cam = undefined
	try (cam = Physical()) catch (cam = Freecamera())
	cam.transform = tm
	cam.name = uniqueName "ITQ_Cam_"
	local tgt = undefined
	try (cam.targeted = true; tgt = cam.target) catch ()
	try (cam.fov = viewport.getFOV()) catch ()
	if eyeH > 0 then ITQ_SetEyeHeight cam eyeH
	ITQ_SetProp cam #(#auto_vertical_tilt_correction, #vertical_tilt_correction_auto) true
	try (viewport.setCamera cam) catch ()
	select cam
	cam
)

fn ITQ_LevelCam cam =
(
	if cam == undefined then return false
	local t = try (cam.target) catch undefined
	if t != undefined then (t.pos.z = cam.pos.z; return true)
	local tm = cam.transform
	local fwd = -tm.row3
	fwd.z = 0
	if length fwd < 1e-5 then return false
	fwd = normalize fwd
	local up = [0, 0, 1]
	local rgt = normalize (cross fwd up)
	local p = cam.pos
	cam.transform = matrix3 rgt up (-fwd) p
	true
)

fn ITQ_VerticalCorrect cam =
(
	if cam == undefined then return false
	if ITQ_SetProp cam #(#auto_vertical_tilt_correction, #vertical_tilt_correction_auto) true then return true
	-- Corona / V-Ray physical cameras: fall back to levelling
	ITQ_LevelCam cam
)

fn ITQ_SetFocal cam mm =
(
	if cam == undefined then return false
	if ITQ_SetProp cam #(#focal_length_mm, #focal_length) mm then return true
	-- standard cameras use FOV: fov = 2*atan(film/2f)
	local film = try (getRendApertureWidth()) catch 36.0
	local done = false
	try (cam.fov = 2.0 * atan (film / (2.0 * mm)); done = true) catch ()
	done
)

fn ITQ_SetAspect w h =
(
	renderWidth = w
	renderHeight = h
	try (renderSceneDialog.update()) catch ()
	displaySafeFrames = true
	completeRedraw()
)

rollout ITQ_CameraTools "ITQ Camera Tools" width:240
(
	group "Create"
	(
		spinner spEye "Eye height (cm):" range:[0,10000,160] type:#float fieldwidth:50
		button btnNew "Camera from view" width:200
		button btnEye "Apply eye height" width:200
	)
	group "Correction"
	(
		button btnVert "Vertical correction (2-point)" width:200
		button btnLevel "Level camera" width:200
	)
	group "Focal length (mm)"
	(
		button f16 "16" across:6 width:32
		button f20 "20" width:32
		button f24 "24" width:32
		button f28 "28" width:32
		button f35 "35" width:32
		button f50 "50" width:32
	)
	group "Render aspect"
	(
		button a169 "16:9" across:4 width:46
		button a43 "4:3" width:46
		button a32 "3:2" width:46
		button a11 "1:1" width:46
		button a45 "4:5 portrait" across:2 width:96
		button a916 "9:16 portrait" width:96
		spinner spLong "Long side (px):" range:[100,20000,2000] type:#integer fieldwidth:50
	)
	group "Composition guides"
	(
		dropdownlist ddG items:#("Rule of thirds", "Golden ratio", "Diagonals", "Golden triangles", "Center + thirds")
		colorpicker cpG "Color:" color:(color 255 200 40) across:2
		checkbutton cbG "Show" width:80
	)
	label lbl "" align:#left

	fn getCam = (local c = ITQ_SelCam(); if c == undefined then lbl.text = "Select a camera first"; c)
	fn asp w h = (local L = spLong.value; if w >= h then ITQ_SetAspect L (L * h / w) else ITQ_SetAspect (L * w / h) L; lbl.text = (renderWidth as string) + " x " + (renderHeight as string))

	on btnNew pressed do (local c = ITQ_CamFromView eyeH:spEye.value; lbl.text = "Created: " + c.name)
	on btnEye pressed do (local c = getCam(); if ITQ_SetEyeHeight c spEye.value then lbl.text = "Height set")
	on btnVert pressed do (local c = getCam(); if ITQ_VerticalCorrect c then lbl.text = "Verticals corrected")
	on btnLevel pressed do (local c = getCam(); if ITQ_LevelCam c then lbl.text = "Camera levelled")
	on f16 pressed do ITQ_SetFocal (getCam()) 16
	on f20 pressed do ITQ_SetFocal (getCam()) 20
	on f24 pressed do ITQ_SetFocal (getCam()) 24
	on f28 pressed do ITQ_SetFocal (getCam()) 28
	on f35 pressed do ITQ_SetFocal (getCam()) 35
	on f50 pressed do ITQ_SetFocal (getCam()) 50
	on a169 pressed do asp 16 9
	on a43 pressed do asp 4 3
	on a32 pressed do asp 3 2
	on a11 pressed do asp 1 1
	on a45 pressed do asp 4 5
	on a916 pressed do asp 9 16
	on ddG selected i do (ITQ_GuideType = i; completeRedraw())
	on cpG changed c do (ITQ_GuideColor = c; completeRedraw())
	on cbG changed s do (ITQ_GuideType = ddG.selection; ITQ_GuideColor = cpG.color; ITQ_ToggleGuides state:s; displaySafeFrames = true)
	on ITQ_CameraTools open do (try (cbG.state = ITQ_GuidesOn; ddG.selection = ITQ_GuideType) catch ())
)
