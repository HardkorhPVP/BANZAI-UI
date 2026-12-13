--[[
	BANZAI - Conflicts.lua  (shared)
	Part of BANZAI UI. One source file (shared/Conflicts.lua): the build copies it
	unchanged into Banzai Art and Banzai, and each loads it right after Flavor.lua.

	1.6.0-dev (part 3d of the ElvUI 1.6.0 port; PLN1 items 8 and 12): THE ADDONS
	BANZAI UI FOR ELVUI DOES NOT RUN BESIDE. The mirror of the EllesmereUI
	edition's Conflicts.lua (1.1.2), which refuses ElvUI and BANZAI for ElvUI:
	the two BANZAI editions are never installed together. SuperVillian: Midnight
	Effect UI, a whole UI of its own that refuses to run beside BANZAI UI, is
	refused the same way (the EllesmereUI edition 1.1.1's rule). EllesmereUI
	itself, the base of the other edition, is refused only when it would dress
	what ElvUI with BANZAI dresses, that is when one of its frame modules is loaded
	as well. EllesmereUI's own check only warns about ElvUI ("Many of ElvUI's
	modules are incompatible with EllesmereUI. Make sure to disable any
	conflicting modules."), so the two can share a client while one side's
	modules are off.

	  refused   BANZAI builds nothing: Banzai Art shows nothing (Compat.Active),
	            Banzai writes nothing while the addons load, applies nothing,
	            never sets itself up at login; one chat line at login, /banzai and
	            the options' HOME page say why
	  warned    BANZAI runs; one chat line at login, the options' HOME page and
	            /banzai status name it. Saybrr UI is one: it needs EllesmereUI, so
	            beside ElvUI it is a warning. Darren, 2026-12-12 23:57 UTC,
	            decision E: no BANZAI / Saybrr question on ElvUI, the conflict
	            warning stays.

	When: the answer at PLAYER_LOGIN counts, because every addon of the session has
	loaded by then. Before that (Banzai's own ADDON_LOADED, where an addon whose
	folder sorts after BANZAI's has not loaded yet), an addon that is enabled for
	this character counts as loaded.
]]
local _, ns = ...
ns = ns or {}

local Conflicts = {}
ns.Conflicts = Conflicts

-- EllesmereUI's modules that dress what ElvUI with BANZAI dresses. Its other modules (bags, data bars, friends, the
-- group finder, the Mythic+ timer, quality of life, the aura reminders, WoW Forever's essentials, the cooldown
-- manager, the options and the locales) dress nothing BANZAI dresses. Folder names: EllesmereUI 9.9.6.
Conflicts.ELLESMERE_MODULES = {
	{ folder = 'EllesmereUIUnitFrames', label = 'unit frames' },
	{ folder = 'EllesmereUIRaidFrames', label = 'party and raid frames' },
	{ folder = 'EllesmereUIResourceBars', label = 'resource bars' },
	{ folder = 'EllesmereUIActionBars', label = 'action bars' },
	{ folder = 'EllesmereUINameplates', label = 'nameplates' },
	{ folder = 'EllesmereUIChat', label = 'chat' },
	{ folder = 'EllesmereUIMinimap', label = 'minimap' },
	{ folder = 'EllesmereUIQuestTracker', label = 'quest tracker' },
	{ folder = 'EllesmereUIDamageMeters', label = 'damage meters' },
	{ folder = 'EllesmereUIBlizzardSkin', label = 'Blizzard window skin' },
}

-- refuse: BANZAI does not run beside it. modules: refused while one of them is loaded too, else a warning (calm).
-- Neither: a warning. why: the reason, in words.
Conflicts.ADDONS = {
	{ folder = 'BanzaiEllesmere', label = 'BANZAI UI - EllesmereUI edition', refuse = true,
		why = 'the two BANZAI editions are never installed together' },
	{ folder = 'SuperVillianMidnightEffectUI', label = 'SuperVillian: Midnight Effect UI', refuse = true,
		why = 'it is a whole UI of its own and refuses to run beside BANZAI UI' },
	{ folder = 'EllesmereUI', label = 'EllesmereUI', modules = Conflicts.ELLESMERE_MODULES,
		why = 'its %s dress the same frames as ElvUI with BANZAI',
		calm = 'none of its modules that dress what BANZAI dresses is loaded, so BANZAI runs' },
	{ folder = 'SaybrrUIEllesmere', label = 'Saybrr UI - EllesmereUI edition',
		why = 'Saybrr UI needs EllesmereUI; each character plays one UI' },
}

local function Loaded(folder)
	local C = _G.C_AddOns
	local fn = (C and C.IsAddOnLoaded) or _G.IsAddOnLoaded
	if not fn then return false end
	local ok, loaded = pcall(fn, folder)
	return (ok and loaded) and true or false
end
Conflicts.Loaded = Loaded

-- enabled for this character, loaded yet or not (nil: the client does not say)
local function Enabled(folder)
	local C = _G.C_AddOns
	if not (C and C.GetAddOnEnableState) then return nil end
	local who = UnitName and UnitName('player') or nil
	if (issecretvalue and issecretvalue(who)) or type(who) ~= 'string' or who == '' then who = nil end
	local ok, state = pcall(C.GetAddOnEnableState, folder, who)
	if not ok or type(state) ~= 'number' then return nil end
	return state > 0
end
Conflicts.Enabled = Enabled

-- in this session: loaded, or (early) enabled for this character and still to load
local function Present(folder, early)
	if Loaded(folder) then return true end
	return (early and Enabled(folder) == true) and true or false
end

-- What is there. Returns { refused = { hit ... }, warned = { hit ... }, phase = 'early' | 'login' };
-- hit = { folder, label, why } (EllesmereUI: + modules, the labels of its loaded frame modules).
function Conflicts.Scan(early)
	local out = { refused = {}, warned = {}, phase = early and 'early' or 'login' }
	for _, entry in ipairs(Conflicts.ADDONS) do
		if Present(entry.folder, early) then
			local hit = { folder = entry.folder, label = entry.label, why = entry.why }
			if entry.modules then
				local found = {}
				for _, module in ipairs(entry.modules) do
					if Present(module.folder, early) then found[#found + 1] = module.label end
				end
				if #found > 0 then
					hit.modules = found
					hit.why = string.format(entry.why, 'modules (' .. table.concat(found, ', ') .. ')')
					out.refused[#out.refused + 1] = hit
				else
					hit.why = entry.calm
					out.warned[#out.warned + 1] = hit
				end
			elseif entry.refuse then
				out.refused[#out.refused + 1] = hit
			else
				out.warned[#out.warned + 1] = hit
			end
		end
	end
	return out
end

-- The answer, kept: 'login' (every addon has loaded) or 'early'. Returns it.
function Conflicts.Check(phase)
	Conflicts.result = Conflicts.Scan(phase ~= 'login')
	return Conflicts.result
end

-- The kept answer. Before any check: the early one. Once the game is logged in: the login one.
function Conflicts.Result()
	local result = Conflicts.result
	if result and (result.phase == 'login' or not (_G.IsLoggedIn and _G.IsLoggedIn())) then return result end
	return Conflicts.Check((_G.IsLoggedIn and _G.IsLoggedIn()) and 'login' or 'early')
end

-- the first addon BANZAI does not run beside, or nil
function Conflicts.Refused()
	return Conflicts.Result().refused[1]
end

function Conflicts.Line(hit)
	return 'BANZAI does not run beside ' .. tostring(hit.label) .. ': ' .. tostring(hit.why)
		.. '. Turn one of the two off for this character in the AddOns list, then /reload.'
end

function Conflicts.WarnLine(hit)
	return tostring(hit.label) .. ' is loaded as well: ' .. tostring(hit.why) .. '.'
end

-- the lines for /banzai status and the options' HOME page (refused first)
function Conflicts.Lines()
	local result = Conflicts.Result()
	local lines = {}
	for _, hit in ipairs(result.refused) do lines[#lines + 1] = Conflicts.Line(hit) end
	for _, hit in ipairs(result.warned) do lines[#lines + 1] = Conflicts.WarnLine(hit) end
	return lines
end

-- the login answer, as soon as every addon has loaded
if CreateFrame then
	local events = CreateFrame('Frame')
	events:RegisterEvent('PLAYER_LOGIN')
	events:SetScript('OnEvent', function(self)
		self:UnregisterEvent('PLAYER_LOGIN')
		Conflicts.Check('login')
	end)
end
