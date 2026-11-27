-- ITQAN Tools | installer (run by the .mzp package, or drag this file into 3ds Max)
(
	local d = (getDir #userScripts) + "\\ITQAN\\"
	local s = (getDir #userStartupScripts) + "\\ITQAN_Tools_Startup.ms"
	makeDir (getDir #userStartupScripts) all:true
	local f = createFile s
	format "-- ITQAN Tools startup\nfileIn ((getDir #userScripts) + \"\\\\ITQAN\\\\ITQ_Load.ms\")\n" to:f
	close f
	fileIn (d + "ITQ_Load.ms")
	try (ITQ_Open ITQ_Launcher w:220) catch ()
	messageBox "ITQAN Tools installed.\n\nOpen it any time from: Customize > Customize User Interface > Toolbars > Category: ITQAN Tools.\nThe Floor Generator modifier is in the Modifier List." title:"ITQAN Tools"
)
