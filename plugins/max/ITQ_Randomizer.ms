-- ITQAN Tools | Randomize transforms, material IDs, UV offsets and wire colors of the selection
-- Supported: 3ds Max 2016 - 2027 (any renderer: Corona, V-Ray, Arnold, Scanline)
global ITQ_Randomizer

rollout ITQ_Randomizer "ITQ Randomizer" width:240
(
	group "Rotation (deg, +/-)"
	(
		spinner rX "X:" range:[0,180,0] fieldwidth:40 across:3
		spinner rY "Y:" range:[0,180,0] fieldwidth:40
		spinner rZ "Z:" range:[0,180,15] fieldwidth:40
	)
	group "Scale (%)"
	(
		spinner sMin "Min:" range:[1,1000,90] fieldwidth:40 across:2
		spinner sMax "Max:" range:[1,1000,110] fieldwidth:40
		checkbox sUni "Uniform" checked:true
	)
	group "Position jitter (+/-)"
	(
		spinner pX "X:" range:[0,100000,0] type:#worldunits fieldwidth:40 across:3
		spinner pY "Y:" range:[0,100000,0] type:#worldunits fieldwidth:40
		spinner pZ "Z:" range:[0,100000,0] type:#worldunits fieldwidth:40
	)
	group "Materials and mapping"
	(
		checkbox cID "Random Material ID" across:2
		spinner sID "Count:" range:[1,100,4] type:#integer fieldwidth:30
		checkbox cUV "Random UV offset (UVW XForm)"
		checkbox cWire "Random wire color" checked:true
	)
	spinner sSeed "Seed:" range:[0,999999,1] type:#integer fieldwidth:60 across:2
	button bSeed "New seed" width:80
	button bGo "Apply to selection" width:200 height:28
	label lbl "" align:#left

	on bSeed pressed do sSeed.value = random 1 999999
	on bGo pressed do
	(
		local objs = selection as array
		if objs.count == 0 then (lbl.text = "Nothing selected"; return OK)
		seed sSeed.value
		undo "ITQ Randomize" on
		(
			for o in objs do
			(
				local ang = eulerAngles (random (-rX.value) rX.value) (random (-rY.value) rY.value) (random (-rZ.value) rZ.value)
				local p = o.pos
				in coordsys local (rotate o ang)
				o.pos = p
				local a = (random sMin.value sMax.value) / 100.0
				local sc = if sUni.checked then [a, a, a] else [(random sMin.value sMax.value) / 100.0, (random sMin.value sMax.value) / 100.0, (random sMin.value sMax.value) / 100.0]
				o.scale = [o.scale.x * sc.x, o.scale.y * sc.y, o.scale.z * sc.z]
				o.pos += [random (-pX.value) pX.value, random (-pY.value) pY.value, random (-pZ.value) pZ.value]
				if cID.checked and superClassOf o == GeometryClass then
				(
					local m = Materialmodifier()
					m.materialID = random 1 sID.value
					addModifier o m
				)
				if cUV.checked and superClassOf o == GeometryClass then
				(
					local x = UVW_Xform()
					x.U_Offset = random 0.0 1.0
					x.V_Offset = random 0.0 1.0
					addModifier o x
				)
				if cWire.checked then o.wirecolor = color (random 40 255) (random 40 255) (random 40 255)
			)
		)
		lbl.text = (objs.count as string) + " objects randomized"
	)
)
