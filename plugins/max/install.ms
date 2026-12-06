-- ITQAN Tools | installer (run by the .mzp package, or drag this file into 3ds Max)
-- Supported: 3ds Max 2016 - 2027 (any renderer: Corona, V-Ray, Arnold, Scanline)
if ((maxVersion())[1] < 18000) then
	messageBox "ITQAN Tools needs 3ds Max 2016 or newer (supported: 3ds Max 2016 - 2027)." title:"ITQAN Tools"
else
(
	local d = (getDir #userScripts) + "\\ITQAN\\"
	local s = (getDir #userStartupScripts) + "\\ITQAN_Tools_Startup.ms"
	makeDir (getDir #userStartupScripts) all:true
	local f = createFile s
	format "-- ITQAN Tools startup\nfileIn ((getDir #userScripts) + \"\\\\ITQAN\\\\ITQ_Load.ms\")\n" to:f
	close f
	fileIn (d + "ITQ_Load.ms")
	try (ITQ_Open ITQ_Launcher w:220) catch ()
	messageBox "ITQAN Tools installed.\n\nOpen it any time from: Customize > Customize User Interface > Toolbars > Category: ITQAN Tools.\nThe Floor Generator modifier is in the Modifier List.\nITQ Building is in Create > Geometry > ITQAN Tools." title:"ITQAN Tools"
)
