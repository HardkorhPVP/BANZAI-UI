-- 1.6.0-dev (part 3c): THE METERS on ElvUI (Banzai Art Meter.lua, from the EllesmereUI edition 1.1.2 Match.lua and the
-- BANZAI Weave half of Panels.lua) - the reset with a new match, round or instance (never in combat, never with a secret
-- size, never twice for nothing, not after a login or a reload, never on another ElvUI profile), BANZAI Weave on the live
-- rows (the bar texture in use, the neutral rows, the skin's art held and given back), Details windows 3 and up closed
-- and opened again, /banzai meter. Run on Retail and on WoW Forever (not yet there: nothing reset, closed or drawn).
local ns = HK_NS
local Theme, Meter = ns.Theme, ns.Meter
local FOREVER = HK_FLAVOR == 'forever'
local NAME = 'JiberishUI - Bushido Private'
HK_ElvData.current = NAME

-- hooks that run (as the client's): the art hold is tested by Details showing a held region again
function hooksecurefunc(a, b, c)
	HK_HOOKS[#HK_HOOKS + 1] = { a, b, c }
	local orig = a[b]
	a[b] = function(...) local r = { orig(...) } c(...) return unpack(r) end
end

-- the place and the match, as the tests set them
HK_INSTANCE_ID, HK_MATCH_STATE = 0, nil
function GetInstanceInfo() return 'Somewhere', HK_INSTANCE, 0, '', 5, 0, false, HK_INSTANCE_ID end
C_PvP.GetActiveMatchState = function() return HK_MATCH_STATE end
-- Details' reset and segment calls
HK_RESETS = 0
function Details:ResetSegmentData() HK_RESETS = HK_RESETS + 1 end
local Window = getmetatable(HK_DetailsWindow)
function Window:TrocaTabela(segment) self.segmento = segment end
function Window:ShutDown() self.ativa = false self.shutdowns = (self.shutdowns or 0) + 1 end
function Window:ChangeSkin() self.skinChanged = (self.skinChanged or 0) + 1 end
-- windows 3 and 4: a character that once ran a four-window layout
local extra = {}
for id = 3, 4 do extra[id] = setmetatable({ meu_id = id, ativa = true, window_scale = 0.75, row_info = {}, baseframe = HK_NewFrame('Frame', nil, UIParent) }, Window) end
local getInstance = Details.GetInstance
function Details:GetInstance(id) if extra[id] then return extra[id] end return getInstance(self, id) end

local function Fresh()
	HK_IN_COMBAT = false
	HK_ElvData.current = NAME
	HK_INSTANCE, HK_INSTANCE_ID, HK_MATCH_STATE = 'none', 0, nil
	local db = Theme:DB()
	db.meterAutoReset, db.meterExtraWindows, db.detailsFrame, db.detailsStyle = true, false, true, 'CURRENT'
	Meter.fresh, Meter.generation = nil, nil
end
Fresh()

test('3c the plain rules of a fresh start: where the player stands as one word, an arrival, the start of an arena round', function()
	expectEq(Meter.Key(true, 'arena', 572), 'arena:572', 'an arena')
	expectEq(Meter.Key(true, 'none', 0), nil, 'the open world')
	expectEq(Meter.Key(false, 'arena', 572), nil, 'not inside')
	expectEq(Meter.Key(true, 'party', nil), 'party:0', 'an instance without its id')
	expect(Meter.Arrived(nil, 'pvp:30'), 'from the open world into a battleground')
	expect(Meter.Arrived('arena:572', 'arena:617'), 'from one arena to another')
	expect(not Meter.Arrived('arena:572', 'arena:572'), 'the same place')
	expect(not Meter.Arrived('arena:572', nil), 'back to the open world: nothing to reset')
	expect(Meter.RoundStarts(1, 2), 'a round\'s gates about to open')
	expect(not Meter.RoundStarts(2, 2), 'not twice')
	expect(not Meter.RoundStarts(2, 3), 'another state')
	expectEq(tostring(Theme.DEFAULTS.meterAutoReset) .. '/' .. tostring(Theme.DEFAULTS.meterExtraWindows), 'true/false', 'the reset on, windows 3 and up closed by default')
end)

-- 1.6.0 (part 3e): WoW Forever has the meters too - every test below runs there as well
if FOREVER then
	test('3e WoW Forever: the meters run - a new arena resets them, windows 3 and up close, BANZAI Weave runs', function()
		Fresh()
		expect(Meter.Supported(), 'on WoW Forever')
		Meter.Entered(false, false)
		HK_INSTANCE, HK_INSTANCE_ID = 'arena', 572
		local before = HK_RESETS
		Meter.Entered(false, false)
		expect(HK_RESETS > before or Meter.owed, 'a new arena: reset (or owed until it may run)')
		Theme:DB().detailsStyle = 'WEAVE'
		expect(not HK_FindString(Meter.Lines(), 'not on this client'), 'no "not on this client" line')
		Fresh()
	end)
end

test('3c the reset: a new arena, battleground or instance - not at a login, a reload or the first look; both windows on the current segment; never twice for nothing', function()
	Fresh()
	HK_RESETS, HK_PRINTS = 0, {}
	Meter.known, Meter.key = nil, nil
	HK_INSTANCE, HK_INSTANCE_ID = 'arena', 572
	expectEq(Meter.Entered(false, false), false, 'the first look: the match the player is already in')
	HK_INSTANCE, HK_INSTANCE_ID = 'none', 0
	Meter.Entered(false, false)
	HK_INSTANCE, HK_INSTANCE_ID = 'arena', 617
	expectEq(Meter.Entered(true, false), false, 'a login: the same match')
	HK_INSTANCE, HK_INSTANCE_ID = 'none', 0
	Meter.Entered(false, false)
	HK_INSTANCE, HK_INSTANCE_ID = 'arena', 617
	expectEq(Meter.Entered(false, true), false, 'a reload: the same match')
	expectEq(HK_RESETS, 0, 'nothing reset so far')
	HK_INSTANCE, HK_INSTANCE_ID = 'none', 0
	Meter.Entered(false, false)
	HK_DetailsWindow.segmento, HK_DetailsWindow2.segmento = -1, 2
	HK_INSTANCE, HK_INSTANCE_ID = 'pvp', 30
	expect(Meter.Entered(false, false), 'a battleground: the meters start afresh')
	expectEq(HK_RESETS, 1, 'Details\' own reset')
	expectEq(HK_DetailsWindow.segmento .. '/' .. HK_DetailsWindow2.segmento, '0/0', 'both windows on the current segment')
	expect(HK_FindString(HK_PRINTS, 'the meters start afresh: a new battleground'), 'said')
	HK_INSTANCE, HK_INSTANCE_ID = 'none', 0
	Meter.Entered(false, false)
	HK_INSTANCE, HK_INSTANCE_ID = 'party', 2649
	local ok, why = Meter.Entered(false, false)
	expectEq(tostring(ok) .. '/' .. tostring(why), 'false/fresh', 'nothing fought since: nothing to take away')
	expectEq(HK_RESETS, 1, 'not reset twice')
	HK_Fire('PLAYER_REGEN_DISABLED')
	expectEq(Meter.fresh, nil, 'a fight: the next match has something to take away')
	HK_INSTANCE, HK_INSTANCE_ID = 'raid', 2657
	Meter.Entered(false, false)
	expectEq(HK_RESETS, 2, 'a raid: reset')
	Fresh()
end)

test('3c the reset waits: in combat until it ends, a secret window size looked at again; off, another profile and an arena round', function()
	Fresh()
	HK_RESETS = 0
	HK_IN_COMBAT = true
	expect(Meter.Reset('a new arena match'), 'on its way')
	expectEq(HK_RESETS, 0, 'never in combat')
	expect(Meter.Owed('meter:reset'), 'owed')
	HK_IN_COMBAT = false
	HK_Fire('PLAYER_REGEN_ENABLED')
	expectEq(HK_RESETS, 1, 'when combat ends')
	Meter.fresh = nil
	local base = HK_DetailsWindow.baseframe
	base.GetWidth = function() return HK_Secret('width') end
	HK_TIMERS = {}
	Meter.Reset('a new arena match')
	expectEq(HK_RESETS, 1, 'a secret size: not now')
	expectEq(#HK_TIMERS, 1, 'looked at again later')
	base.GetWidth = nil
	HK_RunTimers()
	expectEq(HK_RESETS, 2, 'done once the size is plain')
	Meter.fresh = nil
	Theme:DB().meterAutoReset = false
	local ok, why = Meter.Reset('a new arena match')
	expectEq(tostring(ok) .. '/' .. tostring(why), 'false/off', 'switched off')
	Theme:DB().meterAutoReset = true
	HK_ElvData.current = 'HARDKORHUI'
	ok, why = Meter.Reset('a new arena match')
	expectEq(tostring(ok) .. '/' .. tostring(why), 'false/inactive', 'another ElvUI profile: Details is not BANZAI\'s business')
	HK_ElvData.current = NAME
	-- by hand: always (fresh or not)
	Meter.fresh = true
	local lines = Meter.Command('reset')
	expectEq(#lines, 0, 'by hand: done (the line comes from the reset itself)')
	expectEq(HK_RESETS, 3, 'reset by hand')
	-- an arena round about to begin
	Meter.fresh = nil
	HK_INSTANCE, HK_INSTANCE_ID = 'arena', 572
	HK_MATCH_STATE = 1
	Meter.StateChanged()
	HK_MATCH_STATE = 2
	expect(Meter.StateChanged(), 'a new arena round')
	expectEq(HK_RESETS, 4, 'reset')
	Meter.fresh = nil
	HK_INSTANCE = 'pvp'
	HK_MATCH_STATE = 1
	Meter.StateChanged()
	HK_MATCH_STATE = 2
	expect(not Meter.StateChanged(), 'a battleground\'s round: the arrival did it')
	Fresh()
end)

test('3c Details windows 3 and up: closed while BANZAI\'s frame stands (through Details, kept per character), opened again when allowed, the frame off or another profile; never in combat', function()
	Fresh()
	extra[3].ativa, extra[4].ativa = true, true
	HK_IN_COMBAT = true
	expectEq(Meter.CloseExtra(), 0, 'never in combat')
	HK_IN_COMBAT = false
	expectEq(Meter.ExtraWindows(), 2, 'two windows beyond the two')
	ns.Compat:Set('meterExtraWindows', false) -- Banzai Art's refresh looks at once (Compat MODULES)
	expect(not extra[3].ativa and not extra[4].ativa, 'closed')
	expectEq(extra[3].shutdowns, 1, 'through Details\' own ShutDown')
	expect(HK_DetailsWindow.ativa and HK_DetailsWindow2.ativa, 'DAMAGE and HEALING stay')
	local kept = Theme:Root().detailsExtra[Theme.CharKey()]
	expect(kept[3] and kept[4], 'which ones kept for this character')
	Meter.Command('extra on')
	expect(extra[3].ativa and extra[4].ativa, 'allowed: opened again')
	expectEq(Theme:Root().detailsExtra, nil, 'nothing kept any more')
	Meter.Command('extra off')
	expect(not extra[3].ativa, 'closed again')
	Theme:DB().detailsFrame = false
	Meter.Look()
	expect(extra[3].ativa and extra[4].ativa, 'BANZAI\'s frame switched off: opened again')
	Theme:DB().detailsFrame = true
	Meter.Look()
	HK_ElvData.current = 'HARDKORHUI'
	Meter.Look()
	expect(extra[3].ativa, 'another ElvUI profile (Restore Pre-Banzai): opened again')
	Fresh()
	Meter.Look()
	extra[3].ativa, extra[4].ativa = true, true
	Theme:Root().detailsExtra = nil
end)

test('3c BANZAI Weave on the live rows: the bar texture in use on every row Details built, rows without a class neutral, the skin\'s art held; all given back with another style', function()
	Fresh()
	HK_TICKERS = {}
	local hooks = #HK_HOOKS
	-- rows Details built, and its skin's art
	local function Rows(window, n)
		window.barras = {}
		for i = 1, n do
			local line = { statusbar = HK_NewFrame('StatusBar', nil, window.baseframe) }
			line.statusbar.w, line.statusbar.h = 200, 20
			window.barras[i] = line
		end
	end
	Rows(HK_DetailsWindow, 3)
	Rows(HK_DetailsWindow2, 2)
	local base = HK_DetailsWindow.baseframe
	base.wallpaper = HK_NewFrame('Texture', nil, base)
	base.cabecalho = { top_bg = HK_NewFrame('Texture', nil, base), ball = HK_NewFrame('Texture', nil, base) }
	base.wallpaper.alpha = 0.8
	Details.class_colors = { PET = { 0.3, 0.4, 1 }, UNKNOW = { 0.2, 0.2, 0.2 }, MAGE = { 0.25, 0.78, 0.92 } }
	Theme:DB().detailsStyle = 'WEAVE'
	expect(Meter.Weaving(), 'BANZAI Weave inside BANZAI\'s frame')
	local rows = Meter.Look()
	expectEq(rows, 5, 'every row of both windows')
	expectEq(Theme:BarWeaveState(HK_DetailsWindow.barras[1].statusbar), 'WEAVE', 'the bar texture in use (BANZAI Weave)')
	expectEq(#HK_TICKERS, 1, 'one lazy look for the rows Details builds later')
	Rows(HK_DetailsWindow2, 4)
	expectEq(Meter.Look(), 7, 'new rows get it at the next look')
	expectEq(#HK_TICKERS, 1, 'still one look')
	local tone = Theme.NEUTRAL_ROW
	expectEq(table.concat(Details.class_colors.PET, ',', 1, 3), table.concat(tone, ','), 'a pet\'s row: the neutral BANZAI tone')
	expectEq(table.concat(Details.class_colors.UNGROUPPLAYER, ',', 1, 3), table.concat(tone, ','), 'an ungrouped player\'s too')
	expectEq(Details.class_colors.MAGE[1], 0.25, 'a class keeps its colour')
	expect(not base.wallpaper.shown and base.wallpaper.alpha == 0, 'the skin\'s wallpaper put away')
	expect(not base.cabecalho.top_bg.shown, 'its header strip too')
	base.wallpaper:Show()
	expect(not base.wallpaper.shown, 'Details shows it again: held')
	base.wallpaper:SetAlpha(0.8)
	expectEq(base.wallpaper.alpha, 0, 'held at alpha 0')
	for i = hooks + 1, #HK_HOOKS do
		local region = HK_HOOKS[i][1]
		expect(region == base.wallpaper or region == base.cabecalho.top_bg or region == base.cabecalho.ball, 'only Details\' own art regions are hooked')
	end
	-- in combat the strands still follow (BANZAI's own textures); the rest waits
	HK_IN_COMBAT = true
	Theme:DB().detailsStyle = 'CURRENT'
	Meter.Look()
	expectEq(Theme:BarWeaveState(HK_DetailsWindow.barras[1].statusbar), 'SMOOTH', 'the strands put away at once')
	expect(not base.wallpaper.shown, 'the art waits for the end of combat')
	HK_IN_COMBAT = false
	HK_Fire('PLAYER_REGEN_ENABLED')
	expect(base.wallpaper.shown and base.wallpaper.alpha == 0.8, 'the art given back as it was')
	expectEq(HK_DetailsWindow.skinChanged, 1, 'Details draws its skin again itself')
	expectEq(Details.class_colors.PET[3], 1, 'the pet\'s colour given back')
	expectEq(Details.class_colors.UNGROUPPLAYER, nil, 'a colour that was not there is gone again')
	expectEq(Theme:Root().detailsColors, nil, 'nothing kept any more')
	base.wallpaper:Show()
	expect(base.wallpaper.shown, 'no longer held')
	Theme:DB().detailsStyle = 'WEAVE'
	HK_ElvData.current = 'HARDKORHUI'
	expect(not Meter.Weaving(), 'another ElvUI profile: not woven')
	Fresh()
	Meter.Look()
end)

test('3c /banzai meter: reset, autoreset on|off, extra on|off; the lines', function()
	Fresh()
	local lines = Meter.Command('')
	expectEq(lines[#lines], Meter.HELP, 'the lines and the help')
	expect(HK_FindString(lines, 'Reset with a new arena match or round'), 'the reset in words')
	Meter.Command('autoreset off')
	expectEq(Theme:DB().meterAutoReset, false, 'autoreset off')
	Meter.Command('autoreset on')
	expectEq(Theme:DB().meterAutoReset, true, 'autoreset on')
	expectEq(Meter.Command('autoreset maybe')[1], Meter.HELP, 'a switch without on / off: the help')
	expectEq(Meter.Command('dance')[1], Meter.HELP, 'an unknown word: the help')
	Fresh()
	Meter.Look()
end)
