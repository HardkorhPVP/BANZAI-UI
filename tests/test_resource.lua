-- 1.6.0-dev (part 3a): THE CLASS RESOURCE BAR and the PLAYER BARS on ElvUI (Banzai Art Resource.lua, PlayerBars.lua) -
-- the EllesmereUI edition 1.1.2's rules for all 40 specialisations, the art each one draws, ElvUI's own class bar off
-- while BANZAI's is drawn and given back the way ElvUI's own setting has it, the scale's bounds, the class switches,
-- out of combat hidden, the mover, /banzai resource and /banzai frame, and secret values handed on unread.
-- Run on Retail and on WoW Forever (where the bar is not yet: ElvUI's class bar stays).
local ns = HK_NS
local Theme, Resource, PlayerBars, Compat, Art = ns.Theme, ns.Resource, ns.PlayerBars, ns.Compat, ns.ResourceArt
local E = ElvUI[1]
local FOREVER = HK_FLAVOR == 'forever'
local NAME = 'JiberishUI - Bushido Private'
HK_ElvData.current = NAME

-- a secure post-hook that really runs (the stock stand-in only records it)
function hooksecurefunc(a, b, c)
	HK_HOOKS[#HK_HOOKS + 1] = { a, b, c }
	local orig = a[b]
	a[b] = function(...) local r = { orig(...) } c(...) return unpack(r) end
end

-- the game's resource data, as the tests set it
HK_RES = { power = {}, max = {}, raw = {}, primary = 40, primaryMax = 100, stagger = 0, healthMax = 1000, runes = {}, auras = {}, fragments = 0, regen = nil }
function UnitPower(unit, kind, raw)
	if kind == nil then return HK_RES.primary end
	if raw then return HK_RES.raw[kind] end
	return HK_RES.power[kind]
end
function UnitPowerMax(unit, kind)
	if kind == nil then return HK_RES.primaryMax end
	return HK_RES.max[kind]
end
function UnitStagger() return HK_RES.stagger end
function UnitHealthMax() return HK_RES.healthMax end
function GetRuneCooldown(i) local r = HK_RES.runes[i] if r then return r[1], r[2], r[3] end return 0, 10, true end
function GetPowerRegenForPowerType() return HK_RES.regen end
C_UnitAuras = { GetPlayerAuraBySpellID = function(id) return HK_RES.auras[id] end }
C_Spell.GetSpellCastCount = function() return HK_RES.fragments end

-- ElvUI: its movers and its class bar rule (UF:Configure_ClassBar: ClassPower / Runes / Stagger on or off by USE_CLASSBAR)
HK_MOVERS = { created = {}, toggles = {}, reset = {} }
function E:CreateMover(parent, name, text, overlay, snap, postdrag, types) HK_MOVERS.created[#HK_MOVERS.created + 1] = { parent = parent, name = name, text = text, types = types } end
function E:EnableMover(name) HK_MOVERS.toggles[#HK_MOVERS.toggles + 1] = 'on:' .. name end
function E:DisableMover(name) HK_MOVERS.toggles[#HK_MOVERS.toggles + 1] = 'off:' .. name end
function E:ResetMovers(arg) HK_MOVERS.reset[#HK_MOVERS.reset + 1] = arg end
HK_CLASSBAR_CALLS = 0
function HK_UF:Configure_ClassBar(frame)
	HK_CLASSBAR_CALLS = HK_CLASSBAR_CALLS + 1
	frame.classPower = frame.USE_CLASSBAR and true or false -- ElvUI's ClassPower / Runes / Stagger elements
end
-- ElvUI's Player update (Player.lua): its own setting decides, then its class bar rule runs
function HK_UF:Update_PlayerFrame(frame)
	frame.USE_CLASSBAR = frame.db.classbar.enable and frame.CAN_HAVE_CLASSBAR
	self:Configure_ClassBar(frame)
end
local player = HK_NewFrame('Frame', 'ElvUF_Player', UIParent)
player.db = { classbar = { enable = true } }
player.CAN_HAVE_CLASSBAR = true
player.Health = HK_NewFrame('StatusBar', 'ElvUF_PlayerHealth', player)
player.Health.PostUpdateColor = function(self) self.elvColored = (self.elvColored or 0) + 1 end
player.Health.ForceUpdate = function(self) self.forced = (self.forced or 0) + 1 self:PostUpdateColor() end
player.Health.bg = HK_NewFrame('Texture', nil, player.Health)
player.Health.bg.multiplier = 0.35
player.Power = HK_NewFrame('StatusBar', 'ElvUF_PlayerPower', player)
HK_UF:Update_PlayerFrame(player)

local function As(class, specID)
	HK_UNITS.player = class
	HK_SPEC_INDEX = 1
	HK_SPECINFO = { [1] = specID and { specID, 'spec', '', 0, 'DAMAGER' } or nil }
	Resource.withheld, Resource.fallen, Resource.stripWithheld = nil, nil, nil
end
local function Reset()
	local db = Theme:DB()
	for key in pairs(Resource.KEYS) do db[key] = Theme.DEFAULTS[key] end
	db.playerHealthColor, db.playerBarFill, db.playerFrameArt, db.splitPowerText = 'CLASS', 'ART', 'CLASS', true
	HK_IN_COMBAT, Resource.combat = false, nil
	HK_RES.power, HK_RES.max, HK_RES.raw, HK_RES.auras = {}, {}, {}, {}
	HK_RES.primary, HK_RES.primaryMax = 40, 100
	HK_ElvData.current = NAME
	player.db.classbar.enable = true
end
local function Layout()
	Resource:Refresh()
	if Resource.holder then Resource.holder.effectiveScale = 0.5333333333333333 end -- ElvUI's UI scale in the BANZAI profile
	return Resource:Refresh()
end
local function File(sprite) return Theme.MEDIA .. Art.PATH .. sprite.file end

if FOREVER then
	-- 1.6.0 (part 3e): WoW Forever - the bar by CLASS + TALENT TREE (Resource.FOREVER); the tree is the one with the most
	-- committed points (the game's own order); a tie or no points: no tree. The client's starter "specialisation" is never read.
	local TREE_NAMES = { WARRIOR = { 'Arms', 'Fury', 'Protection' }, ROGUE = { 'Assassination', 'Combat', 'Subtlety' }, DRUID = { 'Balance', 'Feral Combat', 'Restoration' },
		MAGE = { 'Arcane', 'Fire', 'Frost' }, PRIEST = { 'Discipline', 'Holy', 'Shadow' }, SHAMAN = { 'Elemental', 'Enhancement', 'Restoration' },
		PALADIN = { 'Holy', 'Protection', 'Retribution' }, HUNTER = { 'Beast Mastery', 'Marksmanship', 'Survival' }, WARLOCK = { 'Affliction', 'Demonology', 'Destruction' } }
	-- the player as class and points per tree ({ 0, 31, 20 }: tree 2 leads); the game lists the groups out of order
	local function OnTree(class, points)
		HK_UNITS.player = class
		local names = TREE_NAMES[class] or { 'One', 'Two', 'Three' }
		HK_TALENTS.trees = {}
		for i = #points, 1, -1 do HK_TALENTS.trees[#HK_TALENTS.trees + 1] = { groupID = 10 + i, displayName = names[i], icon = 100 + i, orderIndex = i, spent = points[i] } end
		HK_TALENTS.staged = false
		ns.Flavor.committed = nil
		Resource.withheld, Resource.fallen, Resource.stripWithheld = nil, nil, nil
	end
	local function Lead(i) local p = { 0, 0, 0 } p[i] = 31 return p end
	HK_COMBO = { value = 0, calls = 0 }
	function GetComboPoints(unit, target)
		HK_COMBO.calls = HK_COMBO.calls + 1
		HK_COMBO.args = tostring(unit) .. '/' .. tostring(target)
		return HK_COMBO.value
	end

	test('3e WoW Forever: the map - a bar only for the class and talent tree whose resource is certain and drawn in its own art; every other class / tree ElvUI\'s own class bar', function()
		Reset()
		expectEq(Resource.Supported(), true, 'the bar serves WoW Forever')
		-- class, tree position -> treatment / source / art (nil: ElvUI's class bar)
		local EXPECT = {
			WARRIOR = { 'SKIN primary WARRIOR_ARMS', 'SKIN primary WARRIOR_FURY', 'SKIN primary WARRIOR_PROTECTION' },
			ROGUE = { 'PIPS combo ROGUE_ASSASSINATION', 'PIPS combo ROGUE_OUTLAW', 'PIPS combo ROGUE_SUBTLETY' },
			DRUID = { false, 'PIPS combo DRUID_FERAL', 'SKIN primary DRUID_RESTORATION' },
			MAGE = { false, 'SKIN primary MAGE_FIRE', 'SKIN primary MAGE_FROST' },
			PRIEST = { 'SKIN primary PRIEST_DISCIPLINE', 'SKIN primary PRIEST_HOLY', false },
			SHAMAN = { false, false, 'SKIN primary SHAMAN_RESTORATION' },
			PALADIN = { false, false, false }, HUNTER = { false, false, false }, WARLOCK = { false, false, false },
		}
		local starter = HK_STARTER_CALLS
		for class, trees in pairs(EXPECT) do
			for i, want in ipairs(trees) do
				OnTree(class, Lead(i))
				local c, spec = Resource.Player()
				expectEq(c, class, class .. ' ' .. i .. ': the class')
				expectEq(Resource.tree and Resource.tree.index, i, class .. ' ' .. i .. ': the leading tree')
				local rule = Resource.Rule(c, spec)
				if want then
					expectEq(rule.class .. ' ' .. rule.treatment .. ' ' .. rule.source .. ' ' .. rule.art, class .. ' ' .. want, class .. ' tree ' .. i)
					expect(Resource.HasArt(rule, Resource.ArtOf(rule)), class .. ' ' .. i .. ': its art is in this build')
					expectEq(rule.fallback, nil, class .. ' ' .. i .. ': no Retail fallback (Icicles, Stagger) on WoW Forever')
				else
					expectEq(rule, Resource.FOREVER_UNMAPPED, class .. ' tree ' .. i .. ': not mapped - ElvUI\'s class bar')
					expectEq(spec, false, class .. ' ' .. i .. ': a leading tree the map does not name')
				end
			end
		end
		-- the Rage art only around Rage, the Mana art only around the primary power, Combo Points as five pips
		for _, id in ipairs({ 71, 72, 73 }) do expectEq(Resource.FOREVER_RULES[id].resource, 'Rage', id .. ': Rage') end
		for _, id in ipairs({ 105, 63, 64, 256, 257, 264 }) do expectEq(Resource.FOREVER_RULES[id].resource, 'Mana', id .. ': Mana') end
		for _, id in ipairs({ 259, 260, 261, 103 }) do
			local rule = Resource.FOREVER_RULES[id]
			expectEq(rule.resource .. ' ' .. rule.max .. ' ' .. rule.power, 'Combo Points 5 ' .. Resource.POWER.COMBO, id .. ': five Combo Points')
		end
		-- the classes the original game does not have: nothing on WoW Forever, whatever a Retail spec ID says
		for _, class in ipairs({ 'DEATHKNIGHT', 'DEMONHUNTER', 'EVOKER', 'MONK' }) do
			OnTree(class, Lead(1))
			local c, spec = Resource.Player()
			expectEq(Resource.Rule(c, spec), Resource.FOREVER_UNMAPPED, class .. ': not a Forever class')
		end
		expectEq(Resource.Rule('PALADIN', 70), Resource.FOREVER_UNMAPPED, 'a Retail specialisation ID is never a Forever rule')
		expectEq(Resource.Rule('MAGE', 71), Resource.FOREVER_UNMAPPED, 'nor another class\'s Forever rule')
		expectEq(HK_STARTER_CALLS, starter, 'the client\'s starter "specialisation" is never read')
	end)

	test('3e WoW Forever: no leading tree (a tie, no points) - Warrior and Rogue keep their one resource; every other class ElvUI\'s class bar, and why', function()
		Reset()
		OnTree('WARRIOR', { 10, 10, 0 })
		local c, spec = Resource.Player()
		expectEq(spec, nil, 'a tie: no tree')
		expectEq(Resource.Rule(c, spec), Resource.FOREVER_CLASS.WARRIOR, 'Warrior: Rage')
		OnTree('ROGUE', { 0, 0, 0 })
		c, spec = Resource.Player()
		expectEq(Resource.Rule(c, spec), Resource.FOREVER_CLASS.ROGUE, 'Rogue without points: Combo Points')
		OnTree('MAGE', { 0, 0, 0 })
		c, spec = Resource.Player()
		expectEq(Resource.Rule(c, spec), Resource.FOREVER_NO_TREE, 'Mage without a tree: ElvUI\'s class bar')
		Theme:DB().resourceStyle = 'CUSTOM'
		expectEq(Layout(), false, 'nothing drawn')
		local state = Resource.State()
		expectEq(state.mode, 'NORMAL', 'ElvUI\'s class bar')
		expect(string.find(state.why, 'no leading talent tree', 1, true), 'and why: ' .. tostring(state.why))
		expectEq(player.USE_CLASSBAR, true, 'ElvUI\'s class bar untouched')
		expect(string.find(table.concat(Resource.Lines(), '\n'), 'WoW Forever: Mage, no leading talent tree - ElvUI\'s own class bar', 1, true), 'the report: ' .. table.concat(Resource.Lines(), ' | '))
	end)

	test('3e WoW Forever: a Rogue draws Combo Points the way ElvUI 16.04 reads them there (GetComboPoints of the player on the target), on the ticker; ElvUI\'s class bar off while it shows and back for an unmapped class', function()
		Reset()
		OnTree('ROGUE', Lead(2))
		HK_COMBO.value, HK_COMBO.calls = 3, 0
		HK_RES.max[Resource.POWER.COMBO] = nil -- the client does not say the maximum plainly: five
		expectEq(Layout(), true, 'Combat: BANZAI\'s bar')
		local state = Resource.State()
		expectEq(state.mode .. ' ' .. state.rule.art, 'CUSTOM ROGUE_OUTLAW', 'the Combat tree in the Outlaw art')
		expectEq(HK_COMBO.args, 'player/target', 'read as the player\'s points on the target')
		expectEq(Resource.count, 5, 'five pips')
		for i = 1, 5 do expectEq(Resource.holder.slots[i].bar.value, 3, 'pip ' .. i .. ': handed the whole value') end
		expectEq(player.USE_CLASSBAR, false, 'ElvUI\'s class bar off while BANZAI draws')
		expectEq(Resource.timed, true, 'read on the ticker (a new target changes the points without a power event)')
		-- a new target with none: the ticker reads 0, never an error
		HK_COMBO.value = nil
		expectEq(Resource.Update(), true, 'no target: no points')
		expectEq(Resource.holder.slots[1].bar.value, 0, 'empty pips')
		-- a secret count is handed on unread
		HK_COMBO.value = HK_Secret('combo points')
		expectEq(Resource.Update(), true, 'a secret count is no fall back')
		expect(HK_IsSecret(Resource.holder.slots[2].bar.value), 'handed to the pip as it came')
		HK_COMBO.value = 0
		-- the class switch still decides
		Theme:DB().resourceRogue = false
		Layout()
		expectEq(Resource.State().mode, 'NORMAL', 'switched off for Rogue')
		Theme:DB().resourceRogue = true
		-- an unmapped class: ElvUI's class bar back exactly as its own setting has it
		OnTree('PALADIN', Lead(3))
		expectEq(Layout(), false, 'Retribution on WoW Forever: nothing drawn')
		expectEq(player.USE_CLASSBAR, true, 'ElvUI\'s class bar back')
		expect(string.find(Resource.State().why, 'no BANZAI bar for this class and talent tree', 1, true), 'and why')
		expect(string.find(Resource.ForeverLine(), 'WoW Forever: Paladin, talent tree 3 "Retribution" - ElvUI\'s own class bar', 1, true), 'the Forever line: ' .. tostring(Resource.ForeverLine()))
		-- a mapped skin: the Warrior's Rage
		OnTree('WARRIOR', Lead(3))
		expectEq(Layout(), true, 'Protection: BANZAI\'s bar')
		expectEq(Resource.State().rule.art, 'WARRIOR_PROTECTION', 'the Protection art around Rage')
		expect(string.find(Resource.ForeverLine(), 'talent tree 3 "Protection" - Rage in the Protection art', 1, true), 'said: ' .. tostring(Resource.ForeverLine()))
		-- no GetComboPoints on the client: withheld, ElvUI's class bar - never an error
		local keep = GetComboPoints
		GetComboPoints = nil
		OnTree('DRUID', Lead(2))
		expectEq(Layout(), false, 'Feral Combat without the call: nothing drawn')
		expect(string.find(Resource.State().why, 'GetComboPoints', 1, true), 'and why')
		GetComboPoints = keep
		Reset()
	end)

	test('3e WoW Forever: the Player bars - the same three choices (pink health, the fill) on ElvUI\'s Player frame', function()
		Reset()
		OnTree('WARRIOR', Lead(1))
		expectEq(PlayerBars.Supported(), true, 'on WoW Forever')
		Theme:DB().playerHealthColor = 'BANZAI'
		expectEq(PlayerBars.Pink(), true, 'pink on WoW Forever')
		PlayerBars:Refresh()
		expectEq(table.concat(player.Health.barColor or {}, ',', 1, 3), table.concat(PlayerBars.PINK, ','), 'the Player\'s health in BANZAI pink')
		Theme:DB().playerBarFill = 'CLEAN'
		expectEq(PlayerBars.Slashes(), false, 'Clean: no slashes')
		Theme:DB().playerHealthColor, Theme:DB().playerBarFill = 'CLASS', 'ART'
		expect(not HK_FindString(PlayerBars.Lines(), 'not yet'), 'no "not yet" in the report')
		expectEq(Theme.DEFAULTS.resourceStyle, 'CUSTOM', 'the same defaults on every client')
	end)
else
	test('every specialisation has ONE rule (40, the EllesmereUI edition\'s): its class, its treatment, its resource and its own art key; a fallback only for Frost and Brewmaster', function()
		local EXPECT = {
			{ 250, 'DEATHKNIGHT', 'PIPS', 'runes', 'DEATHKNIGHT_BLOOD' }, { 251, 'DEATHKNIGHT', 'PIPS', 'runes', 'DEATHKNIGHT_FROST' }, { 252, 'DEATHKNIGHT', 'PIPS', 'runes', 'DEATHKNIGHT_UNHOLY' },
			{ 577, 'DEMONHUNTER', 'SKIN', 'primary', 'DEMONHUNTER_HAVOC' }, { 581, 'DEMONHUNTER', 'PIPS', 'fragments', 'DEMONHUNTER_VENGEANCE' }, { 1480, 'DEMONHUNTER', 'SKIN', 'primary', 'DEMONHUNTER_DEVOURER' },
			{ 102, 'DRUID', 'SKIN', 'primary', 'DRUID_BALANCE' }, { 103, 'DRUID', 'PIPS', 'power', 'DRUID_FERAL' }, { 104, 'DRUID', 'SKIN', 'primary', 'DRUID_GUARDIAN' }, { 105, 'DRUID', 'SKIN', 'primary', 'DRUID_RESTORATION' },
			{ 1467, 'EVOKER', 'PIPS', 'essence', 'EVOKER_DEVASTATION' }, { 1468, 'EVOKER', 'PIPS', 'essence', 'EVOKER_PRESERVATION' }, { 1473, 'EVOKER', 'PIPS', 'essence', 'EVOKER_AUGMENTATION' },
			{ 253, 'HUNTER', 'SKIN', 'primary', 'HUNTER_BEASTMASTERY' }, { 254, 'HUNTER', 'SKIN', 'primary', 'HUNTER_MARKSMANSHIP' }, { 255, 'HUNTER', 'SKIN', 'primary', 'HUNTER_SURVIVAL' },
			{ 62, 'MAGE', 'PIPS', 'power', 'MAGE_ARCANE' }, { 63, 'MAGE', 'SKIN', 'primary', 'MAGE_FIRE' }, { 64, 'MAGE', 'PIPS', 'icicles', 'MAGE_FROST' },
			{ 268, 'MONK', 'SKIN', 'stagger', 'MONK_BREWMASTER' }, { 270, 'MONK', 'SKIN', 'primary', 'MONK_MISTWEAVER' }, { 269, 'MONK', 'PIPS', 'power', 'MONK_WINDWALKER' },
			{ 65, 'PALADIN', 'PIPS', 'power', 'PALADIN_HOLY' }, { 66, 'PALADIN', 'PIPS', 'power', 'PALADIN_PROTECTION' }, { 70, 'PALADIN', 'PIPS', 'power', 'PALADIN_RETRIBUTION' },
			{ 256, 'PRIEST', 'SKIN', 'primary', 'PRIEST_DISCIPLINE' }, { 257, 'PRIEST', 'SKIN', 'primary', 'PRIEST_HOLY' }, { 258, 'PRIEST', 'SKIN', 'primary', 'PRIEST_SHADOW' },
			{ 259, 'ROGUE', 'PIPS', 'power', 'ROGUE_ASSASSINATION' }, { 260, 'ROGUE', 'PIPS', 'power', 'ROGUE_OUTLAW' }, { 261, 'ROGUE', 'PIPS', 'power', 'ROGUE_SUBTLETY' },
			{ 262, 'SHAMAN', 'SKIN', 'primary', 'SHAMAN_ELEMENTAL' }, { 263, 'SHAMAN', 'PIPS', 'maelstromWeapon', 'SHAMAN_ENHANCEMENT' }, { 264, 'SHAMAN', 'SKIN', 'primary', 'SHAMAN_RESTORATION' },
			{ 265, 'WARLOCK', 'PIPS', 'shards', 'WARLOCK_AFFLICTION' }, { 266, 'WARLOCK', 'PIPS', 'shards', 'WARLOCK_DEMONOLOGY' }, { 267, 'WARLOCK', 'PIPS', 'shards', 'WARLOCK_DESTRUCTION' },
			{ 71, 'WARRIOR', 'SKIN', 'primary', 'WARRIOR_ARMS' }, { 72, 'WARRIOR', 'SKIN', 'primary', 'WARRIOR_FURY' }, { 73, 'WARRIOR', 'SKIN', 'primary', 'WARRIOR_PROTECTION' },
		}
		expectEq(#Resource.SPEC_ORDER, 40, 'forty specialisations')
		local seen, arts, n = {}, {}, 0
		for _, id in ipairs(Resource.SPEC_ORDER) do expect(not seen[id], 'listed once: ' .. id) seen[id] = true end
		for _ in pairs(Resource.SPECS) do n = n + 1 end
		expectEq(n, 40, 'one rule each, nothing more')
		for _, e in ipairs(EXPECT) do
			local rule = Resource.Rule(e[2], e[1])
			expectEq(rule, Resource.SPECS[e[1]], e[1] .. ': its own rule')
			expectEq(rule.class .. ' ' .. rule.treatment .. ' ' .. rule.source .. ' ' .. rule.art, e[2] .. ' ' .. e[3] .. ' ' .. e[4] .. ' ' .. e[5], e[1] .. ' ' .. rule.name)
			expect(Resource.HasArt(rule, Resource.ArtOf(rule)), e[1] .. ': its art is in this build')
			expect(not arts[rule.art], e[1] .. ': an art key of its own') arts[rule.art] = true
			expectEq(rule.fallback ~= nil, e[1] == 64 or e[1] == 268, e[1] .. ': a fallback only where the first value can be withheld')
		end
		-- the counted resources: the client's power type and the art's count
		local P = Resource.POWER
		for id, want in pairs({ [103] = { P.COMBO, 5 }, [62] = { P.ARCANE_CHARGES, 4 }, [269] = { P.CHI, 5 }, [70] = { P.HOLY_POWER, 5 }, [259] = { P.COMBO, 5 }, [265] = { P.SOUL_SHARDS, 5 }, [1467] = { P.ESSENCE, 5 } }) do
			expectEq(Resource.SPECS[id].power, want[1], id .. ': power type')
			expectEq(Resource.SPECS[id].max, want[2], id .. ': count')
		end
		expectEq(Resource.SPECS[250].max, 6, 'six runes')
		expectEq(Resource.HasArt(Resource.SPECS[70], { pips = {} }), false, 'a pip row without its frame and row is no art')
		expectEq(Resource.HasArt(Resource.SPECS[71], { frame = {} }), false, 'a skin without its fill and window is no art')
		expectEq(Resource.SPECS[64].fallback.treatment .. Resource.SPECS[64].fallback.source, 'SKINprimary', 'Frost: Mana around the same frame')
		expectEq(Resource.SPECS[268].fallback.treatment .. Resource.SPECS[268].fallback.source, 'SKINprimary', 'Brewmaster: the primary power around the same frame')
		-- no specialisation yet / another class's spec / an unknown class
		expectEq(Resource.Rule('DEATHKNIGHT', nil).art, 'DEATHKNIGHT_FROST', 'a Death Knight without a specialisation: runes on the Frost art')
		expectEq(Resource.Rule('PALADIN', 251), Resource.CLASS_DEFAULT.PALADIN, 'a spec of another class is never taken')
		for _, class in ipairs({ 'MAGE', 'MONK', 'PRIEST' }) do expectEq(Resource.Rule(class, nil).treatment, 'NORMAL', class .. ' without a specialisation: ElvUI\'s class bar') end
		expectEq(Resource.Rule('BARD', nil), Resource.UNKNOWN, 'an unknown class: ElvUI\'s class bar')
		expectEq(Resource.ClassKey('PRIEST'), nil, 'Priest has no switch of its own')
		expectEq(#Resource.CLASSES, 12, 'twelve class switches')
	end)

	test('art selection: a pip row is the spec\'s frame and one sprite per point (the live maximum), an empty pip dims in its own colours; a skin is the frame around the fill (the class art\'s painted fill, or clean in the power colour); the number at the outer end', function()
		Reset()
		As('PALADIN', 70)
		HK_RES.power[9], HK_RES.max[9] = 3, 5
		expectEq(Layout(), true, 'Retribution: BANZAI\'s bar')
		local art, h = Art.arts.PALADIN_RETRIBUTION, Resource.holder
		expectEq(h.art.path, File(art.pipframe), 'the Retribution frame')
		expectNear(h.w, art.pipframe.w * Art.UNIT, 'the frame\'s size at 100 % (446 texels: 223 units)')
		expectNear(Resource.anchor.w, h.w, 'the mover\'s anchor takes the bar\'s size')
		expectEq(Resource.count, 5, 'five pips: the live maximum')
		for i = 1, 5 do
			local slot = h.slots[i]
			expectEq(slot.bar.statusTexture, File(art.pips.pip), 'pip ' .. i .. ': the spec\'s sprite')
			expectEq(slot.bar.min .. '-' .. slot.bar.max, (i - 1) .. '-' .. i, 'pip ' .. i .. ': from (i - 1) to i')
			expectEq(slot.bar.value, 3, 'pip ' .. i .. ': handed the whole value')
			if not art.pips.empty then
				expectEq(table.concat(slot.empty.color, ','), Resource.EMPTY.shade .. ',' .. Resource.EMPTY.shade .. ',' .. Resource.EMPTY.shade .. ',' .. Resource.EMPTY.alpha, 'pip ' .. i .. ': empty is the same sprite dimmed')
			end
			expectEq(slot.empty.desaturated, false, 'never grey')
		end
		-- a talent raises the maximum: one more pip, laid out again
		HK_RES.max[9] = 6
		Layout()
		expectEq(Resource.count, 6, 'six pips')
		-- Rogue: its own empty sprite
		As('ROGUE', 259)
		HK_RES.power[4], HK_RES.max[4] = 2, 5
		Layout()
		local rogue = Art.arts.ROGUE_ASSASSINATION
		if rogue.pips.empty then
			expectEq(h.slots[1].empty.path, File(rogue.pips.empty), 'the art\'s own empty sprite')
			expectEq(h.slots[1].empty.color[1], 1, 'shown as it is')
		end
		-- Death Knight: the six rune stones, a recharging rune filling upward
		As('DEATHKNIGHT', 250)
		HK_RES.runes = { [3] = { HK_NOW - 5, 10, false } }
		Layout()
		local dk = Art.arts.DEATHKNIGHT_BLOOD
		for i = 1, 6 do expectEq(h.slots[i].bar.statusTexture, File(dk.pips['rune' .. i]), 'rune stone ' .. i) end
		expectEq(h.slots[1].bar.orientation, 'VERTICAL', 'a rune fills from its foot')
		expectEq(h.slots[1].bar.value, 1, 'a ready rune is full')
		local pad = h.slots[3].pad
		expectNear(h.slots[3].bar.value, pad + 0.5 * (1 - 2 * pad), 'half recharged: half the stone')
		HK_RES.runes = {}
		-- Arms: the skin, the class art's painted fill (Slashes and class art)
		As('WARRIOR', 71)
		Layout()
		local arms = Art.arts.WARRIOR_ARMS
		expectEq(h.art.path, File(arms.frame), 'the Arms frame')
		expectEq(h.bar.statusTexture, File(arms.fill), 'the painted fill')
		expectEq(h.bar.value, 40, 'the primary power, unread')
		expectEq(h.bar.max, 100, 'against its maximum')
		expectEq(h.fillBack.path, File(arms.fill), 'the empty part: the same fill ...')
		expectEq(h.fillBack.color[1], Resource.EMPTY.skin, '... dim in its own colours, never flat black')
		expectEq(h.text.shown, true, 'the number')
		expectEq(h.text.justify, 'RIGHT', 'at the outer end')
		local unit = Art.UNIT * 1
		local inset = Resource.NumberInset(arms.window, ns.ShotokanArt.WARRIOR_ARMS)
		expectNear(h.text.points[1][4], -inset * unit, 'inside the frame\'s inner border')
		-- Slashes / Clean: one smooth surface in the power's colour
		Theme:DB().playerBarFill = 'WEAVE'
		HK_POWER.player = { type = 1, token = 'RAGE', max = 100 } -- what the client names the Player's power
		Layout()
		expectEq(h.bar.statusTexture, Theme.MEDIA .. Theme.BAR_TEXTURES.SMOOTH.file, 'BANZAI Smooth')
		expectEq(table.concat(h.bar.barColor, ','), '0.9,0.16,0.16,1', 'in Rage\'s colour')
		HK_POWER.player = nil
		Theme:DB().playerBarFill = 'ART'
		-- the number follows UNIT FRAMES > Resource text
		Theme:DB().splitPowerText = false
		Layout()
		expectEq(h.text.shown, false, 'Resource text off: no number')
		Theme:DB().splitPowerText = true
		-- the frame: class frames, or the neutral BANZAI frame when chosen / when the art would lose its sharpness
		local rule = Resource.SPECS[71]
		expectEq(Resource.FrameChoice(rule, Theme:DB(), 'resource', 1.0), 'CLASS', 'class frames')
		Theme:DB().playerFrameArt = 'NEUTRAL'
		expectEq(Resource.FrameChoice(rule, Theme:DB(), 'resource', 1.0), 'NEUTRAL', 'chosen: the neutral BANZAI frame')
		Layout()
		expectEq(Resource.neutral, true, 'drawn in it')
		expectEq(h.art.shown, false, 'no class art')
		expectEq(h.bar.statusTexture, Theme.MEDIA .. Theme.BAR_TEXTURES.SMOOTH.file, 'a clean fill in the neutral frame')
		Theme:DB().playerFrameArt = 'CLASS'
		expectEq(Resource.FrameChoice(rule, Theme:DB(), 'resource', 4), 'NEUTRAL', 'drawn larger than the art: the neutral frame')
		-- Brewmaster's Stagger as brew, by the client's own thresholds
		expectEq(Resource.StaggerTier(100, 1000), 1, 'light')
		expectEq(Resource.StaggerTier(300, 1000), 2, 'moderate from 30 %')
		expectEq(Resource.StaggerTier(600, 1000), 3, 'heavy from 60 %')
		expectEq(Resource.StaggerTier(HK_Secret('stagger'), 1000), 1, 'a secret Stagger stays light')
	end)

	test('ElvUI\'s own class bar: off while BANZAI\'s bar is drawn (ElvUI\'s own rule, USE_CLASSBAR false), back the moment it is not - as ElvUI\'s own setting has it; ElvUI re-enabling it is followed; in combat nothing is switched until it ends', function()
		Reset()
		As('PALADIN', 70)
		HK_RES.power[9], HK_RES.max[9] = 3, 5
		Resource.Choose('resourceStyle', 'NORMAL')
		HK_UF:Update_PlayerFrame(player)
		expectEq(player.classPower, true, 'ElvUI\'s class bar before')
		Resource.Choose('resourceStyle', 'CUSTOM')
		expectEq(player.USE_CLASSBAR, false, 'switched off the way ElvUI\'s "Class Bar: Enable" does')
		expectEq(player.classPower, false, 'ElvUI\'s ClassPower element off')
		expectEq(player.banzaiClassBar, true, 'BANZAI knows it did it')
		local hooked = false
		for _, h in ipairs(HK_HOOKS) do if h[1] == HK_UF and h[2] == 'Configure_ClassBar' then hooked = true end end
		expect(hooked, 'a post-hook on ElvUI\'s own UF:Configure_ClassBar')
		-- ElvUI configures the Player again (its options, a profile): its class bar stays off while BANZAI's shows
		HK_UF:Update_PlayerFrame(player)
		expectEq(player.classPower, false, 'still off after ElvUI\'s own update')
		expectEq(ElvDB.profiles[NAME] == nil or ElvDB.profiles[NAME].unitframe == nil, true, 'nothing of ElvUI\'s profile written')
		expectEq(player.db.classbar.enable, true, 'ElvUI\'s own setting untouched')
		-- Normal: ElvUI's own class bar again
		Resource.Choose('resourceStyle', 'NORMAL')
		expectEq(Theme:DB().resourceStyle, 'NORMAL', 'kept')
		expectEq(player.USE_CLASSBAR, true, 'back')
		expectEq(player.classPower, true, 'ElvUI\'s ClassPower element on again')
		expectEq(player.banzaiClassBar, nil, 'nothing of BANZAI\'s left on it')
		expectEq(Resource.holder.shown, false, 'BANZAI\'s bar gone')
		-- a player who had ElvUI's class bar off keeps it off
		player.db.classbar.enable = false
		HK_UF:Update_PlayerFrame(player)
		Resource.Choose('resourceStyle', 'CUSTOM')
		expectEq(player.classPower, false, 'off while BANZAI draws')
		Resource.Choose('resourceStyle', 'NORMAL')
		expectEq(player.USE_CLASSBAR, false, 'ElvUI\'s own setting: still off')
		expectEq(player.classPower, false, 'never switched on by BANZAI')
		player.db.classbar.enable = true
		HK_UF:Update_PlayerFrame(player)
		Resource.Choose('resourceStyle', 'CUSTOM')
		-- ElvUI's class bar turned off in ElvUI's own options while BANZAI's bar is drawn: still off when BANZAI's goes
		expectEq(player.banzaiClassBar, true, 'BANZAI holds ElvUI\'s class bar off')
		player.db.classbar.enable = false
		HK_UF:Update_PlayerFrame(player)
		Resource.Choose('resourceStyle', 'NORMAL')
		expectEq(player.USE_CLASSBAR, false, 'ElvUI\'s own setting, changed meanwhile: off')
		expectEq(player.classPower, false, 'not switched on by BANZAI')
		player.db.classbar.enable = true
		HK_UF:Update_PlayerFrame(player)
		Resource.Choose('resourceStyle', 'CUSTOM')
		-- another ElvUI profile: ElvUI's class bar
		HK_ElvData.current = 'HARDKORHUI'
		Layout()
		expectEq(player.classPower, true, 'not the BANZAI profile: ElvUI\'s class bar')
		HK_ElvData.current = NAME
		Layout()
		expectEq(player.classPower, false, 'BANZAI again')
		-- in combat: no switch until it ends
		HK_IN_COMBAT = true
		Resource.Choose('resourceStyle', 'NORMAL')
		expectEq(player.classPower, false, 'nothing switched in combat')
		HK_IN_COMBAT = false
		HK_Fire('PLAYER_REGEN_ENABLED')
		expectEq(player.classPower, true, 'ElvUI\'s class bar back when combat ends')
		-- a value the client withholds: ElvUI's class bar
		Resource.Choose('resourceStyle', 'CUSTOM')
		expectEq(player.classPower, false, 'BANZAI\'s again')
		local saved = UnitPower
		UnitPower = nil
		As('PALADIN', 70)
		Layout()
		expectEq(player.classPower, true, 'withheld: ElvUI\'s class bar')
		expect(string.find(Resource.state.why, 'withholds', 1, true), 'and why')
		UnitPower = saved
		As('PALADIN', 70)
		Layout()
		expectEq(player.classPower, false, 'readable again: BANZAI\'s')
	end)

	test('the scale: 50 - 200 %, anything else brought to the nearest bound or the default (the setting, the page, the command and a synced value)', function()
		Reset()
		expectEq(Resource.ClampScale(0.1), 0.5, 'below 50 %: 50 %')
		expectEq(Resource.ClampScale(5), 2, 'above 200 %: 200 %')
		expectEq(Resource.ClampScale(0.5), 0.5, '50 % itself')
		expectEq(Resource.ClampScale(2), 2, '200 % itself')
		expectEq(Resource.ClampScale(1.3), 1.3, 'inside: as it is')
		expectEq(Resource.ClampScale('big'), 1, 'not a number: 100 %')
		expectEq(Resource.ClampScale(0 / 0), 1, 'not a number at all: 100 %')
		Resource.Command('scale 30')
		expectEq(Theme:DB().resourceScale, 0.5, '/banzai resource scale 30: 50 %')
		Resource.Command('scale 250%')
		expectEq(Theme:DB().resourceScale, 2, 'scale 250%: 200 %')
		Resource.Command('scale lots')
		expectEq(Theme:DB().resourceScale, 1, 'scale lots: 100 %')
		Resource.Command('size large')
		expectEq(Theme:DB().resourceScale, 1.25, 'size large: 125 %')
		Resource.Command('size huge')
		expectEq(Theme:DB().resourceScale, 1.5, 'size huge: 150 %')
		Resource.Choose('resourceScale', 9)
		expectEq(Theme:DB().resourceScale, 2, 'the page: 200 % at most')
		-- a synced value from another character, out of range
		Theme:DB().resourceScale = 0.2
		expectEq(Theme:DB().resourceScale, 0.5, 'Theme:DB() brings it back in')
		Theme:DB().resourceScale = 'x'
		expectEq(Theme:DB().resourceScale, 1, 'not a number: the default')
		-- the frame follows the scale
		As('WARRIOR', 71)
		Resource.Choose('resourceScale', 1.5)
		Layout()
		expectNear(Resource.holder.w, Art.arts.WARRIOR_ARMS.frame.w * Art.UNIT * 1.5, '150 %: one and a half times the frame')
		Resource.Choose('resourceScale', 1)
	end)

	test('the class switches: a class switched off keeps ElvUI\'s class bar; Priest has none and follows the style; /banzai resource class <name> on | off', function()
		Reset()
		As('DRUID', 103)
		HK_RES.power[4], HK_RES.max[4] = 2, 5
		Layout()
		expectEq(Resource.state.mode, 'CUSTOM', 'Feral: BANZAI\'s bar')
		Resource.Command('class druid off')
		expectEq(Theme:DB().resourceDruid, false, 'switched off')
		expectEq(Resource.state.mode, 'NORMAL', 'ElvUI\'s class bar')
		expect(string.find(Resource.state.why, 'switched off for Druid', 1, true), 'and why')
		expectEq(player.classPower, true, 'ElvUI\'s class bar shows')
		Resource.Command('class druid on')
		expectEq(Resource.state.mode, 'CUSTOM', 'back on')
		Resource.Command('class deathknight off')
		expectEq(Theme:DB().resourceDeathKnight, false, 'by its name without the space')
		Resource.Command('class demon_hunter off')
		expectEq(Theme:DB().resourceDemonHunter, true, 'an unknown name changes nothing')
		local help = Resource.Command('class priest off')
		expectEq(help[1], Resource.HELP, 'Priest has no switch: the help')
		Theme:DB().resourceDruid = false
		As('PRIEST', 258)
		HK_RES.primary = 60
		Layout()
		expectEq(Resource.state.mode, 'CUSTOM', 'Shadow: drawn whatever the other classes\' switches say')
		Resource.Choose('resourceStyle', 'NORMAL')
		expectEq(Resource.state.mode, 'NORMAL', 'Priest follows the style')
	end)

	test('hidden out of combat: alpha only (nothing shown or hidden in combat), back in combat at once; /banzai resource combat on | off', function()
		Reset()
		As('WARRIOR', 72)
		Layout()
		local h = Resource.holder
		expectEq(h.alpha, 1, 'shown')
		Resource.Command('combat on')
		expectEq(Theme:DB().resourceCombatOnly, true, 'in combat only')
		expectEq(h.alpha, 0, 'out of combat: invisible')
		expectEq(h.shown, true, '... by alpha, the frame stays shown')
		HK_IN_COMBAT = true
		HK_Fire('PLAYER_REGEN_DISABLED')
		expectEq(h.alpha, 1, 'combat: at once')
		HK_IN_COMBAT = false
		HK_Fire('PLAYER_REGEN_ENABLED')
		expectEq(h.alpha, 0, 'combat over: invisible again')
		Resource.Command('combat off')
		expectEq(h.alpha, 1, 'always shown again')
		local help = Resource.Command('combat maybe')
		expectEq(help[1], Resource.HELP, 'anything else: the help')
	end)

	test('secret values (Midnight): handed to the status bars unread - no comparison, no arithmetic, no text; a skin\'s secret value gets no number', function()
		Reset()
		As('PALADIN', 70)
		local secret = HK_Secret('holy power')
		HK_RES.power[9], HK_RES.max[9] = secret, 5
		expectEq(Layout(), true, 'drawn')
		expectEq(Resource.count, 5, 'the art\'s count (a secret maximum is never used)')
		for i = 1, 5 do expectEq(Resource.holder.slots[i].bar.value, secret, 'pip ' .. i .. ': the secret value itself') end
		expectEq(Resource.Update(), true, 'an update with it')
		As('WARRIOR', 71)
		local rage, top = HK_Secret('rage'), HK_Secret('rage max')
		HK_RES.primary, HK_RES.primaryMax = rage, top
		expectEq(Layout(), true, 'the skin with secret values')
		expectEq(Resource.holder.bar.value, rage, 'handed on')
		expectEq(Resource.holder.bar.max, top, 'its maximum too')
		expectEq(Resource.holder.text.text, '', 'no number from a secret value without the client\'s own formatting')
		-- Vengeance: the Soul Fragment count is a secret value
		As('DEMONHUNTER', 581)
		HK_RES.fragments = HK_Secret('fragments')
		expectEq(Layout(), true, 'Vengeance drawn')
		expectEq(Resource.holder.slots[1].bar.value, HK_RES.fragments, 'the count, unread')
		expectEq(Resource.timed, true, 'read on the ticker')
		HK_RES.fragments = 0
	end)

	test('a withheld value: the rule\'s own fallback (Frost: Mana in the same frame), else ElvUI\'s class bar; the aura resources read on the ticker (no aura watcher)', function()
		Reset()
		As('MAGE', 64)
		local saved = C_UnitAuras
		C_UnitAuras = nil
		Layout()
		expectEq(Resource.state.mode, 'CUSTOM', 'drawn')
		expectEq(Resource.rule.treatment, 'SKIN', 'Icicles withheld: the fallback, Mana ...')
		expectEq(Resource.holder.art.path, File(Art.arts.MAGE_FROST.frame), '... in the same Frost frame')
		expect(Resource.state.fell, 'and why')
		C_UnitAuras = saved
		As('MAGE', 64)
		HK_RES.auras[Resource.SPELLS.icicles] = { applications = 3 }
		Layout()
		expectEq(Resource.rule.treatment, 'PIPS', 'Icicles as pips')
		expectEq(Resource.holder.slots[1].bar.value, 3, 'three Icicles')
		expectEq(Resource.timed, true, 'an aura: read on the ticker')
		for _, f in ipairs(HK_Frames()) do expect(not (f.events and f.events.UNIT_AURA), 'no UNIT_AURA watcher (the 1.3.4 rule)') end
		As('SHAMAN', 263)
		HK_KNOWN[Resource.SPELLS.ragingMaelstrom] = true
		HK_RES.auras[Resource.SPELLS.maelstromWeapon] = { applications = 7 }
		Layout()
		expectEq(Resource.count, 10, 'Raging Maelstrom: ten pips')
		expectEq(Resource.holder.slots[1].bar.value, 7, 'seven stacks')
		HK_KNOWN[Resource.SPELLS.ragingMaelstrom] = nil
	end)

	test('the place: ElvUI\'s own mover "BANZAI Class Resource" - made once, listed while the bar is drawn; reset returns it to BANZAI\'s own (after combat)', function()
		Reset()
		As('WARRIOR', 71)
		Layout()
		expectEq(#HK_MOVERS.created, 1, 'made once')
		local m = HK_MOVERS.created[1]
		expectEq(m.name .. '|' .. m.text, 'BANZAI_ClassResourceMover|BANZAI Class Resource', 'ElvUI\'s mover, BANZAI\'s name')
		expectEq(m.parent, Resource.anchor, 'it moves BANZAI\'s anchor')
		expectEq(Resource.anchor.points[1][2], player, 'BANZAI\'s own place: over the Player frame')
		expectEq(HK_MOVERS.toggles[#HK_MOVERS.toggles], 'on:BANZAI_ClassResourceMover', 'listed while drawn')
		Resource.Choose('resourceStyle', 'NORMAL')
		expectEq(HK_MOVERS.toggles[#HK_MOVERS.toggles], 'off:BANZAI_ClassResourceMover', 'not listed while ElvUI\'s class bar shows')
		Resource.Choose('resourceStyle', 'CUSTOM')
		expectEq(#HK_MOVERS.created, 1, 'still the one mover')
		HK_IN_COMBAT = true
		Resource.Command('reset')
		expectEq(#HK_MOVERS.reset, 0, 'not in combat')
		HK_IN_COMBAT = false
		HK_Fire('PLAYER_REGEN_ENABLED')
		expectEq(HK_MOVERS.reset[1], 'BANZAI Class Resource', 'reset when combat ends')
	end)

	test('a specialisation change lays the bar out again without a reload (in combat: when it ends)', function()
		Reset()
		As('WARRIOR', 71)
		Layout()
		expectEq(Resource.holder.art.path, File(Art.arts.WARRIOR_ARMS.frame), 'Arms')
		As('WARRIOR', 73)
		HK_Fire('PLAYER_SPECIALIZATION_CHANGED', 'player')
		expectEq(Resource.holder.art.path, File(Art.arts.WARRIOR_PROTECTION.frame), 'Protection at once')
		HK_IN_COMBAT = true
		As('WARRIOR', 72)
		HK_Fire('PLAYER_SPECIALIZATION_CHANGED', 'player')
		expectEq(Resource.holder.art.path, File(Art.arts.WARRIOR_PROTECTION.frame), 'nothing laid out in combat')
		HK_IN_COMBAT = false
		HK_Fire('PLAYER_REGEN_ENABLED')
		expectEq(Resource.holder.art.path, File(Art.arts.WARRIOR_FURY.frame), 'Fury when combat ends')
	end)

	test('the choices: the EllesmereUI edition\'s defaults, an unknown choice brought back, carried by Character Sync; /banzai resource custom | normal | strip | splitpower, anything else the help', function()
		local D = Theme.DEFAULTS
		expectEq(D.resourceStyle .. D.resourceScale .. tostring(D.resourceCombatOnly) .. tostring(D.splitPower) .. D.resourceStrip .. tostring(D.resourceStripNumber), 'CUSTOM1falsefalseINSIDEtrue', 'the bar\'s defaults')
		expectEq(D.playerHealthColor .. D.playerBarFill .. D.playerFrameArt, 'CLASSARTCLASS', 'the Player bars\' defaults')
		for _, row in ipairs(Resource.CLASSES) do expectEq(D[row[2]], true, row[3] .. ' on by default') end
		local db = Theme:DB()
		db.resourceStyle, db.resourceStrip, db.playerHealthColor, db.playerBarFill, db.playerFrameArt, db.resourceMage, db.splitPower = 'FANCY', 'ABOVE', 'RED', 'GLOSS', 'GOLD', 'yes', 1
		db = Theme:DB()
		expectEq(db.resourceStyle .. db.resourceStrip .. db.playerHealthColor .. db.playerBarFill .. db.playerFrameArt, 'CUSTOMINSIDECLASSARTCLASS', 'unknown choices: the defaults')
		expectEq(db.resourceMage, true, 'a switch that is no switch: on')
		expectEq(db.splitPower, false, 'split power that is no switch: off')
		local export = Theme:Export()
		for key in pairs(Resource.KEYS) do expect(export[key] ~= nil, 'Character Sync carries ' .. key) end
		for _, key in ipairs({ 'playerHealthColor', 'playerBarFill', 'playerFrameArt' }) do expect(export[key] ~= nil, 'Character Sync carries ' .. key) end
		Reset()
		Resource.Command('normal')
		expectEq(Theme:DB().resourceStyle, 'NORMAL', 'normal')
		Resource.Command('custom')
		expectEq(Theme:DB().resourceStyle, 'CUSTOM', 'custom')
		Resource.Command('strip below')
		expectEq(Theme:DB().resourceStrip, 'BELOW', 'strip below')
		Resource.Command('strip number off')
		expectEq(Theme:DB().resourceStripNumber, false, 'strip number off')
		Resource.Command('splitpower on')
		expectEq(Theme:DB().splitPower, true, 'splitpower on')
		expectEq(Resource.Command('dance')[1], Resource.HELP, 'anything else: the help')
		expectEq(Resource.Command('strip sideways')[1], Resource.HELP, 'an unknown strip: the help')
		expectEq(Resource.Choose('resourceStyle', 'FANCY'), false, 'an unknown style is refused')
		expectEq(Resource.Choose('theme', 'CLASS'), false, 'only the bar\'s own settings')
		local lines = table.concat(Resource.Command(''), '\n')
		expect(string.find(lines, 'Class resource bar: BANZAI custom', 1, true), 'the report')
		expect(string.find(lines, 'BANZAI Class Resource', 1, true), 'names the mover')
		expect(string.find(lines, 'ElvUI\'s own Player power bar', 1, true), 'says who shows the primary power here (the strip waits for a Player frame without a power bar)')
		expect(string.find(lines, Resource.HELP, 1, true), 'and the commands')
		expectEq(Resource.OwnsPower(), false, 'BANZAI CLASSIC / SPLIT keep ElvUI\'s power bar: no strip')
		expectEq(Resource.StripWanted(Theme:DB(), Resource.SPECS[70]), false, 'so no strip is laid out')
		Reset()
	end)

	test('PLAYER BARS: BANZAI pink after ElvUI\'s own colour pass (and the split surface\'s ramp), class colour = ElvUI\'s own again at once; the fill takes the slashes off the Player\'s bars only for Clean; /banzai frame health | fill | art', function()
		Reset()
		Theme:BarWeave(player.Health)
		Theme:BarWeave(player.Power)
		Compat:Set('playerHealthColor', 'BANZAI')
		local hooked = false
		for _, h in ipairs(HK_HOOKS) do if h[1] == player.Health and h[2] == 'PostUpdateColor' then hooked = true end end
		expect(hooked, 'a post-hook on ElvUI\'s own colour pass of the Player\'s health')
		local P = PlayerBars.PINK
		expectEq(table.concat(player.Health.barColor, ','), P[1] .. ',' .. P[2] .. ',' .. P[3], 'pink now')
		player.Health.barColor = nil
		player.Health:PostUpdateColor()
		expectEq(table.concat(player.Health.barColor, ','), P[1] .. ',' .. P[2] .. ',' .. P[3], 'pink after every ElvUI colour pass')
		expectNear(player.Health.bg.color[1], P[1] * 0.35, 'the backdrop in ElvUI\'s own multiplier of it')
		expectEq(PlayerBars.HealthRamp(player, { base = 1 }).base[1], Theme.Ramp(P).base[1], 'BANZAI SPLIT: the pink ramp on the Player')
		local other = { base = 1 }
		expectEq(PlayerBars.HealthRamp(HK_NewFrame('Frame', nil, UIParent), other), other, 'no other frame')
		local before = player.Health.forced or 0
		PlayerBars.Command('health class')
		expectEq(Theme:DB().playerHealthColor, 'CLASS', 'class colour')
		expectEq(player.Health.forced, before + 1, 'ElvUI\'s own colour again at once (its element updated)')
		player.Health.barColor = nil
		player.Health:PostUpdateColor()
		expectEq(player.Health.barColor, nil, 'ElvUI\'s colour pass left alone')
		-- the fill
		PlayerBars.Command('fill clean')
		expectEq(Theme:DB().playerBarFill, 'CLEAN', 'clean')
		expectEq(Theme:BarWeaveOf(player.Health).shown, false, 'no slashes on the Player\'s health')
		expectEq(Theme:BarWeaveOf(player.Power).shown, false, 'nor its power')
		PlayerBars.Command('fill slashes')
		expectEq(Theme:DB().playerBarFill, 'WEAVE', 'slashes')
		expectEq(Theme:BarWeaveOf(player.Health).shown, true, 'the bar texture in use again')
		PlayerBars.Command('fill art')
		expectEq(Theme:DB().playerBarFill, 'ART', 'slashes and class art')
		expectEq(Theme:BarWeaveOf(player.Health).shown, true, 'the bar texture in use')
		PlayerBars.Command('art neutral')
		expectEq(Theme:DB().playerFrameArt, 'NEUTRAL', 'the neutral frame')
		PlayerBars.Command('art class')
		expectEq(PlayerBars.Command('health green')[1], PlayerBars.HELP, 'anything else: the help')
		expectEq(PlayerBars.Choose('playerBarFill', 'GLOSS'), false, 'an unknown fill is refused')
		-- not the BANZAI profile: no pink
		Theme:DB().playerHealthColor = 'BANZAI'
		HK_ElvData.current = 'HARDKORHUI'
		expectEq(PlayerBars.Pink(), false, 'ElvUI\'s own colours outside the BANZAI profile')
		HK_ElvData.current = NAME
		Theme:DB().playerHealthColor = 'CLASS'
		local lines = table.concat(PlayerBars.Command(''), '\n')
		expect(string.find(lines, 'Player bars: health Class colour, fill Slashes and class art, frame art Class frames', 1, true), 'the report')
	end)
end
