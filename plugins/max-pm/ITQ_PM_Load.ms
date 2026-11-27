-- ITQAN Tools | Project Manager loader (Python + PySide6, 3ds Max 2025 - 2027)
-- Supported: 3ds Max 2025 - 2027 (Python 3 + PySide6 are built into these versions)
if (maxVersion())[1] >= 27000 do
(
	try (if heapSize < 536870912 then heapSize = 536870912) catch ()
	local d = (getDir #userScripts) + "\\ITQAN\\pm\\python"
	try (python.Execute ("import sys\nif r'" + d + "' not in sys.path: sys.path.insert(0, r'" + d + "')")) catch (format "ITQAN Project Manager: Python is not available (%).\n" (getCurrentException()))
	-- link with the standalone ITQAN app ("Insert into 3ds Max")
	try (python.Execute "import itq_pm.bridge as _itqb; _itqb.start()") catch ()
)

macroScript ITQ_ProjectManager_MS category:"ITQAN Tools" buttonText:"Project Manager" tooltip:"ITQAN Project Manager (assets, missing files, project)"
(
	try (python.Execute "import itq_pm; itq_pm.show()")
	catch (messageBox ("ITQAN Project Manager needs 3ds Max 2025 - 2027 (Python 3 + PySide6).\n\n" + (getCurrentException())) title:"ITQAN Tools")
)
