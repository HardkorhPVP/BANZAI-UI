--[[
	BANZAI - Resource.lua  (Banzai Art)
	Part of BANZAI UI. Credits and notices: the docs folder of the Banzai addon.

	1.6.0-dev (part 3a): THE CLASS RESOURCE BAR of BANZAI UI - EllesmereUI edition 1.1.2 (its Resource.lua), on ElvUI.
	Every specialisation (13 classes, 40 specialisations) has ONE rule and its own art: the 40 art keys and the sprites
	of Darren's approved 35-item list (ResourceArt.lua, ShotokanArt.lua and media\BanzaiResource\ are byte-for-byte
	copies of the EllesmereUI edition's). Every frame is the Arcane reference's size (446 x 99 texels); an empty bar
	shows its own fill dim, never flat black; the number stands at the bar's outer end.

	Two styles (resourceStyle, per character, carried by Character Sync like every Banzai Art setting):
	  BANZAI custom   BANZAI draws this character's class resource itself, on frames of its own. ElvUI's own class
	                  bar on ElvUF_Player (ClassPower; Runes for a Death Knight, Stagger for a Brewmaster) is switched
	                  off the way ElvUI's own "Class Bar: Enable" does it - ElvUF_Player.USE_CLASSBAR false, then ElvUI's
	                  own UF:Configure_ClassBar - and given back the same way (ElvUI's own setting, which BANZAI never
	                  writes). Nothing of ElvUI's profile is written.
	  Normal          ElvUI's own class bar, exactly as the profile has it.
	ElvUI's class bar comes back whenever BANZAI's bar is not drawn: style Normal, the class switched off, a rule
	without a BANZAI bar, a value the client withholds, the BANZAI profile not active, WoW Forever.

	Every specialisation has exactly ONE rule (Resource.SPECS; Resource.CLASS_DEFAULT without a specialisation), and
	every rule names its ART (rule.art: a key of ResourceArt.arts):
	  PIPS     a class resource the client counts: an empty frame and one sprite per point, as many as the live
	           maximum, evenly across the frame
	  SKIN     the specialisation's art around a bar value (the primary power; Brewmaster: Stagger)
	  NORMAL   ElvUI's own class bar: a character without a specialisation whose class has no one bar (Mage, Monk,
	           Priest), and a class BANZAI does not know
	A rule may carry ONE fallback rule (Frost Mage: Icicles as pips, else the same frame around Mana; Brewmaster:
	Stagger, else the same frame around the primary power), taken when the first value is withheld.

	Secret values (Midnight). A resource value is read in ONE place (the READERS below, each call protected) and goes
	straight to a status bar widget, unread: no comparison, no branch, no arithmetic, no text, no stored copy. A pip is
	a status bar from (i - 1) to i that is handed the whole value, so the client fills it. Only what the client hands
	out as plain numbers is calculated with (rune cooldowns, the essence timer), and only after it was checked not to
	be secret. A value the client withholds is a clean fall back: the rule's own fallback, else ElvUI's class bar.

	Frames: BANZAI's own, plain, mouse-disabled; built, sized and laid out out of combat only. In combat only values,
	alpha and textures of BANZAI's own frames change; ElvUI's class bar is switched out of combat only. A
	specialisation change lays the bar out again without a reload (in combat: when combat ends). The place is ElvUI's
	own mover "BANZAI Class Resource" (E:CreateMover; /moveui).

	WoW Forever (1.6.0 part 3e): by CLASS + TALENT TREE (Resource.FOREVER below). A bar is drawn only where the class
	and its leading talent tree leave no doubt which resource the game shows and BANZAI's art is drawn for that
	resource; every other class / tree keeps ElvUI's own class bar and the report says why. Nothing is guessed.
]]
local _, ns = ...
local Theme, Art = ns.Theme, ns.ResourceArt

local Resource = {}
ns.Resource = Resource
if ns.Compat then ns.Compat.Resource = Resource end -- BANZAI's settings and /banzai talk to it through Banzai Art

local PIPS, SKIN, NORMAL = 'PIPS', 'SKIN', 'NORMAL'
Resource.PIPS, Resource.SKIN, Resource.NORMAL = PIPS, SKIN, NORMAL
Resource.MOVER = 'BANZAI_ClassResourceMover'
Resource.MOVER_LABEL = 'BANZAI Class Resource'
Resource.MAX_PIPS = 10
Resource.TICK = 0.05
-- the client's power type numbers (Enum.PowerType)
Resource.POWER = { COMBO = 4, RUNES = 5, SOUL_SHARDS = 7, HOLY_POWER = 9, CHI = 12, ARCANE_CHARGES = 16, ESSENCE = 19 }
Resource.SPELLS = { soulFragments = 228477, maelstromWeapon = 344179, ragingMaelstrom = 384143, icicles = 205473 }
-- an empty pip and the empty part of a skin: the same sprite DIMMED IN ITS OWN COLOURS (never grey, never flat black);
-- a pip art with an empty sprite of its own (art.pips.empty) shows that one as it is
Resource.EMPTY = { shade = 0.5, alpha = 0.9, skin = 0.35, regen = 0.55 }

-- the choices (Theme.DEFAULTS holds their defaults: the EllesmereUI edition's)
Resource.STYLES = { CUSTOM = { label = 'BANZAI custom' }, NORMAL = { label = 'Normal' } }
Resource.STYLE_ORDER = { 'CUSTOM', 'NORMAL' }
-- the scale: { min, max, default, step } (50 - 200 %)
Resource.SCALE = { 0.5, 2, 1, 0.05 }
-- the size presets: { word of the slash command, label, scale }
Resource.PRESETS = { { 'small', 'Small (75 %)', 0.75 }, { 'normal', 'Normal (100 %)', 1 }, { 'large', 'Large (125 %)', 1.25 }, { 'huge', 'Huge (150 %)', 1.5 } }
-- the classes with a switch of their own (Priest has none and follows the style), { class, setting, label }
Resource.CLASSES = {
	{ 'DEATHKNIGHT', 'resourceDeathKnight', 'Death Knight' }, { 'DEMONHUNTER', 'resourceDemonHunter', 'Demon Hunter' }, { 'DRUID', 'resourceDruid', 'Druid' },
	{ 'EVOKER', 'resourceEvoker', 'Evoker' }, { 'HUNTER', 'resourceHunter', 'Hunter' }, { 'MAGE', 'resourceMage', 'Mage' }, { 'MONK', 'resourceMonk', 'Monk' },
	{ 'PALADIN', 'resourcePaladin', 'Paladin' }, { 'ROGUE', 'resourceRogue', 'Rogue' }, { 'SHAMAN', 'resourceShaman', 'Shaman' }, { 'WARLOCK', 'resourceWarlock', 'Warlock' },
	{ 'WARRIOR', 'resourceWarrior', 'Warrior' },
}
Resource.CLASS_LABEL = { PRIEST = 'Priest' }
-- the colour of a power by the client's own token (UnitPowerType), light enough to read on the dark trough
Resource.POWER_COLORS = {
	MANA = { 0.25, 0.52, 1.00 }, RAGE = { 0.90, 0.16, 0.16 }, FOCUS = { 1.00, 0.55, 0.25 }, ENERGY = { 1.00, 0.90, 0.25 },
	RUNIC_POWER = { 0.00, 0.82, 1.00 }, LUNAR_POWER = { 0.45, 0.62, 1.00 }, MAELSTROM = { 0.00, 0.60, 1.00 },
	INSANITY = { 0.66, 0.32, 0.98 }, FURY = { 0.82, 0.30, 0.98 }, PAIN = { 1.00, 0.61, 0.00 }, STAGGER = { 0.52, 0.95, 0.52 },
}
Resource.TROUGH = { 0.035, 0.050, 0.045 }
-- BANZAI's own place, until it is moved with ElvUI's movers: centred over the Player frame, this far above it
Resource.PLACE = { above = 28, bottom = 290 }

local function P(class, name, art, source, resource, max, power, verify, fallback)
	return { class = class, name = name, art = art, treatment = PIPS, source = source, resource = resource, max = max, power = power, verify = verify, fallback = fallback }
end
local function S(class, name, art, resource, verify, source, fallback)
	return { class = class, name = name, art = art, treatment = SKIN, source = source or 'primary', resource = resource, verify = verify, fallback = fallback }
end
local function N(class, name, resource, why)
	return { class = class, name = name, treatment = NORMAL, resource = resource, why = why }
end
local POWER = Resource.POWER
Resource.SPECS = {
	[250] = P('DEATHKNIGHT', 'Blood', 'DEATHKNIGHT_BLOOD', 'runes', 'Runes', 6), [251] = P('DEATHKNIGHT', 'Frost', 'DEATHKNIGHT_FROST', 'runes', 'Runes', 6),
	[252] = P('DEATHKNIGHT', 'Unholy', 'DEATHKNIGHT_UNHOLY', 'runes', 'Runes', 6),
	[577] = S('DEMONHUNTER', 'Havoc', 'DEMONHUNTER_HAVOC', 'Fury'),
	[581] = P('DEMONHUNTER', 'Vengeance', 'DEMONHUNTER_VENGEANCE', 'fragments', 'Soul Fragments', 6, nil, 'the count is a secret value: it is handed to the pips unread'),
	[1480] = S('DEMONHUNTER', 'Devourer', 'DEMONHUNTER_DEVOURER', 'Fury', 'which value this specialisation\'s bar should show'),
	[102] = S('DRUID', 'Balance', 'DRUID_BALANCE', 'Astral Power'), [103] = P('DRUID', 'Feral', 'DRUID_FERAL', 'power', 'Combo Points', 5, POWER.COMBO),
	[104] = S('DRUID', 'Guardian', 'DRUID_GUARDIAN', 'Rage (Mana out of Bear Form)', 'the art is the Feral frame with its claws covered: no Guardian bar was drawn'),
	[105] = S('DRUID', 'Restoration', 'DRUID_RESTORATION', 'Mana'),
	[1467] = P('EVOKER', 'Devastation', 'EVOKER_DEVASTATION', 'essence', 'Essence', 5, POWER.ESSENCE), [1468] = P('EVOKER', 'Preservation', 'EVOKER_PRESERVATION', 'essence', 'Essence', 5, POWER.ESSENCE),
	[1473] = P('EVOKER', 'Augmentation', 'EVOKER_AUGMENTATION', 'essence', 'Essence', 5, POWER.ESSENCE),
	[253] = S('HUNTER', 'Beast Mastery', 'HUNTER_BEASTMASTERY', 'Focus'), [254] = S('HUNTER', 'Marksmanship', 'HUNTER_MARKSMANSHIP', 'Focus'), [255] = S('HUNTER', 'Survival', 'HUNTER_SURVIVAL', 'Focus'),
	[62] = P('MAGE', 'Arcane', 'MAGE_ARCANE', 'power', 'Arcane Charges', 4, POWER.ARCANE_CHARGES),
	[63] = S('MAGE', 'Fire', 'MAGE_FIRE', 'Mana'),
	[64] = P('MAGE', 'Frost', 'MAGE_FROST', 'icicles', 'Icicles', 5, nil, 'Icicles are an aura (205473); whether the client hands it out in combat',
		S('MAGE', 'Frost', 'MAGE_FROST', 'Mana')),
	[268] = S('MONK', 'Brewmaster', 'MONK_BREWMASTER', 'Stagger', 'Stagger against maximum health; both can be secret and are handed on unread', 'stagger',
		S('MONK', 'Brewmaster', 'MONK_BREWMASTER', 'Energy')),
	[270] = S('MONK', 'Mistweaver', 'MONK_MISTWEAVER', 'Mana'),
	[269] = P('MONK', 'Windwalker', 'MONK_WINDWALKER', 'power', 'Chi', 5, POWER.CHI),
	[65] = P('PALADIN', 'Holy', 'PALADIN_HOLY', 'power', 'Holy Power', 5, POWER.HOLY_POWER), [66] = P('PALADIN', 'Protection', 'PALADIN_PROTECTION', 'power', 'Holy Power', 5, POWER.HOLY_POWER),
	[70] = P('PALADIN', 'Retribution', 'PALADIN_RETRIBUTION', 'power', 'Holy Power', 5, POWER.HOLY_POWER),
	[256] = S('PRIEST', 'Discipline', 'PRIEST_DISCIPLINE', 'Mana'), [257] = S('PRIEST', 'Holy', 'PRIEST_HOLY', 'Mana'),
	[258] = S('PRIEST', 'Shadow', 'PRIEST_SHADOW', 'Insanity'),
	[259] = P('ROGUE', 'Assassination', 'ROGUE_ASSASSINATION', 'power', 'Combo Points', 5, POWER.COMBO), [260] = P('ROGUE', 'Outlaw', 'ROGUE_OUTLAW', 'power', 'Combo Points', 5, POWER.COMBO),
	[261] = P('ROGUE', 'Subtlety', 'ROGUE_SUBTLETY', 'power', 'Combo Points', 5, POWER.COMBO),
	[262] = S('SHAMAN', 'Elemental', 'SHAMAN_ELEMENTAL', 'Maelstrom'),
	[263] = P('SHAMAN', 'Enhancement', 'SHAMAN_ENHANCEMENT', 'maelstromWeapon', 'Maelstrom Weapon', 5, nil, 'the buff is read itself; 10 with Raging Maelstrom'),
	[264] = S('SHAMAN', 'Restoration', 'SHAMAN_RESTORATION', 'Mana'),
	[265] = P('WARLOCK', 'Affliction', 'WARLOCK_AFFLICTION', 'shards', 'Soul Shards', 5, POWER.SOUL_SHARDS), [266] = P('WARLOCK', 'Demonology', 'WARLOCK_DEMONOLOGY', 'shards', 'Soul Shards', 5, POWER.SOUL_SHARDS),
	[267] = P('WARLOCK', 'Destruction', 'WARLOCK_DESTRUCTION', 'shards', 'Soul Shards', 5, POWER.SOUL_SHARDS, 'shard fragments fill the next shard (the raw value in tenths)'),
	[71] = S('WARRIOR', 'Arms', 'WARRIOR_ARMS', 'Rage'), [72] = S('WARRIOR', 'Fury', 'WARRIOR_FURY', 'Rage'), [73] = S('WARRIOR', 'Protection', 'WARRIOR_PROTECTION', 'Rage'),
}
Resource.SPEC_ORDER = { 250, 251, 252, 577, 581, 1480, 102, 103, 104, 105, 1467, 1468, 1473, 253, 254, 255, 62, 63, 64, 268, 270, 269, 65, 66, 70, 256, 257, 258, 259, 260, 261, 262, 263, 264, 265, 266, 267, 71, 72, 73 }
-- a character without a specialisation yet: the class's own rule (the art of the specialisation that shows the same
-- resource); Mage, Monk and Priest have no one bar and keep ElvUI's own until they have a specialisation
Resource.CLASS_DEFAULT = {
	DEATHKNIGHT = P('DEATHKNIGHT', '-', 'DEATHKNIGHT_FROST', 'runes', 'Runes', 6), DEMONHUNTER = S('DEMONHUNTER', '-', 'DEMONHUNTER_HAVOC', 'Fury'),
	DRUID = S('DRUID', '-', 'DRUID_RESTORATION', 'Mana'),
	EVOKER = P('EVOKER', '-', 'EVOKER_DEVASTATION', 'essence', 'Essence', 5, POWER.ESSENCE), HUNTER = S('HUNTER', '-', 'HUNTER_MARKSMANSHIP', 'Focus'), MAGE = N('MAGE', '-', 'Mana', 'no specialisation: no one Mage bar'),
	MONK = N('MONK', '-', 'Energy', 'no specialisation: no one Monk bar'), PALADIN = P('PALADIN', '-', 'PALADIN_RETRIBUTION', 'power', 'Holy Power', 5, POWER.HOLY_POWER),
	PRIEST = N('PRIEST', '-', 'Mana', 'no specialisation: no one Priest bar'), ROGUE = P('ROGUE', '-', 'ROGUE_ASSASSINATION', 'power', 'Combo Points', 5, POWER.COMBO),
	SHAMAN = S('SHAMAN', '-', 'SHAMAN_RESTORATION', 'Mana'),
	WARLOCK = P('WARLOCK', '-', 'WARLOCK_AFFLICTION', 'shards', 'Soul Shards', 5, POWER.SOUL_SHARDS), WARRIOR = S('WARRIOR', '-', 'WARRIOR_ARMS', 'Rage'),
}
Resource.UNKNOWN = N('?', '-', '-', 'this class has no BANZAI bar')

-- WOW FOREVER (1.6.0 part 3e): the 12.1 engine with the original game's classes and content. No specialisations:
-- talent trees (shared/Flavor.lua), the player's tree being the one with the most committed points (a tie or no
-- points: none), and no game role. A tree is named by its POSITION in the game's own order - the original game's
-- (Druid: Balance 1, Feral Combat 2, Restoration 3, as the installed client showed it: docs/FOREVER-PROOF-1.md).
-- A bar only where the class and the tree leave no doubt which resource the game shows, and the art is drawn for it:
--   WARRIOR  every tree: Rage (a Forever Warrior has no mana or energy - public ElvUI 16.04 gives every Forever class
--            but the Warrior its energy / mana tick) - the tree's own Rage art (Arms, Fury, Protection)
--   ROGUE    every tree: Combo Points, read the way public ElvUI 16.04 reads them on Forever (GetComboPoints of the
--            player on the target) - Assassination, Combat (the Outlaw art), Subtlety
--   DRUID    Feral Combat (2): Combo Points, the same reading; Restoration (3): its Mana art around the primary power
--   MAGE     Fire (2), Frost (3): their Mana art around the primary power (Frost's is Retail's own fallback frame)
--   PRIEST   Discipline (1), Holy (2): their Mana art
--   SHAMAN   Restoration (3): its Mana art
-- NOT MAPPED - ElvUI's own class bar: Arcane Mage (its art is an Arcane Charges row), Shadow Priest (Insanity art),
-- Balance Druid (Astral Power art), Elemental / Enhancement Shaman (Maelstrom art), Paladin (Holy Power art),
-- Warlock (Soul Shard art), Hunter (Focus art). Death Knight, Demon Hunter, Evoker and Monk are not Forever classes.
-- No leading tree: Warrior and Rogue keep their one resource (FOREVER_CLASS); every other class ElvUI's bar.
-- The map's values are the Retail specialisation whose art (and frame measure, ShotokanArt) the tree draws.
Resource.FOREVER = {
	WARRIOR = { [1] = 71, [2] = 72, [3] = 73 }, ROGUE = { [1] = 259, [2] = 260, [3] = 261 }, DRUID = { [2] = 103, [3] = 105 },
	MAGE = { [2] = 63, [3] = 64 }, PRIEST = { [1] = 256, [2] = 257 }, SHAMAN = { [3] = 264 },
}
local function C(class, name, art) return P(class, name, art, 'combo', 'Combo Points', 5, POWER.COMBO) end
Resource.FOREVER_RULES = {
	[71] = S('WARRIOR', 'Arms', 'WARRIOR_ARMS', 'Rage'), [72] = S('WARRIOR', 'Fury', 'WARRIOR_FURY', 'Rage'), [73] = S('WARRIOR', 'Protection', 'WARRIOR_PROTECTION', 'Rage'),
	[259] = C('ROGUE', 'Assassination', 'ROGUE_ASSASSINATION'), [260] = C('ROGUE', 'Combat', 'ROGUE_OUTLAW'), [261] = C('ROGUE', 'Subtlety', 'ROGUE_SUBTLETY'),
	[103] = C('DRUID', 'Feral Combat', 'DRUID_FERAL'), [105] = S('DRUID', 'Restoration', 'DRUID_RESTORATION', 'Mana'),
	[63] = S('MAGE', 'Fire', 'MAGE_FIRE', 'Mana'), [64] = S('MAGE', 'Frost', 'MAGE_FROST', 'Mana'),
	[256] = S('PRIEST', 'Discipline', 'PRIEST_DISCIPLINE', 'Mana'), [257] = S('PRIEST', 'Holy', 'PRIEST_HOLY', 'Mana'),
	[264] = S('SHAMAN', 'Restoration', 'SHAMAN_RESTORATION', 'Mana'),
}
Resource.FOREVER_CLASS = { WARRIOR = S('WARRIOR', '-', 'WARRIOR_ARMS', 'Rage'), ROGUE = C('ROGUE', '-', 'ROGUE_ASSASSINATION') }
Resource.FOREVER_NO_TREE = N('?', '-', '-', 'WoW Forever: no leading talent tree yet (a tie or no points spent), and this class\'s resource depends on its tree')
Resource.FOREVER_UNMAPPED = N('?', '-', '-', 'WoW Forever: no BANZAI bar for this class and talent tree - BANZAI has no art drawn for the resource it shows there')

-- the client's own token of each specialisation's primary power (and of a class without one): the colour of the
-- clean skin bar and of the strip when the client does not name the token itself (a Druid's form does)
Resource.SPEC_POWER = {
	[250] = 'RUNIC_POWER', [251] = 'RUNIC_POWER', [252] = 'RUNIC_POWER', [577] = 'FURY', [581] = 'FURY', [1480] = 'FURY',
	[102] = 'LUNAR_POWER', [103] = 'ENERGY', [104] = 'RAGE', [105] = 'MANA', [1467] = 'MANA', [1468] = 'MANA', [1473] = 'MANA',
	[253] = 'FOCUS', [254] = 'FOCUS', [255] = 'FOCUS', [62] = 'MANA', [63] = 'MANA', [64] = 'MANA',
	[268] = 'ENERGY', [270] = 'MANA', [269] = 'ENERGY', [65] = 'MANA', [66] = 'MANA', [70] = 'MANA',
	[256] = 'MANA', [257] = 'MANA', [258] = 'INSANITY', [259] = 'ENERGY', [260] = 'ENERGY', [261] = 'ENERGY',
	[262] = 'MAELSTROM', [263] = 'MANA', [264] = 'MANA', [265] = 'MANA', [266] = 'MANA', [267] = 'MANA',
	[71] = 'RAGE', [72] = 'RAGE', [73] = 'RAGE',
}
Resource.CLASS_POWER = { DEATHKNIGHT = 'RUNIC_POWER', DEMONHUNTER = 'FURY', DRUID = 'MANA', EVOKER = 'MANA', HUNTER = 'FOCUS', MAGE = 'MANA', MONK = 'ENERGY',
	PALADIN = 'MANA', PRIEST = 'MANA', ROGUE = 'ENERGY', SHAMAN = 'MANA', WARLOCK = 'MANA', WARRIOR = 'RAGE' }

-- THE FRAME AROUND A BAR: the specialisation's frame art, or the neutral BANZAI frame (a dark trough in BANZAI's
-- gradient border). NEUTRAL: its size in texels and its border; FRAME: trough - a health trough lower than this
-- cannot hold a readable value; crisp - the art is never drawn at more screen pixels a texel than this; UNCLEAN: art
-- keys whose frame reads wrong around a clean fill (none)
Resource.NEUTRAL = { w = 448, h = 60, edge = 6, line = 1.5 }
Resource.FRAME = { trough = 24, crisp = 1.5 }
Resource.UNCLEAN = {}

local function IsSecret(value)
	return (issecretvalue and issecretvalue(value)) and true or false
end
Resource.IsSecret = IsSecret

local function Engine()
	local engine = _G.ElvUI
	return engine and engine[1]
end

-- BANZAI's look is on (the BANZAI ElvUI profile is this character's)
local function Active()
	local compat = ns.Compat
	return (compat and compat.Active and compat.Active()) and true or false
end

local function Forever() return (ns.Flavor and ns.Flavor.IsForever and ns.Flavor.IsForever()) and true or false end
Resource.Forever = Forever

-- 1.6.0 (part 3e): the bar serves Retail and WoW Forever (there by class + talent tree: Resource.FOREVER)
function Resource.Supported()
	return true
end

-- The ONE rule of a class and specialisation. WoW Forever: specID is the map's value for the leading tree, false for
-- a leading tree the map does not name, nil without a leading tree (Resource.Player).
function Resource.Rule(class, specID)
	if Forever() then
		local rule = specID and Resource.FOREVER_RULES[specID]
		if rule and rule.class == class then return rule end
		if specID == nil and Resource.FOREVER_CLASS[class] then return Resource.FOREVER_CLASS[class] end
		return (specID == nil) and Resource.FOREVER_NO_TREE or Resource.FOREVER_UNMAPPED
	end
	local rule = Resource.SPECS[specID]
	if rule and rule.class == class then return rule end
	return Resource.CLASS_DEFAULT[class] or Resource.UNKNOWN
end

-- the setting that switches a class (nil: Priest, which has no switch of its own, and an unknown class)
function Resource.ClassKey(class)
	for _, row in ipairs(Resource.CLASSES) do
		if row[1] == class then return row[2], row[3] end
	end
	return nil, Resource.CLASS_LABEL[class]
end

-- The player's class and specialisation ID. WoW Forever (part 3e): the leading talent tree instead (Resource.tree:
-- { index, name } or nil) and, for the specialisation, the map's value for that class and tree position, false where
-- the map names none, nil without a leading tree. The client's selected "specialisation" there is a starter ID and is
-- never read.
function Resource.Player()
	local class, specID
	if UnitClass then
		local _, token = UnitClass('player')
		if type(token) == 'string' and not IsSecret(token) then class = token end
	end
	if Forever() then
		local tree = ns.Flavor.TalentTree and ns.Flavor.TalentTree() or nil
		Resource.tree = tree and { index = tree.index, name = tree.name } or nil
		if not (tree and type(tree.index) == 'number') then return class, nil end
		local map = class and Resource.FOREVER[class]
		return class, (map and map[tree.index]) or false
	end
	local index = GetSpecialization and GetSpecialization()
	if type(index) == 'number' and not IsSecret(index) then
		local info = (_G.C_SpecializationInfo and _G.C_SpecializationInfo.GetSpecializationInfo) or _G.GetSpecializationInfo
		if type(info) == 'function' then
			local ok, id = pcall(info, index)
			if ok and type(id) == 'number' and not IsSecret(id) then specID = id end
		end
	end
	return class, specID
end

-- the scale: 50 - 200 %. Anything that is not a number is the default; a number outside is the nearest bound.
function Resource.ClampScale(value)
	local L = Resource.SCALE
	if type(value) ~= 'number' or value ~= value then return L[3] end
	if value < L[1] then return L[1] end
	if value > L[2] then return L[2] end
	return value
end

---------------------------------------------------------------------------
-- reading: the one guarded path
---------------------------------------------------------------------------
local function Plain(value) return type(value) == 'number' and not IsSecret(value) end
-- a value a status bar can be handed: a plain number, or a secret one (never looked at)
local function Usable(value) return IsSecret(value) or type(value) == 'number' end
local function Fn(name)
	local fn = _G[name]
	return (type(fn) == 'function') and fn or nil
end

local READERS = {}
-- a counted power: the value for the pips, the live maximum when the client says it in plain numbers
function READERS.power(rule)
	local power, powerMax = Fn('UnitPower'), Fn('UnitPowerMax')
	if not (power and powerMax) then return nil, 'the client has no UnitPower' end
	local value = power('player', rule.power)
	if not Usable(value) then return nil, 'no value' end
	local max = powerMax('player', rule.power)
	if not Plain(max) or max < 1 then max = rule.max end
	return { value = value, max = max, per = 1 }
end
-- WoW Forever (part 3e): Combo Points as public ElvUI 16.04 reads them on that client - the player's points on the
-- target (GetComboPoints), handed to the pips unread; the live maximum when the client says it plainly, else 5
function READERS.combo(rule)
	local points = Fn('GetComboPoints')
	if not points then return nil, 'the client has no GetComboPoints' end
	local value = points('player', 'target')
	if value == nil then value = 0 end -- no target: no points
	if not Usable(value) then return nil, 'no value' end
	local powerMax = Fn('UnitPowerMax')
	local max = powerMax and powerMax('player', rule.power) or nil
	if not Plain(max) or max < 1 then max = rule.max end
	return { value = value, max = max, per = 1 }
end
-- Soul Shards: Destruction counts in tenths (the raw value), so a fragment fills part of the next shard
function READERS.shards(rule, specID)
	local data, why = READERS.power(rule)
	if not data then return nil, why end
	if specID == 267 then
		local raw = Fn('UnitPower')('player', rule.power, true)
		if Usable(raw) then data.value, data.per = raw, 10 end
	end
	return data
end
-- Essence: the pips, and for the next one the client's own regeneration rate (a plain number, or no timer)
function READERS.essence(rule)
	local data, why = READERS.power(rule)
	if not data then return nil, why end
	local regen = Fn('GetPowerRegenForPowerType')
	local rate = regen and regen(rule.power) or nil
	if Plain(rate) and rate > 0 then data.tick = 1 / rate end
	if Plain(data.value) then data.count = data.value end
	return data
end
-- Vengeance: the Soul Fragment count is a secret value (C_Spell.GetSpellCastCount of Soul Cleave's spell)
function READERS.fragments(rule)
	local count = _G.C_Spell and _G.C_Spell.GetSpellCastCount
	if type(count) ~= 'function' then return nil, 'the client has no C_Spell.GetSpellCastCount' end
	local value = count(Resource.SPELLS.soulFragments)
	if not Usable(value) then return nil, 'no value' end
	return { value = value, max = rule.max, per = 1 }
end
-- Enhancement: Maelstrom Weapon stacks, the buff itself (its applications go to the pips unread; no buff: none)
function READERS.maelstromWeapon(rule)
	local aura = _G.C_UnitAuras and _G.C_UnitAuras.GetPlayerAuraBySpellID
	if type(aura) ~= 'function' then return nil, 'the client has no C_UnitAuras.GetPlayerAuraBySpellID' end
	local data = aura(Resource.SPELLS.maelstromWeapon)
	local value = 0
	if type(data) == 'table' then value = data.applications end
	if not Usable(value) then return nil, 'no value' end
	local known = _G.C_SpellBook and _G.C_SpellBook.IsSpellKnown
	local max = (type(known) == 'function' and known(Resource.SPELLS.ragingMaelstrom) == true) and 10 or rule.max
	return { value = value, max = max, per = 1 }
end
-- Frost Mage: Icicles are an aura (the player's aura 205473, its applications); the count goes to the pips unread.
-- No aura: no Icicles. No such call: withheld.
function READERS.icicles(rule)
	local aura = _G.C_UnitAuras and _G.C_UnitAuras.GetPlayerAuraBySpellID
	if type(aura) ~= 'function' then return nil, 'the client has no C_UnitAuras.GetPlayerAuraBySpellID' end
	local data = aura(Resource.SPELLS.icicles)
	local value = 0
	if type(data) == 'table' then
		local count = data.applications
		if Usable(count) then value = count end
	end
	return { value = value, max = rule.max, per = 1 }
end
-- Brewmaster: Stagger against maximum health, both handed to the status bar as they are (either can be secret)
function READERS.stagger()
	local stagger, healthMax = Fn('UnitStagger'), Fn('UnitHealthMax')
	if not (stagger and healthMax) then return nil, 'the client has no UnitStagger' end
	local value, max = stagger('player'), healthMax('player')
	if not (Usable(value) and Usable(max)) then return nil, 'no value' end
	return { value = value, top = max }
end
-- Death Knight: six runes, each with its cooldown - plain numbers (the fill is calculated), or withheld
function READERS.runes(rule)
	local cooldown = Fn('GetRuneCooldown')
	if not cooldown then return nil, 'the client has no GetRuneCooldown' end
	local runes = {}
	for i = 1, rule.max do
		local start, duration, ready = cooldown(i)
		if IsSecret(start) or IsSecret(duration) or IsSecret(ready) then return nil, 'rune cooldowns are withheld' end
		if ready ~= true and not (type(start) == 'number' and type(duration) == 'number') then return nil, 'no rune cooldown' end
		runes[i] = { start = start, duration = duration, ready = ready == true }
	end
	return { runes = runes, max = rule.max, per = 1 }
end
-- a skin: the primary power, value and maximum handed to the status bar as they are
function READERS.primary()
	local power, powerMax = Fn('UnitPower'), Fn('UnitPowerMax')
	if not (power and powerMax) then return nil, 'the client has no UnitPower' end
	local value, max = power('player'), powerMax('player')
	if not (Usable(value) and Usable(max)) then return nil, 'no value' end
	return { value = value, top = max }
end
Resource.READERS = READERS

-- Reads a rule's resource. Returns the data, or nil and why it is withheld. Never raises.
function Resource.Read(rule, specID)
	local reader = rule and READERS[rule.source]
	if not reader then return nil, 'nothing to read' end
	local ok, data, why = pcall(reader, rule, specID)
	if not ok then return nil, 'the client refused the call' end
	if not data then return nil, why or 'withheld' end
	return data
end

---------------------------------------------------------------------------
-- the state: BANZAI's bar, or ElvUI's class bar and why
---------------------------------------------------------------------------
Resource.withheld = nil -- { class, specID, why }: this class / spec fell back to ElvUI's class bar this session
Resource.fallen = nil -- { class, specID, why }: this spec's rule gave way to its own fallback rule this session

-- the art of a rule (nil: a rule without art, or art that is not in this build)
local function ArtOf(rule)
	return rule and rule.art and Art and Art.arts and Art.arts[rule.art] or nil
end
Resource.ArtOf = ArtOf
local function HasArt(rule, art)
	if not art then return false end
	if rule.treatment == PIPS then return (art.pipframe and art.span and art.pips) and true or false end
	return (art.frame and art.fill and art.window) and true or false
end
Resource.HasArt = HasArt

-- The rule that is drawn and its reading: the specialisation's rule, or - when its value is withheld and it has one -
-- its fallback rule. Returns rule, data, why (data nil: nothing can be read), fell (why the first gave way).
local function Resolve(rule, class, specID)
	local f = Resource.fallen
	local fell = (f and f.class == class and f.specID == specID) and f.why or nil
	if not fell or not rule.fallback then
		local data, why = Resource.Read(rule, specID)
		if data or not rule.fallback then return rule, data, why, nil end
		fell = why
	end
	if not HasArt(rule.fallback, ArtOf(rule.fallback)) then return rule, nil, fell, nil end
	local data, why = Resource.Read(rule.fallback, specID)
	if data then Resource.fallen = { class = class, specID = specID, why = fell } end
	return rule.fallback, data, why, fell
end
Resource.Resolve = Resolve

-- { mode = 'CUSTOM' | 'NORMAL', why, class, specID, rule }
function Resource.State(db)
	db = db or Theme:DB()
	local class, specID = Resource.Player()
	local rule = Resource.Rule(class, specID)
	local state = { mode = 'NORMAL', class = class, specID = specID, rule = rule }
	local key, label = Resource.ClassKey(class)
	local art = ArtOf(rule)
	if not Active() then
		state.why = 'the BANZAI profile is not active on this character: ElvUI\'s own class bar'
	elseif db.resourceStyle ~= 'CUSTOM' then
		state.why = 'style Normal: ElvUI\'s own class bar'
	elseif rule.treatment == NORMAL then
		state.why = 'ElvUI\'s own class bar (' .. tostring(rule.why or 'no BANZAI bar for this class') .. ')'
	elseif key and not db[key] then
		state.why = 'switched off for ' .. label .. ': ElvUI\'s own class bar'
	elseif not HasArt(rule, art) then
		state.why = 'ElvUI\'s own class bar (no BANZAI art for this specialisation)'
	else
		local w = Resource.withheld
		local drawn, data, why, fell = rule, nil, nil, nil
		if w and w.class == class and w.specID == specID and w.art then
			why = w.why -- an art file the client refused stays refused this session
		else
			drawn, data, why, fell = Resolve(rule, class, specID)
		end
		if data then
			Resource.withheld = nil
			state.mode, state.data, state.rule, state.fell = 'CUSTOM', data, drawn, fell
		else
			Resource.withheld = { class = class, specID = specID, why = why, art = w and w.art or nil }
			state.why = 'the client withholds ' .. tostring(rule.resource) .. ' (' .. tostring(why) .. '): ElvUI\'s own class bar'
		end
	end
	return state
end

-- BANZAI's bar owns the Player's primary power (the strip in a pip row): only where the Player frame has no
-- resource half of its own. BANZAI CLASSIC and BANZAI SPLIT keep ElvUI's own Player power bar, so not in this
-- build; a Shotokan layout (part 3b) answers it.
function Resource.OwnsPower(db)
	local shotokan = ns.Shotokan
	if shotokan and type(shotokan.OwnsPower) == 'function' then return shotokan:OwnsPower(db or Theme:DB()) and true or false end
	return false
end

---------------------------------------------------------------------------
-- geometry (pure)
---------------------------------------------------------------------------
-- the sprites of a pip row, in order: the six rune stones, or the one pip
function Resource.PipKeys(art)
	local keys = {}
	for i = 1, Resource.MAX_PIPS do
		if art.pips['rune' .. i] then keys[#keys + 1] = 'rune' .. i end
	end
	if #keys == 0 then keys[1] = 'pip' end
	return keys
end

-- n pips evenly across the art's pip row at a scale: { key, x, y (the centre, right of and below the frame's
-- top-left corner), w, h (the sprite's whole canvas), k } - a row of more pips than the art drew gets smaller pips,
-- never a stretched one, and no pip is wider than its slot.
function Resource.PipLayout(art, n, scale)
	local unit = Art.UNIT * scale
	local x0, x1, cy = art.span[1], art.span[2], art.span[3]
	local step = (x1 - x0) / n
	local keys = Resource.PipKeys(art)
	local out = {}
	for i = 1, n do
		local key = keys[((i - 1) % #keys) + 1]
		local sprite = art.pips[key]
		local k = math.min(1, step / sprite.w)
		out[i] = { key = key, x = (x0 + (i - 0.5) * step) * unit, y = (cy - sprite.dy * k) * unit, w = sprite.cw * k * unit, h = sprite.ch * k * unit, k = k }
	end
	return out
end

-- the frame's size at a scale
function Resource.FrameSize(sprite, scale)
	return sprite.w * Art.UNIT * scale, sprite.h * Art.UNIT * scale
end

-- THE NUMBER AT THE OUTER END: how far inside the bar's right end (texels) the number's right edge stands - inside
-- the frame's text room (ShotokanArt x1: the inner border less its inset; tr: an ornament at that end) and TEXT.pad
-- more. win: the bar's rectangle (texels); m: the art's measure (nil: the neutral frame - its own edge).
Resource.TEXT = { size = 11, share = 0.8, pad = 4 }
function Resource.NumberInset(win, m)
	local pad = Resource.TEXT.pad
	if type(win) ~= 'table' or type(m) ~= 'table' or type(m.x1) ~= 'number' then return pad end
	return math.max(0, win[3] - m.x1) + (tonumber(m.tr) or 0) + pad
end

-- BREWMASTER'S STAGGER AS BREW, by the client's own thresholds (Stagger against maximum health): light under 30 %,
-- moderate under 60 %, heavy from there - the art's fill / fill2 / fill3, or in the clean look these colours. Only
-- plain numbers are compared; a secret Stagger stays light. No "0" stands on an empty Stagger bar.
Resource.STAGGER = { moderate = 0.3, heavy = 0.6, colors = { { 0.95, 0.62, 0.16 }, { 1.00, 0.86, 0.20 }, { 0.92, 0.18, 0.14 } }, fills = { 'fill', 'fill2', 'fill3' } }
function Resource.StaggerTier(value, top)
	if not (Plain(value) and Plain(top)) or top <= 0 then return 1 end
	local share = value / top
	if share >= Resource.STAGGER.heavy then return 3 end
	if share >= Resource.STAGGER.moderate then return 2 end
	return 1
end

-- THE PRIMARY POWER OF A PIP ROW (where BANZAI's bar owns the power, Resource.OwnsPower):
--   INSIDE  a thin fill along the foot of the frame's own trough, inside its inner border (no number)
--   BELOW   a small frame of the SAME art under the bar, the power filling its trough; its value inside (number on | off)
--   OFF     no strip
-- inside: the fill's height in texels; mini: the small frame's size, of the bar's; gap: between the bar and the small
-- frame (units at 100 %); back: how dark the empty part is; text: the number's height, of the fill's
Resource.STRIP = { inside = 6, mini = 0.5, gap = 2, back = 0.6, text = 0.8 }
Resource.STRIP_MODES = { INSIDE = 'inside the frame\'s trough', BELOW = 'a small frame of the same art below', OFF = 'off' }
Resource.STRIP_ORDER = { 'INSIDE', 'BELOW', 'OFF' }
Resource.STRIP_DEFAULT = 'INSIDE'

function Resource.StripMode(db)
	local mode = (db or Theme:DB()).resourceStrip
	return Resource.STRIP_MODES[mode] and mode or Resource.STRIP_DEFAULT
end
-- the value inside the small frame ("below" only): on unless it was switched off
function Resource.StripNumber(db)
	return (db or Theme:DB()).resourceStripNumber ~= false
end
-- is there a strip for this rule at all (pure: the choices and what the client withholds, nothing laid out)
function Resource.StripWanted(db, rule)
	if not (rule and Resource.OwnsPower(db)) or rule.source == 'primary' or Resource.stripWithheld then return false end
	return Resource.StripMode(db) ~= 'OFF'
end

-- The strip's rectangles for a frame sprite and its measured inner border m (ShotokanArt), in units from the holder's
-- top-left corner. Pure. INSIDE: x, y, w, h - the fill. BELOW: frameX, frameW, frameH, gap - the small frame under
-- the holder; x, y, w, h - the fill inside it; drop - how far the block grows downward. inside: the art's own strip
-- height in texels (ResourceArt: art.strip - Vengeance and Windwalker 9, Affliction 0: none), else STRIP.inside
function Resource.StripGeometry(mode, sprite, m, scale, inside)
	local S, unit = Resource.STRIP, Art.UNIT * scale
	local inset = ns.ShotokanInset or 2
	if type(m) ~= 'table' or not sprite then return nil end
	if mode == 'INSIDE' then
		if type(inside) ~= 'number' then inside = S.inside end
		if inside <= 0 then return nil end
		local room = (m.ay1 - m.ay0) - 2 * inset
		if room < 2 then return nil end
		local h = math.min(inside, room)
		return { mode = mode, x = (m.ax0 + inset) * unit, y = (m.ay1 - inset - h) * unit, w = (m.ax1 - m.ax0 - 2 * inset) * unit, h = h * unit, drop = 0 }
	elseif mode == 'BELOW' then
		local k = S.mini
		local fw, fh = sprite.w * unit * k, sprite.h * unit * k
		return { mode = mode, frameX = (sprite.w * unit - fw) / 2, frameW = fw, frameH = fh, gap = S.gap * scale,
			x = (m.ax0 + inset) * unit * k, y = (m.ay0 + inset) * unit * k, w = (m.ax1 - m.ax0 - 2 * inset) * unit * k, h = (m.ay1 - m.ay0 - 2 * inset) * unit * k,
			drop = fh + S.gap * scale }
	end
	return nil
end

-- the token of the power a bar shows: Stagger for the Stagger skin; else what the client names the Player's power now
-- (a Druid's form), else the specialisation's own, else the class's
function Resource.PowerToken(rule, class, specID)
	if rule and rule.source == 'stagger' then return 'STAGGER' end
	local kind = Fn('UnitPowerType')
	if kind then
		local ok, _, name = pcall(kind, 'player')
		if ok and type(name) == 'string' and not IsSecret(name) then return name end
	end
	return Resource.SPEC_POWER[specID] or Resource.CLASS_POWER[class]
end
-- the colour of that power: BANZAI's own table, else the game's, else the class colour. rule nil: the primary power.
function Resource.PowerColor(rule)
	local class, specID = Resource.Player()
	local token = Resource.PowerToken(rule, class, specID)
	local own = token and Resource.POWER_COLORS[token] or nil
	if own then return { own[1], own[2], own[3] }, token end
	local color = token and type(_G.PowerBarColor) == 'table' and _G.PowerBarColor[token] or nil
	if type(color) == 'table' and Plain(color.r) and Plain(color.g) and Plain(color.b) then return { color.r, color.g, color.b }, token end
	return Theme:PlayerClassColor(), token
end

-- CLASS or NEUTRAL, and why: the frame around this rule's bar. part: 'health' (a Shotokan health bar, part 3b) or
-- 'resource' (the class resource bar). px: screen pixels a unit (asked of the client when not given).
function Resource.FrameChoice(rule, db, part, px)
	db = db or Theme:DB()
	local art = ArtOf(rule)
	if not art then return 'NEUTRAL', 'no BANZAI art for this character yet' end
	if db.playerFrameArt == 'NEUTRAL' then return 'NEUTRAL', 'chosen: /banzai frame art class gives the class frames back' end
	if Resource.UNCLEAN[rule.art] then return 'NEUTRAL', Resource.UNCLEAN[rule.art] end
	local m = ns.ShotokanArt and ns.ShotokanArt[rule.art] or nil
	if part == 'health' and type(m) == 'table' and (m.ay1 - m.ay0) < Resource.FRAME.trough then
		return 'NEUTRAL', 'this frame\'s trough is too low for a readable health bar'
	end
	if type(px) ~= 'number' then px = Theme.PixelScale(Resource.holder or UIParent) end
	if Art.UNIT * Resource.ClampScale(db.resourceScale) * px > Resource.FRAME.crisp then
		return 'NEUTRAL', 'at this size the frame art would be drawn larger than it is and lose its sharpness'
	end
	return 'CLASS'
end

---------------------------------------------------------------------------
-- combat: what waits for its end
---------------------------------------------------------------------------
local waiting, waitingOrder = {}, {}
local function InCombat()
	if Resource.combat ~= nil then return Resource.combat end
	return (InCombatLockdown and InCombatLockdown()) and true or false
end
Resource.InCombat = InCombat
-- runs fn now, or (in combat) once when combat ends; the same key waits once
local function AfterCombat(key, fn)
	if not (InCombatLockdown and InCombatLockdown()) then
		fn()
		return true
	end
	if not waiting[key] then waitingOrder[#waitingOrder + 1] = key end
	waiting[key] = fn
	return false
end
Resource.AfterCombat = AfterCombat
function Resource.RunWaiting()
	local order = waitingOrder
	local list = waiting
	waiting, waitingOrder = {}, {}
	for _, key in ipairs(order) do
		local ok, err = pcall(list[key])
		if not ok then Resource.lastError = tostring(err) end
	end
	return #order
end

---------------------------------------------------------------------------
-- the frames
---------------------------------------------------------------------------
local function File(sprite) return Theme.MEDIA .. Art.PATH .. sprite.file end
local SMOOTH = Theme.MEDIA .. Theme.BAR_TEXTURES.SMOOTH.file

local function SetFont(fs, size)
	local path = Theme.SmallFont and Theme:SmallFont() or 'Fonts\\FRIZQT__.TTF'
	fs:SetFont(path, math.max(6, size), 'OUTLINE')
end

local function Slot(index)
	local holder = Resource.holder
	local slot = holder.slots[index]
	if slot then return slot end
	slot = CreateFrame('Frame', nil, holder.pipLayer)
	slot:EnableMouse(false)
	slot.empty = slot:CreateTexture(nil, 'BACKGROUND')
	slot.empty:SetAllPoints(slot)
	slot.bar = CreateFrame('StatusBar', nil, slot)
	slot.bar:SetAllPoints(slot)
	slot.bar:EnableMouse(false)
	slot.regen = CreateFrame('StatusBar', nil, slot)
	slot.regen:SetAllPoints(slot)
	slot.regen:EnableMouse(false)
	slot.regen:Hide()
	holder.slots[index] = slot
	return slot
end

-- the bar's place on screen: an anchor of BANZAI's own that ElvUI's mover "BANZAI Class Resource" moves (centred over
-- the Player frame until it is moved), and the holder - the bar - in its middle
local function Build()
	if Resource.holder then return Resource.holder end
	local anchor = CreateFrame('Frame', 'BANZAI_ClassResourceHolder', UIParent)
	anchor:EnableMouse(false)
	local w, h = Resource.FrameSize(Art.STD, 1)
	anchor:SetSize(w, h)
	local player = _G.ElvUF_Player
	if player then
		anchor:SetPoint('BOTTOM', player, 'TOP', 0, Resource.PLACE.above)
	else
		anchor:SetPoint('BOTTOM', UIParent, 'BOTTOM', 0, Resource.PLACE.bottom)
	end
	Resource.anchor = anchor
	local holder = CreateFrame('Frame', nil, anchor)
	holder:EnableMouse(false)
	holder:SetPoint('CENTER', anchor, 'CENTER', 0, 0)
	holder:Hide()
	holder.fillBack = holder:CreateTexture(nil, 'BACKGROUND')
	holder.bar = CreateFrame('StatusBar', nil, holder)
	holder.bar:EnableMouse(false)
	holder.artLayer = CreateFrame('Frame', nil, holder)
	holder.artLayer:SetAllPoints(holder)
	holder.artLayer:EnableMouse(false)
	holder.art = holder.artLayer:CreateTexture(nil, 'ARTWORK')
	holder.art:SetAllPoints(holder.artLayer)
	holder.pipLayer = CreateFrame('Frame', nil, holder)
	holder.pipLayer:SetAllPoints(holder)
	holder.pipLayer:EnableMouse(false)
	local level = holder:GetFrameLevel() or 1
	-- (two levels apart: the strip "inside" lies between them - over a pip frame's painted trough and under its pips,
	-- over a skin's bar and under its art)
	holder.bar:SetFrameLevel(level + 1)
	holder.artLayer:SetFrameLevel(level + 3)
	holder.pipLayer:SetFrameLevel(level + 5)
	holder.slots = {}
	-- the neutral BANZAI frame (four strips around the bar) and the skin bar's value
	holder.edges = {}
	for i = 1, 4 do
		holder.edges[i] = holder.artLayer:CreateTexture(nil, 'BORDER')
		holder.edges[i]:SetTexture(Theme.WHITE)
		holder.edges[i]:Hide()
	end
	holder.textLayer = CreateFrame('Frame', nil, holder)
	holder.textLayer:SetAllPoints(holder)
	holder.textLayer:EnableMouse(false)
	holder.textLayer:SetFrameLevel(level + 7)
	holder.text = holder.textLayer:CreateFontString(nil, 'OVERLAY')
	holder.text:SetWordWrap(false)
	holder.text:Hide()
	-- the primary power of a pip row / the Stagger skin (Resource.STRIP)
	local strip = CreateFrame('Frame', nil, holder)
	strip:EnableMouse(false)
	strip.back = strip:CreateTexture(nil, 'BACKGROUND')
	strip.bar = CreateFrame('StatusBar', nil, strip)
	strip.bar:EnableMouse(false)
	strip.back:SetAllPoints(strip.bar)
	strip.artLayer = CreateFrame('Frame', nil, strip)
	strip.artLayer:SetAllPoints(strip)
	strip.artLayer:EnableMouse(false)
	strip.art = strip.artLayer:CreateTexture(nil, 'ARTWORK')
	strip.art:SetAllPoints(strip.artLayer)
	strip.textLayer = CreateFrame('Frame', nil, strip)
	strip.textLayer:SetAllPoints(strip)
	strip.textLayer:EnableMouse(false)
	strip.text = strip.textLayer:CreateFontString(nil, 'OVERLAY')
	strip.text:SetWordWrap(false)
	strip:Hide()
	holder.strip = strip
	Resource.holder = holder

	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'RUNE_POWER_UPDATE', 'UPDATE_SHAPESHIFT_FORM', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED', 'TRAIT_CONFIG_UPDATED' }) do
		pcall(events.RegisterEvent, events, event)
	end
	-- unit events for the Player only (never woken for every unit's power). No UNIT_AURA: Banzai Art keeps no aura
	-- watcher (the 1.3.4 rule) - the two resources that are auras (Icicles, Maelstrom Weapon) are read on the ticker.
	for _, event in ipairs({ 'UNIT_POWER_FREQUENT', 'UNIT_MAXPOWER', 'UNIT_DISPLAYPOWER', 'PLAYER_SPECIALIZATION_CHANGED' }) do
		if not (events.RegisterUnitEvent and pcall(events.RegisterUnitEvent, events, event, 'player')) then pcall(events.RegisterEvent, events, event) end
	end
	events:SetScript('OnEvent', function(_, event, unit) Resource.OnEvent(event, unit) end)
	Resource.events = events
	return holder
end
Resource.Build = Build

-- What has no event of its own (a rune recharging, the essence timer, Soul Fragments, Stagger) and what is an aura
-- (Icicles, Maelstrom Weapon: Banzai Art watches no auras) is read on a ticker, never a script that runs every frame -
-- and only while the bar shows such a resource.
-- (part 3e: + WoW Forever's Combo Points - the points are on the target, so a new target changes them without a power
-- event of the player's)
Resource.TIMED = { runes = true, essence = true, fragments = true, stagger = true, icicles = true, maelstromWeapon = true, combo = true }
function Resource.Clock()
	local want = (Resource.active and Resource.timed) and true or false
	if want and not Resource.ticker and C_Timer and C_Timer.NewTicker then
		Resource.ticker = C_Timer.NewTicker(Resource.TICK, Resource.Tick)
	elseif not want and Resource.ticker then
		if Resource.ticker.Cancel then Resource.ticker:Cancel() end
		Resource.ticker = nil
	end
	return want
end

local function SetSprite(texture, sprite)
	if texture:SetTexture(File(sprite)) == false then return false end
	return true
end

-- lays the pips out for a count (out of combat): size, place, sprites, the empty look
local function LayPips(art, rule, count, scale)
	local holder = Resource.holder
	local layout = Resource.PipLayout(art, count, scale)
	for i = 1, count do
		local p, slot = layout[i], Slot(i)
		local sprite = art.pips[p.key]
		slot:ClearAllPoints()
		slot:SetSize(p.w, p.h)
		slot:SetPoint('CENTER', holder, 'TOPLEFT', p.x, -p.y)
		local emptySprite = art.pips.empty or sprite -- Rogue: the art's own grey skull star
		if not SetSprite(slot.empty, emptySprite) then return false end
		slot.empty:SetDesaturated(false) -- dim in its own colours, never grey
		if art.pips.empty then
			slot.empty:SetVertexColor(1, 1, 1, 1)
		else
			slot.empty:SetVertexColor(Resource.EMPTY.shade, Resource.EMPTY.shade, Resource.EMPTY.shade, Resource.EMPTY.alpha)
		end
		slot.bar:SetStatusBarTexture(File(sprite))
		slot.bar:SetOrientation((rule.source == 'runes') and 'VERTICAL' or 'HORIZONTAL')
		-- the art's own colours: every specialisation has its own stones, nothing is tinted
		local fill = slot.bar:GetStatusBarTexture()
		if fill then fill:SetDesaturated(false) end
		slot.bar:SetStatusBarColor(1, 1, 1, 1)
		slot.regen:SetStatusBarTexture(File(sprite))
		slot.regen:SetOrientation('VERTICAL')
		slot.regen:SetAlpha(Resource.EMPTY.regen)
		slot.regen:Hide()
		-- the sprite stands in the middle of its canvas: the share of the canvas under and over it
		slot.pad = (sprite.ch - sprite.h) / 2 / sprite.ch
		slot:Show()
	end
	for i = count + 1, #holder.slots do holder.slots[i]:Hide() end
	Resource.count = count
	return true
end

-- the neutral BANZAI frame's border: four strips around a bar, BANZAI's frame gradient (thick: units)
function Resource.NeutralEdges(edges, bar, thick, show)
	local top, bottom, left, right = edges[1], edges[2], edges[3], edges[4]
	top:ClearAllPoints() top:SetPoint('BOTTOMLEFT', bar, 'TOPLEFT', -thick, 0) top:SetPoint('BOTTOMRIGHT', bar, 'TOPRIGHT', thick, 0) top:SetHeight(thick)
	bottom:ClearAllPoints() bottom:SetPoint('TOPLEFT', bar, 'BOTTOMLEFT', -thick, 0) bottom:SetPoint('TOPRIGHT', bar, 'BOTTOMRIGHT', thick, 0) bottom:SetHeight(thick)
	left:ClearAllPoints() left:SetPoint('TOPRIGHT', bar, 'TOPLEFT', 0, 0) left:SetPoint('BOTTOMRIGHT', bar, 'BOTTOMLEFT', 0, 0) left:SetWidth(thick)
	right:ClearAllPoints() right:SetPoint('TOPLEFT', bar, 'TOPRIGHT', 0, 0) right:SetPoint('BOTTOMLEFT', bar, 'BOTTOMRIGHT', 0, 0) right:SetWidth(thick)
	local stops = Theme:Stops('h')
	local from, to = Theme:ColorAt(stops, 0), Theme:ColorAt(stops, 1)
	Theme:Gradient(top, 'HORIZONTAL', from, to, 1, 1)
	Theme:Gradient(bottom, 'HORIZONTAL', from, to, 1, 1)
	Theme:Gradient(left, 'HORIZONTAL', from, from, 1, 1)
	Theme:Gradient(right, 'HORIZONTAL', to, to, 1, 1)
	for i = 1, 4 do edges[i]:SetShown(show and true or false) end
end

-- lays the strip out (out of combat), always inside an inner border measured in the art: the frame's own (INSIDE) or
-- the small frame's (BELOW). No measurement for an art, or BANZAI's bar not owning the power: no strip.
local function LayStrip(db, rule, art, scale)
	local holder = Resource.holder
	local strip = holder.strip
	Resource.strip, Resource.stripGeometry, Resource.stripNumber = false, nil, false
	local mode = Resource.StripMode(db)
	local sprite, inner = Resource.frameSprite, Resource.frameInner
	if Resource.neutral and mode == 'BELOW' then mode = 'INSIDE' end
	local g = Resource.StripWanted(db, rule) and Resource.StripGeometry(mode, sprite, inner, scale, (not Resource.neutral and art) and art.strip or nil) or nil
	if not g then
		strip:Hide()
		return false
	end
	local S = Resource.STRIP
	local level = holder:GetFrameLevel() or 1
	local skin = rule.treatment == SKIN
	strip:ClearAllPoints()
	strip.bar:ClearAllPoints()
	if mode == 'INSIDE' then
		strip:SetPoint('TOPLEFT', holder, 'TOPLEFT', g.x, -g.y)
		strip:SetSize(g.w, g.h)
		strip.bar:SetAllPoints(strip)
		strip:SetFrameLevel(level + (skin and 2 or 4))
		strip.bar:SetFrameLevel(level + (skin and 2 or 4))
		strip.artLayer:Hide()
		strip.text:Hide()
	else
		strip:SetPoint('TOPLEFT', holder, 'BOTTOMLEFT', g.frameX, -g.gap)
		strip:SetSize(g.frameW, g.frameH)
		strip.bar:SetPoint('TOPLEFT', strip, 'TOPLEFT', g.x, -g.y)
		strip.bar:SetSize(g.w, g.h)
		strip:SetFrameLevel(level + 1)
		strip.bar:SetFrameLevel(level + (skin and 1 or 3))
		strip.artLayer:SetFrameLevel(level + 2)
		strip.textLayer:SetFrameLevel(level + 4)
		if strip.art:SetTexture(File(sprite)) == false then
			strip:Hide()
			return false
		end
		strip.art:SetTexCoord(0, sprite.w / sprite.cw, 0, sprite.h / sprite.ch)
		strip.artLayer:Show()
		Resource.stripNumber = Resource.StripNumber(db)
		SetFont(strip.text, g.h * S.text)
		strip.text:ClearAllPoints()
		strip.text:SetPoint('CENTER', strip.bar, 'CENTER', 0, 0)
		strip.text:SetTextColor(1, 1, 1, 1)
		strip.text:SetText('')
		strip.text:SetShown(Resource.stripNumber)
	end
	strip.bar:SetStatusBarTexture(SMOOTH)
	local c = Resource.PowerColor()
	-- the empty part is the power's own colour, dim - never flat black
	local d = Resource.EMPTY.skin
	strip.back:SetColorTexture(c[1] * d, c[2] * d, c[3] * d, S.back + (1 - S.back) * 0.5)
	strip.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
	strip:Show()
	Resource.strip, Resource.stripGeometry = true, g
	return true
end

-- 1.6.0-dev (part 3b) how far the bar's block reaches under its frame (the Shotokan block hangs under it): "below" only
function Resource.StripDrop()
	local g = Resource.stripGeometry
	return (Resource.active and Resource.strip and g and g.drop) or 0
end

-- the primary power into the strip, unread. Withheld: the strip goes for this spec.
function Resource.ApplyStrip()
	if not Resource.strip then return false end
	local strip = Resource.holder.strip
	local data = Resource.Read({ source = 'primary' })
	local ok = data ~= nil and pcall(function()
		strip.bar:SetMinMaxValues(0, data.top)
		strip.bar:SetValue(data.value)
	end)
	if ok and Resource.stripNumber then
		-- the value through the client's own abbreviation, unread (it can be a secret value); else no number
		local short = _G.AbbreviateNumbers
		local okT, text = false, nil
		if type(short) == 'function' then okT, text = pcall(short, data.value) end
		if not (okT and pcall(strip.text.SetText, strip.text, text)) then strip.text:SetText('') end
	end
	if ok then return true end
	Resource.strip, Resource.stripWithheld = false, true
	strip:SetAlpha(0)
	AfterCombat('resource:strip', function() Resource:Refresh() end)
	return false
end

local function StaggerLook(holder, art, data)
	local tier = Resource.StaggerTier(data.value, data.top)
	if tier == Resource.staggerTier then return tier end
	Resource.staggerTier = tier
	if Resource.clean then
		local c = Resource.STAGGER.colors[tier]
		holder.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
	else
		local fill = art and (art[Resource.STAGGER.fills[tier]] or art.fill)
		if fill then holder.bar:SetStatusBarTexture(File(fill)) end
	end
	return tier
end

-- the bar's size, given to BANZAI's anchor (ElvUI's mover takes the anchor's size)
function Resource.Place(w, h)
	local holder, anchor = Resource.holder, Resource.anchor
	if not (holder and anchor) then return end
	holder:SetSize(w, h)
	anchor:SetSize(w, h)
	holder:ClearAllPoints()
	holder:SetPoint('CENTER', anchor, 'CENTER', 0, 0)
end

-- the whole bar for the state now (out of combat). Returns 'SHOWN' | 'OFF' and a note.
local function LayoutNow(db)
	local holder = Resource.holder
	local state = Resource.State(db)
	Resource.active, Resource.timed = false, false
	Resource.state = state
	if state.mode ~= 'CUSTOM' then
		holder:Hide()
		Resource.strip = false
		return 'OFF', state.why
	end
	local rule, class, specID = state.rule, state.class, state.specID
	local art = ArtOf(rule)
	local scale = Resource.ClampScale(db.resourceScale)
	local unit = Art.UNIT * scale
	local skin = rule.treatment == SKIN
	-- the frame: the specialisation's art, or the neutral BANZAI frame (Resource.FrameChoice)
	local NF = Resource.NEUTRAL
	local neutral, whyNeutral = Resource.FrameChoice(rule, db, 'resource')
	neutral = neutral == 'NEUTRAL'
	local sprite, inner, win, row = skin and art.frame or art.pipframe, ns.ShotokanArt and ns.ShotokanArt[rule.art] or nil, art.window, art
	if neutral then
		sprite = { w = NF.w, h = NF.h }
		inner = { ax0 = NF.edge, ay0 = NF.edge, ax1 = NF.w - NF.edge, ay1 = NF.h - NF.edge }
		win = { NF.edge, NF.edge, NF.w - NF.edge, NF.h - NF.edge }
		row = { span = { NF.edge + 8, NF.w - NF.edge - 8, NF.h / 2 }, pips = art.pips }
	end
	Resource.neutral, Resource.neutralWhy, Resource.frameSprite, Resource.frameInner = neutral, neutral and whyNeutral or nil, sprite, inner
	local w, h = Resource.FrameSize(sprite, scale)
	Resource.Place(w, h)
	local refused = false
	if neutral then
		holder.art:Hide()
	else
		refused = not SetSprite(holder.art, sprite)
		holder.art:SetTexCoord(0, sprite.w / sprite.cw, 0, sprite.h / sprite.ch)
		holder.art:Show()
	end
	-- THE SKIN BAR'S FILL. CLEAN (Slashes, Clean, and always in the neutral frame): BANZAI Smooth in the POWER'S colour
	-- over the dark trough. ART (Slashes and class art, the default): the class art's own painted fill.
	local clean = neutral or db.playerBarFill ~= 'ART'
	Resource.clean = clean
	if skin or neutral then
		for _, region in ipairs({ holder.fillBack, holder.bar }) do
			region:ClearAllPoints()
			region:SetPoint('TOPLEFT', holder, 'TOPLEFT', win[1] * unit, -win[2] * unit)
			region:SetSize((win[3] - win[1]) * unit, (win[4] - win[2]) * unit)
		end
	end
	Resource.NeutralEdges(holder.edges, holder.bar, NF.line * scale, neutral)
	holder.text:Hide()
	Resource.number = false
	if skin then
		-- THE EMPTY PART is the specialisation's own fill, dim in its own colours - in both looks, never flat black
		holder.fillBack:SetDesaturated(false)
		if art and art.fill then
			refused = refused or not SetSprite(holder.fillBack, art.fill)
			holder.fillBack:SetVertexColor(Resource.EMPTY.skin, Resource.EMPTY.skin, Resource.EMPTY.skin, 1)
		else
			holder.fillBack:SetVertexColor(1, 1, 1, 1)
			holder.fillBack:SetColorTexture(Resource.TROUGH[1], Resource.TROUGH[2], Resource.TROUGH[3], 1)
		end
		Resource.staggerTier = nil
		if clean then
			holder.bar:SetStatusBarTexture(SMOOTH)
			local c = Resource.PowerColor(rule)
			holder.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
		else
			holder.bar:SetStatusBarTexture(File(art.fill))
			holder.bar:SetStatusBarColor(1, 1, 1, 1)
		end
		holder.fillBack:Show()
		holder.bar:Show()
		for _, slot in ipairs(holder.slots) do slot:Hide() end
		Resource.count = 0
		-- the value ("Resource text"), never higher than the trough, at the bar's OUTER end (its right end), inside the
		-- frame's inner border
		Resource.number = db.splitPowerText ~= false
		SetFont(holder.text, math.min(Resource.TEXT.size * scale, (win[4] - win[2]) * unit * Resource.TEXT.share))
		holder.text:SetShadowOffset(1, -1)
		holder.text:ClearAllPoints()
		if holder.text.SetJustifyH then holder.text:SetJustifyH('RIGHT') end
		holder.text:SetPoint('RIGHT', holder.bar, 'RIGHT', -Resource.NumberInset(win, (not neutral) and inner or nil) * unit, 0)
		holder.text:SetTextColor(1, 1, 1, 1)
		holder.text:SetText('')
		holder.text:SetShown(Resource.number)
	else
		-- a pip row: in the neutral frame it stands on the dark trough
		if neutral then
			holder.fillBack:SetDesaturated(false)
			holder.fillBack:SetVertexColor(1, 1, 1, 1)
			holder.fillBack:SetColorTexture(Resource.TROUGH[1], Resource.TROUGH[2], Resource.TROUGH[3], 1)
		end
		holder.fillBack:SetShown(neutral)
		holder.bar:Hide()
		local count = math.max(1, math.min(Resource.MAX_PIPS, state.data.max or rule.max))
		refused = refused or not LayPips(row, rule, count, scale)
	end
	if refused then
		-- an art file the client will not draw: ElvUI's class bar, said once
		Resource.withheld = { class = class, specID = specID, why = 'the client refuses an art file', art = true }
		holder:Hide()
		Resource.strip = false
		return 'OFF', 'the client refuses an art file: ElvUI\'s own class bar'
	end
	Resource.rule, Resource.class, Resource.specID, Resource.art, Resource.scale = rule, class, specID, art, scale
	Resource.active = true
	-- what tells BANZAI by no event of its own is read on the ticker (and the aura resources: no aura watcher)
	Resource.timed = Resource.TIMED[rule.source] == true
	Resource.essence = nil
	holder.strip:SetAlpha(1)
	LayStrip(db, rule, art, scale)
	holder:Show()
	Resource.Visibility()
	Resource.Apply(state.data)
	Resource.ApplyStrip()
	local note = rule.resource .. ((rule.treatment == SKIN) and ' (skin)' or (' (' .. Resource.count .. ' pips)'))
	if neutral then note = note .. ' in the neutral BANZAI frame' end
	if state.fell then note = note .. ' - the fallback: the client withholds ' .. tostring(Resource.Rule(class, specID).resource) .. ' (' .. tostring(state.fell) .. ')' end
	return 'SHOWN', note
end

-- Banzai Art's refresh (a choice, a profile switch, the login build, a specialisation): the bar laid out again, ElvUI's
-- class bar and the mover following - out of combat; in combat once when it ends (the alpha follows at once)
function Resource:Refresh()
	if not Art then return false end
	Build()
	if InCombatLockdown and InCombatLockdown() then
		Resource.Visibility()
		AfterCombat('resource:layout', function() Resource:Refresh() end)
		return false
	end
	if Resource.laying then return false end
	Resource.laying = true
	local ok, result, note = pcall(LayoutNow, Theme:DB())
	Resource.laying = false
	if not ok then
		Resource.lastError = tostring(result)
		Resource.active, Resource.timed = false, false
		if Resource.holder then Resource.holder:Hide() end
		result, note = 'OFF', 'the bar could not be laid out: ' .. tostring(result)
	end
	Resource.result, Resource.note = result, note
	Resource.Clock()
	Resource.SyncElvUI()
	-- 1.6.0-dev (part 3b): a Shotokan layout lays its block out around the bar now (the bar's size and art decide it)
	local shotokan = ns.Shotokan
	if shotokan and shotokan.Refresh and not shotokan.laying then
		local okS, errS = pcall(shotokan.Refresh, shotokan)
		if not okS then shotokan.lastError = tostring(errS) end
	end
	Resource.Mover()
	return result == 'SHOWN'
end

-- shown always, or in combat only (alpha: nothing is shown or hidden in combat)
function Resource.Visibility()
	local holder = Resource.holder
	if not holder then return nil end
	local hidden = Theme:DB().resourceCombatOnly and not InCombat()
	holder:SetAlpha(hidden and 0 or 1)
	return not hidden
end

local function Now() return (GetTime and GetTime()) or 0 end

-- hands a reading to the widgets. Values go to the status bars unread; only plain numbers are calculated with.
function Resource.Apply(data)
	local holder, rule = Resource.holder, Resource.rule
	if rule.treatment == SKIN then
		holder.bar:SetMinMaxValues(0, data.top)
		holder.bar:SetValue(data.value)
		local stagger = rule.source == 'stagger'
		if stagger then StaggerLook(holder, Resource.art, data) end
		if Resource.number and stagger and Plain(data.value) and data.value <= 0 then
			holder.text:SetText('') -- (no "0" on an empty Stagger bar)
		elseif Resource.number then
			-- the value through the client's own abbreviation, unread (it can be a secret value); else no number
			local short = _G.AbbreviateNumbers
			local okT, text = false, nil
			if type(short) == 'function' then okT, text = pcall(short, data.value) end
			if not okT and Plain(data.value) then okT, text = true, tostring(math.floor(data.value + 0.5)) end
			if not (okT and pcall(holder.text.SetText, holder.text, text)) then holder.text:SetText('') end
		end
		return
	end
	-- the live maximum changed (a talent): the row is laid out again, out of combat (never from inside a layout)
	if data.max ~= Resource.count and data.max >= 1 and data.max <= Resource.MAX_PIPS then
		if not Resource.laying then AfterCombat('resource:layout', function() Resource:Refresh() end) end
	end
	if rule.source == 'runes' then
		local now = Now()
		for i = 1, Resource.count do
			local slot, rune = holder.slots[i], data.runes[i]
			local share = 1
			if rune and not rune.ready then
				share = (rune.duration > 0) and math.max(0, math.min(1, (now - rune.start) / rune.duration)) or 0
			end
			-- a recharging rune fills from its foot to its head: inside the canvas the stone starts at slot.pad
			slot.bar:SetMinMaxValues(0, 1)
			slot.bar:SetValue((share >= 1) and 1 or (slot.pad + share * (1 - 2 * slot.pad)))
			slot.bar:SetAlpha((share >= 1) and 1 or Resource.EMPTY.regen + 0.2)
		end
		return
	end
	for i = 1, Resource.count do
		local slot = holder.slots[i]
		slot.bar:SetMinMaxValues((i - 1) * data.per, i * data.per)
		slot.bar:SetValue(data.value)
	end
	if rule.source == 'essence' then
		-- the next Essence fills on the client's own regeneration rate; a count the client keeps secret: no timer
		local essence = Resource.essence or {}
		Resource.essence = essence
		local shown = nil
		if data.count and data.tick then
			if essence.count ~= data.count then essence.count, essence.start = data.count, Now() end
			local next = data.count + 1
			if next <= Resource.count then
				local slot = holder.slots[next]
				local share = math.max(0, math.min(1, (Now() - essence.start) / data.tick))
				slot.regen:SetMinMaxValues(0, 1)
				slot.regen:SetValue(slot.pad + share * (1 - 2 * slot.pad))
				slot.regen:Show()
				shown = next
			end
		end
		for i = 1, Resource.count do
			if i ~= shown then holder.slots[i].regen:Hide() end
		end
	end
end

function Resource.Tick()
	if Resource.active and Resource.timed then Resource.Update() else Resource.Clock() end
end

-- the value could not be read or shown: BANZAI's bar goes away now (alpha), ElvUI's class bar comes back out of combat
local function GiveWay(why)
	Resource.active, Resource.timed = false, false
	Resource.withheld = { class = Resource.class, specID = Resource.specID, why = why }
	Resource.holder:SetAlpha(0)
	AfterCombat('resource:fallback', function() Resource:Refresh() end)
	return false
end

-- one reading, handed on
function Resource.Update()
	if not Resource.active then return false end
	local data, why = Resource.Read(Resource.rule, Resource.specID)
	-- (the layout that follows asks once more: a rule with a fallback of its own then gives way to it)
	if not data then return GiveWay(why) end
	local ok = pcall(Resource.Apply, data)
	if not ok then return GiveWay('the value could not be shown') end
	Resource.ApplyStrip()
	return true
end

function Resource.OnEvent(event, unit)
	if event == 'PLAYER_REGEN_DISABLED' or event == 'PLAYER_REGEN_ENABLED' then
		Resource.combat = (event == 'PLAYER_REGEN_DISABLED')
		Resource.Visibility()
		if event == 'PLAYER_REGEN_ENABLED' then Resource.RunWaiting() end
		return
	end
	if event == 'PLAYER_SPECIALIZATION_CHANGED' or event == 'TRAIT_CONFIG_UPDATED' then
		if event == 'PLAYER_SPECIALIZATION_CHANGED' and unit ~= nil and unit ~= 'player' then return end
		-- the art follows the specialisation: rule, frame and pips are laid out again (in combat: when it ends)
		Resource.withheld, Resource.fallen, Resource.stripWithheld = nil, nil, nil
		Resource:Refresh()
		return
	end
	if (event == 'UNIT_POWER_FREQUENT' or event == 'UNIT_MAXPOWER' or event == 'UNIT_DISPLAYPOWER') and unit ~= 'player' then return end
	if event == 'UNIT_DISPLAYPOWER' and Resource.strip then
		-- another power (a Druid's form): the strip's colour is that power's
		local c = Resource.PowerColor()
		Resource.holder.strip.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
	end
	if event == 'UNIT_DISPLAYPOWER' and Resource.active and Resource.clean and Resource.rule and Resource.rule.treatment == SKIN then
		-- the clean skin bar is in the power's colour: a Guardian out of Bear Form shows Mana in Mana's
		local c = Resource.PowerColor(Resource.rule)
		Resource.holder.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
	end
	if Resource.active then Resource.Update() end
end

---------------------------------------------------------------------------
-- ElvUI's own class bar: off while BANZAI's bar is drawn, back the moment it is not
---------------------------------------------------------------------------
function Resource.UF()
	local E = Engine()
	if not (E and E.GetModule) then return nil end
	local ok, module = pcall(E.GetModule, E, 'UnitFrames', true)
	return ok and module or nil
end

-- what ElvUI's own setting says (BANZAI never writes it): its class bar on, and the Player able to have one
function Resource.ElvUIWantsClassBar(frame)
	local db = frame and frame.db
	return (type(db) == 'table' and type(db.classbar) == 'table' and db.classbar.enable and frame.CAN_HAVE_CLASSBAR) and true or false
end

-- ElvUI configures the Player's class bar (its options, a profile, a specialisation, its own visibility pass): while
-- BANZAI's bar is drawn the class bar stays off - ElvUI's own rule, run again with USE_CLASSBAR false (out of combat)
function Resource.OnConfigureClassBar(_, frame)
	if frame ~= _G.ElvUF_Player or not Resource.hideElvUI or not frame.USE_CLASSBAR then return end
	if InCombatLockdown and InCombatLockdown() then
		AfterCombat('resource:elvui', Resource.SyncElvUI)
		return
	end
	frame.banzaiClassBar = true
	frame.USE_CLASSBAR = false
	local UF = Resource.UF()
	if UF then pcall(UF.Configure_ClassBar, UF, frame) end
end

-- ElvUI's class bar follows BANZAI's: off while BANZAI's is drawn, ElvUI's own setting again when it is not. Out of
-- combat only. Returns true when ElvUI's class bar is where it belongs now.
function Resource.SyncElvUI()
	local hide = Resource.active == true
	local frame, UF = _G.ElvUF_Player, Resource.UF()
	if not (frame and UF and type(UF.Configure_ClassBar) == 'function') then
		Resource.elvui = 'ElvUI\'s Player frame or its class bar is not there'
		return false
	end
	if InCombatLockdown and InCombatLockdown() then
		AfterCombat('resource:elvui', Resource.SyncElvUI)
		return false
	end
	if not Resource.hooked and hooksecurefunc then
		hooksecurefunc(UF, 'Configure_ClassBar', Resource.OnConfigureClassBar)
		Resource.hooked = true
	end
	Resource.hideElvUI = hide
	if hide then
		if frame.USE_CLASSBAR then
			frame.banzaiClassBar = true
			frame.USE_CLASSBAR = false
			pcall(UF.Configure_ClassBar, UF, frame)
		end
		Resource.elvui = 'ElvUI\'s class bar is off while BANZAI\'s bar is drawn'
	else
		if frame.banzaiClassBar then
			frame.banzaiClassBar = nil
			frame.USE_CLASSBAR = Resource.ElvUIWantsClassBar(frame)
			pcall(UF.Configure_ClassBar, UF, frame)
		end
		Resource.elvui = 'ElvUI\'s class bar as its own setting has it'
	end
	return true
end

---------------------------------------------------------------------------
-- the place: ElvUI's own mover
---------------------------------------------------------------------------
-- "BANZAI Class Resource" in ElvUI's movers (/moveui): made once; listed while BANZAI's bar is drawn
function Resource.Mover()
	local E, anchor = Engine(), Resource.anchor
	if not (E and anchor and type(E.CreateMover) == 'function') then return false end
	if not Resource.moverMade then
		local ok = pcall(E.CreateMover, E, anchor, Resource.MOVER, Resource.MOVER_LABEL, nil, nil, nil, 'ALL,SOLO', nil, nil)
		if not ok then return false end
		Resource.moverMade = true
	end
	local toggle = Resource.active and E.EnableMover or E.DisableMover
	-- 1.6.0-dev (part 3b): in a Shotokan layout the bar is part of the block, which ElvUI's "Player Frame" mover moves
	local held = Resource.HeldByShotokan()
	if held then
		toggle = E.DisableMover
		ns.Shotokan.PinResource() -- (ElvUI's CreateMover put the anchor on the new mover)
	end
	if type(toggle) == 'function' then pcall(toggle, E, Resource.MOVER) end
	Resource.moverShown = (Resource.active == true) and not held
	return true
end

-- 1.6.0-dev (part 3b) the Shotokan block holds the bar's place (its anchor hangs on the block, not on the mover)
function Resource.HeldByShotokan()
	local shotokan = ns.Shotokan
	return (shotokan and shotokan.holdsResource) and true or false
end

-- the bar's anchor back on its own mover (a Shotokan layout let it go); before the mover exists: BANZAI's own place
function Resource.ReleaseAnchor()
	local anchor = Resource.anchor
	if not anchor then return false end
	anchor:ClearAllPoints()
	local mover = _G[Resource.MOVER]
	if mover then
		anchor:SetPoint('CENTER', mover, 'CENTER', 0, 0)
	elseif _G.ElvUF_Player then
		anchor:SetPoint('BOTTOM', _G.ElvUF_Player, 'TOP', 0, Resource.PLACE.above)
	else
		anchor:SetPoint('BOTTOM', UIParent, 'BOTTOM', 0, Resource.PLACE.bottom)
	end
	return true
end

-- BANZAI's own place again (ElvUI forgets where the mover was put)
function Resource.ResetPosition()
	return AfterCombat('resource:place', function()
		local E = Engine()
		if E and type(E.ResetMovers) == 'function' then pcall(E.ResetMovers, E, Resource.MOVER_LABEL) end
	end)
end

---------------------------------------------------------------------------
-- the choices, the report, /banzai resource
---------------------------------------------------------------------------
Resource.KEYS = { resourceStyle = true, resourceScale = true, resourceCombatOnly = true, splitPower = true, resourceStrip = true, resourceStripNumber = true }
for _, row in ipairs(Resource.CLASSES) do Resource.KEYS[row[2]] = true end

-- one choice, brought into its range first; Banzai Art keeps it and refreshes (this bar too)
function Resource.Choose(key, value)
	if not Resource.KEYS[key] then return false end
	if key == 'resourceStyle' then
		if not Resource.STYLES[value] then return false end
	elseif key == 'resourceScale' then
		value = Resource.ClampScale(value)
	elseif key == 'resourceStrip' then
		if not Resource.STRIP_MODES[value] then return false end
	else
		value = value and true or false
	end
	local compat = ns.Compat
	if compat and compat.Set then return compat:Set(key, value) end
	Theme:DB()[key] = value
	Resource:Refresh()
	return true
end

-- WoW Forever (part 3e): the class, its leading talent tree and what the map makes of them (/banzai resource,
-- /banzai forever, the CLASS RESOURCE page); nil on Retail
function Resource.ForeverLine()
	if not Forever() then return nil end
	local class, specID = Resource.Player()
	local tree = Resource.tree
	local rule = Resource.Rule(class, specID)
	local _, label = Resource.ClassKey(class)
	local where = tostring(label or class or '?') .. ', ' .. (tree and ('talent tree ' .. tree.index .. ' "' .. tostring(tree.name) .. '"') or 'no leading talent tree')
	if rule.treatment == NORMAL then return 'WoW Forever: ' .. where .. ' - ElvUI\'s own class bar (' .. tostring(rule.why) .. ')' end
	return 'WoW Forever: ' .. where .. ' - ' .. rule.resource .. ' in the ' .. ((rule.name == '-') and 'class' or rule.name) .. ' art'
end

-- what is shown and why (/banzai resource, /banzai status, the CLASS RESOURCE page)
function Resource.Lines()
	local db = Theme:DB()
	local state = Resource.State(db)
	local _, label = Resource.ClassKey(state.class)
	local lines = {}
	local style = Resource.STYLES[db.resourceStyle] or Resource.STYLES.CUSTOM
	lines[#lines + 1] = 'Class resource bar: ' .. style.label .. ', scale ' .. math.floor(Resource.ClampScale(db.resourceScale) * 100 + 0.5) .. ' %'
		.. (db.resourceCombatOnly and ', hidden out of combat' or '')
	local forever = Resource.ForeverLine()
	if forever then lines[#lines + 1] = '  ' .. forever end
	if state.mode == 'CUSTOM' then
		lines[#lines + 1] = '  ' .. tostring(label or state.class) .. ' ' .. state.rule.name .. ': ' .. state.rule.resource .. ' - ' .. ((state.rule.treatment == SKIN) and 'the spec\'s art around the bar' or 'pips')
		if state.fell then lines[#lines + 1] = '  the fallback: the client withholds ' .. tostring(Resource.Rule(state.class, state.specID).resource) .. ' (' .. tostring(state.fell) .. ')' end
		if Resource.neutral then lines[#lines + 1] = '  frame: the neutral BANZAI frame (' .. tostring(Resource.neutralWhy) .. ')' end
	else
		lines[#lines + 1] = '  ' .. tostring(label or state.class or '?') .. ' ' .. tostring(state.rule.name) .. ': ' .. tostring(state.why)
	end
	-- who shows the Player's primary power with a pip row (the strip; split power)
	if Resource.OwnsPower(db) then
		lines[#lines + 1] = '  primary power strip: ' .. Resource.STRIP_MODES[Resource.StripMode(db)] .. ((Resource.StripMode(db) == 'BELOW') and (Resource.StripNumber(db) and ', with its value' or ', without a number') or '')
	else
		lines[#lines + 1] = '  primary power: ElvUI\'s own Player power bar (the strip and split power are for a Player frame without a resource half of its own); strip ' .. string.lower(Resource.StripMode(db)) .. ', split power ' .. (db.splitPower and 'on' or 'off') .. ' are kept'
	end
	if Resource.elvui then lines[#lines + 1] = '  ' .. Resource.elvui end
	if Resource.HeldByShotokan() then
		lines[#lines + 1] = '  place: part of the Shotokan block - ElvUI\'s movers (/moveui), "Player Frame", move the whole block'
	else
		lines[#lines + 1] = '  place: ElvUI\'s movers (/moveui), "' .. Resource.MOVER_LABEL .. '"; /banzai resource reset returns it to BANZAI\'s own'
	end
	return lines
end

Resource.HELP = '/banzai resource custom | normal | scale <50-200> | size small|normal|large|huge | class <name> on|off | combat on|off | splitpower on|off | strip inside|below|off | strip number on|off | reset'
-- /banzai resource ...: the same choices the CLASS RESOURCE page has. Returns the lines to print.
function Resource.Command(rest)
	local out = {}
	local sub, arg, arg2 = string.match(string.lower(rest or ''), '^(%S*)%s*(%S*)%s*(%S*)')
	local function Help() out[#out + 1] = Resource.HELP return out end
	if sub == 'custom' or sub == 'normal' then
		Resource.Choose('resourceStyle', string.upper(sub))
	elseif sub == 'scale' then
		-- percent; anything that is not a number is the default, a number outside 50 - 200 the nearest bound
		local percent = tonumber((string.gsub(arg, '%%', '')))
		Resource.Choose('resourceScale', Resource.ClampScale(percent and percent / 100 or nil))
	elseif sub == 'size' then
		local found
		for _, preset in ipairs(Resource.PRESETS) do
			if preset[1] == arg then found = preset end
		end
		if not found then return Help() end
		Resource.Choose('resourceScale', found[3])
	elseif sub == 'class' then
		local key
		for _, row in ipairs(Resource.CLASSES) do
			if string.lower(row[1]) == arg or string.lower((string.gsub(row[3], ' ', ''))) == arg then key = row[2] end
		end
		if not key or (arg2 ~= 'on' and arg2 ~= 'off') then return Help() end
		Resource.Choose(key, arg2 == 'on')
	elseif sub == 'combat' then
		-- "combat on": the bar is shown in combat only (hidden out of combat)
		if arg ~= 'on' and arg ~= 'off' then return Help() end
		Resource.Choose('resourceCombatOnly', arg == 'on')
	elseif sub == 'splitpower' then
		if arg ~= 'on' and arg ~= 'off' then return Help() end
		Resource.Choose('splitPower', arg == 'on')
	elseif sub == 'strip' then
		if arg == 'number' then
			if arg2 ~= 'on' and arg2 ~= 'off' then return Help() end
			Resource.Choose('resourceStripNumber', arg2 == 'on')
		elseif Resource.STRIP_MODES[string.upper(arg)] then
			Resource.Choose('resourceStrip', string.upper(arg))
		else
			return Help()
		end
	elseif sub == 'reset' then
		Resource.ResetPosition()
	elseif sub ~= '' then
		return Help()
	end
	if sub ~= '' and InCombatLockdown and InCombatLockdown() then out[#out + 1] = 'in combat: the bar follows when combat ends' end
	for _, line in ipairs(Resource.Lines()) do out[#out + 1] = line end
	if sub == '' then out[#out + 1] = Resource.HELP end
	return out
end
