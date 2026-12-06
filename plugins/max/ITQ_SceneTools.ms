-- ITQAN Tools | Everyday scene helpers: drop to floor, pivots, reset xform, missing maps, cleanup
-- Supported: 3ds Max 2016 - 2027 (any renderer: Corona, V-Ray, Arnold, Scanline)
global ITQ_SceneTools

fn ITQ_DropToFloor objs =
(
	for o in objs where superClassOf o == GeometryClass do
	(
		local zMin = o.min.z
		local best = 0.0
		local found = false
		local others = for g in geometry where g != o and not (isKindOf g TargetObject) and not g.isHidden collect g
		local r = ray [o.center.x, o.center.y, zMin + 0.001] [0, 0, -1]
		for g in others do
		(
			local hit = try (intersectRay g r) catch undefined
			if hit != undefined then
			(
				local d = zMin - hit.pos.z
				if d >= -0.001 and (not found or d < best) then (best = d; found = true)
			)
		)
		if found then o.pos.z -= best else o.pos.z -= zMin
	)
)

fn ITQ_MissingMaps =
(
	local miss = #()
	for b in getClassInstances BitmapTexture do
	(
		local f = b.filename
		if f != undefined and f != "" and not doesFileExist f then appendIfUnique miss f
	)
	miss
)

rollout ITQ_SceneTools "ITQ Scene Tools" width:240
(
	group "Objects"
	(
		button bDrop "Drop to floor / surface" width:200
		button bPivBot "Pivot to bottom center" width:200
		button bPivCen "Pivot to center" width:200
		button bReset "Reset XForm + collapse" width:200
	)
	group "Materials"
	(
		button bSelMat "Select objects with same material" width:200
		button bMiss "List missing maps" width:200
	)
	group "Cleanup"
	(
		button bEmptyLay "Delete empty layers" width:200
		button bZero "Delete zero-face meshes" width:200
	)
	label lbl "" align:#left height:30

	on bDrop pressed do (undo "ITQ Drop" on ITQ_DropToFloor (selection as array); lbl.text = "Dropped")
	on bPivBot pressed do
	(
		undo "ITQ Pivot" on for o in selection do o.pivot = [o.center.x, o.center.y, o.min.z]
		lbl.text = "Pivots moved"
	)
	on bPivCen pressed do (undo "ITQ Pivot" on for o in selection do o.pivot = o.center; lbl.text = "Pivots centered")
	on bReset pressed do
	(
		local n = 0
		undo "ITQ Reset" on for o in (selection as array) where superClassOf o == GeometryClass do
		(
			ResetXForm o
			convertToPoly o
			n += 1
		)
		lbl.text = (n as string) + " objects reset"
	)
	on bSelMat pressed do
	(
		local m = if selection.count > 0 then selection[1].material else undefined
		if m == undefined then (lbl.text = "Select an object with a material"; return OK)
		select (for o in objects where o.material == m collect o)
		lbl.text = (selection.count as string) + " objects use " + m.name
	)
	on bMiss pressed do
	(
		local miss = ITQ_MissingMaps()
		if miss.count == 0 then (lbl.text = "No missing maps"; return OK)
		clearListener()
		format "ITQ missing maps (%):\n" miss.count
		for f in miss do format "  %\n" f
		lbl.text = (miss.count as string) + " missing maps (see Listener, F11)"
		actionMan.executeAction 0 "40472"
	)
	on bEmptyLay pressed do
	(
		local n = 0
		for i = LayerManager.count - 1 to 1 by -1 do
		(
			local l = LayerManager.getLayer i
			local nodes
			l.nodes &nodes
			if nodes.count == 0 and (LayerManager.deleteLayerByName l.name) then n += 1
		)
		lbl.text = (n as string) + " empty layers deleted"
	)
	on bZero pressed do
	(
		local dead = for o in geometry where (try (o.mesh.numfaces == 0) catch false) collect o
		local n = dead.count
		undo "ITQ Cleanup" on delete dead
		lbl.text = (n as string) + " empty objects deleted"
	)
)
