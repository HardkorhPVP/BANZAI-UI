--[[
	BANZAI - Setup.lua  (Banzai)
	Part of BANZAI UI. Credits and notices: the docs folder of the Banzai addon.

	1.6.0-dev (part 3d of the ElvUI 1.6.0 port; PLN1 item 7): BANZAI SETS ITSELF UP ONCE ON EVERY CHARACTER.
	Darren, 2026-12-12 23:57 UTC, decision E ("Do as you suggest"): ElvUI auto-applies once per character; no Saybrr /
	BANZAI pop-up on ElvUI (Saybrr needs EllesmereUI); the conflict warning stays (Conflicts.lua). Ported from the
	EllesmereUI edition 1.1.2 (Setup.lua: Login, ApplyNow, AutoCommand, Lines; Commands.lua: the reload question's
	kill switch, here Restore:AskReload).

	ElvUI keeps one profile per character (ElvDB.profileKeys). Unlike EllesmereUI's single account-wide profile, nothing
	another character does moves this one off BANZAI. The rule: BANZAI loaded on a character is that character's UI.
	At each login (Restore:OnLogin, 3 s after the world is entered), with the automatic setup on (account-wide; on
	unless /banzai autoapply off):
	  NEW       this character has never applied BANZAI: APPLY BANZAI by itself. It is the same apply as HOME > Apply /
	            repair and /banzai apply: Character Sync takes the pre-Banzai backup first, gives the master's settings
	            when there is a master, and reuses the shared BANZAI profile. Then ONE question: reload now, so ElvUI
	            builds its frames from the BANZAI profile. It is asked once: every later login finds BANZAI in place
	            and asks nothing (ElvUI keeps the character's profile).
	  APPLIED   BANZAI is applied and its profile is this character's ElvUI profile: nothing.
	  AWAY      BANZAI is applied, but another ElvUI profile is active (ElvUI's Profiles page, a profile import,
	            another installer): BANZAI's profile is made active again. That is APPLY BANZAI on the shared profile,
	            with nothing rebuilt. One chat line says so and how to keep the other profile (/banzai restore), then
	            the question.
	  SPEC      as AWAY, but ElvUI's own spec profiles (LibDualSpec) are on for this character: ElvUI's choice wins,
	            and one chat line says so.
	  RESTORED  Restore Pre-Banzai ran on this character (record.restored, from any version): BANZAI stays off here
	            until /banzai apply (or HOME > Apply / repair) turns it on again. One chat line says so.
	  OFF       /banzai autoapply off: Apply BANZAI by hand, as in 1.5.3.
	  REFUSED   an addon BANZAI does not run beside (Conflicts.lua): nothing.
  BLOCKED   1.6.0 part 3e, WoW Forever: a NEW or AWAY character while a required component is not ready there
            (Restore:Preflight - the same check APPLY BANZAI makes on that client). Nothing is applied and nothing is
            asked; one chat line names what is missing and /banzai forever lists every component. The next login
            looks again.
	Never in combat. A login in combat waits for the end of combat (PLAYER_REGEN_ENABLED), then looks again: a /banzai
	apply, a restore or /banzai autoapply off in the meantime wins.
]]
local _, ns = ...
local T = ns.Transform

local Setup = {}
ns.Setup = Setup

local function Engine()
	local engine = _G.ElvUI
	return engine and engine[1]
end

local function DB()
	_G.BushidoPrivateRestoreDB = _G.BushidoPrivateRestoreDB or {}
	return _G.BushidoPrivateRestoreDB
end

local function Print(...)
	local R = ns.Restore
	if R and R.Print then return R.Print(...) end
	print('|cff00ccffBanzai|r:', ...)
end

-- this character's record (never made here: a character BANZAI never touched keeps having none)
local function Record()
	local E = Engine()
	local characters = DB().characters
	return (E and E.mynameRealm and type(characters) == 'table') and characters[E.mynameRealm] or nil
end

-- this character's ElvUI profile now (nil: ElvUI does not say)
local function Current()
	local E = Engine()
	if not (E and E.data and E.data.GetCurrentProfile) then return nil end
	local ok, name = pcall(E.data.GetCurrentProfile, E.data)
	return (ok and type(name) == 'string') and name or nil
end
Setup.Current = Current

-- ElvUI's spec profiles (LibDualSpec, which ElvUI adds to its own database) are on for this character
local function SpecProfiles()
	local E = Engine()
	local data = E and E.data
	if not (data and data.IsDualSpecEnabled) then return false end
	local ok, on = pcall(data.IsDualSpecEnabled, data)
	return (ok and on) and true or false
end
Setup.SpecProfiles = SpecProfiles

-- the automatic setup (account-wide: on unless it was switched off)
function Setup.Auto() return DB().autoApply ~= false end

-- WoW Forever (part 3e): what stops APPLY BANZAI on this client now (Restore:Preflight's answer), or nil
function Setup.Blocked()
	if not (ns.Flavor and ns.Flavor.IsForever and ns.Flavor.IsForever()) then return nil end
	local R = ns.Restore
	if not (R and R.Preflight) then return nil end
	local ok, pre = pcall(R.Preflight, R)
	if not ok then return 'the component check failed: ' .. tostring(pre) end
	return type(pre) == 'table' and pre.blocked or nil
end

-- REFUSED | OFF | APPLIED | AWAY | SPEC | RESTORED | BLOCKED | NEW (the header has what each one means)
function Setup.State()
	if ns.Conflicts and ns.Conflicts.Refused() then return 'REFUSED' end
	if not Setup.Auto() then return 'OFF' end
	local record = Record()
	if record and record.applied then
		if Current() == T.PROFILE then return 'APPLIED' end
		if SpecProfiles() then return 'SPEC' end
		return Setup.Blocked() and 'BLOCKED' or 'AWAY'
	end
	if record and record.restored then return 'RESTORED' end
	return Setup.Blocked() and 'BLOCKED' or 'NEW'
end

-- The setup's question, in words (kind: NEW | AWAY; Restore:AskReload shows it while the setup runs)
function Setup.Question(kind)
	local E = Engine()
	local who = (E and E.myname) or (UnitName and UnitName('player')) or 'this character'
	if type(who) ~= 'string' or (issecretvalue and issecretvalue(who)) then who = 'this character' end
	if kind == 'AWAY' then
		return 'BANZAI IS ACTIVE AGAIN ON ' .. string.upper(who) .. '\n\nThe ElvUI profile "' .. tostring(Setup.from or '?') .. '" was active. BANZAI is this character\'s UI, so "' .. T.PROFILE .. '" is active again.'
			.. ' Reload once so ElvUI builds its frames from it.\n\nTo keep "' .. tostring(Setup.from or '?') .. '" instead: /banzai restore.'
	end
	local record = Record()
	local before = record and record.previous and record.previous.elvProfile
	return 'BANZAI UI IS SET UP ON ' .. string.upper(who) .. '\n\nBANZAI applied itself to this character: the ElvUI profile "' .. T.PROFILE .. '"'
		.. (before and (' (your own profile "' .. tostring(before) .. '" is untouched and saved for Restore Pre-Banzai)') or ' (what this character used before is saved for Restore Pre-Banzai)')
		.. '. Reload once so ElvUI builds its frames from it.\n\nAsked once. /banzai restore goes back to your own setup; /banzai autoapply off stops the automatic setup.'
end

-- Applies BANZAI by itself for a NEW or AWAY character, out of combat, then the one question. Returns
-- 'APPLIED' | 'FAILED' | 'WAIT' (combat: again when it ends) | 'CHANGED' (the state is no longer the one asked for).
function Setup.Run(kind)
	if InCombatLockdown() then
		Setup.pending = kind
		return 'WAIT'
	end
	Setup.pending = nil
	local state = Setup.State()
	if state ~= kind then return 'CHANGED' end
	local R = ns.Restore
	if kind == 'AWAY' then
		Setup.from = Current()
		Print('the ElvUI profile "' .. tostring(Setup.from) .. '" was active on this character. BANZAI is this character\'s UI, so "' .. T.PROFILE .. '" is active again. To keep "' .. tostring(Setup.from) .. '": /banzai restore (or /banzai autoapply off).')
	end
	R.setupRun = kind -- Restore:AskReload asks the setup's question instead of the plain one
	local ok, applied = pcall(function()
		if kind == 'NEW' then
			-- the same apply as HOME > Apply / repair (Restore:ApplyHere): Character Sync's, which takes the backup first
			if not ns.Sync then return R:Apply('automatic setup') end
			local done, message = ns.Sync:Apply('automatic setup')
			if not done and message then Print(message) end
			return done
		end
		return R:Apply('automatic setup', { reuse = true })
	end)
	R.setupRun = nil
	local record = Record()
	if not (ok and applied and record and record.applied) then
		Setup.ran = 'FAILED'
		Print('BANZAI could not set itself up on this character' .. (ok and '' or (': ' .. tostring(applied))) .. '. Nothing else was changed; /banzai status, or HOME > Apply / repair Banzai.')
		return 'FAILED'
	end
	Setup.ran = 'APPLIED'
	return 'APPLIED'
end

-- At login (Restore:OnLogin). Returns the state it found (NEW / AWAY: the apply ran, or waits for the end of combat).
function Setup.Login()
	Setup.ran, Setup.from = nil, nil
	local state = Setup.State()
	Setup.state = state
	if state == 'RESTORED' then
		Print('BANZAI was restored to your own setup on this character (Restore Pre-Banzai) and stays off here. /banzai apply turns it on again.')
	elseif state == 'BLOCKED' then
		Print('BANZAI did not set itself up on this character: ' .. tostring(Setup.Blocked()) .. '. /banzai forever lists every component; the next login looks again.')
	elseif state == 'SPEC' then
		Print('ElvUI\'s spec profiles chose the profile "' .. tostring(Current()) .. '" for this specialisation, so BANZAI\'s profile is not active. /banzai apply returns to BANZAI; /banzai restore keeps that profile.')
	elseif state == 'NEW' or state == 'AWAY' then
		local result = Setup.Run(state)
		if result == 'WAIT' then Print('BANZAI sets itself up on this character when combat ends.') end
	end
	return state
end

-- /banzai autoapply on | off. Returns the lines to print.
function Setup.AutoCommand(rest)
	local arg = string.lower(string.match(rest or '', '^%s*(%S*)') or '')
	if arg == 'on' or arg == 'off' then DB().autoApply = (arg == 'on') end
	return { 'automatic setup: ' .. (Setup.Auto()
		and 'ON - BANZAI applies itself once on every character that has it enabled (one reload question) and keeps its profile active there; a character you restored stays off until /banzai apply. From the next login (now: /banzai apply)'
		or 'OFF - Apply BANZAI by hand (HOME > Apply / repair, /banzai apply), as in 1.5.3') .. '. /banzai autoapply on | off' }
end

-- what each state means for this character, in the status
Setup.STATE_TEXT = {
	NEW = 'not set up yet - BANZAI sets itself up at the next login (now: /banzai apply)',
	APPLIED = 'BANZAI is its UI (the BANZAI ElvUI profile is active)',
	AWAY = 'BANZAI is applied, but another ElvUI profile is active - BANZAI\'s is made active again at the next login',
	SPEC = 'ElvUI\'s spec profiles chose another profile - left as ElvUI has it',
	RESTORED = 'restored to its own setup - BANZAI stays off here until /banzai apply',
	OFF = 'automatic setup off - Apply BANZAI by hand',
	REFUSED = 'BANZAI does not run beside another UI (below)',
	BLOCKED = 'not set up: a required component is not ready on WoW Forever (/banzai forever)',
}

-- the status lines (/banzai status, and the options' HOME page)
function Setup.Lines()
	local state = Setup.State()
	local lines = {
		'automatic setup: ' .. (Setup.Auto() and 'ON' or 'OFF (/banzai autoapply on)') .. '; this character: ' .. (Setup.STATE_TEXT[state] or state)
			.. (Setup.ran and ('; at this login: ' .. (Setup.ran == 'APPLIED' and 'set up' or 'could not set up')) or (Setup.pending and '; waits for the end of combat' or '')),
		'reload question: ' .. ((ns.Restore and ns.Restore:ReloadPrompt()) and 'ON' or 'OFF (one chat line; /banzai reloadprompt on)'),
	}
	local conflicts = ns.Conflicts and ns.Conflicts.Lines() or {}
	if #conflicts == 0 then
		lines[#lines + 1] = 'conflicts: none (BANZAI UI - EllesmereUI edition, SuperVillian: Midnight Effect UI and EllesmereUI\'s frame modules are not loaded)'
	else
		for _, line in ipairs(conflicts) do lines[#lines + 1] = 'conflict: ' .. line end
	end
	return lines
end

-- a login in combat: the setup runs when it ends (and looks at the state again first)
local events = CreateFrame('Frame')
events:RegisterEvent('PLAYER_REGEN_ENABLED')
events:SetScript('OnEvent', function()
	if Setup.pending then Setup.Run(Setup.pending) end
end)
