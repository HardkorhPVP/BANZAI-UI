-- 1.6.0-dev (part 3d): THE AUTOMATIC SETUP and THE CONFLICTS on the Banzai side (Setup.lua, Conflicts.lua, Restore.lua,
-- Options.lua). The setup's state machine - a new character applies BANZAI once by itself with one question, every later
-- login nothing, a profile switched away made active again (ElvUI's spec profiles left alone), a restored character
-- left off until /banzai apply, a login in combat waits for its end, /banzai autoapply and /banzai reloadprompt, a
-- failed apply - and the addons BANZAI does not run beside (BANZAI UI - EllesmereUI edition, SuperVillian: Midnight
-- Effect UI, EllesmereUI with a frame module) or warns about (EllesmereUI alone, Saybrr UI: no question).
-- Banzai Art is stubbed (its half: test_conflicts.lua). Run on Retail and on WoW Forever.
HK_LOADED.BushidoPrivateCompat = true -- Banzai Art (stubbed below) is loaded: Character Sync requires it
HK_LOADED.ElvUI_Libraries = true -- (WoW Forever's preflight asks for these two, as test_forever_restore.lua)
HK_INSTALLED.ElvUI_Options = 'DEMAND_LOADED'
local ns = HK_NS
local FOREVER = HK_FLAVOR == 'forever'
local T, P, R, Setup, Conflicts = ns.Transform, ns.Payloads, ns.Restore, ns.Setup, ns.Conflicts
local E = ElvUI[1]
local NAME = 'JiberishUI - Bushido Private'
local MAIN = 'Darrensdrood - Stormrage'
for key in pairs(P.detailsProfile) do Details.default_profile[key] = true end

-- Banzai Art, stubbed: settings per character (as the real ones)
local chars = {}
local function art() local key = E.mynameRealm chars[key] = chars[key] or { tracker = true, smoothBars = true, buffsPanel = true } return chars[key] end
BanzaiCompat = {
	Get = function(_, key) return art()[key] end,
	Set = function(_, key, value) art()[key] = value return true end,
	GetTheme = function() return 'VIBRANT' end,
	Export = function() local out = T.DeepCopy(art()) out.roleState = nil return out end,
	Import = function(_, values) local db = art() for k, v in pairs(values) do db[k] = T.DeepCopy(v) end return true end,
	Roles = function() local db = art() db.roles = db.roles or {} return db.roles end,
	RoleState = function() local db = art() db.roleState = db.roleState or {} return db.roleState end,
	PanelStyle = function() return 'BANZAI', 'GLASS', 1 end,
}

-- every question, with its words
local shown = {}
local plainShow = StaticPopup_Show
function StaticPopup_Show(name, text) shown[#shown + 1] = { name = name, text = text } plainShow(name) end

local function record(key) return BushidoPrivateRestoreDB.characters and BushidoPrivateRestoreDB.characters[key or E.mynameRealm] end
local function Said(needle) for _, line in ipairs(HK_PRINTS) do if string.find(line, needle, 1, true) then return line end end end
local function Fresh() HK_PRINTS, shown = {}, {} end
local function Login()
	Fresh()
	HK_Fire('PLAYER_ENTERING_WORLD', true, false)
	local before = #HK_TIMERS
	HK_RunTimers()
	return before
end
-- another character of the account logs in: its own name, its own ElvUI profile (ElvUI keeps one per character)
local function Character(name, profile)
	E.mynameRealm = name .. ' - Stormrage'
	HK_PLAYER_NAME = name
	HK_ElvData.current, HK_ElvData.keys.profile = profile, profile
	ElvDB.profileKeys = ElvDB.profileKeys or {}
	ElvDB.profileKeys[E.mynameRealm] = profile
end
local function Clear()
	for _, folder in ipairs({ 'BanzaiEllesmere', 'SuperVillianMidnightEffectUI', 'EllesmereUI', 'EllesmereUINameplates', 'EllesmereUIUnitFrames', 'EllesmereUIBags', 'SaybrrUIEllesmere' }) do HK_LOADED[folder] = nil end
	HK_ADDON_ENABLED = {}
	Conflicts.Check('login')
end
local function Find(group, key)
	if type(group) ~= 'table' or type(group.args) ~= 'table' then return nil end
	if group.args[key] then return group.args[key] end
	for _, child in pairs(group.args) do
		local hit = Find(child, key)
		if hit then return hit end
	end
end
local function Home()
	E.Options.args.banzai = ns.Options:Build()
	return E.Options.args.banzai.args.home
end

test('3d the automatic setup is on unless it was switched off; a character BANZAI never touched is NEW (no record is made by asking)', function()
	Clear()
	expectEq(BushidoPrivateRestoreDB and BushidoPrivateRestoreDB.autoApply, nil, 'nothing saved: on by default')
	expectEq(Setup.Auto(), true, 'on by default')
	expectEq(Setup.State(), 'NEW', 'a new character')
	expectEq(record(MAIN), nil, 'still no record')
end)

test('3d a new character: its first login applies BANZAI by itself (Character Sync\'s apply, the pre-Banzai backup first) and asks ONE question, the setup\'s own', function()
	Clear()
	expectEq(E.data:GetCurrentProfile(), 'HARDKORHUI', 'its own ElvUI profile before')
	local timers = Login()
	expect(timers >= 1, 'the login check is queued at the world\'s entry')
	expectEq(E.data:GetCurrentProfile(), NAME, 'the BANZAI ElvUI profile is active')
	expectEq(record().applied.reason, 'automatic setup', 'applied by the automatic setup')
	expectEq(record().previous.elvProfile, 'HARDKORHUI', 'what it used before is saved for Restore Pre-Banzai')
	expect(type(record().syncBackup) == 'table', 'Character Sync\'s backup of its own BANZAI settings')
	expectEq(record().layer, T.LAYER, 'the whole Banzai layer')
	expectEq(#shown, 1, 'one question at this login')
	expectEq(shown[1].name, 'BANZAI_SETUP', 'the setup\'s question, not the plain reload one')
	expect(string.find(shown[1].text, 'BANZAI UI IS SET UP ON DARRENSDROOD', 1, true), 'it names the character: ' .. tostring(shown[1].text))
	expect(string.find(shown[1].text, 'your own profile "HARDKORHUI" is untouched', 1, true), 'and its own profile')
	expect(string.find(shown[1].text, 'Asked once', 1, true), 'once')
	expectEq(Setup.state .. '/' .. Setup.ran, 'NEW/APPLIED', 'what the setup found and did')
	expectEq(R.setupRun, nil, 'the setup\'s question is not asked for anything after it')
	R:AskReload()
	expectEq(shown[#shown].name, 'BANZAI_RELOAD', 'a later reload question is the plain one')
end)

test('3d every later login: BANZAI is in place - nothing applied again, no question, no profile switch', function()
	Fresh()
	local switches, applied = #HK_SETPROFILE, record().applied
	expectEq(Setup.State(), 'APPLIED', 'applied, its profile active')
	expectEq(R:OnLogin(), nil, 'nothing to do at login')
	expectEq(#HK_SETPROFILE, switches, 'no profile switch')
	expectEq(record().applied, applied, 'not applied again')
	expectEq(#shown, 0, 'no question')
end)

test('3d AWAY: another ElvUI profile became active - BANZAI\'s is made active again (the shared profile reused, nothing rebuilt), one line says how to keep the other, then the question', function()
	E.data:SetProfile('HARDKORHUI') -- e.g. ElvUI's Profiles page
	ElvDB.profiles[NAME].darrenTweak = 'kept'
	expectEq(Setup.State(), 'AWAY', 'away from BANZAI')
	Fresh()
	expectEq(R:OnLogin(), 'APPLIED', 'set up again at login')
	expectEq(E.data:GetCurrentProfile(), NAME, 'the BANZAI profile active again')
	expectEq(ElvDB.profiles[NAME].darrenTweak, 'kept', 'the shared profile reused, not rebuilt')
	expectEq(record().previous.elvProfile, 'HARDKORHUI', 'the pre-Banzai record is never overwritten')
	expect(Said('the ElvUI profile "HARDKORHUI" was active on this character'), 'one line says what happened')
	expect(Said('To keep "HARDKORHUI": /banzai restore'), 'and how to keep the other one')
	expectEq(#shown, 1, 'one question')
	expectEq(shown[1].name, 'BANZAI_SETUP', 'the setup\'s')
	expect(string.find(shown[1].text, 'BANZAI IS ACTIVE AGAIN ON DARRENSDROOD', 1, true), 'its words: ' .. tostring(shown[1].text))
end)

-- 1.6.0 (part 3e): WoW Forever - an applied character away from BANZAI while a required component is not ready there:
-- nothing is switched back and nothing is asked until the component answers again (Restore:Preflight)
test('3e WoW Forever: AWAY while a required component is missing - BLOCKED, the other profile stays, the next ready login returns', function()
	if not FOREVER then
		expectEq(Setup.Blocked(), nil, 'Retail: the component check never blocks the setup')
		return
	end
	E.data:SetProfile('HARDKORHUI')
	HK_LOADED.BushidoPrivateCompat = false
	expectEq(Setup.State(), 'BLOCKED', 'away, but blocked')
	Fresh()
	R:OnLogin()
	expectEq(E.data:GetCurrentProfile(), 'HARDKORHUI', 'nothing switched back')
	expectEq(#shown, 0, 'no question')
	expect(Said('BANZAI did not set itself up on this character: '), 'one line says why')
	HK_LOADED.BushidoPrivateCompat = true
	expectEq(Setup.State(), 'AWAY', 'ready again: away')
	Fresh()
	expectEq(R:OnLogin(), 'APPLIED', 'and BANZAI returns at the next login')
	expectEq(E.data:GetCurrentProfile(), NAME, 'the BANZAI profile')
end)

test('3d SPEC: ElvUI\'s own spec profiles chose another profile - ElvUI\'s choice wins, one line, nothing switched', function()
	E.data:SetProfile('HARDKORHUI')
	HK_ElvData.IsDualSpecEnabled = function() return true end
	local switches = #HK_SETPROFILE
	expectEq(Setup.State(), 'SPEC', 'spec profiles')
	Fresh()
	R:OnLogin()
	expectEq(#HK_SETPROFILE, switches, 'nothing switched')
	expectEq(E.data:GetCurrentProfile(), 'HARDKORHUI', 'ElvUI\'s choice stays')
	expect(Said('ElvUI\'s spec profiles chose the profile "HARDKORHUI"'), 'said')
	expectEq(#shown, 0, 'no question')
	HK_ElvData.IsDualSpecEnabled = function() return false end
	expectEq(Setup.State(), 'AWAY', 'spec profiles off: away again')
	HK_ElvData.IsDualSpecEnabled = nil
	E.data:SetProfile(NAME)
	expectEq(Setup.State(), 'APPLIED', 'back')
end)

test('3d Restore Pre-Banzai: the character stays off at every login (no apply, no question) until /banzai apply; then BANZAI is its UI again', function()
	expect(R:Revert(), 'restored')
	expect(record().restored ~= nil and record().applied == nil, 'the record says restored')
	expectEq(Setup.State(), 'RESTORED', 'restored')
	for _ = 1, 2 do
		Fresh()
		R:OnLogin()
		expectEq(E.data:GetCurrentProfile(), 'HARDKORHUI', 'its own profile stays')
		expectEq(record().applied, nil, 'not applied')
		expect(Said('stays off here. /banzai apply turns it on again.'), 'one line says so')
		expectEq(#shown, 0, 'no question')
	end
	Fresh()
	SlashCmdList.BANZAI('apply')
	expectEq(E.data:GetCurrentProfile(), NAME, '/banzai apply: BANZAI again')
	expect(record().applied ~= nil, 'applied')
	expectEq(shown[#shown].name, 'BANZAI_RELOAD', 'a hand apply asks the plain question')
	expectEq(Setup.State(), 'APPLIED', 'and the automatic setup keeps it from now on')
	Fresh()
	R:OnLogin()
	expectEq(#shown, 0, 'nothing at the next login')
end)

test('3d a restore from an earlier version (only "restored" in the record) is respected the same way', function()
	Character('Darrensmage', 'breezy')
	BushidoPrivateRestoreDB.characters[E.mynameRealm] = { restored = '2026-11-20 10:00:00' }
	expectEq(Setup.State(), 'RESTORED', 'restored under 1.5.x')
	Fresh()
	R:OnLogin()
	expectEq(E.data:GetCurrentProfile(), 'breezy', 'left alone')
	expectEq(record().applied, nil, 'not applied')
	expectEq(#shown, 0, 'no question')
end)

test('3d combat: a new character logging in during combat is set up when combat ends (never in combat); a change meanwhile wins', function()
	Character('Darrenspala', 'breezy')
	HK_IN_COMBAT = true
	Fresh()
	expectEq(R:OnLogin(), 'WAIT', 'waits')
	expectEq(E.data:GetCurrentProfile(), 'breezy', 'nothing switched in combat')
	expectEq(record(), nil, 'nothing recorded in combat')
	expectEq(#shown, 0, 'no question in combat')
	expect(Said('sets itself up on this character when combat ends'), 'said')
	HK_Fire('PLAYER_REGEN_DISABLED')
	expectEq(record(), nil, 'still nothing')
	HK_IN_COMBAT = false
	HK_Fire('PLAYER_REGEN_ENABLED')
	expectEq(E.data:GetCurrentProfile(), NAME, 'set up when combat ended')
	expectEq(record().applied.reason, 'automatic setup', 'by the automatic setup')
	expectEq(shown[#shown].name, 'BANZAI_SETUP', 'the question after combat')
	expectEq(Setup.pending, nil, 'nothing left waiting')
	-- a second one in combat; /banzai autoapply off before combat ends: nothing happens then
	Character('Darrenshunt', 'breezy')
	HK_IN_COMBAT = true
	R:OnLogin()
	HK_IN_COMBAT = false
	SlashCmdList.BANZAI('autoapply off')
	Fresh()
	HK_Fire('PLAYER_REGEN_ENABLED')
	expectEq(E.data:GetCurrentProfile(), 'breezy', 'switched off meanwhile: nothing applied')
	expectEq(record(), nil, 'nothing recorded')
	expectEq(#shown, 0, 'no question')
	SlashCmdList.BANZAI('autoapply on')
end)

test('3d the switches: /banzai autoapply off | on and /banzai reloadprompt off | on (account-wide), the HOME toggles, the status lines', function()
	Character('Darrensrogue', 'breezy')
	Fresh()
	SlashCmdList.BANZAI('autoapply off')
	expectEq(BushidoPrivateRestoreDB.autoApply, false, 'saved off')
	expect(Said('automatic setup: OFF - Apply BANZAI by hand'), 'said: ' .. tostring(HK_PRINTS[1]))
	expectEq(Setup.State(), 'OFF', 'off')
	Fresh()
	R:OnLogin()
	expectEq(E.data:GetCurrentProfile(), 'breezy', 'off: a new character is not set up')
	expectEq(record(), nil, 'nothing recorded')
	SlashCmdList.BANZAI('autoapply')
	expect(Said('automatic setup: OFF'), 'the word alone reports')
	SlashCmdList.BANZAI('autoapply on')
	expectEq(BushidoPrivateRestoreDB.autoApply, true, 'saved on')
	expectEq(Setup.State(), 'NEW', 'on: new')
	-- the HOME page's two switches are the same settings
	local actions = Home().args.actions.args
	actions.autoApply.set(nil, false)
	expectEq(Setup.Auto(), false, 'the HOME toggle switches it off')
	expectEq(actions.autoApply.get(), false, 'and shows it')
	actions.autoApply.set(nil, true)
	expectEq(Setup.Auto(), true, 'and on')
	-- the reload question off: one chat line, also for the setup's question
	Fresh()
	SlashCmdList.BANZAI('reloadprompt off')
	expectEq(BushidoPrivateRestoreDB.reloadPrompt, false, 'saved off')
	expectEq(actions.reloadPrompt.get(), false, 'the HOME toggle shows it')
	expectEq(R:AskReload(), false, 'no question')
	expect(Said('A reload finishes this. Type /reload'), 'one line instead')
	Fresh()
	R:OnLogin()
	expectEq(E.data:GetCurrentProfile(), NAME, 'the new character is set up')
	expectEq(#shown, 0, 'no question')
	expect(Said('BANZAI is set up on this character. Type /reload'), 'one line instead of the setup\'s question')
	actions.reloadPrompt.set(nil, true)
	expectEq(R:ReloadPrompt(), true, 'on again (HOME)')
	SlashCmdList.BANZAI('reloadprompt on')
	expectEq(R:AskReload(), true, 'the question again')
	-- status
	Fresh()
	SlashCmdList.BANZAI('status')
	expect(Said('automatic setup: ON; this character: BANZAI is its UI (the BANZAI ElvUI profile is active)'), 'status: the setup')
	expect(Said('reload question: ON'), 'status: the question')
	expect(Said('conflicts: none'), 'status: no conflict')
	expect(Said('autoapply on|off | reloadprompt on|off'), 'the commands list them')
	expect(string.find(HK_Plain(Home().args.status.name()), 'AUTOMATIC SETUP   ON   BANZAI is its UI', 1, true), 'HOME: the setup line')
end)

test('3d a failed apply (a required component missing): said once, nothing half-made, the next login tries again', function()
	Character('Darrenspriest', 'breezy')
	HK_LOADED.BushidoPrivateCompat = false
	Fresh()
	local result = R:OnLogin()
	if FOREVER then
		-- 1.6.0 (part 3e): WoW Forever checks the required components first (Restore:Preflight) - nothing is tried
		expectEq(Setup.state, 'BLOCKED', 'WoW Forever: blocked before anything is tried')
		expect(Said('BANZAI did not set itself up on this character: ') and Said('/banzai forever lists every component'), 'said, with what is missing')
		expect(not Said('BANZAI could not set itself up'), 'no failed apply')
	else
		expectEq(result, 'FAILED', 'failed')
		expect(Said('BANZAI could not set itself up on this character'), 'said')
	end
	expectEq(E.data:GetCurrentProfile(), 'breezy', 'nothing switched')
	expect(not (record() and record().applied), 'not applied')
	expect(not (record() and record().previous), 'no half-made backup')
	expectEq(#shown, 0, 'no question')
	expectEq(Setup.State(), FOREVER and 'BLOCKED' or 'NEW', 'tried again at the next login')
	if FOREVER then expect(string.find(table.concat(Setup.Lines(), '\n'), 'not set up: a required component is not ready on WoW Forever', 1, true), 'the status says why') end
	HK_LOADED.BushidoPrivateCompat = true
	Fresh()
	expectEq(R:OnLogin(), 'APPLIED', 'the next login sets it up')
end)

test('3d conflicts: beside BANZAI UI - EllesmereUI edition BANZAI does not run - nothing set up or written, /banzai and the HOME page say why, Apply off', function()
	Character('Darrenswarrior', 'breezy')
	HK_LOADED.BanzaiEllesmere = true
	Conflicts.Check('login')
	local hit = R:Refused()
	expectEq(hit and hit.folder, 'BanzaiEllesmere', 'refused')
	local line = Conflicts.Line(hit)
	expectEq(line, 'BANZAI does not run beside BANZAI UI - EllesmereUI edition: the two BANZAI editions are never installed together. Turn one of the two off for this character in the AddOns list, then /reload.', 'the line')
	expectEq(Setup.State(), 'REFUSED', 'the setup: refused')
	Fresh()
	expectEq(R:OnLogin(), 'REFUSED', 'login: refused')
	expectEq(HK_PRINTS[1], '|cff00ccffBanzai|r: ' .. line, 'one line says why')
	expectEq(E.data:GetCurrentProfile(), 'breezy', 'nothing switched')
	expectEq(record(), nil, 'nothing recorded')
	expectEq(#shown, 0, 'no question')
	Fresh()
	SlashCmdList.BANZAI('apply')
	expectEq(record(), nil, '/banzai apply applies nothing')
	expect(Said(line), '/banzai says why')
	local opened = HK_OPENED
	Fresh()
	SlashCmdList.BANZAI('')
	expectEq(HK_OPENED, opened, '/banzai opens nothing')
	expect(Said(line), 'and says why')
	Fresh()
	SlashCmdList.BANZAI('status')
	expect(Said('this character: BANZAI does not run beside another UI'), 'status still reports')
	expect(Said('conflict: ' .. line), 'with the conflict')
	expectEq(select(1, ns.Sync:Apply()), false, 'Character Sync applies nothing')
	expectEq(R:ApplyHere('options'), false, 'HOME > Apply applies nothing')
	expectEq(R:Apply('manual'), false, 'nor Apply itself')
	expectEq(record(), nil, 'still nothing recorded')
	expectEq(R:BanzaiTrackerShown(), false, 'Blizzard\'s tracker is never parked')
	local home = Home()
	expectEq(home.args.conflicts.hidden(), false, 'HOME: the notice shows')
	expect(string.find(HK_Plain(home.args.conflicts.name()), 'BANZAI IS OFF: ' .. line, 1, true), 'HOME: the notice says why')
	expectEq(home.args.actions.args.apply.disabled(), true, 'HOME: Apply is off')
	expect(string.find(HK_Plain(home.args.status.name()), 'AUTOMATIC SETUP   ON   BANZAI does not run beside another UI', 1, true), 'HOME: the setup line')
	Clear()
	expectEq(R:Refused(), nil, 'gone')
	expectEq(Home().args.conflicts.hidden(), true, 'no notice')
	expectEq(Home().args.actions.args.apply.disabled(), false, 'Apply on')
end)

test('3d conflicts: an applied character beside a refused addon - nothing written while the addons load, /banzai restore is still the way out', function()
	Character('Darrensdrood', NAME)
	E.mynameRealm = MAIN
	ElvDB.profileKeys[MAIN] = NAME
	expect(record(MAIN).applied ~= nil, 'the main character is applied')
	local layers = 0
	local layer = R.CharacterLayer
	R.CharacterLayer = function(self, ...) layers = layers + 1 return layer(self, ...) end
	R:OnAddonLoaded()
	expect(layers >= 1, 'not refused: the character layer is written while the addons load')
	layers = 0
	HK_LOADED.SuperVillianMidnightEffectUI = true
	Conflicts.Check('login')
	expectEq(R:Refused().label, 'SuperVillian: Midnight Effect UI', 'SuperVillian is refused')
	R:OnAddonLoaded()
	expectEq(layers, 0, 'refused: nothing written')
	R.CharacterLayer = layer
	Fresh()
	SlashCmdList.BANZAI('restore')
	expectEq(E.data:GetCurrentProfile(), 'HARDKORHUI', '/banzai restore puts its own setup back even now')
	expect(record().applied == nil and record().restored ~= nil, 'restored')
	Clear()
	SlashCmdList.BANZAI('apply')
	expectEq(E.data:GetCurrentProfile(), NAME, 'and BANZAI comes back with /banzai apply once the conflict is gone')
end)

test('3d conflicts: EllesmereUI alone is a warning (BANZAI runs); with a module that dresses what BANZAI dresses it is refused, and the line names the modules', function()
	Character('Darrensmonk', 'breezy')
	HK_LOADED.EllesmereUI, HK_LOADED.EllesmereUIBags = true, true
	local result = Conflicts.Check('login')
	expectEq(#result.refused .. '/' .. #result.warned, '0/1', 'a warning only (its bags dress nothing BANZAI dresses)')
	expectEq(Conflicts.WarnLine(result.warned[1]), 'EllesmereUI is loaded as well: none of its modules that dress what BANZAI dresses is loaded, so BANZAI runs.', 'the warning')
	Fresh()
	expectEq(R:OnLogin(), 'APPLIED', 'BANZAI runs: the new character is set up')
	expect(Said('EllesmereUI is loaded as well'), 'one line at login')
	expect(string.find(HK_Plain(Home().args.conflicts.name()), 'NOTE: EllesmereUI is loaded as well', 1, true), 'HOME: the note')
	expectEq(Home().args.actions.args.apply.disabled(), false, 'HOME: Apply stays on')
	HK_LOADED.EllesmereUINameplates, HK_LOADED.EllesmereUIUnitFrames = true, true
	result = Conflicts.Check('login')
	expectEq(#result.refused, 1, 'refused with frame modules')
	expectEq(result.refused[1].why, 'its modules (unit frames, nameplates) dress the same frames as ElvUI with BANZAI', 'the modules named')
	expectEq(Setup.State(), 'REFUSED', 'the setup: refused')
	Clear()
end)

test('3d conflicts: Saybrr UI is a warning - no BANZAI / Saybrr question on ElvUI, nothing switched in the AddOns list', function()
	Character('Darrensshaman', 'breezy')
	HK_LOADED.SaybrrUIEllesmere = true
	HK_ADDON_CALLS = {}
	local result = Conflicts.Check('login')
	expectEq(#result.refused .. '/' .. #result.warned, '0/1', 'a warning')
	expectEq(Conflicts.WarnLine(result.warned[1]), 'Saybrr UI - EllesmereUI edition is loaded as well: Saybrr UI needs EllesmereUI; each character plays one UI.', 'its words')
	Fresh()
	R:OnLogin()
	for _, popup in ipairs(shown) do expect(popup.name == 'BANZAI_SETUP', 'only the setup\'s question, never a UI choice: ' .. tostring(popup.name)) end
	expectEq(#HK_ADDON_CALLS, 0, 'no addon turned on or off')
	Clear()
end)

test('3d conflicts early: before every addon has loaded, an addon enabled for this character counts; the login answer is what loaded', function()
	Clear()
	HK_ADDON_ENABLED = { SuperVillianMidnightEffectUI = 2, EllesmereUI = 2, EllesmereUIChat = 2 }
	local early = Conflicts.Check('early')
	expectEq(early.phase .. ':' .. #early.refused, 'early:2', 'enabled = still to load')
	expectEq(early.refused[1].folder, 'SuperVillianMidnightEffectUI', 'SuperVillian')
	expectEq(early.refused[2].why, 'its modules (chat) dress the same frames as ElvUI with BANZAI', 'EllesmereUI with its chat')
	expectEq(R:Refused().folder, 'SuperVillianMidnightEffectUI', 'the early answer is kept until the login')
	local login = Conflicts.Check('login')
	expectEq(login.phase .. ':' .. #login.refused .. ':' .. #login.warned, 'login:0:0', 'none of them loaded')
	HK_ADDON_ENABLED = { BanzaiEllesmere = 0 }
	expectEq(#Conflicts.Check('early').refused, 0, 'turned off for this character: not counted')
	Clear()
end)

test('3d the list: the EllesmereUI edition\'s rule mirrored (both BANZAI editions, SuperVillian refused; EllesmereUI by its frame modules; Saybrr warned)', function()
	local refuse, modules, warn = {}, {}, {}
	for _, entry in ipairs(Conflicts.ADDONS) do
		if entry.refuse then refuse[#refuse + 1] = entry.folder elseif entry.modules then modules[#modules + 1] = entry.folder else warn[#warn + 1] = entry.folder end
	end
	expectEq(table.concat(refuse, ','), 'BanzaiEllesmere,SuperVillianMidnightEffectUI', 'refused')
	expectEq(table.concat(modules, ','), 'EllesmereUI', 'by its modules')
	expectEq(table.concat(warn, ','), 'SaybrrUIEllesmere', 'warned')
	local folders = {}
	for _, m in ipairs(Conflicts.ELLESMERE_MODULES) do folders[#folders + 1] = m.folder end
	expectEq(table.concat(folders, ','), 'EllesmereUIUnitFrames,EllesmereUIRaidFrames,EllesmereUIResourceBars,EllesmereUIActionBars,EllesmereUINameplates,EllesmereUIChat,EllesmereUIMinimap,EllesmereUIQuestTracker,EllesmereUIDamageMeters,EllesmereUIBlizzardSkin', 'the frame modules')
end)
