-- ITQAN Tools | Batch rename the selection
-- Supported: 3ds Max 2016 - 2027 (any renderer: Corona, V-Ray, Arnold, Scanline)
global ITQ_Rename

rollout ITQ_Rename "ITQ Batch Rename" width:240
(
	edittext eBase "Base name:" text:"Object"
	checkbox cKeep "Keep original name as base"
	edittext ePre "Prefix:"
	edittext eSuf "Suffix:"
	group "Numbering"
	(
		checkbox cNum "Add numbers" checked:true
		spinner sStart "Start:" range:[0,99999,1] type:#integer fieldwidth:40 across:2
		spinner sPad "Digits:" range:[1,6,2] type:#integer fieldwidth:30
	)
	group "Find and replace"
	(
		edittext eFind "Find:"
		edittext eRep "Replace:"
	)
	dropdownlist dOrder "Order:" items:#("Selection order", "Left to right (X)", "Front to back (Y)", "Bottom to top (Z)", "Alphabetical")
	button bGo "Rename" width:200 height:28
	label lbl "" align:#left

	fn pad n d = (local s = n as string; while s.count < d do s = "0" + s; s)
	fn byX a b = (if a.pos.x < b.pos.x then -1 else if a.pos.x > b.pos.x then 1 else 0)
	fn byY a b = (if a.pos.y < b.pos.y then -1 else if a.pos.y > b.pos.y then 1 else 0)
	fn byZ a b = (if a.pos.z < b.pos.z then -1 else if a.pos.z > b.pos.z then 1 else 0)
	fn byN a b = (stricmp a.name b.name)

	on bGo pressed do
	(
		local objs = selection as array
		if objs.count == 0 then (lbl.text = "Nothing selected"; return OK)
		case dOrder.selection of
		(
			2: qsort objs byX
			3: qsort objs byY
			4: qsort objs byZ
			5: qsort objs byN
		)
		undo "ITQ Rename" on
		(
			local i = sStart.value
			for o in objs do
			(
				local b = if cKeep.checked then o.name else eBase.text
				if eFind.text != "" then b = substituteString b eFind.text eRep.text
				local n = ePre.text + b
				if cNum.checked then n += "_" + (pad i sPad.value)
				n += eSuf.text
				o.name = n
				i += 1
			)
		)
		lbl.text = (objs.count as string) + " objects renamed"
	)
)
