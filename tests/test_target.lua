-- 1.6.0-dev (part 3c): TARGET VISIBILITY on ElvUI (Banzai Art Target.lua, from the EllesmereUI edition 1.1.2) - the
-- choices and their ranges, the ring's state machine on ElvUI's plate and on the game's own, the glow colours and the
-- arrow styles, the target's size (the game's nameplateSelectedScale: out of combat only, given back), the other enemy
-- plates' fading (secret answers handed on unread), the arena rings (BANZAI's own layer, anchored out of combat only),
-- the enemy nameplates at Apply BANZAI, /banzai target, the look through TargetPlate.lua's events. Run on Retail and on
-- WoW Forever (not yet there: nothing is drawn or set, the choices are kept).
local ns = HK_NS
local Theme, Target, TargetPlate = ns.Theme, ns.Target, ns.TargetPlate
local FOREVER = HK_FLAVOR == 'forever'
local NAME = 'JiberishUI - Bushido Private'
HK_ElvData.current = NAME

-- the game's settings (C_CVar) and its nameplate list, as the tests set them
HK_CVARS = { nameplateShowEnemies = '1', nameplateSelectedScale = '1.2' }
HK_CVAR_SETS = {}
C_CVar = {
	GetCVar = function(name) return HK_CVARS[name] end,
	SetCVar = function(name, value) HK_CVARS[name] = tostring(value) HK_CVAR_SETS[#HK_CVAR_SETS + 1] = name .. '=' .. tostring(value) return true end,
}
HK_PLATE_LIST = {}
C_NamePlate.GetNamePlates = function() return HK_PLATE_LIST end

-- an enemy nameplate: the game's plate with ElvUI's unit frame (and its health bar) on it
local function Plate(unit, kind, elvui)
	local base = HK_NewFrame('Frame', nil, UIParent)
	base.namePlateUnitToken = unit
	if elvui ~= false then
		local frame = HK_NewFrame('Button', nil, base)
		frame.unit, frame.frameType = unit, kind or 'ENEMY_PLAYER'
		frame.Health = HK_NewFrame('StatusBar', nil, frame)
		frame.Health.level = 4
		base.unitFrame = frame
	end
	return base
end
local function Reset()
	HK_IN_COMBAT = false
	HK_PLATES, HK_PLATE_LIST = {}, {}
	HK_UNITS = { player = 'DRUID', target = 'MAGE' }
	HK_REFUSED_TEXTURES = nil
	UnitIsUnit = function(a, b) return a == b end
	UnitCanAttack = nil
	HK_ElvData.current = NAME
	local db = Theme:DB()
	for key, value in pairs({ targetFocus = true, targetScale = 1.5, nonTargetAlpha = 0.55, targetGlow = 'RED', targetArrow = true,
		targetArrowStyle = 'CHEVRON', enemyPlates = true, plateHeight = 12, arenaHighlight = true }) do db[key] = value end
end
Reset()

test('3c TARGET VISIBILITY choices: the EllesmereUI edition\'s defaults (red glow, chevron, 150 % / 55 %), every one brought into its range', function()
	local db = Theme:DB()
	expectEq(Theme.DEFAULTS.targetFocus, true, 'on by default')
	expectEq(Theme.DEFAULTS.targetScale .. '/' .. Theme.DEFAULTS.nonTargetAlpha, '1.5/0.55', 'target 150 %, others 55 %')
	expectEq(Theme.DEFAULTS.targetGlow .. '/' .. Theme.DEFAULTS.targetArrowStyle, 'RED/CHEVRON', 'red glow, chevron')
	expectEq(Theme.DEFAULTS.plateHeight, 12, 'the nameplates\' height BANZAI always gave')
	expectEq(#Theme.TARGET_GLOW_ORDER .. '/' .. #Theme.TARGET_ARROW_ORDER, '6/3', 'six glow colours, three arrow styles')
	db.targetScale, db.nonTargetAlpha, db.plateHeight, db.targetGlow, db.targetArrowStyle, db.targetArrow = 3, 0.05, 7.6, 'PURPLE', 'ROUND', 'yes'
	db = Theme:DB()
	expectEq(db.targetScale, 2, 'the target nameplate at most 200 %')
	expectEq(db.nonTargetAlpha, 0.2, 'the other plates at least 20 %')
	expectEq(db.plateHeight, 12, 'the height at least 12')
	expectEq(db.targetGlow .. '/' .. db.targetArrowStyle, 'RED/CHEVRON', 'an unknown glow or arrow: the default')
	expectEq(db.targetArrow, true, 'a switch is a boolean')
	db.targetScale, db.nonTargetAlpha, db.plateHeight = 'big', 0.8, 25.4
	db = Theme:DB()
	expectEq(db.targetScale .. '/' .. db.nonTargetAlpha .. '/' .. db.plateHeight, '1.5/0.8/25', 'not a number: the default; the height whole')
	db.plateHeight = 99
	expectEq(Theme:DB().plateHeight, 40, 'the height at most 40')
	Reset()
end)

test('3c the plain rules: one role a unit (the target wins), the focus\' colour never the glow\'s, markers, arrow styles, row shapes', function()
	expectEq(Target.Role(true, true), 'target', 'the target that is the focus too: the target\'s highlight')
	expectEq(Target.Role(false, true), 'focus', 'the focus')
	expectEq(Target.Role(false, false), nil, 'neither')
	expectEq(Target.Role(HK_Secret('t'), true), 'focus', 'a hidden answer is never read as the target')
	local db = { targetGlow = 'GOLD', targetArrow = true, targetArrowStyle = 'ARROWHEAD' }
	expectEq(Target.Color('target', db), Theme.TARGET_GLOWS.GOLD.color, 'the target: the chosen glow')
	expectEq(Target.Color('focus', db), Theme.FOCUS_COLORS.usual, 'the focus: cyan')
	expectEq(Target.Color('focus', { targetGlow = 'CYAN' }), Theme.FOCUS_COLORS.other, 'the focus with a cyan target: magenta')
	expectEq(Target.Color('target', { targetGlow = 'NOPE' }), Theme.TARGET_GLOWS.RED.color, 'an unknown glow: red')
	expect(Target.HasMarker('focus', { targetArrow = false }), 'the focus\' diamond always')
	expect(Target.HasMarker('target', db), 'the target\'s arrow by its switch')
	expect(not Target.HasMarker('target', { targetArrow = false }), 'arrow off')
	expect(not Target.HasMarker(nil, db), 'no role, no marker')
	expectEq(Target.ArrowStyle(db), 'ARROWHEAD', 'the chosen arrow')
	expectEq(Target.ArrowStyle({ targetArrowStyle = 'X' }), 'CHEVRON', 'an unknown arrow: the chevron')
	expectEq(table.concat(Target.MarkerRows('ARROW'), ','), '1,2,3,4,5,6,7,8', 'the block arrow points down')
	expectEq(table.concat(Target.MarkerRows('DIAMOND'), ','), '1,2,3,2,1', 'the diamond')
	expectEq(Target.Clamp('targetScale', 0.5) .. '/' .. Target.Clamp('nonTargetAlpha', 1.5) .. '/' .. Target.Clamp('plateHeight', 0 / 0), '1/1/12', 'the ranges')
end)

-- 1.6.0 (part 3e): WoW Forever has the target visibility too - every test below runs there as well
if FOREVER then
	test('3e WoW Forever: the target visibility runs - the ring built, the other plates faded, the enemy nameplates switched as on Retail', function()
		Reset()
		expect(Target.Supported(), 'on WoW Forever')
		expect(Target.On(), 'the highlight runs')
		HK_PLATES.target = Plate('target')
		HK_PLATE_LIST = { HK_PLATES.target, Plate('nameplate2') }
		Target.Refresh()
		expect(Target.plates and Target.plates.target, 'the target\'s ring built')
		expect(Target.EnsureEnemyPlates() ~= 'FOREVER', 'the enemy nameplates are handled as on Retail')
		expect(not HK_FindString(Target.Lines(), 'not on this client'), 'no "not on this client" line')
		HK_PLATES.target, HK_PLATE_LIST = nil, {}
		Target.Refresh()
		Reset()
	end)
end

test('3c the ring\'s states: around ElvUI\'s health bar (the name inside), on the game\'s own plate, put away (no target, a friend, forbidden, another profile)', function()
	Reset()
	local plate = Plate('target')
	HK_PLATES.target = plate
	local target, focus = Target.Update()
	expect(target and not focus, 'the target\'s ring, no focus')
	local f = Target.plates.target
	expectEq(f.kind, 'elvui', 'on ElvUI\'s plate')
	expectEq(f.parent, plate.unitFrame, 'a child of ElvUI\'s plate (as TargetPlate.lua\'s treatment)')
	expectEq(f.allPoints, plate.unitFrame.Health, 'laid around its health bar')
	expectEq(f.head, Target.HEAD, 'its top above the bar, the name inside')
	expectEq(f.level, plate.unitFrame.Health.level + 3, 'above the bar')
	expect(f.shown and f.state == true and f.pulsing, 'shown, pulsing')
	expectEq(f.role, 'target', 'the target\'s dress')
	-- the game draws the plate itself (ElvUI has not taken it over): around the game's plate as a whole
	local game = Plate('target', nil, false)
	HK_PLATES.target = game
	Target.Update()
	expectEq(f.kind .. '/' .. tostring(f.parent == game) .. '/' .. tostring(f.allPoints == game), 'game/true/true', 'on the game\'s own nameplate')
	expectEq(f.head, 0, 'no room for a name above it')
	-- put away
	HK_UNITS.target = nil
	Target.Update()
	expect(not f.shown and f.state == nil, 'no target: put away')
	expectEq(f.why, 'no target', 'and why')
	HK_UNITS.target = 'MAGE'
	HK_PLATES.target = plate
	UnitCanAttack = function() return false end
	Target.Update()
	expect(not f.shown and f.why == 'not an enemy', 'a friend: no ring')
	UnitCanAttack = function() return HK_Secret('attack') end
	Target.Update()
	expect(f.shown, 'an answer the client hides counts as an enemy (being seen is the point)')
	UnitCanAttack = nil
	HK_PLATES.target = HK_Forbid(Plate('target'))
	Target.Update()
	expect(not f.shown and f.why == 'forbidden', 'a plate the client keeps from addons: put away')
	HK_PLATES.target = plate
	HK_ElvData.current = 'HARDKORHUI'
	Target.Update()
	expect(not f.shown and f.why == 'the highlight is off', 'another ElvUI profile: off')
	HK_ElvData.current = NAME
	Theme:DB().targetFocus = false
	Target.Update()
	expect(not f.shown, 'switched off: off')
	Reset()
end)

test('3c the focus: a thinner ring in its own colour with the diamond; the target that is the focus too has the target\'s ring alone', function()
	Reset()
	HK_UNITS.focus = 'PRIEST'
	HK_PLATES.target, HK_PLATES.focus = Plate('target'), Plate('focus')
	local target, focus = Target.Update()
	expect(target and focus, 'both rings')
	local f = Target.plates.focus
	expectEq(f.role .. '/' .. f.px .. '/' .. tostring(f.marker), 'focus/2/DIAMOND', 'the focus\' dress: 2 px, the diamond')
	expectEq(f.color, Theme.FOCUS_COLORS.usual, 'cyan')
	expect(not f.pulsing, 'the focus does not pulse')
	expectEq(#f.rows, 5, 'the diamond\'s five rows')
	HK_PLATES.focus = HK_PLATES.target
	target, focus = Target.Update()
	expect(target and not focus, 'one plate, one ring: the target\'s')
	expectEq(f.why, 'the focus is the target', 'and why')
	Reset()
end)

test('3c the six glows and the three arrows: the ring, the glow and the arrow in the chosen colour; chevron and arrowhead are BANZAI\'s textures, the block arrow rows', function()
	Reset()
	HK_PLATES.target = Plate('target')
	Target.Update()
	local f = Target.plates.target
	for _, key in ipairs(Theme.TARGET_GLOW_ORDER) do
		Theme:DB().targetGlow = key
		Target.Update()
		local c = Theme.TARGET_GLOWS[key].color
		expectEq(table.concat(f.edges[1].color, ',', 1, 3), table.concat(c, ',', 1, 3), key .. ': the ring')
		expectEq(table.concat(f.halo[1].color, ',', 1, 3), table.concat(c, ',', 1, 3), key .. ': the glow')
		expectEq(f.halo[1].color[4], Target.LOOK.target.halo, key .. ': the glow fainter')
		expectEq(table.concat(f.outline[1].color, ',', 1, 3), '0,0,0', key .. ': the dark line')
		expectEq(table.concat(f.arrow.color, ',', 1, 3), table.concat(c, ',', 1, 3), key .. ': the arrow')
	end
	Theme:DB().targetGlow = 'RED'
	Target.Update()
	expectEq(f.arrow.path, Theme.MEDIA .. 'BanzaiTarget\\Chevron', 'the chevron (default)')
	expect(f.arrow.shown and f.arrowStyle == 'CHEVRON', 'shown')
	Theme:DB().targetArrowStyle = 'ARROWHEAD'
	Target.Update()
	expectEq(f.arrow.path, Theme.MEDIA .. 'BanzaiTarget\\Arrowhead', 'the arrowhead')
	Theme:DB().targetArrowStyle = 'CLASSIC'
	Target.Update()
	expect(not f.arrow.shown and f.arrowStyle == 'CLASSIC', 'the block arrow: no texture ...')
	expectEq(#f.rows, 8, '... its eight rows')
	expect(f.rows[8].shown and f.rowsBack[8].shown, 'each with its dark row')
	Theme:DB().targetArrowStyle = 'CHEVRON'
	HK_REFUSED_TEXTURES = { [Theme.MEDIA .. 'BanzaiTarget\\Chevron'] = true }
	Target.Update()
	expect(not f.arrow.shown and f.arrowStyle == 'CLASSIC' and f.rows[1].shown, 'a file the client refuses: the block arrow instead')
	HK_REFUSED_TEXTURES = nil
	Theme:DB().targetArrow = false
	Target.Update()
	expect(f.marker == nil and not f.arrow.shown and not f.rows[1].shown, 'arrow off: no marker')
	Reset()
end)

test('3c the target\'s size: the game\'s nameplateSelectedScale set out of combat only (owed in combat), what it was kept and given back', function()
	Reset()
	Theme:Root().targetScaleKept = nil
	HK_CVARS.nameplateSelectedScale = '1.2'
	HK_CVAR_SETS = {}
	HK_IN_COMBAT = true
	expectEq(Target.ApplyScale(), 'COMBAT', 'in combat: not now')
	expectEq(#HK_CVAR_SETS, 0, 'no game setting written in combat')
	expect(Target.Owed('target:scale'), 'owed until combat ends')
	HK_IN_COMBAT = false
	HK_Fire('PLAYER_REGEN_ENABLED')
	expectEq(HK_CVARS.nameplateSelectedScale, '1.5', 'the end of combat: 150 %')
	expectEq(Theme:Root().targetScaleKept, 1.2, 'what it was kept')
	Theme:DB().targetScale = 1.75
	expectEq(Target.ApplyScale(), 'SET', 'a new size')
	expectEq(HK_CVARS.nameplateSelectedScale, '1.75', 'at once out of combat')
	expectEq(Theme:Root().targetScaleKept, 1.2, 'the first value stays the one to give back')
	HK_CVAR_SETS = {}
	expectEq(Target.ApplyScale(), 'SET', 'the same again')
	expectEq(#HK_CVAR_SETS, 0, 'nothing written twice')
	Theme:DB().targetFocus = false
	HK_IN_COMBAT = true
	expectEq(Target.ApplyScale(), 'COMBAT', 'switched off in combat: owed as well')
	expectEq(HK_CVARS.nameplateSelectedScale, '1.75', 'nothing given back in combat')
	HK_IN_COMBAT = false
	Target.RunOwed()
	expectEq(HK_CVARS.nameplateSelectedScale, '1.2', 'given back')
	expectEq(Theme:Root().targetScaleKept, nil, 'nothing kept any more')
	expectEq(Target.ApplyScale(), 'NONE', 'off and nothing kept: nothing to do')
	Theme:DB().targetFocus = true
	Target.ApplyScale()
	HK_ElvData.current = 'HARDKORHUI'
	expectEq(Target.ApplyScale(), 'GIVEN_BACK', 'another ElvUI profile (Restore Pre-Banzai): given back')
	expectEq(HK_CVARS.nameplateSelectedScale, '1.2', 'the game\'s value again')
	Reset()
end)

test('3c the other enemy plates at 55 % while there is a target (ElvUI\'s plate frames, alpha only - in combat too); the target and the focus whole; a hidden answer handed on', function()
	Reset()
	HK_UNITS.focus = 'PRIEST'
	local t, fo, o1, o2, friend = Plate('target'), Plate('focus'), Plate('nameplate3', 'ENEMY_NPC'), Plate('nameplate4'), Plate('nameplate5', 'FRIENDLY_PLAYER')
	HK_PLATES.target, HK_PLATES.focus = t, fo
	HK_PLATE_LIST = { t, fo, o1, o2, friend }
	HK_IN_COMBAT = true
	expectEq(Target.Fade(), 2, 'two plates faded (in combat: only an alpha)')
	expectEq(t.unitFrame.alpha .. '/' .. fo.unitFrame.alpha, '1/1', 'the target and the focus whole')
	expectEq(o1.unitFrame.alpha .. '/' .. o2.unitFrame.alpha, '0.55/0.55', 'every other enemy plate at 55 %')
	expectEq(friend.unitFrame.alpha, nil, 'a friendly plate untouched')
	expectEq(t.alpha, nil, 'the game\'s plate itself untouched')
	HK_IN_COMBAT = false
	Theme:DB().nonTargetAlpha = 0.3
	Target.Fade()
	expectEq(o1.unitFrame.alpha, 0.3, 'the chosen opacity')
	UnitIsUnit = function(a, b) if a == 'nameplate4' and b == 'target' then return HK_Secret('same') end return a == b end
	Target.Fade()
	expectEq(o2.unitFrame.alpha, 'from-secret', 'the client\'s hidden answer handed to the plate as it came')
	UnitIsUnit = function(a, b) return a == b end
	HK_PLATE_LIST = { t, fo, o1 }
	Target.Fade()
	expectEq(o2.unitFrame.alpha, 1, 'a plate gone from the list is given 1')
	HK_UNITS.target = nil
	expectEq(Target.Fade(), 0, 'no target: nothing faded')
	expectEq(o1.unitFrame.alpha, 1, 'every plate whole again')
	HK_UNITS.target = 'MAGE'
	Theme:DB().nonTargetAlpha = 1
	expectEq(Target.Fade(), 0, '100 %: none fade')
	Theme:DB().nonTargetAlpha = 0.55
	Target.Fade()
	Theme:DB().targetFocus = false
	Target.Fade()
	expectEq(o1.unitFrame.alpha, 1, 'switched off: whole')
	Reset()
end)

test('3c the arena rings: BANZAI\'s own layer (never a child of the protected arena frame), anchored only out of combat (owed in combat), only alpha and visibility in combat', function()
	Reset()
	local hooks = #HK_HOOKS
	local arena = HK_NewFrame('Button', 'ElvUF_Arena1', UIParent)
	arena.level = 10
	HK_UNITS.arena1 = 'MAGE'
	UnitIsUnit = function(a, b) return (a == 'arena1' and b == 'target') or a == b end
	HK_IN_COMBAT = true
	local targets = Target.UpdateArena()
	expectEq(targets, 0, 'in combat a frame BANZAI does not stand on yet gets nothing ...')
	expectEq(Target.arena[1], nil, '... no ring made or anchored')
	expect(Target.Owed('target:arena'), '... owed until combat ends')
	HK_IN_COMBAT = false
	Target.RunOwed()
	local holder = Target.arena[1]
	expect(holder, 'stood at the end of combat')
	local ring = holder.target
	expectEq(ring.parent, Target.Layer(), 'a child of BANZAI\'s own layer')
	expectEq(ring.allPoints, arena, 'laid around the arena frame')
	expectEq(ring.level, 15, 'above it')
	expect(ring.shown and ring.state == true, 'the targeted arena enemy\'s ring')
	expect(not holder.focus.shown, 'not the focus')
	for _, f in ipairs(HK_Descendants(arena)) do expect(not f.banzaiDecoration, 'nothing of BANZAI\'s inside the arena frame') end
	-- in combat: only visibility and alpha
	HK_IN_COMBAT = true
	local changes = ring.parentChanges
	ring.allPoints = 'unchanged'
	UnitIsUnit = function(a, b) if a == 'arena1' and b == 'target' then return HK_Secret('arena') end return a == b end
	Target.UpdateArena()
	expectEq(ring.allPoints, 'unchanged', 'not anchored again in combat')
	expectEq(ring.parentChanges, changes, 'never re-parented in combat')
	expectEq(ring.alpha .. '/' .. tostring(ring.state), 'from-secret/hidden', 'a hidden answer: shown and faded by the client itself')
	UnitIsUnit = function(a, b) return a == b end
	Target.UpdateArena()
	expect(not ring.shown, 'no longer the target: hidden (in combat too)')
	HK_IN_COMBAT = false
	Theme:DB().arenaHighlight = false
	UnitIsUnit = function(a, b) return (a == 'arena1' and b == 'target') or a == b end
	Target.UpdateArena()
	expect(not ring.shown, 'arena rings switched off')
	expectEq(#HK_HOOKS, hooks, 'nothing hooked')
	_G.ElvUF_Arena1 = nil
	Reset()
end)

test('3c the enemy nameplates at Apply BANZAI: switched on out of combat only, kept off when not wanted, said when the client does not say', function()
	Reset()
	HK_CVARS.nameplateShowEnemies = '1'
	expectEq(Target.EnsureEnemyPlates(), 'ON', 'on already')
	HK_CVARS.nameplateShowEnemies = '0'
	HK_IN_COMBAT = true
	expectEq(Target.EnsureEnemyPlates(), 'COMBAT', 'in combat: never a game setting')
	expectEq(HK_CVARS.nameplateShowEnemies, '0', 'unchanged')
	HK_IN_COMBAT = false
	Theme:DB().enemyPlates = false
	expectEq(Target.EnsureEnemyPlates(), 'KEPT', 'not wanted: left off')
	Theme:DB().enemyPlates = true
	expectEq(Target.EnsureEnemyPlates(), 'TURNED_ON', 'switched on')
	expectEq(HK_CVARS.nameplateShowEnemies, '1', 'the game\'s setting')
	HK_CVARS.nameplateShowEnemies = nil
	expectEq(Target.EnsureEnemyPlates(), 'UNKNOWN', 'the client does not say')
	HK_CVARS.nameplateShowEnemies = '0'
	Target.platesWarned = nil
	HK_PRINTS = {}
	expect(Target.CheckPlates(), 'an enemy targeted with the plates off: one line')
	expect(not Target.CheckPlates(), 'once a session')
	expect(HK_FindString(HK_PRINTS, 'Enemy nameplates are off'), 'said')
	HK_CVARS.nameplateShowEnemies = '1'
	Reset()
end)

test('3c /banzai target: on / off, scale, alpha, glow, arrow, arrowstyle, plates, height, arena, test; anything else the help', function()
	Reset()
	local lines = Target.Command('')
	expectEq(lines[#lines], Target.HELP, 'the lines and the help')
	Target.Command('scale 120')
	expectEq(Theme:DB().targetScale, 1.2, 'scale 120')
	Target.Command('scale 500%')
	expectEq(Theme:DB().targetScale, 2, 'brought into its range')
	Target.Command('alpha 40')
	expectEq(Theme:DB().nonTargetAlpha, 0.4, 'alpha 40')
	Target.Command('glow LIME')
	expectEq(Theme:DB().targetGlow, 'LIME', 'glow lime')
	Target.Command('arrowstyle arrowhead')
	expectEq(Theme:DB().targetArrowStyle, 'ARROWHEAD', 'arrowstyle arrowhead')
	Target.Command('arrow off')
	expectEq(Theme:DB().targetArrow, false, 'arrow off')
	Target.Command('plates off')
	expectEq(Theme:DB().enemyPlates, false, 'plates off')
	Target.Command('arena off')
	expectEq(Theme:DB().arenaHighlight, false, 'arena off')
	local _, chosen = Target.Command('height 18.4')
	expectEq(Theme:DB().plateHeight .. '/' .. tostring(chosen), '18/plateHeight', 'height 18 (whole), said to BushidoPrivateRestore')
	Target.Command('off')
	expectEq(Theme:DB().targetFocus, false, 'off')
	expectEq(Target.Command('glow purple')[1], Target.HELP, 'an unknown colour: the help')
	expectEq(Target.Command('arrow maybe')[1], Target.HELP, 'a switch without on / off: the help')
	expectEq(Target.Command('dance')[1], Target.HELP, 'an unknown word: the help')
	Target.Command('on')
	HK_PLATES.target = Plate('target')
	local test = Target.TestLines()
	expect(HK_FindString(test, 'Ring: on ElvUI\'s plate'), 'test: where the ring stands')
	expect(HK_FindString(test, 'nameplateSelectedScale'), 'test: the target\'s size')
	Reset()
end)

test('3c the look: TargetPlate.lua\'s events (the focus, the arena enemies, the end of combat) move the ring one frame later; no hook of ElvUI or the game', function()
	Reset()
	local hooks = #HK_HOOKS
	local events = {}
	for _, e in ipairs(TargetPlate.EVENTS) do events[e] = true end
	expect(events.PLAYER_TARGET_CHANGED and events.PLAYER_FOCUS_CHANGED and events.ARENA_OPPONENT_UPDATE and events.PLAYER_REGEN_ENABLED and events.NAME_PLATE_UNIT_ADDED, 'the events')
	HK_PLATES.target = Plate('target')
	local looks = Target.looks
	HK_Fire('PLAYER_TARGET_CHANGED')
	HK_RunTimers()
	expect(Target.looks > looks, 'a look one frame later')
	expect(Target.plates.target.shown, 'the ring follows')
	HK_UNITS.focus = 'PRIEST'
	HK_PLATES.focus = Plate('focus')
	HK_Fire('PLAYER_FOCUS_CHANGED')
	HK_RunTimers()
	expect(Target.plates.focus.shown, 'the focus\' ring follows its event')
	expectEq(#HK_HOOKS, hooks, 'nothing hooked')
	Reset()
	Target.Update()
end)
