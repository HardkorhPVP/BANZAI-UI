-- 1.6.0-dev (part 3b): THE SHOTOKAN PLAYER LAYOUTS on ElvUI (Banzai Art Shotokan.lua) - the block on ElvUF_Player, its
-- three layouts, the cast bar's place, the emblem gap, the power strip's modes, the class resource bar's anchor held and
-- given back, ElvUI's own visuals under the block, the choices and /banzai frame's Shotokan words, secret health handed
-- on unread, combat. Run on Retail and on WoW Forever (not yet there: a Shotokan choice runs as BANZAI SPLIT).
local ns = HK_NS
local Theme, Resource, Shotokan, Split = ns.Theme, ns.Resource, ns.Shotokan, ns.Split
local E = ElvUI[1]
local FOREVER = HK_FLAVOR == 'forever'
local NAME = 'JiberishUI - Bushido Private'
HK_ElvData.current = NAME

function hooksecurefunc(a, b, c)
	HK_HOOKS[#HK_HOOKS + 1] = { a, b, c }
	local orig = a[b]
	a[b] = function(...) local r = { orig(...) } c(...) return unpack(r) end
end

-- the game's values, as the tests set them
HK_RES = { primary = 40, primaryMax = 100, power = {}, max = {}, raw = {}, health = 750, healthMax = 1000 }
function UnitPower(unit, kind, raw)
	if kind == nil then return HK_RES.primary end
	if raw then return HK_RES.raw[kind] end
	return HK_RES.power[kind]
end
function UnitPowerMax(unit, kind)
	if kind == nil then return HK_RES.primaryMax end
	return HK_RES.max[kind]
end
function UnitHealth() return HK_RES.health end
function UnitHealthMax() return HK_RES.healthMax end
function UnitStagger() return 0 end
function GetRuneCooldown() return 0, 10, true end
C_UnitAuras = { GetPlayerAuraBySpellID = function() return nil end }

HK_MOVERS = { created = {}, toggles = {} }
-- as ElvUI's: the mover is made and its frame put on it (Movers.lua CreateMover)
function E:CreateMover(parent, name)
	HK_MOVERS.created[#HK_MOVERS.created + 1] = { parent = parent, name = name }
	local mover = HK_NewFrame('Frame', name, UIParent)
	parent:ClearAllPoints()
	parent:SetPoint('CENTER', mover, 'CENTER', 0, 0)
end
function E:EnableMover(name) HK_MOVERS.toggles[#HK_MOVERS.toggles + 1] = 'on:' .. name end
function E:DisableMover(name) HK_MOVERS.toggles[#HK_MOVERS.toggles + 1] = 'off:' .. name end
function E:ResetMovers() end
function HK_UF:Configure_ClassBar(frame) frame.classPower = frame.USE_CLASSBAR and true or false end
function HK_UF:Update_PlayerFrame(frame)
	frame.USE_CLASSBAR = frame.db.classbar.enable and frame.CAN_HAVE_CLASSBAR
	self:Configure_ClassBar(frame)
end
local player = HK_NewFrame('Button', 'ElvUF_Player', UIParent)
player.unit = 'player'
player.db = { classbar = { enable = true } }
player.CAN_HAVE_CLASSBAR = true
player.Health = HK_NewFrame('StatusBar', 'ElvUF_PlayerHealth', player)
player.Health.PostUpdateColor = function() end
player.Health.ForceUpdate = function() end
player.Power = HK_NewFrame('StatusBar', 'ElvUF_PlayerPower', player)
HK_UF:Update_PlayerFrame(player)

E.db = E.db or {}
E.db.unitframe = E.db.unitframe or { units = {} }
E.db.unitframe.units.player = E.db.unitframe.units.player or {}
E.db.unitframe.units.player.customTexts = E.db.unitframe.units.player.customTexts or {}
local texts = E.db.unitframe.units.player.customTexts
-- the profile's layer, as BushidoPrivateRestore writes it (T.SplitLeaves): the split marker, with the Shotokan Player
local function Profile(shotokan)
	texts['b-SplitName'] = { enable = false, banzaiSplit = true, banzaiSpec = true, banzaiShotokan = shotokan or nil }
end
local function As(class, specID)
	HK_UNITS.player = class
	HK_SPEC_INDEX = 1
	HK_SPECINFO = { [1] = specID and { specID, 'Arcane', '', 0, 'DAMAGER' } or nil }
	Resource.withheld, Resource.fallen, Resource.stripWithheld = nil, nil, nil
end
local function Reset()
	local db = Theme:DB()
	for key in pairs(Resource.KEYS) do db[key] = Theme.DEFAULTS[key] end
	for key in pairs(Shotokan.KEYS) do db[key] = Theme.DEFAULTS[key] end
	db.playerHealthColor, db.playerBarFill, db.playerFrameArt, db.splitCastBar = 'CLASS', 'ART', 'CLASS', true
	HK_IN_COMBAT, Resource.combat = false, nil
	HK_RES.health, HK_RES.healthMax, HK_RES.primary, HK_RES.primaryMax = 750, 1000, 40, 100
	HK_RES.power[16], HK_RES.max[16] = 2, 4 -- Arcane Charges
	HK_CASTS.player = nil
	HK_ElvData.current = NAME
	As('MAGE', 62)
end
-- a layout chosen with the profile's layer: the session decided again (as at a reload), the bar and the block laid out
local function Choose(style, shotokanLayer)
	Theme:DB().frameStyle = style
	if style == 'CLASSIC' then texts['b-SplitName'] = nil else Profile(shotokanLayer) end
	Split.session, Split.sessionShotokan = nil, nil
	Resource:Refresh()
	if Resource.holder then Resource.holder.effectiveScale = 0.5333333333333333 end -- ElvUI's UI scale in the BANZAI profile
	Resource:Refresh()
	return Shotokan.geometry
end
local function Point(frame) return frame.points[1] or {} end
local function Near(a, b) return math.abs((a or 0) - (b or 0)) < 0.001 end

if FOREVER then
	-- 1.6.0 (part 3e): WoW Forever - the same Shotokan block; its frames are the class resource bar's art for the class and
	-- its leading talent tree (Resource.FOREVER), else the plain frame; the emblem never a Retail specialisation's
	local function OnTree(class, lead, names)
		HK_UNITS.player = class
		HK_TALENTS.trees = {}
		for i = 3, 1, -1 do HK_TALENTS.trees[#HK_TALENTS.trees + 1] = { groupID = 20 + i, displayName = names[i], icon = 200 + i, orderIndex = i, spent = (i == lead) and 31 or 0 } end
		HK_TALENTS.staged = false
		ns.Flavor.committed = nil
		Resource.withheld, Resource.fallen, Resource.stripWithheld = nil, nil, nil
	end
	function GetComboPoints() return 2 end

	test('3e WoW Forever: the Shotokan block on ElvUI\'s Player frame - the Warrior\'s tree art around health and Rage; the emblem the class\'s, never the Retail specialisation\'s', function()
		Reset()
		expectEq(Shotokan.Supported(), true, 'on WoW Forever')
		OnTree('WARRIOR', 2, { 'Arms', 'Fury', 'Protection' })
		local g = Choose('SHOTOKAN', true)
		expectEq(Split:Session(), true, 'the split session')
		expectEq(Split:ShotokanPlayer(), true, 'the Shotokan Player (not run as BANZAI SPLIT)')
		expectEq(Shotokan.Active(), true, 'the block')
		expectEq(Shotokan.result, 'SHOWN', 'laid out: ' .. tostring(Shotokan.note) .. ' ' .. tostring(Shotokan.lastError))
		expect(g ~= nil, 'its geometry')
		expectEq(Point(Shotokan.root)[2], player, 'the block hangs on ElvUF_Player')
		local art, rule = Shotokan.Art()
		expectEq(rule and rule.art, 'WARRIOR_FURY', 'the Fury tree\'s frame art')
		expect(art ~= nil, 'drawn in its art')
		expectEq(ns.Resource.State().mode, 'CUSTOM', 'BANZAI\'s Rage bar on the block')
		expectEq(Shotokan.EmblemSpec(), nil, 'no Jiberish talent-tree art here: the class\'s emblem (never the map\'s Retail ID 72)')
		expect(not HK_FindString(Shotokan.Lines(), 'not yet'), 'no "not yet" in the report')
		Choose('CLASSIC')
	end)

	test('3e WoW Forever: an unmapped class / tree - the same block in the plain frame, ElvUI\'s own power and class bar in the resource slot', function()
		Reset()
		OnTree('PALADIN', 3, { 'Holy', 'Protection', 'Retribution' })
		Choose('SHOTOKANSPLIT', true)
		expectEq(Shotokan.Active(), true, 'the block')
		expectEq(Shotokan.result, 'SHOWN', 'laid out: ' .. tostring(Shotokan.note) .. ' ' .. tostring(Shotokan.lastError))
		local art = Shotokan.Art()
		expectEq(art, nil, 'no BANZAI art for a Forever Paladin: the plain frame')
		expectEq(ns.Resource.State().mode, 'NORMAL', 'ElvUI\'s class bar in the resource slot')
		expect(HK_FindString(Shotokan.Lines(), 'ElvUI\'s own power bar in the resource slot'), 'said')
		Shotokan.Command('opacity 30')
		expectNear(Theme:DB().ghostOpacity, 0.3, 'the choices work')
		Choose('CLASSIC')
	end)
else
	test('SHOTOKAN: the block on ElvUI\'s Player frame - the health room exactly over ElvUF_Player, the resource bar on top, the emblem, the health frame; ElvUI\'s health bar invisible under it, its power bar too while BANZAI\'s bar owns the power; the resource bar\'s anchor on the block, its own mover not listed', function()
		Reset()
		local g = Choose('SHOTOKAN', true)
		expectEq(Split:ShotokanPlayer(), true, 'this session: the Shotokan Player')
		expectEq(Shotokan.Active(), true, 'the block')
		expectEq(Shotokan.result, 'SHOWN', 'laid out: ' .. tostring(Shotokan.note) .. ' ' .. tostring(Shotokan.lastError))
		local p = Point(Shotokan.root)
		expectEq(p[1] .. ' ' .. tostring(p[2] == player) .. ' ' .. p[3], 'CENTER true CENTER', 'the block hangs on ElvUF_Player')
		expect(Near(p[4], -g.wx) and Near(p[5], -g.wy), 'the health room\'s centre exactly on the frame\'s')
		expect(g.resY > g.emblemY and g.emblemY > g.frameY, 'top to bottom: resource bar, emblem, health frame')
		expect(Near(g.castY, g.emblemY), 'the cast bar in the emblem\'s slot')
		expect(Near(g.slot, math.max(g.emblem, g.castH)), 'the slot fits the emblem and the whole cast bar')
		expectEq(Shotokan.holder.emblem.shown, true, 'the emblem shown')
		expectEq(Shotokan.holder.ghost.shown, false, 'no ghost')
		expectEq(player.Health.alpha, 0, 'ElvUI\'s health bar invisible (alpha only: the frame keeps its clicks)')
		expectEq(Resource.active, true, 'BANZAI\'s class resource bar drawn')
		expectEq(player.Power.alpha, 0, 'ElvUI\'s power bar invisible: BANZAI\'s bar owns the power')
		expectEq(Resource.OwnsPower(), true, 'Resource.OwnsPower: the block\'s')
		local a = Point(Resource.anchor)
		expectEq(tostring(a[2] == Shotokan.root) .. ' ' .. tostring(Near(a[4], g.resX)) .. ' ' .. tostring(Near(a[5], g.resY)), 'true true true', 'the resource bar\'s anchor in the block\'s resource slot')
		expectEq(Shotokan.holdsResource, true, 'held by the block')
		expectEq(HK_MOVERS.toggles[#HK_MOVERS.toggles], 'off:' .. Resource.MOVER, 'its own mover not listed (ElvUI\'s "Player Frame" moves the block)')
		expectEq(Resource.moverShown, false, 'said so')
		expect(string.find(table.concat(Resource.Lines(), '\n'), 'Player Frame', 1, true), 'the resource report says where its place is')
		-- the fill: the frame's own inner channel (Arcane: a pip frame, its channel mask)
		expectEq(Shotokan.masked, true, 'the fill cut to the channel')
		expectEq(Shotokan.maskFile, 'mage-arcane-pipframe-channel', 'the frame\'s own mask')
		expectEq(Shotokan.holder.bar.value, 750, 'health into the bar')
		expectEq(Shotokan.holder.bar.max, 1000, 'its maximum')
		-- the login's ONE refresh: ElvUI makes the resource bar's mover then and puts the anchor on it (CreateMover) -
		-- the block takes it back at once, not at some later refresh
		Resource.moverMade = nil
		Resource:Refresh()
		expectEq(Point(Resource.anchor)[2], Shotokan.root, 'after ElvUI made the mover: the anchor on the block again')
		Choose('CLASSIC')
	end)

	test('SHOTOKAN GHOST: no emblem in the block - a large faded class emblem behind both bars (5 - 40 %), the cast bar in the slot; the opacity\'s bounds', function()
		Reset()
		Theme:DB().ghostOpacity = 0.25
		local g = Choose('GHOST', true)
		expectEq(Shotokan.result, 'SHOWN', 'laid out: ' .. tostring(Shotokan.note))
		expectEq(g.ghost and g.emblem, 0, 'no emblem between the bars')
		expect(Near(g.slot, g.castH), 'the slot is the cast bar\'s')
		expectEq(Shotokan.holder.emblem.shown, false, 'the emblem hidden')
		expectEq(Shotokan.holder.ghost.strata, 'BACKGROUND', 'the ghost under the bars')
		expectNear(Shotokan.opacity, 0.25, 'its opacity')
		if Shotokan.holder.ghost.shown then expectNear(Shotokan.holder.ghost.alpha, 0.25, 'drawn at it') end
		expectNear(Shotokan.ClampOpacity(0.01), 0.05, 'never under 5 %')
		expectNear(Shotokan.ClampOpacity(0.9), 0.4, 'never over 40 %')
		expectNear(Shotokan.ClampOpacity('x'), 0.15, 'not a number: the default')
		expectNear(Shotokan.ClampOpacity(0 / 0), 0.15, 'NaN: the default')
		Theme:DB().ghostOpacity = 7
		expectNear(Theme:DB().ghostOpacity, 0.4, 'the saved value brought into range (every read of the settings)')
		Choose('CLASSIC')
	end)

	test('SHOTOKAN SPLIT: one row - health frame left, the emblem the hub, the resource bar right; the cast bar above the row or below it (under the name line); the emblem never dims for a cast there', function()
		Reset()
		local g = Choose('SHOTOKANSPLIT', true)
		expectEq(Shotokan.result, 'SHOWN', 'laid out: ' .. tostring(Shotokan.note))
		expect(g.split, 'the row')
		expect(g.frameX < 0 and g.resX > 0, 'health left of the hub, resource right')
		expect(Near(g.emblemY, 0) and Near(g.frameY, 0) and Near(g.resY, 0), 'all on the row\'s centre line')
		expectEq(g.castPlace, 'ABOVE', 'the default: above the row')
		expect(g.castY - g.castH / 2 > g.top, 'above the row\'s top')
		local a = Point(Resource.anchor)
		expect(Near(a[4], g.resX) and Near(a[5], g.resY), 'the resource bar\'s anchor at the row\'s right end')
		Theme:DB().shotokanCast = 'BELOW'
		g = Choose('SHOTOKANSPLIT', true)
		expectEq(g.castPlace, 'BELOW', 'below')
		expect(g.castY + g.castH / 2 < g.bottom, 'under the row\'s foot')
		expect(g.castY + g.castH / 2 < g.bottom - g.labelDrop + 0.001 or g.castY + g.castH / 2 < g.bottom, 'and under the name line')
		-- a cast: the bar shows; the hub keeps its light
		expectEq(Shotokan.dims, false, 'the row never dims the emblem')
		HK_CASTS.player = { kind = 'cast', name = 'Arcane Blast', start = 1000, finish = 3000 }
		HK_NOW = 1.5
		expectEq(Shotokan.CastEvent('UNIT_SPELLCAST_START'), 'cast', 'a cast begins')
		expectEq(Shotokan.castBar.shown, true, 'the bamboo cast bar shows')
		expectEq(Shotokan.holder.emblem.alpha, 1, 'the emblem at full light')
		HK_CASTS.player = nil
		expectEq(Shotokan.CastEvent('UNIT_SPELLCAST_STOP'), 'idle', 'it ends')
		expectEq(Shotokan.castBar.shown, false, 'the bar goes')
		Choose('CLASSIC')
	end)

	test('SHOTOKAN: the emblem dims while the player casts (the cast bar in its slot) and comes back; SPLIT CAST BAR off - no bamboo bar on the block', function()
		Reset()
		Choose('SHOTOKAN', true)
		expectEq(Shotokan.dims, true, 'the vertical block dims')
		HK_CASTS.player = { kind = 'channel', name = 'Evocation', start = 1000, finish = 5000 }
		Shotokan.CastEvent('UNIT_SPELLCAST_CHANNEL_START')
		expectEq(Shotokan.emblemAlpha, Shotokan.CAST.dim, 'dimmed under the cast bar')
		expectEq(Shotokan.castBar.shown, true, 'the cast bar in the slot')
		HK_CASTS.player = nil
		Shotokan.CastEvent('UNIT_SPELLCAST_CHANNEL_STOP')
		expectEq(Shotokan.emblemAlpha, 1, 'back to full')
		Theme:DB().splitCastBar = false
		Choose('SHOTOKAN', true)
		expectEq(Shotokan.castBar, nil, 'no bamboo cast bar (ElvUI\'s own player cast bar, as the layer leaves it)')
		expect(string.find(table.concat(Shotokan.Lines(), '\n'), 'ElvUI\'s own player cast bar', 1, true), 'said so')
		Choose('CLASSIC')
	end)

	test('THE EMBLEM GAP (Shotokan Split): GAP - each frame\'s end at the emblem\'s edge; TOUCH - each frame\'s art against the emblem, measured in its own art (hub0 / hub1); no measure keeps the gap', function()
		Reset()
		local db = Theme:DB()
		local g = Choose('SHOTOKANSPLIT', true)
		local reachGap = Shotokan.EMBLEM / 2 * g.scale
		expectEq(Shotokan.EmblemGap(db), 'GAP', 'the default')
		expect(Near(Shotokan.Reach(db, g.scale, 'MAGE_ARCANE', 'right'), reachGap), 'GAP: the emblem\'s edge')
		local gapFrameX, gapResX = g.frameX, g.resX
		db.emblemGap = 'TOUCH'
		local art = ns.ShotokanArt.MAGE_ARCANE
		expect(Near(Shotokan.Reach(db, g.scale, 'MAGE_ARCANE', 'right'), art.hub1 * ns.ResourceArt.UNIT * g.scale), 'TOUCH: the health frame\'s right end measured (hub1)')
		expect(Near(Shotokan.Reach(db, g.scale, 'MAGE_ARCANE', 'left'), art.hub0 * ns.ResourceArt.UNIT * g.scale), 'TOUCH: the resource frame\'s left end measured (hub0)')
		expect(Near(Shotokan.Reach(db, g.scale, nil, 'left'), reachGap), 'no art: the gap')
		expect(Near(Shotokan.Reach(db, g.scale, 'NOT_AN_ART', 'left'), reachGap), 'no measure: the gap')
		g = Choose('SHOTOKANSPLIT', true)
		-- (Arcane's frame is asymmetric: the row draws the health frame mirrored, its left end - hub0 - at the hub)
		expectEq(g.mirrored, true, 'Arcane: the health frame mirrored')
		local hub = g.mirrored and art.hub0 or art.hub1
		expect(Near(g.frameX, -(hub * ns.ResourceArt.UNIT * g.scale) - g.frameW / 2), 'TOUCH: the health frame moved to touch')
		expect(not Near(g.frameX, gapFrameX) and not Near(g.resX, gapResX), 'both frames moved from the gap')
		expectEq(Shotokan.EmblemGap({ emblemGap = 'nonsense' }), 'GAP', 'anything else: the gap')
		Choose('CLASSIC')
	end)

	test('THE POWER STRIP\'S MODES in the block: inside the frame (nothing below), a small frame below (the block makes room under the resource bar), off', function()
		Reset()
		local db = Theme:DB()
		db.resourceStrip = 'INSIDE'
		local g = Choose('SHOTOKAN', true)
		expectEq(Resource.strip, true, 'Arcane: a pip row with its mana strip (BANZAI\'s bar owns the power)')
		expectEq(Resource.StripDrop(), 0, 'inside: nothing below the frame')
		local insideFrameY = g.frameY
		db.resourceStrip = 'BELOW'
		g = Choose('SHOTOKAN', true)
		local drop = Resource.StripDrop()
		expect(drop > 0, 'below: the small frame under the resource bar')
		expect(Near(g.frameY, insideFrameY - drop), 'the emblem and the health frame make room for it')
		g = Choose('SHOTOKANSPLIT', true)
		expect(Near(g.bottom, -math.max(g.frameH, g.resH, g.emblem) / 2 - drop), 'the row: its foot under the small frame')
		db.resourceStrip = 'OFF'
		g = Choose('SHOTOKAN', true)
		expectEq(Resource.StripDrop(), 0, 'off: none')
		expectEq(Resource.strip, false, 'no strip')
		expect(Near(g.frameY, insideFrameY), 'the block as with the strip inside')
		Choose('CLASSIC')
	end)

	test('the resource bar style Normal in a Shotokan layout: ElvUI\'s own power bar stands in the resource slot (visible), the block stays; secret health handed on unread', function()
		Reset()
		Theme:DB().resourceStyle = 'NORMAL'
		Choose('SHOTOKAN', true)
		expectEq(Resource.active, false, 'BANZAI\'s bar not drawn')
		expectEq(Shotokan.result, 'SHOWN', 'the block stays')
		expectEq(player.Power.alpha, 1, 'ElvUI\'s power bar visible in the slot')
		expectEq(player.Health.alpha, 0, 'ElvUI\'s health bar still under the block')
		expect(string.find(Shotokan.note, 'ElvUI\'s own power bar', 1, true), 'said so')
		local secret, top = HK_Secret('health'), HK_Secret('max')
		HK_RES.health, HK_RES.healthMax = secret, top
		Shotokan.Update()
		expectEq(Shotokan.holder.bar.value, secret, 'the secret value into the bar, unread')
		expectEq(Shotokan.holder.bar.max, top, 'its maximum too')
		expectEq(Shotokan.holder.valueText.text, '', 'no number BANZAI cannot read')
		HK_RES.health, HK_RES.healthMax = 750, 1000
		Choose('CLASSIC')
	end)

	test('ALL FIVE LAYOUTS AND BACK (Banzai Art): CLASSIC -> SPLIT -> SHOTOKAN -> GHOST -> SHOTOKAN SPLIT -> CLASSIC - ElvUI\'s Player visuals, the resource bar\'s anchor and mover given back exactly; in combat the block waits for its end', function()
		Reset()
		Choose('CLASSIC')
		expectEq(Shotokan.shown, false, 'CLASSIC: no block')
		Choose('SPLIT', false)
		expectEq(Split:Session() and not Split:ShotokanPlayer(), true, 'SPLIT: the split session, no Shotokan Player')
		expectEq(Shotokan.shown, false, 'no block')
		for _, style in ipairs({ 'SHOTOKAN', 'GHOST', 'SHOTOKANSPLIT' }) do
			Choose(style, true)
			expectEq(Shotokan.result .. ' ' .. tostring(Shotokan.holdsResource) .. ' ' .. tostring(player.Health.alpha), 'SHOWN true 0', style .. ': the block')
		end
		Choose('CLASSIC')
		expectEq(Shotokan.shown, false, 'CLASSIC again: no block')
		expectEq(Shotokan.root.shown, false, 'its root hidden')
		expectEq(tostring(player.Health.alpha) .. ' ' .. tostring(player.Power.alpha), '1 1', 'ElvUI\'s health and power bars visible again')
		expectEq(Shotokan.holdsResource, false, 'the resource bar\'s anchor let go ...')
		expectEq(Point(Resource.anchor)[2], _G[Resource.MOVER], '... back on its own mover')
		expectEq(HK_MOVERS.toggles[#HK_MOVERS.toggles], 'on:' .. Resource.MOVER, 'its mover listed again')
		-- a Shotokan layout chosen without its layer (before the reload): no block, said why
		Choose('SHOTOKAN', false)
		expectEq(Shotokan.Active(), false, 'chosen, the profile not yet laid out for it')
		expect(string.find(table.concat(Shotokan.Lines(), '\n'), 'a reload builds it', 1, true), 'a reload builds it')
		-- in combat: the block waits
		Choose('CLASSIC')
		HK_IN_COMBAT = true
		Theme:DB().frameStyle = 'SHOTOKAN'
		Profile(true)
		Split.session = nil
		expectEq(Shotokan:Refresh(), false, 'in combat: nothing built or placed')
		expectEq(Shotokan.shown, false, 'not yet')
		HK_IN_COMBAT = false
		HK_Fire('PLAYER_REGEN_ENABLED')
		expectEq(Shotokan.shown, true, 'when combat ends: laid out')
		Choose('CLASSIC')
	end)

	test('the choices and /banzai frame opacity | castbar | emblem: each kept in range through Banzai Art, the block follows; a word that is not one is nobody\'s; the report', function()
		Reset()
		Choose('GHOST', true)
		local lines = table.concat(Shotokan.Command('opacity 30'), '\n')
		expectNear(Theme:DB().ghostOpacity, 0.3, 'opacity 30 %')
		expectNear(Shotokan.opacity, 0.3, 'the ghost follows at once')
		expect(string.find(lines, 'ghost opacity: 30 %', 1, true), 'the report')
		Shotokan.Command('opacity 99')
		expectNear(Theme:DB().ghostOpacity, 0.4, 'the nearest bound')
		Shotokan.Command('opacity 2%')
		expectNear(Theme:DB().ghostOpacity, 0.05, 'the lower bound')
		lines = table.concat(Shotokan.Command('castbar below'), '\n')
		expectEq(Theme:DB().shotokanCast, 'BELOW', 'castbar below')
		expect(string.find(lines, 'kept for Shotokan Split', 1, true), 'outside Shotokan Split: kept for it')
		Shotokan.Command('emblem touching')
		expectEq(Theme:DB().emblemGap, 'TOUCH', 'emblem touching')
		Shotokan.Command('emblem gap')
		expectEq(Theme:DB().emblemGap, 'GAP', 'emblem gap')
		expectEq(Shotokan.Command('castbar sideways'), nil, 'not a place: nobody\'s')
		expectEq(Shotokan.Command('emblem'), nil, 'no word: nobody\'s')
		expectEq(Shotokan.Choose('shotokanCast', 'LEFT'), false, 'Choose: only the places')
		expectEq(Shotokan.Choose('notAKey', 1), false, 'only its keys')
		local report = table.concat(Shotokan.Lines(), '\n')
		expect(string.find(report, 'Player layout: SHOTOKAN GHOST', 1, true), 'the layout')
		expect(string.find(report, 'power: BANZAI\'s class resource bar', 1, true), 'whose power')
		Choose('CLASSIC')
	end)
end
