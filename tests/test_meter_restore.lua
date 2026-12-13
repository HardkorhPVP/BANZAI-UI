-- 1.6.0-dev (part 3c): the BushidoPrivateRestore half of TARGET VISIBILITY and the meters - BANZAI Weave's Details rows
-- (six rows a window at any scale, the class / spec icons, the rows as they were kept and given back, WoW Forever: as
-- BANZAI Current), the nameplates' height in the BANZAI ElvUI profile's layer (12 = the layer exactly as before), the
-- enemy nameplates at Apply BANZAI, /banzai target and /banzai meter, /banzai status and the options. Banzai Art is
-- stubbed (its own suites: test_target.lua, test_meter.lua). Run on Retail and on WoW Forever.
HK_LOADED.BushidoPrivateCompat = true
local ns = HK_NS
local T, R, P = ns.Transform, ns.Restore, ns.Payloads
local E = ElvUI[1]
local FOREVER = HK_FLAVOR == 'forever'
local NAME = 'JiberishUI - Bushido Private'
for key in pairs(P.detailsProfile) do Details.default_profile[key] = true end

-- Banzai Art, stubbed: its settings, the target visibility's and the meters' entry points
local settings = { detailsStyle = 'CURRENT', plateHeight = 12, panelBackground = 'GLASS', smoothBars = true }
local calls = { target = {}, meter = {}, looks = 0, chosen = {} }
HK_PLATES_STATE = 'TURNED_ON'
BanzaiCompat = {
	Get = function(_, key) return settings[key] end,
	Set = function(_, key, value) settings[key] = value return true end,
	GetTheme = function() return 'VIBRANT' end,
	PanelStyle = function() return 'BANZAI', settings.panelBackground, 1 end,
	Theme = { DB = function() return settings end, TARGET_GLOWS = { RED = { label = 'Red' }, LIME = { label = 'BANZAI lime' } }, TARGET_GLOW_ORDER = { 'RED', 'LIME' },
		TARGET_ARROWS = { CHEVRON = { label = 'Chevron' } }, TARGET_ARROW_ORDER = { 'CHEVRON' } },
	Target = {
		Supported = function() return true end, -- 1.6.0 (part 3e): Retail and WoW Forever
		Command = function(rest)
			calls.target[#calls.target + 1] = rest
			local h = string.match(rest, '^height%s+(%d+)')
			if h then settings.plateHeight = tonumber(h) return { 'target: height' }, 'plateHeight' end
			return { 'target: ' .. rest }
		end,
		Choose = function(key, value) settings[key] = value calls.chosen[#calls.chosen + 1] = key return true, value end,
		EnsureEnemyPlates = function() return HK_PLATES_STATE end,
		PLATE_STATES = { ON = 'plates on', TURNED_ON = 'Enemy nameplates were off: turned on', KEPT = 'left off', REFUSED = 'refused', COMBAT = 'combat', UNKNOWN = 'unknown' },
		Lines = function() return { 'Target visibility: ON' } end,
	},
	Meter = {
		Look = function() calls.looks = calls.looks + 1 end,
		Command = function(rest) calls.meter[#calls.meter + 1] = rest return { 'meter: ' .. rest } end,
		Choose = function(key, value) settings[key] = value return true end,
		Lines = function() return { 'Meter: Details (its windows 1 and 2)' } end,
	},
}

local function Find(group, key)
	if type(group) ~= 'table' or type(group.args) ~= 'table' then return nil end
	if group.args[key] then return group.args[key] end
	for _, child in pairs(group.args) do
		local hit = Find(child, key)
		if hit then return hit end
	end
end

test('3c BANZAI Weave: a third meter style beside Current and Compact; every other word is Current', function()
	expectEq(table.concat(T.DETAILS_STYLES, ','), 'CURRENT,COMPACT,WEAVE', 'three styles')
	expectEq(T.DetailsStyle('WEAVE') .. '/' .. T.DetailsStyle('COMPACT') .. '/' .. T.DetailsStyle('weave') .. '/' .. T.DetailsStyle(nil), 'WEAVE/COMPACT/CURRENT/CURRENT', 'routing')
end)

test('3c BANZAI Weave rows: exactly six rows a window at its own scale, the unit-frame bar (Banzai, class colours, the dark empty tone), spec / class icons, the text clear of the ends', function()
	local W = T.DETAILS_WEAVE
	expectEq(W.rows .. '/' .. W.gap .. '/' .. W.slack .. '/' .. W.font .. '/' .. W.pad, '6/2/2/12/5', 'the EllesmereUI edition\'s numbers')
	for _, scale in ipairs({ 0.75, 1, 0.6 }) do
		local height, f = T.DETAILS_LAYOUT_FILL.height / scale, 1 / scale
		local row, gap = T.MeterRows(height, f)
		expectNear(W.rows * (row + gap) + W.slack * f, height, 'six rows fill a window at scale ' .. scale)
		expectNear(gap, W.gap * f, 'the gap in the window\'s units')
	end
	expectEq(T.MeterRows(5, 1), 1, 'never below one unit')
	local row = T.DetailsWeaveRow({ backdrop = { enabled = true, size = 2 }, space = { between = 12, other = 1 } }, 128 / 0.75, 1 / 0.75, T.DETAILS_STYLE.ink)
	expectNear(row.height, T.MeterRows(128 / 0.75, 1 / 0.75), 'the row height')
	expectEq(row.texture .. '/' .. row.texture_background .. '/' .. tostring(row.texture_class_colors), T.SMOOTH_TEXTURE .. '/' .. T.SMOOTH_TEXTURE .. '/true', 'BANZAI Smooth in the class colour')
	expectEq(table.concat(row.fixed_texture_background_color, ','), table.concat(T.DETAILS_WEAVE_EMPTY, ',') .. ',1', 'on the unit frames\' empty tone')
	expectEq(tostring(row.no_icon) .. '/' .. tostring(row.start_after_icon) .. '/' .. tostring(row.use_spec_icons), 'false/true/true', 'the icon at the start, the spec\'s where Details knows it')
	expectEq(row.icon_file .. '|' .. row.spec_file, T.DETAILS_WEAVE_ICONS.class .. '|' .. T.DETAILS_WEAVE_ICONS.spec, 'Details\' own class and spec sheets')
	expectNear(row.font_size, 16, '12 UI units at the window\'s 0.75')
	expectNear(row.texts[1].anchor.x, 5 / 0.75, 'the name 5 clear of the bar\'s start')
	expectNear(row.texts[4].anchor.x, -5 / 0.75, 'the value 5 clear of its end')
	expectEq(row.textR_bracket .. '/' .. row.textR_separator .. '/' .. tostring(row.textL_show_number), '(/NONE/true', 'rank, total (per second)')
	expectEq(table.concat(row.fixed_text_color, ','), table.concat(T.DETAILS_STYLE.ink, ',', 1, 3) .. ',1', 'the ink for the panel')
	expectEq(tostring(row.backdrop.enabled) .. '/' .. row.backdrop.size, 'false/2', 'no backdrop (its other settings kept)')
	expectEq(row.space.other, 1, 'the spacing\'s other settings kept')
	expect(T.DetailsWeaveHolds(row, 128 / 0.75, 1 / 0.75), 'recognised as BANZAI Weave\'s')
	row.texture = 'Details Flat'
	expect(not T.DetailsWeaveHolds(row, 128 / 0.75, 1 / 0.75), 'a skin that wrote its own rows: not held')
end)

test('3c the meter style on the live windows: Weave through Details\' SetBarSettings (texture, colours, icons) and its spec icon switch; the rows before it kept once and given back', function()
	Details.current = NAME
	Details.profiles[NAME] = { instances = { { window_scale = 0.75, row_info = { height = 5, texture = 'Old', space = { between = 12 } } }, { window_scale = 0.75, row_info = { height = 5, texture = 'Old' } } } }
	local w1 = HK_DetailsWindow
	w1.row_info = { height = 5, texture = 'OldLive', texture_class_colors = true, space = { between = 12 }, no_icon = true, fixed_text_color = { 1, 1, 1, 1 } }
	HK_IN_COMBAT = true
	expectEq(R:SetDetailsStyle('WEAVE'), 'waiting (combat)', 'in combat: after it')
	HK_IN_COMBAT = false
	local looks = calls.looks
	local result = R:ApplyDetailsStyle()
	-- (1.6.0 part 3e: BANZAI Weave on WoW Forever too)
	expectEq(result, 'WEAVE meter rows on 2 windows', 'both windows')
	local scale = w1.window_scale
	expectNear(w1.row_info.height, T.MeterRows(T.DETAILS_LAYOUT.height / scale, 1 / scale), 'six rows in the window')
	expectEq(w1.barSettings.texture .. '/' .. tostring(w1.barSettings.class) .. '/' .. w1.barSettings.icon, T.SMOOTH_TEXTURE .. '/true/' .. T.DETAILS_WEAVE_ICONS.class, 'Details\' own bar call: texture, class colours, icons')
	expectEq(tostring(w1.specIcons.on) .. '/' .. w1.specIcons.file, 'true/' .. T.DETAILS_WEAVE_ICONS.spec, 'Details\' spec icon switch')
	expectEq(Details.profiles[NAME].instances[2].row_info.texture, T.SMOOTH_TEXTURE, 'the BANZAI Details profile too')
	local kept = BushidoPrivateRestoreDB.detailsRowsKept
	expectEq(kept[1].values.texture, 'OldLive', 'the live rows before Weave kept')
	expectEq(BushidoPrivateRestoreDB.detailsStyleApplied, 'WEAVE', 'recorded')
	expect(calls.looks > looks, 'Banzai Art\'s part follows (the strands, the neutral rows, the skin\'s art)')
	R:SetDetailsStyle('WEAVE')
	expectEq(BushidoPrivateRestoreDB.detailsRowsKept[1].values.texture, 'OldLive', 'asked again: what was kept stays (never Weave\'s own rows)')
	expect(R:DetailsWeaveHeld(), 'held')
	local saved = BushidoPrivateRestoreDB.detailsRowsKept
	BushidoPrivateRestoreDB.detailsRowsKept = nil
	R:SetDetailsStyle('WEAVE')
	expectEq(next(BushidoPrivateRestoreDB.detailsRowsKept or {}), nil, 'rows that are Weave\'s already are never kept as the ones to give back')
	BushidoPrivateRestoreDB.detailsRowsKept = saved
	R:SetDetailsStyle('CURRENT')
	expectEq(w1.row_info.texture, 'OldLive', 'given back')
	expectEq(w1.barSettings.texture, 'OldLive', 'and drawn by Details again')
	expectEq(w1.row_info.height, T.DETAILS_STYLE.rowHeight, 'the Current rows over it')
	expectEq(w1.row_info.use_spec_icons, nil, 'a key Weave wrote that was not there before goes')
	expectEq(BushidoPrivateRestoreDB.detailsRowsKept, nil, 'nothing kept any more')
	R:SetDetailsStyle('COMPACT')
	expectEq(w1.barSettings.texture, nil, 'Compact from Current: the 1.3.0 call (no texture)')
	R:SetDetailsStyle('CURRENT')
	settings.detailsStyle = 'CURRENT'
end)

test('3c the nameplates\' height: the BANZAI profile\'s health bars and Eltruism around them (12 = exactly the layer before), at once out of combat, after it otherwise', function()
	expectEq(T.PlateHeight(50) .. '/' .. T.PlateHeight(5) .. '/' .. T.PlateHeight('x') .. '/' .. T.PlateHeight(17.6), '40/12/12/18', 'the range')
	local p = { ElvUI_EltreumUI = { nameplates = { nameplateOptions = {} } } }
	expectEq(T.ApplyPlateHeight(p, 18), 18, 'written')
	for _, unit in ipairs(T.NAMEPLATE_UNITS) do expectEq(p.nameplates.units[unit].health.height, 18, unit) end
	local o = p.ElvUI_EltreumUI.nameplates.nameplateOptions
	expectEq(o.incombatHeight .. '/' .. o.outofcombatHeight, '19/17', 'Eltruism: one more in combat, one less out of it')
	T.ApplyPlateHeight(p, 12)
	expectEq(o.incombatHeight .. '/' .. o.outofcombatHeight, T.NAMEPLATES.inCombat .. '/' .. T.NAMEPLATES.outOfCombat, '12: what T.ApplyNameplates always wrote')
	settings.plateHeight = 12
	expectEq(R:LayerOptions().plateHeight, nil, '12: not part of the layer\'s options (the signature as before)')
	settings.plateHeight = 20
	expectEq(R:LayerOptions().plateHeight, 20, 'another height: in the layer (1.6.0 part 3e: on WoW Forever too)')
	settings.plateHeight = 12
	expectEq(R:ApplyPlateHeight(), 'kept (no BANZAI ElvUI profile yet: Apply BANZAI writes it)', 'no BANZAI profile: nothing to write')
	HK_PRINTS = {}
	-- (WoW Forever: the required components are test_forever_restore's; here every one answers)
	local preflight = ns.Restore.Preflight
	if FOREVER then ns.Restore.Preflight = function() return { items = {} } end end
	ns.Restore:Apply('manual')
	ns.Restore.Preflight = preflight
	expect(HK_FindString(HK_PRINTS, 'Enemy nameplates were off: turned on'), 'Apply BANZAI: the enemy nameplates\' line')
	local profile = ElvDB.profiles[NAME]
	expectEq(profile.nameplates.units.ENEMY_PLAYER.health.height, 12, 'the BANZAI profile at 12')
	local configured = 0
	local NP = { ConfigureAll = function() configured = configured + 1 end }
	local getModule = E.GetModule
	E.GetModule = function(self, name, silent) if name == 'NamePlates' then return NP end return getModule(self, name, silent) end
	settings.plateHeight = 22
	expectEq(R:ApplyPlateHeight(), 'applied now', 'out of combat: at once')
	expectEq(profile.nameplates.units.ENEMY_NPC.health.height .. '/' .. profile.ElvUI_EltreumUI.nameplates.nameplateOptions.incombatHeight, '22/23', 'written into the profile')
	expectEq(configured, 1, 'ElvUI\'s nameplates laid out again')
	settings.plateHeight = 14
	HK_IN_COMBAT = true
	expectEq(R:ApplyPlateHeight(), 'written - ElvUI\'s nameplates follow when combat ends', 'in combat: written, not laid out')
	expectEq(configured, 1, 'nothing of ElvUI\'s laid out in combat')
	HK_IN_COMBAT = false
	HK_Fire('PLAYER_REGEN_ENABLED')
	expectEq(configured, 2, 'laid out when combat ends')
	expectEq(profile.nameplates.units.PLAYER.health.height, 14, 'the new height')
	settings.plateHeight = 12
	R:ApplyPlateHeight()
	E.GetModule = getModule
end)

test('3c /banzai target and /banzai meter: Banzai Art\'s commands (the height into the profile at once); both in /banzai status and the help line', function()
	HK_PRINTS = {}
	SlashCmdList.BANZAI('target glow lime')
	expectEq(calls.target[#calls.target], 'glow lime', 'the rest of the line to Banzai Art')
	expect(HK_FindString(HK_PRINTS, 'target: glow lime'), 'its lines printed')
	SlashCmdList.BANZAI('target height 20')
	expect(HK_FindString(HK_PRINTS, 'nameplate height: '), 'the height: the profile written at once')
	SlashCmdList.BANZAI('meter reset')
	expectEq(calls.meter[#calls.meter], 'reset', '/banzai meter reset')
	SlashCmdList.BANZAI('status')
	expect(HK_FindString(HK_PRINTS, 'target ... | meter ...'), 'the help line names both')
	local lines = R:ResourceLines()
	expect(HK_FindString(lines, 'Target visibility: ON') and HK_FindString(lines, 'Meter: Details'), '/banzai status: the target visibility and the meters')
	settings.plateHeight = 12
	R:ApplyPlateHeight()
	local target = BanzaiCompat.Target
	BanzaiCompat.Target = nil
	expectEq(R:TargetCommand('on')[1], 'Banzai Art is not loaded: no target visibility.', 'without Banzai Art: said')
	BanzaiCompat.Target = target
end)

test('3c the options: APPEARANCE > TARGET VISIBILITY (nine choices, the test, the state), LAYOUT > DETAILS (Weave, the reset, windows 3 and up)', function()
	local page = ns.Options:Build()
	local section = Find(page.args.appearance, 'targetVisibility')
	expect(section, 'the TARGET VISIBILITY section')
	for _, key in ipairs({ 'targetFocus', 'targetScale', 'nonTargetAlpha', 'targetGlow', 'targetArrow', 'targetArrowStyle', 'arenaHighlight', 'enemyPlates', 'plateHeight', 'test', 'status', 'forever' }) do
		expect(section.args[key], 'TARGET VISIBILITY: ' .. key)
	end
	expectEq(section.args.targetScale.min .. '..' .. section.args.targetScale.max, '1..2', 'the target 100 - 200 %')
	expectEq(section.args.nonTargetAlpha.min .. '..' .. section.args.nonTargetAlpha.max, '0.2..1', 'the others 20 - 100 %')
	expectEq(section.args.plateHeight.min .. '..' .. section.args.plateHeight.max, '12..40', 'the height 12 - 40')
	expectEq(section.args.forever.hidden(), not FOREVER, 'the Forever note on WoW Forever only')
	section.args.targetGlow.set(nil, 'LIME')
	expectEq(calls.chosen[#calls.chosen], 'targetGlow', 'through Banzai Art\'s Choose')
	section.args.plateHeight.set(nil, 12)
	expectEq(calls.chosen[#calls.chosen], 'plateHeight', 'the height too (then the profile)')
	local style = Find(page.args.layout, 'detailsStyle')
	expectEq(table.concat(style.sorting, ','), 'CURRENT,COMPACT,WEAVE', 'Meter style: + Banzai Weave')
	expectEq(style.values.WEAVE, 'Banzai Weave', 'named')
	expect(Find(page.args.layout, 'meterAutoReset') and Find(page.args.layout, 'meterExtraWindows') and Find(page.args.layout, 'meterReset'), 'the reset, windows 3 and up, reset now')
	Find(page.args.layout, 'meterExtraWindows').set(nil, true)
	expectEq(settings.meterExtraWindows, true, 'through Banzai Art\'s Meter.Choose')
	settings.meterExtraWindows = nil
end)
