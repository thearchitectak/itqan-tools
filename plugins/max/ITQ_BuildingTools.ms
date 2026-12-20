-- ITQAN Tools | ITQ Building extras: tools that work on a picked ITQ Building, so the building's own panel stays short
-- ITQ Site (site & landscape), ITQ Building Interior (rooms), ITQ Extras (sign, inscription, domes, minarets, bells).
-- They change the same settings of the building (stored in it) with the same rules; the building updates at once.
-- Supported: 3ds Max 2016 - 2027
global ITQ_BX_Node
global ITQ_BX_Fl
if ITQ_BX_Fl == undefined then ITQ_BX_Fl = #(undefined, undefined, undefined)
global ITQ_BX_IsBld, ITQ_BX_B, ITQ_BX_Get, ITQ_BX_Set
global ITQ_SiteOpen, ITQ_BuildingInteriorOpen, ITQ_ExtrasOpen, ITQ_BX_OpenFor
global ITQ_BX_Rel, ITQ_BX_Sign, ITQ_BX_Site, ITQ_BX_Int, ITQ_BX_HeadSite, ITQ_BX_HeadInt, ITQ_BX_HeadExt
global ITQ_InteriorOpen, ITQ_Interior, ITQ_ScatterPlace, ITQ_ScatterClear
fn ITQ_BX_IsBld o = o != undefined and (isValidNode o) and (try (classOf o.baseObject == ITQ_Building) catch (false))
fn ITQ_BX_B = if ITQ_BX_IsBld ITQ_BX_Node then ITQ_BX_Node.baseObject else undefined
fn ITQ_BX_Get nm def =
(
	local b = ITQ_BX_B(), v = def
	if b != undefined then (try (v = getProperty b nm) catch (v = def))
	if v == undefined then def else v
)
fn ITQ_BX_Set nm v =
(
	local b = ITQ_BX_B()
	if b == undefined then (messageBox "Pick an ITQ Building first." title:"ITQ Building Extras"; return false)
	try (setProperty b nm v; true) catch (format "ITQ Building Extras: % could not be set: %\n" nm (getCurrentException()); false)
)
rollout ITQ_BX_Rel "Domes, minarets & bells"
(
		group "Domes"
		(
			checkbox chkDome "Domes on the roof"
			spinner spDomeN "Main domes:" type:#integer range:[1,5,1] fieldwidth:46
			spinner spDomeD "Diameter (0 = auto):" type:#float range:[0,80,0] fieldwidth:46
			dropdownlist ddDomeShape "Shape:" items:#("Hemisphere", "Onion", "Pointed", "Ottoman (shallow)", "Glass with a rib net", "Perforated screen", "Gold (calligraphy relief)", "Faceted (deconstructivist)")
			checkbox chkDomeCrown "Crown of folded gables" tooltip:"A ring of folded triangles round the dome: clerestory light, a modern muqarnas"
			checkbox chkDomeGold "Gold covering" tooltip:"The dome (and the small domes) covered in gold, whatever its profile"
			spinner spDrumH "Drum height:" type:#float range:[0,10,1.5] fieldwidth:46
			spinner spDrumWin "Drum windows:" type:#integer range:[0,48,12] fieldwidth:46
			dropdownlist ddDomeBase "Round base under the dome:" items:#("Auto (when the dome is bigger than the roof)", "Always", "Never") tooltip:"A round base standing out of the roof carries a dome that does not fit inside the parapet"
			checkbox chkDomeOpen "Roof open under the dome" checked:true tooltip:"A round opening in the roof under the main dome: the dome is seen from the hall and the drum windows light it"
			spinner spDome2N "Small domes:" type:#integer range:[0,8,0] fieldwidth:46
			spinner spDome2Pct "Small dome size %:" type:#float range:[10,80,35] fieldwidth:46
			dropdownlist ddDome2Pos "Small domes at:" items:#("Roof corners", "A row along the front", "Around the main dome")
			dropdownlist ddDomeAlong "Row along:" items:#("The long side", "X", "Y")
			spinner spDomeDX "Shift X (m):" type:#float range:[-200,200,0] fieldwidth:40
			spinner spDomeDY "Shift Y (m):" type:#float range:[-200,200,0] fieldwidth:40
			label lDomeOcc "Domes keep clear of the stair core." align:#left
		)
		group "Minarets"
		(
			spinner spMinN "Minarets:" type:#integer range:[0,6,0] fieldwidth:46
			spinner spMinH "Height (0 = auto):" type:#float range:[0,200,0] fieldwidth:46
			dropdownlist ddMinStyle "Style:" items:#("Ottoman (pencil)", "Mamluk (tiers)", "Maghrebi (square)", "Modern (slender)", "Square with screen slots", "Faceted (cut gem)", "Twisted blade", "Triangular blade", "Slender cylinder, rings", "Wide slab, calligraphy")
			spinner spMinBal "Balconies:" type:#integer range:[0,4,2] fieldwidth:46
			dropdownlist ddMinPos "Place:" items:#("Building corners", "Front corners", "Beside the entrance", "Back corners")
			spinner spMinOff "Distance from walls:" type:#float range:[0,30,1] fieldwidth:46
			dropdownlist ddMinPlace "Stand:" items:#("On the ground (around)", "On the roof (corners)", "Free (X, Y from the middle)")
			spinner spMinX "X (m):" type:#float range:[-300,300,0] fieldwidth:40
			spinner spMinY "Y (m):" type:#float range:[-300,300,-10] fieldwidth:40
			dropdownlist ddMinTop "Top:" items:#("The style's own", "Cone", "Small dome", "Open lantern", "Crescent on a ball")
			checkbox chkMinOrn "Carved bands on the shaft"
		)
		group "Bell towers"
		(
			spinner spBellN "Bell towers:" type:#integer range:[0,2,0] fieldwidth:46
			spinner spBellH "Height (0 = auto):" type:#float range:[0,200,0] fieldwidth:46
			dropdownlist ddBellSpire "Top:" items:#("Pointed spire", "Dome cap", "Flat with corner pinnacles")
			dropdownlist ddBellPos "Place:" items:#("Front corners", "Front centre", "Back centre")
			dropdownlist ddBellPlace "Stand:" items:#("On the ground", "On the roof (corners)", "Free (X, Y from the middle)")
			spinner spBellX "X (m):" type:#float range:[-300,300,0] fieldwidth:40
			spinner spBellY "Y (m):" type:#float range:[-300,300,-10] fieldwidth:40
		)
		group "Mosque"
		(
			dropdownlist ddQibla "Qibla wall:" items:#("Back", "Front", "Left", "Right") tooltip:"Stays straight and closed (no windows, no moves), the main entrance faces it"
			checkbox chkMihrab "Mihrab out of the qibla wall"
		)
		dropdownlist ddFinial "Top ornament:" items:#("Auto (by building type)", "Crescent", "Cross", "Ball and spike")
	fn sync =
	(
		local dm = ITQ_BX_Get #bDomeOn false, mn = (ITQ_BX_Get #bMinN 0) > 0, bn = (ITQ_BX_Get #bBellN 0) > 0
		spDomeN.enabled = dm; spDomeD.enabled = dm; ddDomeShape.enabled = dm; chkDomeCrown.enabled = dm; chkDomeGold.enabled = dm; chkDomeOpen.enabled = dm; ddDomeBase.enabled = dm; spDrumH.enabled = dm; spDrumWin.enabled = dm and (ITQ_BX_Get #bDrumH 0.0) > 0.3; spDome2N.enabled = dm
		spDome2Pct.enabled = dm and (ITQ_BX_Get #bDome2N 0) > 0; ddDome2Pos.enabled = spDome2Pct.enabled
		spMinH.enabled = mn; ddMinStyle.enabled = mn; spMinBal.enabled = mn; ddMinPos.enabled = mn; spMinOff.enabled = mn
		spBellH.enabled = bn; ddBellSpire.enabled = bn; ddBellPos.enabled = bn
	)
	fn load =
	(
		try (chkDome.checked = ITQ_BX_Get #bDomeOn false) catch ()
		try (spDomeN.value = ITQ_BX_Get #bDomeN spDomeN.value) catch ()
		try (spDomeD.value = ITQ_BX_Get #bDomeD spDomeD.value) catch ()
		try (ddDomeShape.selection = ITQ_BX_Get #bDomeShape 1) catch ()
		try (chkDomeCrown.checked = ITQ_BX_Get #bDomeCrown false) catch ()
		try (chkDomeGold.checked = ITQ_BX_Get #bDomeGold false) catch ()
		try (chkDomeOpen.checked = ITQ_BX_Get #bDomeOpen true) catch ()
		try (ddDomeBase.selection = ITQ_BX_Get #bDomeBase 1) catch ()
		try (ddQibla.selection = ITQ_BX_Get #bQibla 1) catch ()
		try (chkMihrab.checked = ITQ_BX_Get #bMihrab true) catch ()
		try (spDrumH.value = ITQ_BX_Get #bDrumH spDrumH.value) catch ()
		try (spDrumWin.value = ITQ_BX_Get #bDrumWin spDrumWin.value) catch ()
		try (spDome2N.value = ITQ_BX_Get #bDome2N spDome2N.value) catch ()
		try (spDome2Pct.value = ITQ_BX_Get #bDome2Pct spDome2Pct.value) catch ()
		try (ddDome2Pos.selection = ITQ_BX_Get #bDome2Pos 1) catch ()
		try (spMinN.value = ITQ_BX_Get #bMinN spMinN.value) catch ()
		try (spMinH.value = ITQ_BX_Get #bMinH spMinH.value) catch ()
		try (ddMinStyle.selection = ITQ_BX_Get #bMinStyle 1) catch ()
		try (spMinBal.value = ITQ_BX_Get #bMinBal spMinBal.value) catch ()
		try (ddMinPos.selection = ITQ_BX_Get #bMinPos 1) catch ()
		try (spMinOff.value = ITQ_BX_Get #bMinOff spMinOff.value) catch ()
		try (spBellN.value = ITQ_BX_Get #bBellN spBellN.value) catch ()
		try (spBellH.value = ITQ_BX_Get #bBellH spBellH.value) catch ()
		try (ddBellSpire.selection = ITQ_BX_Get #bBellSpire 1) catch ()
		try (ddBellPos.selection = ITQ_BX_Get #bBellPos 1) catch ()
		try (ddFinial.selection = ITQ_BX_Get #bFinial 1) catch ()
		try (ddMinPlace.selection = ITQ_BX_Get #bMinPlace 1) catch ()
		try (spMinX.value = ITQ_BX_Get #bMinX spMinX.value) catch ()
		try (spMinY.value = ITQ_BX_Get #bMinY spMinY.value) catch ()
		try (ddMinTop.selection = ITQ_BX_Get #bMinTop 1) catch ()
		try (chkMinOrn.checked = ITQ_BX_Get #bMinOrn false) catch ()
		try (ddBellPlace.selection = ITQ_BX_Get #bBellPlace 1) catch ()
		try (spBellX.value = ITQ_BX_Get #bBellX spBellX.value) catch ()
		try (spBellY.value = ITQ_BX_Get #bBellY spBellY.value) catch ()
		try (spDomeDX.value = ITQ_BX_Get #bDomeDX spDomeDX.value) catch ()
		try (spDomeDY.value = ITQ_BX_Get #bDomeDY spDomeDY.value) catch ()
		try (ddDomeAlong.selection = ITQ_BX_Get #bDomeAlong 1) catch ()
		sync()
	)
	on chkDomeOpen changed v do ITQ_BX_Set #bDomeOpen v
	on ddDomeBase selected v do ITQ_BX_Set #bDomeBase v
	on chkDome changed v do (ITQ_BX_Set #bDomeOn v; sync())
	on spDomeN changed v do (ITQ_BX_Set #bDomeN v; sync())
	on spDomeD changed v do (ITQ_BX_Set #bDomeD v; sync())
	on ddDomeShape selected v do (ITQ_BX_Set #bDomeShape v; sync())
	on chkDomeCrown changed v do (ITQ_BX_Set #bDomeCrown v; sync())
	on chkDomeGold changed v do (ITQ_BX_Set #bDomeGold v; sync())
	on ddQibla selected v do (ITQ_BX_Set #bQibla v; sync())
	on chkMihrab changed v do (ITQ_BX_Set #bMihrab v; sync())
	on spDrumH changed v do (ITQ_BX_Set #bDrumH v; sync())
	on spDrumWin changed v do (ITQ_BX_Set #bDrumWin v; sync())
	on spDome2N changed v do (ITQ_BX_Set #bDome2N v; sync())
	on spDome2Pct changed v do (ITQ_BX_Set #bDome2Pct v; sync())
	on ddDome2Pos selected v do (ITQ_BX_Set #bDome2Pos v; sync())
	on spMinN changed v do (ITQ_BX_Set #bMinN v; sync())
	on spMinH changed v do (ITQ_BX_Set #bMinH v; sync())
	on ddMinStyle selected v do (ITQ_BX_Set #bMinStyle v; sync())
	on spMinBal changed v do (ITQ_BX_Set #bMinBal v; sync())
	on ddMinPos selected v do (ITQ_BX_Set #bMinPos v; sync())
	on spMinOff changed v do (ITQ_BX_Set #bMinOff v; sync())
	on spBellN changed v do (ITQ_BX_Set #bBellN v; sync())
	on spBellH changed v do (ITQ_BX_Set #bBellH v; sync())
	on ddBellSpire selected v do (ITQ_BX_Set #bBellSpire v; sync())
	on ddBellPos selected v do (ITQ_BX_Set #bBellPos v; sync())
	on ddFinial selected v do (ITQ_BX_Set #bFinial v; sync())
	on ddMinPlace selected v do (ITQ_BX_Set #bMinPlace v; sync())
	on spMinX changed v do (ITQ_BX_Set #bMinX v; sync())
	on spMinY changed v do (ITQ_BX_Set #bMinY v; sync())
	on ddMinTop selected v do (ITQ_BX_Set #bMinTop v; sync())
	on chkMinOrn changed v do (ITQ_BX_Set #bMinOrn v; sync())
	on ddBellPlace selected v do (ITQ_BX_Set #bBellPlace v; sync())
	on spBellX changed v do (ITQ_BX_Set #bBellX v; sync())
	on spBellY changed v do (ITQ_BX_Set #bBellY v; sync())
	on spDomeDX changed v do (ITQ_BX_Set #bDomeDX v; sync())
	on spDomeDY changed v do (ITQ_BX_Set #bDomeDY v; sync())
	on ddDomeAlong selected v do (ITQ_BX_Set #bDomeAlong v; sync())
	on ITQ_BX_Rel open do load()
)
rollout ITQ_BX_Sign "Sign & inscription"
(
		checkbox chkSign "Sign on the building"
		edittext edSign "Text:" text:"ITQAN" labelOnTop:true
		edittext edSignFont "Font name:" text:"Arial" labelOnTop:true
		dropdownlist ddSignPos "Position:" items:#("Over the entrance", "Shop fascia (along the front)", "On the roof edge (big letters)")
		dropdownlist ddSignStyle "Type:" items:#("Panel with a frame", "Light box (glows at night)", "Letters only (on a slim rail)")
		label lbx_spSignW "Width % of the place:" align:#left
		spinner spSignW "" type:#float range:[10,100,80] fieldwidth:46 align:#right
		spinner spSignH "Height (m):" type:#float range:[0.2,4,0.8] fieldwidth:46
		spinner spSignDepth "Letter depth (m):" type:#float range:[0.005,0.5,0.05] fieldwidth:46
		button btnSign "Create / update the text" width:170 tooltip:"The text is a separate Text object linked to the building, sized to fit the sign"
		label lSg1 "The letters fit the sign by" align:#left
		label lSg2 "themselves; edit them like any text." align:#left
		group "Inscription band (top of the front)"
		(
			checkbox chkInscr "Inscription band"
			edittext edInscr "Text (Arabic or any):" labelOnTop:true
			edittext edInscrFont "Font name:" text:"Arial" labelOnTop:true
			spinner spInscrH "Letter height (m):" type:#float range:[0.2,3,0.7] fieldwidth:46
			spinner spInscrW "Width % of front:" type:#float range:[10,100,70] fieldwidth:46
			button btnInscr "Create / update the inscription" width:170
		)
	-- the letters are Text objects linked to the building; the building places and sizes them
	fn doText which =
	(
		local b = ITQ_BX_B()
		if b == undefined then messageBox "Pick an ITQ Building first." title:"ITQ Building Extras"
		else try (if which == 1 then b.signText() else b.inscrText()) catch (messageBox ("The text could not be made:\n" + (getCurrentException())) title:"ITQ Building Extras")
	)
	fn load =
	(
		try (chkSign.checked = ITQ_BX_Get #bSign false) catch ()
		try (ddSignPos.selection = ITQ_BX_Get #bSignPos 1) catch ()
		try (ddSignStyle.selection = ITQ_BX_Get #bSignStyle 1) catch ()
		try (spSignW.value = ITQ_BX_Get #bSignW spSignW.value) catch ()
		try (spSignH.value = ITQ_BX_Get #bSignH spSignH.value) catch ()
		try (spSignDepth.value = ITQ_BX_Get #bSignDepth spSignDepth.value) catch ()
		try (chkInscr.checked = ITQ_BX_Get #bInscr false) catch ()
		try (spInscrH.value = ITQ_BX_Get #bInscrH spInscrH.value) catch ()
		try (spInscrW.value = ITQ_BX_Get #bInscrW spInscrW.value) catch ()
		try (edSign.text = ITQ_BX_Get #bSignText "ITQAN"; edSignFont.text = ITQ_BX_Get #bSignFont "Arial"; edInscr.text = ITQ_BX_Get #bInscrText ""; edInscrFont.text = ITQ_BX_Get #bInscrFont "Arial") catch ()
	)
	on chkSign changed v do (ITQ_BX_Set #bSign v)
	on ddSignPos selected v do (ITQ_BX_Set #bSignPos v)
	on ddSignStyle selected v do (ITQ_BX_Set #bSignStyle v)
	on spSignW changed v do (ITQ_BX_Set #bSignW v)
	on spSignH changed v do (ITQ_BX_Set #bSignH v)
	on spSignDepth changed v do (ITQ_BX_Set #bSignDepth v)
	on chkInscr changed v do (ITQ_BX_Set #bInscr v)
	on spInscrH changed v do (ITQ_BX_Set #bInscrH v)
	on spInscrW changed v do (ITQ_BX_Set #bInscrW v)
	on edSign entered txt do (ITQ_BX_Set #bSignText txt; doText 1)
	on edSignFont entered txt do (ITQ_BX_Set #bSignFont txt; doText 1)
	on btnSign pressed do (ITQ_BX_Set #bSignText edSign.text; ITQ_BX_Set #bSignFont edSignFont.text; doText 1)
	on edInscr entered txt do (ITQ_BX_Set #bInscrText txt; doText 2)
	on edInscrFont entered txt do (ITQ_BX_Set #bInscrFont txt; doText 2)
	on btnInscr pressed do (ITQ_BX_Set #bInscrText edInscr.text; ITQ_BX_Set #bInscrFont edInscrFont.text; doText 2)
	on ITQ_BX_Sign open do load()
)
rollout ITQ_BX_Site "Site & landscape"
(
		checkbox chkSite "Build the plot around the"
		label lbx_chkSite "building" align:#left offset:[18,-4]
		spinner spSiteM "Garden around (m):" type:#float range:[1,60,5] fieldwidth:46
		spinner spSiteFront "Front garden (m):" type:#float range:[1,80,8] fieldwidth:46
		group "Pool"
		(
			checkbox chkPool "Swimming pool"
			spinner spPoolL "Length (m):" type:#float range:[2,50,10] fieldwidth:46
			spinner spPoolW "Width (m):" type:#float range:[1.5,25,4] fieldwidth:46
			dropdownlist ddPoolPos "Place:" items:#("Behind the building", "Right side", "Left side", "In front")
			dropdownlist ddPoolShape "Shape:" items:#("Rectangle", "Rounded", "Oval", "L-shape", "Kidney")
			spinner spPoolX "Shift X (m):" type:#float range:[-200,200,0] fieldwidth:40
			spinner spPoolY "Shift Y (m):" type:#float range:[-200,200,0] fieldwidth:40
			spinner spPoolRot "Turn (deg):" type:#float range:[-180,180,0] fieldwidth:40
		)
		group "Plot outline"
		(
			pickbutton pbPlot "Pick plot spline (closed)" width:170 autoDisplay:true
			button btnPlotClr "Back to the rectangle" width:170
		)
		group "Fence & gate"
		(
			dropdownlist ddFence "Fence:" items:#("None", "Solid wall", "Low wall + metal bars", "Hedge")
			spinner spFenceH "Height (m):" type:#float range:[0.4,4,1.8] fieldwidth:46
			label lbx_spGateW "Gate / path width (m):" align:#left
			spinner spGateW "" type:#float range:[1,12,3] fieldwidth:46 align:#right
			dropdownlist ddGate2 "More gates:" items:#("None", "Car gate on the front", "Back gate", "Side gates")
			dropdownlist ddFenceTF "Front:" items:#("As above", "None", "Solid wall", "Low wall + bars", "Hedge") width:110
			spinner spFenceHF "H:" type:#float range:[0,4,0] fieldwidth:34
			dropdownlist ddFenceTB "Back:" items:#("As above", "None", "Solid wall", "Low wall + bars", "Hedge") width:110
			spinner spFenceHB "H:" type:#float range:[0,4,0] fieldwidth:34
			dropdownlist ddFenceTL "Left:" items:#("As above", "None", "Solid wall", "Low wall + bars", "Hedge") width:110
			spinner spFenceHL "H:" type:#float range:[0,4,0] fieldwidth:34
			dropdownlist ddFenceTR "Right:" items:#("As above", "None", "Solid wall", "Low wall + bars", "Hedge") width:110
			spinner spFenceHR "H:" type:#float range:[0,4,0] fieldwidth:34
		)
		group "Garden"
		(
			checkbox chkSeats "Benches (path and pool)"
			checkbox chkSiteLights "Lights (bollards + corner"
			label lbx_chkSiteLights "poles)" align:#left offset:[18,-4]
			spinner spPark "Parking spaces:" type:#integer range:[0,30,0] fieldwidth:40
		)
		group "Trees"
		(
			spinner spTrees "Trees:" type:#integer range:[0,60,8] fieldwidth:46
			spinner spTreeH "Tree height (m):" type:#float range:[2,20,6] fieldwidth:46
		)
		group "Sloping ground"
		(
			spinner spSlope "Slope (%):" type:#float range:[0,60,0] fieldwidth:46 tooltip:"0 = flat. The building base meets the ground on its high side"
			dropdownlist ddSlopeDir "Ground rises to:" items:#("The back", "The front", "The right", "The left")
			dropdownlist ddSlopeMode "Under the building:" items:#("Flat pad + retaining walls", "Stilts (columns)")
			dropdownlist ddSlopeLvl "Building stands:" items:#("On the high side", "In the middle (cut + fill)", "On the low side (dug in)")
			spinner spPad "Flat pad around (m):" type:#float range:[0,30,2] fieldwidth:40
			checkbox chkTerr "Terraces next to the pad"
			spinner spTerrH "Terrace step (m):" type:#float range:[0.3,4,1.2] fieldwidth:40
			spinner spTerrN "Terraces:" type:#integer range:[1,10,2] fieldwidth:40
			spinner spTerrW "Width:" type:#float range:[1,20,3] fieldwidth:34
		)
		group "Models (scatter instances)"
		(
			listbox lbScat "" height:3
			pickbutton pbScat "Add model" width:80
			button btnScatDel "Remove" width:80
			dropdownlist ddScatWhere "Put them:" items:#("At the tree spots", "Along the path", "Random on the lawn", "Around the pool")
			spinner spScatN "How many (random):" type:#integer range:[1,300,20] fieldwidth:40
			spinner spScatRot "Random turn (deg):" type:#float range:[0,180,180] fieldwidth:40
			spinner spScatSc "Random size (%):" type:#float range:[0,80,15] fieldwidth:40
			checkbox chkTreeModel "No drawn trees (models"
			label lbx_chkTreeModel "take their place)" align:#left offset:[18,-4]
			button btnScat "Scatter" width:80
			button btnScatClr "Clear" width:80
		)
		label lSite1 "Lawn, path to the entrance, pool," align:#left
		label lSite2 "fence and trees follow the plan." align:#left
	fn scatList =
	(
		local L = #(), o, a = ITQ_BX_Get #bScatNodes #()
		for o in a where o != undefined and isValidNode o do append L o.name
		lbScat.items = L
	)
	fn load =
	(
		try (chkSite.checked = ITQ_BX_Get #bSite false) catch ()
		try (spSiteM.value = ITQ_BX_Get #bSiteM spSiteM.value) catch ()
		try (spSiteFront.value = ITQ_BX_Get #bSiteFront spSiteFront.value) catch ()
		try (chkPool.checked = ITQ_BX_Get #bPool false) catch ()
		try (spPoolL.value = ITQ_BX_Get #bPoolL spPoolL.value) catch ()
		try (spPoolW.value = ITQ_BX_Get #bPoolW spPoolW.value) catch ()
		try (ddPoolPos.selection = ITQ_BX_Get #bPoolPos 1) catch ()
		try (ddFence.selection = ITQ_BX_Get #bFence 1) catch ()
		try (spFenceH.value = ITQ_BX_Get #bFenceH spFenceH.value) catch ()
		try (spGateW.value = ITQ_BX_Get #bGateW spGateW.value) catch ()
		try (spTrees.value = ITQ_BX_Get #bTrees spTrees.value) catch ()
		try (spTreeH.value = ITQ_BX_Get #bTreeH spTreeH.value) catch ()
		try (spSlope.value = ITQ_BX_Get #bSlope spSlope.value) catch ()
		try (ddSlopeDir.selection = ITQ_BX_Get #bSlopeDir 1) catch ()
		try (ddSlopeMode.selection = ITQ_BX_Get #bSlopeMode 1) catch ()
		try (spPad.value = ITQ_BX_Get #bPad spPad.value) catch ()
		try (ddSlopeLvl.selection = ITQ_BX_Get #bSlopeLvl 1) catch ()
		try (chkTerr.checked = ITQ_BX_Get #bTerr false) catch ()
		try (spTerrH.value = ITQ_BX_Get #bTerrH spTerrH.value) catch ()
		try (spTerrN.value = ITQ_BX_Get #bTerrN spTerrN.value) catch ()
		try (spTerrW.value = ITQ_BX_Get #bTerrW spTerrW.value) catch ()
		try (ddFenceTF.selection = ITQ_BX_Get #bFenceTF 1) catch ()
		try (ddFenceTB.selection = ITQ_BX_Get #bFenceTB 1) catch ()
		try (ddFenceTL.selection = ITQ_BX_Get #bFenceTL 1) catch ()
		try (ddFenceTR.selection = ITQ_BX_Get #bFenceTR 1) catch ()
		try (spFenceHF.value = ITQ_BX_Get #bFenceHF spFenceHF.value) catch ()
		try (spFenceHB.value = ITQ_BX_Get #bFenceHB spFenceHB.value) catch ()
		try (spFenceHL.value = ITQ_BX_Get #bFenceHL spFenceHL.value) catch ()
		try (spFenceHR.value = ITQ_BX_Get #bFenceHR spFenceHR.value) catch ()
		try (ddGate2.selection = ITQ_BX_Get #bGate2 1) catch ()
		try (ddPoolShape.selection = ITQ_BX_Get #bPoolShape 1) catch ()
		try (spPoolX.value = ITQ_BX_Get #bPoolX spPoolX.value) catch ()
		try (spPoolY.value = ITQ_BX_Get #bPoolY spPoolY.value) catch ()
		try (spPoolRot.value = ITQ_BX_Get #bPoolRot spPoolRot.value) catch ()
		try (chkSeats.checked = ITQ_BX_Get #bSeats false) catch ()
		try (chkSiteLights.checked = ITQ_BX_Get #bSiteLights false) catch ()
		try (spPark.value = ITQ_BX_Get #bPark spPark.value) catch ()
		try (chkTreeModel.checked = ITQ_BX_Get #bTreeModel false) catch ()
		try (ddScatWhere.selection = ITQ_BX_Get #bScatWhere 1) catch ()
		try (spScatN.value = ITQ_BX_Get #bScatN spScatN.value) catch ()
		try (spScatRot.value = ITQ_BX_Get #bScatRot spScatRot.value) catch ()
		try (spScatSc.value = ITQ_BX_Get #bScatSc spScatSc.value) catch ()
		local pn = ITQ_BX_Get #bPlotNode undefined
		pbPlot.caption = if pn != undefined and isValidNode pn then pn.name else "Pick plot spline (closed)"
		scatList()
	)
	on chkSite changed v do (ITQ_BX_Set #bSite v)
	on spSiteM changed v do (ITQ_BX_Set #bSiteM v)
	on spSiteFront changed v do (ITQ_BX_Set #bSiteFront v)
	on chkPool changed v do (ITQ_BX_Set #bPool v)
	on spPoolL changed v do (ITQ_BX_Set #bPoolL v)
	on spPoolW changed v do (ITQ_BX_Set #bPoolW v)
	on ddPoolPos selected v do (ITQ_BX_Set #bPoolPos v)
	on ddFence selected v do (ITQ_BX_Set #bFence v)
	on spFenceH changed v do (ITQ_BX_Set #bFenceH v)
	on spGateW changed v do (ITQ_BX_Set #bGateW v)
	on spTrees changed v do (ITQ_BX_Set #bTrees v)
	on spTreeH changed v do (ITQ_BX_Set #bTreeH v)
	on spSlope changed v do (ITQ_BX_Set #bSlope v)
	on ddSlopeDir selected v do (ITQ_BX_Set #bSlopeDir v)
	on ddSlopeMode selected v do (ITQ_BX_Set #bSlopeMode v)
	on spPad changed v do (ITQ_BX_Set #bPad v)
	on ddSlopeLvl selected v do (ITQ_BX_Set #bSlopeLvl v)
	on chkTerr changed v do (ITQ_BX_Set #bTerr v)
	on spTerrH changed v do (ITQ_BX_Set #bTerrH v)
	on spTerrN changed v do (ITQ_BX_Set #bTerrN v)
	on spTerrW changed v do (ITQ_BX_Set #bTerrW v)
	on ddFenceTF selected v do (ITQ_BX_Set #bFenceTF v)
	on ddFenceTB selected v do (ITQ_BX_Set #bFenceTB v)
	on ddFenceTL selected v do (ITQ_BX_Set #bFenceTL v)
	on ddFenceTR selected v do (ITQ_BX_Set #bFenceTR v)
	on spFenceHF changed v do (ITQ_BX_Set #bFenceHF v)
	on spFenceHB changed v do (ITQ_BX_Set #bFenceHB v)
	on spFenceHL changed v do (ITQ_BX_Set #bFenceHL v)
	on spFenceHR changed v do (ITQ_BX_Set #bFenceHR v)
	on ddGate2 selected v do (ITQ_BX_Set #bGate2 v)
	on ddPoolShape selected v do (ITQ_BX_Set #bPoolShape v)
	on spPoolX changed v do (ITQ_BX_Set #bPoolX v)
	on spPoolY changed v do (ITQ_BX_Set #bPoolY v)
	on spPoolRot changed v do (ITQ_BX_Set #bPoolRot v)
	on chkSeats changed v do (ITQ_BX_Set #bSeats v)
	on chkSiteLights changed v do (ITQ_BX_Set #bSiteLights v)
	on spPark changed v do (ITQ_BX_Set #bPark v)
	on chkTreeModel changed v do (ITQ_BX_Set #bTreeModel v)
	on ddScatWhere selected v do (ITQ_BX_Set #bScatWhere v)
	on spScatN changed v do (ITQ_BX_Set #bScatN v)
	on spScatRot changed v do (ITQ_BX_Set #bScatRot v)
	on spScatSc changed v do (ITQ_BX_Set #bScatSc v)
	on pbPlot picked o do ITQ_BX_Set #bPlotNode o
	on btnPlotClr pressed do (ITQ_BX_Set #bPlotNode undefined; pbPlot.caption = "Pick plot spline (closed)"; redrawViews())
	on pbScat picked o do
	(
		local a = for x in (ITQ_BX_Get #bScatNodes #()) collect x
		if o != undefined then (append a o; ITQ_BX_Set #bScatNodes a; scatList())
	)
	on btnScatDel pressed do
	(
		local k = lbScat.selection, a = for x in (ITQ_BX_Get #bScatNodes #()) collect x
		if k > 0 and k <= a.count then (deleteItem a k; ITQ_BX_Set #bScatNodes a; scatList())
	)
	on btnScatClr pressed do (if ITQ_BX_Node != undefined and isValidNode ITQ_BX_Node then undo "ITQ clear models" on ITQ_ScatterClear ITQ_BX_Node.name)
	on btnScat pressed do
	(
		local nd = ITQ_BX_Node, b = ITQ_BX_B(), src = #(), pts = #(), w = #(), p, k, srcs = #(), o, wh, gm = units.decodeValue "1m"
		if b != undefined then
		(
			for o in (ITQ_BX_Get #bScatNodes #()) where o != undefined and isValidNode o do append srcs o
			wh = ITQ_BX_Get #bScatWhere 1
			-- the spots the building found for its site (trees, path, lawn, pool)
			src = try (if wh == 2 then b.gScPath else if wh == 3 then b.gScLawn else if wh == 4 then b.gScPool else b.gScTree) catch (#())
			if src == undefined then src = #()
			if srcs.count == 0 then messageBox "Add one or more models first (Add model)." title:"ITQ Building Extras"
			else if src.count == 0 then messageBox "No spots there yet: build the plot (Site) with trees / path / pool first." title:"ITQ Building Extras"
			else
			(
				if wh == 3 then (for k = 1 to (amin #((ITQ_BX_Get #bScatN 20), src.count)) do append w src[k]) else w = src
				for p in w do append pts ((([p.x, p.y, (try (b.zGround p.x p.y) catch (0.0))]) * gm) * nd.transform)
				undo "ITQ scatter models" on
				(
					ITQ_ScatterClear nd.name
					k = ITQ_ScatterPlace srcs pts nd.name (ITQ_BX_Get #bScatRot 180.0) (ITQ_BX_Get #bScatSc 15.0)
				)
				redrawViews()
			)
		)
		else messageBox "Pick an ITQ Building first." title:"ITQ Building Extras"
	)
	on ITQ_BX_Site open do load()
)
rollout ITQ_BX_Int "Interior (rooms)"
(
		dropdownlist ddIntProg "Division:" items:#("Apartments", "Hotel rooms", "Offices", "Villa", "Custom room list")
		spinner spIntF0 "From floor:" type:#integer range:[1,200,1] fieldwidth:40
		spinner spIntF1 "To (0 = top):" type:#integer range:[0,200,0] fieldwidth:40
		checkbox chkIntLobby "Ground floor = lobby"
		button btnIntGo "Build / update interior" width:200 height:26
		button btnIntUpd "Update after changing the building" width:200
		button btnIntDel "Remove interior" width:200
		button btnIntOpen "More settings (Interior tool)..." width:200
		label lInt1 "Inner walls meet the facades between" align:#left
		label lInt2 "the windows; rooms keep out of the stair" align:#left
		label lInt3 "core; the style follows the building." align:#left
	fn intReady =
	(
		local nd = ITQ_BX_Node
		if nd == undefined or not (isValidNode nd) then (messageBox "Pick an ITQ Building first." title:"ITQ Building Extras"; return false)
		if ITQ_InteriorOpen == undefined then try (fileIn ((getDir #userScripts) + "\\ITQAN\\ITQ_Interior.ms")) catch ()
		if ITQ_InteriorOpen == undefined then (messageBox "ITQ_Interior.ms was not found in the ITQAN folder." title:"ITQ Building Extras"; return false)
		if ITQ_Interior == undefined or not ITQ_Interior.open then ITQ_InteriorOpen()
		ITQ_Interior.useBuilding nd
		ITQ_Interior.ddProg.selection = ITQ_BX_Get #bIntProg 1
		ITQ_Interior.chkLobby.checked = ITQ_BX_Get #bIntLobby true
		true
	)
	fn load =
	(
		try (ddIntProg.selection = ITQ_BX_Get #bIntProg 1) catch ()
		try (spIntF0.value = ITQ_BX_Get #bIntF0 spIntF0.value) catch ()
		try (spIntF1.value = ITQ_BX_Get #bIntF1 spIntF1.value) catch ()
		try (chkIntLobby.checked = ITQ_BX_Get #bIntLobby false) catch ()
	)
	on ddIntProg selected v do (ITQ_BX_Set #bIntProg v)
	on spIntF0 changed v do (ITQ_BX_Set #bIntF0 v)
	on spIntF1 changed v do (ITQ_BX_Set #bIntF1 v)
	on chkIntLobby changed v do (ITQ_BX_Set #bIntLobby v)
	on btnIntGo pressed do if intReady() then (local f1 = ITQ_BX_Get #bIntF1 0; ITQ_Interior.buildRange (ITQ_BX_Get #bIntF0 1) (if f1 < 1 then (ITQ_BX_Get #bFloors 1) else f1))
	on btnIntUpd pressed do
	(
		-- the floors that already carry an interior, built again on the changed building
		local L = #(), t, f
		for t in (filterString (ITQ_BX_Get #bIntFl "") ",") do append L (t as integer)
		if L.count == 0 then messageBox "No floor carries an interior yet." title:"ITQ Building Extras"
		else if intReady() then for f in L where f != undefined do ITQ_Interior.buildRange f f
	)
	on btnIntDel pressed do if intReady() then ITQ_Interior.clearRange 1 (ITQ_BX_Get #bFloors 1)
	on btnIntOpen pressed do intReady()
	on ITQ_BX_Int open do load()
)
rollout ITQ_BX_HeadSite "ITQ Site"
(
	label lNode "Building: (none picked)" align:#left
	pickbutton pbNode "Pick building" width:170 filter:ITQ_BX_IsBld
	button btnSel "Use the selected building" width:170
	checkbox chkStrOff "Old street mode on" tooltip:"Only to turn the old street mode (inside a building) off; streets are made with ITQ Street"
	fn reload =
	(
		local r
		lNode.text = "Building: " + (if ITQ_BX_B() != undefined then ITQ_BX_Node.name else "(none picked)")
		chkStrOff.checked = ITQ_BX_Get #bStrOn false
		chkStrOff.enabled = chkStrOff.checked
		for r in #(ITQ_BX_Site) do try (r.load()) catch ()
	)
	fn useNode nd = (if ITQ_BX_IsBld nd then (ITQ_BX_Node = nd; reload()) else messageBox "That is not an ITQ Building." title:"ITQ Building Extras")
	on pbNode picked o do useNode o
	on btnSel pressed do (if selection.count == 1 then useNode selection[1] else messageBox "Select one ITQ Building." title:"ITQ Building Extras")
	on chkStrOff changed v do (ITQ_BX_Set #bStrOn v; reload())
	on ITQ_BX_HeadSite open do reload()
)
rollout ITQ_BX_HeadInt "Rooms inside this building"
(
	label lNode "Building: (none picked)" align:#left
	pickbutton pbNode "Pick building" width:170 filter:ITQ_BX_IsBld
	button btnSel "Use the selected building" width:170
	checkbox chkStrOff "Old street mode on" tooltip:"Only to turn the old street mode (inside a building) off; streets are made with ITQ Street"
	fn reload =
	(
		local r
		lNode.text = "Building: " + (if ITQ_BX_B() != undefined then ITQ_BX_Node.name else "(none picked)")
		chkStrOff.checked = ITQ_BX_Get #bStrOn false
		chkStrOff.enabled = chkStrOff.checked
		for r in #(ITQ_BX_Int) do try (r.load()) catch ()
	)
	fn useNode nd = (if ITQ_BX_IsBld nd then (ITQ_BX_Node = nd; reload()) else messageBox "That is not an ITQ Building." title:"ITQ Building Extras")
	on pbNode picked o do useNode o
	on btnSel pressed do (if selection.count == 1 then useNode selection[1] else messageBox "Select one ITQ Building." title:"ITQ Building Extras")
	on chkStrOff changed v do (ITQ_BX_Set #bStrOn v; reload())
	on ITQ_BX_HeadInt open do reload()
)
rollout ITQ_BX_HeadExt "ITQ Extras"
(
	label lNode "Building: (none picked)" align:#left
	pickbutton pbNode "Pick building" width:170 filter:ITQ_BX_IsBld
	button btnSel "Use the selected building" width:170
	checkbox chkStrOff "Old street mode on" tooltip:"Only to turn the old street mode (inside a building) off; streets are made with ITQ Street"
	fn reload =
	(
		local r
		lNode.text = "Building: " + (if ITQ_BX_B() != undefined then ITQ_BX_Node.name else "(none picked)")
		chkStrOff.checked = ITQ_BX_Get #bStrOn false
		chkStrOff.enabled = chkStrOff.checked
		for r in #(ITQ_BX_Sign, ITQ_BX_Rel) do try (r.load()) catch ()
	)
	fn useNode nd = (if ITQ_BX_IsBld nd then (ITQ_BX_Node = nd; reload()) else messageBox "That is not an ITQ Building." title:"ITQ Building Extras")
	on pbNode picked o do useNode o
	on btnSel pressed do (if selection.count == 1 then useNode selection[1] else messageBox "Select one ITQ Building." title:"ITQ Building Extras")
	on chkStrOff changed v do (ITQ_BX_Set #bStrOn v; reload())
	on ITQ_BX_HeadExt open do reload()
)

-- open one of the tools in a floater, for the node nd (or the selected building)
fn ITQ_BX_OpenFor which nd =
(
	local f, h, rs, mx = try (((getMAXWindowSize()).y - 120) as integer) catch (800), r
	if nd == undefined and selection.count == 1 and (ITQ_BX_IsBld selection[1]) then nd = selection[1]
	if ITQ_BX_IsBld nd then ITQ_BX_Node = nd
	rs = case which of
	(
		1: #(ITQ_BX_HeadSite, ITQ_BX_Site)
		2: #(ITQ_BX_HeadInt, ITQ_BX_Int)
		default: #(ITQ_BX_HeadExt, ITQ_BX_Sign, ITQ_BX_Rel)
	)
	-- one window per tool: the old one closes first
	if ITQ_BX_Fl[which] != undefined then (try (closeRolloutFloater ITQ_BX_Fl[which]) catch ())
	ITQ_BX_Fl[which] = undefined
	f = newRolloutFloater (if which == 1 then "ITQ Site" else if which == 2 then "ITQ Rooms inside this building" else "ITQ Extras") 236 mx
	for r in rs do addRollout r f
	h = 60
	for r in rs do h += r.height + 28
	try (f.size = [236, amax #(200, amin #(mx, h))]) catch ()
	ITQ_BX_Fl[which] = f
	f
)
fn ITQ_SiteOpen nd:undefined = ITQ_BX_OpenFor 1 nd
fn ITQ_BuildingInteriorOpen nd:undefined = ITQ_BX_OpenFor 2 nd
fn ITQ_ExtrasOpen nd:undefined = ITQ_BX_OpenFor 3 nd

-- ITQ Ready buildings: a ready ITQ Building of a chosen kind and style; it stays an ordinary ITQ Building,
-- every setting of it can be changed afterwards
global ITQ_RB_Fl, ITQ_RB_Roll, ITQ_ReadyOpen
-- one entry per building type: #(name, #(variant, ...)); a variant: #(name, type, ready mass (0 = the type's own),
-- its own values #(#(param, value) ...) set after the style)
global ITQ_RB_List = #(
	#("Villa", #(#("Villa", 2, 1, #()), #("House with gable roof", 2, 10, #()), #("Twin villa", 30, 0, #()), #("Townhouses", 31, 0, #()))),
	#("Cabin / pod", #(#("Cabin / pod", 9, 0, #()))),
	#("Residential block", #(#("Residential block", 3, 2, #()), #("Terraced (stepped) block", 3, 8, #()))),
	#("Hotel", #(#("Hotel", 6, 0, #()))),
	#("Office tower", #(#("Office tower", 4, 3, #()), #("Podium + tower", 4, 4, #()), #("Twisted tower", 4, 7, #()))),
	#("General building", #(#("Courtyard building", 1, 6, #()), #("Heritage building (slits)", 1, 9, #()))),
	#("Commercial building", #(#("Commercial building", 5, 0, #()))),
	#("Mall", #(#("Mall", 18, 0, #()))),
	#("Supermarket", #(#("Supermarket", 28, 0, #()))),
	#("Car showroom", #(#("Car showroom", 22, 0, #()))),
	#("Gas station", #(#("Gas station", 21, 0, #()))),
	#("Pharmacy", #(#("Pharmacy", 23, 0, #()))),
	#("Clinic", #(#("Clinic", 24, 0, #()))),
	#("Restaurant / cafe", #(#("Restaurant / cafe", 25, 0, #()))),
	#("Kiosk", #(#("Kiosk", 26, 0, #()))),
	#("Bank", #(#("Bank", 27, 0, #()))),
	#("Warehouse", #(#("Warehouse", 29, 0, #()))),
	#("Mosque", #(
		#("1 Traditional", 7, 0, #()),
		#("2 White, screen-slot minarets", 7, 0, #(#(#bMinStyle, 5), #(#bFacade, 7), #(#bDomeShape, 1))),
		#("3 Glass dome with a crown", 7, 0, #(#(#bDomeShape, 5), #(#bDomeCrown, true), #(#bMinStyle, 9))),
		#("4 Gold dome, faceted minarets", 7, 0, #(#(#bDomeShape, 7), #(#bMinStyle, 6), #(#bFacade, 7))),
		#("5 Twisted minarets, perforated dome", 7, 0, #(#(#bMinStyle, 7), #(#bDomeShape, 6))),
		#("6 Triangular blades", 7, 0, #(#(#bMinStyle, 8), #(#bDomeShape, 5), #(#bDomeCrown, true))),
		#("7 Wide calligraphy slabs", 7, 0, #(#(#bMinStyle, 10), #(#bDomeShape, 7))))),
	#("Church", #(#("Church", 8, 0, #()))),
	#("Temple", #(#("Temple", 10, 0, #()))),
	#("School", #(#("School", 13, 0, #()), #("L-shaped school", 13, 5, #()))),
	#("University", #(#("University", 11, 0, #()))),
	#("Hospital", #(#("Hospital", 12, 0, #()))),
	#("Museum", #(#("Museum", 14, 0, #()))),
	#("Library", #(#("Library", 15, 0, #()))),
	#("Theatre / cultural centre", #(#("Theatre / cultural centre", 16, 0, #()))),
	#("Government building", #(#("Government building", 17, 0, #()))),
	#("Station", #(#("Station", 19, 0, #()))),
	#("Sports centre", #(#("Sports centre", 20, 0, #())))
)
-- the sub-styles of each style (the same names as in the building's own panel)
fn ITQ_RB_Subs st = case st of
(
	2: #("Classic", "Neo-classic", "Art Deco")
	3: #("Traditional (pointed arches)", "Najdi", "Andalusian", "Hejazi (rawshan)")
	4: #("Spanish", "Greek", "Tuscan")
	5: #("Imperial (arches)", "Villa (domus)", "Temple front")
	6: #("Temple (colonnade)", "Pylon (massive)", "Egyptian revival")
	7: #("Beton brut (punched)", "Waffle grid", "Stacked blocks (cantilevers)")
	8: #("X-braced frame", "Mast + cables", "Columns out of the glass")
	9: #("Flowing skin", "Diagrid shell", "Ribbon slabs")
	10: #("Traditional (minka)", "Modern Japanese (slats)", "Temple (tiered)")
	11: #("Thai (steep)", "Chinese (curved eaves)", "Korean hanok")
	12: #("Bali (big roof)", "Modern tropical (screens)", "Stilt house")
	13: #("Black cabin (gable)", "White modern", "Long house")
	default: #("Minimal", "Organic", "Deconstructivist", "Parametric")
)
rollout ITQ_RB_Roll "Ready buildings"
(
	local stN = #("Modern", "Classic", "Islamic / Arabic", "Mediterranean", "Roman", "Pharaonic (Ancient Egyptian)", "Brutalist", "High-tech", "Neo-futurist", "Japanese", "East Asian (Thai / Chinese)", "Tropical", "Scandinavian")
	label l1 "A ready building to start from;" align:#left
	label l2 "change anything after that." align:#left
	dropdownlist ddKind "Building:" items:(for q in ITQ_RB_List collect q[1]) height:30
	dropdownlist ddVar "Variant:" items:#()
	dropdownlist ddSt "Style:" items:stN height:16
	dropdownlist ddSub "Sub-style:" items:#()
	dropdownlist ddDec "Deconstructivist type:" items:#("Modern (blocks turn / slide)", "Radical (the form first)")
	button btnNew "Create a new building" width:190 height:28
	button btnSet "Make the selected one this" width:190
	label l3 "" align:#left
	fn fill =
	(
		local q = ITQ_RB_List[ddKind.selection], v
		ddVar.items = for v in q[2] collect v[1]
		if ddVar.selection < 1 or ddVar.selection > ddVar.items.count then ddVar.selection = 1
		ddSub.items = ITQ_RB_Subs ddSt.selection
		if ddSub.selection < 1 or ddSub.selection > ddSub.items.count then ddSub.selection = 1
		-- the deconstructivist type only for Modern > Deconstructivist
		ddDec.visible = ddSt.selection == 1 and ddSub.selection == 3
	)
	fn applyTo nd isNew:false =
	(
		local q = (ITQ_RB_List[ddKind.selection])[2][ddVar.selection], b = nd.baseObject, v
		try
		(
			b.applyReady ddSt.selection ddSub.selection q[2] q[3]
			if ddSt.selection == 1 and ddSub.selection == 3 then
			(
				setProperty b #bDecType ddDec.selection
				-- radical: a glass ground floor under the bodies and a plain door (the overhang is the canopy)
				if ddDec.selection == 2 and q[2] != 7 then (setProperty b #bGround 1; setProperty b #bEnt 1)
			)
			for v in q[4] do try (setProperty b v[1] v[2]) catch ()
			-- every new ITQ Building gets the ITQ materials of its style (as from the Building Generator); a picked one
			-- keeps the user's own material and gets ITQ materials only when it has none
			if isNew or nd.material == undefined then try (nd.material = ITQ_BuildingMaterial lightCol:b.bLightCol lightMult:b.bLightMult screenPat:b.bScreenPat style:b.bStyle sub:b.bSub screenScale:b.bScreenScale) catch (format "ITQ Ready buildings (material): %\n" (getCurrentException()))
			l3.text = q[1] + " ready."
		)
		catch (l3.text = "Could not apply (see the Listener)."; format "ITQ Ready buildings: %\n" (getCurrentException()))
	)
	on ITQ_RB_Roll open do fill()
	on ddKind selected i do (ddVar.selection = 1; fill())
	on ddSt selected i do (ddSub.selection = 1; fill())
	on ddSub selected i do fill()
	on btnNew pressed do
	(
		local p = [0, 0, 0], nd
		if ITQ_Building == undefined then messageBox "ITQ_Building.ms is not loaded." title:"ITQ Ready buildings"
		else
		(
			-- next to the selected object, so it never lands on top of another building
			if selection.count > 0 then p = [selection.max.x + 20.0, selection.min.y, 0]
			undo "ITQ Ready building" on
			(
				nd = ITQ_Building pos:p
				nd.name = uniqueName "ITQ_Building_"
				applyTo nd isNew:true
				select nd
			)
			try (max modify mode) catch ()
		)
	)
	on btnSet pressed do
	(
		if selection.count != 1 or not (ITQ_BX_IsBld selection[1]) then messageBox "Select one ITQ Building." title:"ITQ Ready buildings"
		else if queryBox "Every setting of the selected building is replaced by the ready building. Go on?" title:"ITQ Ready buildings" then
		(
			undo "ITQ Ready building" on applyTo selection[1]
		)
	)
)
fn ITQ_ReadyOpen =
(
	if ITQ_RB_Fl != undefined then (try (closeRolloutFloater ITQ_RB_Fl) catch ())
	ITQ_RB_Fl = newRolloutFloater "ITQ Ready buildings" 236 400
	addRollout ITQ_RB_Roll ITQ_RB_Fl
	ITQ_RB_Fl
)

-- ============================================================================================
-- building description files (.itqb): a plain text file that describes a building, read here into an ITQ Building
-- (the base of the "building from pictures" tool); and the other way: any ITQ Building written to such a file.
-- one value per line: key = value; # starts a note. All sizes in metres, relative to the building's own pivot.
--   style = Modern            sub = Deconstructivist      dec = radical        type = Villa     variant = Twin villa
--   floors = 3   width = 18   depth = 12   floor_height = 3.3   ground_height = 4   seed = 5   any bXxx = value
--   position = x,y           rotation = degrees
--   plan = z | x,y x,y ...  [| a hole x,y ...]           (a plan from the floor at height z up)
--   elevation_front = x,z x,z ...                         elevation_side = y,z y,z ...
--   opening_front = x0,z0 x1,z1                           opening_side = y0,z0 y1,z1
--   mass = z0,z1 | x,y x,y ... [| top corners x,y,z ...]   (radical deconstructivist bodies with floors inside;
--   mass glass = ... a glass one; mass body = a solid body without floors; mass blade = a blade wall; mass void = carved away)
-- ============================================================================================
global ITQ_DX_Warn = #(), ITQ_DX_Roll, ITQ_DX_Fl, ITQ_BuildFromDesc, ITQ_WriteDesc, ITQ_DescOpen
global ITQ_DX_Styles = #("Modern", "Classic", "Islamic / Arabic", "Mediterranean", "Roman", "Pharaonic (Ancient Egyptian)", "Brutalist", "High-tech", "Neo-futurist", "Japanese", "East Asian (Thai / Chinese)", "Tropical", "Scandinavian")
global ITQ_DX_Types = #("General", "Villa", "Residential block", "Office tower", "Commercial", "Hotel", "Mosque", "Church", "Cabin / pod", "Temple", "University", "Hospital", "School", "Museum", "Library", "Theatre / cultural centre", "Government building", "Mall", "Station", "Sports centre", "Gas station", "Car showroom", "Pharmacy", "Clinic", "Restaurant / cafe", "Kiosk", "Bank", "Supermarket", "Warehouse", "Twin villa", "Townhouses")
-- short names for the main values
global ITQ_DX_Alias = #(#("floors", #bFloors), #("width", #bW), #("depth", #bD), #("floor_height", #bFloorH), #("ground_height", #bGroundH), #("seed", #bSeed), #("slab", #bSlabT), #("plinth", #bPlinth))
-- values the file never carries (internal state, drawings)
global ITQ_DX_Skip = #(#bGenDone, #bApplySnap, #bRev, #bStartReady, #bStyle, #bSub, #bType, #bDecType, #bRManual, #bStudy)

fn ITQ_DX_Trim s = trimLeft (trimRight s)
fn ITQ_DX_N f =
(
	local s = formattedPrint (f as float) format:".3f"
	while s.count > 1 and s[s.count] == "0" do s = substring s 1 (s.count - 1)
	if s.count > 1 and s[s.count] == "." then s = substring s 1 (s.count - 1)
	if s == "-0" then s = "0"
	s
)
-- "x,y x,y,z ..." -> points (a missing z is 0)
fn ITQ_DX_Pts s =
(
	local out = #(), g, n, v, i, f, okP
	for g in (filterString s " \t;") do
	(
		n = filterString g ","; v = #(); okP = true
		for i = 1 to n.count do (f = n[i] as float; if f == undefined then okP = false else append v f)
		if okP and v.count >= 2 then append out (if v.count >= 3 then [v[1], v[2], v[3]] else [v[1], v[2], 0.0])
		else append ITQ_DX_Warn ("Not a point: " + g)
	)
	out
)
-- a name (or its number) in a list: exact, then the start of a name, then anywhere in it; 0 = not found
fn ITQ_DX_Pick s names =
(
	local t = toLower (ITQ_DX_Trim s), v = s as float, i, r = 0
	if v != undefined then (i = v as integer; if i >= 1 and i <= names.count then r = i)
	else
	(
		for i = names.count to 1 by -1 do if (findString (toLower names[i]) t) != undefined then r = i
		for i = names.count to 1 by -1 do if (findString (toLower names[i]) t) == 1 then r = i
		for i = names.count to 1 by -1 do if (toLower names[i]) == t then r = i
	)
	r
)
-- a text value in the kind of the setting it goes to
fn ITQ_DX_Val cur s =
(
	local c = classOf cur, t = toLower s, f, n, r = undefined
	if c == Integer then (f = s as float; if f != undefined then r = (floor (f + 0.5)) as integer)
	else if c == Float then r = s as float
	else if c == BooleanClass then (if t == "true" or t == "1" or t == "yes" or t == "on" then r = true else if t == "false" or t == "0" or t == "no" or t == "off" then r = false)
	else if c == String then r = s
	else if c == Color then (n = filterString s ", "; if n.count >= 3 and (n[1] as float) != undefined and (n[2] as float) != undefined and (n[3] as float) != undefined then r = color (n[1] as float) (n[2] as float) (n[3] as float))
	r
)
fn ITQ_DX_Area2 r =
(
	local a = 0.0, i, j
	for i = 1 to r.count do (j = if i == r.count then 1 else i + 1; a += r[i].x * r[j].y - r[j].x * r[i].y)
	a
)
-- a shape of closed splines from rings of points already in world space
fn ITQ_DX_Shape rings nm =
(
	local sp = SplineShape(), r, p, k = 0
	for r in rings do if r.count >= 3 then
	(
		addNewSpline sp; k += 1
		for p in r do addKnot sp k #corner #line p
		close sp k
	)
	updateShape sp
	sp.name = uniqueName nm
	sp.wirecolor = color 255 160 40
	sp
)
-- a body: its base at z0, its top at z1 (or its own top corners, which may lean and slope)
fn ITQ_DX_Body base top z0 z1 gm tm nm =
(
	local n = base.count, vs = #(), fs = #(), i, j, p, b2 = #(), t2 = #(), nd
	if (ITQ_DX_Area2 base) < 0 then
	(
		for i = n to 1 by -1 do append b2 base[i]
		if top.count == n then for i = n to 1 by -1 do append t2 top[i]
	)
	else (for p in base do append b2 p; for p in top do append t2 p)
	for p in b2 do append vs (([p.x, p.y, z0] * gm) * tm)
	for i = 1 to n do
	(
		if t2.count == n then (p = t2[i]; append vs (([p.x, p.y, (if p.z > z0 + 0.01 then p.z else z1)] * gm) * tm))
		else (p = b2[i]; append vs (([p.x, p.y, z1] * gm) * tm))
	)
	for i = 2 to n - 1 do (append fs [1, i + 1, i]; append fs [n + 1, n + i, n + i + 1])
	for i = 1 to n do (j = if i == n then 1 else i + 1; append fs [i, j, n + j]; append fs [i, n + j, n + i])
	nd = mesh vertices:vs faces:fs
	nd.name = uniqueName nm
	nd.wirecolor = color 255 160 40
	nd
)
-- points of a drawing into world space: 1 a plan at height c, 2 a front elevation at y = c, 3 a side elevation at x = c
fn ITQ_DX_World pts mode c gm tm =
(
	local out = #(), v, q
	for v in pts do
	(
		q = if mode == 1 then [v.x, v.y, c] else if mode == 2 then [v.x, c, v.y] else [c, v.x, v.y]
		append out ((q * gm) * tm)
	)
	out
)
-- an opening (two corners) as the four corners of its rectangle
fn ITQ_DX_Rect en = #([en[1].x, en[1].y, 0], [en[2].x, en[1].y, 0], [en[2].x, en[2].y, 0], [en[1].x, en[2].y, 0])
fn ITQ_BuildFromDesc path pos:undefined =
(
	local fs = undefined, ln, k, kv = #(), en, key, val, st = 1, sbS = "", sb = 1, ty = 1, pr = -1, dec = 0, vr = undefined
	local nm = "ITQ_Building", p0 = [0, 0, 0], rot = 0.0, nd = undefined, b, gm = units.decodeValue "1m", tm, i, q, v, cur, pn, a
	local plans = #(), elF = undefined, elS = undefined, opF = #(), opS = #(), bodies = #(), parts, z, zz, pts, rings, nds = #(), yF, xS, first = true, al, stTxt = ""
	ITQ_DX_Warn = #()
	if ITQ_Building == undefined then (messageBox "ITQ_Building.ms is not loaded." title:"ITQ Building description"; return undefined)
	-- read as UTF-8 (an inscription or a name in Arabic stays itself)
	fs = try (openFile path mode:"r" encoding:#utf8) catch (try (openFile path mode:"r") catch undefined)
	if fs == undefined then (messageBox ("The file cannot be read:\n" + (path as string)) title:"ITQ Building description"; return undefined)
	while not (eof fs) do
	(
		ln = readLine fs
		-- a UTF-8 mark at the start of the file
		if first then (first = false; while ln.count > 0 and (bit.charAsInt ln[1]) > 127 do ln = substring ln 2 (-1))
		k = findString ln "#"; if k != undefined then ln = substring ln 1 (k - 1)
		ln = ITQ_DX_Trim ln
		if ln.count > 0 then
		(
			k = findString ln "="
			if k == undefined then append ITQ_DX_Warn ("A line without '=': " + ln)
			else append kv #(toLower (ITQ_DX_Trim (substring ln 1 (k - 1))), ITQ_DX_Trim (substring ln (k + 1) (-1)))
		)
	)
	close fs
	-- the identity first: style, sub-style, type, variant
	for en in kv do
	(
		key = en[1]; val = en[2]
		case key of
		(
			"style": (k = ITQ_DX_Pick val ITQ_DX_Styles; if k > 0 then st = k else append ITQ_DX_Warn ("Unknown style: " + val))
			"sub": sbS = val
			"type": (k = ITQ_DX_Pick val ITQ_DX_Types; if k > 0 then ty = k else append ITQ_DX_Warn ("Unknown type: " + val))
			"variant": (for q in ITQ_RB_List do for v in q[2] do if vr == undefined and (toLower v[1]) == (toLower val) then vr = v; if vr == undefined then append ITQ_DX_Warn ("Unknown variant: " + val))
			"dec": (if (toLower val) == "radical" or val == "2" then dec = 2 else if (toLower val) == "modern" or val == "1" then dec = 1 else append ITQ_DX_Warn ("dec is modern or radical: " + val))
			"ready_mass": (v = val as integer; if v != undefined then pr = v)
			"name": nm = val
			"position": (pts = ITQ_DX_Pts val; if pts.count > 0 then p0 = [pts[1].x, pts[1].y, 0.0])
			"rotation": (v = val as float; if v != undefined then rot = v)
			default: ()
		)
	)
	if vr != undefined then (ty = vr[2]; if pr < 0 then pr = vr[3])
	if sbS != "" then (k = ITQ_DX_Pick sbS (ITQ_RB_Subs st); if k > 0 then sb = k else append ITQ_DX_Warn ("Unknown sub-style: " + sbS))
	if pos != undefined then p0 = pos
	try
	(
		undo "ITQ Building from description" on
		(
			nd = ITQ_Building()
			nd.transform = (rotateZMatrix rot) * (transMatrix (p0 * gm))
			nd.name = uniqueName (nm + "_")
			b = nd.baseObject
			if pr < 0 then pr = b.readyPreset ty
			b.applyReady st sb ty pr
			-- a light preview while the values are set; the building is made once at the end
			b.bGenDone = false
			if st == 1 and sb == 3 and dec > 0 then
			(
				b.bDecType = dec
				if dec == 2 and ty != 7 then (b.bGround = 1; b.bEnt = 1)
			)
			if vr != undefined then for v in vr[4] do try (setProperty b v[1] v[2]) catch ()
			-- the values
			for en in kv do
			(
				key = en[1]; val = en[2]; pn = undefined
				for al in ITQ_DX_Alias do if al[1] == key then pn = al[2]
				if pn == undefined and key.count > 1 and key[1] == "b" and (findItem #("style", "sub", "type", "variant", "dec", "ready_mass", "name", "position", "rotation") key) == 0 then pn = key as name
				if pn != undefined then
				(
					if (findItem ITQ_DX_Skip pn) > 0 then append ITQ_DX_Warn ("Not set from a file: " + key)
					else if not (isProperty b pn) then append ITQ_DX_Warn ("Unknown setting: " + key)
					else
					(
						cur = getProperty b pn
						v = ITQ_DX_Val cur val
						if v == undefined then append ITQ_DX_Warn ("Wrong value for " + key + ": " + val)
						else try (setProperty b pn v) catch (append ITQ_DX_Warn ("Could not set " + key))
					)
				)
				else
				(
					-- the drawings
					if key == "plan" then
					(
						parts = filterString val "|"; z = 0.0; rings = #()
						for i = 1 to parts.count do
						(
							zz = if (findString parts[i] ",") == undefined then (ITQ_DX_Trim parts[i]) as float else undefined
							if i == 1 and zz != undefined then z = zz
							else (pts = ITQ_DX_Pts parts[i]; if pts.count >= 3 then append rings pts else append ITQ_DX_Warn "A plan needs 3 points or more")
						)
						if rings.count > 0 then append plans #(z, rings)
					)
					else if key == "elevation_front" then (pts = ITQ_DX_Pts val; if pts.count >= 3 then elF = pts else append ITQ_DX_Warn "The front elevation needs 3 points or more")
					else if key == "elevation_side" then (pts = ITQ_DX_Pts val; if pts.count >= 3 then elS = pts else append ITQ_DX_Warn "The side elevation needs 3 points or more")
					else if key == "opening_front" or key == "opening_side" then
					(
						pts = ITQ_DX_Pts val
						if pts.count == 2 then (if key == "opening_front" then append opF pts else append opS pts) else append ITQ_DX_Warn ("An opening is two corners: " + val)
					)
					else if key == "part" then stTxt += val + "\n"
					else if key == "zone" then stTxt += "zone | " + val + "\n"
					else if key == "mass" or (findString key "mass ") == 1 then
					(
						parts = filterString val "|"
						if parts.count < 2 then append ITQ_DX_Warn ("A mass is z0,z1 | its base: " + val)
						else
						(
							zz = ITQ_DX_Pts parts[1]; pts = ITQ_DX_Pts parts[2]
							q = if parts.count >= 3 then ITQ_DX_Pts parts[3] else #()
							-- a blade may be a thin plate (a canopy, a cantilevered slab): 10 cm; a body at least 0.5 m
							if zz.count == 1 and pts.count >= 3 and zz[1].y > zz[1].x + (if (findString key "blade") != undefined then 0.1 else 0.5) then append bodies #(ITQ_DX_Trim (substring key 5 (-1)), zz[1].x, zz[1].y, pts, q)
							else append ITQ_DX_Warn ("A mass needs z0,z1 (z1 above z0 by 0.5 m, a blade by 0.1 m) and 3 base points: " + val)
						)
					)
					else if (findItem #("style", "sub", "type", "variant", "dec", "ready_mass", "name", "position", "rotation", "itqb") key) == 0 then append ITQ_DX_Warn ("Unknown key: " + key)
				)
			)
			-- a building study: its parts build the building at their real sizes
			if stTxt != "" then (try (b.bStudy = stTxt) catch (append ITQ_DX_Warn "This version of ITQ Building has no building study"))
			-- the drawings as splines and bodies beside the building (in its own space)
			tm = nd.transform
			if plans.count > 0 then
			(
				q = #()
				for en in plans do
				(
					rings = #(); for pts in en[2] do append rings (ITQ_DX_World pts 1 en[1] gm tm)
					a = ITQ_DX_Shape rings (nd.name + "_plan_"); append q a; append nds a
				)
				b.bPlanNodes = q
			)
			yF = -(b.bD / 2.0 + 3.0); xS = b.bW / 2.0 + 3.0
			for en in plans do for pts in en[2] do for v in pts do (yF = amin #(yF, v.y - 3.0); xS = amax #(xS, v.x + 3.0))
			if elF != undefined then (a = ITQ_DX_Shape #(ITQ_DX_World elF 2 yF gm tm) (nd.name + "_elevFront_"); b.bElevF = a; append nds a)
			if elS != undefined then (a = ITQ_DX_Shape #(ITQ_DX_World elS 3 xS gm tm) (nd.name + "_elevSide_"); b.bElevS = a; append nds a)
			if opF.count > 0 then
			(
				rings = #(); for en in opF do append rings (ITQ_DX_World (ITQ_DX_Rect en) 2 (yF - 0.5) gm tm)
				a = ITQ_DX_Shape rings (nd.name + "_openFront_"); b.bOpenF = a; append nds a
			)
			if opS.count > 0 then
			(
				rings = #(); for en in opS do append rings (ITQ_DX_World (ITQ_DX_Rect en) 3 (xS + 0.5) gm tm)
				a = ITQ_DX_Shape rings (nd.name + "_openSide_"); b.bOpenS = a; append nds a
			)
			if bodies.count > 0 then
			(
				q = #()
				for en in bodies do
				(
					a = ITQ_DX_Body en[4] en[5] en[2] en[3] gm tm ("ITQmass_" + (substituteString en[1] " " "_") + "_")
					append q a; append nds a
				)
				b.bRNodes = q; b.bRManual = true
				if not (st == 1 and sb == 3 and b.bDecType == 2) then append ITQ_DX_Warn "The masses shape the building only in Modern > Deconstructivist > Radical (dec = radical)"
			)
			-- the drawings stay in the scene (edit them to change the building), hidden
			for a in nds do a.isHidden = true
			try (nd.material = ITQ_BuildingMaterial lightCol:b.bLightCol lightMult:b.bLightMult screenPat:b.bScreenPat style:b.bStyle sub:b.bSub screenScale:b.bScreenScale) catch ()
			b.bGenDone = true
			-- the texts (an inscription band, a sign) are objects of their own on the built building
			if (try (b.bInscr and b.bInscrText != "") catch (false)) or (try (b.bSign) catch (false)) then
			(
				-- the building made (its full build: the band of the inscription is placed by it)
				try (completeRedraw(); nd.mesh) catch ()
				try (if b.bInscr and b.bInscrText != "" then b.inscrText()) catch (append ITQ_DX_Warn "The inscription text could not be made")
				try (if b.bSign then b.signText()) catch (append ITQ_DX_Warn "The sign text could not be made")
			)
		)
	)
	catch
	(
		append ITQ_DX_Warn ("Failed: " + (getCurrentException()))
		if nd != undefined and (isValidNode nd) then try (nd.baseObject.bGenDone = true) catch ()
	)
	if nd != undefined and not (isValidNode nd) then nd = undefined
	if ITQ_DX_Warn.count > 0 then (format "ITQ Building description (%):\n" (filenameFromPath path); for en in ITQ_DX_Warn do format "  %\n" en)
	nd
)
-- the rings of a shape in the space of a building (metres)
fn ITQ_DX_Rings spl inv gm =
(
	local out = #(), s, seg, nSeg, nk, k1, k2, pts, i
	for s = 1 to (numSplines spl) do if isClosed spl s then
	(
		pts = #(); nSeg = numSegments spl s; nk = numKnots spl s
		for seg = 1 to nSeg do
		(
			k1 = seg; k2 = if seg == nk then 1 else seg + 1
			if ((getKnotType spl s k1) == #corner) and ((getKnotType spl s k2) == #corner) then append pts (getKnotPoint spl s k1)
			else for i = 0 to 5 do append pts (interpBezier3D spl s seg (i / 6.0))
		)
		for i = 1 to pts.count do pts[i] = (pts[i] * inv) / gm
		append out pts
	)
	out
)
-- a 2D convex hull (keeps z)
fn ITQ_DX_Hull ps =
(
	local s = #(), h = #(), p, i, n, lo, t
	fn cmpX a b = if a.x < b.x then -1 else if a.x > b.x then 1 else if a.y < b.y then -1 else if a.y > b.y then 1 else 0
	fn crs o a b = (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
	for p in ps do append s p
	qsort s cmpX
	n = s.count
	if n < 3 then return s
	for i = 1 to n do (while h.count >= 2 and (crs h[h.count - 1] h[h.count] s[i]) <= 0 do deleteItem h h.count; append h s[i])
	lo = h.count + 1
	for i = n - 1 to 1 by -1 do (while h.count >= lo and (crs h[h.count - 1] h[h.count] s[i]) <= 0 do deleteItem h h.count; append h s[i])
	deleteItem h h.count
	h
)
fn ITQ_DX_PtsTxt ps dim =
(
	local s = "", p
	for p in ps do s += (if s == "" then "" else " ") + (ITQ_DX_N p.x) + "," + (ITQ_DX_N p.y) + (if dim == 3 then "," + (ITQ_DX_N p.z) else "")
	s
)
-- an elevation ring as (across, height)
fn ITQ_DX_Flat ps side = (local out = #(), v; for v in ps do append out (if side then [v.y, v.z, 0] else [v.x, v.z, 0]); out)
fn ITQ_WriteDesc nd path =
(
	local b, ref = undefined, fo, pn, v, r, gm = units.decodeValue "1m", inv, rr, r0, ps, msh, i, z0, z1, zm, bt, tp, hb, ht, a, subs, n = 0
	if not (ITQ_BX_IsBld nd) then (messageBox "Select one ITQ Building." title:"ITQ Building description"; return false)
	b = nd.baseObject
	inv = inverse nd.transform
	-- a building of the same style and type as it comes: only what differs from it is written
	try (ref = createInstance ITQ_Building; ref.applyReady b.bStyle b.bSub b.bType (b.readyPreset b.bType)) catch (ref = undefined)
	if ref != undefined and b.bStyle == 1 and b.bSub == 3 and b.bDecType == 2 and b.bType != 7 then try (ref.bDecType = 2; ref.bGround = 1; ref.bEnt = 1) catch ()
	fo = try (createFile path encoding:#utf8 writeBOM:false) catch (try (createFile path) catch undefined)
	if fo == undefined then (messageBox ("The file cannot be written:\n" + (path as string)) title:"ITQ Building description"; return false)
	format "# ITQAN building description\nitqb = 1\nname = %\n" nd.name to:fo
	format "style = %\n" ITQ_DX_Styles[b.bStyle] to:fo
	subs = ITQ_RB_Subs b.bStyle
	if b.bSub >= 1 and b.bSub <= subs.count then format "sub = %\n" subs[b.bSub] to:fo
	if b.bStyle == 1 and b.bSub == 3 then format "dec = %\n" (if b.bDecType == 2 then "radical" else "modern") to:fo
	format "type = %\n" ITQ_DX_Types[b.bType] to:fo
	format "position = %,%\nrotation = %\n" (ITQ_DX_N (nd.transform.translation.x / gm)) (ITQ_DX_N (nd.transform.translation.y / gm)) (ITQ_DX_N (atan2 nd.transform.row1.y nd.transform.row1.x)) to:fo
	format "\n# settings\n" to:fo
	for pn in (getPropNames b) do if (findItem ITQ_DX_Skip pn) == 0 then
	(
		v = try (getProperty b pn) catch undefined
		if v != undefined and (findItem #(Integer, Float, BooleanClass, String, Color) (classOf v)) > 0 then
		(
			r = if ref != undefined then (try (getProperty ref pn) catch undefined) else undefined
			if r == undefined or (classOf v == Float and (abs (v - r)) > 1e-4) or (classOf v != Float and v != r) then
			(
				format "% = %\n" (pn as string) (if classOf v == Float then ITQ_DX_N v else if classOf v == Color then (ITQ_DX_N v.r) + "," + (ITQ_DX_N v.g) + "," + (ITQ_DX_N v.b) else v as string) to:fo
				n += 1
			)
		)
	)
	-- the exact parts of a building study
	if (try (b.bStudy) catch "") != "" then
	(
		format "\n# building study: exact parts (kind | key=value ...)\n" to:fo
		for v in (filterString b.bStudy "\n\r") where (trimLeft v) != "" do format "part = %\n" (trimLeft (trimRight v)) to:fo
	)
	-- the drawings
	r0 = false
	for a in b.bPlanNodes do if a != undefined and (isValidNode a) and superClassOf a == Shape then
	(
		rr = ITQ_DX_Rings a inv gm
		if rr.count > 0 then
		(
			if not r0 then (format "\n# drawings\n" to:fo; r0 = true)
			zm = 0.0; for v in rr[1] do zm += v.z; zm /= rr[1].count
			format "plan = %" (ITQ_DX_N zm) to:fo
			for ps in rr do format " | %" (ITQ_DX_PtsTxt ps 2) to:fo
			format "\n" to:fo
		)
	)
	if b.bElevF != undefined and (isValidNode b.bElevF) then (rr = ITQ_DX_Rings b.bElevF inv gm; if rr.count > 0 then format "elevation_front = %\n" (ITQ_DX_PtsTxt (ITQ_DX_Flat rr[1] false) 2) to:fo)
	if b.bElevS != undefined and (isValidNode b.bElevS) then (rr = ITQ_DX_Rings b.bElevS inv gm; if rr.count > 0 then format "elevation_side = %\n" (ITQ_DX_PtsTxt (ITQ_DX_Flat rr[1] true) 2) to:fo)
	if b.bOpenF != undefined and (isValidNode b.bOpenF) then for ps in (ITQ_DX_Rings b.bOpenF inv gm) do
	(
		z0 = 1e9; z1 = -1e9; zm = 1e9; a = -1e9
		for v in ps do (zm = amin #(zm, v.x); a = amax #(a, v.x); z0 = amin #(z0, v.z); z1 = amax #(z1, v.z))
		format "opening_front = %,% %,%\n" (ITQ_DX_N zm) (ITQ_DX_N z0) (ITQ_DX_N a) (ITQ_DX_N z1) to:fo
	)
	if b.bOpenS != undefined and (isValidNode b.bOpenS) then for ps in (ITQ_DX_Rings b.bOpenS inv gm) do
	(
		z0 = 1e9; z1 = -1e9; zm = 1e9; a = -1e9
		for v in ps do (zm = amin #(zm, v.y); a = amax #(a, v.y); z0 = amin #(z0, v.z); z1 = amax #(z1, v.z))
		format "opening_side = %,% %,%\n" (ITQ_DX_N zm) (ITQ_DX_N z0) (ITQ_DX_N a) (ITQ_DX_N z1) to:fo
	)
	for a in b.bRNodes do if a != undefined and (isValidNode a) and superClassOf a == GeometryClass then
	(
		msh = snapshotAsMesh a; ps = #(); z0 = 1e9; z1 = -1e9
		for i = 1 to msh.numverts do (v = ((getVert msh i) * inv) / gm; append ps v; z0 = amin #(z0, v.z); z1 = amax #(z1, v.z))
		delete msh
		zm = (z0 + z1) / 2.0; bt = #(); tp = #()
		for v in ps do (if v.z < z0 + 0.05 then append bt v; if v.z > zm then append tp v)
		hb = ITQ_DX_Hull bt; ht = ITQ_DX_Hull tp
		if hb.count >= 3 then
		(
			r = toLower a.name
			-- the same reading as the building's: glass skin; void / blade / body (a body without floors); none = floors inside
			pn = if (findString r "glass") != undefined then " glass" else ""
			if (findString r "void") != undefined or (findString r "cut") != undefined then pn += " void" else if (findString r "blade") != undefined then pn += " blade" else if (findString r "body") != undefined then pn += " body"
			format "mass% = %,% | %" pn (ITQ_DX_N z0) (ITQ_DX_N z1) (ITQ_DX_PtsTxt hb 2) to:fo
			if ht.count == hb.count then format " | %" (ITQ_DX_PtsTxt ht 3) to:fo
			format "\n" to:fo
		)
	)
	close fo
	true
)
/* ===== a mesh (a photo scan, or any model) studied into exact parts =====
   The mesh is cut by level planes; every cut is drawn on a grid, filled, split into its separate pieces, and the pieces
   that keep the same plan from one cut to the next become one part (a block with that plan, from its first cut to its
   last). The parts are written as a building study and built by ITQ Building at the same place. */
fn ITQ_MS_Hull pts =
(
	local P = for q in pts collect q, n, i, lo = #(), up = #()
	fn cmpX a b = if a.x < b.x then -1 else if a.x > b.x then 1 else if a.y < b.y then -1 else if a.y > b.y then 1 else 0
	fn cr o a b = (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
	qsort P cmpX
	n = P.count
	if n < 3 then return P
	for i = 1 to n do (while lo.count >= 2 and (cr lo[lo.count - 1] lo[lo.count] P[i]) <= 0 do deleteItem lo lo.count; append lo P[i])
	for i = n to 1 by -1 do (while up.count >= 2 and (cr up[up.count - 1] up[up.count] P[i]) <= 0 do deleteItem up up.count; append up P[i])
	deleteItem lo lo.count; deleteItem up up.count
	join lo up
	lo
)
-- the turn (degrees) at which the plan's smallest enclosing rectangle lies on the axes
fn ITQ_MS_Turn hull =
(
	local best = 0.0, bA = 1e30, i, j, a, d, c, sn, x0, x1, y0, y1, q, u, v
	for i = 1 to hull.count do
	(
		j = if i == hull.count then 1 else i + 1
		d = hull[j] - hull[i]
		if (length d) < 1e-6 then continue
		a = atan2 d.y d.x; c = cos a; sn = sin a
		x0 = 1e30; x1 = -1e30; y0 = 1e30; y1 = -1e30
		for q in hull do (u = q.x * c + q.y * sn; v = -q.x * sn + q.y * c; x0 = amin #(x0, u); x1 = amax #(x1, u); y0 = amin #(y0, v); y1 = amax #(y1, v))
		if (x1 - x0) * (y1 - y0) < bA then (bA = (x1 - x0) * (y1 - y0); best = a)
	)
	-- the long side along x
	best = mod best 90.0
	if best > 45.0 then best -= 90.0
	if best < -45.0 then best += 90.0
	best
)
-- Douglas-Peucker on a closed outline
fn ITQ_MS_DPrun P i0 i1 tol keep =
(
	local a = P[i0], b = P[i1], d = b - a, L = length d, k, best = 0.0, bi = 0, t
	for k = i0 + 1 to i1 - 1 do
	(
		t = if L < 1e-9 then length (P[k] - a) else (abs ((P[k].x - a.x) * d.y - (P[k].y - a.y) * d.x)) / L
		if t > best then (best = t; bi = k)
	)
	if bi > 0 and best > tol then (keep[bi] = true; ITQ_MS_DPrun P i0 bi tol keep; ITQ_MS_DPrun P bi i1 tol keep)
)
fn ITQ_MS_Simplify P tol =
(
	local n = P.count, far = 1, best = 0.0, i, Q, keep, out = #()
	if n < 4 then return P
	for i = 2 to n do if (length (P[i] - P[1])) > best then (best = length (P[i] - P[1]); far = i)
	Q = for i = 1 to n collect P[i]
	append Q P[1]
	keep = #{1, far, n + 1}
	ITQ_MS_DPrun Q 1 far tol keep
	ITQ_MS_DPrun Q far (n + 1) tol keep
	for i = 1 to n where keep[i] do append out Q[i]
	out
)
-- edges within 8 degrees of an axis are put on it (the corners move to the crossing of the squared edges)
fn ITQ_MS_Square pts =
(
	local n = pts.count, i, j, d, a, out = #(), ln = #(), p0, p1, q, k
	-- each edge as a line: horizontal (y = c), vertical (x = c) or free (its two points)
	for i = 1 to n do
	(
		j = if i == n then 1 else i + 1
		d = pts[j] - pts[i]; a = mod (atan2 d.y d.x + 360.0) 180.0
		if a < 8.0 or a > 172.0 then append ln #(1, (pts[i].y + pts[j].y) / 2.0)
		else if (abs (a - 90.0)) < 8.0 then append ln #(2, (pts[i].x + pts[j].x) / 2.0)
		else append ln #(0, pts[i], pts[j])
	)
	for i = 1 to n do
	(
		k = if i == 1 then n else i - 1
		p0 = ln[k]; p1 = ln[i]; q = pts[i]
		if p0[1] == 1 and p1[1] == 2 then q = [p1[2], p0[2], 0]
		else if p0[1] == 2 and p1[1] == 1 then q = [p0[2], p1[2], 0]
		else if p0[1] == 1 and p1[1] == 0 then q = [q.x, p0[2], 0]
		else if p0[1] == 2 and p1[1] == 0 then q = [p0[2], q.y, 0]
		else if p0[1] == 0 and p1[1] == 1 then q = [q.x, p1[2], 0]
		else if p0[1] == 0 and p1[1] == 2 then q = [p1[2], q.y, 0]
		append out q
	)
	-- drop repeated points
	k = #(); for i = 1 to out.count where (length (out[i] - out[if i == 1 then out.count else i - 1])) > 0.05 do append k out[i]
	k
)
-- the outer outline of a set of grid cells (cell corners, counter-clockwise), the longest loop of its boundary
fn ITQ_MS_Outline cells nx ny =
(
	local nxt = Dictionary #integer, i, cx, cy, vk, loops = #(), used = #{}, lp, st, cur, k, best = #(), W1 = nx + 1
	fn inC cells nx ny x y = x >= 0 and y >= 0 and x < nx and y < ny and cells[y * nx + x + 1]
	for i in cells do
	(
		cx = mod (i - 1) nx; cy = (i - 1) / nx
		-- each open side of the cell is an edge, going round the cell counter-clockwise
		if not (inC cells nx ny cx (cy - 1)) then nxt[cy * W1 + cx] = cy * W1 + cx + 1
		if not (inC cells nx ny (cx + 1) cy) then nxt[cy * W1 + cx + 1] = (cy + 1) * W1 + cx + 1
		if not (inC cells nx ny cx (cy + 1)) then nxt[(cy + 1) * W1 + cx + 1] = (cy + 1) * W1 + cx
		if not (inC cells nx ny (cx - 1) cy) then nxt[(cy + 1) * W1 + cx] = cy * W1 + cx
	)
	for st in nxt.keys do
	(
		if used[st + 1] then continue
		lp = #(); cur = st; k = 0
		while cur != undefined and not used[cur + 1] and k < 200000 do (used[cur + 1] = true; append lp cur; cur = nxt[cur]; k += 1)
		if lp.count > best.count then best = lp
	)
	for vk in best collect [mod vk W1, vk / W1, 0]
)
-- one pass of a square opening / closing along x (ax 1) or y (ax 2) on a box of cells: erode (er) or dilate, radius r
fn ITQ_MS_Pass g w h r ax er =
(
	local o = #{}, n1 = if ax == 1 then w else h, n2 = if ax == 1 then h else w, ia, t, i, rn, lst, runL = #()
	for ia = 0 to n2 - 1 do
	(
		runL = #(); runL[n1] = 0
		rn = 0; lst = -100000
		for t = 0 to n1 - 1 do
		(
			i = if ax == 1 then ia * w + t + 1 else t * w + ia + 1
			if er then (if g[i] then rn += 1 else rn = 0; runL[t + 1] = rn)
			else (if g[i] then lst = t; runL[t + 1] = t - lst)
		)
		rn = 0; lst = 100000
		for t = n1 - 1 to 0 by -1 do
		(
			i = if ax == 1 then ia * w + t + 1 else t * w + ia + 1
			if er then (if g[i] then rn += 1 else rn = 0; if g[i] and runL[t + 1] > r and rn > r then o[i] = true)
			else (if g[i] then lst = t; if (amin #(runL[t + 1], lst - t)) <= r then o[i] = true)
		)
	)
	o
)
-- the cells smoothed: op 1 opens (thin fins, frames and bridges between parts go), op 2 closes (narrow notches filled)
fn ITQ_MS_Smooth cells nx ny r op =
(
	local x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9, i, cx, cy, bw, bh, g = #{}, o = #{}, e1
	if cells.numberSet == 0 or r < 1 then return cells
	for i in cells do (cx = mod (i - 1) nx; cy = (i - 1) / nx; x0 = amin #(x0, cx); x1 = amax #(x1, cx); y0 = amin #(y0, cy); y1 = amax #(y1, cy))
	x0 -= r + 1; y0 -= r + 1
	bw = x1 - x0 + r + 2; bh = y1 - y0 + r + 2
	for i in cells do (cx = mod (i - 1) nx; cy = (i - 1) / nx; g[(cy - y0) * bw + (cx - x0) + 1] = true)
	if op == 1 then
	(
		e1 = ITQ_MS_Pass (ITQ_MS_Pass g bw bh r 1 true) bw bh r 2 true
		g = ITQ_MS_Pass (ITQ_MS_Pass e1 bw bh r 1 false) bw bh r 2 false
	)
	else
	(
		e1 = ITQ_MS_Pass (ITQ_MS_Pass g bw bh r 1 false) bw bh r 2 false
		g = ITQ_MS_Pass (ITQ_MS_Pass e1 bw bh r 1 true) bw bh r 2 true
	)
	for i in g do
	(
		cx = (mod (i - 1) bw) + x0; cy = (i - 1) / bw + y0
		if cx >= 0 and cy >= 0 and cx < nx and cy < ny then o[cy * nx + cx + 1] = true
	)
	o
)
-- the separate pieces of a set of cells (at least minC cells each)
fn ITQ_MS_Comps inside nx ny minC =
(
	local seen = #{}, res = #(), i, j, comp, stk, cur, cx, cy, nb
	for i in inside where not seen[i] do
	(
		comp = #{}; stk = #(i); seen[i] = true; comp[i] = true
		while stk.count > 0 do
		(
			cur = stk[stk.count]; deleteItem stk stk.count
			cx = mod (cur - 1) nx; cy = (cur - 1) / nx
			for nb in #(#(cx + 1, cy), #(cx - 1, cy), #(cx, cy + 1), #(cx, cy - 1)) where nb[1] >= 0 and nb[2] >= 0 and nb[1] < nx and nb[2] < ny do
			(
				j = nb[2] * nx + nb[1] + 1
				if inside[j] and not seen[j] then (seen[j] = true; comp[j] = true; append stk j)
			)
		)
		if comp.numberSet >= minC then append res comp
	)
	res
)
fn ITQ_MS_IoU a b = ((a * b).numberSet as float) / (amax #(1, (a + b).numberSet))
fn ITQ_MS_Num v = formattedPrint v format:".2f"
-- the same plan (within the grid's jitter on its edge, and a little more)?
fn ITQ_MS_Same a b =
(
	local un = (a + b).numberSet, df = un - (a * b).numberSet
	df <= 0.1 * un + 1.8 * (sqrt ((a.numberSet + b.numberSet) / 2.0))
)
-- the turn of the walls: the direction most of the standing faces look to (by their area), on a quarter turn
fn ITQ_MS_TurnN m =
(
	local bins = #(), f, nr, ar, a, i, j, k, best = 0.0, bi = 0, s, sw, sa
	for i = 1 to 90 do bins[i] = 0.0
	for f = 1 to m.numFaces do
	(
		nr = getFaceNormal m f
		if (abs nr.z) > 0.3 then continue
		ar = meshop.getFaceArea m f
		a = mod ((atan2 nr.y nr.x) + 720.0) 90.0
		i = ((floor a) as integer) + 1
		if i > 90 then i = 90
		bins[i] += ar
	)
	for i = 1 to 90 do
	(
		s = 0.0
		for j = -2 to 2 do (k = mod (i - 1 + j + 90) 90; s += bins[k + 1])
		if s > best then (best = s; bi = i)
	)
	if bi == 0 or best <= 0.0 then return undefined
	sw = 0.0; sa = 0.0
	for j = -2 to 2 do (k = mod (bi - 1 + j + 90) 90; sw += bins[k + 1]; sa += bins[k + 1] * (bi - 1 + j + 0.5))
	a = mod (sa / sw + 90.0) 90.0
	if a > 45.0 then a -= 90.0
	-- refined on the faces within 3 degrees of it (their own angles, not the bins)
	for k = 1 to 2 do
	(
		sw = 0.0; sa = 0.0
		for f = 1 to m.numFaces do
		(
			nr = getFaceNormal m f
			if (abs nr.z) > 0.3 then continue
			s = mod ((atan2 nr.y nr.x) - a + 765.0) 90.0 - 45.0
			if (abs s) < 3.0 then (ar = meshop.getFaceArea m f; sw += ar; sa += s * ar)
		)
		if sw > 0.0 then a += sa / sw
	)
	a
)
-- the middle of a set of cells (cell units, cell centres at +0.5)
fn ITQ_MS_Cent cells nx =
(
	local s = [0, 0, 0], i
	for i in cells do s += [(mod (i - 1) nx) + 0.5, (i - 1) / nx + 0.5, 0]
	s / (amax #(1, cells.numberSet))
)
-- the cells' box: #(x0, y0, x1, y1) in cells
fn ITQ_MS_Box cells nx =
(
	local x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9, i, cx, cy
	for i in cells do (cx = mod (i - 1) nx; cy = (i - 1) / nx; x0 = amin #(x0, cx); x1 = amax #(x1, cx); y0 = amin #(y0, cy); y1 = amax #(y1, cy))
	#(x0, y0, x1, y1)
)
-- a round plan? its edge cells stay at one distance from its middle; returns #(round, middle, radius) in cells
fn ITQ_MS_Circle cells nx ny =
(
	local c = ITQ_MS_Cent cells nx, n = 0, s = 0.0, s2 = 0.0, i, cx, cy, d, m, sd, rA = sqrt (cells.numberSet / pi), edg
	for i in cells do
	(
		cx = mod (i - 1) nx; cy = (i - 1) / nx
		edg = cx == 0 or cy == 0 or cx == nx - 1 or cy == ny - 1
		if not edg then edg = not cells[i - 1] or not cells[i + 1] or not cells[i - nx] or not cells[i + nx]
		if edg then (d = length ([cx + 0.5, cy + 0.5, 0] - c); n += 1; s += d; s2 += d * d)
	)
	if n < 12 then return #(false, c, rA)
	m = s / n; sd = sqrt (amax #(0.0, s2 / n - m * m))
	#(sd / m < 0.06 + 0.4 / m and (abs (m + 0.5 - rA)) / rA < 0.12, c, rA)
)
-- the cells as a plan (metres, in the grid's frame): its outline without the small bumps, its near-square edges squared
fn ITQ_MS_Plan cells nx ny ox oy cs =
(
	local ol = ITQ_MS_Outline cells nx ny, pts, q
	pts = for q in ol collect [ox + q.x * cs, oy + q.y * cs, 0]
	pts = ITQ_MS_Simplify pts (amax #(0.6, cs * 2.2))
	if pts.count < 3 then return pts
	ITQ_MS_Square pts
)
-- the cells set in at least half of the cuts
fn ITQ_MS_Major comps i0 i1 tot =
(
	local cnt = #(), i, k, rep = #{}, nc = i1 - i0 + 1
	cnt[tot] = 0
	for i = 1 to tot do cnt[i] = 0
	for k = i0 to i1 do for i in comps[k] do cnt[i] += 1
	for i = 1 to tot where cnt[i] * 2 >= nc do rep[i] = true
	rep
)
-- a standing part from cuts i0..i1 of a chain: a cylinder (round) or a block with its plan; undefined if too small
fn ITQ_MS_Prism comps i0 i1 tot nx ny ox oy cs ro rc minC z0 hh =
(
	local rep = ITQ_MS_Major comps i0 i1 tot, cir, cxy, pts
	rep = ITQ_MS_Smooth (ITQ_MS_Smooth rep nx ny rc 2) nx ny ro 1
	if rep.numberSet < minC then return undefined
	cir = ITQ_MS_Circle rep nx ny
	cxy = [ox + cir[2].x * cs, oy + cir[2].y * cs, 0]
	if cir[1] then return #("cylinder", cxy, z0, hh, " | r=" + (ITQ_MS_Num (cir[3] * cs)) + " | seg=32", rep.numberSet * cs * cs, "", undefined, rep)
	pts = ITQ_MS_Plan rep nx ny ox oy cs
	if pts.count < 3 then return undefined
	#("block", cxy, z0, hh, "", rep.numberSet * cs * cs, "", pts, rep)
)
-- the share of the radius of an ITQ dome of profile shp at u (height over its foot / its radius); its top at the end
fn ITQ_MS_DomeQ shp u =
(
	local qs, i, t
	if u <= 0.0 then return 1.0
	case shp of
	(
		1: (if u >= 1.0 then 0.0 else sqrt (1.0 - u * u))
		4: (if u >= 0.72 then 0.0 else sqrt (1.0 - (u / 0.72) ^ 2))
		3: (if u >= 1.414 then 0.0 else amax #(0.0, (sqrt (2.25 - u * u)) - 0.5))
		default:
		(
			qs = #([1.0, 0.0], [1.1, 0.22], [1.15, 0.42], [1.08, 0.66], [0.85, 0.92], [0.5, 1.2], [0.2, 1.45], [0.06, 1.6], [0.0, 1.68])
			if u >= 1.68 then return 0.0
			i = 1
			while qs[i + 1].y < u do i += 1
			t = (u - qs[i].y) / (qs[i + 1].y - qs[i].y)
			qs[i].x + (qs[i + 1].x - qs[i].x) * t
		)
	)
)
-- a round taper: a drum (straight) of hd under a dome of profile 1..4 (or a cone of height hc); the best by the shares
-- qs of the cuts' radii (cut i at (i - 0.5) dz over the foot); returns #(kind 0 cone / 1..4 dome, hd, hc)
fn ITQ_MS_RoundFit qs dz rr =
(
	local best = 1e30, res = #(0, 0.0, qs.count * dz), nd, hd, shp, er2, i, t, q, hc, k
	for nd = 0 to (amax #(0, qs.count - 2)) do
	(
		hd = nd * dz
		for shp = 1 to 4 do
		(
			er2 = 0.0
			for i = 1 to qs.count do (t = (i - 0.5) * dz - hd; q = if t <= 0.0 then 1.0 else ITQ_MS_DomeQ shp (t / rr); er2 += (qs[i] - q) ^ 2)
			if er2 < best then (best = er2; res = #(shp, hd, 0.0))
		)
		for k = 1 to 30 do
		(
			hc = (qs.count * dz - hd) * (0.6 + k * 0.05)
			er2 = 0.0
			for i = 1 to qs.count do (t = (i - 0.5) * dz - hd; q = if t <= 0.0 then 1.0 else amax #(0.0, 1.0 - t / hc); er2 += (qs[i] - q) ^ 2)
			if er2 < best then (best = er2; res = #(0, hd, hc))
		)
	)
	res
)
-- a shrinking run of cuts: the height (from the first cut's middle) at which it closes, for a straight (cone, pyramid,
-- gable) or a round (dome, vault) side; returns #(round, height) from the share q of each cut against the first
fn ITQ_MS_Taper qs dz =
(
	local hc = #(), hr = #(), i, t, q, mC, mR, eC = 0.0, eR = 0.0, mq
	for i = 2 to qs.count do
	(
		t = (i - 1) * dz; q = qs[i]
		if q > 0.03 and q < 0.97 then (append hc (t / (1.0 - q)); append hr (t / (sqrt (1.0 - q * q))))
	)
	if hc.count == 0 then return #(false, qs.count * dz)
	sort hc; sort hr
	mC = hc[(hc.count + 1) / 2]; mR = hr[(hr.count + 1) / 2]
	for i = 2 to qs.count do
	(
		t = (i - 1) * dz
		mq = amax #(0.0, 1.0 - t / mC); eC += (qs[i] - mq) ^ 2
		mq = sqrt (amax #(0.0, 1.0 - (t / mR) ^ 2)); eR += (qs[i] - mq) ^ 2
	)
	if eR < eC then #(true, amax #(mR, (qs.count - 0.5) * dz)) else #(false, amax #(mC, (qs.count - 0.5) * dz))
)
fn ITQ_MS_ZBot k cutBelow dz = if k == 1 then 0.0 else cutBelow + (k - 1) * dz
-- a part of a chain that may belong to a taper: a few cuts only, or shrinking inside itself
fn ITQ_MS_IsCand sg comps = (sg[2] - sg[1] + 1) <= 3 or comps[sg[2]].numberSet < 0.93 * comps[sg[1]].numberSet
fn ITQ_MS_CmpOv a b = if a[1] > b[1] then -1 else if a[1] < b[1] then 1 else 0
-- one mesh into the study text (metres); returns #(text, turn, pivot world, count) or a string (why not)
fn ITQ_MeshStudy nd knownH:0.0 cutBelow:0.3 stepZ:0.0 =
(
	local gm = units.decodeValue "1m", m, nv, nf, i, j, k, v, pP = #(), zmin = 1e30, zmax = -1e30, hull, th, c, sn, x0 = 1e30, x1 = -1e30, y0 = 1e30, y1 = -1e30
	local hT, dz, nS, cs, nx, ny, ox, oy, walls, f, za, zb, zc, q, seg, t, tri, sL, nstep, u, sc, ix, iy
	local minC, outC, stk, cur, cx, cy, nb, inside, comps, ro, rc, chains, prevC, curC, cand, used, got, ch, cp, ov, tot
	local txt, ptsZ, segs, s0, ref, okS, n, units2, un, isC, cand2, mm, aF, nest, parts, lastP, rep, cir, pts, cxy, z0, hh
	local qs, bx0, bx1, w0, d0, w1, d1, oneD, fit, hA, span, qL, kd, ex, pl, mainI, mainA, c0, p, pk, rf, kv, sk
	if not (canConvertTo nd Mesh) then return "Select a mesh (or any geometry)."
	m = snapshotAsMesh nd
	nv = m.numVerts; nf = m.numFaces
	if nf < 4 then return "The mesh has no faces."
	for i = 1 to nv do (v = (getVert m i) / gm; append pP v; zmin = amin #(zmin, v.z); zmax = amax #(zmax, v.z))
	hT = zmax - zmin
	-- a real height given: the mesh is brought to it first (a generated model has no real size)
	sk = 1.0
	if knownH > 0.1 then
	(
		sk = knownH / (amax #(1e-6, hT))
		for i = 1 to nv do pP[i] *= sk
		zmin *= sk; zmax *= sk; hT = zmax - zmin
	)
	else if hT < 2.5 then return "The mesh is only " + (ITQ_MS_Num hT) + " m high: enter its real height (a generated or imported model often has no real size)."
	-- the turn of the plan, from the outline of everything above the ground cut
	ptsZ = #()
	for q in pP do if q.z > zmin + cutBelow then append ptsZ [q.x, q.y, 0]
	th = ITQ_MS_TurnN m
	if th == undefined then (hull = ITQ_MS_Hull ptsZ; th = ITQ_MS_Turn hull)
	c = cos th; sn = sin th
	for i = 1 to nv do (q = pP[i]; pP[i] = [q.x * c + q.y * sn, -q.x * sn + q.y * c, q.z - zmin])
	for q in pP where q.z > cutBelow do (x0 = amin #(x0, q.x); x1 = amax #(x1, q.x); y0 = amin #(y0, q.y); y1 = amax #(y1, q.y))
	-- the cuts and the grid (bounded so it stays quick)
	dz = if stepZ > 0.05 then stepZ else amax #(0.3, hT / 90.0)
	nS = (((hT - cutBelow) / dz) as integer)
	if nS < 1 then return "Nothing above the ground cut."
	cs = amax #(0.2, (amax #(x1 - x0, y1 - y0)) / 160.0)
	ox = x0 - 2 * cs; oy = y0 - 2 * cs
	nx = (((x1 - x0) / cs) as integer) + 5; ny = (((y1 - y0) / cs) as integer) + 5
	tot = nx * ny
	walls = for k = 1 to nS collect #{}
	-- every face draws its cut on the grids of the cuts it crosses
	for f = 1 to nf do
	(
		v = getFace m f
		tri = #(pP[v.x], pP[v.y], pP[v.z])
		za = amin #(tri[1].z, tri[2].z, tri[3].z); zb = amax #(tri[1].z, tri[2].z, tri[3].z)
		for k = (amax #(1, ((ceil ((za - cutBelow) / dz - 0.5)) as integer) + 1)) to (amin #(nS, ((floor ((zb - cutBelow) / dz - 0.5)) as integer) + 1)) do
		(
			zc = cutBelow + (k - 0.5) * dz
			seg = #()
			for j = 1 to 3 do
			(
				q = tri[j]; t = tri[if j == 3 then 1 else j + 1]
				if (q.z - zc) * (t.z - zc) <= 0 and q.z != t.z then append seg (q + (t - q) * ((zc - q.z) / (t.z - q.z)))
			)
			if seg.count >= 2 then
			(
				sL = length (seg[2] - seg[1]); nstep = ((sL / (cs * 0.5)) as integer) + 1
				for i = 0 to nstep do
				(
					u = seg[1] + (seg[2] - seg[1]) * (i as float / nstep)
					ix = ((u.x - ox) / cs) as integer; iy = ((u.y - oy) / cs) as integer
					if ix >= 0 and iy >= 0 and ix < nx and iy < ny then walls[k][iy * nx + ix + 1] = true
				)
			)
		)
	)
	delete m
	-- each cut: what is outside is reached from the edge of the grid; the rest is the building, opened so the fins and
	-- frames of the facades and the thin bridges between parts go; its separate pieces; each piece continues the piece
	-- of the cut below that it lies on most (a chain of pieces, one standing mass)
	minC = amax #(4, ((2.0 / (cs * cs)) as integer))
	ro = amax #(1, ((0.45 / cs) + 0.5) as integer); rc = amax #(1, ((0.6 / cs) + 0.5) as integer)
	chains = #(); prevC = #()
	for k = 1 to nS do
	(
		outC = #{}; stk = #(1)
		outC[1] = true
		while stk.count > 0 do
		(
			cur = stk[stk.count]; deleteItem stk stk.count
			cx = mod (cur - 1) nx; cy = (cur - 1) / nx
			for nb in #(#(cx + 1, cy), #(cx - 1, cy), #(cx, cy + 1), #(cx, cy - 1)) where nb[1] >= 0 and nb[2] >= 0 and nb[1] < nx and nb[2] < ny do
			(
				i = nb[2] * nx + nb[1] + 1
				if not outC[i] and not walls[k][i] then (outC[i] = true; append stk i)
			)
		)
		inside = #{1..tot} - outC
		inside = ITQ_MS_Smooth inside nx ny ro 1
		comps = ITQ_MS_Comps inside nx ny minC
		cand = #()
		for i = 1 to comps.count do for j = 1 to prevC.count do
		(
			ov = (comps[i] * prevC[j][1]).numberSet
			if ov > 0 and ov >= 0.5 * (amin #(comps[i].numberSet, prevC[j][1].numberSet)) then append cand #(ov, i, j)
		)
		qsort cand ITQ_MS_CmpOv
		used = #{}; got = #{}; curC = #()
		for cp in cand where not got[cp[2]] and not used[cp[3]] do
		(
			got[cp[2]] = true; used[cp[3]] = true
			ch = chains[prevC[cp[3]][2]]
			append ch[2] comps[cp[2]]
			append curC #(comps[cp[2]], prevC[cp[3]][2])
		)
		for i = 1 to comps.count where not got[i] do
		(
			append chains #(k, #(comps[i]))
			append curC #(comps[i], chains.count)
		)
		prevC = curC
	)
	-- each chain cut in parts: cuts that keep the plan of the part's first cut (a cut or two that do not, a balcony or a
	-- slab edge, are kept in); runs of short or shrinking parts that close up are one tapering part (dome, cone,
	-- pyramid, a pitched roof or a vault); thin parts go to the part above (or below)
	parts = #()
	for ch in chains do
	(
		comps = ch[2]; n = comps.count
		segs = #(); s0 = 1; ref = comps[1]
		for i = 2 to n do
		(
			okS = ITQ_MS_Same comps[i] ref
			if not okS then for j = i + 1 to (amin #(n, i + 2)) where not okS do if ITQ_MS_Same comps[j] ref then okS = true
			if not okS then (append segs #(s0, i - 1); s0 = i; ref = comps[i])
		)
		append segs #(s0, n)
		-- the tapering runs
		units2 = #(); i = 1
		while i <= segs.count do
		(
			mm = i
			if ITQ_MS_IsCand segs[i] comps then
			(
				while mm < segs.count and (ITQ_MS_IsCand segs[mm + 1] comps) do
				(
					nest = ((comps[segs[mm + 1][1]] * comps[segs[mm][2]]).numberSet as float) / (amax #(1, comps[segs[mm + 1][1]].numberSet))
					aF = comps[segs[mm + 1][1]].numberSet
					if nest >= 0.85 and aF < 0.97 * comps[segs[mm][1]].numberSet then mm += 1 else exit
				)
			)
			aF = comps[segs[i][1]].numberSet
			if (mm > i and comps[segs[mm][2]].numberSet < 0.75 * aF) or (mm == i and comps[segs[i][2]].numberSet < 0.7 * aF) then
				(append units2 #((if (segs[mm][2] - segs[i][1] + 1) * dz < 1.5 then 1 else 2), segs[i][1], segs[mm][2]); i = mm + 1)
			else (append units2 #(1, segs[i][1], segs[i][2]); i += 1)
		)
		-- thin parts (a plinth, a balcony ring, a parapet) into the part above, or the one below
		i = 1
		while i <= units2.count do
		(
			un = units2[i]
			if un[1] == 1 and ((ITQ_MS_ZBot (ch[1] + un[3]) cutBelow dz) - (ITQ_MS_ZBot (ch[1] + un[2] - 1) cutBelow dz)) < 1.2 then
			(
				if i < units2.count and units2[i + 1][1] == 1 then units2[i + 1][2] = un[2]
				else if i > 1 and units2[i - 1][1] == 1 then units2[i - 1][3] = un[3]
				deleteItem units2 i
			)
			else i += 1
		)
		-- each part
		lastP = 0
		for un in units2 do
		(
			z0 = ITQ_MS_ZBot (ch[1] + un[2] - 1) cutBelow dz
			hh = (ITQ_MS_ZBot (ch[1] + un[3]) cutBelow dz) - z0
			if un[1] == 1 then
			(
				p = ITQ_MS_Prism comps un[2] un[3] tot nx ny ox oy cs ro rc minC z0 hh
				if p != undefined then (append parts p; lastP = parts.count)
			)
			else
			(
				-- a taper: the share of each cut against the first (its area, or the side that shrinks alone)
				bx0 = ITQ_MS_Box comps[un[2]] nx; bx1 = ITQ_MS_Box comps[un[3]] nx
				w0 = bx0[3] - bx0[1] + 1.0; d0 = bx0[4] - bx0[2] + 1.0; w1 = bx1[3] - bx1[1] + 1.0; d1 = bx1[4] - bx1[2] + 1.0
				oneD = 0
				if w1 >= 0.85 * w0 and d1 < 0.85 * d0 then oneD = 2 else if d1 >= 0.85 * d0 and w1 < 0.85 * w0 then oneD = 1
				qs = #()
				for k = un[2] to un[3] do
				(
					pk = ITQ_MS_Box comps[k] nx
					append qs (if oneD == 1 then (pk[3] - pk[1] + 1.0) / w0 else if oneD == 2 then (pk[4] - pk[2] + 1.0) / d0 else sqrt ((comps[k].numberSet as float) / comps[un[2]].numberSet))
				)
				cir = ITQ_MS_Circle comps[un[2]] nx ny
				cxy = [ox + cir[2].x * cs, oy + cir[2].y * cs, 0]
				if cir[1] and oneD == 0 then
				(
					-- round: a drum under a dome (its profile), or a cone
					fit = ITQ_MS_RoundFit qs dz (cir[3] * cs)
					j = ((fit[2] / dz) + 0.5) as integer
					if j * dz >= 1.0 then
					(
						p = ITQ_MS_Prism comps un[2] (un[2] + j - 1) tot nx ny ox oy cs ro rc minC z0 (j * dz)
						if p != undefined then (append parts p; lastP = parts.count)
					)
					else j = 0
					if fit[1] > 0 then append parts #("dome", cxy, z0 + j * dz, 0.0, " | r=" + (ITQ_MS_Num (cir[3] * cs)) + " | shape=" + (fit[1] as string), 0.0, "", undefined, undefined)
					else append parts #("cone", cxy, z0 + j * dz, fit[3], " | r=" + (ITQ_MS_Num (cir[3] * cs)), 0.0, "", undefined, undefined)
				)
				else
				(
					-- straight sided: the cuts at its foot that keep their size are a part of their own; then a roof of the
					-- part under it (gable, hip, vault), or a pyramid / vault of its own
					j = 0
					while j < qs.count - 2 and qs[j + 1] >= 0.95 do j += 1
					if j * dz >= 1.2 then
					(
						p = ITQ_MS_Prism comps un[2] (un[2] + j - 1) tot nx ny ox oy cs ro rc minC z0 (j * dz)
						if p != undefined then (append parts p; lastP = parts.count)
						un[2] += j; z0 += j * dz; hh -= j * dz
						qs = for k = j + 1 to qs.count collect qs[k] / qs[j + 1]
					)
					fit = ITQ_MS_Taper qs dz
					span = hh; qL = qs[qs.count]
					hA = fit[2] + dz / 2.0
					rf = ""
					if oneD > 0 then
					(
						t = (if oneD == 1 then w0 else d0) * cs / 2.0
						rf = if fit[1] then " | roof=vault | rise=" + (ITQ_MS_Num (hA / t)) else " | roof=gable | pitch=" + (ITQ_MS_Num (atan (hA / t)))
					)
					else rf = " | roof=hip | pitch=" + (ITQ_MS_Num (atan (hA / ((amin #(w0, d0)) * cs / 2.0))))
					-- the block under it: its top at the foot of the taper, and most of the taper's foot on it
					pk = 0; t = 0
					for k = 1 to parts.count where parts[k][1] == "block" and (abs (parts[k][3] + parts[k][4] - z0)) < dz * 1.5 and ((parts[k][9] * comps[un[2]]).numberSet as float) / (amax #(1, comps[un[2]].numberSet)) >= 0.6 do (if parts[k][7] == "" then pk = k else t = k)
					if pk > 0 then parts[pk][7] = rf
					-- a piece of a roof already given to its block (a wing of an L roof, cut apart near the top)
					else if t > 0 then t = 0
					else
					(
						pts = ITQ_MS_Plan (ITQ_MS_Smooth comps[un[2]] nx ny rc 2) nx ny ox oy cs
						if pts.count < 3 then continue
						if oneD > 0 and fit[1] then append parts #("vault", cxy, z0, hA, " | rise=" + (ITQ_MS_Num (hA / ((if oneD == 1 then w0 else d0) * cs / 2.0))), 0.0, "", pts, undefined)
						else if qL > 0.3 then append parts #("pyramid", cxy, z0, span, " | top=" + (ITQ_MS_Num qL), 0.0, "", pts, undefined)
						else append parts #("pyramid", cxy, z0, hA, " | top=0", 0.0, "", pts, undefined)
					)
				)
			)
		)
	)
	if parts.count == 0 then return "No part was found (is the mesh closed enough, and above the ground cut?)."
	-- a part standing a little over the ground on nothing (its foot cut away with a plinth or steps) stands on the ground
	for i = 1 to parts.count where parts[i][9] != undefined and parts[i][3] > 0.05 and parts[i][3] < 1.25 do
	(
		p = parts[i]; okS = true
		for j = 1 to parts.count where j != i and parts[j][9] != undefined and (abs (parts[j][3] + parts[j][4] - p[3])) < dz * 1.5 and ((parts[j][9] * p[9]).numberSet as float) / p[9].numberSet > 0.3 do okS = false
		if okS then (p[4] += p[3]; p[3] = 0.0)
	)
	-- the main part: the largest on the ground
	mainI = 0; mainA = 0.0
	for i = 1 to parts.count where parts[i][3] < 0.05 and parts[i][6] > mainA do (mainA = parts[i][6]; mainI = i)
	if mainI == 0 then mainI = 1
	sc = 1.0
	c0 = parts[mainI][2]
	txt = ""
	for i = 1 to parts.count do
	(
		p = parts[i]
		txt += p[1] + (if i == mainI then " | main=1" else "") + " | at=" + (ITQ_MS_Num ((p[2].x - c0.x) * sc)) + "," + (ITQ_MS_Num ((p[2].y - c0.y) * sc))
		if p[3] > 0.05 then txt += " | z0=" + (ITQ_MS_Num (p[3] * sc))
		if p[1] != "vault" and p[4] > 0.0 then txt += " | h=" + (ITQ_MS_Num (p[4] * sc))
		-- the sizes in the extra keys are scaled too
		ex = p[5]
		if sc != 1.0 then
		(
			pl = ""
			for pk in (filterString ex "|") do
			(
				kv = trimLeft (trimRight pk)
				if kv == "" then continue
				j = findString kv "="
				if j != undefined and (findItem #("r", "rtop") (substring kv 1 (j - 1))) > 0 then kv = (substring kv 1 j) + (ITQ_MS_Num (((substring kv (j + 1) (-1)) as float) * sc))
				pl += " | " + kv
			)
			ex = pl
		)
		txt += ex
		if p[8] != undefined then
		(
			pl = ""
			for q in p[8] do pl += (ITQ_MS_Num ((q.x - p[2].x) * sc)) + "," + (ITQ_MS_Num ((q.y - p[2].y) * sc)) + " "
			txt += " | plan=" + (trimRight pl)
		)
		if p[1] == "block" or p[1] == "cylinder" then txt += (if p[7] != "" then p[7] else " | roof=flat")
		txt += "\n"
	)
	-- the pivot: the middle of the main part, turned back to the world
	#(txt, th, ([c0.x * c - c0.y * sn, c0.x * sn + c0.y * c, 0] + [0, 0, zmin]) / sk * gm, parts.count)
)
-- a mesh file (glb, gltf, obj, fbx, stl ...) imported into one mesh (its pieces attached); returns the node or why not
fn ITQ_MS_Import f =
(
	local before = for o in objects collect o, nw = #(), geo = #(), o, res, m2, i, okI
	okI = try (importFile f #noPrompt) catch (false)
	for o in objects where (findItem before o) == 0 do append nw o
	if not okI and nw.count == 0 then return "The file was not imported (is there an importer for its type in this 3ds Max?)."
	for o in nw where (superClassOf o) == GeometryClass and (canConvertTo o Mesh) do append geo o
	if geo.count == 0 then (try (delete nw) catch (); return "The file has no mesh.")
	res = snapshot geo[1]; convertToMesh res
	for i = 2 to geo.count do (m2 = snapshot geo[i]; convertToMesh m2; meshop.attach res m2)
	try (delete nw) catch ()
	res.name = uniqueName ((getFilenameFile f) + "_mesh")
	res
)
-- a photo into a mesh by Hunyuan3D running on this computer (its API mode): the photo is sent, the server is asked
-- every 2 s until the model is ready (Esc stops), the model is saved as a .glb in the temp folder; returns its path
-- or why not
fn ITQ_H3D_Run url img steps oct lbl:undefined =
(
	local wc, b64, body, js, uid, k, st, t0, rest, q1, f, el
	if url == "" then url = "http://127.0.0.1:8080"
	while url[url.count] == "/" do url = substring url 1 (url.count - 1)
	b64 = (dotNetClass "System.Convert").ToBase64String ((dotNetClass "System.IO.File").ReadAllBytes img)
	body = "{\"image\":\"" + b64 + "\",\"texture\":false,\"type\":\"glb\",\"seed\":1234,\"num_inference_steps\":" + ((steps as integer) as string) + ",\"octree_resolution\":" + ((oct as integer) as string) + "}"
	b64 = undefined
	wc = dotNetObject "System.Net.WebClient"
	wc.Headers.Add "Content-Type" "application/json"
	js = try (wc.UploadString (url + "/send") "POST" body) catch (undefined)
	if js == undefined then
	(
		-- a server without the queue: the model asked for at once (3d Max waits until it is made)
		if lbl != undefined then (lbl.text = "Generating the model (3ds Max waits)..."; windows.processPostedMessages())
		f = (getDir #temp) + "\\itq_h3d_" + (timeStamp() as string) + ".glb"
		el = try
		(
			wc = (dotNetClass "System.Net.WebRequest").Create (url + "/generate")
			wc.Method = "POST"; wc.ContentType = "application/json"; wc.Timeout = 1800000; wc.ReadWriteTimeout = 1800000
			b64 = (dotNetClass "System.Text.Encoding").UTF8.GetBytes body
			st = wc.GetRequestStream(); st.Write b64 0 b64.Length; st.Close()
			rest = wc.GetResponse(); st = rest.GetResponseStream()
			q1 = (dotNetClass "System.IO.File").Create f; st.CopyTo q1; q1.Close(); rest.Close()
			true
		)
		catch (false)
		if el and (getFileSize f) > 1000 then return f
		return "No answer from " + url + ". Start Hunyuan3D in its API mode (RUN.bat, then API 2.0) and check its address and port (the window of the server shows them)."
	)
	body = undefined
	k = findString js "uid"
	if k == undefined then return "The server answered without a job: " + js
	rest = substring js (k + 3) (-1)
	q1 = findString rest "\""; rest = substring rest (q1 + 1) (-1)
	q1 = findString rest "\""; uid = substring rest 1 (q1 - 1)
	t0 = timeStamp()
	while true do
	(
		for k = 1 to 20 do (sleep 0.1; windows.processPostedMessages())
		el = (timeStamp() - t0) / 1000
		if keyboard.escPressed then return "Stopped."
		if el > 1800 then return "No model after 30 minutes."
		if lbl != undefined then lbl.text = "Generating the model... " + (el as string) + " s (Esc stops)"
		wc = dotNetObject "System.Net.WebClient"
		st = try (wc.DownloadString (url + "/status/" + uid)) catch (undefined)
		if st == undefined then continue
		k = findString st "model_base64"
		if k != undefined then
		(
			rest = substring st (k + 12) (-1); st = undefined
			q1 = findString rest "\""; rest = substring rest (q1 + 1) (-1)
			q1 = findString rest "\""; rest = substring rest 1 (q1 - 1)
			f = (getDir #temp) + "\\itq_h3d_" + uid + ".glb"
			(dotNetClass "System.IO.File").WriteAllBytes f ((dotNetClass "System.Convert").FromBase64String rest)
			return f
		)
	)
)
fn ITQ_MeshToBuilding nd knownH:0.0 cutBelow:0.3 stepZ:0.0 sty:"Modern" typ:"General" =
(
	local r = ITQ_MeshStudy nd knownH:knownH cutBelow:cutBelow stepZ:stepZ, f, fo, bn, gm = units.decodeValue "1m"
	if classOf r == String then (messageBox r title:"ITQ Building from a mesh"; return undefined)
	f = (getDir #temp) + "\\itq_mesh_study.itqb"
	fo = try (createFile f encoding:#utf8 writeBOM:false) catch (createFile f)
	format "itqb = 1\nname = %_study\nstyle = %\ntype = %\nbDomeOn = false\nbMinN = 0\n" nd.name sty typ to:fo
	for ln in (filterString r[1] "\n") do format "part = %\n" ln to:fo
	close fo
	bn = ITQ_BuildFromDesc f pos:[r[3].x / gm, r[3].y / gm, r[3].z / gm]
	-- at the place of the mesh, turned as it is
	if bn != undefined and (isValidNode bn) then bn.transform = (rotateZMatrix r[2]) * (transMatrix r[3])
	bn
)
rollout ITQ_DX_Roll "Building description (.itqb)"
(
	label l1 "A building from a description file," align:#left
	label l2 "or a building written to one." align:#left
	button btnRead "Build from a file..." width:190 height:28
	button btnWrite "Save the selected building..." width:190
	button btnHelp "The file format (help)" width:190
	group "A mesh or a photo scan into a building"
	(
		spinner spMH "Real height (0 = as is):" range:[0, 1000, 0] type:#float fieldwidth:45 align:#right
		spinner spMG "Ground cut (m):" range:[0, 20, 0.3] type:#float fieldwidth:45 align:#right
		spinner spMZ "Cut every (0 = auto):" range:[0, 10, 0] type:#float fieldwidth:45 align:#right
		button btnMesh "Rebuild the selected mesh" width:190 height:26 tooltip:"The mesh is cut level by level; every part that keeps its plan becomes a block with that exact plan, built at the same place. A photo scan: crop the ground and the trees first, and reduce it to a few hundred thousand faces."
		button btnMeshF "Import a mesh file and rebuild..." width:190 tooltip:"A model from any generator or scan (glb, gltf, obj, fbx, stl): imported, rebuilt as ITQ parts, then hidden."
	)
	group "A photo into a building (Hunyuan3D, local)"
	(
		label lH1 "Server (Hunyuan3D in API mode):" align:#left
		edittext etH3U "" text:"http://127.0.0.1:8080" width:196 align:#center
		spinner spH3S "Steps:" range:[5, 100, 30] type:#integer fieldwidth:45 align:#right
		spinner spH3O "Detail (octree):" range:[64, 512, 256] type:#integer fieldwidth:45 align:#right
		button btnH3 "A photo into a building..." width:190 height:26 tooltip:"One clear photo of the building (the whole of it, little else): the model is made on this computer by Hunyuan3D, then rebuilt as ITQ parts at the real height above. Close heavy scenes first: both use the graphics card."
	)
	label l3 "" align:#left
	on btnRead pressed do
	(
		local f = getOpenFileName caption:"ITQAN building description" types:"ITQAN building (*.itqb)|*.itqb|Text (*.txt)|*.txt|All|*.*|", p = [0, 0, 0], nd
		if f != undefined then
		(
			if selection.count > 0 then p = [selection.max.x + 20.0, selection.min.y, 0] / (units.decodeValue "1m")
			nd = ITQ_BuildFromDesc f pos:p
			if nd != undefined and (isValidNode nd) then
			(
				select nd; try (max modify mode) catch ()
				l3.text = if ITQ_DX_Warn.count > 0 then (ITQ_DX_Warn.count as string + " notes (see the Listener)") else "Built."
			)
			else l3.text = "Not built (see the Listener)."
		)
	)
	on btnWrite pressed do
	(
		local f
		if selection.count != 1 or not (ITQ_BX_IsBld selection[1]) then messageBox "Select one ITQ Building." title:"ITQ Building description"
		else
		(
			f = getSaveFileName caption:"Save the building description" filename:(selection[1].name + ".itqb") types:"ITQAN building (*.itqb)|*.itqb|"
			if f != undefined then (if ITQ_WriteDesc selection[1] f then l3.text = "Saved." else l3.text = "Not saved.")
		)
	)
	on btnMesh pressed do
	(
		local nd = if selection.count == 1 then selection[1] else undefined, bn
		if nd == undefined or (ITQ_BX_IsBld nd) then messageBox "Select one mesh (a scan or any model)." title:"ITQ Building from a mesh"
		else
		(
			l3.text = "Cutting the mesh..."
			bn = ITQ_MeshToBuilding nd knownH:spMH.value cutBelow:spMG.value stepZ:spMZ.value
			l3.text = if bn != undefined then "Built beside the mesh, at its place." else "Not built."
			if bn != undefined then select bn
		)
	)
	on btnMeshF pressed do
	(
		local f = getOpenFileName caption:"A mesh to rebuild as a building" types:"Models (*.glb;*.gltf;*.obj;*.fbx;*.stl)|*.glb;*.gltf;*.obj;*.fbx;*.stl|All|*.*|", nd, bn
		if f != undefined then
		(
			l3.text = "Importing..."
			nd = ITQ_MS_Import f
			if classOf nd == String then (l3.text = "Not imported."; messageBox nd title:"ITQ Building from a mesh")
			else
			(
				l3.text = "Cutting the mesh..."
				bn = ITQ_MeshToBuilding nd knownH:spMH.value cutBelow:spMG.value stepZ:spMZ.value
				if bn != undefined then (hide nd; select bn; l3.text = "Built (the mesh is hidden: " + nd.name + ").") else l3.text = "Not built (the mesh stays)."
			)
		)
	)
	on btnH3 pressed do
	(
		local img, f, nd, bn
		if spMH.value <= 0.1 then messageBox "Enter the real height of the building first (Real height, above): the generated model has no real size." title:"A photo into a building"
		else
		(
			img = getOpenFileName caption:"A photo of the building" types:"Images (*.jpg;*.jpeg;*.png;*.webp)|*.jpg;*.jpeg;*.png;*.webp|All|*.*|"
			if img != undefined then
			(
				l3.text = "Sending the photo..."
				f = ITQ_H3D_Run etH3U.text img spH3S.value spH3O.value lbl:l3
				if not (doesFileExist f) then (l3.text = "No model."; messageBox f title:"A photo into a building")
				else
				(
					l3.text = "Importing the model..."
					nd = ITQ_MS_Import f
					if classOf nd == String then (l3.text = "Not imported."; messageBox (nd + "\n\nThe model was saved: " + f) title:"A photo into a building")
					else
					(
						nd.name = uniqueName ((getFilenameFile img) + "_h3d")
						l3.text = "Cutting the model..."
						bn = ITQ_MeshToBuilding nd knownH:spMH.value cutBelow:spMG.value stepZ:spMZ.value
						if bn != undefined then (hide nd; select bn; l3.text = "Built (the model is hidden: " + nd.name + ").") else l3.text = "Not built (the model stays)."
					)
				)
			)
		)
	)
	on btnHelp pressed do messageBox "One value per line:  key = value   (# starts a note). Sizes in metres from the building's pivot.\n\nstyle = Modern     sub = Deconstructivist     dec = radical\ntype = Villa     variant = Twin villa\nfloors = 3   width = 18   depth = 12   floor_height = 3.3   ground_height = 4   seed = 5\nany setting by its name:  bRoof = 2   bWinW = 1.8 ...\nposition = x,y     rotation = degrees\n\nplan = z | x,y x,y x,y ...   [| a hole]\nelevation_front = x,z x,z ...     elevation_side = y,z ...\nopening_front = x0,z0 x1,z1     opening_side = y0,z0 y1,z1\nmass = z0,z1 | x,y ... [| top corners x,y,z ...]   (floors inside)\nmass glass = ...  (glass, floors inside)    mass body / blade / void = ..." title:"ITQ Building description"
)
fn ITQ_DescOpen =
(
	if ITQ_DX_Fl != undefined then (try (closeRolloutFloater ITQ_DX_Fl) catch ())
	ITQ_DX_Fl = newRolloutFloater "ITQ Building description" 236 470
	addRollout ITQ_DX_Roll ITQ_DX_Fl
	ITQ_DX_Fl
)
