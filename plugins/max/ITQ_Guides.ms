-- ITQAN Tools | Composition guides drawn inside the render frame of the active viewport
-- Supported: 3ds Max 2016 - 2027 (any renderer: Corona, V-Ray, Arnold, Scanline)
-- Guides: rule of thirds, golden ratio grid, golden cross, diagonals, golden triangles, center,
-- golden (Fibonacci) spiral, Fibonacci circles. Several can be shown together; flip and thickness options.
global ITQ_GuideSet
global ITQ_GuideNames
global ITQ_GuideColor
global ITQ_GuidesOn
global ITQ_GuideFlipH
global ITQ_GuideFlipV
global ITQ_GuideThick
global ITQ_DrawGuides
global ITQ_DrawGuidesCore
global ITQ_ToggleGuides
ITQ_GuideNames = #("Rule of thirds", "Golden ratio grid", "Golden cross", "Diagonals", "Golden triangles", "Center cross", "Golden spiral", "Fibonacci circles")
if ITQ_GuideSet == undefined or ITQ_GuideSet.count != ITQ_GuideNames.count then ITQ_GuideSet = #(true, false, false, false, false, false, false, false)
if ITQ_GuideColor == undefined then ITQ_GuideColor = color 255 200 40
if ITQ_GuidesOn == undefined then ITQ_GuidesOn = false
if ITQ_GuideFlipH == undefined then ITQ_GuideFlipH = false
if ITQ_GuideFlipV == undefined then ITQ_GuideFlipV = false
if ITQ_GuideThick == undefined then ITQ_GuideThick = 1

global ITQ_GuidesCB
-- the render frame (safe frame live area) of the active viewport, in the same pixel units gw draws with.
-- The window size is measured by projecting the view centre, so the guides stay on the safe frame
-- with any Windows display scaling (125%, 150% ...) and any viewport size.
fn ITQ_FrameRect =
(
	local vw, vh, itm, c, sx, sy, ra, fw, fh
	gw.setTransform (matrix3 1)
	vw = gw.getWinSizeX() as float
	vh = gw.getWinSizeY() as float
	try
	(
		itm = inverse (getViewTM())
		c = gw.wTransPoint ([0, 0, -100] * itm)
		sx = c.x / (vw / 2.0); sy = c.y / (vh / 2.0)
		if sx > 0.3 and sx < 4.0 and sy > 0.3 and sy < 4.0 then (vw *= sx; vh *= sy)
	)
	catch ()
	ra = (renderWidth as float) / (amax #(renderHeight, 1))
	ra *= (try (renderPixelAspect) catch 1.0)
	fw = vw; fh = vw / ra
	if fh > vh then (fh = vh; fw = vh * ra)
	#((vw - fw) / 2.0, (vh - fh) / 2.0, fw, fh)
)

-- NOTE: every function declares its locals once at the top and uses plain loops (no "for ... collect"):
-- re-declaring locals in sibling blocks together with collect-closures makes MAXScript mix up variables.

-- one normalized point (0..1, origin bottom-left) -> gw pixel point, with flips and a pixel offset
fn ITQ_GPix p fr ox oy =
(
	local u = p.x, v = p.y
	if ITQ_GuideFlipH == true then u = 1.0 - u
	if ITQ_GuideFlipV == true then v = 1.0 - v
	[fr[1] + u * fr[3] + ox, fr[2] + fr[4] - v * fr[4] + oy, 0.0]
)

-- draw a polyline given in normalized frame coordinates, with thickness
fn ITQ_GLine pts fr closed:false =
(
	local offs, oi, i, o, sp
	offs = case ITQ_GuideThick of
	(
		2: #([0, 0], [1, 0], [0, 1])
		3: #([0, 0], [1, 0], [0, 1], [-1, 0], [0, -1])
		default: #([0, 0])
	)
	for oi = 1 to offs.count do
	(
		o = offs[oi]
		sp = #()
		for i = 1 to pts.count do append sp (ITQ_GPix pts[i] fr o.x o.y)
		if sp.count >= 2 then gw.wPolyline sp closed
	)
	OK
)
fn ITQ_GSeg x0 y0 x1 y1 fr = ITQ_GLine #([x0, y0], [x1, y1]) fr

-- swap axes for portrait frames
fn ITQ_NP p portrait = (if portrait == true then [p.y, p.x] else [p.x, p.y])

-- golden rectangle subdivision in normalized coordinates
-- returns an array of #(square, arc): square = #(x, y, w, h), arc = #(cx, cy, rx, ry, a0, a1)
fn ITQ_GoldenSquares =
(
	local phi, rx, ry, rw, rh, res, k, m, s, sq, arc, i
	phi = (1.0 + (sqrt 5.0)) / 2.0
	rx = 0.0; ry = 0.0; rw = phi; rh = 1.0
	res = #()
	for k = 0 to 11 do
	(
		m = mod k 4
		if m == 0 then (s = rh; sq = #(rx, ry, s); arc = #(rx + s, ry, s, 180.0, 90.0); rx += s; rw -= s)
		else if m == 1 then (s = rw; sq = #(rx, ry + rh - s, s); arc = #(rx, ry + rh - s, s, 90.0, 0.0); rh -= s)
		else if m == 2 then (s = rh; sq = #(rx + rw - s, ry, s); arc = #(rx + rw - s, ry + rh, s, 0.0, -90.0); rw -= s)
		else (s = rw; sq = #(rx, ry, s); arc = #(rx + s, ry + s, s, -90.0, -180.0); ry += s; rh -= s)
		-- normalize: x / phi, y / 1
		append res #(#(sq[1] / phi, sq[2], sq[3] / phi, sq[3]), #(arc[1] / phi, arc[2], arc[3] / phi, arc[3], arc[4], arc[5]))
	)
	res
)

fn ITQ_DrawSquare sq portrait fr =
(
	local x0, y0, x1, y1, pts
	x0 = sq[1]; y0 = sq[2]; x1 = sq[1] + sq[3]; y1 = sq[2] + sq[4]
	pts = #()
	append pts (ITQ_NP [x0, y0] portrait)
	append pts (ITQ_NP [x1, y0] portrait)
	append pts (ITQ_NP [x1, y1] portrait)
	append pts (ITQ_NP [x0, y1] portrait)
	ITQ_GLine pts fr closed:true
)
fn ITQ_DrawArc arc portrait fr =
(
	local pts, i, a, pa
	pts = #()
	for i = 0 to 24 do
	(
		a = arc[5] + (arc[6] - arc[5]) * i / 24.0
		pa = [arc[1] + arc[3] * (cos a), arc[2] + arc[4] * (sin a)]
		append pts (ITQ_NP pa portrait)
	)
	ITQ_GLine pts fr
)
fn ITQ_DrawCircle sq portrait fr =
(
	local pts, i, a, cx, cy, pa
	cx = sq[1] + sq[3] / 2.0; cy = sq[2] + sq[4] / 2.0
	pts = #()
	for i = 0 to 47 do
	(
		a = i * 7.5
		pa = [cx + sq[3] / 2.0 * (cos a), cy + sq[4] / 2.0 * (sin a)]
		append pts (ITQ_NP pa portrait)
	)
	ITQ_GLine pts fr closed:true
)

fn ITQ_DrawGuidesCore =
(
	local fr, phi, portrait, g, k, w, h, d2, t1, t2, sqs, i, r
	if ITQ_GuidesOn != true then return OK
	fr = ITQ_FrameRect()
	if fr[3] < 4 or fr[4] < 4 then return OK
	gw.setTransform (matrix3 1)
	gw.setColor #line ITQ_GuideColor
	phi = 0.618034
	portrait = fr[4] > fr[3]
	g = ITQ_GuideSet
	if g[1] then (ITQ_GSeg (1.0 / 3.0) 0 (1.0 / 3.0) 1 fr; ITQ_GSeg (2.0 / 3.0) 0 (2.0 / 3.0) 1 fr; ITQ_GSeg 0 (1.0 / 3.0) 1 (1.0 / 3.0) fr; ITQ_GSeg 0 (2.0 / 3.0) 1 (2.0 / 3.0) fr)
	if g[2] then (ITQ_GSeg (1.0 - phi) 0 (1.0 - phi) 1 fr; ITQ_GSeg phi 0 phi 1 fr; ITQ_GSeg 0 (1.0 - phi) 1 (1.0 - phi) fr; ITQ_GSeg 0 phi 1 phi fr)
	if g[3] then (ITQ_GSeg phi 0 phi 1 fr; ITQ_GSeg 0 phi 1 phi fr)
	if g[4] then (ITQ_GSeg 0 0 1 1 fr; ITQ_GSeg 0 1 1 0 fr)
	if g[5] then
	(
		-- main diagonal plus perpendiculars from the two other corners (exact in pixel space)
		w = fr[3]; h = fr[4]
		d2 = w * w + h * h
		t1 = (h * h) / d2; t2 = (w * w) / d2
		ITQ_GSeg 0 0 1 1 fr
		ITQ_GSeg 0 1 t1 t1 fr
		ITQ_GSeg 1 0 t2 t2 fr
	)
	if g[6] then (ITQ_GSeg 0.5 0 0.5 1 fr; ITQ_GSeg 0 0.5 1 0.5 fr)
	if g[7] or g[8] then
	(
		sqs = ITQ_GoldenSquares()
		for i = 1 to sqs.count do
		(
			r = sqs[i]
			if g[7] then (ITQ_DrawSquare r[1] portrait fr; ITQ_DrawArc r[2] portrait fr)
			if g[8] then (ITQ_DrawCircle r[1] portrait fr; if not g[7] then ITQ_DrawSquare r[1] portrait fr)
		)
	)
	-- frame border
	ITQ_GLine #([0, 0], [1, 0], [1, 1], [0, 1]) fr closed:true
	gw.enlargeUpdateRect #whole
	gw.updateScreen()
	OK
)
-- redraw callback: an error turns the guides off once instead of popping up on every redraw
fn ITQ_DrawGuides =
(
	try (ITQ_DrawGuidesCore())
	catch
	(
		ITQ_GuidesOn = false
		try (unregisterRedrawViewsCallback ITQ_GuidesCB) catch ()
		try (unregisterRedrawViewsCallback ITQ_DrawGuides) catch ()
		try (ITQ_CameraTools.cbG.checked = false) catch ()
		format "ITQAN Guides error (guides turned off): %\n" (getCurrentException())
	)
	OK
)

fn ITQ_ToggleGuides state:unsupplied =
(
	-- remove the callback that is really registered (also one left by an older load of this script)
	if ITQ_GuidesCB != undefined then try (unregisterRedrawViewsCallback ITQ_GuidesCB) catch ()
	try (unregisterRedrawViewsCallback ITQ_DrawGuides) catch ()
	ITQ_GuidesCB = undefined
	ITQ_GuidesOn = if state == unsupplied then not ITQ_GuidesOn else state
	if ITQ_GuidesOn then (ITQ_GuidesCB = ITQ_DrawGuides; registerRedrawViewsCallback ITQ_GuidesCB)
	completeRedraw()
	ITQ_GuidesOn
)

-- (re)loading this file while the guides are on: replace the old callback with the new code
if ITQ_GuidesOn == true then ITQ_ToggleGuides state:true
