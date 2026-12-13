--[[
	BANZAI - Target.lua  (Banzai Art)
	Part of BANZAI UI. Credits and notices: the docs folder of the Banzai addon.

	1.6.0-dev (part 3c of the ElvUI 1.6.0 port, job BZB-20261212-235804-EV3C): TARGET VISIBILITY, ported from the
	EllesmereUI edition 1.1.2 (BanzaiEllesmere Target.lua; Darren, 2026-12-06 in an arena on Darrenspala: "my target
	plates should be sticking out like a sore thumb", and "I still can't tell whos the target"). What it draws and
	sets is the EllesmereUI edition's; where it stands is ElvUI's:

	  nameplates          ElvUI's own plate (ElvUI Nameplates: the game's nameplate's unitFrame, ElvNP_*) where ElvUI
	                      has taken the plate over - the ring around its health bar, the plate's name inside the ring's
	                      top; else the game's own nameplate as a whole
	  arena enemy frames  ElvUI's (ElvUF_Arena1 - 5, the BANZAI profile's arena frames); else the game's own
	                      (CompactArenaFrame)

	Three parts:
	  BANZAI's own frames  around the target's plate a bright ring with a dark line on both sides and a soft pulsing glow
	                       outside it, a big arrow above it (Chevron, Arrowhead or the block arrow; media/BanzaiTarget,
	                       byte for byte the EllesmereUI edition's); a thinner ring in another colour and a small diamond
	                       on the focus; the same ring around the targeted arena enemy frame and the focus' marker on the
	                       focus' frame
	  the game's own       the target's nameplate at 150 %: the game's own setting nameplateSelectedScale (ElvUI's own
	  settings             "Selected Scale"; ElvUI v16 sizes its plates through the game's nameplate settings), set out of
	                       combat only, the value it had before kept and given back when the highlight goes off; the game's
	                       enemy nameplates switched on by Apply BANZAI (nameplateShowEnemies), out of combat only
	  ElvUI's plates       every other enemy plate at 55 % while there is a target (the focus kept whole) - an alpha on
	                       ElvUI's own plate frame, which ElvUI v16 has no setting for on this client; the nameplates'
	                       health bar height is BANZAI's ElvUI profile's (BushidoPrivateRestore T.ApplyPlateHeight)

	Taint and combat. Nothing of the game or of ElvUI is hooked, moved or sized. ElvUI's nameplate driver holds its
	callbacks by reference (NP.PlateDriver: SetAddedCallback(NP.NAME_PLATE_UNIT_ADDED)), so BANZAI listens to the same
	game events and looks one frame later, after ElvUI has set the plate up (TargetPlate.lua drives the look). A ring on
	a nameplate is BANZAI's own frame, a child of ElvUI's plate (as TargetPlate.lua's treatment always was) or of the
	game's nameplate, laid around it as a whole; every texture of it is held by two opposite corners, never one point and
	a size (inside the game's 12.1 restricted nameplate subtree such a region is drawn displaced). ElvUI's arena frames
	ARE protected: an arena ring is a child of BANZAI's own layer (never of the unit frame - PvPFrames.lua's 1.3.5 rule)
	and anchored around the arena frame only out of combat (owed until combat ends); in combat only BANZAI's own frame is
	shown, hidden or faded. Only an alpha is ever given to ElvUI's plates, in or out of combat. No game setting (CVar) is
	ever changed in combat. No script runs per frame: the pulse and the arrow's bob are the client's own animations.

	What the game hides. In an arena or a battleground an enemy's class is hidden from an addon, so the ring has a colour
	of its own (targetGlow), never the class'. Whether a unit IS the target may be told as a hidden boolean: it is then
	handed to the frame as it is (SetAlphaFromBoolean), never read.

	WoW Forever (1.6.0 part 3e): the same - ElvUI's nameplates, the game's nameplate API and CVars are the 12.1 engine's
	there too; where the client does not answer (a CVar it lacks, no SetAlphaFromBoolean) the same guarded paths as on
	Retail say so and change nothing.
]]
local _, ns = ...
local Theme = ns.Theme

local Target = {}
ns.Target = Target

-- screen pixels. gap: between the frame and the ring; px: the ring; outline: the dark line on both sides of it;
-- glow: a soft band of the ring's colour outside the outline (halo: its opacity), pulsing
Target.LOOK = {
	target = { px = 4, gap = 3, outline = 1, glow = 5, halo = 0.45, pulse = true, marker = 'ARROW' },
	focus = { px = 2, gap = 0, outline = 1, glow = 0, halo = 0, pulse = false, marker = 'DIAMOND' },
}
-- on ElvUI's plate the ring stands around the health bar, its top this far above it: the plate's name inside (the BANZAI
-- profile's enemy names stand on the health bar's top, 3 above it, 11 high, so 3 + 11 + 1 clear) - in the plate's own UI
-- units, as the name is (every other measure of the ring is in screen pixels)
Target.HEAD = 15
-- the markers above a plate: rows of `row` pixels, each `step` pixels wider than the one before; lift: above the ring
Target.MARKERS = { ARROW = { rows = 8, step = 8, row = 4, lift = 6 }, DIAMOND = { rows = 5, step = 4, row = 2, lift = 4 } }
-- the target's arrow as a texture: w x h screen pixels from a file of texels x its half (never magnified)
Target.ARROWS = {
	CHEVRON = { file = 'BanzaiTarget\\Chevron', w = 64, h = 32, texels = 128, lift = 1 },
	ARROWHEAD = { file = 'BanzaiTarget\\Arrowhead', w = 64, h = 32, texels = 128, lift = 1 },
	CLASSIC = { rows = 'ARROW' },
}
Target.PULSE = { low = 0.55, seconds = 0.45 }
Target.BOB = { pixels = 3, seconds = 0.7 }
Target.ARENA_MAX = 5
Target.DARK = { 0, 0, 0 }
Target.CVAR = 'nameplateShowEnemies'          -- the game's "Show Enemy Nameplates" (Ctrl-V)
Target.SCALE_CVAR = 'nameplateSelectedScale'  -- the game's size of the selected (target's) nameplate
Target.looks = 0
Target.arena = {}
Target.faded = {} -- [ElvUI plate frame] = true: BANZAI gave it an alpha (its own book: nothing is written onto the frame)

local function IsSecret(value)
	return issecretvalue and issecretvalue(value) or false
end
local function Plain(value)
	if IsSecret(value) then return nil end
	return value
end
local function Print(message)
	print('|cff00ccffBanzai|r: ' .. tostring(message))
end
local function InCombat()
	return (InCombatLockdown and InCombatLockdown()) and true or false
end
local function Forbidden(f)
	if type(f) ~= 'table' or type(f.IsForbidden) ~= 'function' then return false end
	local ok, value = pcall(f.IsForbidden, f)
	return ok and value == true
end
-- may BANZAI anchor to this frame? (PvPFrames.lua's 1.3.4 gate: forbidden, a secret aspect, a secret anchoring)
local function Accessible(f)
	if type(f) ~= 'table' or Forbidden(f) then return false end
	for _, method in ipairs({ 'HasAnySecretAspect', 'IsAnchoringSecret' }) do
		if type(f[method]) == 'function' then
			local ok, value = pcall(f[method], f)
			if not ok or IsSecret(value) or value == true then return false end
		end
	end
	return true
end
Target.Accessible = Accessible

-- what waits for the end of combat, one function per key (PLAYER_REGEN_ENABLED: TargetPlate.lua's events)
local owed, owedOrder = {}, {}
local function AfterCombat(key, fn)
	if not InCombat() then
		fn()
		return true
	end
	if not owed[key] then owedOrder[#owedOrder + 1] = key end
	owed[key] = fn
	return false
end
Target.AfterCombat = AfterCombat
function Target.Owed(key) return owed[key] ~= nil end
function Target.RunOwed()
	local order, list = owedOrder, owed
	owedOrder, owed = {}, {}
	for _, key in ipairs(order) do
		local fn = list[key]
		if fn then pcall(fn) end
	end
	return #order
end

---------------------------------------------------------------------------
-- what is shown (plain functions: tests/test_target.lua)
---------------------------------------------------------------------------
-- 1.6.0 (part 3e): Retail and WoW Forever
function Target.Supported()
	return true
end

local function Active()
	return ns.Compat and ns.Compat.Active and ns.Compat.Active() or false
end

-- the highlight runs while the BANZAI profile is active and its switch is on
function Target.On()
	return Target.Supported() and Active() and Theme:DB().targetFocus == true
end

-- one unit, one role: the target's highlight wins where the target is the focus too
function Target.Role(isTarget, isFocus)
	if isTarget == true then return 'target' end
	if isFocus == true then return 'focus' end
	return nil
end

-- the colour of a role: the chosen glow for the target; the focus' own, another one where the two would be alike
function Target.Color(role, db)
	local key = (db and Theme.TARGET_GLOWS[db.targetGlow]) and db.targetGlow or Theme.TARGET_GLOW_DEFAULT
	if role == 'focus' then
		return Theme.FOCUS_COLORS.clashes[key] and Theme.FOCUS_COLORS.other or Theme.FOCUS_COLORS.usual
	end
	return Theme.TARGET_GLOWS[key].color
end

-- has a role a marker above the plate? The focus' diamond always; the target's arrow by its switch
function Target.HasMarker(role, db)
	if role == 'focus' then return true end
	return role == 'target' and db ~= nil and db.targetArrow == true
end

-- the target arrow's look: the chosen one, else the default (the chevron)
function Target.ArrowStyle(db)
	local style = db and db.targetArrowStyle
	if Target.ARROWS[style] then return style end
	return Theme.TARGET_ARROW_DEFAULT
end

-- the widths of a marker's rows from the bottom up, in steps: an arrow pointing down (1, 2, 3 ...), a diamond (1, 2, 3, 2, 1)
function Target.MarkerRows(kind)
	local M = Target.MARKERS[kind]
	local rows = {}
	if not M then return rows end
	for i = 1, M.rows do
		if kind == 'DIAMOND' then
			local half = (M.rows + 1) / 2
			rows[i] = math.floor(half - math.abs(i - half) + 0.5)
		else
			rows[i] = i
		end
	end
	return rows
end

-- a number choice inside its range (anything that is not a number: its default)
function Target.Clamp(key, value)
	local L = Theme.TARGET_LIMITS[key]
	if type(value) ~= 'number' or value ~= value then return L[3] end
	return math.max(L[1], math.min(L[2], value))
end

---------------------------------------------------------------------------
-- what the client says
---------------------------------------------------------------------------
-- is `unit` the same as `other`? true / false, or the client's hidden answer exactly as it came (never read)
local function Same(unit, other)
	if not UnitIsUnit then return false end
	local ok, same = pcall(UnitIsUnit, unit, other)
	if not ok then return false end
	if IsSecret(same) then return same end
	return same and true or false
end
Target.Same = Same

local function Exists(unit)
	if not UnitExists then return true end
	local ok, exists = pcall(UnitExists, unit)
	if not ok or IsSecret(exists) then return true end -- not said plainly: looked up all the same
	return exists and true or false
end

-- an enemy? What the client does not say plainly counts as one: being seen is the point
local function Hostile(unit)
	if not UnitCanAttack then return true end
	local ok, can = pcall(UnitCanAttack, 'player', unit)
	if not ok or IsSecret(can) then return true end
	return can and true or false
end

local function CVarApi(name)
	local api = _G.C_CVar
	if type(api) == 'table' and type(api[name]) == 'function' then return api[name] end
	if type(_G[name]) == 'function' then return _G[name] end
	return nil
end

-- the game's enemy nameplates: true / false, or nil where the client does not say plainly
function Target.EnemyPlates()
	local get = CVarApi('GetCVar')
	if not get then return nil end
	local ok, value = pcall(get, Target.CVAR)
	if not ok or value == nil or IsSecret(value) then return nil end
	return value ~= '0' and value ~= 0 and value ~= false
end

-- one line a session, when an enemy is targeted while the ring is on and the enemy nameplates are off
Target.PLATES_OFF = 'Enemy nameplates are off (Ctrl-V) - BANZAI\'s target ring needs them'
function Target.CheckPlates()
	if Target.platesWarned or not Target.On() then return false end
	if not (UnitExists and Exists('target') and Hostile('target')) then return false end
	if Target.EnemyPlates() ~= false then return false end
	Target.platesWarned = true
	Print(Target.PLATES_OFF)
	return true
end

-- Apply BANZAI: the enemy nameplates on (enemyPlates), out of combat only - never a game setting in combat. Returns what
-- was found or done: ON, TURNED_ON, COMBAT (off; nothing changed in combat), KEPT (off; the setting is off), REFUSED,
-- UNKNOWN (the client does not say), FOREVER (not on this client yet)
function Target.EnsureEnemyPlates(db)
	if not Target.Supported() then return 'FOREVER' end
	db = db or Theme:DB()
	local on = Target.EnemyPlates()
	if on == nil then return 'UNKNOWN' end
	if on then return 'ON' end
	if not db.enemyPlates then return 'KEPT' end
	if InCombat() then return 'COMBAT' end
	local set = CVarApi('SetCVar')
	if not set then return 'UNKNOWN' end
	local ok = pcall(set, Target.CVAR, '1')
	if ok and Target.EnemyPlates() == true then return 'TURNED_ON' end
	return 'REFUSED'
end
Target.FOREVER = 'WoW Forever: the target visibility is not on this client yet - your choices are kept'
Target.PLATE_STATES = {
	ON = 'Enemy nameplates: on',
	TURNED_ON = 'Enemy nameplates were off: turned on, out of combat (APPEARANCE > TARGET VISIBILITY > Turn enemy nameplates on with Apply BANZAI; Ctrl-V switches them)',
	COMBAT = Target.PLATES_OFF .. ' - not changed in combat: /banzai apply again when combat ends',
	KEPT = Target.PLATES_OFF .. ' - left off: "Turn enemy nameplates on with Apply BANZAI" is off',
	REFUSED = Target.PLATES_OFF .. ' - the client did not take BANZAI\'s change',
	UNKNOWN = 'Enemy nameplates: the client does not say whether they are on',
	FOREVER = Target.FOREVER,
}
function Target.PlatesLine()
	local on = Target.EnemyPlates()
	if on == nil then return Target.PLATE_STATES.UNKNOWN end
	if on then return Target.PLATE_STATES.ON end
	return Target.PLATES_OFF .. ' (/banzai apply turns them on out of combat)'
end

-- the game's size of the target's nameplate now (a number, or nil where the client does not say plainly)
function Target.SelectedScale()
	local get = CVarApi('GetCVar')
	if not get then return nil end
	local ok, value = pcall(get, Target.SCALE_CVAR)
	if not ok or value == nil or IsSecret(value) then return nil end
	return tonumber(value)
end

-- THE TARGET'S SIZE. While the highlight is on, the game's nameplateSelectedScale is BANZAI's targetScale (the value it
-- had before is kept once, account-wide as the setting is); when it goes off (its switch, another ElvUI profile,
-- Restore Pre-Banzai, WoW Forever) that value is given back. Out of combat only: in combat it is owed until combat
-- ends. Returns SET, GIVEN_BACK, NONE (nothing to do), COMBAT, REFUSED or UNKNOWN.
function Target.ApplyScale()
	local want = Target.On() and Target.Clamp('targetScale', Theme:DB().targetScale) or nil
	local root = Theme:Root()
	if want == nil and root.targetScaleKept == nil then return 'NONE' end
	if InCombat() then
		AfterCombat('target:scale', Target.ApplyScale)
		return 'COMBAT'
	end
	local set = CVarApi('SetCVar')
	local now = Target.SelectedScale()
	if not set or now == nil then return 'UNKNOWN' end
	if want ~= nil then
		if root.targetScaleKept == nil then root.targetScaleKept = now end
		if math.abs(now - want) < 0.001 then return 'SET' end
		return pcall(set, Target.SCALE_CVAR, tostring(want)) and 'SET' or 'REFUSED'
	end
	local kept = root.targetScaleKept
	root.targetScaleKept = nil
	if math.abs(now - kept) < 0.001 then return 'GIVEN_BACK' end
	return pcall(set, Target.SCALE_CVAR, tostring(kept)) and 'GIVEN_BACK' or 'REFUSED'
end

-- the game's nameplate of a unit, or nil and why
function Target.Nameplate(unit)
	local api = _G.C_NamePlate
	if not (type(api) == 'table' and type(api.GetNamePlateForUnit) == 'function') then return nil, 'unavailable' end
	local ok, plate = pcall(api.GetNamePlateForUnit, unit)
	if not ok then return nil, 'refused' end
	if type(plate) ~= 'table' then return nil, 'none' end
	if Forbidden(plate) then return nil, 'forbidden' end
	return plate
end

-- ElvUI's own plate on the game's nameplate (its unit frame) and its health bar
function Target.ElvUIPlate(base)
	local frame = type(base) == 'table' and base.unitFrame or nil
	if type(frame) ~= 'table' or Forbidden(frame) then return nil end
	local health = frame.Health
	if type(health) ~= 'table' or Forbidden(health) then return frame, nil end
	return frame, health
end

-- where a unit's ring stands, or nil and why. kind: 'elvui' (ElvUI's plate: around its health bar, the name inside the
-- ring's top) or 'game' (the game's own nameplate, as a whole); parent: the frame BANZAI's is a child of; around: what it
-- is laid around; base: the game's nameplate; head: the room above `around` for the plate's name (screen pixels)
function Target.Spot(unit)
	if not Exists(unit) then return nil, 'no ' .. unit end
	local base, why = Target.Nameplate(unit)
	if not base then return nil, why end
	if not Hostile(unit) then return nil, 'not an enemy' end
	local plate, health = Target.ElvUIPlate(base)
	if plate and health then
		return { kind = 'elvui', parent = plate, around = health, base = base, head = Target.HEAD }
	end
	return { kind = 'game', parent = base, around = base, base = base, head = 0 }
end

-- the arena enemy frame of an index: ElvUI's own (the BANZAI profile's), else the game's (nil: none yet, or one the
-- client keeps from addons)
function Target.ArenaFrame(index)
	local frame, kind = _G['ElvUF_Arena' .. index], 'elvui'
	if type(frame) ~= 'table' or type(frame.IsShown) ~= 'function' then
		local host = _G.CompactArenaFrame
		local members = type(host) == 'table' and host.memberUnitFrames or nil
		frame, kind = type(members) == 'table' and members[index] or _G['CompactArenaFrameMember' .. index], 'game'
	end
	if type(frame) ~= 'table' or type(frame.IsShown) ~= 'function' then return nil end
	if not Accessible(frame) then return nil end
	return frame, kind
end

---------------------------------------------------------------------------
-- a ring: BANZAI's own frame around something
---------------------------------------------------------------------------
local function Bar(parent, layer)
	local t = parent:CreateTexture(nil, layer)
	t:SetTexture(Theme.WHITE)
	return t
end

-- a looping animation of the client's own on a frame: an Alpha pulse or a Translation bob (nil: not offered)
local function Animate(frame, kind, setup)
	if not frame.CreateAnimationGroup then return nil end
	local okG, group = pcall(frame.CreateAnimationGroup, frame)
	if not (okG and type(group) == 'table' and group.CreateAnimation) then return nil end
	local okA, anim = pcall(group.CreateAnimation, group, kind)
	if not (okA and type(anim) == 'table') or not setup(anim) then return nil end
	if anim.SetSmoothing then anim:SetSmoothing('IN_OUT') end
	if group.SetLooping then group:SetLooping('BOUNCE') end
	return group
end

local function NewRing(parent)
	local f = CreateFrame('Frame', nil, parent)
	f:EnableMouse(false)
	f.banzaiDecoration = true
	-- the soft glow on a frame of its own: the pulse is on it, the ring itself stays fully bright
	f.glow = CreateFrame('Frame', nil, f)
	f.glow:SetAllPoints(f)
	f.glow:EnableMouse(false)
	-- the marker on a frame of its own: it bobs towards the plate
	f.mark = CreateFrame('Frame', nil, f)
	f.mark:SetAllPoints(f)
	f.mark:EnableMouse(false)
	f.edges, f.outline, f.halo, f.rows, f.rowsBack = {}, {}, {}, {}, {}
	for i = 1, 4 do
		f.outline[i] = Bar(f, 'BACKGROUND')
		f.edges[i] = Bar(f, 'ARTWORK')
		f.halo[i] = Bar(f.glow, 'BACKGROUND')
	end
	f.pulse = Animate(f.glow, 'Alpha', function(anim)
		if not (anim.SetFromAlpha and anim.SetToAlpha) then return false end
		anim:SetFromAlpha(1)
		anim:SetToAlpha(Target.PULSE.low)
		anim:SetDuration(Target.PULSE.seconds)
		return true
	end)
	f.bob = Animate(f.mark, 'Translation', function(anim)
		if not anim.SetOffset then return false end
		anim:SetOffset(0, -Target.BOB.pixels)
		anim:SetDuration(Target.BOB.seconds)
		return true
	end)
	f:Hide()
	return f
end
Target.NewRing = NewRing

local function Pulse(f, on)
	on = on and true or false
	if f.pulsing == on then return end
	f.pulsing = on
	for _, group in ipairs({ f.pulse or false, f.bob or false }) do
		if group then
			if on then
				if group.Play then group:Play() end
			elseif group.Stop then
				group:Stop()
			end
		end
	end
	if not on then f.glow:SetAlpha(1) end
end

local function Tint(t, c, a) t:SetVertexColor(c[1], c[2], c[3], a or 1) end

-- a texture held by two opposite corners on points of `f` (never one point and a size - see the header)
local function Corners(t, f, from, x1, y1, to, x2, y2)
	t:ClearAllPoints()
	t:SetPoint('TOPLEFT', f, from, x1, y1)
	t:SetPoint('BOTTOMRIGHT', f, to, x2, y2)
end

-- four bars all around `f` from `inner` to `outer` outside its edges; the top ones `head` higher
local function Band(bars, f, inner, outer, head)
	Corners(bars[1], f, 'TOPLEFT', -outer, head + outer, 'TOPRIGHT', outer, head + inner)
	Corners(bars[2], f, 'BOTTOMLEFT', -outer, -inner, 'BOTTOMRIGHT', outer, -outer)
	Corners(bars[3], f, 'TOPLEFT', -outer, head + inner, 'BOTTOMLEFT', -inner, -inner)
	Corners(bars[4], f, 'TOPRIGHT', inner, head + inner, 'BOTTOMRIGHT', outer, -inner)
end
Target.Band = Band

-- UI units per screen pixel where the ring stands (1 where the client does not say it plainly)
function Target.Unit(f)
	local ok, scale = pcall(Theme.PixelScale, f)
	if not ok or type(scale) ~= 'number' or IsSecret(scale) or scale <= 0 then return 1 end
	return 1 / scale
end

-- the ring's parts for a role, in whole screen pixels of where it stands now. head: room above for the name (UI units)
function Target.Dress(f, role, db, withMarker, head)
	local L = Target.LOOK[role]
	local color = Target.Color(role, db)
	local unit = Target.Unit(f)
	local g, t, o, glow = L.gap * unit, L.px * unit, L.outline * unit, (L.glow or 0) * unit
	local h = head or 0
	f.role, f.color, f.px, f.head = role, color, L.px, head or 0
	Band(f.edges, f, g, g + t, h)
	-- the dark line: a wider band behind the bright one
	Band(f.outline, f, g - o, g + t + o, h)
	for i = 1, 4 do
		Tint(f.edges[i], color)
		Tint(f.outline[i], Target.DARK)
	end
	-- the glow: the colour again, fainter, outside the dark line (the pulsing frame)
	if glow > 0 then
		Band(f.halo, f, g + t + o, g + t + o + glow, h)
		for i = 1, 4 do
			Tint(f.halo[i], color, L.halo)
			f.halo[i]:Show()
		end
	else
		for i = 1, 4 do f.halo[i]:Hide() end
	end
	-- the marker above: the target's arrow a texture of BANZAI's own in the ring's colour, held by two corners at its own
	-- size's half - or, for the block arrow and the focus' diamond (or a file the client refuses), rows of BANZAI's own
	-- with a dark row behind each
	local kind = (withMarker and Target.HasMarker(role, db)) and L.marker or nil
	local style = (kind == 'ARROW') and Target.ArrowStyle(db) or nil
	local A = style and Target.ARROWS[style] or nil
	local drawn = false
	if A and A.file then
		if not f.arrow then f.arrow = f.mark:CreateTexture(nil, 'ARTWORK') end
		drawn = f.arrow:SetTexture(Theme.MEDIA .. A.file, 'CLAMP', 'CLAMP', 'TRILINEAR') ~= false
		if drawn then
			local half, bottom = A.w * unit / 2, h + g + t + o + glow + A.lift * unit
			Corners(f.arrow, f, 'TOP', -half, bottom + A.h * unit, 'TOP', half, bottom)
			Tint(f.arrow, color)
			f.arrow:Show()
		else
			style = 'CLASSIC'
		end
	end
	if f.arrow and not drawn then f.arrow:Hide() end
	local M = (kind and not drawn) and Target.MARKERS[kind] or nil
	local rows = M and Target.MarkerRows(kind) or {}
	local base = M and (h + g + t + o + glow + M.lift * unit) or 0
	for i = 1, math.max(#rows, #f.rows) do
		local steps = rows[i]
		if steps then
			if not f.rows[i] then
				f.rowsBack[i] = Bar(f.mark, 'BACKGROUND')
				f.rows[i] = Bar(f.mark, 'ARTWORK')
			end
			local row, back = f.rows[i], f.rowsBack[i]
			local half, tall = steps * M.step * unit / 2, M.row * unit
			local bottom = base + (i - 1) * tall
			Corners(row, f, 'TOP', -half, bottom + tall, 'TOP', half, bottom)
			Corners(back, f, 'TOP', -(half + o), bottom + tall + o, 'TOP', half + o, bottom - o)
			Tint(row, color)
			Tint(back, Target.DARK)
			row:Show()
			back:Show()
		else
			f.rows[i]:Hide()
			f.rowsBack[i]:Hide()
		end
	end
	f.marker, f.arrowStyle = kind, style
	return f
end

local function PutAway(f)
	if not f then return end
	Pulse(f, false)
	f:Hide()
	f.on, f.base, f.kind, f.role, f.marker, f.state = nil, nil, nil, nil, nil, nil
end
Target.PutAway = PutAway

-- BANZAI's own layer: the rings' home while they stand on nothing, and the arena rings' parent (never a unit frame)
function Target.Layer()
	if not Target.layer then
		local f = CreateFrame('Frame', nil, UIParent)
		f:SetAllPoints(UIParent)
		f:EnableMouse(false)
		f:SetFrameStrata('MEDIUM')
		Target.layer = f
	end
	return Target.layer
end

---------------------------------------------------------------------------
-- nameplates
---------------------------------------------------------------------------
-- a frame level read plainly, or 1
local function Level(frame)
	if not (frame and frame.GetFrameLevel) then return 1 end
	local ok, level = pcall(frame.GetFrameLevel, frame)
	if not ok or type(level) ~= 'number' or IsSecret(level) then return 1 end
	return level
end

-- the two nameplate rings, made the first time the highlight runs
function Target.Build()
	if not Target.plates then
		local layer = Target.Layer()
		Target.plates = { target = NewRing(layer), focus = NewRing(layer) } -- (unnamed: no new global)
	end
	return Target.plates
end

-- THE STATE OF ONE RING: put away (no spot: f.why says why), or standing on a spot (f.on = what it is laid around,
-- f.base = the game's nameplate, f.kind = whose plate, f.state = true) with the role's dress
local function Attach(f, role, spot, db, why)
	if not spot then
		PutAway(f)
		f.why = why
		return false
	end
	if f.on ~= spot.around or f.base ~= spot.base then
		if not pcall(f.SetParent, f, spot.parent) then
			PutAway(f)
			f.why = 'the client refused BANZAI\'s frame on that nameplate'
			return false
		end
		f:ClearAllPoints()
		f:SetAllPoints(spot.around)
		f:SetFrameLevel(Level(spot.around) + 3)
		f.on, f.base, f.kind = spot.around, spot.base, spot.kind
	end
	f.why = nil
	Target.Dress(f, role, db, true, spot.head)
	f:SetAlpha(1)
	f:Show()
	Pulse(f, Target.LOOK[role].pulse)
	f.state = true
	return true
end
Target.Attach = Attach

-- the target's and the focus' ring, each on its plate or put away. Returns target shown, focus shown.
function Target.UpdatePlates()
	local rings = Target.plates
	if not rings then return false, false end
	local db = Theme:DB()
	local targetSpot, focusSpot, targetWhy, focusWhy = nil, nil, 'the highlight is off', 'the highlight is off'
	if Target.On() then
		targetSpot, targetWhy = Target.Spot('target')
		focusSpot, focusWhy = Target.Spot('focus')
	end
	-- the target is the focus too: one plate, the target's highlight (Target.Role)
	if focusSpot ~= nil and targetSpot ~= nil and Target.Role(focusSpot.base == targetSpot.base, true) == 'target' then
		focusSpot, focusWhy = nil, 'the focus is the target'
	end
	return Attach(rings.target, 'target', targetSpot, db, targetWhy), Attach(rings.focus, 'focus', focusSpot, db, focusWhy)
end

---------------------------------------------------------------------------
-- every other enemy plate while there is a target
---------------------------------------------------------------------------
local function IsEnemyPlate(frame)
	local kind = Plain(frame.frameType)
	return type(kind) == 'string' and string.find(kind, '^ENEMY') ~= nil
end

-- the opacity of the other plates now, or nil: no fading (the highlight off, 100 %, no target)
function Target.FadeWanted()
	if not Target.On() then return nil end
	local alpha = Target.Clamp('nonTargetAlpha', Theme:DB().nonTargetAlpha)
	if alpha >= 1 then return nil end
	if UnitExists then
		local ok, exists = pcall(UnitExists, 'target')
		if ok and not IsSecret(exists) and not exists then return nil end
	end
	return alpha
end

-- every enemy plate ElvUI draws: the target's and the focus' whole, the others at the chosen opacity; the client's hidden
-- answer handed to the plate as it came. A plate BANZAI faded that is gone or wanted whole again is given 1. Returns
-- how many plates are faded.
function Target.Fade()
	local alpha = Target.FadeWanted()
	local seen, n = {}, 0
	local api = _G.C_NamePlate
	local plates = {}
	if alpha and type(api) == 'table' and type(api.GetNamePlates) == 'function' then
		local ok, list = pcall(api.GetNamePlates)
		if ok and type(list) == 'table' then plates = list end
	end
	for _, base in ipairs(plates) do
		local frame = Target.ElvUIPlate(base)
		if frame and frame.SetAlpha and IsEnemyPlate(frame) then
			local unit = Plain(frame.unit) or Plain(base.namePlateUnitToken)
			local isTarget, isFocus = false, false
			if type(unit) == 'string' then isTarget, isFocus = Same(unit, 'target'), Same(unit, 'focus') end
			if isTarget == true or isFocus == true then
				frame:SetAlpha(1)
			elseif IsSecret(isTarget) then
				if frame.SetAlphaFromBoolean then frame:SetAlphaFromBoolean(isTarget, 1, alpha) else frame:SetAlpha(1) end
			else
				frame:SetAlpha(alpha)
				n = n + 1
			end
			seen[frame] = true
			Target.faded[frame] = true
		end
	end
	for frame in pairs(Target.faded) do
		if not seen[frame] then
			if not Forbidden(frame) and frame.SetAlpha then pcall(frame.SetAlpha, frame, 1) end
			Target.faded[frame] = nil
		end
	end
	Target.fadedNow = n
	return n
end

---------------------------------------------------------------------------
-- arena enemy frames
---------------------------------------------------------------------------
-- one ring of an arena frame: shown for true, put away for false, and for the client's hidden answer shown and faded by
-- the client itself
local function Mark(f, answer, role, db)
	if IsSecret(answer) then
		if not f.SetAlphaFromBoolean then
			PutAway(f)
			return false
		end
		Target.Dress(f, role, db, false)
		f:Show()
		f:SetAlphaFromBoolean(answer, 1, 0)
		Pulse(f, Target.LOOK[role].pulse)
		f.state = 'hidden'
		return true
	end
	if answer ~= true then
		Pulse(f, false)
		f:Hide()
		f.state, f.role = nil, nil
		return false
	end
	Target.Dress(f, role, db, false)
	f:SetAlpha(1)
	f:Show()
	Pulse(f, Target.LOOK[role].pulse)
	f.state = true
	return true
end
Target.Mark = Mark

-- BANZAI's two rings around one arena frame: children of BANZAI's layer, anchored around the (protected) frame only out
-- of combat
local function Stand(index, frame)
	local holder = Target.arena[index]
	if holder and holder.on == frame then return holder end
	if InCombat() then return nil end
	if not holder then
		local layer = Target.Layer()
		holder = { target = NewRing(layer), focus = NewRing(layer) }
		Target.arena[index] = holder
	end
	local strata = frame.GetFrameStrata and Plain(frame:GetFrameStrata())
	for _, role in ipairs({ 'target', 'focus' }) do
		local f = holder[role]
		f:ClearAllPoints()
		f:SetAllPoints(frame)
		if type(strata) == 'string' then f:SetFrameStrata(strata) end
		f:SetFrameLevel(Level(frame) + 5)
	end
	holder.on = frame
	return holder
end

local function Visible(frame)
	if not frame.IsVisible then return true end
	local ok, visible = pcall(frame.IsVisible, frame)
	return ok and visible == true
end

-- every arena enemy frame: the ring on the target's, the focus' marker on the focus'. Returns how many of each show.
function Target.UpdateArena()
	local db = Theme:DB()
	local on = Target.On() and db.arenaHighlight
	local targets, focuses, owes = 0, 0, false
	for index = 1, Target.ARENA_MAX do
		local frame = on and Target.ArenaFrame(index) or nil
		local holder = Target.arena[index]
		if frame then
			-- (in combat a frame BANZAI does not stand on yet is owed; what stood on the one before is put away below)
			local stood = Stand(index, frame)
			if stood then holder = stood else owes = true end
		end
		if holder then
			local unit = 'arena' .. index
			local here = frame ~= nil and holder.on == frame and Visible(frame)
			-- (the answer may be hidden: it is handed on as it came, never tested here)
			local isTarget, isFocus = false, false
			if here then isTarget, isFocus = Same(unit, 'target'), Same(unit, 'focus') end
			if Mark(holder.target, isTarget, 'target', db) then targets = targets + 1 end
			if Mark(holder.focus, isFocus, 'focus', db) then focuses = focuses + 1 end
		end
	end
	Target.arenaOwed = owes
	if owes then AfterCombat('target:arena', Target.UpdateArena) end
	return targets, focuses
end

---------------------------------------------------------------------------
-- the look, and when it happens (TargetPlate.lua's events, one look a frame later)
---------------------------------------------------------------------------
function Target.Update()
	Target.looks = Target.looks + 1
	if Target.On() then Target.Build() end
	local target, focus = Target.UpdatePlates()
	if not target then Target.CheckPlates() end
	local arenaTargets, arenaFocuses = Target.UpdateArena()
	Target.Fade()
	return target, focus, arenaTargets, arenaFocuses
end

-- a choice changed, the BANZAI profile switched on / off: the target's size, then a look
function Target.Refresh()
	Target.ApplyScale()
	return Target.Update()
end

-- every ring put away, every plate whole (the look does it all once the highlight is off)
function Target.Hide()
	if Target.plates then
		PutAway(Target.plates.target)
		PutAway(Target.plates.focus)
	end
	for _, holder in pairs(Target.arena) do
		PutAway(holder.target)
		PutAway(holder.focus)
	end
	for frame in pairs(Target.faded) do
		if not Forbidden(frame) and frame.SetAlpha then pcall(frame.SetAlpha, frame, 1) end
		Target.faded[frame] = nil
	end
end

---------------------------------------------------------------------------
-- the choices (BANZAI > APPEARANCE > TARGET VISIBILITY and /banzai target: one implementation)
---------------------------------------------------------------------------
Target.KEYS = { targetFocus = 'switch', targetArrow = 'switch', enemyPlates = 'switch', arenaHighlight = 'switch',
	targetScale = 'number', nonTargetAlpha = 'number', plateHeight = 'number', targetGlow = 'glow', targetArrowStyle = 'arrow' }
-- stores a choice brought into its range; returns true and the value kept. The nameplates' height is written into the
-- BANZAI ElvUI profile by BushidoPrivateRestore (Restore:ApplyPlateHeight), which calls this first.
function Target.Choose(key, value)
	local kind = Target.KEYS[key]
	if not kind then return false end
	if kind == 'switch' then
		value = value and true or false
	elseif kind == 'number' then
		value = Target.Clamp(key, tonumber(value))
		if key == 'plateHeight' then value = math.floor(value + 0.5) end
	elseif kind == 'glow' then
		value = (type(value) == 'string' and Theme.TARGET_GLOWS[string.upper(value)]) and string.upper(value) or Theme.TARGET_GLOW_DEFAULT
	else
		value = (type(value) == 'string' and Target.ARROWS[string.upper(value)]) and string.upper(value) or Theme.TARGET_ARROW_DEFAULT
	end
	Theme:DB()[key] = value
	pcall(Target.Refresh)
	return true, value
end

-- what is chosen and what is, in words (/banzai target, /banzai status, the TARGET VISIBILITY page)
function Target.Lines()
	local db = Theme:DB()
	local glow = Theme.TARGET_GLOWS[db.targetGlow] or Theme.TARGET_GLOWS[Theme.TARGET_GLOW_DEFAULT]
	local lines = {
		'Target visibility: ' .. (db.targetFocus and 'ON' or 'off') .. '  (BANZAI\'s ring: on ElvUI\'s plate, else on the game\'s own nameplate; arena enemy frames: ElvUI\'s)',
		string.format('Target nameplate %d %%, every other enemy nameplate %d %% while there is a target, health bar height %d', math.floor(db.targetScale * 100 + 0.5), math.floor(db.nonTargetAlpha * 100 + 0.5), db.plateHeight),
		'Glow: ' .. glow.label .. ', arrow ' .. (db.targetArrow and 'on' or 'off') .. ', arena enemy frames ' .. (db.arenaHighlight and 'on' or 'off'),
		'Arrow style: ' .. Theme.TARGET_ARROWS[Target.ArrowStyle(db)].label .. '; ' .. Target.PlatesLine() .. '; Apply BANZAI turns them on: ' .. (db.enemyPlates and 'yes' or 'no'),
	}
	if not Target.Supported() then lines[#lines + 1] = Target.FOREVER end
	return lines
end

Target.HELP = '/banzai target on | off | test | scale <100-200> | alpha <20-100> | glow white|gold|lime|magenta|cyan|red | arrow on|off | arrowstyle chevron|arrowhead|classic | plates on|off | height <12-40> | arena on|off'
local function Percent(arg, key)
	local percent = tonumber((string.gsub(arg or '', '%%', '')))
	if not percent or percent ~= percent then return nil end
	return Target.Clamp(key, percent / 100)
end
-- /banzai target ...: returns the lines to print (and the key chosen, if any)
function Target.Command(rest)
	local out = {}
	local sub, arg = string.match(string.lower(rest or ''), '^(%S*)%s*(%S*)')
	local function Help() out[#out + 1] = Target.HELP return out end
	local chosen
	local function Switch(key)
		if arg ~= 'on' and arg ~= 'off' then return false end
		Target.Choose(key, arg == 'on')
		chosen = key
		return true
	end
	if sub == 'test' then
		return Target.TestLines()
	elseif sub == 'on' or sub == 'off' then
		Target.Choose('targetFocus', sub == 'on')
		chosen = 'targetFocus'
	elseif sub == 'scale' or sub == 'alpha' then
		local key = (sub == 'scale') and 'targetScale' or 'nonTargetAlpha'
		local value = Percent(arg, key)
		if not value then return Help() end
		Target.Choose(key, value)
		chosen = key
	elseif sub == 'height' then
		local value = tonumber(arg)
		if not value or value ~= value then return Help() end
		Target.Choose('plateHeight', value)
		chosen = 'plateHeight'
	elseif sub == 'glow' or sub == 'color' or sub == 'colour' then
		if not Theme.TARGET_GLOWS[string.upper(arg)] then return Help() end
		Target.Choose('targetGlow', string.upper(arg))
		chosen = 'targetGlow'
	elseif sub == 'arrow' then
		if not Switch('targetArrow') then return Help() end
	elseif sub == 'arrowstyle' or sub == 'style' then
		if not Target.ARROWS[string.upper(arg)] then return Help() end
		Target.Choose('targetArrowStyle', string.upper(arg))
		chosen = 'targetArrowStyle'
	elseif sub == 'plates' then
		if not Switch('enemyPlates') then return Help() end
	elseif sub == 'arena' then
		if not Switch('arenaHighlight') then return Help() end
	elseif sub ~= '' then
		return Help()
	end
	if chosen and InCombat() and (chosen == 'targetScale' or chosen == 'targetFocus') then out[#out + 1] = 'in combat: the target\'s size follows when combat ends' end
	for _, line in ipairs(Target.Lines()) do out[#out + 1] = line end
	if sub == '' then out[#out + 1] = Target.HELP end
	return out, chosen
end

---------------------------------------------------------------------------
-- /banzai target test: where the ring stands, in words - one live look proves it
---------------------------------------------------------------------------
-- a number the client may hide: its text, never compared
local function Said(value, format)
	if IsSecret(value) then return 'hidden by the client' end
	if type(value) ~= 'number' then return tostring(value) end
	return string.format(format or '%.0f', value)
end
local function Read(f, method)
	if not (f and f[method]) then return nil end
	local ok, value = pcall(f[method], f)
	return ok and value or nil
end
Target.WHY = {
	unavailable = 'the client offers no nameplates to addons here', refused = 'the client refused to say',
	none = 'no nameplate on the screen for it (out of range, behind you, or nameplates switched off)',
	forbidden = 'the client keeps that nameplate from addons here',
}
function Target.TestLines()
	Target.Update() -- a fresh look, as an event would ask for
	local lines = {}
	if not Target.Supported() then lines[#lines + 1] = Target.FOREVER end
	local E = _G.ElvUI and _G.ElvUI[1]
	local profile = E and E.data and E.data.GetCurrentProfile and E.data:GetCurrentProfile()
	lines[#lines + 1] = 'ElvUI profile: "' .. tostring(profile or '-') .. '"' .. (Active() and ' - BANZAI\'s own' or ' - NOT BANZAI\'s: the ring, the fading and the target\'s size run with the BANZAI profile only')
	local NP = E and E.GetModule and E:GetModule('NamePlates', true)
	local private = E and E.private and E.private.nameplates
	local root = Theme:Root()
	lines[#lines + 1] = 'ElvUI Nameplates: ' .. ((NP and not (type(private) == 'table' and private.enable == false)) and 'on' or 'off or not loaded - the game draws every nameplate')
		.. '; the target\'s nameplate ' .. Said(Target.SelectedScale(), '%.2f') .. 'x (the game\'s nameplateSelectedScale'
		.. ((root.targetScaleKept ~= nil) and (', BANZAI\'s - it was ' .. Said(root.targetScaleKept, '%.2f') .. ' before') or '') .. ')'
		.. (Target.Owed('target:scale') and ' - owed until combat ends' or '')
	local hasTarget = Exists('target')
	local base, why = Target.Nameplate('target')
	local plate = base and Target.ElvUIPlate(base) or nil
	lines[#lines + 1] = Target.PlatesLine()
	local off = Target.EnemyPlates() == false
	lines[#lines + 1] = 'Target: ' .. (hasTarget and (Hostile('target') and 'an enemy' or 'not an enemy (no ring)') or 'none')
		.. '; its nameplate: ' .. (base and 'there' or ((why == 'none' and off) and 'none - the enemy nameplates are off (Ctrl-V)' or (Target.WHY[why] or tostring(why))))
		.. (base and ('; drawn by ' .. (plate and 'ElvUI (its plate on the game\'s)' or 'the game itself (ElvUI has not taken it over)')) or '')
	local f = Target.plates and Target.plates.target
	if not f then
		lines[#lines + 1] = 'Ring: not built - ' .. (Target.On() and 'the highlight has not run yet' or 'the highlight is off, or the BANZAI profile is not active')
	else
		local where = (f.kind == 'elvui' and 'on ElvUI\'s plate, around its health bar and the name')
			or (f.kind == 'game' and 'on the game\'s own nameplate, around it as a whole')
			or ('on no plate: ' .. tostring(f.why or 'no enemy target with a nameplate'))
		lines[#lines + 1] = 'Ring: ' .. where
		local w, h = Read(f, 'GetWidth'), Read(f, 'GetHeight')
		lines[#lines + 1] = 'Ring shown ' .. tostring(f:IsShown() and true or false) .. ', visible ' .. tostring(Read(f, 'IsVisible') and true or false)
			.. ', size ' .. Said(w) .. ' x ' .. Said(h) .. ' (the plate\'s; ring ' .. tostring(f.px or Target.LOOK.target.px) .. ' px, glow ' .. tostring(Target.LOOK.target.glow) .. ' px)'
			.. ', alpha ' .. Said(Read(f, 'GetAlpha'), '%.2f') .. ', level ' .. Said(Read(f, 'GetFrameLevel'))
			.. ', arrow ' .. (f.marker and ('on (' .. string.lower(tostring(f.arrowStyle or 'classic')) .. ')') or 'off') .. ', pulsing ' .. tostring(f.pulsing == true)
	end
	lines[#lines + 1] = 'Other enemy nameplates faded now: ' .. tostring(Target.fadedNow or 0)
	local marked = 0
	for _, holder in pairs(Target.arena) do
		if holder.target.state then marked = marked + 1 end
	end
	lines[#lines + 1] = 'Arena enemy frames: ' .. marked .. ' marked as the target' .. (Target.arenaOwed and ' (one is owed until combat ends)' or '')
	return lines
end
