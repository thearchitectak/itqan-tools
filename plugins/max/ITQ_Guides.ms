-- ITQAN Tools | Composition guides drawn inside the render safe frame of the active viewport
global ITQ_GuideType
global ITQ_GuideColor
global ITQ_GuidesOn
global ITQ_DrawGuides
global ITQ_ToggleGuides
if ITQ_GuideType == undefined then ITQ_GuideType = 1
if ITQ_GuideColor == undefined then ITQ_GuideColor = color 255 200 40
if ITQ_GuidesOn == undefined then ITQ_GuidesOn = false

fn ITQ_FrameRect =
(
	local vw = gw.getWinSizeX() as float
	local vh = gw.getWinSizeY() as float
	local ra = (renderWidth as float) / (amax #(renderHeight, 1))
	ra *= (try (renderPixelAspect) catch 1.0)
	local fw = vw, fh = vw / ra
	if fh > vh then (fh = vh; fw = vh * ra)
	-- safe frame live area sits slightly inside; keep the full render region
	#((vw - fw) / 2.0, (vh - fh) / 2.0, fw, fh)
)

fn ITQ_Line x0 y0 x1 y1 =
(
	gw.wPolyline #([x0, y0, 0], [x1, y1, 0]) false
)

fn ITQ_DrawGuides =
(
	if not ITQ_GuidesOn then return OK
	local r = ITQ_FrameRect()
	local x = r[1], y = r[2], w = r[3], h = r[4]
	gw.setTransform (matrix3 1)
	gw.setColor #line ITQ_GuideColor
	local phi = 0.618034
	case ITQ_GuideType of
	(
		1: ( -- rule of thirds
			for k in #(1.0/3.0, 2.0/3.0) do
			(
				ITQ_Line (x + w * k) y (x + w * k) (y + h)
				ITQ_Line x (y + h * k) (x + w) (y + h * k)
			)
		)
		2: ( -- golden ratio (phi grid)
			for k in #(1.0 - phi, phi) do
			(
				ITQ_Line (x + w * k) y (x + w * k) (y + h)
				ITQ_Line x (y + h * k) (x + w) (y + h * k)
			)
		)
		3: ( -- diagonals
			ITQ_Line x y (x + w) (y + h)
			ITQ_Line (x + w) y x (y + h)
		)
		4: ( -- golden triangles: main diagonal + perpendiculars from the other corners
			ITQ_Line x (y + h) (x + w) y
			local d2 = w * w + h * h
			local t1 = (h * h) / d2, t2 = (w * w) / d2
			ITQ_Line x y (x + w * t1) (y + h - h * t1)
			ITQ_Line (x + w) (y + h) (x + w * t2) (y + h - h * t2)
		)
		5: ( -- center cross + thirds
			ITQ_Line (x + w / 2) y (x + w / 2) (y + h)
			ITQ_Line x (y + h / 2) (x + w) (y + h / 2)
			for k in #(1.0/3.0, 2.0/3.0) do
			(
				ITQ_Line (x + w * k) y (x + w * k) (y + h)
				ITQ_Line x (y + h * k) (x + w) (y + h * k)
			)
		)
	)
	-- frame border
	gw.wPolyline #([x, y, 0], [x + w, y, 0], [x + w, y + h, 0], [x, y + h, 0]) true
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
