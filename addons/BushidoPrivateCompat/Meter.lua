--[[
	BANZAI - Meter.lua  (Banzai Art)
	Part of BANZAI UI. Credits and notices: the docs folder of the Banzai addon.

	1.6.0-dev (part 3c of the ElvUI 1.6.0 port, job BZB-20261212-235804-EV3C): THE DAMAGE / HEALING METERS, ported
	from the EllesmereUI edition 1.1.2 (BanzaiEllesmere Match.lua and the BANZAI Weave half of Panels.lua). BANZAI's
	meter on ElvUI is two Details windows (1 DAMAGE, 2 HEALING) in Banzai Art's bamboo frame (Compat:PlaceDetails);
	their rows are BushidoPrivateRestore's (T.StyleDetailsWindows / Restore:ApplyDetailsStyle: CURRENT, COMPACT and
	now WEAVE). This file does what belongs to the live windows:

	  a fresh start   the meters reset with a new arena match or round, a battleground, a dungeon, raid or scenario
	                  (meterAutoReset, on by default) through Details' own Details:ResetSegmentData, both windows then on
	                  the current segment; never in combat (the end of combat does it), never while a Details window
	                  reads a secret size (looked again each RETRY.seconds, RETRY.tries times), never twice for nothing
	                  (after a reset nothing is reset again until the player has been in combat), not after a login or
	                  a /reload (the same match), never on another ElvUI profile than BANZAI's. /banzai meter reset by
	                  hand. On this client the game offers one reset of every segment: the earlier matches are gone
	                  from the meter after it.
	  BANZAI Weave    (BANZAI > LAYOUT > DETAILS > Meter style WEAVE): the rows as BANZAI's unit-frame bars - the bar
	                  texture in use (BANZAI > APPEARANCE > BAR TEXTURE: BANZAI Weave's strands, Theme:BarWeave, on
	                  every row a window has built), a row without a class (pets, unknown, ungrouped) a neutral BANZAI
	                  tone instead of white (Details' own class_colors for those tokens, what they held kept and given
	                  back), and the skin's own art held out of BANZAI's frame (its header strips, wallpaper, side bars,
	                  the round icon: each region put away and held by a hook on the region's own Show / SetShown /
	                  SetAlpha - Details' own regions, nothing of the game's - given back when Weave goes)
	  windows 3 and up  closed while BANZAI's frame stands (meterExtraWindows off, the default) through Details' own
	                  window call (ShutDown: the window on stand-by, nothing deleted); which ones BANZAI closed is kept
	                  per character and opened again when the choice allows them, the frame is switched off, or Banzai
	                  Art is off (another ElvUI profile, Restore Pre-Banzai)

	Out of combat only, except the strands (BANZAI's own textures on Details' own, insecure, row bars). One lazy look
	every LOOK_SECONDS while BANZAI Weave is on (Details builds rows as it needs them); nothing polls otherwise.

	WoW Forever (1.6.0 part 3e): the same, with Details installed there (instances, arenas and the game's instance
	answers are the 12.1 engine's).
]]
local _, ns = ...
local Theme = ns.Theme

local Meter = {}
ns.Meter = Meter

-- the places a fight belongs to: GetInstanceInfo's instance type
Meter.KINDS = { arena = 'arena match', pvp = 'battleground', party = 'dungeon', raid = 'raid', scenario = 'scenario' }
Meter.ROUND = 2 -- Enum.PvPMatchState.StartUp where the client names it: the gates of a round are about to open
Meter.RETRY = { seconds = 1.5, tries = 20 }
Meter.DETAILS_MAX = 10
Meter.LOOK_SECONDS = 5
Meter.DETAILS_NEUTRAL = { 'PET', 'UNKNOW', 'UNGROUPPLAYER' } -- Details' class tokens of a row without a class
-- the skin art of a Details window (EllesmereUI edition Panels.DETAILS_ART): paths from the window's base frame
Meter.DETAILS_ART = {
	{ 'cabecalho', 'atributo_icon' }, { 'cabecalho', 'ball' }, { 'cabecalho', 'ball_r' }, { 'cabecalho', 'emenda' }, { 'cabecalho', 'top_bg' },
	{ 'wallpaper' }, { 'barra_esquerda' }, { 'barra_direita' }, { 'barra_fundo' }, { 'titleBar' },
	{ 'rodape', 'esquerdo' }, { 'rodape', 'direita' }, { 'rodape', 'top_bg' },
}
Meter.resets, Meter.skips = 0, 0

local function IsSecret(value)
	return issecretvalue and issecretvalue(value) or false
end
local function InCombat()
	return (InCombatLockdown and InCombatLockdown()) and true or false
end
local function Print(message)
	print('|cff00ccffBanzai|r: ' .. tostring(message))
end

-- what waits for the end of combat, one function per key
local owed, owedOrder = {}, {}
local function AfterCombat(key, fn)
	if not owed[key] then owedOrder[#owedOrder + 1] = key end
	owed[key] = fn
end
function Meter.Owed(key) return owed[key] ~= nil end
function Meter.RunOwed()
	local order, list = owedOrder, owed
	owedOrder, owed = {}, {}
	for _, key in ipairs(order) do
		if list[key] then pcall(list[key]) end
	end
	return #order
end

-- 1.6.0 (part 3e): Retail and WoW Forever
function Meter.Supported()
	return true
end
local function Active()
	return ns.Compat and ns.Compat.Active and ns.Compat.Active() or false
end

---------------------------------------------------------------------------
-- Details
---------------------------------------------------------------------------
function Meter.DetailsLoaded()
	local details = _G.Details
	if not (type(details) == 'table' and type(details.GetInstance) == 'function') then return false end
	if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded('Details') and true or false end
	return true
end

-- a Details window by its number, open or not (nil: none)
local function Instance(index)
	local details = _G.Details
	local ok, instance = pcall(details.GetInstance, details, index)
	return (ok and type(instance) == 'table') and instance or nil
end
-- an OPEN Details window with its base frame (nil: closed or not built)
function Meter.Window(index)
	local instance = Instance(index)
	if not (instance and type(instance.baseframe) == 'table') then return nil end
	if type(instance.IsEnabled) == 'function' then
		local ok, open = pcall(instance.IsEnabled, instance)
		if not ok or not open then return nil end
	end
	return instance
end

-- does a window's frame read a secret size (12.x: Details' layout must wait)?
local function SecretSize(frame)
	if type(frame) ~= 'table' then return false end
	for _, method in ipairs({ 'GetWidth', 'GetHeight' }) do
		if type(frame[method]) == 'function' then
			local ok, value = pcall(frame[method], frame)
			if ok and IsSecret(value) then return true end
		end
	end
	return false
end
function Meter.DetailsSecret()
	for index = 1, 2 do
		local instance = Meter.Window(index)
		if instance and SecretSize(instance.baseframe) then return true end
	end
	return false
end
local function Busy() return InCombat() or Meter.DetailsSecret() end
Meter.Busy = Busy

-- does BANZAI's DAMAGE / HEALING frame stand (Banzai Art on, its frame switched on, Details there)?
function Meter.FrameStands()
	if not (Meter.Supported() and Active() and Meter.DetailsLoaded()) then return false end
	return Theme:DB().detailsFrame and true or false
end

-- is BANZAI Weave the meter style, inside BANZAI's frame?
function Meter.Weaving()
	return Meter.FrameStands() and Theme:DB().detailsStyle == 'WEAVE'
end

---------------------------------------------------------------------------
-- a fresh start (plain functions: tests/test_meter.lua)
---------------------------------------------------------------------------
-- where the player stands, as one word: nil in the open world, else '<kind>:<instance id>'
function Meter.Key(inInstance, kind, instanceID)
	if inInstance ~= true or type(kind) ~= 'string' or not Meter.KINDS[kind] then return nil end
	return kind .. ':' .. tostring((type(instanceID) == 'number') and instanceID or 0)
end

-- did the player arrive somewhere the meters start afresh? previous: the key before (nil: the open world)
function Meter.Arrived(previous, key)
	return key ~= nil and key ~= previous
end

-- is this match state the start of a round, coming from another state?
function Meter.RoundStarts(previousState, state)
	local startUp = (type(Enum) == 'table' and type(Enum.PvPMatchState) == 'table' and Enum.PvPMatchState.StartUp) or Meter.ROUND
	return state == startUp and previousState ~= startUp
end

function Meter.Here()
	local inInstance, kind, id = false, nil, nil
	if IsInInstance then
		local ok, a, b = pcall(IsInInstance)
		if ok and not IsSecret(a) and not IsSecret(b) then inInstance, kind = a and true or false, b end
	end
	if GetInstanceInfo then
		local ok, _, infoKind, _, _, _, _, _, instanceID = pcall(GetInstanceInfo)
		if ok then
			if type(infoKind) == 'string' and not IsSecret(infoKind) and Meter.KINDS[infoKind] then kind = infoKind end
			if type(instanceID) == 'number' and not IsSecret(instanceID) then id = instanceID end
		end
	end
	return Meter.Key(inInstance, kind, id), kind
end

local function MatchState()
	local pvp = _G.C_PvP
	if not (type(pvp) == 'table' and type(pvp.GetActiveMatchState) == 'function') then return nil end
	local ok, state = pcall(pvp.GetActiveMatchState)
	if not ok or IsSecret(state) or type(state) ~= 'number' then return nil end
	return state
end

-- BANZAI's two windows on the current segment (Details on the game's sessions: session type 1; a Details that counts
-- itself: segment 0)
local function ShowCurrent()
	local n = 0
	for index = 1, 2 do
		local instance = Meter.Window(index)
		if instance then
			if type(instance.GetSegmentType) == 'function' and type(instance.SetSegmentType) == 'function' then
				local ok, kind = pcall(instance.GetSegmentType, instance)
				if ok and not IsSecret(kind) and kind ~= 1 and pcall(instance.SetSegmentType, instance, 1, true) then n = n + 1 end
			elseif type(instance.GetSegment) == 'function' and type(instance.TrocaTabela) == 'function' then
				local ok, segment = pcall(instance.GetSegment, instance)
				if ok and not IsSecret(segment) and segment ~= 0 and pcall(instance.TrocaTabela, instance, 0) then n = n + 1 end
			end
		end
	end
	return n
end

-- which meter there is to reset: 'details', 'game' (the game's own sessions), nil
function Meter.Which()
	if Meter.DetailsLoaded() and type(_G.Details.ResetSegmentData) == 'function' then return 'details' end
	local meter = _G.C_DamageMeter
	if type(meter) == 'table' and type(meter.ResetAllCombatSessions) == 'function' then return 'game' end
	return nil
end

-- the reset itself, now. Returns true and the meter, or false and why not.
function Meter.Do(reason)
	if not Meter.Supported() then return false, 'WoW Forever (not yet)' end
	local which = Meter.Which()
	if not which then return false, 'no meter' end
	if InCombat() then return false, 'combat' end
	if which == 'details' then
		if Meter.DetailsSecret() then return false, 'secret' end
		local ok, err = pcall(_G.Details.ResetSegmentData, _G.Details)
		if not ok then return false, tostring(err) end
		Meter.moved = ShowCurrent()
	else
		local ok, err = pcall(_G.C_DamageMeter.ResetAllCombatSessions)
		if not ok then return false, tostring(err) end
	end
	Meter.fresh = true
	Meter.resets = Meter.resets + 1
	Meter.last = { reason = reason, meter = which }
	return true, which
end

-- asks for a reset: at once, at the end of combat, or once Details' sizes are plain again. Returns true when one is done
-- or on its way, else false and why not (off: the choice; inactive: another ElvUI profile than BANZAI's; fresh: nothing
-- fought since the last one; forever)
function Meter.Reset(reason, byHand)
	if not Meter.Supported() then return false, 'forever' end
	if not byHand then
		if not Theme:DB().meterAutoReset then return false, 'off' end
		if not Active() then return false, 'inactive' end
		-- nothing was fought since the last reset: there is nothing of an earlier match to take away
		if Meter.fresh then
			Meter.skips = Meter.skips + 1
			return false, 'fresh'
		end
	end
	Meter.generation = (Meter.generation or 0) + 1
	local generation, tries = Meter.generation, 0
	local function Try()
		if generation ~= Meter.generation then return end
		local done, why = Meter.Do(reason)
		if done then
			Print('the meters start afresh: ' .. tostring(reason) .. ((why == 'game') and ' (the game\'s own meter data)' or ''))
			return
		end
		if why == 'combat' then
			AfterCombat('meter:reset', Try)
		elseif why == 'secret' and tries < Meter.RETRY.tries and C_Timer and C_Timer.After then
			tries = tries + 1
			Meter.held = true
			C_Timer.After(Meter.RETRY.seconds, Try)
		else
			Meter.last = { reason = reason, failed = why }
			if byHand then Print('the meters could not be reset: ' .. tostring(why)) end
		end
	end
	Try()
	return true
end

-- the loading screen is over. isLogin / isReload: the same match as before, whatever the place is
function Meter.Entered(isLogin, isReload)
	local key, kind = Meter.Here()
	local previous = Meter.key
	local known = Meter.known
	Meter.key, Meter.known = key, true
	Meter.state = MatchState()
	if isLogin == true or isReload == true or not known then return false end
	if not Meter.Arrived(previous, key) then return false end
	return Meter.Reset('a new ' .. (Meter.KINDS[kind] or 'instance'))
end

-- the match state changed: a round of an arena match is about to begin
function Meter.StateChanged()
	local state = MatchState()
	local previous = Meter.state
	Meter.state = state
	if state == nil or not Meter.RoundStarts(previous, state) then return false end
	local _, kind = Meter.Here()
	if kind ~= 'arena' then return false end
	return Meter.Reset('a new arena round')
end

---------------------------------------------------------------------------
-- BANZAI Weave on the live windows
---------------------------------------------------------------------------
-- the bar texture in use on every row a window has built so far (off: BANZAI's sheets put away). Returns the rows on.
function Meter.WeaveRows(on)
	if not Meter.DetailsLoaded() then return 0 end
	local n = 0
	for index = 1, 2 do
		local instance = Meter.Window(index)
		local rows = instance and instance.barras
		if type(rows) == 'table' then
			for _, line in ipairs(rows) do
				local bar = type(line) == 'table' and line.statusbar or nil
				if type(bar) == 'table' and bar.GetStatusBarTexture then
					-- (a row that already carries its entry is only shown or hidden: nothing is built twice)
					local entry = Theme:BarWeaveOf(bar)
					if on and not entry then entry = Theme:BarWeave(bar) end
					if entry then
						if entry.shown ~= on then Theme:ShowBarWeave(entry, on) end
						if on then n = n + 1 end
					end
				end
			end
		end
	end
	return n
end

-- A row without a class is a neutral BANZAI tone, never white: Details' own colour table for those tokens, what it
-- held kept (BanzaiCompatDB.detailsColors, account-wide as Details' table is) and given back.
function Meter.NeutralRows(on)
	local colors = type(_G.Details) == 'table' and _G.Details.class_colors or nil
	if type(colors) ~= 'table' then return 0 end
	local root = Theme:Root()
	local n = 0
	if on then
		root.detailsColors = root.detailsColors or {}
		local tone = Theme.NEUTRAL_ROW
		for _, token in ipairs(Meter.DETAILS_NEUTRAL) do
			if root.detailsColors[token] == nil then
				local c = colors[token]
				root.detailsColors[token] = (type(c) == 'table') and { c[1], c[2], c[3], c[4] } or false
			end
			local c = colors[token]
			if not (type(c) == 'table' and c[1] == tone[1] and c[2] == tone[2] and c[3] == tone[3]) then
				colors[token] = { tone[1], tone[2], tone[3], 1 }
				n = n + 1
			end
		end
	elseif type(root.detailsColors) == 'table' then
		for token, kept in pairs(root.detailsColors) do
			colors[token] = (type(kept) == 'table') and { kept[1], kept[2], kept[3], kept[4] } or nil
			n = n + 1
		end
		root.detailsColors = nil
	end
	return n
end

-- the skin's art: put away and held while BANZAI Weave stands, given back after
local quiet = setmetatable({}, { __mode = 'k' }) -- [region] = { on, shown, alpha, hooked, busy }: BANZAI's own book

local function ArtRegion(base, path)
	local at = base
	for _, key in ipairs(path) do
		if type(at) ~= 'table' then return nil end
		at = at[key]
	end
	return (type(at) == 'table' and type(at.SetAlpha) == 'function' and type(at.Hide) == 'function') and at or nil
end

-- is a region drawn now?
local function Loud(region)
	local okS, shown = pcall(region.IsShown, region)
	local okA, alpha = pcall(region.GetAlpha, region)
	if okS and shown == false then return false end
	if okA and type(alpha) == 'number' and not IsSecret(alpha) and alpha <= 0 then return false end
	return true
end

-- puts a held region away (also what the hooks call: Details has just shown it or given it an alpha)
local function Still(region)
	local q = quiet[region]
	if not (q and q.on) or q.busy then return end
	q.busy = true
	pcall(region.SetAlpha, region, 0)
	pcall(region.Hide, region)
	q.busy = false
end

local function Guard(region, q)
	if q.hooked ~= nil then return q.hooked end
	q.hooked = false
	if type(hooksecurefunc) ~= 'function' then return false end
	q.hooked = pcall(function()
		for _, method in ipairs({ 'Show', 'SetShown', 'SetAlpha' }) do
			if type(region[method]) == 'function' then hooksecurefunc(region, method, Still) end
		end
	end)
	return q.hooked
end

-- every art region of a window that is there, in order
function Meter.Art(instance)
	local out = {}
	local base = type(instance) == 'table' and instance.baseframe or nil
	if type(base) ~= 'table' then return out end
	for _, path in ipairs(Meter.DETAILS_ART) do
		local region = ArtRegion(base, path)
		if region then out[#out + 1] = region end
	end
	return out
end

-- how many art regions of a window are drawn now
function Meter.LoudArt(instance)
	local n = 0
	for _, region in ipairs(Meter.Art(instance)) do
		if Loud(region) then n = n + 1 end
	end
	return n
end

-- puts a window's art away and holds it there. Returns how many regions were drawn and are not any more.
function Meter.QuietArt(instance)
	local n = 0
	for _, region in ipairs(Meter.Art(instance)) do
		local q = quiet[region]
		if not q then
			local okS, shown = pcall(region.IsShown, region)
			local okA, alpha = pcall(region.GetAlpha, region)
			q = { shown = not (okS and shown == false), alpha = (okA and type(alpha) == 'number' and not IsSecret(alpha)) and alpha or 1 }
			quiet[region] = q
		end
		q.on = true
		Guard(region, q)
		if Loud(region) then
			Still(region)
			n = n + 1
		end
	end
	return n
end

-- lets a window's art go: every region as it was, then Details' own drawing of its skin
function Meter.ReleaseArt(instance)
	local n = 0
	for _, region in ipairs(Meter.Art(instance)) do
		local q = quiet[region]
		if q and q.on then
			q.on = false
			pcall(region.SetAlpha, region, q.alpha)
			pcall(region.SetShown, region, q.shown)
			n = n + 1
		end
	end
	if n > 0 and type(instance.ChangeSkin) == 'function' then pcall(instance.ChangeSkin, instance) end
	return n
end
function Meter.ArtHeld(region) local q = quiet[region] return (q and q.on) and true or false end

---------------------------------------------------------------------------
-- Details windows 3 and up
---------------------------------------------------------------------------
-- how many Details windows beyond the two are open now
function Meter.ExtraWindows()
	if not Meter.DetailsLoaded() then return 0 end
	local n = 0
	for index = 3, Meter.DETAILS_MAX do
		if Meter.Window(index) then n = n + 1 end
	end
	return n
end

function Meter.CloseExtra()
	if not Meter.FrameStands() or Theme:DB().meterExtraWindows or Busy() then return 0 end
	local root = Theme:Root()
	local key = Theme.CharKey()
	local n = 0
	for index = 3, Meter.DETAILS_MAX do
		local instance = Meter.Window(index)
		local close = instance and (instance.ShutDown or instance.DesativarInstancia) or nil
		if type(close) == 'function' and pcall(close, instance) then
			root.detailsExtra = root.detailsExtra or {}
			root.detailsExtra[key] = root.detailsExtra[key] or {}
			root.detailsExtra[key][index] = true
			n = n + 1
		end
	end
	Meter.extraClosed = (Meter.extraClosed or 0) + n
	return n
end

function Meter.ReopenExtra()
	local root = Theme:Root()
	local key = Theme.CharKey()
	local closed = type(root.detailsExtra) == 'table' and root.detailsExtra[key] or nil
	if type(closed) ~= 'table' or not Meter.DetailsLoaded() or Busy() then return 0 end
	local n = 0
	for index in pairs(closed) do
		local instance = Instance(index)
		local open = instance and (instance.EnableInstance or instance.AtivarInstancia) or nil
		if type(open) == 'function' and not Meter.Window(index) and pcall(open, instance) then n = n + 1 end
	end
	root.detailsExtra[key] = nil
	if next(root.detailsExtra) == nil then root.detailsExtra = nil end
	return n
end

-- what the choice says now: closed while BANZAI's frame stands and the choice is off, else given back. Returns the
-- windows closed (positive) or opened again (negative).
function Meter.ExtraLook()
	if Meter.FrameStands() and not Theme:DB().meterExtraWindows then return Meter.CloseExtra() end
	return -Meter.ReopenExtra()
end

---------------------------------------------------------------------------
-- the look
---------------------------------------------------------------------------
local function Ticker(on)
	if on and not Meter.ticker and C_Timer and C_Timer.NewTicker then
		Meter.ticker = C_Timer.NewTicker(Meter.LOOK_SECONDS, function() Meter.Look() end)
	elseif not on and Meter.ticker then
		if Meter.ticker.Cancel then Meter.ticker:Cancel() end
		Meter.ticker = nil
	end
end

-- everything as the choices say. Returns the rows with BANZAI's bar texture (or nil and why nothing was done).
function Meter.Look()
	if not Meter.DetailsLoaded() then
		Ticker(false)
		return nil, 'no Details'
	end
	local weave = Meter.Weaving()
	Ticker(weave)
	local rows = Meter.WeaveRows(weave) -- BANZAI's own textures on Details' insecure rows: in combat too
	Meter.rows = rows
	if Busy() then
		AfterCombat('meter:look', Meter.Look)
		return rows, 'later'
	end
	Meter.NeutralRows(weave)
	for index = 1, 2 do
		local instance = Instance(index)
		if instance then
			if weave then Meter.QuietArt(instance) else Meter.ReleaseArt(instance) end
		end
	end
	Meter.ExtraLook()
	return rows
end

-- Compat's RefreshAll (a choice, Banzai Art on / off)
function Meter:Refresh()
	return Meter.Look()
end

---------------------------------------------------------------------------
-- events
---------------------------------------------------------------------------
do
	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'PLAYER_ENTERING_WORLD', 'PVP_MATCH_STATE_CHANGED', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED' }) do pcall(events.RegisterEvent, events, event) end
	events:SetScript('OnEvent', function(_, event, a, b)
		if not Meter.Supported() then return end
		if event == 'PLAYER_REGEN_DISABLED' then
			Meter.fresh = nil -- something is fought: the next match has something to take away
		elseif event == 'PLAYER_REGEN_ENABLED' then
			Meter.RunOwed()
		elseif event == 'PLAYER_ENTERING_WORLD' then
			Meter.Entered(a, b)
			Meter.Look()
		else
			Meter.StateChanged()
		end
	end)
	Meter.events = events
end

---------------------------------------------------------------------------
-- /banzai meter, /banzai status, the DETAILS page
---------------------------------------------------------------------------
function Meter.Lines()
	local db = Theme:DB()
	local lines = {}
	local which = Meter.Which()
	lines[#lines + 1] = 'Meter: ' .. ((which == 'details') and 'Details (its windows 1 and 2 in BANZAI\'s DAMAGE / HEALING frame)' or (which == 'game') and 'the game\'s own meter data' or 'none')
		.. '; style ' .. tostring(db.detailsStyle) .. ((db.detailsStyle == 'WEAVE') and (' (' .. tostring(Meter.rows or 0) .. ' rows with BANZAI\'s bar texture at the last look)') or '')
	lines[#lines + 1] = 'Reset with a new arena match or round, a battleground, a new instance: ' .. (db.meterAutoReset and 'ON' or 'off') .. '  (resets this session: ' .. Meter.resets .. ')'
	lines[#lines + 1] = 'Details windows 3 and up: ' .. (db.meterExtraWindows and 'allowed' or 'closed while BANZAI\'s meter frame stands') .. ' (open now: ' .. Meter.ExtraWindows() .. ')'
	if Meter.last then
		lines[#lines + 1] = 'Last: ' .. tostring(Meter.last.reason) .. (Meter.last.failed and (' - not done: ' .. tostring(Meter.last.failed)) or '')
	end
	if not Meter.Supported() then lines[#lines + 1] = 'WoW Forever: the meter reset and the extra windows are not on this client yet - your choices are kept' end
	return lines
end

Meter.HELP = '/banzai meter reset | autoreset on|off | extra on|off'
-- a choice stored and looked at at once (BANZAI > LAYOUT > DETAILS and /banzai meter: one implementation)
function Meter.Choose(key, value)
	if key ~= 'meterAutoReset' and key ~= 'meterExtraWindows' then return false end
	Theme:DB()[key] = value and true or false
	pcall(Meter.Look)
	return true
end

-- /banzai meter ...: returns the lines to print
function Meter.Command(rest)
	local sub, arg = string.match(string.lower(rest or ''), '^(%S*)%s*(%S*)')
	local out = {}
	if sub == 'reset' then
		local ok, why = Meter.Reset('by hand', true)
		if not ok then out[#out + 1] = 'the meters could not be reset: ' .. tostring(why) end
		return out
	elseif sub == 'autoreset' or sub == 'extra' then
		if arg ~= 'on' and arg ~= 'off' then return { Meter.HELP } end
		Meter.Choose(sub == 'autoreset' and 'meterAutoReset' or 'meterExtraWindows', arg == 'on')
	elseif sub ~= '' then
		return { Meter.HELP }
	end
	for _, line in ipairs(Meter.Lines()) do out[#out + 1] = line end
	if sub == '' then out[#out + 1] = Meter.HELP end
	return out
end
