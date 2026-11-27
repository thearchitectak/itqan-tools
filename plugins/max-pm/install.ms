-- ITQAN Tools | Project Manager installer (run by the .mzp package, or drag this file into 3ds Max)
-- Supported: 3ds Max 2025 - 2027 (Python 3 + PySide6 are built into these versions)
if ((maxVersion())[1] < 27000) then
	messageBox "ITQAN Project Manager needs 3ds Max 2025 or newer (supported: 3ds Max 2025 - 2027).\nIt uses Python 3 and PySide6, which older versions do not include." title:"ITQAN Tools"
else
(
	local s = (getDir #userStartupScripts) + "\\ITQAN_PM_Startup.ms"
	makeDir (getDir #userStartupScripts) all:true
	local f = createFile s
	format "-- ITQAN Project Manager startup\nfileIn ((getDir #userScripts) + \"\\\\ITQAN\\\\pm\\\\ITQ_PM_Load.ms\")\n" to:f
	close f
	-- drop old copies of the modules (reinstall / update without restarting Max)
	try (python.Execute "import sys\nfor _m in [k for k in list(sys.modules) if k == 'itq_pm' or k.startswith('itq_pm.')]: del sys.modules[_m]") catch ()
	fileIn ((getDir #userScripts) + "\\ITQAN\\pm\\ITQ_PM_Load.ms")
	messageBox "ITQAN Project Manager installed.\n\nOpen it from: Customize > Customize User Interface > Toolbars > Category: ITQAN Tools > Project Manager\n(drag the button to any toolbar). It opens now; enter your subscription code the first time." title:"ITQAN Tools"
	try (python.Execute "import itq_pm; itq_pm.show()") catch (messageBox ("This tool needs 3ds Max 2025 - 2027 (Python 3 + PySide6).\n\n" + (getCurrentException())) title:"ITQAN Tools")
)
