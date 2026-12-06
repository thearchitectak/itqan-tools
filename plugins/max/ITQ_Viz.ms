-- ITQAN Tools | Send to Viz: saves the active viewport or the last render to Documents\ITQAN\Viz_Inbox
-- and opens it in ITQAN Viz (ITQAN Tools desktop app 1.2+). Supported: 3ds Max 2016 - 2027 (Corona, V-Ray, Arnold, Scanline)
global ITQ_Open
global ITQ_VizInbox
global ITQ_SendToViz
global ITQ_VizPanel

fn ITQ_VizInbox =
(
	local docs = ""
	local dir = ""
	try (docs = (dotNetClass "System.Environment").GetFolderPath (dotNetClass "System.Environment+SpecialFolder").MyDocuments) catch (docs = "")
	if docs == "" or docs == undefined then docs = (systemTools.getEnvVariable "USERPROFILE") + "\\Documents"
	dir = docs + "\\ITQAN\\Viz_Inbox\\"
	makeDir dir all:true
	dir
)

fn ITQ_SendToViz src:#viewport openApp:true =
(
	local dir = ITQ_VizInbox()
	local stamp = ""
	local outFile = ""
	local img = undefined
	local saved = false
	local rName = ""
	local appTxt = dir + "app.txt"
	local exePath = ""
	local fh = undefined
	try (stamp = (dotNetClass "System.DateTime").Now.ToString "yyyyMMdd_HHmmss") catch (stamp = (timeStamp()) as string)
	outFile = dir + "Max_" + (if src == #render then "Render_" else "View_") + stamp + ".png"

	if src == #render then
	(
		rName = (classOf renderers.current) as string
		-- V-Ray and Corona keep the final image in their own frame buffer
		if not saved and (matchPattern rName pattern:"*V_Ray*" or matchPattern rName pattern:"*VRay*") then
			try (vfbControl #saveimage outFile; saved = doesFileExist outFile) catch ()
		if not saved and matchPattern rName pattern:"*Corona*" then
			try (CoronaRenderer.CoronaFp.saveAllElements outFile; saved = doesFileExist outFile) catch ()
		if not saved then
		(
			try (img = getLastRenderedImage copy:true) catch (img = undefined)
			if img != undefined then (img.filename = outFile; save img; close img; saved = doesFileExist outFile)
		)
		if not saved then (messageBox "No rendered image was found. Render a frame first, or use \"Send Viewport\"." title:"ITQAN Viz"; return false)
	)
	else
	(
		forceCompleteRedraw()
		img = gw.getViewportDib()
		if img == undefined then (messageBox "Could not capture the viewport." title:"ITQAN Viz"; return false)
		img.filename = outFile
		save img
		close img
		saved = doesFileExist outFile
	)
	if not saved then (messageBox ("Could not save the image to:\n" + dir) title:"ITQAN Viz"; return false)

	if openApp then
	(
		if doesFileExist appTxt then
		(
			fh = openFile appTxt mode:"r"
			if fh != undefined then (if not eof fh then exePath = readLine fh; close fh)
		)
		if exePath != "" and doesFileExist exePath then
			ShellLaunch exePath "--open=viz"
		else
			messageBox ("Image saved to:\n" + outFile + "\n\nInstall or open the ITQAN Tools desktop app (1.2 or newer) and it will appear in Viz automatically.") title:"ITQAN Viz"
	)
	true
)

rollout ITQ_VizPanel "Send to ITQAN Viz" width:220
(
	label lInfo "Send the current shot to ITQAN Viz" align:#center
	button bView "Send Viewport" width:190 height:28 tooltip:"Captures the active viewport as it looks now"
	button bRend "Send Last Render" width:190 height:28 tooltip:"Sends the last rendered frame (Corona, V-Ray, Arnold, Scanline)"
	button bFolder "Open Inbox Folder" width:190 height:22
	on bView pressed do ITQ_SendToViz src:#viewport
	on bRend pressed do ITQ_SendToViz src:#render
	on bFolder pressed do ShellLaunch (ITQ_VizInbox()) ""
)

macroScript ITQ_SendViewToViz_MS category:"ITQAN Tools" buttonText:"Viewport > Viz" tooltip:"Send the active viewport to ITQAN Viz"
( ITQ_SendToViz src:#viewport )
macroScript ITQ_SendRenderToViz_MS category:"ITQAN Tools" buttonText:"Render > Viz" tooltip:"Send the last render to ITQAN Viz"
( ITQ_SendToViz src:#render )
macroScript ITQ_VizPanel_MS category:"ITQAN Tools" buttonText:"Viz" tooltip:"ITQAN Viz panel"
( if ITQ_Open != undefined then ITQ_Open ITQ_VizPanel w:220 else (try (destroyDialog ITQ_VizPanel) catch (); createDialog ITQ_VizPanel width:220) )
