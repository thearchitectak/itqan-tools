-- ITQAN Tools | loads every tool (called from the startup script)
(
	-- reserve a large MAXScript memory heap once, so heavy tools (Floor Generator) never stall on garbage collection
	try (if heapSize < 536870912 then heapSize = 536870912) catch ()
	local d = (getDir #userScripts) + "\\ITQAN\\"
	for f in #("ITQ_Info.ms", "ITQ_FloorGenerator.ms", "ITQ_Guides.ms", "ITQ_Camera.ms", "ITQ_Randomizer.ms", "ITQ_Rename.ms", "ITQ_SceneTools.ms", "ITQ_Launcher.ms") do
	(
		local p = d + f
		if doesFileExist p then (try (fileIn p) catch (format "ITQAN Tools: failed to load % : %\n" f (getCurrentException())))
	)
)
