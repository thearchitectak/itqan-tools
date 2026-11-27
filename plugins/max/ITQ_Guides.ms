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
global ITQ_ToggleGuides
ITQ_GuideNames = #("Rule of thirds", "Golden ratio grid", "Golden cross", "Diagonals", "Golden triangles", "Center cross", "Golden spiral", "Fibonacci circles")
if ITQ_GuideSet == undefined or ITQ_GuideSet.count != ITQ_GuideNames.count then ITQ_GuideSet = #(true, false, false, false, false, false, false, false)
if ITQ_GuideColor == undefined then ITQ_GuideColor = color 255 200 40
if ITQ_GuidesOn == undefined then ITQ_GuidesOn = false
if ITQ_GuideFlipH == undefined then ITQ_GuideFlipH = false
if ITQ_GuideFlipV == undefined then ITQ_GuideFlipV = false
if ITQ_GuideThick == undefined then ITQ_GuideThick = 1

fn ITQ_FrameRect =
(
	local vw = gw.getWinSizeX() as float
	local vh = gw.getWinSizeY() as float
	local ra = (renderWidth as float) / (amax #(renderHeight, 1))
	ra *= (try (renderPixelAspect) catch 1.0)
	local fw = vw, fh = vw / ra
	if fh > vh then (fh = vh; fw = vh * ra)
	#((vw - fw) / 2.0, (vh - fh) / 2.0, fw, fh)
)

-- draw a polyline given in normalized frame coordinates (0..1, origin bottom-left), with flips and thickness
fn ITQ_GLine pts fr closed:false =
(
	local fx = fr[1], fy = fr[2], fw = fr[3], fh = fr[4]
	local offs = case ITQ_GuideThick of
	(
		2: #([0, 0], [1, 0], [0, 1])
		3: #([0, 0], [1, 0], [0, 1], [-1, 0], [0, -1])
		default: #([0, 0])
	)
	for o in offs do
	(
		local sp = for p in pts collect
		(
			local u = if ITQ_GuideFlipH then 1.0 - p.x else p.x
			local v = if ITQ_GuideFlipV then 1.0 - p.y else p.y
			[fx + u * fw + o.x, fy + fh - v * fh + o.y, 0]
		)
		gw.wPolyline sp closed
	)
)
fn ITQ_GSeg x0 y0 x1 y1 fr = ITQ_GLine #([x0, y0], [x1, y1]) fr

-- golden rectangle subdivision in normalized coordinates (works for landscape and portrait frames)
fn ITQ_GoldenSquares portrait =
(
	local phi = (1.0 + (sqrt 5.0)) / 2.0
	-- work in a phi x 1 rectangle, then normalize
	local rx = 0.0, ry = 0.0, rw = phi, rh = 1.0
	local res = #()
	for k = 0 to 11 do
	(
		local sq, arc
		case (mod k 4) of
		(
			0: (local s = rh; sq = #(rx, ry, s); arc = #(rx + s, ry, s, 180.0, 90.0); rx += s; rw -= s)
			1: (local s = rw; sq = #(rx, ry + rh - s, s); arc = #(rx, ry + rh - s, s, 90.0, 0.0); rh -= s)
			2: (local s = rh; sq = #(rx + rw - s, ry, s); arc = #(rx + rw - s, ry + rh, s, 0.0, -90.0); rw -= s)
			3: (local s = rw; sq = #(rx, ry, s); arc = #(rx + s, ry + s, s, -90.0, -180.0); ry += s; rh -= s)
		)
		append res #(sq, arc)
	)
	-- normalize: x / phi, y / 1 ; portrait swaps axes
	for r in res collect
	(
		local sq = r[1], arc = r[2]
		#(#(sq[1] / phi, sq[2], sq[3] / phi, sq[3]), #(arc[1] / phi, arc[2], arc[3] / phi, arc[3], arc[4], arc[5]))
	)
)
fn ITQ_NP p portrait = if portrait then [p.y, p.x] else p

fn ITQ_DrawGuides =
(
	if not ITQ_GuidesOn then return OK
	local fr = ITQ_FrameRect()
	gw.setTransform (matrix3 1)
	gw.setColor #line ITQ_GuideColor
	local phi = 0.618034
	local portrait = fr[4] > fr[3]
	local g = ITQ_GuideSet
	if g[1] then for k in #(1.0 / 3.0, 2.0 / 3.0) do (ITQ_GSeg k 0 k 1 fr; ITQ_GSeg 0 k 1 k fr)
	if g[2] then for k in #(1.0 - phi, phi) do (ITQ_GSeg k 0 k 1 fr; ITQ_GSeg 0 k 1 k fr)
	if g[3] then (ITQ_GSeg phi 0 phi 1 fr; ITQ_GSeg 0 phi 1 phi fr)
	if g[4] then (ITQ_GSeg 0 0 1 1 fr; ITQ_GSeg 0 1 1 0 fr)
	if g[5] then
	(
		-- main diagonal plus perpendiculars from the two other corners (in pixel space, then normalized)
		local w = fr[3], h = fr[4]
		local d2 = w * w + h * h
		local t1 = (h * h) / d2, t2 = (w * w) / d2
		ITQ_GSeg 0 0 1 1 fr
		ITQ_GSeg 0 1 t1 t1 fr
		ITQ_GSeg 1 0 t2 t2 fr
	)
	if g[6] then (ITQ_GSeg 0.5 0 0.5 1 fr; ITQ_GSeg 0 0.5 1 0.5 fr)
	if g[7] or g[8] then
	(
		local sqs = ITQ_GoldenSquares portrait
		for r in sqs do
		(
			local sq = r[1], arc = r[2]
			if g[7] then
			(
				-- square outline
				local x0 = sq[1], y0 = sq[2], x1 = sq[1] + sq[3], y1 = sq[2] + sq[4]
				ITQ_GLine (for p in #([x0, y0], [x1, y0], [x1, y1], [x0, y1]) collect ITQ_NP p portrait) fr closed:true
				-- quarter arc (elliptical when the frame is not a golden rectangle)
				local pts = for i = 0 to 16 collect
				(
					local a = arc[5] + (arc[6] - arc[5]) * i / 16.0
					ITQ_NP [arc[1] + arc[3] * (cos a), arc[2] + arc[4] * (sin a)] portrait
				)
				ITQ_GLine pts fr
			)
			if g[8] then
			(
				local cx = sq[1] + sq[3] / 2.0, cy = sq[2] + sq[4] / 2.0
				local pts = for i = 0 to 47 collect (local a = i * 7.5; ITQ_NP [cx + sq[3] / 2.0 * (cos a), cy + sq[4] / 2.0 * (sin a)] portrait)
				ITQ_GLine pts fr closed:true
				if not g[7] then
				(
					local x0 = sq[1], y0 = sq[2], x1 = sq[1] + sq[3], y1 = sq[2] + sq[4]
					ITQ_GLine (for p in #([x0, y0], [x1, y0], [x1, y1], [x0, y1]) collect ITQ_NP p portrait) fr closed:true
				)
			)
		)
	)
	-- frame border
	ITQ_GLine #([0, 0], [1, 0], [1, 1], [0, 1]) fr closed:true
	gw.enlargeUpdateRect #whole
	gw.updateScreen()
	OK
)

fn ITQ_ToggleGuides state:unsupplied =
(
	unregisterRedrawViewsCallback ITQ_DrawGuides
	ITQ_GuidesOn = if state == unsupplied then not ITQ_GuidesOn else state
	if ITQ_GuidesOn then registerRedrawViewsCallback ITQ_DrawGuides
	completeRedraw()
	ITQ_GuidesOn
)
