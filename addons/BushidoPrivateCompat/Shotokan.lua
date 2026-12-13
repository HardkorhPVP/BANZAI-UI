--[[
	BANZAI - Shotokan.lua  (Banzai Art)
	Part of BANZAI UI. Credits and notices: the docs folder of the Banzai addon.

	1.6.0-dev (part 3b): THE SHOTOKAN PLAYER LAYOUTS of BANZAI UI - EllesmereUI edition 1.1.2 (its Shotokan.lua,
	ShotokanArt.lua and the identity emblem of UnitArt.lua), on ElvUI. Chosen in BANZAI > UNIT FRAMES > FRAME STYLE or
	with /banzai frame shotokan | ghost | shotokansplit; BANZAI CLASSIC stays the default.

	  SHOTOKAN        one block, top to bottom: the class resource bar (Resource.lua, part 3a), the class emblem, ONE
	                  health bar in the SAME art frame as the resource bar (the specialisation's frame sprite at its own
	                  size, never stretched; the fill measured in that frame's own art, ShotokanArt.lua)
	  SHOTOKAN GHOST  the same block without the emblem: a large faded class emblem behind both bars (ghostOpacity,
	                  5 - 40 %), on a strata under them
	  SHOTOKAN SPLIT  one ROW: the health bar in the frame art on the left, the class emblem as the hub, the class
	                  resource bar in the same art on the right; the cast bar above the row or below it (shotokanCast),
	                  the name and the specialisation under the row; the frames' ends at the emblem's edge or touching
	                  its art (emblemGap)

	On ElvUI. The Player's unit frame stays ElvUI's own ElvUF_Player - secure, clickable, fed by the game. BANZAI's
	ElvUI profile layer (BushidoPrivateRestore, T.ShotokanLeaves) sizes it to the health bar's room, detaches its power
	bar into the resource slot, turns its own texts, portrait and info panel off, and places it with ElvUI's mover
	"Player Frame". Banzai Art then hangs its whole block on ElvUF_Player: the health bar's room stands exactly over
	the ElvUI frame (clicks on the bar reach it), ElvUI's own health bar is made invisible under it (alpha only), and
	ElvUI's mover moves the whole block. The class resource bar's anchor hangs on the block while a Shotokan layout
	shows (its own mover "BANZAI Class Resource" is not listed then) and goes back to its mover afterwards.
	  BANZAI's bar owns the Player's power: ElvUI's detached power bar is invisible while BANZAI's class resource bar is
	drawn (a skin around the primary power, or a pip row with its power strip - Resource.STRIP); with the resource bar
	style Normal, a class switched off, a value the client withholds, ElvUI's own power bar and class bar stand in the
	resource slot instead.
	  The cast bar is BANZAI SPLIT's bamboo cast bar (CastBar.lua; BANZAI > UNIT FRAMES > SPLIT CAST BAR), BANZAI's own
	frame on the block: in the emblem's slot (Shotokan, Ghost: the emblem dims while a cast runs) or above / below the row
	(Shotokan Split). With the bamboo cast bar off, ElvUI's own player cast bar stays as the profile has it.
	  Target, Focus, Target-of-Target and party are BANZAI SPLIT's, untouched (the profile's split layer).

	Whose frames. Everything here is BANZAI's own, plain and mouse-disabled: built, sized and placed out of combat only;
	in combat only values, texts and alpha change. Nothing of ElvUI's profile is written here (the layer is
	BushidoPrivateRestore's, recorded so the classic values come back exactly).

	Secret values (Midnight). Health goes from the game straight into the status bar, unread; the value text through
	the client's own AbbreviateNumbers, the percent through the client's own UnitHealthPercent; where the client has
	neither and the numbers are plain, BANZAI calculates; otherwise that text stays empty. The cast is Split.ReadCast's
	(the name passed on unread, the game's duration object to the bar's timer).

	WoW Forever (1.6.0 part 3e): the same block. The frames are the class resource bar's art for the class and its
	leading talent tree where Resource.FOREVER names one, else the plain frame (as a Retail character without art);
	the emblem is the class's, with the talent-tree art Jiberish Icons names (Identity.SpecOf), never a Retail
	specialisation's.
]]
local _, ns = ...
local Theme, Art = ns.Theme, ns.ResourceArt

local Shotokan = {}
ns.Shotokan = Shotokan
if ns.Compat then ns.Compat.Shotokan = Shotokan end -- BANZAI's settings and /banzai talk to it through Banzai Art

-- gap: between the block's parts; emblem: its diameter; band: the health bar's height over a pip row, of the pip's
-- own height; plain: the frame of a character without BANZAI art; ghost: the faded emblem's size, of the block's
-- height. All BANZAI units at 100 % (the EllesmereUI edition's numbers).
-- cast: dim - the emblem's opacity while the player casts or channels; fade - how long the change takes (seconds).
-- name: floor - the name is never drawn smaller than this share of its size; gap - between the name and the spec.
Shotokan.GAP = 4
Shotokan.EMBLEM = 48
Shotokan.CAST = { dim = 0.25, fade = 0.15 }
Shotokan.NAME = { floor = 0.6, gap = 6 }
Shotokan.BAND = 0.62
Shotokan.PLAIN = { w = 224, h = 30, edge = 3 }
Shotokan.GHOST = 1.3
Shotokan.TEXT = { value = 11, name = 12, pad = 5, gap = 2 }
-- tuck: how far each frame's end reaches under the hub; mirror: a frame whose inner border stands more than this many
-- texels off its sprite's middle is ASYMMETRIC - the health frame is then drawn mirrored (both frames turn the same
-- end to the hub)
Shotokan.SPLIT = { tuck = 0, mirror = 8 }
Shotokan.HEALTH_LIGHT = 0.80 -- a health fill is never lighter than this (the white texts stand on it)
Shotokan.SPEC_WHOLE = 12
Shotokan.MASK_DIR = 'BanzaiChannel\\'
Shotokan.STYLES = { SHOTOKAN = true, GHOST = true, SHOTOKANSPLIT = true }
Shotokan.CAST_PLACES = { ABOVE = 'Above the row', BELOW = 'Below the row' }
Shotokan.EMBLEM_GAPS = { GAP = 'Gap', TOUCH = 'Touching' }

local function IsSecret(value)
	return issecretvalue and issecretvalue(value) or false
end

local function Active()
	return ns.Compat and ns.Compat.Active and ns.Compat.Active() or false
end

local function InCombat()
	return (InCombatLockdown and InCombatLockdown()) and true or false
end

function Shotokan.IsSplit(style) return style == 'SHOTOKANSPLIT' end

-- 1.6.0 (part 3e): Retail and WoW Forever
function Shotokan.Supported()
	return true
end

-- the profile carries the Shotokan layer this session (BANZAI SPLIT's session with the Shotokan Player)
function Shotokan:Session()
	local split = ns.Split
	return (Shotokan.Supported() and split and split.ShotokanPlayer and split:ShotokanPlayer()) and true or false
end

-- a Shotokan layout is chosen and its layer is this session's: the block is drawn
function Shotokan.Active(db)
	db = db or Theme:DB()
	return (Theme.IsShotokan(db.frameStyle) and Shotokan:Session()) and true or false
end

-- BANZAI's bar owns the Player's primary power: a Shotokan Player frame has no resource half of its own (whatever
-- "Keep the resource half of the split Player frame" says - that one is BANZAI SPLIT's). Resource.OwnsPower asks it.
function Shotokan:OwnsPower(db)
	return Shotokan.Active(db)
end

-- THE EMBLEM GAP (Shotokan Split; emblemGap, /banzai frame emblem gap | touch). GAP (the default): every frame's
-- sprite end at the emblem's edge (EMBLEM / 2 less SPLIT.tuck). TOUCH: each frame's visible art against the round
-- emblem - how far from the emblem's centre that end stands is measured in each art (ShotokanArt hub0: the frame's
-- left end at the hub, hub1: its right end; texels). A frame without that measure (the neutral frame, the plain one)
-- keeps the gap.
function Shotokan.EmblemGap(db)
	db = db or Theme:DB()
	return (db.emblemGap == 'TOUCH') and 'TOUCH' or 'GAP'
end
-- from the hub's centre to a frame's end, in BANZAI units at a scale: key - the art key; side - 'left' (the frame's
-- left end is at the hub: the resource bar, a mirrored health frame) or 'right' (the health frame)
function Shotokan.Reach(db, scale, key, side)
	local gap = (Shotokan.EMBLEM / 2 - Shotokan.SPLIT.tuck) * scale
	if Shotokan.EmblemGap(db) ~= 'TOUCH' then return gap end
	local m = key and ns.ShotokanArt and ns.ShotokanArt[key] or nil
	local hub = type(m) == 'table' and ((side == 'left') and m.hub0 or m.hub1) or nil
	if type(hub) ~= 'number' or hub <= 0 then return gap end
	return hub * Art.UNIT * scale
end
-- the resource bar's own art key while BANZAI draws it in its art (nil: the neutral frame, ElvUI's bar)
function Shotokan.ResourceKey()
	local Resource = ns.Resource
	if not (Resource and Resource.active and not Resource.neutral and Resource.rule) then return nil end
	return Resource.rule.art
end

-- does the health frame of the row stand mirrored? allowed: the sprite's inner border { x0, y0, x1, y1 } in texels
function Shotokan.NeedsMirror(sprite, allowed)
	if type(sprite) ~= 'table' or type(allowed) ~= 'table' then return false end
	return math.abs(allowed[1] - (sprite.w - allowed[3])) > Shotokan.SPLIT.mirror
end

-- a rectangle of a sprite w texels wide, mirrored left to right: x0, x1
function Shotokan.Mirror(w, x0, x1)
	return w - x1, w - x0
end

-- the cast bar's place in the row layout: 'ABOVE' (the default) or 'BELOW'
function Shotokan.CastPlace(db)
	db = db or Theme:DB()
	return (db.shotokanCast == 'BELOW') and 'BELOW' or 'ABOVE'
end

-- the ghost's opacity: 5 - 40 %. Anything that is not a number is the default; a number outside the nearest bound.
function Shotokan.ClampOpacity(value)
	local L = Theme.GHOST_OPACITY
	if type(value) ~= 'number' or value ~= value then return L[3] end
	if value < L[1] then return L[1] end
	if value > L[2] then return L[2] end
	return value
end

-- the specialisation the emblem is painted for: Retail - the player's; WoW Forever (part 3e) - the talent-tree ID
-- Jiberish Icons names for the player (Identity.SpecOf; nil: the class's emblem), never the Retail specialisation whose
-- frame art the class resource bar borrows
function Shotokan.EmblemSpec()
	if ns.Flavor and ns.Flavor.IsForever and ns.Flavor.IsForever() then
		local Identity = ns.Identity
		return Identity and Identity.SpecOf and Identity.SpecOf('player') or nil
	end
	local _, specID = ns.Resource.Player()
	return specID
end

-- the art of this character's specialisation, whatever the resource bar's style (nil: none - the plain frame), or
-- nil where the art gave way to the neutral BANZAI frame (Resource.FrameChoice) - then also why
function Shotokan.Art(db)
	local Resource = ns.Resource
	local class, specID = Resource.Player()
	local rule = Resource.Rule(class, specID)
	local art = Resource.ArtOf(rule)
	if art then
		local choice, why = Resource.FrameChoice(rule, db, 'health')
		if choice == 'NEUTRAL' then return nil, rule, why end
	end
	return art, rule
end

-- The health bar's place in an art: the frame sprite and the bar's rectangle in its texels (x0, y0, x1, y1), whether
-- the bar lies OVER the frame art (a pip frame's interior is painted) or under it (a skin's trough is open), how far
-- inside the bar's ends the value / the percent begins, the allowed area and the fill (ShotokanArt.lua)
function Shotokan.Window(art, key)
	if type(art) ~= 'table' then return nil end
	local m = key and ns.ShotokanArt and ns.ShotokanArt[key] or nil
	local sprite = (art.frame and art.window) and art.frame or art.pipframe
	if type(m) == 'table' and sprite and m.x1 > m.x0 and m.y1 > m.y0 and m.x0 >= 0 and m.y0 >= 0 and m.x1 <= sprite.w and m.y1 <= sprite.h then
		-- the fill is INSIDE the frame's inner border (the allowed area): a fill that is not is brought inside it
		local a = (type(m.ax0) == 'number' and type(m.ay0) == 'number' and type(m.ax1) == 'number' and type(m.ay1) == 'number') and { m.ax0, m.ay0, m.ax1, m.ay1 } or { m.x0, m.y0, m.x1, m.y1 }
		local x0, y0, x1, y1 = math.max(m.x0, a[1]), math.max(m.y0, a[2]), math.min(m.x1, a[3]), math.min(m.y1, a[4])
		if x1 > x0 and y1 > y0 then
			return sprite, x0, y0, x1, y1, m.over and true or false, m.tl or 0, m.tr or 0, a, Shotokan.Fill(m, sprite)
		end
	end
	if art.frame and art.window then
		local w = art.window
		return art.frame, w[1], w[2], w[3], w[4], false
	end
	if art.pipframe and art.span and art.pips then
		local tall = 0
		for _, key2 in ipairs(ns.Resource.PipKeys(art)) do
			local pip = art.pips[key2]
			if pip and pip.h > tall then tall = pip.h end
		end
		local half = tall * Shotokan.BAND / 2
		return art.pipframe, art.span[1], art.span[3] - half, art.span[2], art.span[3] + half, true
	end
	return nil
end

-- THE FILL FOLLOWS THE FRAME'S INNER BORDER: a skin frame's fill is its window (under the art); a pip frame's fill is
-- its painted channel's extent (over the art, cut to the channel by its mask, media\BanzaiChannel). Returns
-- { x0, y0, x1, y1 [, mask = { file, x, y, w, h, mirror }] } in texels, or nil (no measurement: the fill is the room).
function Shotokan.Fill(m, sprite)
	if type(m) ~= 'table' or type(m.fx0) ~= 'number' or type(m.fy0) ~= 'number' or type(m.fx1) ~= 'number' or type(m.fy1) ~= 'number' then return nil end
	if not (m.fx1 > m.fx0 and m.fy1 > m.fy0 and m.fx0 >= -1 and m.fy0 >= -1 and m.fx1 <= sprite.w + 1 and m.fy1 <= sprite.h + 1) then return nil end
	local f = { m.fx0, m.fy0, m.fx1, m.fy1 }
	if type(m.mask) == 'string' and type(m.mx) == 'number' and type(m.my) == 'number' and type(m.mw) == 'number' and type(m.mh) == 'number' then
		f.mask = { file = m.mask, x = m.mx, y = m.my, w = m.mw, h = m.mh, mirror = m.mirror }
	end
	return f
end

-- the cast bar's size: BANZAI SPLIT's Player cast bar (Split.Geometry: its interior and stalk at the frame scale)
function Shotokan.CastGeometry(db)
	local g = ns.Split.Geometry('player', db)
	return { height = g.castHeight, interior = g.castInterior, stalk = g.castStalk }
end

-- The block, in BANZAI units from the block's ORIGIN: the resource bar's centre (in the row: the hub's centre). The
-- resource bar's place and size (the slot), the emblem, the health frame and the health bar's room (wx, wy its centre;
-- ww, wh - ElvUF_Player stands exactly under it), the fill and the cast bar's place. Pure but for the resource bar's
-- laid-out size.
function Shotokan.Geometry(db)
	db = db or Theme:DB()
	local Resource = ns.Resource
	local scale = Resource.ClampScale(db.resourceScale)
	local unit = Art.UNIT * scale
	local art, rule, whyNeutral = Shotokan.Art(db)
	local sprite, x0, y0, x1, y1, over, tl, tr, allowed, fill = Shotokan.Window(art, rule and rule.art)
	local fw, fh
	if sprite then
		fw, fh = sprite.w * unit, sprite.h * unit
	else
		local P = Shotokan.PLAIN
		fw, fh = P.w * scale, P.h * scale
		x0, y0, x1, y1, over = P.edge / Art.UNIT, P.edge / Art.UNIT, (P.w - P.edge) / Art.UNIT, (P.h - P.edge) / Art.UNIT, true
	end
	-- the resource slot: BANZAI's bar when it is drawn, else the same frame's size (ElvUI's power bar stands there)
	local holder = Resource.holder
	local resW, resH = fw, fh
	if Resource.active and holder then
		local w, h = holder:GetWidth(), holder:GetHeight()
		if type(w) == 'number' and type(h) == 'number' and not IsSecret(w) and not IsSecret(h) and w >= 1 and h >= 1 then resW, resH = w, h end
	end
	local x, resY = 0, 0
	local cast = Shotokan.CastGeometry(db)
	if Shotokan.IsSplit(db.frameStyle) then
		return Shotokan.RowGeometry(db, { scale = scale, unit = unit, art = art, sprite = sprite, over = over, x = x, y = resY, fw = fw, fh = fh, resW = resW, resH = resH,
			x0 = x0, y0 = y0, x1 = x1, y1 = y1, tl = tl or 0, tr = tr or 0, allowed = allowed, neutralWhy = whyNeutral, fill = sprite and fill or nil, key = rule and rule.art or nil, cast = cast })
	end
	local ghost = db.frameStyle == 'GHOST'
	local gap = Shotokan.GAP * scale
	local emblem = ghost and 0 or Shotokan.EMBLEM * scale
	-- the slot between the bars: the emblem's, and the cast bar's (its whole bamboo outline fits in it)
	local slot = math.max(emblem, cast.height)
	local under = resY - resH / 2 - gap -- the resource bar's foot
	under = under - Resource.StripDrop() -- (only the strip "below" stands under the frame)
	local frameY = under - (slot + gap) - fh / 2
	local g = {
		scale = scale, unit = unit, ghost = ghost, art = art, sprite = sprite, over = over,
		x = x, resX = x, resY = resY, resW = resW, resH = resH, neutralWhy = whyNeutral,
		emblem = emblem, emblemY = under - slot / 2,
		slot = slot, castX = x, castY = under - slot / 2, castH = cast.height, cast = cast,
		frameW = fw, frameH = fh, frameX = x, frameY = frameY,
		ww = (x1 - x0) * unit, wh = (y1 - y0) * unit,
		wx = x - fw / 2 + (x0 + x1) / 2 * unit, wy = frameY + fh / 2 - (y0 + y1) / 2 * unit,
		x0 = x0 * unit, y0 = y0 * unit,
		textL = (tl or 0) * unit, textR = (tr or 0) * unit,
	}
	allowed = allowed or { x0, y0, x1, y1 }
	g.ax0, g.ay0, g.aw, g.ah = allowed[1] * unit, allowed[2] * unit, (allowed[3] - allowed[1]) * unit, (allowed[4] - allowed[2]) * unit
	Shotokan.FillGeometry(g, sprite and fill or nil, { x0, y0, x1, y1 }, sprite, false)
	g.top, g.bottom = resY + resH / 2, frameY - fh / 2
	g.castW = g.ww
	return g
end

-- the fill's rectangle in g (fx0, fy0, fw, fh: BANZAI units from the frame's top-left corner) and its mask (g.mask);
-- room: the text room x0 .. y1 (no fill measured: the fill is the room). A mirrored frame: the rectangle and the mask
-- mirrored with it - a frame without a mirrored mask file keeps the room (never a mask the wrong way round).
function Shotokan.FillGeometry(g, fill, room, sprite, mirrored)
	local unit = g.unit
	local f, mask = fill or room, fill and fill.mask or nil
	local fx0, fx1 = f[1], f[3]
	if mirrored and sprite then
		if fill and mask and not mask.mirror then
			f, mask = room, nil
			fx0, fx1 = Shotokan.Mirror(sprite.w, room[1], room[3])
		else
			fx0, fx1 = Shotokan.Mirror(sprite.w, f[1], f[3])
		end
	end
	g.fx0, g.fy0, g.fw, g.fh = fx0 * unit, f[2] * unit, (fx1 - fx0) * unit, (f[4] - f[2]) * unit
	g.mask = nil
	if mask then
		local mx, file = mask.x, mask.file
		if mirrored then mx, file = sprite.w - (mask.x + mask.w), mask.mirror end
		g.mask = { file = file, x = mx * unit, y = mask.y * unit, w = mask.w * unit, h = mask.h * unit }
	end
	return g
end

---------------------------------------------------------------------------
-- THE ROW (Shotokan Split), from the hub's centre (the block's origin): health frame | hub | resource bar, each
-- frame's end at the emblem's edge (or touching its art), both frames on the row's centre line. The cast bar over the
-- row's top or under the name line, on the hub's centre line, as wide as the health room. The name stands under the
-- row's left end, the specialisation under its right end.
---------------------------------------------------------------------------
function Shotokan.RowGeometry(db, p)
	local Resource = ns.Resource
	local scale, unit = p.scale, p.unit
	local x0, y0, x1, y1, tl, tr, allowed = p.x0, p.y0, p.x1, p.y1, p.tl, p.tr, p.allowed
	local mirrored = false
	if p.sprite and allowed and Shotokan.NeedsMirror(p.sprite, allowed) then
		mirrored = true
		x0, x1 = Shotokan.Mirror(p.sprite.w, x0, x1)
		tl, tr = tr, tl
		local a0, a1 = Shotokan.Mirror(p.sprite.w, allowed[1], allowed[3])
		allowed = { a0, allowed[2], a1, allowed[4] }
	end
	allowed = allowed or { x0, y0, x1, y1 }
	local gap = Shotokan.GAP * scale
	local emblem = Shotokan.EMBLEM * scale
	-- from the hub's centre to each frame's inner end (the emblem gap - Shotokan.Reach)
	local reachL = Shotokan.Reach(db, scale, p.sprite and p.key or nil, mirrored and 'left' or 'right')
	local reachR = Shotokan.Reach(db, scale, Shotokan.ResourceKey(), 'left')
	local x, y, fw, fh = p.x, p.y, p.fw, p.fh
	local frameX = x - reachL - fw / 2
	local resX = x + reachR + p.resW / 2
	local left, right = frameX - fw / 2, resX + p.resW / 2
	local half = math.max(fh, p.resH, emblem) / 2
	local top = y + half
	-- (a pip row's power strip "below" hangs under the resource frame: the name line and a cast bar below stand under it)
	local bottom = y - half - Resource.StripDrop()
	local T = Shotokan.TEXT
	local cast = p.cast
	local place = Shotokan.CastPlace(db)
	local lines = (T.gap + T.name + T.gap) * scale -- the name line under the row
	local castY
	if place == 'BELOW' then
		castY = bottom - lines - gap - cast.height / 2
	else
		castY = top + gap + cast.height / 2
	end
	local g = {
		split = true, mirrored = mirrored, castPlace = place, neutralWhy = p.neutralWhy,
		scale = scale, unit = unit, ghost = false, art = p.art, sprite = p.sprite, over = p.over,
		x = x, resX = resX, resY = y, resW = p.resW, resH = p.resH,
		emblem = emblem, emblemY = y,
		slot = cast.height, castX = x, castY = castY, castH = cast.height, cast = cast,
		frameW = fw, frameH = fh, frameX = frameX, frameY = y,
		ww = (x1 - x0) * unit, wh = (y1 - y0) * unit,
		wx = frameX - fw / 2 + (x0 + x1) / 2 * unit, wy = y + fh / 2 - (y0 + y1) / 2 * unit,
		x0 = x0 * unit, y0 = y0 * unit,
		textL = tl * unit, textR = tr * unit,
		left = left, right = right, rowW = right - left,
	}
	g.ax0, g.ay0, g.aw, g.ah = allowed[1] * unit, allowed[2] * unit, (allowed[3] - allowed[1]) * unit, (allowed[4] - allowed[2]) * unit
	Shotokan.FillGeometry(g, p.fill, { p.x0, p.y0, p.x1, p.y1 }, p.sprite, mirrored)
	g.top, g.bottom = top, bottom
	g.castW = g.ww
	-- the name line: the name under the fill's left end, the specialisation under the resource frame's right end, both
	-- under the row's foot; the room between them is the row's
	g.nameX = g.x0
	g.specX = (right - (frameX + fw / 2)) - g.x0
	g.labelDrop = (y - fh / 2) - bottom
	g.lineRoom = (right - g.x0) - (left + g.x0)
	return g
end

---------------------------------------------------------------------------
-- the frames
---------------------------------------------------------------------------
local SMOOTH = Theme.MEDIA .. Theme.BAR_TEXTURES.SMOOTH.file

-- the emblem: BANZAI's identity art alone (the emblem with its own bamboo ring - no disc, no ring, no mask); Fabled
-- or the class colour (IDENTITY ART, or no BANZAI art for the class) in the circle as everywhere else
function Shotokan.PaintEmblem(emblem, token, specID, size)
	local Identity = ns.Identity
	emblem:SetSize(size, size)
	emblem.iconSize = size * Identity.ICON
	for _, t in ipairs({ emblem.disc, emblem.mask, emblem.ring }) do t:SetSize(size * Identity.CANVAS, size * Identity.CANVAS) end
	local art = Identity.Art(token, specID, emblem)
	local kind = Identity.PaintArt(emblem, art)
	local full = kind == 'BANZAI'
	emblem.disc:SetShown(not full)
	emblem.ring:SetShown(not full)
	if full then
		if not emblem.unmasked then emblem.icon:RemoveMaskTexture(emblem.mask) emblem.unmasked = true end
		emblem.icon:SetSize(size, size)
	else
		if emblem.unmasked then emblem.icon:AddMaskTexture(emblem.mask) emblem.unmasked = nil end
		emblem.icon:SetSize(size * Identity.ICON, size * Identity.ICON)
	end
	Shotokan.emblemKind = kind
	return kind, art
end

local function BuildFrames()
	local root = CreateFrame('Frame', 'BANZAI_ShotokanBlock', UIParent)
	root:EnableMouse(false)
	root:SetSize(1, 1)
	root:Hide()
	Shotokan.root = root
	local holder = CreateFrame('Frame', nil, root)
	holder:EnableMouse(false)
	holder:SetFrameStrata('MEDIUM')
	holder:SetFrameLevel(40) -- over ElvUI's own Player frame (strata LOW), which stands under the room
	holder.back = holder:CreateTexture(nil, 'BACKGROUND')
	-- an open (skin) trough's floor: nothing behind the block shows between the fill and the frame
	holder.floor = holder:CreateTexture(nil, 'BACKGROUND')
	if holder.floor.SetDrawLayer then pcall(holder.floor.SetDrawLayer, holder.floor, 'BACKGROUND', -2) end
	holder.bar = CreateFrame('StatusBar', nil, holder)
	holder.bar:EnableMouse(false)
	holder.back:SetAllPoints(holder.bar)
	holder.artLayer = CreateFrame('Frame', nil, holder)
	holder.artLayer:SetAllPoints(holder)
	holder.artLayer:EnableMouse(false)
	holder.art = holder.artLayer:CreateTexture(nil, 'ARTWORK')
	holder.art:SetAllPoints(holder.artLayer)
	holder.edges = {}
	for i = 1, 4 do
		holder.edges[i] = holder.artLayer:CreateTexture(nil, 'BORDER')
		holder.edges[i]:SetTexture(Theme.WHITE)
	end
	holder.textLayer = CreateFrame('Frame', nil, holder)
	holder.textLayer:SetAllPoints(holder)
	holder.textLayer:EnableMouse(false)
	holder.textLayer:SetFrameLevel(holder:GetFrameLevel() + 8)
	-- the room the value and the percent stand in (nothing drawn, mouse-disabled)
	holder.room = CreateFrame('Frame', nil, holder)
	holder.room:EnableMouse(false)
	for _, key in ipairs({ 'value', 'percent', 'name', 'spec' }) do
		local text = holder.textLayer:CreateFontString(nil, 'OVERLAY')
		text:SetWordWrap(false)
		holder[key .. 'Text'] = text
	end
	-- the emblem between the bars (under the cast bar that stands in its slot while a cast runs)
	holder.emblem = ns.Identity.Circle(root, Shotokan.EMBLEM)
	holder.emblem:SetFrameStrata('LOW')
	holder.emblem:Hide()
	-- the ghost: behind both bars (a strata under them)
	holder.ghost = CreateFrame('Frame', nil, root)
	holder.ghost:EnableMouse(false)
	holder.ghost:SetFrameStrata('BACKGROUND')
	holder.ghost.icon = holder.ghost:CreateTexture(nil, 'ARTWORK')
	holder.ghost.icon:SetAllPoints(holder.ghost)
	holder.ghost:Hide()
	holder.casts = {}
	Shotokan.holder = holder

	-- the emblem's fade is the client's own animation: no script of BANZAI's runs per frame
	local emblem = holder.emblem
	if emblem.CreateAnimationGroup then
		local okA, group = pcall(emblem.CreateAnimationGroup, emblem)
		local alpha = okA and type(group) == 'table' and group.CreateAnimation and group:CreateAnimation('Alpha') or nil
		if type(alpha) == 'table' and alpha.SetFromAlpha and alpha.SetToAlpha then
			alpha:SetDuration(Shotokan.CAST.fade)
			if alpha.SetSmoothing then alpha:SetSmoothing('OUT') end
			if group.SetToFinalAlpha then group:SetToFinalAlpha(true) end
			if group.SetScript then group:SetScript('OnFinished', function() emblem:SetAlpha(Shotokan.emblemAlpha or 1) end) end
			emblem.fade = { group = group, alpha = alpha }
		end
	end

	-- unit events for the Player only (as Split's watchers): nobody else's health or cast wakes BANZAI, and the unit
	-- argument is never read
	local events = CreateFrame('Frame')
	local function Unit(event)
		if events.RegisterUnitEvent then pcall(events.RegisterUnitEvent, events, event, 'player') end
	end
	for _, event in ipairs({ 'UNIT_HEALTH', 'UNIT_MAXHEALTH', 'UNIT_NAME_UPDATE' }) do Unit(event) end
	for _, event in ipairs(ns.Split.CAST_EVENTS) do Unit(event) end
	events:SetScript('OnEvent', function(_, event, _, ...)
		if not Shotokan.shown then return end
		if string.sub(event, 1, 14) == 'UNIT_SPELLCAST' then
			Shotokan.CastEvent(event, ...)
		elseif event == 'UNIT_HEALTH' or event == 'UNIT_MAXHEALTH' then
			Shotokan.Update()
		else
			Shotokan:Refresh() -- the name line (in combat: when it ends)
		end
	end)
	Shotokan.events = events
	return holder
end
Shotokan.Build = BuildFrames

-- THE CHANNEL MASK on the health fill's textures - the status bar's own, the trough under it, the floor and the bar
-- texture's sheet (Theme:BarWeave). mask: g.mask (BANZAI units from the frame's top-left corner) or nil: taken off.
-- Returns true when the mask is on (a client that draws no mask, or refuses the file: false - the caller keeps the
-- measured rectangle, never a square over art).
function Shotokan.Mask(holder, mask, weave)
	local regions = { holder.back, holder.floor }
	local status = holder.bar.GetStatusBarTexture and holder.bar:GetStatusBarTexture() or nil
	if status then regions[#regions + 1] = status end
	if weave and weave.sheet then regions[#regions + 1] = weave.sheet end
	holder.masked = holder.masked or {}
	local object = holder.channel
	if mask and not object and holder.CreateMaskTexture then
		local ok, made = pcall(holder.CreateMaskTexture, holder)
		if ok and made then object, holder.channel = made, made end
	end
	local on = false
	if mask and object then
		local ok, loaded = pcall(object.SetTexture, object, Theme.MEDIA .. Shotokan.MASK_DIR .. mask.file, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
		if ok and loaded ~= false then
			object:ClearAllPoints()
			object:SetPoint('TOPLEFT', holder, 'TOPLEFT', mask.x, -mask.y)
			object:SetSize(mask.w, mask.h)
			on = true
		end
	end
	for _, region in ipairs(regions) do
		local had = holder.masked[region]
		if had and not on then
			if region.RemoveMaskTexture then pcall(region.RemoveMaskTexture, region, had) end
			holder.masked[region] = nil
		elseif on and not had and region.AddMaskTexture then
			if pcall(region.AddMaskTexture, region, object) then holder.masked[region] = object end
		end
	end
	Shotokan.masked = on
	Shotokan.maskFile = on and mask.file or nil
	return on
end

-- ElvUI's own Player visuals under the block: its health bar invisible while the block shows (alpha only - the
-- secure frame keeps its size, place and clicks), its detached power bar invisible while BANZAI's bar owns the power
function Shotokan.ElvUIVisuals(shown)
	local frame = _G.ElvUF_Player
	if not frame then return false end
	local health, power = frame.Health, frame.Power
	local hidePower = shown and ns.Resource and ns.Resource.active and true or false
	if health and health.SetAlpha then health:SetAlpha(shown and 0 or 1) end
	if power and power.SetAlpha then power:SetAlpha(hidePower and 0 or 1) end
	Shotokan.elvuiHealth, Shotokan.elvuiPower = not shown, not hidePower
	return true
end

-- the class resource bar's anchor on the block, in the resource slot (Layout; Resource.Mover again after ElvUI made the
-- bar's mover - CreateMover puts its frame on the new mover). Returns true when the block holds it.
function Shotokan.PinResource()
	local Resource, root, g = ns.Resource, Shotokan.root, Shotokan.geometry
	local anchor = Resource and Resource.anchor
	if not (anchor and root and g and Shotokan.root:IsShown()) then return false end
	anchor:ClearAllPoints()
	anchor:SetPoint('CENTER', root, 'CENTER', g.resX or g.x, g.resY)
	Shotokan.holdsResource = true
	return true
end

local function HideAll()
	local was = Shotokan.shown or Shotokan.holdsResource
	Shotokan.shown = false
	local holder = Shotokan.holder
	if holder then
		holder:Hide()
		holder.emblem:Hide()
		holder.ghost:Hide()
		for _, bar in pairs(holder.casts) do ns.CastBar.Clear(bar) end
		if Shotokan.root then Shotokan.root:Hide() end
	end
	Shotokan.castBar = nil
	if Shotokan.holdsResource then
		Shotokan.holdsResource = false
		if ns.Resource and ns.Resource.ReleaseAnchor then ns.Resource.ReleaseAnchor() end
	end
	if was then Shotokan.ElvUIVisuals(false) end
end
Shotokan.HideAll = HideAll

-- health and its maximum into the widgets, as the game hands them (either can be a secret value)
function Shotokan.Update()
	local holder = Shotokan.holder
	if not (holder and Shotokan.shown) then return false end
	if not (UnitHealth and UnitHealthMax) then return false end
	local value, max = UnitHealth('player'), UnitHealthMax('player')
	local ok = pcall(function()
		holder.bar:SetMinMaxValues(0, max)
		holder.bar:SetValue(value)
	end)
	if Shotokan.showValue then
		local short = _G.AbbreviateNumbers
		local okT, text = false, nil
		if type(short) == 'function' then okT, text = pcall(short, value) end
		if not (okT and pcall(holder.valueText.SetText, holder.valueText, text)) then
			local plain = type(value) == 'number' and not IsSecret(value)
			holder.valueText:SetText(plain and tostring(math.floor(value + 0.5)) or '')
		end
	end
	if Shotokan.showPercent then
		local percent = _G.UnitHealthPercent
		local done = false
		if type(percent) == 'function' then
			local curve = type(_G.CurveConstants) == 'table' and _G.CurveConstants.ScaleTo100 or nil
			local okP, share = pcall(percent, 'player', true, curve)
			if okP and (IsSecret(share) or type(share) == 'number') then done = pcall(holder.percentText.SetFormattedText, holder.percentText, '%.0f%%', share) end
		end
		if not done then
			local plain = type(value) == 'number' and type(max) == 'number' and not IsSecret(value) and not IsSecret(max) and max > 0
			holder.percentText:SetText(plain and (math.floor(value / max * 100 + 0.5) .. '%') or '')
		end
	end
	return ok
end

---------------------------------------------------------------------------
-- the cast: BANZAI SPLIT's bamboo cast bar on the block (Split.ReadCast, Split.Ending; CastBar.lua)
---------------------------------------------------------------------------
Shotokan.cast = { active = false, failing = false, token = 0 }

-- is the player casting or channelling now? (asked when a cast event arrives)
function Shotokan.Casting()
	for _, name in ipairs({ 'UnitCastingInfo', 'UnitChannelInfo' }) do
		local info = _G[name]
		if type(info) == 'function' then
			local ok, spell = pcall(info, 'player')
			if ok and (IsSecret(spell) or spell ~= nil) then return true end
		end
	end
	return false
end

-- the emblem's opacity for a state: dimmed while a cast runs, full otherwise
function Shotokan.EmblemAlpha(casting)
	return casting and Shotokan.CAST.dim or 1
end

-- brings the emblem to its state: a short fade, or at once. Returns true when the state changed.
function Shotokan.Dim(casting, instant)
	local holder = Shotokan.holder
	if not holder then return false end
	local target = Shotokan.EmblemAlpha(casting and true or false)
	if Shotokan.emblemAlpha == target then return false end
	local from = Shotokan.emblemAlpha or 1
	Shotokan.emblemAlpha = target
	local emblem = holder.emblem
	local fade = emblem.fade
	if fade and not instant and emblem:IsShown() then
		fade.group:Stop()
		emblem:SetAlpha(from)
		fade.alpha:SetFromAlpha(from)
		fade.alpha:SetToAlpha(target)
		fade.group:Play()
	else
		if fade then fade.group:Stop() end
		emblem:SetAlpha(target)
	end
	return true
end

-- the remaining time, formatted by the font string (a secret stays inside it)
function Shotokan.Tick()
	local bar, info = Shotokan.castBar, Shotokan.castInfo
	if not (bar and info) then return end
	if bar.plain then ns.CastBar.Step(bar) end
	local d = info.duration
	if d and d.GetRemainingDuration then
		local ok, remaining = pcall(d.GetRemainingDuration, d)
		if ok and (IsSecret(remaining) or type(remaining) == 'number') then
			bar.time:SetFormattedText('%.1f', remaining)
			return
		end
	elseif bar.plain and GetTime then
		bar.time:SetFormattedText('%.1f', math.max(0, bar.plain.finish - GetTime()))
		return
	end
	bar.time:SetText('')
end

local function Clock(on)
	local holder = Shotokan.holder
	if not holder then return end
	if not holder.clock then
		local clock = CreateFrame('Frame', nil, holder)
		clock:Hide()
		local elapsed = 0
		clock:SetScript('OnUpdate', function(_, delta) -- only while a timed cast is on the bar (hidden otherwise)
			elapsed = elapsed + (delta or 0)
			if elapsed >= ns.Split.CLOCK then
				elapsed = 0
				Shotokan.Tick()
			end
		end)
		holder.clock = clock
	end
	holder.clock:SetShown(on and true or false)
end

local function CastIdle()
	Shotokan.castInfo = nil
	Clock(false)
	if Shotokan.castBar then ns.CastBar.Clear(Shotokan.castBar) end
	Shotokan.Dim(false)
end

-- the bar's texts as BANZAI SPLIT's hub sets them (Split.lua CastFonts): the name in the display font (an accented
-- spell name: the previous display font), the timer small and lime
local function CastFonts(bar, text)
	Theme:SetDisplayFont(bar.name, Theme:DisplaySize(bar.nameSize or 16), 'OUTLINE', text)
	bar.name:SetShadowOffset(1, -1)
	bar.name:SetShadowColor(0, 0, 0, 1)
	bar.time:SetFont(Theme:SmallFont(), bar.timeSize or 12, 'OUTLINE')
	bar.time:SetShadowOffset(1, -1)
	local lime = Theme.COLORS.lime
	bar.time:SetTextColor(lime[1], lime[2], lime[3])
end

local function CastBegin(info)
	Shotokan.castInfo = info
	local bar = Shotokan.castBar
	if Shotokan.dims then Shotokan.Dim(true) end
	if not bar then return false end
	local ramp = ns.Split.UnitRamp('player')
	local timed = ns.CastBar.Begin(bar, info, ramp)
	CastFonts(bar, info.name)
	if IsSecret(info.name) then bar.name:SetText(info.name) else bar.name:SetText(string.upper(tostring(info.name or ''))) end
	local white = ns.CastBar.COLORS.text
	bar.name:SetTextColor(white[1], white[2], white[3])
	Clock(timed)
	Shotokan.Tick()
	return timed
end

local function CastFail(label)
	local bar = Shotokan.castBar
	Shotokan.castInfo = nil
	Clock(false)
	Shotokan.Dim(false)
	if not bar then return end
	if label ~= 'INTERRUPTED' then return ns.CastBar.Clear(bar) end
	ns.CastBar.Interrupt(bar)
	CastFonts(bar)
	bar.name:SetText(label)
	local cyan = ns.CastBar.COLORS.cyan
	bar.name:SetTextColor(cyan[1], cyan[2], cyan[3])
	bar.time:SetText('')
end

-- every cast event of the Player: what the game says now decides, with the cast bar ID when it is plain (Split's rule)
function Shotokan.CastEvent(event, ...)
	local Split = ns.Split
	local state = Shotokan.cast
	local ending, sure = Split.Ending(event, state, ...)
	if ending == 'other' then return state.active and 'cast' or (state.failing and 'failed' or 'idle') end
	local info = Split.ReadCast('player')
	local now = GetTime and GetTime() or 0
	local failed = ending and (sure or not info) and (sure or state.active or ending == 'INTERRUPTED' and state.stoppedAt and now - state.stoppedAt < Split.STOP_GRACE)
	if info and not failed then
		state.active, state.failing, state.token, state.barID = true, false, state.token + 1, info.barID
		CastBegin(info)
		return 'cast'
	end
	if failed then
		state.active, state.failing, state.token, state.barID = false, true, state.token + 1, nil
		CastFail(ending)
		local token = state.token
		if C_Timer and C_Timer.After then
			C_Timer.After(Split.FAIL_HOLD, function()
				if state.token ~= token then return end
				state.failing = false
				CastIdle()
			end)
		end
		return 'failed'
	end
	if state.failing then return 'failed' end
	if state.active then state.stoppedAt = now end
	state.active, state.barID = false, nil
	CastIdle()
	return 'idle'
end

-- the cast bar of a size (made once per size: its bamboo is laid out for it), hidden until a cast shows
local function CastBarFor(g)
	local holder = Shotokan.holder
	local cast = g.cast
	local key = string.format('%.2f:%.2f', g.castW, cast.height)
	local bar = holder.casts[key]
	if not bar then
		local def = ns.Split.UNITS.player
		bar = ns.CastBar.Build(Shotokan.root, { castWidth = g.castW, castHeight = cast.height, castStalk = cast.stalk, castInterior = cast.interior },
			{ castName = def.castName, castTime = def.castTime }, (holder:GetFrameLevel() or 40) + 12)
		bar:SetFrameStrata('MEDIUM')
		holder.casts[key] = bar
	end
	for other, b in pairs(holder.casts) do
		if other ~= key then ns.CastBar.Clear(b) end
	end
	return bar
end

---------------------------------------------------------------------------
-- the texts
---------------------------------------------------------------------------
-- the name line: the share of their size at which a name and a specialisation (nameW and specW wide, gap between
-- them) are room wide together - 1 when they fit, never under floor
function Shotokan.FitLine(nameW, specW, gap, room, floor)
	local between = (nameW > 0 and specW > 0) and gap or 0
	if nameW + specW <= 0 or nameW + specW + between <= room then return 1 end
	return math.max(floor or Shotokan.NAME.floor, math.min(1, (room - between) / (nameW + specW)))
end

-- a specialisation's name in the name line: whole up to SPEC_WHOLE letters; a longer one abbreviated cleanly when
-- asked (short) - every word but the last to its initial ("BEAST MASTERY" - "B. MASTERY"); one long word stays whole
function Shotokan.SpecLabel(spec, short)
	if type(spec) ~= 'string' then return nil end
	local length = (type(_G.strlenutf8) == 'function') and _G.strlenutf8(spec) or #spec
	if not short or length <= Shotokan.SPEC_WHOLE then return spec end
	local words = {}
	for word in string.gmatch(spec, '%S+') do words[#words + 1] = word end
	if #words < 2 then return spec end
	for i = 1, #words - 1 do words[i] = string.sub(words[i], 1, 1) .. '.' end
	return table.concat(words, ' ')
end

-- the Player's health fill: the class colour (ElvUI's own colouring), or BANZAI pink (APPEARANCE > PLAYER BARS);
-- never lighter than HEALTH_LIGHT (a lighter class colour - Priest white, Rogue yellow - keeps its hue, darker)
function Shotokan.HealthColor(db)
	local bars = ns.PlayerBars
	local c = (bars and bars.Pink and bars.Pink(db)) and bars.PINK or Theme:PlayerClassColor()
	local light = 0.299 * c[1] + 0.587 * c[2] + 0.114 * c[3]
	if light > Shotokan.HEALTH_LIGHT then
		local k = Shotokan.HEALTH_LIGHT / light
		return { c[1] * k, c[2] * k, c[3] * k }
	end
	return { c[1], c[2], c[3] }
end

local function SmallFont(text, size)
	text:SetFont(Theme:SmallFont(), math.max(6, size), 'OUTLINE')
	text:SetShadowOffset(1, -1)
end
local function DisplayFont(text, size, sample)
	Theme:SetDisplayFont(text, Theme:DisplaySize(size), 'OUTLINE', sample)
	text:SetShadowOffset(1, -1)
end
local function Wide(text)
	local w = text:GetStringWidth()
	return (type(w) == 'number' and not IsSecret(w)) and w or 0
end

---------------------------------------------------------------------------
-- the layout (out of combat)
---------------------------------------------------------------------------
local function Layout(db)
	if not Shotokan.Active(db) then
		HideAll()
		local why = Theme.IsShotokan(db.frameStyle) and 'chosen; a reload builds it' or ('the frame style is ' .. tostring(Theme.FRAME_STYLE_LABELS[db.frameStyle] or db.frameStyle))
		return 'OFF', why
	end
	local player = _G.ElvUF_Player
	if not player then
		HideAll()
		return 'OFF', 'ElvUI\'s Player frame is not there'
	end
	local holder = Shotokan.holder or BuildFrames()
	local root = Shotokan.root
	local g = Shotokan.Geometry(db)
	Shotokan.geometry = g
	Shotokan.dims = not g.split -- (the row: the cast bar is never on the hub - the emblem keeps its light)
	-- the block hangs on ElvUI's Player frame: the health bar's room exactly over it
	root:ClearAllPoints()
	root:SetPoint('CENTER', player, 'CENTER', -g.wx, -g.wy)
	root:Show()
	-- the class resource bar's anchor on the block
	local Resource = ns.Resource
	Shotokan.PinResource()
	-- the health frame
	holder:ClearAllPoints()
	holder:SetSize(g.frameW, g.frameH)
	holder:SetPoint('CENTER', root, 'CENTER', g.frameX or g.x, g.frameY)
	-- the fill reaches the frame's inner border; a pip frame's mask cuts it to the channel. A mask the client does not
	-- draw: the fill stays the measured room (never a square over art).
	holder.bar:SetStatusBarTexture(SMOOTH)
	local okW, weave = pcall(Theme.BarWeave, Theme, holder.bar, holder.back)
	if not okW then weave = nil end
	local masked = Shotokan.Mask(holder, g.mask, weave)
	local fx0, fy0, fw, fh = g.fx0, g.fy0, g.fw, g.fh
	if g.mask and not masked then fx0, fy0, fw, fh = g.x0, g.y0, g.ww, g.wh end
	Shotokan.fillRect = { fx0, fy0, fw, fh }
	holder.bar:ClearAllPoints()
	holder.bar:SetPoint('TOPLEFT', holder, 'TOPLEFT', fx0, -fy0)
	holder.bar:SetSize(fw, fh)
	holder.room:ClearAllPoints()
	holder.room:SetPoint('TOPLEFT', holder, 'TOPLEFT', g.x0, -g.y0)
	holder.room:SetSize(g.ww, g.wh)
	local level = holder:GetFrameLevel() or 40
	-- a skin's trough is open: the bar lies under the art; a pip frame's interior is painted: the bar lies over it
	holder.bar:SetFrameLevel(level + (g.over and 4 or 1))
	holder.artLayer:SetFrameLevel(level + (g.over and 2 or 3))
	local drawn = false
	if g.sprite then
		drawn = holder.art:SetTexture(Theme.MEDIA .. Art.PATH .. g.sprite.file) ~= false
		-- (the row: an asymmetric frame stands mirrored - the texture read from its right end to its left)
		if g.mirrored then
			holder.art:SetTexCoord(g.sprite.w / g.sprite.cw, 0, 0, g.sprite.h / g.sprite.ch)
		else
			holder.art:SetTexCoord(0, g.sprite.w / g.sprite.cw, 0, g.sprite.h / g.sprite.ch)
		end
	end
	holder.art:SetShown(drawn)
	local T0 = Resource.TROUGH
	holder.floor:ClearAllPoints()
	holder.floor:SetPoint('TOPLEFT', holder, 'TOPLEFT', fx0, -fy0)
	holder.floor:SetSize(fw, fh)
	holder.floor:SetColorTexture(T0[1], T0[2], T0[3], 1)
	holder.floor:SetShown(drawn and not g.over)
	-- no art (no specialisation yet, a file the client refuses, art that gave way - Resource.FrameChoice): the neutral
	-- BANZAI frame, the dark trough in BANZAI's gradient border
	Resource.NeutralEdges(holder.edges, holder.bar, Resource.NEUTRAL.line * g.scale, not drawn)
	Shotokan.plain = not drawn
	Shotokan.plainWhy = (not drawn) and (g.neutralWhy or 'no BANZAI art for this character yet') or nil
	-- THE FILL: BANZAI Smooth in the health colour chosen (APPEARANCE > PLAYER BARS), the bar texture's slashes over it
	-- unless the fill is Clean
	local fill = Shotokan.HealthColor(db)
	Shotokan.fill, Shotokan.clean = fill, db.playerBarFill == 'CLEAN'
	holder.bar:SetStatusBarColor(fill[1], fill[2], fill[3], 1)
	if weave then
		Theme:ShowBarWeave(weave, not Shotokan.clean)
		if weave.sheet and weave.sheet.SetDrawLayer then pcall(weave.sheet.SetDrawLayer, weave.sheet, 'OVERLAY', -8) end
	end
	masked = Shotokan.Mask(holder, masked and g.mask or nil, weave) -- (the status bar's texture and the sheet: cut with the rest)
	if Shotokan.clean or not (weave and weave.on) then
		holder.back:SetTexture(Theme.WHITE)
		holder.back:SetVertexColor(T0[1], T0[2], T0[3], 0.94)
	end
	-- the texts: value and percent in the bar, the name and the specialisation under the frame
	local T = Shotokan.TEXT
	local s = g.scale
	Shotokan.showValue = db.splitHpText ~= false
	Shotokan.showPercent = (db.splitHpText ~= false and db.healthPercent ~= false) and true or false
	local size = math.min(T.value * s, g.ah * 0.8) -- (never higher than the inner border allows)
	SmallFont(holder.valueText, size)
	SmallFont(holder.percentText, size)
	holder.valueText:ClearAllPoints()
	holder.valueText:SetPoint('LEFT', holder.room, 'LEFT', T.pad * s + g.textL, 0)
	holder.valueText:SetJustifyH('LEFT')
	holder.percentText:ClearAllPoints()
	holder.percentText:SetPoint('RIGHT', holder.room, 'RIGHT', -(T.pad * s + g.textR), 0)
	holder.percentText:SetJustifyH('RIGHT')
	holder.valueText:SetTextColor(1, 1, 1, 1)
	holder.percentText:SetTextColor(1, 1, 1, 1)
	holder.valueText:SetShown(Shotokan.showValue)
	holder.percentText:SetShown(Shotokan.showPercent)
	local name = UnitName and UnitName('player') or nil
	local readable = type(name) == 'string' and not IsSecret(name)
	local upper = readable and string.upper(name) or nil
	local nameSize = T.name * s
	DisplayFont(holder.nameText, nameSize, upper)
	DisplayFont(holder.specText, nameSize)
	-- (the row: the name under the row's left end, the specialisation under its right end, under its foot)
	local nameX, specX, drop = g.x0, -(g.frameW - g.x0 - g.ww), 0
	if g.split then nameX, specX, drop = g.nameX, g.specX, g.labelDrop end
	for key, point in pairs({ nameText = 'LEFT', specText = 'RIGHT' }) do
		holder[key]:ClearAllPoints()
		holder[key]:SetPoint('TOP' .. point, holder, 'BOTTOM' .. point, (point == 'LEFT') and nameX or specX, -(drop + T.gap * s))
		holder[key]:SetJustifyH(point)
		holder[key]:SetWidth(0) -- its text's own width: nothing is cut
	end
	if readable then holder.nameText:SetText(Theme:RampText(upper, Theme.NAME_STOPS)) else holder.nameText:SetText(name) end
	local class = Theme:PlayerClassColor()
	local _, specOn = ns.Split.ProfileLines() -- APPEARANCE "Specialization in names" (the profile's split marker)
	local spec = specOn and ns.Tags and ns.Tags.PlayerSpec and ns.Tags.PlayerSpec() or nil
	if type(spec) == 'string' then spec = string.upper(spec) else spec = nil end
	holder.specText:SetText(spec and Theme:GradientText(spec, Theme.Mix(class, { 1, 1, 1 }, 0.35), class) or '')
	-- NEITHER is cut. Name and specialisation share the line; when they do not fit they get smaller TOGETHER (never
	-- under NAME.floor of their size); then a long specialisation is abbreviated cleanly; and when even that does not
	-- fit, the specialisation stands whole on a line of its own under the name. No width is ever set on either text.
	local N = Shotokan.NAME
	local nameW, specW = Wide(holder.nameText), spec and Wide(holder.specText) or 0
	local gap, room = N.gap * s, g.split and g.lineRoom or g.ww
	local function Total() return nameW + specW + ((nameW > 0 and specW > 0) and gap or 0) end
	Shotokan.nameSize, Shotokan.specSize, Shotokan.specLabel, Shotokan.specStacked, Shotokan.lineRoom = nameSize, nameSize, spec, false, room
	if Total() > room then
		local fitted = nameSize * Shotokan.FitLine(nameW, specW, gap, room, N.floor)
		for _ = 1, 4 do
			DisplayFont(holder.nameText, fitted, upper)
			DisplayFont(holder.specText, fitted)
			nameW, specW = Wide(holder.nameText), spec and Wide(holder.specText) or 0
			Shotokan.nameSize, Shotokan.specSize = fitted, fitted
			if Total() <= room or fitted <= nameSize * N.floor then break end
			fitted = math.max(nameSize * N.floor, fitted * 0.95)
		end
	end
	if spec and Total() > room then
		local short = Shotokan.SpecLabel(spec, true)
		if short ~= spec then
			holder.specText:SetText(Theme:GradientText(short, Theme.Mix(class, { 1, 1, 1 }, 0.35), class))
			Shotokan.specLabel = short
			specW = Wide(holder.specText)
		end
	end
	if spec and Total() > room then
		Shotokan.specStacked = true
		holder.specText:ClearAllPoints()
		holder.specText:SetPoint('TOPRIGHT', holder, 'BOTTOMRIGHT', specX, -(drop + T.gap * s + Shotokan.nameSize + T.gap * s))
	end
	Shotokan.nameWidth, Shotokan.specWidth = nameW, specW
	-- the emblem between the bars, or the ghost behind them
	local _, token = UnitClass('player')
	if IsSecret(token) then token = nil end
	local specID = Shotokan.EmblemSpec()
	local emblem, ghost = holder.emblem, holder.ghost
	if not g.ghost and token then
		emblem:ClearAllPoints()
		emblem:SetPoint('CENTER', root, 'CENTER', g.x, g.emblemY)
		Shotokan.PaintEmblem(emblem, token, specID, g.emblem)
		Shotokan.emblemSize = g.emblem
		emblem:Show()
		Shotokan.emblemAlpha = nil
		Shotokan.Dim(Shotokan.dims and Shotokan.Casting(), true)
	else
		emblem:Hide()
	end
	if g.ghost and token then
		local side = (g.top - g.bottom) * Shotokan.GHOST
		ghost:ClearAllPoints()
		ghost:SetSize(side, side)
		ghost:SetPoint('CENTER', root, 'CENTER', g.x, (g.top + g.bottom) / 2)
		local art = ns.Identity.Art(token, specID, { iconSize = side })
		local okG = art.path and ghost.icon:SetTexture(art.path) ~= false
		if okG then ghost.icon:SetTexCoord(unpack(art.coords or { 0, 1, 0, 1 })) end
		Shotokan.opacity = Shotokan.ClampOpacity(db.ghostOpacity)
		ghost:SetAlpha(Shotokan.opacity)
		ghost:SetShown(okG and true or false)
	else
		ghost:Hide()
	end
	-- the cast bar: in the emblem's slot (Shotokan, Ghost) or above / below the row (Shotokan Split)
	local castBar = nil
	if ns.CastBar and ns.CastBar.Enabled() then
		castBar = CastBarFor(g)
		castBar:ClearAllPoints()
		castBar:SetPoint('CENTER', root, 'CENTER', g.castX or g.x, g.castY)
		ns.CastBar.Paint(castBar)
		ns.CastBar.Texts(castBar)
	else
		for _, b in pairs(holder.casts) do ns.CastBar.Clear(b) end
	end
	Shotokan.castBar = castBar
	holder:Show()
	Shotokan.shown = true
	Shotokan.ElvUIVisuals(true)
	Shotokan.Update()
	-- a cast under way when the layout runs: shown at once
	if castBar then
		local info = ns.Split.ReadCast('player')
		if info then CastBegin(info) else CastIdle() end
	end
	-- the value and the percent stand INSIDE the fill: too wide together they get smaller (never under NAME.floor of
	-- their size), and a percent that still does not fit goes
	local pad = T.pad * s
	local inner = g.ww - 2 * pad - g.textL - g.textR
	Shotokan.textSize, Shotokan.textRoom = size, inner
	local function Texts() return (Shotokan.showValue and Wide(holder.valueText) or 0), (Shotokan.showPercent and Wide(holder.percentText) or 0) end
	local vw, pw = Texts()
	if vw > 0 and pw > 0 and vw + pw + pad > inner then
		local fitted = math.max(size * N.floor, size * (inner - pad) / (vw + pw))
		SmallFont(holder.valueText, fitted)
		SmallFont(holder.percentText, fitted)
		Shotokan.textSize = fitted
		vw, pw = Texts()
		if vw + pw + pad > inner then
			Shotokan.showPercent = false
			holder.percentText:Hide()
		end
	end
	local how = Shotokan.plain and ('the neutral BANZAI frame (' .. tostring(Shotokan.plainWhy) .. ')') or (g.over and 'the pip frame, the health bar over its pip row' or 'the skin frame, the health bar in its trough')
	return 'SHOWN', (g.split and ('Shotokan Split (the cast bar ' .. string.lower(g.castPlace) .. (g.mirrored and '; the health frame mirrored' or '') .. ')') or (g.ghost and 'Shotokan Ghost' or 'Shotokan')) .. ': ' .. how .. (Resource.active and '' or '; ElvUI\'s own power bar in the resource slot')
end

-- Banzai Art's refresh (Resource:Refresh runs it after the class resource bar is laid out: the block follows the
-- bar's size, the specialisation's art, every choice) - out of combat; in combat once when it ends
function Shotokan:Refresh()
	if InCombat() then
		if ns.Resource and ns.Resource.AfterCombat then ns.Resource.AfterCombat('shotokan:layout', function() Shotokan:Refresh() end) end
		return false
	end
	if Shotokan.laying then return false end
	Shotokan.laying = true
	local ok, result, note = pcall(Layout, Theme:DB())
	Shotokan.laying = false
	if not ok then
		Shotokan.lastError = tostring(result)
		pcall(HideAll)
		result, note = 'OFF', 'the block could not be laid out: ' .. tostring(result)
	end
	Shotokan.result, Shotokan.note = result, note
	return result == 'SHOWN'
end

---------------------------------------------------------------------------
-- the choices, the report, /banzai frame opacity | castbar | emblem
---------------------------------------------------------------------------
Shotokan.KEYS = { ghostOpacity = true, shotokanCast = true, emblemGap = true }

-- one choice, brought into its range first; Banzai Art keeps it and refreshes (the block follows at once)
function Shotokan.Choose(key, value)
	if not Shotokan.KEYS[key] then return false end
	if key == 'ghostOpacity' then
		value = Shotokan.ClampOpacity(value)
	elseif key == 'shotokanCast' then
		if not Shotokan.CAST_PLACES[value] then return false end
	elseif key == 'emblemGap' then
		if not Shotokan.EMBLEM_GAPS[value] then return false end
	end
	local compat = ns.Compat
	if compat and compat.Set then return compat:Set(key, value) end
	Theme:DB()[key] = value
	Shotokan:Refresh()
	return true
end

-- what is shown and why (/banzai frame, /banzai status, the FRAME STYLE page)
function Shotokan.Lines()
	local db = Theme:DB()
	local lines = { 'Player layout: ' .. tostring(Theme.FRAME_STYLE_LABELS[db.frameStyle] or db.frameStyle) }
	if Shotokan.Active(db) then
		local art, rule, whyNeutral = Shotokan.Art(db)
		local sprite, _, _, _, _, over = Shotokan.Window(art, rule and rule.art)
		lines[#lines + 1] = '  health frame: ' .. (sprite and ((rule.art or '?') .. (over and ' (the pip frame, the health bar over its pip row)' or ' (the skin frame, the health bar in its trough)')) or ('the neutral BANZAI frame (' .. (whyNeutral or 'no BANZAI art for this character yet') .. ')'))
		lines[#lines + 1] = '  fill edge: ' .. (Shotokan.masked and ('cut to the frame\'s inner channel (' .. tostring(Shotokan.maskFile) .. ')') or (Shotokan.plain and 'the neutral BANZAI frame' or 'the frame\'s inner border'))
		if Shotokan.IsSplit(db.frameStyle) then
			lines[#lines + 1] = '  row: health left, emblem hub, resource right; cast bar ' .. string.lower(Shotokan.CastPlace(db)) .. ' the row; emblem gap ' .. string.lower(Shotokan.EmblemGap(db)) .. ' (/banzai frame castbar above | below, emblem gap | touch)'
		end
		if db.frameStyle == 'GHOST' then lines[#lines + 1] = '  ghost opacity: ' .. math.floor(Shotokan.ClampOpacity(db.ghostOpacity) * 100 + 0.5) .. ' % (/banzai frame opacity <5-40>)' end
		lines[#lines + 1] = '  power: ' .. ((ns.Resource and ns.Resource.active) and 'BANZAI\'s class resource bar' or 'ElvUI\'s own power bar in the resource slot (the resource bar style is Normal, or BANZAI\'s bar is not drawn)')
		lines[#lines + 1] = '  cast bar: ' .. ((ns.CastBar and ns.CastBar.Enabled()) and 'the bamboo cast bar on the block' or 'ElvUI\'s own player cast bar (SPLIT CAST BAR off)')
		lines[#lines + 1] = '  place: ElvUI\'s movers (/moveui), "Player Frame", move the whole block'
	elseif Theme.IsShotokan(db.frameStyle) then
		if not Active() then
			lines[#lines + 1] = '  the BANZAI profile is not active on this character'
		else
			lines[#lines + 1] = '  chosen: a reload builds it (BANZAI writes the ElvUI side at once)'
		end
	end
	return lines
end

Shotokan.CAST_WORDS = { above = 'ABOVE', below = 'BELOW' }
Shotokan.GAP_WORDS = { gap = 'GAP', touch = 'TOUCH', touching = 'TOUCH' }
-- /banzai frame opacity <5-40> | castbar above|below | emblem gap|touch: returns the lines to print, or nil when the
-- words are not these
function Shotokan.Command(rest)
	local sub, arg = string.match(string.lower(rest or ''), '^(%S*)%s*(%S*)')
	local out = {}
	if sub == 'opacity' then
		-- percent; anything that is not a number is the default, a number outside 5 - 40 the nearest bound
		local percent = tonumber((string.gsub(arg, '%%', '')))
		Shotokan.Choose('ghostOpacity', Shotokan.ClampOpacity(percent and percent / 100 or nil))
		if Theme:DB().frameStyle ~= 'GHOST' then out[#out + 1] = 'the ghost opacity: kept for Shotokan Ghost (/banzai frame ghost)' end
	elseif sub == 'castbar' and Shotokan.CAST_WORDS[arg] then
		Shotokan.Choose('shotokanCast', Shotokan.CAST_WORDS[arg])
		if not Shotokan.IsSplit(Theme:DB().frameStyle) then out[#out + 1] = 'the cast bar ' .. arg .. ' the row: kept for Shotokan Split (/banzai frame shotokansplit)' end
	elseif sub == 'emblem' and Shotokan.GAP_WORDS[arg] then
		Shotokan.Choose('emblemGap', Shotokan.GAP_WORDS[arg])
		if not Shotokan.IsSplit(Theme:DB().frameStyle) then out[#out + 1] = 'the emblem gap: kept for Shotokan Split (/banzai frame shotokansplit)' end
	else
		return nil
	end
	if InCombat() then out[#out + 1] = 'in combat: the block follows when combat ends' end
	for _, line in ipairs(Shotokan.Lines()) do out[#out + 1] = line end
	return out
end
