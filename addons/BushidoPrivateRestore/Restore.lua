--[[
	BANZAI - Restore.lua  (Banzai)
	Part of BANZAI UI. Credits and notices: the docs folder of the Banzai addon.

	Applies the historical JiberishUI Bushido configuration (payloads from
	Bushido commit 624839aa, see Payloads.lua) to the addon versions installed
	today, without running Bushido's old installer, then the Banzai layer:

	  ElvUI     profile, private profile and global values, written as the
	            profile "JiberishUI - Bushido Private" (existing profiles untouched;
	            the profile keeps its name so saved state and rollback stay valid)
	  Eltruism  carried inside the ElvUI profile (its own settings namespace)
	  mMediaTag 3.73 settings rebuilt for 4.17 (Transform.lua)
	  Details   Bushido window profile only (Details global / player data and
	            combat history are left alone); this character is exempted from
	            Details' "always use this profile" so the layout survives a login
	  Banzai    minimap cluster top-right; Kaliel's Tracker placed below it (its
	            own saved settings); 0.3.0: identity line, health value + percent,
	            readable small font, Details DAMAGE | HEALING side by side
	            (Details' own window API), Banzai bottom bar in place of Bushido's
	            datatext panel; 0.4.0: nameplates, health inside the bars, buffs
	            top-left at 70%, smaller Target-of-Target, small chat font, the
	            minimap button collector in the top-right corner and, while the
	            Banzai tracker is on, Kaliel's Tracker hidden through its own
	            visibility setting; 0.5.0: smooth health textures (Eltruism /
	            ElvUI texture settings, Details rows), Bushido's target cooldown
	            bars (ElvUI bars 2 + 4) off, bottom action bars 4 up for the
	            taller panel, chat panel inside the lower-left Banzai frame

	Everything it changes is recorded first; Backup & Restore in the BANZAI
	options (or /banzai restore) puts it back. Applies on demand (HOME > APPLY
	BANZAI, /banzai apply, Character Sync) and, from 1.6.0, once by itself on
	every character at its first login (Setup.lua; /banzai autoapply off: on
	demand only, as before). A character
	that applied an older build gets the Banzai layer on its next login
	(targeted keys only, written while the addons load).

	0.6.0: Character Sync (Sync.lua) applies the master's approved setup to an
	alt through the same Apply (the shared Banzai ElvUI profile is reused, not
	rebuilt), and every character's own BANZAI settings and role layout are
	written into that profile when it logs in, before ElvUI builds its frames
	(only when another character or other settings wrote it last).

	0.7.0: the HEALER layout puts party / arena allies in one horizontal row in
	the centre (Roles.lua, with the arena context); the secondary frames get
	their health inside the bars and Banzai identity circles (mMediaTag's
	portraits off on those frames); Details titles are Banzai's own, its rows
	lower and its values without the percentage.

	0.8.0: PvP-first unit frames (Transform T.ApplyPvP) through ElvUI's own
	elements and the game's own aura categories; one live arena enemy system:
	sArena Reloaded when it is loaded (ElvUI's arena enemy frames off), else
	ElvUI's arena frames in the Banzai design. BANZAI -> PVP in the options.

	0.9.0: PvP unit frames refined (narrow party / arena frames with role icon,
	trinket circle, CC and dispel states; arena enemies mirrored on the right)
	and the player's own cooldown bars (BushidoPrivateCompat).

	1.0.0 (a private milestone, not a public release): Player / Target / Focus /
	Target-of-Target at half width (BANZAI > UNIT FRAMES, per character, a
	reload applies it), the HEALER row just above the Player / Target region,
	the settings as one BANZAI application (Options.lua), Banzai's own AFK
	screen (ElvUI's off while it is on), the tooltip theme and the bottom-panel
	/ objective tooltips (BushidoPrivateCompat).

	1.0.1 (Character Sync validation build): Banzai's mirrored arena enemy
	frames are the only arena enemy system - no sArena integration, choice or
	state handling any more (DR is not a Banzai feature; sArena is never
	touched, Darren removes it himself). Character Sync takes a checked
	pre-Banzai backup before it applies anything (Sync.lua).

	1.0.2: one objective tracker on screen - Blizzard's objective tracker is
	parked out of sight while the Banzai tracker shows (Kaliel's Tracker is not
	loaded on most of Darren's characters, so nothing else kept it away); its
	state before Banzai is in the pre-Banzai record and comes back on restore.

	1.0.3: the parking holds. The game and Eltruism put Blizzard's tracker
	back on screen after Banzai parked it: Edit Mode re-anchors every system
	frame (SetParent to its managed container or to UIParent) whenever a layout
	is applied - at login, on EDIT_MODE_LAYOUTS_UPDATED, on a spec change and
	on leaving Edit Mode - and Eltruism re-anchors the tracker (SetParent to
	UIParent) at every PLAYER_ENTERING_WORLD (in a handler registered at ElvUI's
	init, after Banzai's, so it ran after Banzai's 1.0.2 check), FIRST_FRAME_RENDERED,
	ACTIVE_TALENT_GROUP_CHANGED and EDIT_MODE_LAYOUTS_UPDATED. Ownership is now
	reasserted one frame after each of those events (one queued check at a
	time, so it runs after every other handler of the same event whatever the
	order), out of combat; the function itself is unchanged and idempotent.

	1.3.0: the optional BANZAI SPLIT unit frames (BANZAI > UNIT FRAMES > FRAME
	STYLE, never chosen by itself: every character stays BANZAI CLASSIC until
	Darren picks SPLIT) - written as part of the character layer over the
	classic one and taken back exactly (Transform T.ApplyFrameStyle, the record
	in BushidoPrivateRestoreDB.splitLayer); and the Details meter interior
	BANZAI CURRENT (default) | BANZAI COMPACT through Details' own row settings
	and window API, applied live.

	1.3.1: BANZAI SPLIT corrected after Darren's runtime screenshots (Banzai Art:
	class-coloured continuous bars, values above / name and spec under them,
	thicker bars; the split layer marks those lines as Banzai Art's and moves the
	class bar above the values - a split character's layer is rewritten at its
	next login), 	the licensed Banzai display-font selection (BANZAI > APPEARANCE >
	FONTS; the BANZAI COMPACT Details names follow it), and the objective tracker
	ownership made to hold: Blizzard's tracker is parked again whenever anything
	puts it back on screen while the Banzai tracker shows (Restore:WatchTracker).

	1.3.2: Darren's original BANZAI class identities (Banzai Art's media,
	converted by the build from his masters) in the BANZAI SPLIT hubs and party
	circles, with BANZAI > UNIT FRAMES > IDENTITY ART (Restore:SetIdentityArt,
	at once, carried by Character Sync). Nothing else changes.

	1.3.3: BANZAI SPLIT Player / Target - the central hub 25 % larger, the spell
	icon alone in it while a cast shows, the bamboo cast bar above the values
	(BANZAI > UNIT FRAMES > FRAME STYLE > SPLIT CAST BAR: the bar, the spell name,
	the timer; the class bar moves above the cast bar while it is on - a split
	character's layer is rewritten at its next login); the PvP frames' CC /
	dispel emphasis never resizes anything after it is made; the TARGET NPC
	preview is Banzai's own synthetic sample.

	1.3.4 (hotfix): the PvP frames never decorate inside a party / arena frame's
	tree any more (the CC / dispel border on ElvUI's aura icons is retired; the
	trinket circles and target / focus markers are Banzai's own frames beside
	the unit frames, behind one access check); the bamboo cast bar about 40 %
	lower with the same spell name size (a split character's layer is rewritten
	once: the class bar follows the bar down).

	1.3.5: a thin BANZAI gradient divider between the DAMAGE and HEALING meters;
	Banzai's own PvP target / focus outlines are put away at once on a loading
	screen, a zone or spec change and when Banzai Art is switched off. (The
	gold lines across the world and the OFF / CD / DEF / INT / CC / DISP / GUI
	strip Darren saw are not Banzai's: docs/BANZAI-1.3.5-LINES-NOTE.md.)

	1.3.6: a real centre gutter between the DAMAGE and HEALING meters - both
	windows a little narrower inside the unchanged bamboo frame, the divider in
	the middle of the gutter. A character's first 1.3.6 login places the two
	windows again (geometry only: what they show, their segments and whether
	they are open stay as they are), on Banzai's Details profile only.

	1.3.7: HARDKORH PARCHMENT is one paper that is never stretched - the same
	grain size on BUFFS, chat and Details, its worn edge repeating along every
	side (Banzai Art); GLASS, SOLID and the bamboo unchanged.

	Normal configuration: ElvUI options > BANZAI (Options.lua); the BANZAI
	wordmark at the top of the screen opens it on HOME.
	/banzai opens it; /banzai status | apply | restore | theme vibrant|class | editmode
	(/bushido works too).
]]
local addonName, ns = ...
local T = ns.Transform

local Restore = {}
ns.Restore = Restore

local NAME = 'BANZAI'
local VERSION = '1.6.0'
-- A "-dev" version is a private proof build, never a release; every proof build has its own version.
local CHANNEL = string.find(VERSION, '-dev', 1, true) and 'PRIVATE PROOF' or 'release'
ns.VERSION = VERSION
ns.CHANNEL = CHANNEL
ns.NAME = NAME
local Flavor = ns.Flavor -- 1.5.0-dev1: the client (Retail / WoW Forever), shared with Banzai Art

-- 1.6.0-dev (part 3d): the 1.5.x list of characters that applied by themselves at their first login (always empty in
-- a release) is gone - every character sets itself up once (Setup.lua), unless /banzai autoapply off.
local STATUSBARS = { 'OverwatchJiberish1', 'OverwatchJiberish2', 'OverwatchJiberish3', 'OverwatchJiberish4', 'Eltreum-Blank' }

-- Top-right column (UIParent units below the top edge / left of the right edge).
-- The minimap composition (TOPRIGHT -21,-48, 185 map, Banzai frame + zone name
-- above it) ends about 270 below the top and about 250 from the right edge.
local CLEAR_RIGHT = 260
local MINIMAP_BUTTON_CORNER = 2 -- minimap button collector: extreme top-right corner
local TRACKER_TOP = 292         -- Kaliel's Tracker (when the Banzai tracker is off): below the minimap
local DETAILS_TOP = 276        -- Bushido Details frame + swords reach ~270 above the bottom edge (+6 gap)
local MIN_TRACKER_HEIGHT = 200
-- Kaliel's Tracker visibility contexts (its options: visibility per zone type)
local KALIEL_CONTEXTS = { 'world', 'city', 'house', 'dungeon', 'mythicplus', 'raid', 'arena', 'battleground', 'petbattle', 'rare' }

local function Print(...)
	print('|cff00ccffBanzai|r:', ...)
end
Restore.Print = Print

-- 1.6.0-dev (part 3d): the first addon BANZAI does not run beside (Conflicts.lua), or nil
function Restore:Refused()
	local conflicts = ns.Conflicts
	return conflicts and conflicts.Refused and conflicts.Refused() or nil
end

local function Engine()
	local engine = _G.ElvUI
	return engine and engine[1]
end

local function LSM()
	return _G.LibStub and _G.LibStub('LibSharedMedia-3.0', true)
end

local function FontValid(name)
	local media = LSM()
	return media and media:IsValid('font', name) or false
end

-- 1.0.1: the fonts and the unit layout (Player / Target height and spread,
-- buff size) are each character's own once it has a Banzai record, like its
-- BANZAI settings: a change on the master reaches another character only with
-- UPDATE CHARACTER. The account-wide values (up to 1.0.0) are where a
-- character without its own starts from (nothing is written to them any more).
function Restore:Own(key)
	_G.BushidoPrivateRestoreDB = _G.BushidoPrivateRestoreDB or {}
	local db = _G.BushidoPrivateRestoreDB
	db.fonts, db.layout = db.fonts or {}, db.layout or {}
	local E = Engine()
	key = key or (E and E.mynameRealm)
	local record = key and type(db.characters) == 'table' and db.characters[key]
	if not record then return { fonts = db.fonts, layout = db.layout } end
	if type(record.fonts) ~= 'table' then record.fonts = { display = db.fonts.display, small = db.fonts.small } end
	if type(record.layout) ~= 'table' then record.layout = { buffScale = db.layout.buffScale, unitHeight = db.layout.unitHeight, unitSpread = db.layout.unitSpread } end
	return { fonts = record.fonts, layout = record.layout }
end

function Restore:PickFont()
	local chosen = self:Own().fonts.display
	if chosen and FontValid(chosen) then return chosen end
	if FontValid(T.FONT) then return T.FONT end
	return T.FALLBACK_FONT
end

-- display font (big numbers, headings) + readable small-text font
function Restore:Fonts()
	local small = self:Own().fonts.small
	if not (small and FontValid(small)) then small = FontValid(T.SMALL_FONT) and T.SMALL_FONT or T.FALLBACK_FONT end
	return { display = self:PickFont(), small = small }
end

local function Theme()
	local art = _G.BanzaiCompat
	return art and art.GetTheme and art:GetTheme() or 'n/a (Banzai art not loaded)'
end

-- a setting of the Banzai art addon (BanzaiCompatDB), or the default
local function CompatSetting(key, default)
	local art = _G.BanzaiCompat
	local value = art and art.Get and art:Get(key)
	if value == nil then return default end
	return value
end

-- the Banzai tracker replaces Kaliel's Tracker on screen while it is on
local function CompatTracker()
	return _G.BanzaiCompat ~= nil and CompatSetting('tracker', true) ~= false
end

---------------------------------------------------------------------------
-- Saved state
---------------------------------------------------------------------------
local function DB()
	_G.BushidoPrivateRestoreDB = _G.BushidoPrivateRestoreDB or {}
	local db = _G.BushidoPrivateRestoreDB
	db.characters = db.characters or {}
	return db
end

local function Record(key)
	local db = DB()
	db.characters[key] = db.characters[key] or {}
	return db.characters[key]
end

---------------------------------------------------------------------------
-- Details: profile only
---------------------------------------------------------------------------
function Restore:ApplyDetails(record, font)
	local details = _G.Details
	if not (details and details.GetProfile and details.ApplyProfile and details.default_profile) then
		return 'skipped (Details not loaded)'
	end
	if record.previous.details == nil then
		record.previous.details = details:GetCurrentProfileName() or false
	end

	local profileData = ns.Payloads.detailsProfile
	if type(profileData) ~= 'table' then return 'failed (no Details profile data)' end
	local profile = details:GetProfile(T.PROFILE, true)
	if not profile then return 'failed (could not create the Details profile)' end

	local copy = _G.DetailsFramework and _G.DetailsFramework.table and _G.DetailsFramework.table.copy
	for key in pairs(details.default_profile) do
		local value = profileData[key]
		if value ~= nil then
			profile[key] = (type(value) == 'table') and (copy and copy({}, value) or T.DeepCopy(value)) or value
		end
	end
	if type(profileData.instances) == 'table' then
		profile.instances = copy and copy({}, profileData.instances) or T.DeepCopy(profileData.instances)
	end

	local media = LSM()
	local fontPath = media and media:Fetch('font', font, true)
	T.ReplaceDetailsFonts(profile, font, fontPath)
	T.SmoothDetailsRows(profile, CompatSetting('smoothBars', true)) -- 0.5.0: no slotted meter rows
	local style = self:DetailsStyleHere()
	local face = self:CompactNameFace()
	local _, kept = T.StyleDetailsWindows(profile, CompatSetting('smoothBars', true), self:Fonts(), style, self:DetailsIconFile(), face, self:DetailsWeaveLook()) -- big titles in the display font, sleek rows, larger row text (1.3.0: or COMPACT; 1.3.1: its names in the Banzai display font; 1.6.0-dev part 3c: or BANZAI Weave)
	DB().detailsRowsKept = kept -- 1.6.0-dev (part 3c): the fresh profile's CURRENT rows under BANZAI Weave (nil otherwise)
	DB().detailsStyleApplied = style
	DB().detailsFaceApplied = face or false
	T.DetailsRowInk(profile, CompatSetting('panelBackground', 'GLASS') == 'PARCHMENT') -- 1.1.0 / 1.1.1: the row text for the panel background (off-white on parchment)
	for _, window in pairs(type(profile.instances) == 'table' and profile.instances or {}) do
		if type(window) == 'table' then
			if type(window.row_info) == 'table' then window.row_info.font_size = math.max(window.row_info.font_size or 0, T.DETAILS_TEXT_SIZE) end
			if type(window.attribute_text) == 'table' then window.attribute_text.text_size = math.max(window.attribute_text.text_size or 0, T.DETAILS_TEXT_SIZE) end
		end
	end

	-- Details' account option "always use this profile" switches every character
	-- back to that profile at login (Details loaddata.lua), which is why 0.1.0
	-- showed the old side-by-side windows. Its per-character exception list is
	-- the supported way out; the previous entry is recorded for /banzai restore.
	local note = ''
	local name = UnitName and UnitName('player')
	if details.always_use_profile and type(details.always_use_profile_exception) == 'table' and type(name) == 'string' then
		if record.previous.detailsException == nil then
			record.previous.detailsException = details.always_use_profile_exception[name] or false
		end
		details.always_use_profile_exception[name] = true
		note = ' (character exempt from "always use profile ' .. tostring(details.always_use_profile_name) .. '")'
	end

	-- when the Bushido profile is already active, do not let Details save the
	-- current windows over the layout that was just copied in
	local current = details.GetCurrentProfileName and details:GetCurrentProfileName()
	details:ApplyProfile(T.PROFILE, current == T.PROFILE)
	return 'applied' .. note
end

-- DAMAGE | HEALING side by side in the lower right, through Details' own
-- window API (ungroup, size, LibWindow anchor, display), saved by Details.
-- 1.3.6 geometryOnly: only the windows' size and place (the centre gutter) -
-- no window opened, no display or segment changed; after combat if it is on.
function Restore:LayoutDetails(geometryOnly)
	local details = _G.Details
	if not (details and details.GetInstance) then return 'skipped (Details not loaded)' end
	if InCombatLockdown() then
		if geometryOnly then self.detailsGeometryPending = true end
		return 'waiting (combat)'
	end
	local left, right = details:GetInstance(1), details:GetInstance(2)
	if not (left and right) then return 'skipped (Details needs two windows)' end
	if not geometryOnly then
		for _, window in ipairs({ left, right }) do
			if window.IsEnabled and not window:IsEnabled() and window.EnableInstance then pcall(window.EnableInstance, window) end
		end
	end
	if not (left.baseframe and right.baseframe) then return 'skipped (Details windows not built yet)' end
	local L = (_G.BanzaiCompat and _G.BanzaiCompat.DETAILS) or T.DETAILS_LAYOUT
	-- the frame around the windows sits on the bottom panel, whatever its height
	local bottom = L.bottom + (CompatSetting('barHeight', T.BAR_HEIGHT) - T.BAR_HEIGHT)
	local function place(window, x)
		if window.UngroupInstance then pcall(window.UngroupInstance, window) end
		local scale = window.window_scale or 1
		window.posicao = window.posicao or {}
		window.posicao.normal = window.posicao.normal or {}
		window.posicao.normal.w = L.width / scale
		window.posicao.normal.h = L.height / scale
		window.libwindow = window.libwindow or {}
		window.libwindow.point, window.libwindow.x, window.libwindow.y, window.libwindow.scale = 'BOTTOMRIGHT', x, bottom, scale
		if window.RestoreMainWindowPosition then window:RestoreMainWindowPosition() end
		if window.SaveMainWindowPosition then window:SaveMainWindowPosition() end
		if window.ReajustaGump then pcall(window.ReajustaGump, window) end
	end
	local placeAfterDisplay = Flavor and Flavor.IsForever()
	if not placeAfterDisplay then
		place(right, L.right)
		place(left, L.right - L.width - L.gap)
	end
	if not geometryOnly then
		local segment = left.GetSegment and left:GetSegment()
		if left.SetDisplay then pcall(left.SetDisplay, left, segment, 1, 1) end -- damage done
		segment = right.GetSegment and right:GetSegment()
		if right.SetDisplay then pcall(right.SetDisplay, right, segment, 2, 1) end -- healing done
	end
	-- SetDisplay can reflow Details' Forever window after its display changes.
	if placeAfterDisplay then
		place(right, L.right)
		place(left, L.right - L.width - L.gap)
	end
	if _G.BanzaiCompat and _G.BanzaiCompat.PlaceDetails then
		_G.BanzaiCompat:PlaceDetails(_G.BanzaiCompat.Active and _G.BanzaiCompat.Active())
	end
	return 'side by side (damage | healing)'
end

-- Details settles its windows during the first seconds after login; lay out
-- again once it has, so the Banzai composition is what stays.
function Restore:LayoutDetailsSoon(geometryOnly)
	local result = self:LayoutDetails(geometryOnly)
	if C_Timer and C_Timer.After then
		C_Timer.After(5, function() Restore:LayoutDetails(geometryOnly) end)
	end
	return result
end

---------------------------------------------------------------------------
-- Top-right column: Kaliel's Tracker and the minimap button collector
---------------------------------------------------------------------------
-- Kaliel's Tracker keeps its position in its own profile (anchorPoint,
-- xOffset, yOffset, maxHeight; the values its mover writes). It is moved down
-- below the minimap only when it would overlap it; its lowest edge does not
-- move further down and stays above the Bushido Details frame.
function Restore:PlaceTracker(record, key)
	local db = _G.KalielsTrackerDB
	if type(db) ~= 'table' or type(db.profiles) ~= 'table' then return 'not installed' end
	local name = (type(db.profileKeys) == 'table' and db.profileKeys[key]) or 'Default'
	local profile = db.profiles[name]
	if type(profile) ~= 'table' then return 'no profile for this character' end
	if (profile.anchorPoint or 'TOPRIGHT') ~= 'TOPRIGHT' then return 'unchanged (not anchored top-right)' end

	local scale = tonumber(profile.frameScale) or 1
	local right = -(tonumber(profile.xOffset) or -115)
	local top = -(tonumber(profile.yOffset) or -340)
	if right > CLEAR_RIGHT then return 'unchanged (clear of the minimap)' end
	if top >= TRACKER_TOP then return 'unchanged (already below the minimap)' end

	if record.previous.tracker == nil then
		record.previous.tracker = { profile = name, yOffset = profile.yOffset or false, maxHeight = profile.maxHeight or false }
	end
	local screen = (GetScreenHeight and GetScreenHeight()) or 1081.69
	local bottom = math.min(top + (tonumber(profile.maxHeight) or 600) * scale, screen - DETAILS_TOP)
	profile.yOffset = -TRACKER_TOP
	profile.maxHeight = math.max(MIN_TRACKER_HEIGHT, math.floor((bottom - TRACKER_TOP) / scale))
	return format('moved below the minimap (%d from the top, max height %d)', TRACKER_TOP, profile.maxHeight)
end

-- MinimapButtonButton keeps its button position as { point, nil, relativePoint, x, y }
-- in button scale (its own saved setting). 0.4.0: the extreme top-right corner,
-- above the minimap frame and clear of the zone name. Changed in place.
function Restore:PlaceMinimapButton(record)
	local options = _G.MinimapButtonButtonOptions
	local position = type(options) == 'table' and options.position
	if type(position) ~= 'table' then return 'not installed' end
	-- 1.5.0-dev3 (WoW Forever): the minimap-button addon owns its buttons and where they sit; BANZAI owns the
	-- minimap frame only. Nothing of its saved position is written there (Retail: as 1.4.0 placed it).
	if Flavor and Flavor.IsForever() then return 'left to MinimapButtonButton' end
	if position[1] ~= 'TOPRIGHT' or position[3] ~= 'TOPRIGHT' then return 'unchanged (not anchored top-right)' end
	local scale = (tonumber(options.scale) or 10) / 10
	record.previous.minimapButton = record.previous.minimapButton or {}
	local saved = record.previous.minimapButton
	if saved.y == nil then saved.y = position[5] end
	if saved.x == nil then saved.x = position[4] end
	position[4], position[5] = -MINIMAP_BUTTON_CORNER / scale, -MINIMAP_BUTTON_CORNER / scale
	return 'in the top-right corner'
end

function Restore:PlaceTopRight(record, key)
	local tracker = self:PlaceTracker(record, key)
	if CompatTracker() then tracker = tracker .. ', ' .. self:SetKalielHidden(record, key, true) end
	return tracker, self:PlaceMinimapButton(record)
end

-- Kaliel's Tracker while the Banzai tracker is on: Kaliel's own per-context
-- visibility setting set to "hide" (it stays loaded and keeps Blizzard's tracker
-- away, but shows nothing). Previous values are recorded; nothing of Kaliel's
-- files is touched.
function Restore:SetKalielHidden(record, key, hidden)
	local db = _G.KalielsTrackerDB
	if type(db) ~= 'table' or type(db.profiles) ~= 'table' then return 'not installed' end
	local name = (type(db.profileKeys) == 'table' and db.profileKeys[key]) or 'Default'
	local profile = db.profiles[name]
	if type(profile) ~= 'table' then return 'no profile for this character' end
	if hidden then
		if record.previous.trackerVisibility == nil then
			local saved = { profile = name, values = {} }
			for _, ctx in ipairs(KALIEL_CONTEXTS) do saved.values[ctx] = profile['visibility' .. ctx] or false end
			record.previous.trackerVisibility = saved
		end
		for _, ctx in ipairs(KALIEL_CONTEXTS) do profile['visibility' .. ctx] = 'hide' end
		return 'hidden (Banzai tracker on)'
	end
	local saved = record.previous.trackerVisibility
	if saved and type(db.profiles[saved.profile]) == 'table' then
		for ctx, value in pairs(saved.values) do db.profiles[saved.profile]['visibility' .. ctx] = value or nil end
	end
	record.previous.trackerVisibility = nil
	return 'shown again'
end

-- 1.0.2: one objective tracker on screen. While the Banzai tracker shows (this
-- character on the Banzai profile, Banzai Art loaded, its tracker on - the
-- rule Banzai Art's tracker follows), Blizzard's objective tracker is parked
-- under a frame that is never shown, the way ElvUI parks it for its own
-- auto-hide: it is not hidden, hooked or unregistered and keeps working
-- unseen. Only out of combat (a change in combat waits for its end), and only
-- when it is not already where it belongs. With the Banzai tracker off or the
-- character off Banzai it goes back to its parent (Kaliel's Tracker, when
-- loaded, keeps it away by itself as before). Its state before Banzai is part
-- of the pre-Banzai record (previous.blizzardTracker), put back by every restore.
local PARKED = CreateFrame('Frame')
PARKED:Hide()
Restore.TRACKER_PARK = PARKED

local function BlizzardTracker()
	local f = _G.ObjectiveTrackerFrame
	return (type(f) == 'table' and f.GetParent and f.SetParent) and f or nil
end

-- Blizzard's tracker as the game has it (nil before it exists or while Banzai has it parked)
function Restore:BlizzardTrackerState()
	local f = BlizzardTracker()
	if not f or f:GetParent() == PARKED then return nil end
	local parent = f:GetParent()
	return {
		parent = parent and parent.GetName and parent:GetName() or nil,
		shown = f.IsShown and f:IsShown() and true or false,
		collapsed = f.IsCollapsed and f:IsCollapsed() and true or false,
	}
end

function Restore:BanzaiTrackerShown()
	local E = Engine()
	if self:Refused() then return false end -- 1.6.0-dev (part 3d): Banzai Art shows nothing, so Blizzard's tracker stays
	return (CompatTracker() and E and E.data and E.data.GetCurrentProfile and E.data:GetCurrentProfile() == T.PROFILE) and true or false
end

-- parks or puts back Blizzard's tracker to match; 'parked' | 'released' | 'kept' | 'pending' (combat) | 'n/a'
function Restore:TrackerOwnership(reason)
	local f = BlizzardTracker()
	if not f then return 'n/a' end
	self:WatchTracker() -- 1.3.1
	local want = self:BanzaiTrackerShown()
	if want == (f:GetParent() == PARKED) then
		self.trackerPending = nil
		return 'kept'
	end
	if InCombatLockdown() then
		self.trackerPending = true
		return 'pending'
	end
	self.trackerPending = nil
	local E = Engine()
	local record = E and E.mynameRealm and DB().characters[E.mynameRealm]
	local saved = record and record.previous and record.previous.blizzardTracker
	self.trackerReason = reason
	if want then
		-- a character on Banzai from before 1.0.2: its state now is its state from before Banzai (Banzai never moved it)
		if record and record.previous and saved == nil then record.previous.blizzardTracker = self:BlizzardTrackerState() end
		self.trackerParent = self.trackerParent or f:GetParent() -- 1.3.1: the parent it had before the first park (a re-park keeps it)
		f:SetParent(PARKED)
		return 'parked'
	end
	f:SetParent((saved and saved.parent and _G[saved.parent]) or self.trackerParent or UIParent)
	self.trackerParent = nil
	return 'released'
end

-- 1.3.1: the parking holds whatever brings the tracker back. Darren's 1.3.0 screenshots still showed
-- Blizzard's tracker beside the Banzai one until a reload: other code puts it back under a shown parent
-- at moments none of the events below covers - ElvUI's objective auto-hider moves it to its hidden
-- frame while boss / arena units exist and back to UIParent when they go (BL:ObjectiveTracker_AutoHide:
-- a secure state driver, no event of its own), Eltruism re-anchors it (BreakFromFrameManager: SetParent
-- UIParent) and, with its quest options, after combat, encounters and indoor / outdoor zone changes
-- (QuestCombat, ArenaQuest), Edit Mode re-parents it whenever it lays its systems out. So Banzai asks
-- the tracker itself: a tiny empty frame of Banzai's own inside it (the sentinel) is visible only while
-- the tracker is - its own OnShow fires the moment anything puts the tracker back on screen, and queues
-- the same one-frame ownership check while the Banzai tracker shows. One queued check at a time, out of
-- combat (a change in combat waits for its end, once). No hook, no polling, no OnUpdate; the tracker is
-- never hidden, its functions and scripts never hooked, its events never unregistered.
function Restore:WatchTracker()
	local f = BlizzardTracker()
	if self.trackerSentinel or not f then return self.trackerSentinel ~= nil end
	local sentinel = CreateFrame('Frame', nil, f)
	sentinel:SetSize(1, 1)
	sentinel:SetPoint('TOPLEFT', f, 'TOPLEFT', 0, 0)
	sentinel:EnableMouse(false)
	sentinel:SetScript('OnShow', function()
		if Restore:BanzaiTrackerShown() then Restore:QueueTrackerOwnership('shown again') end
	end)
	self.trackerSentinel = sentinel
	return true
end

-- 1.0.3: the same check one frame later, after every other handler of the
-- event that asked for it has run (Edit Mode re-anchors the tracker when it
-- applies a layout; Eltruism re-anchors it at every loading screen, both in
-- handlers that run after Banzai's). One check queued at a time; a change in
-- combat waits for its end as before. No hook, no polling: nothing runs
-- unless one of the events below fires.
function Restore:QueueTrackerOwnership(reason)
	if self.trackerQueued then return 'queued' end
	if not (C_Timer and C_Timer.After) then return self:TrackerOwnership(reason) end
	self.trackerQueued = reason or true
	C_Timer.After(0, function()
		Restore.trackerQueued = nil
		Restore:TrackerOwnership(reason)
	end)
	return 'queued'
end

-- RESTORE PRE-BANZAI: Blizzard's tracker exactly as recorded before Banzai (its parent and collapsed state)
function Restore:PutBackBlizzardTracker(saved)
	local result = self:TrackerOwnership('restore')
	local f = BlizzardTracker()
	if f and type(saved) == 'table' and f.IsCollapsed and f.SetCollapsed and (f:IsCollapsed() and true or false) ~= (saved.collapsed and true or false) then
		pcall(f.SetCollapsed, f, saved.collapsed and true or false)
	end
	return result
end

-- options for the character part of the layer (choices made on the BANZAI
-- page, kept per character since 0.6.0) and the role layout in use
-- 1.3.0 the BANZAI SPLIT settings the ElvUI side is written from (the HP / resource texts and the enhanced plate are Banzai Art's alone)
Restore.SPLIT_LAYER = { 'splitPlayerX', 'splitPlayerY', 'splitTargetX', 'splitTargetY', 'splitScale', 'splitHubScale', 'splitThickness' } -- 1.3.1: + the bar thickness

function Restore:LayerOptions()
	local layout = self:Own().layout
	local art = _G.BanzaiCompat
	local opts = {
		healthInside = CompatSetting('healthInside', true),
		healthPercent = CompatSetting('healthPercent', true),
		barHeight = CompatSetting('barHeight', T.BAR_HEIGHT),
		smoothBars = CompatSetting('smoothBars', true),
		cooldownBars = CompatSetting('cooldownBars', false),
		actionStyle = T.ButtonStyle(CompatSetting('actionStyle', 'SQUARE')),
		buffsPanel = self:BuffsPanel(), -- 1.2.0
		chatX = T.CHAT.x, -- 1.2.0: a new chat place is written at the next login like any other layer change
		totScale = CompatSetting('totScale', T.TOT.scale),
		identityCircles = CompatSetting('identityCircles', true),
		pvpCastColors = CompatSetting('pvpCastColors', true),
		pvpDispelGlow = CompatSetting('pvpDispelGlow', true),
		pvpDefensives = CompatSetting('pvpDefensives', true),
		roleIcons = CompatSetting('roleIcons', true),
		buffScale = layout.buffScale or T.AURAS.scale,
		-- 1.0.0
		frameWidth = T.FrameWidth(CompatSetting('frameWidth', T.FRAME_WIDTH)),
		unitHeight = layout.unitHeight or 0,
		unitSpread = layout.unitSpread or 0,
		afk = _G.BanzaiCompat ~= nil and CompatSetting('afk', true) ~= false, -- without Banzai Art: ElvUI's AFK screen
		tooltipTheme = CompatSetting('tooltipTheme', 'BANZAI'),
		actionLook = self:ActionLook(),
		role = ns.Roles and ns.Roles:Active() or 'DPS',
		roleContext = ns.Roles and ns.Roles:ActiveContext() or 'world',
		roles = art and art.Roles and T.DeepCopy(art:Roles()) or nil,
	}
	-- 1.6.0-dev (part 3c) the nameplates' health bar height: only where it is not BANZAI's 12 (a layer at 12 - and its
	-- signature - is exactly the 1.5.3 one); 1.6.0 part 3e: on WoW Forever too (the same ElvUI nameplate settings)
	local plateHeight = T.PlateHeight(CompatSetting('plateHeight', T.NAMEPLATES.height))
	if plateHeight ~= T.NAMEPLATES.height then opts.plateHeight = plateHeight end
	-- 1.3.0 the record of the split layer in the shared profile (never part of the signature)
	local db = DB()
	db.splitLayer = type(db.splitLayer) == 'table' and db.splitLayer or {}
	opts.splitState = db.splitLayer
	-- 1.3.0 BANZAI SPLIT: only when it is the chosen style (a BANZAI CLASSIC layer is exactly the 1.2.1 one)
	-- 1.6.0-dev (part 3b): the Shotokan layouts write the split layer with the Shotokan Player frame
	local style = Restore.LayerStyle()
	if style ~= 'CLASSIC' then
		opts.frameStyle = style
		for _, k in ipairs(Restore.SPLIT_LAYER) do opts[k] = CompatSetting(k, T.SPLIT.defaults[k]) end
		opts.splitParty = CompatSetting('splitParty', true) ~= false
		opts.splitLayout = T.SPLIT.version -- 1.3.1: a new layout of the split leaves rewrites the layer once
		opts.splitCastBar = CompatSetting('splitCastBar', true) ~= false -- 1.3.3: the class bar goes above the cast bar while it is on
		if T.IsShotokan(style) then
			opts.resourceScale = T.ShotokanScale(CompatSetting('resourceScale', 1)) -- the room's size and the block's place
			opts.shotokanLayout = T.SHOTOKAN.version
		end
	end
	return opts
end

-- 1.6.0-dev (part 3b) the frame style the ElvUI side is written for: the chosen one (1.6.0 part 3e: on WoW Forever too -
-- the Shotokan block is drawn there)
function Restore.LayerStyle()
	return T.FrameStyle(CompatSetting('frameStyle', 'CLASSIC'))
end

-- what a layer was written from (1.3.0: without the split record, which changes as it is written)
function Restore.Signature(opts, fonts)
	local plain = {}
	for k, v in pairs(opts) do if k ~= 'splitState' then plain[k] = v end end
	return T.Serialize({ plain, fonts })
end

-- Writes this character's part of the layer into the shared Banzai profile
-- when the profile was last written for another character or other settings.
-- Returns true when something ElvUI reads at load changed (a reload is due).
function Restore:CharacterLayer(key, force)
	local profile = _G.ElvDB and _G.ElvDB.profiles and _G.ElvDB.profiles[T.PROFILE]
	local P = ns.Payloads
	if not (type(profile) == 'table' and P and type(P.elvuiProfile) == 'table') then return false end
	local fonts = self:Fonts()
	local opts = self:LayerOptions()
	local signature = Restore.Signature(opts, fonts)
	local db = DB()
	local owner = db.layerOwner
	if not force and owner and owner.key == key and owner.signature == signature then return false end
	T.ApplyCharacterLayer(profile, P.elvuiProfile, fonts, opts)
	self:AdaptClient('character layer') -- 1.5.0-dev1: whatever this write brought back stays adapted to the client (Retail: nothing)
	local private = _G.ElvPrivateDB and _G.ElvPrivateDB.profiles and _G.ElvPrivateDB.profiles[T.PROFILE]
	if type(private) == 'table' and type(P.elvuiPrivate) == 'table' then T.ApplyBanzaiPrivate(private, P.elvuiPrivate, fonts) end
	if ns.Roles then ns.Roles:Written(opts.role, T.RoleWritten(T.RoleLayout(opts.role, P.elvuiProfile, opts.roles), opts.roleContext), opts.roleContext) end
	local changed = not (owner and owner.signature == signature)
	db.layerOwner = { key = key, signature = signature }
	return changed
end

---------------------------------------------------------------------------
-- 1.5.0-dev1: the client (Retail / WoW Forever)
---------------------------------------------------------------------------
-- Which of the names a profile uses the running client has registered (asked once, at APPLY BANZAI, when
-- every addon is loaded): { datatexts = { [name] = bool }, tags = { [name] = bool } }. A list the client
-- cannot give is left empty (nothing is reported about it).
function Restore:ProbeNames(profile)
	local names = T.ProfileNames(profile)
	local known = { datatexts = {}, tags = {} }
	local E = Engine()
	local DT = E and E.GetModule and E:GetModule('DataTexts', true)
	local registered = DT and DT.RegisteredDataTexts
	if type(registered) == 'table' then
		for _, name in ipairs(names.datatexts) do known.datatexts[name] = registered[name] ~= nil end
	end
	local methods = E and E.oUF and E.oUF.Tags and E.oUF.Tags.Methods
	if type(methods) == 'table' then
		for _, name in ipairs(names.tags) do
			local ok, method = pcall(function() return methods[name] end)
			known.tags[name] = ok and method ~= nil
		end
	end
	return known
end

-- The shared Banzai profile adapted to the running client (Transform T.AdaptProfile): on WoW Forever the
-- macro conditions it does not have leave the bar visibility; on Retail nothing is done (no rules). `probe`
-- (APPLY BANZAI) asks the client which datatexts / tags it knows and starts a new report; every other call
-- reuses that answer. A failure here never stops Banzai: the profile is then left as it was written.
function Restore:AdaptClient(reason, probe)
	local flavor = Flavor and Flavor.Id() or 'RETAIL'
	if not T.CLIENTS[flavor] then return nil end
	local profile = _G.ElvDB and _G.ElvDB.profiles and _G.ElvDB.profiles[T.PROFILE]
	if type(profile) ~= 'table' then return nil end
	local db = DB()
	db.client = type(db.client) == 'table' and db.client or {}
	local state = db.client
	if probe then
		local ok, known = pcall(self.ProbeNames, self, profile)
		state.known = ok and known or nil
	end
	local ok, report = pcall(T.AdaptProfile, profile, flavor, state.known)
	if not ok then
		state.error = { text = tostring(report), reason = reason, time = date('%Y-%m-%d %H:%M:%S') }
		return nil
	end
	state.error = nil
	if probe or type(state.report) ~= 'table' then
		-- (a profile adapted earlier and applied again has nothing left to adapt: what was adapted when it was written stays on record)
		local earlier = type(state.report) == 'table' and state.report.flavor == flavor and state.report.changes
		local changes = (#report.changes == 0 and type(earlier) == 'table') and earlier or report.changes
		state.report = { flavor = flavor, client = Flavor.ClientText(), version = VERSION, reason = reason, time = date('%Y-%m-%d %H:%M:%S'), changes = changes, notes = report.notes }
	elseif #report.changes > 0 then
		-- a later write brought a Retail-only value back: adapted again, added to the report
		if type(state.report.changes) ~= 'table' then state.report.changes = {} end
		for _, change in ipairs(report.changes) do table.insert(state.report.changes, change) end
		state.report.updated = date('%Y-%m-%d %H:%M:%S')
	end
	return report
end

-- What Banzai needs installed, and what it uses when it is there. Each entry is checked against what Banzai
-- really calls or names (read from the installed addons, docs/FOREVER-PROOF-1.md) - a version number alone
-- proves nothing. `check` returns nil when ready, else what is missing.
local function LoadedTag(name)
	local E = Engine()
	local methods = E and E.oUF and E.oUF.Tags and E.oUF.Tags.Methods
	if type(methods) ~= 'table' then return false end
	local ok, method = pcall(function() return methods[name] end)
	return ok and method ~= nil
end

local function MediaValid(kind, name)
	local media = LSM()
	return media and media:IsValid(kind, name) or false
end

Restore.PREREQUISITES = {
	{ name = 'ElvUI', folder = 'ElvUI', required = true, check = function()
		local E = Engine()
		if not E then return 'the ElvUI engine is not there' end
		local missing = {}
		if not (E.data and E.data.GetCurrentProfile and E.data.SetProfile) then missing[#missing + 1] = 'profile database' end
		if not (_G.ElvDB and _G.ElvPrivateDB) then missing[#missing + 1] = 'saved settings' end
		if not E.mynameRealm then missing[#missing + 1] = 'character key' end
		if not (E.GetModule and E:GetModule('UnitFrames', true)) then missing[#missing + 1] = 'UnitFrames module' end
		if not (E.oUF and E.oUF.Tags and E.oUF.Tags.Methods) then missing[#missing + 1] = 'tag system' end
		return #missing > 0 and table.concat(missing, ', ') or nil
	end },
	{ name = 'ElvUI Libraries', folder = 'ElvUI_Libraries', required = true, check = function()
		if not LSM() then return 'LibSharedMedia-3.0' end
		if not (_G.LibStub and _G.LibStub('LibElvUIPlugin-1.0', true)) then return 'LibElvUIPlugin-1.0' end
	end },
	{ name = 'ElvUI Options', folder = 'ElvUI_Options', required = true, onDemand = true },
	{ name = 'Banzai Art', folder = 'BushidoPrivateCompat', required = true, check = function()
		local art = _G.BanzaiCompat
		if not (art and art.Export and art.Import) then return 'Banzai Art did not start' end
	end },
	{ name = 'JiberishMedia', folder = 'JiberishMedia', required = true, check = function()
		local missing = {}
		for _, font in ipairs({ T.FONT, T.SMALL_FONT }) do
			if not MediaValid('font', font) then missing[#missing + 1] = 'font ' .. font end
		end
		return #missing > 0 and table.concat(missing, ', ') or nil
	end },
	{ name = 'mMediaTag & Tools', folder = 'ElvUI_mMediaTag', uses = 'health value text, portraits, cast ring', check = function()
		if not LoadedTag('mMT-health:current:short') then return 'tag [mMT-health:current:short]' end
	end },
	{ name = 'Eltruism', folder = 'ElvUI_EltreumUI', uses = 'name gradient, Bushido bar textures, nameplate extras', check = function()
		local missing = {}
		if not LoadedTag('name:eltruism:gradientshortcaps') then missing[#missing + 1] = 'tag [name:eltruism:gradientshortcaps]' end
		if not MediaValid('statusbar', STATUSBARS[1]) then missing[#missing + 1] = 'texture ' .. STATUSBARS[1] end
		return #missing > 0 and table.concat(missing, ', ') or nil
	end },
	{ name = 'Jiberish Icons', folder = 'JiberishIcons', uses = 'Fabled class / spec art', check = function()
		local addon = _G.JiberishIcons
		local JI = type(addon) == 'table' and addon[1]
		if not (type(JI) == 'table' and JI.GetIdentityIcon) then return 'GetIdentityIcon' end
	end },
	{ name = 'Details', folder = 'Details', uses = 'DAMAGE / HEALING meters', check = function()
		local d = _G.Details
		if type(d) ~= 'table' then return 'the Details object' end
		local missing = {}
		for _, member in ipairs({ 'GetProfile', 'ApplyProfile', 'GetCurrentProfileName', 'GetInstance', 'default_profile' }) do
			if d[member] == nil then missing[#missing + 1] = member end
		end
		return #missing > 0 and table.concat(missing, ', ') or nil
	end },
	{ name = 'mMT Media Pack', folder = '!mMT_MediaPack', uses = 'two bar textures and one tooltip font (ElvUI\'s own stand in without it)', check = function()
		local missing = {}
		if not MediaValid('statusbar', 'mMediaTag S1') then missing[#missing + 1] = 'texture mMediaTag S1' end
		if not MediaValid('font', 'Montserrat-Bold') then missing[#missing + 1] = 'font Montserrat-Bold' end
		return #missing > 0 and table.concat(missing, ', ') or nil
	end },
}

-- READY | MISSING (required, not loaded) | NOT READY (loaded, something Banzai uses is not there) |
-- ON DEMAND (ElvUI Options: loads when the settings open) | NOT INSTALLED (optional: Banzai leaves its part out)
function Restore:Preflight()
	local out = { client = Flavor and Flavor.ClientText() or 'Retail', flavor = Flavor and Flavor.Id() or 'RETAIL', version = VERSION, channel = CHANNEL, items = {} }
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded
	local meta = C_AddOns and C_AddOns.GetAddOnMetadata
	local info = C_AddOns and C_AddOns.GetAddOnInfo
	for _, p in ipairs(self.PREREQUISITES) do
		local item = { name = p.name, folder = p.folder, required = p.required and true or false, uses = p.uses }
		local okVersion, version = pcall(function() return meta and meta(p.folder, 'Version') end)
		item.version = okVersion and type(version) == 'string' and version or nil
		local isLoaded = loaded and loaded(p.folder) and true or false
		if not isLoaded then
			local okInfo, reason = pcall(function() return info and select(5, info(p.folder)) end)
			local installed = okInfo and reason ~= 'MISSING' and info ~= nil
			if p.onDemand and installed then
				item.state = 'ON DEMAND'
			else
				item.state = p.required and 'MISSING' or 'NOT INSTALLED'
			end
		elseif p.check then
			local ok, problem = pcall(p.check)
			if not ok then problem = 'check failed: ' .. tostring(problem) end
			item.state = problem and 'NOT READY' or 'READY'
			item.detail = problem
		else
			item.state = 'READY'
		end
		if item.required and (item.state == 'MISSING' or item.state == 'NOT READY') and not out.blocked then
			out.blocked = item.name .. ' ' .. item.state .. (item.detail and (' (' .. item.detail .. ')') or '')
		end
		out.items[#out.items + 1] = item
	end
	return out
end

function Restore:PreflightLines()
	local pre = self:Preflight()
	local lines = { format('%s %s (%s) on %s', NAME, VERSION, CHANNEL, pre.client) }
	for _, item in ipairs(pre.items) do
		lines[#lines + 1] = format('%s%s: %s%s%s', item.name, item.version and (' ' .. tostring(item.version)) or '', item.state,
			item.detail and (' - ' .. item.detail) or '', (not item.required and item.uses) and (' [' .. item.uses .. ']') or '')
	end
	lines[#lines + 1] = pre.blocked and ('BLOCKED: ' .. pre.blocked .. '. Banzai will not apply.') or 'Every required component is ready.'
	return lines, pre
end

-- /banzai forever: the client, the prerequisites and what the client adapter did at the last APPLY BANZAI
function Restore:ClientReport()
	local lines = self:PreflightLines()
	local state = _G.BushidoPrivateRestoreDB and _G.BushidoPrivateRestoreDB.client
	local report = type(state) == 'table' and state.report
	if not T.CLIENTS[Flavor and Flavor.Id() or 'RETAIL'] then
		lines[#lines + 1] = 'client adapter: none needed on this client (the Banzai profile is written as it is).'
	elseif type(report) ~= 'table' then
		lines[#lines + 1] = 'client adapter: nothing recorded yet (APPLY BANZAI writes the report).'
	else
		lines[#lines + 1] = format('client adapter (%s, %s): %d setting(s) adapted, %d name(s) this client does not register', tostring(report.time), tostring(report.reason), #report.changes, #report.notes)
		local function shown(text) return (string.gsub(tostring(text), '\n', '\\n')) end -- (a line break inside a setting is shown, not printed)
		for _, change in ipairs(report.changes) do
			lines[#lines + 1] = format('  %s: "%s" -> %s  (%s)', change.path, shown(change.from), change.to and ('"' .. shown(change.to) .. '"') or 'left out', tostring(change.reason))
		end
		for _, note in ipairs(report.notes) do
			lines[#lines + 1] = format('  %s: %s - %s', note.path, tostring(note.value), tostring(note.reason))
		end
	end
	if type(state) == 'table' and state.error then lines[#lines + 1] = 'client adapter ERROR (the profile was left as written): ' .. tostring(state.error.text) end
	-- anything Banzai Art caught while building or refreshing (each module refreshes on its own, so one failure never hides the rest)
	local art = _G.BanzaiCompat
	if art and art.lastError then lines[#lines + 1] = 'Banzai Art error (last seen): ' .. tostring(art.lastError) end
	if art and art.Split and art.Split.lastError then lines[#lines + 1] = 'BANZAI SPLIT paint error (last seen): ' .. tostring(art.Split.lastError) end
	for _, line in ipairs(self:FeatureLines()) do lines[#lines + 1] = line end -- 1.6.0 (part 3e): what is on / off on this client
	local spec = Flavor and Flavor.PlayerSpec()
	if Flavor and Flavor.IsForever() then
		lines[#lines + 1] = 'talent tree shown as the spec: ' .. (spec and (spec.name .. ' (' .. tostring(spec.points) .. ')') or 'none (a tie, no points spent, or the game did not answer): class only')
		local role = ns.Roles and ns.Roles.Detection and ns.Roles:Detection()
		if role then
			lines[#lines + 1] = 'Forever role detection: ' .. tostring(role.tree or 'no leading tree') .. ' / ' .. tostring(role.class or 'unknown class')
				.. ' -> ' .. tostring(role.layout) .. ' layout (' .. tostring(role.reason) .. '); override: ' .. tostring(role.override)
		end
		local bars = art and art.CooldownBars
		if bars and bars.MappingReport then lines[#lines + 1] = 'Forever cooldowns: ' .. bars:MappingReport() end
		local pvp = art and art.PvPFrames
		if pvp and pvp.CapabilityReport then lines[#lines + 1] = 'Forever PvP: ' .. pvp:CapabilityReport() end
		lines[#lines + 1] = 'not on WoW Forever, so left out: other players\' spec, conquest, mastery, versatility. Arena trinket data and PvP cooldown mappings remain unverified.'
		for _, line in ipairs(self:SkinLines()) do lines[#lines + 1] = line end -- 1.5.0-dev3
		local owner = art and art.MinimapButtonManager and art.MinimapButtonManager()
		lines[#lines + 1] = 'minimap buttons: ' .. (owner and ('owned by ' .. owner .. ' (BANZAI frames the minimap only)') or 'no dedicated button addon loaded (the dev2 containment of Eltruism\'s bar applies)')
	end
	return lines
end

---------------------------------------------------------------------------
-- Apply
---------------------------------------------------------------------------
-- 1.0.1: the pre-Banzai record of a character, taken before anything changes:
-- what Backup & Restore / RESTORE PRE-BANZAI need to put back - its ElvUI and
-- private profile names and its Details profile with its "always use profile"
-- exception (Kaliel's Tracker and the minimap button collector are recorded
-- right before Banzai moves them). Nothing else is copied. An existing record
-- is kept (never overwritten later). Returns the record, or nil and why not.
function Restore:Snapshot(key)
	local E = Engine()
	if not (E and E.data and E.data.GetCurrentProfile and _G.ElvDB and _G.ElvPrivateDB and key) then return nil, 'ElvUI is not ready' end
	local record = Record(key)
	if record.previous then return record.previous end
	local ok, current = pcall(E.data.GetCurrentProfile, E.data)
	if not ok or type(current) ~= 'string' then return nil, 'the current ElvUI profile could not be read' end
	local previous = {
		elvProfile = (current ~= T.PROFILE) and current or nil,
		privateProfile = _G.ElvPrivateDB.profileKeys and _G.ElvPrivateDB.profileKeys[key],
		time = date('%Y-%m-%d %H:%M:%S'),
		blizzardTracker = self:BlizzardTrackerState(), -- 1.0.2: Blizzard's objective tracker (parent, shown, collapsed)
	}
	local details = _G.Details
	if details and details.GetCurrentProfileName then
		local okName, name = pcall(details.GetCurrentProfileName, details)
		previous.details = (okName and name) or false
		local who = UnitName and UnitName('player')
		if type(details.always_use_profile_exception) == 'table' and type(who) == 'string' then
			previous.detailsException = details.always_use_profile_exception[who] or false
		end
	end
	record.previous = previous
	return previous
end

-- HOME > Apply Banzai and /banzai apply: a character that does not run Banzai
-- yet goes through Character Sync (its snapshot, the master's settings, the
-- shared profile reused); a character already on Banzai re-applies in full.
function Restore:ApplyHere(reason)
	local refused = self:Refused() -- 1.6.0-dev (part 3d): nothing is applied beside a refused addon
	if refused then
		Print(ns.Conflicts.Line(refused))
		return false, ns.Conflicts.Line(refused)
	end
	local E = Engine()
	local record = E and E.mynameRealm and DB().characters[E.mynameRealm]
	if ns.Sync and not (record and record.applied) then
		local ok, message = ns.Sync:Apply()
		if not ok and message then Print(message) end -- (a failed backup / missing component said here too)
		return ok, message
	end
	return self:Apply(reason)
end

-- options.reuse (Character Sync): when the Banzai profile already exists (the
-- master's approved setup), this character switches to it and only its own
-- part of the layer is written; nothing of the shared profile is rebuilt.
function Restore:Apply(reason, options)
	options = options or {}
	if InCombatLockdown() then
		Print('Cannot apply in combat. Try again after combat.')
		return false
	end
	local refused = self:Refused() -- 1.6.0-dev (part 3d)
	if refused then
		Print(ns.Conflicts.Line(refused))
		return false
	end
	local E = Engine()
	if not (E and E.data and _G.ElvDB and _G.ElvPrivateDB and E.mynameRealm) then
		Print('ElvUI is not ready.')
		return false
	end
	-- 1.5.0-dev1 (WoW Forever): nothing is written unless every required component answers (/banzai forever lists them)
	if Flavor and Flavor.IsForever() then
		local pre = self:Preflight()
		if pre.blocked then
			Print('Banzai was NOT applied: ' .. pre.blocked .. '. /banzai forever shows every component.')
			return false
		end
	end
	local P = ns.Payloads
	local key = E.mynameRealm
	local db = DB()
	local record = Record(key)
	local fonts = self:Fonts()
	local font = fonts.display

	-- 1. record what this character used before (never overwritten later)
	if not record.previous then
		local previous, problem = self:Snapshot(key)
		if not previous then
			Print('Pre-Banzai backup failed (' .. tostring(problem) .. ') - nothing was changed.')
			return false
		end
	end

	-- 2. the historical payloads (decoded locally at build time)
	if not (P and type(P.elvuiProfile) == 'table' and type(P.elvuiPrivate) == 'table' and type(P.elvuiGlobal) == 'table') then
		Print('Payloads.lua is missing or incomplete - nothing was changed.')
		return false
	end
	local profile, private, global = P.elvuiProfile, T.DeepCopy(P.elvuiPrivate), T.DeepCopy(P.elvuiGlobal)
	local reuse = options.reuse and type(_G.ElvDB.profiles[T.PROFILE]) == 'table'

	-- 3. ElvUI profile (Bushido values + Banzai layer; existing profiles untouched)
	local report
	if reuse then
		report = { fonts = 0, tags = 0, mediaTagMigrated = 'shared profile kept' }
		self:CharacterLayer(key, true)
	else
		local newProfile
		local opts = self:LayerOptions()
		opts.splitState = {} -- 1.3.0: a new profile, a new record of its split layer
		newProfile, report = T.TransformProfile(profile, font, FontValid, fonts.small, opts)
		_G.ElvDB.profiles[T.PROFILE] = newProfile
		db.splitLayer = opts.splitState
		db.layerOwner = { key = key, signature = Restore.Signature(opts, fonts) }
	end
	-- 3b. 1.5.0-dev1: the profile adapted to this client (WoW Forever: the macro conditions it does not have,
	-- and a report of the names it does not register); on Retail there are no rules and nothing is touched
	self:AdaptClient(reason or 'manual', true)
	pcall(self.ApplyElvUIPanels, self) -- 1.5.0-dev3: a rebuilt profile carries the ELVUI PANELS window skin again when it is on

	-- 4. ElvUI private profile for this character
	if not (reuse and type(_G.ElvPrivateDB.profiles[T.PROFILE]) == 'table') then
		local previousPrivate = record.previous.privateProfile
		local basePrivate = previousPrivate and _G.ElvPrivateDB.profiles[previousPrivate]
		_G.ElvPrivateDB.profiles[T.PROFILE] = T.TransformPrivate(private, basePrivate, font, FontValid, fonts.small)
	end
	_G.ElvPrivateDB.profileKeys = _G.ElvPrivateDB.profileKeys or {}
	_G.ElvPrivateDB.profileKeys[key] = T.PROFILE

	-- 5. ElvUI global values (account-wide): snapshot once, then write
	T.ReplaceFonts(global, font, FontValid)
	_G.ElvDB.global = _G.ElvDB.global or {}
	local leaves = T.Leaves(global)
	leaves[#leaves + 1] = { path = { 'general', 'UIScale' }, value = P.uiScale }
	if not db.globalSnapshot then
		db.globalSnapshot = T.Snapshot(_G.ElvDB.global, leaves)
	end
	T.ApplyLeaves(_G.ElvDB.global, leaves)

	-- 6. Details window profile and side-by-side layout, then the top-right column
	local detailsResult = self:ApplyDetails(record, fonts.small)
	local layoutResult = self:LayoutDetailsSoon()
	local trackerResult, buttonResult = self:PlaceTopRight(record, key)
	local platesLine = self:EnsureEnemyPlates() -- 1.6.0-dev (part 3c)

	-- 7. switch this character's ElvUI profile
	if E.data:GetCurrentProfile() == T.PROFILE and E.data.keys then
		E.data.keys.profile = T.PROFILE .. '_Temp' -- force a full refresh when re-applying
	end
	E.data:SetProfile(T.PROFILE)

	record.layer = T.LAYER
	record.applied = { version = VERSION, source = P.source, time = date('%Y-%m-%d %H:%M:%S'), font = font, reason = reason or 'manual' }
	Print(format('%s %s applied (%s). Font %s, %d font settings and %d tags updated, mMediaTag migrated: %s.',
		NAME, VERSION, record.applied.reason, font, report.fonts, report.tags, tostring(report.mediaTagMigrated)))
	Print('Details: ' .. detailsResult .. ', ' .. layoutResult .. '. Kaliel\'s Tracker: ' .. trackerResult .. '. Minimap buttons: ' .. buttonResult .. '.')
	Print('Previous ElvUI profile: ' .. tostring(record.previous.elvProfile) .. ', previous private profile: ' .. tostring(record.previous.privateProfile) .. '. Backup & Restore in the BANZAI options puts them back.')
	if platesLine then Print(platesLine) end
	self:TrackerOwnership('apply') -- 1.0.2: Blizzard's objective tracker parked while the Banzai tracker shows
	Restore:AskReload()
	return true
end

---------------------------------------------------------------------------
-- Upgrade a character that applied an older build (0.1.0): targeted keys only
---------------------------------------------------------------------------
local function NeedsLayer(record)
	return record and record.applied and record.previous and (record.layer or 0) < T.LAYER
end

-- Settings part. Run while the addons load (our ADDON_LOADED: after ElvUI,
-- Kaliel's Tracker and MinimapButtonButton have read their saved variables,
-- before any of them builds its frames at PLAYER_LOGIN), so the new positions
-- are used on this very login and no reload is needed.
function Restore:UpgradeSettings(record, key)
	local profile = _G.ElvDB and _G.ElvDB.profiles and _G.ElvDB.profiles[T.PROFILE]
	local P = ns.Payloads
	if not (type(profile) == 'table' and P and type(P.elvuiProfile) == 'table') then return false end
	local fonts = self:Fonts()
	-- group frames moved by hand under an older build stay where they are (as this character's DPS positions)
	if ns.Roles and (record.layer or 0) < 8 then ns.Roles:Seed(profile) end
	T.RevertFrameStyle(profile, DB().splitLayer) -- 1.3.0: the classic values first (the text choices are read from them)
	-- 1.0.0: choices kept only in the profile (spec in the names, health number size) survive the rewrite
	local choices = T.TextChoices(profile)
	T.ApplyBanzaiProfile(profile, P.elvuiProfile, fonts, self:LayerOptions())
	T.RestoreTextChoices(profile, choices)
	self:CharacterLayer(key, true) -- records whose settings the profile now carries
	local tracker, button = self:PlaceTopRight(record, key)
	record.layerSettings = { layer = T.LAYER, tracker = tracker, button = button }
	return true
end

local function UsesBanzaiProfile(key)
	local keys = _G.ElvDB and _G.ElvDB.profileKeys
	return type(keys) == 'table' and keys[key] == T.PROFILE
end

---------------------------------------------------------------------------
-- 1.5.2 ONE arena enemy system
---------------------------------------------------------------------------
-- BANZAI's arena enemy frames are ElvUI's (Transform T.ApplyArenaProvider has the why). For a character on the
-- BANZAI profiles whose private profile still lets the game's own arena frames show as well, the one ElvUI
-- setting is switched on. ElvUI's UnitFrames module reads that setting while ElvUI itself loads - before any
-- other addon's code runs - so the running session always keeps the old value: a reload finishes it, always.
--   'addon loaded'  the saved setting is written at once (a table write, nothing else: no frame is touched, so it
--                   is safe whatever the client is doing); the notice and the reload question wait for the login check
--   later           (login check, the end of combat): written if still needed, then the chat line and the reload
--                   question - never in combat: both wait for its end
-- Only while ElvUI's arena frames are on in the BANZAI profile: a character who switched them off keeps the game's.
-- Returns 'ELVUI' (nothing to do), 'CHANGED', 'DEFERRED' (combat), 'NOT RETAINED' (ElvUI's arena frames are off)
-- or 'NOT BANZAI' (another profile: not BANZAI's business).
function Restore:ArenaProviderNotice()
	if not self.arenaProviderReload then return nil end
	if InCombatLockdown() then
		self.arenaProviderPending = true
		return 'DEFERRED'
	end
	self.arenaProviderReload, self.arenaProviderPending = nil, nil
	Print('arena enemy frames: the game\'s own arena frames were showing as a second set. ElvUI now puts them away (ElvUI > UnitFrames > Disabled Blizzard Frames > Arena); BANZAI\'s arena frames are ElvUI\'s. A reload finishes it.')
	Restore:AskReload()
	return 'CHANGED'
end

function Restore:ArenaProvider(reason)
	local E = Engine()
	local key = E and E.mynameRealm
	local record = key and DB().characters[key]
	local private = _G.ElvPrivateDB
	if not (record and record.applied and UsesBanzaiProfile(key) and type(private) == 'table' and type(private.profiles) == 'table'
		and type(private.profileKeys) == 'table' and private.profileKeys[key] == T.PROFILE) then return 'NOT BANZAI' end
	local shared = _G.ElvDB and _G.ElvDB.profiles and _G.ElvDB.profiles[T.PROFILE]
	local arena = type(shared) == 'table' and type(shared.unitframe) == 'table' and type(shared.unitframe.units) == 'table' and shared.unitframe.units.arena
	if type(arena) == 'table' and arena.enable == false then return 'NOT RETAINED' end
	local early = reason == 'addon loaded'
	local profile = private.profiles[T.PROFILE]
	if T.ArenaProviderState(profile) == 'BOTH' then
		if not early and InCombatLockdown() then
			self.arenaProviderPending = true
			return 'DEFERRED'
		end
		T.ApplyArenaProvider(profile)
		record.arenaProvider = { retained = T.ARENA_PROVIDER, was = 'BOTH', time = date('%Y-%m-%d %H:%M:%S'), version = VERSION, reason = tostring(reason) }
		self.arenaProviderReload = true -- ElvUI has already read the old value this session
		if early then return 'CHANGED' end
	end
	if early then return T.ARENA_PROVIDER end
	return self:ArenaProviderNotice() or T.ARENA_PROVIDER
end

local arenaProviderEvents = CreateFrame('Frame')
arenaProviderEvents:RegisterEvent('PLAYER_REGEN_ENABLED')
arenaProviderEvents:SetScript('OnEvent', function()
	if Restore.arenaProviderPending then Restore:ArenaProvider('combat ended') end
end)

-- /banzai arena: every arena enemy frame system this session knows, who owns it and whether it is on screen.
-- READ ONLY: frames are asked for plain answers (a forbidden frame is asked nothing; a secret answer is "?");
-- nothing is shown, hidden, moved, re-parented or written. Addons are named to be reported, never to be managed.
Restore.ARENA_ADDONS = { 'sArena', 'sArena_Reloaded', 'sArena_Updated2_by_sammers', 'Gladius', 'GladiusEx', 'Gladdy', 'ArenaCore' }
Restore.ARENA_FOREIGN_FRAMES = { 'sArenaEnemyFrame1', 'GladiusButtonFramearena1', 'GladiusExButtonFramearena1', 'GladdyButtonFrame1' }
Restore.ARENA_LEGACY_FRAMES = { 'ArenaEnemyMatchFramesContainer', 'ArenaEnemyFrames', 'ArenaPrepFrames' } -- the game's arena frames where there is no CompactArenaFrame

local function PlainValue(value)
	if issecretvalue and issecretvalue(value) then return nil end
	return value
end

local function Ask(object, method, ...)
	if type(object) ~= 'table' then return nil end
	if object.IsForbidden and object:IsForbidden() then return nil end
	local fn = object[method]
	if type(fn) ~= 'function' then return nil end
	local ok, a, b, c, d, e = pcall(fn, object, ...)
	if not ok then return nil end
	return PlainValue(a), PlainValue(b), PlainValue(c), PlainValue(d), PlainValue(e)
end

local function FrameName(frame)
	if type(frame) ~= 'table' then return nil end
	return Ask(frame, 'GetDebugName') or Ask(frame, 'GetName')
end

function Restore.FrameFacts(frame)
	local facts = { forbidden = type(frame) == 'table' and frame.IsForbidden and frame:IsForbidden() and true or false }
	if facts.forbidden then return facts end
	facts.name = FrameName(frame)
	facts.unit = Ask(frame, 'GetAttribute', 'unit')
	if facts.unit == nil then
		local unit = PlainValue(frame.unit)
		if type(unit) == 'string' then facts.unit = unit end
	end
	facts.shown, facts.visible, facts.protected = Ask(frame, 'IsShown'), Ask(frame, 'IsVisible'), Ask(frame, 'IsProtected')
	facts.strata, facts.level = Ask(frame, 'GetFrameStrata'), Ask(frame, 'GetFrameLevel')
	local parent = Ask(frame, 'GetParent')
	facts.parentFrame, facts.parent = parent, FrameName(parent)
	local point, relative, relativePoint, x, y = Ask(frame, 'GetPoint', 1)
	if type(point) == 'string' then
		facts.anchor = format('%s > %s %s %s,%s', point, tostring(FrameName(relative) or '?'), tostring(relativePoint or '?'),
			type(x) == 'number' and format('%.0f', x) or '?', type(y) == 'number' and format('%.0f', y) or '?')
	end
	return facts
end

function Restore:ArenaSystems()
	local E = Engine()
	local art = _G.BanzaiCompat
	local out = { retained = T.ARENA_PROVIDER, systems = {}, active = {} }
	local private = E and E.private and E.private.unitframe
	local disabled = type(private) == 'table' and private.disabledBlizzardFrames
	if type(disabled) == 'table' then out.setting = disabled.arena end -- ElvUI's "Disabled Blizzard Frames > Arena" as this session runs it (nil: could not be read)
	local okInstance, _, instanceKind = pcall(IsInInstance)
	out.inArena = okInstance and PlainValue(instanceKind) == 'arena' or false

	-- ElvUI's arena unit frames (oUF: secure unit buttons ElvUI creates and drives)
	local units = E and E.db and E.db.unitframe and E.db.unitframe.units
	local elv = { id = 'ELVUI', owner = 'ElvUI (UnitFrames module, oUF)', frames = {},
		enabled = type(private) == 'table' and private.enable ~= false and type(units) == 'table' and type(units.arena) == 'table' and units.arena.enable ~= false,
		mover = E and E.db and type(E.db.movers) == 'table' and E.db.movers.ArenaHeaderMover or nil }
	for i = 1, 5 do
		local name = 'ElvUF_Arena' .. i
		local frame = _G[name]
		if type(frame) == 'table' then
			local facts = Restore.FrameFacts(frame)
			facts.name = facts.name or name
			facts.banzai = art and art.PvPFrames and art.PvPFrames.Get and art.PvPFrames:Get(name) ~= nil or false
			facts.bar = (not facts.forbidden and art and art.Theme and art.Theme.BarWeaveState) and art.Theme:BarWeaveState(frame.Health) or '?'
			elv.frames[#elv.frames + 1] = facts
		end
	end
	elv.active = elv.enabled and #elv.frames > 0
	out.systems[#out.systems + 1] = elv

	-- the game's own arena frames (Blizzard_ArenaUI): put away by ElvUI when its setting is on
	local compact = _G.CompactArenaFrame
	local hidden = E and E.HiddenFrame
	local blizzard = { id = 'BLIZZARD', owner = 'Blizzard (Blizzard_ArenaUI: CompactArenaFrame)', frames = {}, loaded = type(compact) == 'table' }
	if blizzard.loaded then
		local facts = Restore.FrameFacts(compact)
		facts.name = facts.name or 'CompactArenaFrame'
		blizzard.frames[1] = facts
		blizzard.putAway = hidden ~= nil and facts.parentFrame == hidden
		local members = not facts.forbidden and PlainValue(compact.memberUnitFrames)
		if type(members) == 'table' then
			for index, frame in ipairs(members) do
				if index > 5 then break end
				local member = Restore.FrameFacts(frame)
				member.name = member.name or ('CompactArenaFrameMember' .. index)
				blizzard.frames[#blizzard.frames + 1] = member
			end
		end
		blizzard.active = not blizzard.putAway
	else
		-- 1.5.2: a client whose game has no CompactArenaFrame (nothing is assumed about WoW Forever's arena
		-- UI: whatever it really has is what is reported). ElvUI puts the older frames away in two ways: the match
		-- container goes to its hidden parent; ArenaEnemyFrames is hidden, taken out of the globals and kept
		-- under ElvUF. A frame still found in the globals and not under the hidden parent is not put away.
		local open = 0
		for _, name in ipairs(self.ARENA_LEGACY_FRAMES) do
			local frame = _G[name]
			if type(frame) == 'table' then
				local facts = Restore.FrameFacts(frame)
				facts.name = facts.name or name
				blizzard.frames[#blizzard.frames + 1] = facts
				if not (hidden ~= nil and facts.parentFrame == hidden) then open = open + 1 end
			end
		end
		local kept = type(_G.ElvUF) == 'table' and PlainValue(_G.ElvUF.ArenaEnemyFrames)
		if #blizzard.frames > 0 then
			blizzard.loaded, blizzard.legacy, blizzard.owner = true, true, 'Blizzard (Blizzard_ArenaUI: the older arena frames)'
			blizzard.putAway = open == 0
			blizzard.active = open > 0
		elseif type(kept) == 'table' then
			blizzard.loaded, blizzard.legacy, blizzard.owner = true, true, 'Blizzard (Blizzard_ArenaUI: the older arena frames)'
			blizzard.putAway, blizzard.active = true, false
		else
			blizzard.active = out.setting == false -- not loaded yet: it will show when the game loads it, unless ElvUI's setting is on
		end
	end
	out.systems[#out.systems + 1] = blizzard

	-- any other arena addon: reported only (BANZAI neither needs nor manages one)
	local third = { id = 'OTHER', owner = 'another addon', frames = {}, addons = {} }
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded
	for _, name in ipairs(self.ARENA_ADDONS) do
		if loaded and loaded(name) then third.addons[#third.addons + 1] = name end
	end
	for _, name in ipairs(self.ARENA_FOREIGN_FRAMES) do
		if type(_G[name]) == 'table' then
			local facts = Restore.FrameFacts(_G[name])
			facts.name = facts.name or name
			third.frames[#third.frames + 1] = facts
		end
	end
	third.active = #third.addons > 0 or #third.frames > 0
	out.systems[#out.systems + 1] = third

	for _, system in ipairs(out.systems) do
		if system.active then out.active[#out.active + 1] = system.id end
	end
	out.duplicate = #out.active > 1
	return out
end

-- one line for /banzai status
function Restore:ArenaSummary()
	local ok, state = pcall(self.ArenaSystems, self)
	if not ok then return 'could not be read (' .. tostring(state) .. ')' end
	if #state.active == 0 then return 'none active (ElvUI\'s arena frames are off)' end
	if state.duplicate then return 'DUPLICATE - ' .. table.concat(state.active, ' + ') .. ' (/banzai arena)' end
	return state.active[1] == T.ARENA_PROVIDER and 'one system: ElvUI\'s arena frames in the BANZAI design' or ('one system, not BANZAI\'s: ' .. state.active[1] .. ' (/banzai arena)')
end

local function YesNo(value)
	if value == nil then return '?' end
	return value and 'yes' or 'no'
end

local function FactsLine(facts)
	if facts.forbidden then return '  (a frame the client keeps from addons: not asked)' end
	local line = format('  %s: unit %s, %s, protected %s, parent %s, %s/%s', tostring(facts.name), tostring(facts.unit or '-'),
		facts.shown == nil and 'shown ?' or (facts.shown and (facts.visible and 'SHOWN' or 'shown (not visible)') or 'hidden'),
		YesNo(facts.protected), tostring(facts.parent or '?'), tostring(facts.strata or '?'), tostring(facts.level or '?'))
	if facts.anchor then line = line .. ', ' .. facts.anchor end
	if facts.banzai ~= nil then line = line .. format(', BANZAI %s, bar %s', facts.banzai and 'styled' or 'not styled', tostring(facts.bar)) end
	return line
end

function Restore:ArenaReport()
	local state = self:ArenaSystems()
	local lines = { format('%s %s (%s) arena enemy frames - read only, nothing is changed. In an arena now: %s', NAME, VERSION, CHANNEL, YesNo(state.inArena)) }
	for _, system in ipairs(state.systems) do
		if system.id == 'ELVUI' then
			lines[#lines + 1] = format('ElvUI arena frames [%s] - owner %s; enabled %s; %d of 5 frames; header %s', system.active and 'ACTIVE, RETAINED: BANZAI\'s arena frames' or 'not active',
				system.owner, YesNo(system.enabled), #system.frames, tostring(system.mover or 'ElvUI\'s default place'))
		elseif system.id == 'BLIZZARD' then
			local how
			if not system.loaded then
				how = system.active and 'not loaded yet - WILL SHOW in an arena (ElvUI\'s setting is off)' or 'not loaded yet; ElvUI puts them away when the game loads them'
			elseif system.putAway then
				how = 'put away by ElvUI (its hidden parent)'
			else
				how = 'ACTIVE - NOT put away by ElvUI'
			end
			lines[#lines + 1] = format('Blizzard arena frames [%s] - owner %s; ElvUI > Disabled Blizzard Frames > Arena: %s', how, system.owner, state.setting == nil and '?' or (state.setting and 'on' or 'OFF'))
		else
			lines[#lines + 1] = 'Other arena addons: ' .. (system.active and (table.concat(system.addons, ', ') .. (#system.frames > 0 and (' (' .. #system.frames .. ' frame(s) found)') or '') .. ' - not BANZAI\'s, not managed by BANZAI') or 'none loaded')
		end
		for _, facts in ipairs(system.frames) do lines[#lines + 1] = FactsLine(facts) end
	end
	if state.duplicate then
		local why = {}
		for _, id in ipairs(state.active) do
			if id == 'BLIZZARD' then
				if state.systems[2].legacy and state.setting ~= false then -- 1.5.2: the older frames, found in place although ElvUI's setting is not off
					why[#why + 1] = 'the game\'s older arena frames are still in place although ElvUI\'s setting is not off (ElvUI did not put them away this session: /reload, then /banzai arena again)'
				else
					why[#why + 1] = 'the game\'s own arena frames are not put away (ElvUI > UnitFrames > General > Disabled Blizzard Frames > Arena is off in this private profile)'
				end
			end
			if id == 'OTHER' then why[#why + 1] = 'another arena addon is loaded and draws its own frames (switch it off in the addon list, or ElvUI\'s arena frames in ElvUI)' end
		end
		lines[#lines + 1] = 'RESULT: DUPLICATE arena enemy frames (' .. table.concat(state.active, ' + ') .. '). Why: ' .. table.concat(why, '; ') .. '.'
		lines[#lines + 1] = 'BANZAI keeps ElvUI\'s arena frames (secure, styled through ElvUI\'s own settings) and switches that ElvUI setting on for a BANZAI character at login; then /reload.'
	elseif #state.active == 0 then
		lines[#lines + 1] = 'RESULT: no arena enemy frame system is active (ElvUI > UnitFrames > Arena is off).'
	elseif state.active[1] == T.ARENA_PROVIDER then
		lines[#lines + 1] = 'RESULT: ONE arena enemy system - ElvUI\'s arena frames in the BANZAI design. Recommended and retained.'
	else
		lines[#lines + 1] = 'RESULT: one arena enemy system, but not BANZAI\'s (' .. state.active[1] .. '). BANZAI recommends ElvUI\'s arena frames (APPLY BANZAI switches them on).'
	end
	return lines, state
end

-- /banzai frames: the bar texture on every kind of unit frame BANZAI dresses (Banzai Art's own records)
function Restore:FrameReport()
	local art = _G.BanzaiCompat
	if not (art and art.FrameCoverage) then return { 'Banzai Art is not loaded: no unit-frame report.' } end
	local coverage = art:FrameCoverage()
	local lines = { format('%s %s (%s) unit-frame bars - bar texture in use: %s', NAME, VERSION, CHANNEL, tostring(coverage.texture)) }
	for _, row in ipairs(coverage.rows) do
		local parts = {}
		for _, state in ipairs({ 'WEAVE', 'SMOOTH', 'WAITING', 'REFUSED', 'NONE' }) do
			if row[state] > 0 then parts[#parts + 1] = row[state] .. ' ' .. state end
		end
		lines[#lines + 1] = format('  %s: %s', row.label, row.frames == 0 and 'no frame exists right now' or (row.frames .. ' frame(s) - ' .. table.concat(parts, ', ')))
	end
	for _, text in ipairs(coverage.excluded or {}) do lines[#lines + 1] = '  not BANZAI\'s: ' .. text end
	return lines, coverage
end

function Restore:OnAddonLoaded()
	if self:Refused() then return end -- 1.6.0-dev (part 3d): nothing is written beside a refused addon (the early answer)
	local E = Engine()
	local key = E and E.mynameRealm
	local record = key and DB().characters[key]
	pcall(self.ArenaProvider, self, 'addon loaded') -- 1.5.2: one arena enemy system (the saved setting; the login check asks for the reload)
	if NeedsLayer(record) then
		self:UpgradeSettings(record, key)
	elseif record and record.applied and UsesBanzaiProfile(key) then
		self:CharacterLayer(key) -- this character's settings and role layout, before ElvUI builds
		-- 1.5.0-dev1: and the profile as this client needs it, whoever wrote it last and on whichever client
		-- (a profile carried over from Retail, an earlier proof build). Idempotent; on Retail nothing is done.
		self:AdaptClient('addon loaded')
	end
end

-- Completes the upgrade once the UI is running (Details can switch profiles live).
function Restore:Upgrade()
	if InCombatLockdown() then return false end
	local E = Engine()
	if not (E and E.mynameRealm) then return false end
	local key = E.mynameRealm
	local record = Record(key)
	if not NeedsLayer(record) then return false end

	local settings = record.layerSettings
	local early = type(settings) == 'table' and settings.layer == T.LAYER
	if not early then
		if not self:UpgradeSettings(record, key) then return false end
		settings = record.layerSettings
	end
	local detailsResult = self:ApplyDetails(record, self:Fonts().small)
	local layoutResult = self:LayoutDetailsSoon()

	record.layer = T.LAYER
	record.layerSettings = nil
	record.applied.version = VERSION
	record.applied.upgraded = date('%Y-%m-%d %H:%M:%S')
	Print(format('updated to %s %s: half-width Player / Target / Focus / Target-of-Target, the HEALER row just above them, the BANZAI settings app (click the BANZAI wordmark), the Banzai AFK screen, the tooltip theme and tooltips on the bottom panel and the objectives.', NAME, VERSION))
	Print('Details: ' .. detailsResult .. ', ' .. layoutResult .. '. Kaliel\'s Tracker: ' .. tostring(settings.tracker) .. '. Minimap buttons: ' .. tostring(settings.button) .. '.')
	if not early then Restore:AskReload() end -- settings written too late for this session
	return true
end

---------------------------------------------------------------------------
-- Restore
---------------------------------------------------------------------------
function Restore:Revert()
	if InCombatLockdown() then
		Print('Cannot restore in combat.')
		return false
	end
	local E = Engine()
	if not (E and E.data) then return false end
	local key = E.mynameRealm
	local db = DB()
	local record = db.characters[key]
	if not (record and record.previous) then
		Print('Nothing recorded for this character.')
		return false
	end

	local previous = record.previous
	-- (none recorded: the character used ElvUI's own per-character private profile)
	if _G.ElvPrivateDB and _G.ElvPrivateDB.profileKeys and _G.ElvPrivateDB.profileKeys[key] == T.PROFILE then
		_G.ElvPrivateDB.profileKeys[key] = previous.privateProfile or nil
	end

	local details = _G.Details
	if details then
		local name = UnitName and UnitName('player')
		if previous.detailsException ~= nil and type(details.always_use_profile_exception) == 'table' and type(name) == 'string' then
			details.always_use_profile_exception[name] = previous.detailsException or nil
		end
		if details.ApplyProfile and previous.details then
			details:ApplyProfile(previous.details)
		end
	end

	local tracker = previous.tracker
	local trackerDB = _G.KalielsTrackerDB
	if tracker and type(trackerDB) == 'table' and type(trackerDB.profiles) == 'table' and type(trackerDB.profiles[tracker.profile]) == 'table' then
		local profile = trackerDB.profiles[tracker.profile]
		profile.yOffset = tracker.yOffset or nil
		profile.maxHeight = tracker.maxHeight or nil
	end
	if previous.trackerVisibility then self:SetKalielHidden(record, key, false) end
	local button = previous.minimapButton
	local options = _G.MinimapButtonButtonOptions
	if button and type(options) == 'table' and type(options.position) == 'table' then
		if button.x ~= nil then options.position[4] = button.x end
		if button.y ~= nil then options.position[5] = button.y end
	end

	-- account-wide values go back only when no other character still uses the Bushido profile
	local others = 0
	for otherKey, otherRecord in pairs(db.characters) do
		if otherKey ~= key and otherRecord.applied then others = others + 1 end
	end
	if others == 0 and db.globalSnapshot and _G.ElvDB and _G.ElvDB.global then
		T.RevertSnapshot(_G.ElvDB.global, db.globalSnapshot)
		db.globalSnapshot = nil
	end

	record.arenaSystem = nil -- (a 0.9.0 arena-system choice: nothing to put back, sArena is no longer Banzai's business)

	-- 1.5.0-dev3 (WoW Forever): the chat windows BANZAI docked into the General window go back where they were,
	-- before the profile changes. The window skins need no step: they are BANZAI's own textures, shown only on
	-- the Banzai profile - the profile switch below hides them and gives every heading its own font back, and
	-- an addon that rebuilds its windows at the reload rebuilds its own baseline.
	local art = _G.BanzaiCompat
	if art and art.ChatLayout and art.ChatLayout.Release then
		local ok, count = pcall(art.ChatLayout.Release, art.ChatLayout, 'restore')
		record.chatReleased = ok and count or nil
	end

	if previous.elvProfile then
		E.data:SetProfile(previous.elvProfile)
	end
	record.applied = nil
	record.layer = nil
	record.layerSettings = nil
	if ns.Roles and ns.Roles.Forget then ns.Roles:Forget() end
	if ns.Sync and ns.Sync.Forget then ns.Sync:Forget(key) end -- 1.0.1: no longer synced (nor the master), whichever restore ran
	self:PutBackBlizzardTracker(previous.blizzardTracker) -- 1.0.2: off Banzai now - Blizzard's tracker back as recorded
	record.restored = date('%Y-%m-%d %H:%M:%S')
	record.previous = nil
	Print('Restored. The Bushido / Banzai profiles stay available but are no longer active on this character.')
	Restore:AskReload()
	return true
end

---------------------------------------------------------------------------
-- Optional: Blizzard Edit Mode layout (not activated)
---------------------------------------------------------------------------
function Restore:ImportEditMode()
	if InCombatLockdown() then Print('Not in combat.') return end
	if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.ConvertStringToLayoutInfo and C_EditMode.SaveLayouts) then
		Print('Edit Mode API not available.')
		return
	end
	local ok, info = pcall(C_EditMode.ConvertStringToLayoutInfo, ns.Payloads.editMode)
	if not ok or type(info) ~= 'table' then
		Print('This client could not read the historical Edit Mode layout; skipped.')
		return
	end
	local layouts = C_EditMode.GetLayouts()
	local name = 'JiberishUI Bushido Private'
	for i = #layouts.layouts, 1, -1 do
		if layouts.layouts[i].layoutName == name then table.remove(layouts.layouts, i) end
	end
	info.layoutName = name
	info.layoutType = Enum.EditModeLayoutType.Account
	table.insert(layouts.layouts, info)
	local saved = pcall(C_EditMode.SaveLayouts, layouts)
	Print(saved and ('Edit Mode layout "' .. name .. '" added (not activated). Select it in Edit Mode if you want it.') or 'Saving the Edit Mode layout failed; nothing changed.')
end

---------------------------------------------------------------------------
-- Status
---------------------------------------------------------------------------
function Restore:Status()
	local E = Engine()
	local media = LSM()
	local key = E and E.mynameRealm or '?'
	local record = DB().characters[key]
	Print(NAME .. ' ' .. VERSION .. ' (' .. CHANNEL .. '; ' .. (Flavor and Flavor.ClientText() or 'Retail') .. '; profile source ' .. string.sub(tostring(ns.Payloads and ns.Payloads.source), 1, 8) .. ')')
	Print('ElvUI profile: ' .. tostring(E and E.data and E.data:GetCurrentProfile()) .. ', applied: ' .. tostring(record and record.applied and record.applied.time or 'no')
		.. ', Banzai layer: ' .. tostring(record and record.layer or 'no'))
	Print('frame theme: ' .. Theme())
	local art0 = _G.BanzaiCompat
	if art0 and art0.PanelStyle then
		local border, background, scale = art0:PanelStyle()
		Print(format('panel style (chat / Details / minimap / buffs): %s bamboo border, %s background, border scale %d%%', tostring(border), tostring(background), math.floor((scale or 1) * 100 + 0.5)))
	end
	local buffs = self:BuffsPanel()
	Print(format('buffs panel: %s, %d rows of %d, buffs at %d, %d (top-left); chat flush with the left screen edge', buffs.on and 'on' or 'off', buffs.rows, T.BUFFS_PANEL.perRow, buffs.x, buffs.y))
	local art = _G.BanzaiCompat
	if art and art.lastError then Print('Banzai art error (first seen): ' .. tostring(art.lastError)) end
	Print('bar texture: ' .. self:BarTextureText()) -- 1.5.1-dev1
	Print('health bars: ' .. (CompatSetting('smoothBars', true) and 'smooth' or 'Bushido') .. ', action buttons: ' .. T.ButtonStyle(CompatSetting('actionStyle', 'SQUARE'))
		.. ', target cooldown bars (ElvUI 2 + 4): ' .. (CompatSetting('cooldownBars', false) and 'shown' or 'off'))
	Print('Banzai tracker: ' .. (CompatTracker() and 'on' or 'off') .. ', Kaliel\'s Tracker: '
		.. ((record and record.previous and record.previous.trackerVisibility) and 'hidden while it is on' or 'as configured in Kaliel\'s Tracker')
		.. ', Blizzard\'s tracker: ' .. (BlizzardTracker() and (BlizzardTracker():GetParent() == PARKED and 'parked while the Banzai tracker shows' or 'shown by the game') or 'not loaded'))
	local roles = ns.Roles
	local spec = roles and roles.Spec and roles.Spec()
	local roleLabel = Flavor and Flavor.IsForever() and 'talent tree layout' or 'spec role'
	Print(roleLabel .. ': ' .. tostring(spec and spec.layout or '-') .. ' (' .. tostring(spec and spec.name or '-') .. '), frame layout in use: ' .. tostring(roles and roles:Active() or '-')
		.. ' (' .. tostring(roles and roles:ActiveContext() or '-') .. '), identity circles: ' .. (CompatSetting('identityCircles', true) and 'on' or 'off'))
	Print('pvp: ' .. self:PvPText())
	Print('arena enemy frames: ' .. self:ArenaSummary()) -- 1.5.2
	local art1 = _G.BanzaiCompat
	Print(format('frame style: %s (this session: %s), Details meter style: BANZAI %s', T.FRAME_STYLE_LABELS[T.FrameStyle(CompatSetting('frameStyle', 'CLASSIC'))],
		T.FRAME_STYLE_LABELS[Restore.SessionStyle()], T.DetailsStyle(CompatSetting('detailsStyle', 'CURRENT'))))
	-- Display face and its actual per-selection presentation scale
	local fontInfo
	if art1 and art1.Theme and art1.Theme.DisplayFontInfo then fontInfo = art1.Theme:DisplayFontInfo() end
	local face = fontInfo and fontInfo.name or 'Information Font'
	local theme = art1 and art1.Theme
	local choice = theme and theme:DB().displayFace
	local isDefault = choice == 'BANZAI_DEFAULT' or (choice == 'AUTO' and fontInfo and fontInfo.id == 'SHOJUMARU')
	local scale = (tonumber(CompatSetting('displayScale', 1)) or 1) * (isDefault and theme.BANZAI_DEFAULT_SCALE or 1)
	local registered = fontInfo and fontInfo.metadata and fontInfo.metadata.file and media and media:IsValid('font', 'BANZAI ' .. face)
	Print(format('Display font: %s at %d%%, license: %s, registered: %s; small font: %s', face, math.floor(scale * 100 + 0.5),
		tostring(fontInfo and fontInfo.license or 'Information Font provider'), registered and 'yes' or (fontInfo and fontInfo.metadata and fontInfo.metadata.information and 'profile-selected' or 'no'),
		tostring(self:Fonts().small)))
	local split = art1 and art1.Split
	if split and split.lastError then Print('BANZAI SPLIT paint error (last seen): ' .. tostring(split.lastError)) end
	-- 1.3.2
	local manifest = art1 and art1.IdentityArtCount and art1:IdentityArtCount() or 0
	Print(format('identity art: %s, BANZAI class art for %d of 13 classes (Fabled where it is missing or too small)', tostring(CompatSetting('identityArt', 'AUTO')), manifest))
	-- 1.3.3
	Print(format('split cast bar (Player / Target): %s, spell name: %s, timer: %s; the hubs 125 %%, the spell icon alone in them while a cast shows',
		CompatSetting('splitCastBar', true) ~= false and 'on' or 'off', CompatSetting('splitCastName', true) ~= false and 'on' or 'off', CompatSetting('splitCastTimer', true) ~= false and 'on' or 'off'))
	Print(format('unit frames: Player / Target / Focus / Target-of-Target %d%% of Bushido\'s width, AFK screen: %s, tooltip theme: %s, bottom-panel tooltips: %s',
		math.floor(T.FrameWidth(CompatSetting('frameWidth', T.FRAME_WIDTH)) * 100 + 0.5), CompatSetting('afk', true) and 'Banzai' or 'ElvUI',
		tostring(CompatSetting('tooltipTheme', 'BANZAI')), CompatSetting('panelTips', true) and 'on' or 'off'))
	local sync = ns.Sync
	if sync and sync.StatusText then Print('character sync: ' .. sync:StatusText()) end
	for _, line in ipairs(ns.Setup and ns.Setup.Lines() or {}) do Print(line) end -- 1.6.0-dev (part 3d): the automatic setup, the reload question, the conflicts
	Print(self:BanzaiSlandLine()) -- 1.6.0 (part 3e): the bundled BanzaiSland and the launcher
	for _, line in ipairs(self:SkinLines()) do Print(line) end -- 1.5.0-dev3
	for _, line in ipairs(self:ResourceLines()) do Print(line) end -- 1.6.0-dev
	if record and record.previous then
		Print('previous ElvUI profile: ' .. tostring(record.previous.elvProfile) .. ', previous private: ' .. tostring(record.previous.privateProfile) .. ', previous Details: ' .. tostring(record.previous.details))
	end
	if media then
		local missing = {}
		for _, name in ipairs(STATUSBARS) do
			if not media:IsValid('statusbar', name) then missing[#missing + 1] = name end
		end
		Print('Bushido status-bar textures: ' .. (#missing == 0 and 'all present' or ('MISSING ' .. table.concat(missing, ', '))))
		Print('font ' .. T.FONT .. ': ' .. (media:IsValid('font', T.FONT) and 'present' or 'missing (JiberishMedia not loaded?)'))
	end
end

-- Options page: font choices. Writes the chosen fonts into the Banzai profile
-- (display font on big numbers / headings, small font everywhere else) and
-- the Details meter; ElvUI applies fonts fully after a reload.
function Restore:ApplyFonts(display, small)
	local own = self:Own().fonts -- 1.0.1: this character's
	if display and FontValid(display) then own.display = display end
	if small and FontValid(small) then own.small = small end
	local fonts = self:Fonts()
	local P = ns.Payloads
	local profile = _G.ElvDB and _G.ElvDB.profiles and _G.ElvDB.profiles[T.PROFILE]
	if type(profile) == 'table' and P then
		T.ApplyBanzaiFonts(profile, P.elvuiProfile, fonts)
		local private = _G.ElvPrivateDB and _G.ElvPrivateDB.profiles and _G.ElvPrivateDB.profiles[T.PROFILE]
		if type(private) == 'table' then T.ApplyBanzaiPrivate(private, P.elvuiPrivate, fonts) end
	end
	local E = Engine()
	local record = E and E.mynameRealm and DB().characters[E.mynameRealm]
	local details = _G.Details
	if record and record.previous and details and details.GetCurrentProfileName and details:GetCurrentProfileName() == T.PROFILE then
		self:ApplyDetails(record, fonts.small)
		self:LayoutDetails()
	end
	Restore:AskReload()
	return fonts
end

-- /banzai and the BANZAI wordmark: the BANZAI settings on a page (Options.lua)
function Restore:OpenOptions(page)
	if ns.Options and ns.Options.Open then return ns.Options.Open(page or 'home') end
	return false
end

function Restore:SetTheme(mode)
	local art = _G.BanzaiCompat
	if not (art and art.SetTheme) then
		Print('The Banzai art addon (BushidoPrivateCompat) is not loaded.')
		return false
	end
	if art:SetTheme(mode) then
		Print('frame theme: ' .. art:GetTheme())
		return true
	end
	Print('themes: vibrant (default) | class')
	return false
end

---------------------------------------------------------------------------
-- Options page: 0.4.0 layer choices (Banzai profile keys; ElvUI reads movers
-- and aura sizes at load, so those finish with a reload)
---------------------------------------------------------------------------
local function BanzaiProfile()
	local profile = _G.ElvDB and _G.ElvDB.profiles and _G.ElvDB.profiles[T.PROFILE]
	return type(profile) == 'table' and profile or nil
end

local function CurrentRecord()
	local E = Engine()
	local key = E and E.mynameRealm
	local record = key and DB().characters[key]
	return record, key
end

local function CompatSet(key, value)
	local art = _G.BanzaiCompat
	if art and art.Set then art:Set(key, value) end
end

function Restore:SetTracker(enabled)
	enabled = enabled and true or false
	CompatSet('tracker', enabled)
	local record, key = CurrentRecord()
	local result = 'n/a (Banzai not applied)'
	if record and record.previous then result = self:SetKalielHidden(record, key, enabled) end
	self:TrackerOwnership('tracker option') -- 1.0.2: Blizzard's tracker back while the Banzai tracker is off (parked again when it is on)
	Restore:AskReload() -- Kaliel's Tracker reads its visibility at load
	return result
end

function Restore:SetHealthInside(enabled)
	enabled = enabled and true or false
	CompatSet('healthInside', enabled)
	self:ClassicEdit(function() -- 1.3.0: over the classic values, the split layer again after it
		local profile, P = BanzaiProfile(), ns.Payloads
		if profile then T.SetHealthInside(profile, enabled, CompatSetting('healthPercent', true), P and P.elvuiProfile) end
		-- 1.0.0: health under the narrow Target moves the Target-of-Target lower
		if profile and P then local opts = self:LayerOptions() T.ApplyToT(profile, opts.totScale, P.elvuiProfile, opts.frameWidth, opts) end
	end)
	local E = Engine()
	local UF = E and E.GetModule and E:GetModule('UnitFrames', true)
	if UF and UF.Update_AllFrames and not InCombatLockdown() then pcall(UF.Update_AllFrames, UF) end
end

local function Clamp(value, low, high, default)
	value = tonumber(value) or default
	return math.max(low, math.min(high, value))
end

-- the PvP choices in words (1.0.1: Banzai's mirrored arena enemy frames are the only arena enemy system)
function Restore:PvPText()
	local on = function(key) return CompatSetting(key, true) and 'on' or 'off' end
	return 'arena enemies: Banzai mirrored frames, cast colours ' .. on('pvpCastColors') .. ', role icons ' .. on('roleIcons') .. ', trinket circles ' .. on('trinketCircles')
		.. ', CC ' .. tostring(CompatSetting('ccEmphasis', 'STRONG')) .. ', dispel ' .. tostring(CompatSetting('dispelEmphasis', 'STRONG'))
		.. ', cooldown bars ' .. on('cdBars')
end

-- 0.8.0: a PvP choice (BANZAI -> PVP); ElvUI reads them when it builds its frames
Restore.PVP_KEYS = { pvpCastColors = true, pvpDispelGlow = true, pvpDefensives = true, roleIcons = true }
function Restore:SetPvP(key, on)
	if not self.PVP_KEYS[key] then return nil end
	on = on and true or false
	CompatSet(key, on)
	self:ClassicEdit(function()
		local profile, P = BanzaiProfile(), ns.Payloads
		if profile and P then T.ApplyPvP(profile, self:LayerOptions(), P.elvuiProfile) end
	end)
	Restore:AskReload()
	return on
end

-- 0.7.0: Banzai identity circles on Focus / Party / Arena / Boss (mMediaTag's portraits there while off)
function Restore:SetIdentityCircles(on)
	on = on and true or false
	CompatSet('identityCircles', on)
	self:ClassicEdit(function()
		local profile, P = BanzaiProfile(), ns.Payloads
		if profile and P then T.SetIdentityCircles(profile, on, P.elvuiProfile) end
	end)
	Restore:AskReload() -- mMediaTag builds its portraits at load
	return on
end

function Restore:SetToTScale(scale)
	scale = Clamp(scale, 0.5, 1, T.TOT.scale)
	CompatSet('totScale', scale)
	self:ClassicEdit(function()
		local profile, P = BanzaiProfile(), ns.Payloads
		if profile and P then T.ApplyToT(profile, scale, P.elvuiProfile, CompatSetting('frameWidth', T.FRAME_WIDTH), self:LayerOptions()) end
	end)
	Restore:AskReload()
	return scale
end

-- 1.5.1 BANZAI > APPEARANCE > BAR TEXTURE: BANZAI Weave (the default: the slashed surface on BANZAI's own bars,
-- filled and empty part alike) | BANZAI Smooth (one continuous surface, the bars as they were before 1.5.1). Banzai Art draws it at once: nothing is written to the ElvUI or Details
-- profile, and no reload is needed.
Restore.BAR_TEXTURES = { SMOOTH = 'BANZAI Smooth', WEAVE = 'BANZAI Weave' }
Restore.BAR_TEXTURE_ORDER = { 'WEAVE', 'SMOOTH' }
Restore.BAR_TEXTURE_DEFAULT = 'WEAVE' -- the BANZAI default (Banzai Art's Theme.DEFAULTS.barTexture)
function Restore:SetBarTexture(value)
	value = type(value) == 'string' and string.upper(value) or ''
	if not self.BAR_TEXTURES[value] then return nil end
	CompatSet('barTexture', value)
	return value
end

-- the character's choice and the texture Banzai Art really draws (BANZAI Smooth when the weave's files are missing)
function Restore:BarTexture()
	local chosen = CompatSetting('barTexture', self.BAR_TEXTURE_DEFAULT)
	if not self.BAR_TEXTURES[chosen] then chosen = self.BAR_TEXTURE_DEFAULT end
	local art = _G.BanzaiCompat
	local theme = art and art.Theme
	local used = theme and theme.BarTextureKey and theme:BarTextureKey() or chosen
	if not self.BAR_TEXTURES[used] then used = 'SMOOTH' end
	return chosen, used
end

function Restore:BarTextureText()
	local chosen, used = self:BarTexture()
	local text = self.BAR_TEXTURES[chosen]
	if used ~= chosen then text = text .. ' (not available on this install: ' .. self.BAR_TEXTURES[used] .. ' is drawn)' end
	return text
end

-- 0.5.0 options
function Restore:SetSmoothBars(on)
	on = on and true or false
	CompatSet('smoothBars', on)
	local profile, P = BanzaiProfile(), ns.Payloads
	if profile and P then T.SetSmoothBars(profile, on, P.elvuiProfile) end
	local record = CurrentRecord()
	local details = _G.Details
	if on and record and record.previous and details and details.GetCurrentProfileName and details:GetCurrentProfileName() == T.PROFILE then
		self:ApplyDetails(record, self:Fonts().small)
		self:LayoutDetails()
	end
	Restore:AskReload() -- ElvUI and Eltruism read the textures when they build the bars
	return on
end

-- 1.2.0: SQUARE = Banzai square buttons (default), CIRCLE = Banzai circles, ELVUI = ElvUI's square buttons
function Restore:SetActionStyle(style)
	style = T.ButtonStyle(style)
	CompatSet('actionStyle', style)
	local profile, P = BanzaiProfile(), ns.Payloads
	if profile and P then
		T.SetCircleButtons(profile, style, P.elvuiProfile, self:Fonts().small, self:ActionLook())
		T.ApplyActionMovers(profile, P.elvuiProfile, CompatSetting('barHeight', T.BAR_HEIGHT), style ~= 'ELVUI', self:ActionLook())
	end
	Restore:AskReload() -- ElvUI sizes the buttons and places their texts when it builds the bars
	return style
end

function Restore:SetCooldownBars(show)
	show = show and true or false
	CompatSet('cooldownBars', show)
	local profile = BanzaiProfile()
	if profile then T.SetCooldownBars(profile, show) end
	Restore:AskReload()
	return show
end

-- bottom panel height: the chat panel, the Details windows and the action
-- bars (0.6.0: with their breathing room) follow it
function Restore:SetBarHeight(height)
	height = Clamp(height, 24, 40, T.BAR_HEIGHT)
	CompatSet('barHeight', height)
	local profile, P = BanzaiProfile(), ns.Payloads
	if profile then T.Ensure(profile, 'movers').LeftChatMover = T.ChatMover(height) end
	if profile and P then T.ApplyActionMovers(profile, P.elvuiProfile, height, T.ButtonStyle(CompatSetting('actionStyle', 'SQUARE')) ~= 'ELVUI', self:ActionLook()) end
	self:LayoutDetails()
	local E = Engine()
	if E and E.SetMoversPositions and not InCombatLockdown() then pcall(E.SetMoversPositions, E) end
	return height
end

function Restore:SetBuffScale(scale)
	scale = Clamp(scale, 0.5, 1, T.AURAS.scale)
	self:Own().layout.buffScale = scale -- 1.0.1: this character's
	local profile, P = BanzaiProfile(), ns.Payloads
	if profile and P then T.ApplyAuras(profile, scale, P.elvuiProfile, self:BuffsPanel()) end
	Restore:AskReload()
	return scale
end

-- 1.2.0 BUFFS panel (BANZAI > LAYOUT): on / off, 2 or 3 rows, the buff icons'
-- position. Banzai Art redraws the panel at once; ElvUI's buffs and debuffs
-- move and re-wrap at once out of combat (its own mover positions and buff
-- header update), after combat otherwise. Nothing about the buffs themselves.
function Restore:BuffsPanel()
	-- without Banzai Art there is no panel to draw: the buffs keep their 1.0 places
	return T.BuffsPanel({ on = _G.BanzaiCompat ~= nil and CompatSetting('buffsPanel', true) ~= false, rows = CompatSetting('buffsRows', T.BUFFS_PANEL.rows),
		x = CompatSetting('buffsX', T.BUFFS_PANEL.x), y = CompatSetting('buffsY', T.BUFFS_PANEL.y) })
end

Restore.BUFFS_KEYS = { buffsPanel = 'on', buffsRows = 'rows', buffsX = 'x', buffsY = 'y' }
function Restore:SetBuffsPanel(key, value)
	local field = self.BUFFS_KEYS[key]
	if not field then return nil end
	local panel = self:BuffsPanel()
	panel[field] = (field == 'on') and (value and true or false) or value
	panel = T.BuffsPanel(panel)
	CompatSet(key, panel[field])
	self:ApplyBuffsLayout()
	return panel[field]
end

function Restore:ResetBuffsPosition()
	CompatSet('buffsX', T.BUFFS_PANEL.x)
	CompatSet('buffsY', T.BUFFS_PANEL.y)
	return self:ApplyBuffsLayout()
end

function Restore:ApplyBuffsLayout()
	local profile, P = BanzaiProfile(), ns.Payloads
	if profile and P then T.ApplyAuras(profile, self:Own().layout.buffScale or T.AURAS.scale, P.elvuiProfile, self:BuffsPanel()) end
	local E = Engine()
	self.buffsPending = nil
	if not (E and E.data and E.data:GetCurrentProfile() == T.PROFILE) then return 'written (not on the Banzai profile)' end
	if InCombatLockdown() then
		self.buffsPending = true
		return 'waiting (combat)'
	end
	if E.SetMoversPositions then pcall(E.SetMoversPositions, E) end
	local A = E.GetModule and E:GetModule('Auras', true)
	if A and A.BuffFrame and A.UpdateHeader then pcall(A.UpdateHeader, A, A.BuffFrame) end
	return 'applied'
end

-- a buffs layout chosen in combat: applied when it ends (one check, nothing else)
local buffsEvents = CreateFrame('Frame')
buffsEvents:RegisterEvent('PLAYER_REGEN_ENABLED')
buffsEvents:SetScript('OnEvent', function() if Restore.buffsPending then Restore:ApplyBuffsLayout() end end)

-- 1.0.0 BANZAI > ACTION BARS: the circles' size, spacing and keybind / count size
Restore.ACTION_LOOK = { abSize = 'size', abSpacing = 'spacing', abKeybind = 'keybind', abCount = 'count' }
function Restore:ActionLook()
	local look = {}
	for key, field in pairs(self.ACTION_LOOK) do look[field] = CompatSetting(key, nil) end
	return T.CircleLook(look)
end

function Restore:SetActionLook(key, value)
	local field = self.ACTION_LOOK[key]
	if not field then return nil end
	local range = T.CIRCLE_LOOK[field]
	value = Clamp(value, range[1], range[2], range[1])
	CompatSet(key, value)
	local profile, P = BanzaiProfile(), ns.Payloads
	local style = T.ButtonStyle(CompatSetting('actionStyle', 'SQUARE'))
	if profile and P and style ~= 'ELVUI' then
		T.SetCircleButtons(profile, style, P.elvuiProfile, self:Fonts().small, self:ActionLook())
		T.ApplyActionMovers(profile, P.elvuiProfile, CompatSetting('barHeight', T.BAR_HEIGHT), true, self:ActionLook())
	end
	Restore:AskReload() -- ElvUI sizes the buttons when it builds the bars
	return value
end

-- 1.0.0: Player / Target / Focus / Target-of-Target width (share of Bushido's,
-- per character); ElvUI sizes the frames and their texts when it builds them
function Restore:SetFrameWidth(width)
	width = T.FrameWidth(width)
	CompatSet('frameWidth', width)
	self:ClassicEdit(function()
		local profile, P = BanzaiProfile(), ns.Payloads
		if profile and P then
			local opts = self:LayerOptions()
			T.ApplyFrameWidths(profile, P.elvuiProfile, opts, self:Fonts().small)
			T.ApplyToT(profile, opts.totScale, P.elvuiProfile, width, opts)
		end
	end)
	Restore:AskReload()
	return width
end

-- Player / Target height and distance from the screen edges (BANZAI > UNIT
-- FRAMES), on top of their width; ElvUI moves them at once (out of combat)
function Restore:SetUnitLayout(height, spread)
	local layout = self:Own().layout -- 1.0.1: this character's
	layout.unitHeight = Clamp(height or layout.unitHeight, -120, 120, 0)
	layout.unitSpread = Clamp(spread or layout.unitSpread, -150, 150, 0)
	self:ClassicEdit(function()
		local profile, P = BanzaiProfile(), ns.Payloads
		if profile and P then
			local opts = self:LayerOptions()
			T.ApplyFrameWidths(profile, P.elvuiProfile, opts, self:Fonts().small)
			T.ApplyToT(profile, opts.totScale, P.elvuiProfile, opts.frameWidth, opts) -- the Target-of-Target moves with the Target
		end
	end)
	local E = Engine()
	if E and E.SetMoversPositions and not InCombatLockdown() then pcall(E.SetMoversPositions, E) end
	return layout.unitHeight, layout.unitSpread
end

-- 1.0.0: Banzai's AFK screen (BushidoPrivateCompat AFK.lua) or ElvUI's; ElvUI
-- switches its own on / off through its AFK module (its options do the same)
function Restore:SetAFK(on)
	on = on and true or false
	CompatSet('afk', on)
	local profile, P = BanzaiProfile(), ns.Payloads
	if profile then T.ApplyAFK(profile, P and P.elvuiProfile, on) end
	local E = Engine()
	local AFK = E and E.GetModule and E:GetModule('AFK', true)
	if AFK and AFK.Toggle and E.db and E.db.general and E.data and E.data:GetCurrentProfile() == T.PROFILE then pcall(AFK.Toggle, AFK) end
	return on
end

-- 1.0.0 tooltip theme: BANZAI (glass, gradient edge, small crisp font) or ELVUI (Bushido's tooltip as it was)
-- 1.1.0 panel background (BANZAI > APPEARANCE > PANEL STYLE): the panels
-- repaint at once (Banzai Art); the Details row text, which Banzai styles,
-- is set for the background (1.1.1: bright off-white on parchment, white otherwise) through Details' own row settings and its
-- instance refresh (the profile for the next login, the live windows now)
function Restore:SetPanelBackground(mode)
	mode = (mode == 'SOLID' or mode == 'PARCHMENT') and mode or 'GLASS'
	CompatSet('panelBackground', mode)
	self:ApplyDetailsInk()
	self:ApplyElvUIPanels() -- 1.5.0-dev3: ElvUI's panels follow the material while that window skin is on
	return mode
end

---------------------------------------------------------------------------
-- 1.5.0-dev3 BANZAI > APPEARANCE > WINDOW SKINS (Banzai Art Skins.lua draws them; WoW Forever only)
---------------------------------------------------------------------------
-- The switches are Banzai Art settings (per character, synced as visual preferences). One of them, ELVUI
-- PANELS, is a value of the Banzai ElvUI profile, so it is written here: general.backdropfadecolor, the
-- colour of ElvUI's own translucent panels. What the profile held before is kept once (account-wide, like the
-- profile) and put back when the switch goes off. Nothing of another profile is ever written, so RESTORE
-- PRE-BANZAI needs no step for it: the character leaves the Banzai profile and its own profile is as it was.
Restore.WINDOW_SKINS = { skinBlizzard = true, skinBaganator = true, skinZygor = true, skinElvUI = true }

local function SameColor(a, b)
	if type(a) ~= 'table' or type(b) ~= 'table' then return false end
	for _, k in ipairs({ 'r', 'g', 'b', 'a' }) do
		if math.abs((tonumber(a[k]) or -1) - (tonumber(b[k]) or -1)) > 0.0005 then return false end
	end
	return true
end

-- Returns what it did: 'not on this client' | 'no Banzai profile' | 'unchanged' | 'BANZAI tone' | 'ElvUI colour back'
function Restore:ApplyElvUIPanels()
	local art = _G.BanzaiCompat
	local skins = art and art.Skins
	if not (skins and skins.Supported and skins.Supported()) then return 'not on this client' end
	local profile = BanzaiProfile()
	if not profile then return 'no Banzai profile' end
	local db = DB()
	local general = T.Ensure(profile, 'general')
	local on = CompatSetting('skinElvUI', false) == true
	local result
	if on then
		local want = skins.PanelColor()
		-- what to put back: the colour the profile holds whenever it is not the one BANZAI wrote last (the first
		-- time, and again after the profile was rebuilt by APPLY / repair) - never BANZAI's own tone
		local state = db.elvuiPanels
		if type(state) ~= 'table' then
			state = { previous = T.DeepCopy(general.backdropfadecolor) or false }
			db.elvuiPanels = state
		elseif not SameColor(general.backdropfadecolor, state.written) and not SameColor(general.backdropfadecolor, want) then
			state.previous = T.DeepCopy(general.backdropfadecolor) or false
		end
		state.written = T.DeepCopy(want)
		if SameColor(general.backdropfadecolor, want) then return 'unchanged' end
		general.backdropfadecolor = want
		result = 'BANZAI tone'
	else
		if type(db.elvuiPanels) ~= 'table' then return 'unchanged' end
		general.backdropfadecolor = T.DeepCopy(db.elvuiPanels.previous) or nil -- (none before: ElvUI's own default again)
		db.elvuiPanels = nil
		result = 'ElvUI colour back'
	end
	-- ElvUI reads its media from the profile and recolours the panels it registered (its own two calls; only on the Banzai profile)
	local E = Engine()
	if E and E.data and E.data.GetCurrentProfile and E.data:GetCurrentProfile() == T.PROFILE and not InCombatLockdown() then
		if type(E.UpdateMedia) == 'function' then pcall(E.UpdateMedia, E) end
		if type(E.UpdateFrameTemplates) == 'function' then pcall(E.UpdateFrameTemplates, E) end
	end
	return result
end

function Restore:SetWindowSkin(key, on)
	if not self.WINDOW_SKINS[key] then return false end
	CompatSet(key, on and true or false)
	if key == 'skinElvUI' then self:ApplyElvUIPanels() end
	return true
end

-- /banzai status and /banzai forever: the window skins and the Forever chat arrangement, as Banzai Art reports them
function Restore:SkinLines()
	local art = _G.BanzaiCompat
	local lines = {}
	local skins = art and art.Skins
	if skins and skins.Report then
		for _, line in ipairs(skins:Report()) do lines[#lines + 1] = 'window skin - ' .. line end
		if skins.lastError then lines[#lines + 1] = 'window skin error (last seen): ' .. tostring(skins.lastError) end
	end
	local chat = art and art.ChatLayout
	if chat and chat.StatusText then
		lines[#lines + 1] = 'chat windows: ' .. chat:StatusText()
		if chat.lastError then lines[#lines + 1] = 'chat layout error (last seen): ' .. tostring(chat.lastError) end
	end
	return lines
end

function Restore:ApplyDetailsInk()
	local parchment = CompatSetting('panelBackground', 'GLASS') == 'PARCHMENT'
	local details = _G.Details
	if not (details and details.GetProfile and details.GetCurrentProfileName and details:GetCurrentProfileName() == T.PROFILE) then return 'skipped (Details not on the Banzai profile)' end
	local profile = details:GetProfile(T.PROFILE)
	if profile then T.DetailsRowInk(profile, parchment) end
	local n = 0
	for i = 1, 2 do
		local window = details.GetInstance and details:GetInstance(i)
		if window and type(window.row_info) == 'table' then
			local c = parchment and T.DETAILS_STYLE.ink or T.DETAILS_STYLE.text
			window.row_info.fixed_text_color = { c[1], c[2], c[3], c[4] }
			if window.InstanceRefreshRows then pcall(window.InstanceRefreshRows, window) end
			n = n + 1
		end
	end
	return (parchment and 'off-white' or 'white') .. ' row text on ' .. n .. ' windows'
end

function Restore:SetTooltipTheme(theme)
	theme = (theme == 'ELVUI') and 'ELVUI' or 'BANZAI'
	CompatSet('tooltipTheme', theme)
	local profile, P = BanzaiProfile(), ns.Payloads
	if profile then T.ApplyTooltipFonts(profile, P and P.elvuiProfile, self:Fonts(), theme) end
	local E = Engine()
	local TT = E and E.GetModule and E:GetModule('Tooltip', true)
	if TT and TT.SetTooltipFonts and E.data and E.data:GetCurrentProfile() == T.PROFILE then pcall(TT.SetTooltipFonts, TT) end
	return theme
end

---------------------------------------------------------------------------
-- 1.3.0 BANZAI SPLIT and BANZAI COMPACT
---------------------------------------------------------------------------
-- a classic profile edit (the options above) while the profile carries the split
-- layer: the classic values first, the edit, then the whole layer again
function Restore:ClassicEdit(fn)
	local profile = BanzaiProfile()
	local reverted = profile and T.RevertFrameStyle(profile, DB().splitLayer)
	local a, b = fn()
	local E = Engine()
	if profile and E and E.mynameRealm and (reverted or Restore.LayerStyle() ~= 'CLASSIC') then
		self:CharacterLayer(E.mynameRealm, true)
	end
	return a, b
end

-- the frame style this session runs: CLASSIC, SPLIT, or - a Shotokan session - the Shotokan layout chosen (one
-- Shotokan layout to another follows at once: Restore:SetFrameStyle)
function Restore.SessionStyle()
	local art = _G.BanzaiCompat
	local split = art and art.Split
	if not (split and split.Session and split:Session()) then return 'CLASSIC' end
	if split.ShotokanPlayer and split:ShotokanPlayer() then
		local chosen = T.FrameStyle(CompatSetting('frameStyle', 'CLASSIC'))
		return T.IsShotokan(chosen) and chosen or 'SHOTOKAN'
	end
	return 'SPLIT'
end

-- BANZAI > UNIT FRAMES > FRAME STYLE: CLASSIC | SPLIT | SHOTOKAN | GHOST | SHOTOKANSPLIT, this character's choice;
-- the ElvUI side is its layer (written now), a reload builds the frames with it. 1.6.0-dev (part 3b): from one
-- Shotokan layout to another in a Shotokan session nothing needs a reload - the layer is written, ElvUI's movers place
-- the Player frame and its power bar again and the block follows (Restore:ShotokanMove). Returns the style and
-- whether it applied at once.
function Restore:SetFrameStyle(style)
	style = T.FrameStyle(style)
	local before = Restore.SessionStyle()
	CompatSet('frameStyle', style)
	local E = Engine()
	if BanzaiProfile() and E and E.mynameRealm then self:CharacterLayer(E.mynameRealm, true) end
	local live = T.IsShotokan(before) and T.IsShotokan(Restore.LayerStyle())
	if live then
		self:ShotokanMove()
	else
		Restore:AskReload()
	end
	return style, live
end

-- ElvUI's own Player frame after the Shotokan layer changed in a Shotokan session: ElvUI updates the frame from its
-- profile (UF:CreateAndUpdateUF - its size, its power bar) and places every mover again (E:SetMoversPositions) - out of
-- combat; in combat once when it ends
function Restore:ShotokanMove()
	if InCombatLockdown() then
		Restore.shotokanPending = true
		return 'combat'
	end
	Restore.shotokanPending = nil
	local E = Engine()
	if not E then return false end
	local UF = E.GetModule and E:GetModule('UnitFrames', true)
	if UF and UF.CreateAndUpdateUF then pcall(UF.CreateAndUpdateUF, UF, 'player') end
	if E.SetMoversPositions then pcall(E.SetMoversPositions, E) end
	local art = _G.BanzaiCompat
	if art and art.Shotokan and art.Shotokan.Refresh then pcall(art.Shotokan.Refresh, art.Shotokan) end
	return true
end

-- a Banzai Art choice the Shotokan layer is written from (the class resource bar's scale: the room's size and the
-- block's place): the layer again when it changed, and in a Shotokan session ElvUI's Player frame follows at once
function Restore:ShotokanFollow()
	if not T.IsShotokan(Restore.LayerStyle()) then return false end
	local E = Engine()
	if not (BanzaiProfile() and E and E.mynameRealm) then return false end
	if not self:CharacterLayer(E.mynameRealm) then return false end -- (the same layer: nothing to follow)
	if not T.IsShotokan(Restore.SessionStyle()) then return 'reload' end
	return self:ShotokanMove()
end

-- a BANZAI SPLIT choice: positions move the frames at once (ElvUI's movers, out of
-- combat), sizes with a reload; stored for later while BANZAI CLASSIC is the style
Restore.SPLIT_LIVE = { splitPlayerX = true, splitPlayerY = true, splitTargetX = true, splitTargetY = true }
Restore.SPLIT_RELOAD = { splitScale = true, splitHubScale = true, splitParty = true, splitThickness = true, splitCastBar = true } -- 1.3.3: + the cast bar (the class bar's place)
Restore.SPLIT_ART = { splitHpText = true, splitPowerText = true, splitTargetPlate = true, splitCastName = true, splitCastTimer = true } -- Banzai Art's alone, at once (1.3.3: + the cast bar's texts)
function Restore:SetSplit(key, value)
	if not (Restore.SPLIT_LIVE[key] or Restore.SPLIT_RELOAD[key] or Restore.SPLIT_ART[key]) then return nil end -- 1.3.1: splitThickness is a reload key
	CompatSet(key, value)
	local value2 = CompatSetting(key, value) -- as Banzai Art keeps it (in range)
	if Restore.LayerStyle() == 'CLASSIC' or not (Restore.SPLIT_LIVE[key] or Restore.SPLIT_RELOAD[key]) then return value2 end -- (1.6.0-dev part 3b: the Shotokan layouts too)
	local E = Engine()
	if BanzaiProfile() and E and E.mynameRealm then self:CharacterLayer(E.mynameRealm, true) end
	if Restore.SPLIT_LIVE[key] then
		if E and E.SetMoversPositions and not InCombatLockdown() then pcall(E.SetMoversPositions, E) end
	else
		Restore:AskReload()
	end
	return value2
end

function Restore:ResetSplitPositions()
	for _, key in ipairs({ 'splitPlayerX', 'splitPlayerY', 'splitTargetX', 'splitTargetY' }) do CompatSet(key, T.SPLIT.defaults[key]) end
	return self:SetSplit('splitPlayerX', T.SPLIT.defaults.splitPlayerX)
end

-- the Details icon set BANZAI COMPACT uses: Darren's original sheet when the build
-- made one, else Jiberish Icons' Fabled class set (referenced in place), else
-- Banzai's own class-colour discs
function Restore:DetailsIconFile()
	local art = _G.BanzaiCompat
	if art and art.IdentityDetailsSheet and art:IdentityDetailsSheet() then return T.DETAILS_ICONS.banzai end
	if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded('JiberishIcons') then return T.DETAILS_ICONS.fabled end
	return T.DETAILS_ICONS.discs
end

-- BANZAI > LAYOUT > DETAILS > METER STYLE: the rows of the Banzai Details profile
-- and of the two live windows (Details' own settings and SetBarSettings, which
-- re-anchors and refreshes its rows); out of combat (after it otherwise)
function Restore:ApplyDetailsStyle()
	local style = self:DetailsStyleHere()
	local details = _G.Details
	if not (details and details.GetProfile and details.GetCurrentProfileName and details:GetCurrentProfileName() == T.PROFILE) then return 'skipped (Details not on the Banzai profile)' end
	if InCombatLockdown() then
		self.detailsStylePending = true
		return 'waiting (combat)'
	end
	self.detailsStylePending = nil
	local icon = self:DetailsIconFile()
	local face = self:CompactNameFace() -- 1.3.1
	local P = ns.Payloads
	local historical = P and type(P.detailsProfile) == 'table' and type(P.detailsProfile.instances) == 'table' and P.detailsProfile.instances or {}
	local profile = details:GetProfile(T.PROFILE)
	local windows = profile and type(profile.instances) == 'table' and profile.instances or {}
	-- 1.6.0-dev (part 3c) BANZAI Weave: what each window's rows were before it is kept once (the live window's, else the
	-- profile's) and given back when another style is chosen, the chosen style's own rows then laid over them
	local db = DB()
	local weave = self:DetailsWeaveLook()
	if style == 'WEAVE' then
		db.detailsRowsKept = type(db.detailsRowsKept) == 'table' and db.detailsRowsKept or {}
		for index = 1, math.max(2, #windows) do
			local live = details.GetInstance and details:GetInstance(index)
			local holder = (type(live) == 'table' and type(live.row_info) == 'table' and live) or (type(windows[index]) == 'table' and type(windows[index].row_info) == 'table' and windows[index]) or nil
			if holder and db.detailsRowsKept[index] == nil then
				local scale = (type(holder.window_scale) == 'number' and holder.window_scale > 0) and holder.window_scale or 1
				-- (rows that already are BANZAI Weave's - a style kept from before - are not what to give back)
				if not T.DetailsWeaveHolds(holder.row_info, weave.height / scale, 1 / scale) then db.detailsRowsKept[index] = T.DetailsRowKeep(holder.row_info) end
			end
		end
	end
	local kept = type(db.detailsRowsKept) == 'table' and db.detailsRowsKept or nil
	local function restyle(row, index, window)
		if style == 'WEAVE' then
			local scale = (type(window.window_scale) == 'number' and window.window_scale > 0) and window.window_scale or 1
			return T.DetailsWeaveRow(row, weave.height / scale, 1 / scale, weave.ink)
		end
		if kept and kept[index] then T.DetailsRowGiveBack(row, kept[index]) end
		if style == 'COMPACT' then return T.DetailsCompactRow(row, icon, face) end
		return T.DetailsCurrentRow(row, historical[index] and historical[index].row_info)
	end
	for index, window in pairs(windows) do
		if type(window) == 'table' and type(window.row_info) == 'table' then restyle(window.row_info, index, window) end
	end
	local n = 0
	for i = 1, 2 do
		local window = details.GetInstance and details:GetInstance(i)
		if window and type(window.row_info) == 'table' then
			local row = restyle(window.row_info, i, window)
			local full = style == 'WEAVE' or (kept and kept[i]) -- the bar's own texture and colours changed too
			if window.SetBarSettings then
				if full then
					local class = (type(row.texture_class_colors) == 'boolean') and row.texture_class_colors or nil
					local backClass = (type(row.texture_background_class_color) == 'boolean') and row.texture_background_class_color or nil
					pcall(window.SetBarSettings, window, row.height, row.texture, class, nil, row.texture_background, backClass, nil, row.alpha, row.no_icon and '' or row.icon_file, row.start_after_icon, type(row.space) == 'table' and row.space.between or nil, nil, row.icon_size_offset)
					-- the specialisation icons are a switch of Details' own (it starts or stops its spec tracking)
					if window.SetBarSpecIconSettings and type(row.use_spec_icons) == 'boolean' and not row.no_icon then
						pcall(window.SetBarSpecIconSettings, window, row.use_spec_icons, row.spec_file, true)
					end
				else
					pcall(window.SetBarSettings, window, row.height, nil, nil, nil, nil, nil, nil, nil, row.no_icon and '' or row.icon_file, row.start_after_icon, row.space.between, nil, row.icon_size_offset)
				end
			elseif window.InstanceRefreshRows then
				pcall(window.InstanceRefreshRows, window)
			end
			n = n + 1
		end
	end
	if style ~= 'WEAVE' then db.detailsRowsKept = nil end
	db.detailsStyleApplied = style
	db.detailsFaceApplied = face or false
	-- Banzai Art's part of the style on the live windows (Meter.lua: the strands, the neutral rows, the skin's art)
	local art = _G.BanzaiCompat
	if art and art.Meter and art.Meter.Look then pcall(art.Meter.Look) end
	return style .. ' meter rows on ' .. n .. ' windows'
end

-- 1.6.0-dev (part 3c) the meter style written on this client: the chosen one (1.6.0 part 3e: BANZAI Weave on WoW Forever
-- too - Details' own row settings are the same there)
function Restore:DetailsStyleHere()
	return T.DetailsStyle(CompatSetting('detailsStyle', 'CURRENT'))
end

-- 1.6.0-dev (part 3c) what BANZAI Weave's rows are laid for: the windows' height (UI units, Banzai Art's frame or
-- T.DETAILS_LAYOUT) and the row text colour for the panel background
function Restore:DetailsWeaveLook()
	local L = (_G.BanzaiCompat and _G.BanzaiCompat.DETAILS) or T.DETAILS_LAYOUT
	local parchment = CompatSetting('panelBackground', 'GLASS') == 'PARCHMENT'
	return { height = (type(L) == 'table' and type(L.height) == 'number') and L.height or T.DETAILS_LAYOUT.height, ink = parchment and T.DETAILS_STYLE.ink or T.DETAILS_STYLE.text }
end

-- are the live windows' rows still BANZAI Weave's (a Details skin or profile change writes its own)?
function Restore:DetailsWeaveHeld()
	local details = _G.Details
	local look = self:DetailsWeaveLook()
	for i = 1, 2 do
		local window = details and details.GetInstance and details:GetInstance(i)
		if window and type(window.row_info) == 'table' then
			local scale = (type(window.window_scale) == 'number' and window.window_scale > 0) and window.window_scale or 1
			if not T.DetailsWeaveHolds(window.row_info, look.height / scale, 1 / scale) then return false end
		end
	end
	return true
end

-- The COMPACT names follow the selected BANZAI display face.
function Restore:CompactNameFace()
	local art = _G.BanzaiCompat
	local theme = art and art.Theme
	if not (theme and theme.DisplayFont) then return nil end
	return theme:DisplayFont()
end

-- The display-font selection refreshes tracked Banzai text and COMPACT Details names at once.
function Restore:SetDisplayFace(face)
	local art = _G.BanzaiCompat
	local theme = art and art.Theme
	if not (theme and theme.DISPLAY_FACE_SET and theme.DISPLAY_FACE_SET[face]) then face = 'BANZAI_DEFAULT' end
	CompatSet('displayFace', face)
	if theme.RefreshDisplayFonts then theme:RefreshDisplayFonts() end
	local preview = art and art.Preview
	if preview and preview.RefreshFontBakeoff then preview:RefreshFontBakeoff() end
	if T.DetailsStyle(CompatSetting('detailsStyle', 'CURRENT')) == 'COMPACT' then self:ApplyDetailsStyle() end
	return face
end

-- 1.3.2 BANZAI > UNIT FRAMES > IDENTITY ART: which class art the identity circles show, at once
-- (Banzai Art repaints its hubs and circles)
Restore.IDENTITY_ARTS = { AUTO = true, BANZAI = true, FABLED = true, CLASS = true }
function Restore:SetIdentityArt(mode)
	mode = self.IDENTITY_ARTS[mode] and mode or 'AUTO'
	CompatSet('identityArt', mode)
	return mode
end

function Restore:SetDetailsStyle(style)
	style = T.DetailsStyle(style)
	CompatSet('detailsStyle', style)
	return self:ApplyDetailsStyle()
end

-- 1.5.3 /banzai header: Banzai Art's own read-only report of the header labels (Header.lua)
function Restore:HeaderReport()
	local lines = { format('%s %s (%s) header labels - read only, nothing is changed.', NAME, VERSION, CHANNEL) }
	local art = _G.BanzaiCompat
	local header = art and art.Header
	if not (header and header.Report) then
		lines[#lines + 1] = 'Banzai Art is not loaded.'
		return lines
	end
	local ok, report = pcall(header.Report, header)
	if not ok then
		lines[#lines + 1] = 'the report failed: ' .. tostring(report)
		return lines
	end
	for _, line in ipairs(report) do lines[#lines + 1] = line end
	return lines
end

-- 1.6.0-dev (part 3a) /banzai resource ...: the class resource bar, Banzai Art's (Resource.lua) - the same choices
-- as BANZAI > CLASS RESOURCE. Returns the lines to print.
function Restore:ResourceCommand(rest)
	local art = _G.BanzaiCompat
	local resource = art and art.Resource
	if not (resource and resource.Command) then return { 'Banzai Art is not loaded: no class resource bar.' } end
	local ok, lines = pcall(resource.Command, rest)
	if not ok then return { 'the class resource bar: ' .. tostring(lines) } end
	self:ShotokanFollow() -- 1.6.0-dev (part 3b): the scale sizes a Shotokan Player frame (its layer again when it changed)
	return lines
end

-- 1.6.0-dev (part 3a) /banzai frame split | classic | health | fill | art: the frame style (BANZAI > UNIT FRAMES >
-- FRAME STYLE, a reload builds it) and the Player's bars (BANZAI > APPEARANCE > PLAYER BARS, Banzai Art's PlayerBars.lua)
-- 1.6.0-dev (part 3b) + shotokan | ghost | shotokansplit (the Shotokan Player layouts) and opacity <5-40> | castbar
-- above|below | emblem gap|touch (Banzai Art's Shotokan.lua)
Restore.FRAME_WORDS = { split = 'SPLIT', classic = 'CLASSIC', shotokan = 'SHOTOKAN', ghost = 'GHOST', shotokansplit = 'SHOTOKANSPLIT' }
Restore.SHOTOKAN_WORDS = { opacity = true, castbar = true, emblem = true }
function Restore:FrameCommand(rest)
	local sub = string.match(string.lower(rest or ''), '^(%S*)')
	local style = Restore.FRAME_WORDS[sub]
	local art = _G.BanzaiCompat
	if style then
		local live
		style, live = self:SetFrameStyle(style)
		return { 'frame style: ' .. T.FRAME_STYLE_LABELS[style] .. (live and ' (applied now)' or ' (a reload builds it)') }
	end
	if Restore.SHOTOKAN_WORDS[sub] then
		local shotokan = art and art.Shotokan
		if not (shotokan and shotokan.Command) then return { 'Banzai Art is not loaded: no Shotokan layouts.' } end
		local ok, lines = pcall(shotokan.Command, rest)
		if not ok then return { 'the Shotokan layouts: ' .. tostring(lines) } end
		if lines then return lines end
		return { (art.PlayerBars and art.PlayerBars.HELP) or '/banzai frame opacity <5-40> | castbar above|below | emblem gap|touch' }
	end
	local bars = art and art.PlayerBars
	if not (bars and bars.Command) then return { 'Banzai Art is not loaded: no Player bars.' } end
	local ok, lines = pcall(bars.Command, rest)
	if not ok then return { 'the Player bars: ' .. tostring(lines) } end
	return lines
end

-- 1.6.0-dev (part 3c) APPLY BANZAI: the game's enemy nameplates on (Banzai Art's Target.EnsureEnemyPlates: out of combat,
-- only with "Turn enemy nameplates on with Apply BANZAI"). Returns the line to print, or nil (on already, or nothing said).
Restore.PLATE_LINES = { TURNED_ON = true, KEPT = true, REFUSED = true, COMBAT = true }
function Restore:EnsureEnemyPlates()
	local art = _G.BanzaiCompat
	local target = art and art.Target
	if not (target and target.EnsureEnemyPlates) then return nil end
	local ok, state = pcall(target.EnsureEnemyPlates)
	if ok and Restore.PLATE_LINES[state] then return target.PLATE_STATES[state] end
	return nil
end

-- 1.6.0-dev (part 3c) the nameplates' health bar height into the BANZAI ElvUI profile at once: this character's layer
-- again, then ElvUI's nameplates laid out again (out of combat; after it otherwise). Returns what was done.
function Restore:ApplyPlateHeight()
	local E = Engine()
	if not (BanzaiProfile() and E and E.mynameRealm) then return 'kept (no BANZAI ElvUI profile yet: Apply BANZAI writes it)' end
	self:CharacterLayer(E.mynameRealm, true)
	if E.data and E.data.GetCurrentProfile and E.data:GetCurrentProfile() ~= T.PROFILE then return 'written into the BANZAI profile (not the active one)' end
	if InCombatLockdown() then
		self.plateHeightPending = true
		return 'written - ElvUI\'s nameplates follow when combat ends'
	end
	self.plateHeightPending = nil
	local NP = E.GetModule and E:GetModule('NamePlates', true)
	if NP and NP.ConfigureAll then
		pcall(NP.ConfigureAll, NP)
		return 'applied now'
	end
	return 'written - ElvUI\'s nameplates follow at the next reload'
end

-- 1.6.0-dev (part 3c) /banzai target ...: the target visibility, Banzai Art's (Target.lua) - the same choices as BANZAI >
-- APPEARANCE > TARGET VISIBILITY. Returns the lines to print.
function Restore:TargetCommand(rest)
	local art = _G.BanzaiCompat
	local target = art and art.Target
	if not (target and target.Command) then return { 'Banzai Art is not loaded: no target visibility.' } end
	local ok, lines, chosen = pcall(target.Command, rest)
	if not ok then return { 'the target visibility: ' .. tostring(lines) } end
	if chosen == 'plateHeight' then lines[#lines + 1] = 'nameplate height: ' .. self:ApplyPlateHeight() end
	return lines
end

-- 1.6.0-dev (part 3c) a TARGET VISIBILITY choice from the options page (one implementation with the command)
function Restore:SetTargetOption(key, value)
	local art = _G.BanzaiCompat
	local target = art and art.Target
	if not (target and target.Choose) then return nil end
	local _, kept = target.Choose(key, value)
	if key == 'plateHeight' then self:ApplyPlateHeight() end
	return kept
end

-- 1.6.0-dev (part 3c) /banzai meter ...: the meters (Banzai Art's Meter.lua). Returns the lines to print.
function Restore:MeterCommand(rest)
	local art = _G.BanzaiCompat
	local meter = art and art.Meter
	if not (meter and meter.Command) then return { 'Banzai Art is not loaded: no meter reset.' } end
	local ok, lines = pcall(meter.Command, rest)
	if not ok then return { 'the meters: ' .. tostring(lines) } end
	return lines
end

-- 1.6.0-dev (part 3a) the class resource bar and the Player's bars in /banzai status
-- 1.6.0 (part 3e): BanzaiSland, bundled with BANZAI UI as its own folder (from the BanzaiSland 1.1.0 release tree, byte
-- for byte). Its running copy answers through BanzaiSlandAPI: the addon version (addonVersion / GetAddonVersion - its
-- .version is the extension API's number and is not read here), IsAddonVersionAtLeast, and whether its integrated BANZAI
-- SLAND wordmark hosts the BANZAI launcher (HostsBanzaiLauncher; Banzai Art's wordmark steps aside then). One line.
Restore.BANZAISLAND_BUNDLED = '1.1.0'
function Restore:BanzaiSlandLine()
	local api = _G.BanzaiSlandAPI
	if type(api) ~= 'table' then
		return 'BanzaiSland: not loaded - it comes with BANZAI UI as the BanzaiSland folder (enable it in the AddOns list); BANZAI\'s own wordmark opens these settings meanwhile'
	end
	local version
	if type(api.GetAddonVersion) == 'function' then
		local ok, v = pcall(api.GetAddonVersion)
		if ok and type(v) == 'string' then version = v end
	end
	if not version and type(api.addonVersion) == 'string' then version = api.addonVersion end
	local current = true
	if type(api.IsAddonVersionAtLeast) == 'function' then
		local ok, yes = pcall(api.IsAddonVersionAtLeast, Restore.BANZAISLAND_BUNDLED)
		current = not ok or yes ~= false
	elseif not version then
		current = false -- (a BanzaiSland older than 1.1.0 names no addon version)
	end
	local art = _G.BanzaiCompat
	local hosted = false
	if art and art.LauncherHosted then
		hosted = art:LauncherHosted() and true or false -- Banzai Art's own answer (the push and the pull side)
	elseif type(api.HostsBanzaiLauncher) == 'function' then
		local ok, yes = pcall(api.HostsBanzaiLauncher)
		hosted = ok and yes == true
	end
	return 'BanzaiSland ' .. tostring(version or 'older than 1.1.0') .. ': loaded'
		.. (current and '' or (' - older than the ' .. Restore.BANZAISLAND_BUNDLED .. ' BANZAI UI brings (another copy of BanzaiSland replaced it: update or remove that one)'))
		.. (hosted and '; it hosts the BANZAI launcher (its BANZAI half opens these settings)' or '; its wordmark is not shown: BANZAI\'s own wordmark stays')
end

-- 1.6.0 (part 3e): the 1.6.0 features and whether they run on this client - the same answer on Retail and on WoW
-- Forever (/banzai forever, /banzai status). Each is asked of its own module; a module that is not loaded says so.
function Restore:FeatureLines()
	local art = _G.BanzaiCompat
	local forever = Flavor and Flavor.IsForever() or false
	local function Has(name) return art and art[name] and true or false end
	local lines = { '1.6.0 features on ' .. (forever and 'WoW Forever' or 'Retail') .. ':' }
	local resource = Has('Resource') and art.Resource
	if resource then
		local ok, state = pcall(resource.State)
		local mapped = ok and type(state) == 'table' and state.rule and state.rule.treatment ~= 'NORMAL'
		local line = forever and resource.ForeverLine and resource.ForeverLine() or nil
		lines[#lines + 1] = '  class resource bar: ' .. ((ok and type(state) == 'table' and state.mode == 'CUSTOM') and 'ON' or (mapped and 'ON for this class (not drawn now: ' .. tostring(state.why) .. ')' or 'OFF for this character'))
			.. (forever and (' - by class and talent tree; ' .. tostring(line)) or ' - by specialisation (all 40)')
	else
		lines[#lines + 1] = '  class resource bar: Banzai Art is not loaded'
	end
	lines[#lines + 1] = '  player bars (health colour, fill, frame art): ' .. (Has('PlayerBars') and 'ON' or 'Banzai Art is not loaded')
	lines[#lines + 1] = '  Shotokan / Shotokan Ghost / Shotokan Split: ' .. (Has('Shotokan') and ('ON' .. (forever and ' (the class frames where the resource bar has art for the class and tree, else the plain frame)' or '')) or 'Banzai Art is not loaded')
	lines[#lines + 1] = '  target visibility (rings, plate size, fading, plate height, arena rings): ' .. (Has('Target') and 'ON' or 'Banzai Art is not loaded')
	lines[#lines + 1] = '  meters (BANZAI Weave, reset on a new instance / arena round, extra windows): ' .. (Has('Meter') and ('ON' .. ((_G.Details == nil) and ' (Details is not installed: nothing to do)' or '')) or 'Banzai Art is not loaded')
	local setup = ns.Setup
	lines[#lines + 1] = '  automatic setup once per character: ' .. (setup and (setup.Auto() and 'ON' or 'OFF (/banzai autoapply on)') or '?')
		.. (forever and ' - only when every required component is ready (/banzai forever, above)' or '')
	lines[#lines + 1] = '  ' .. self:BanzaiSlandLine()
	if forever then lines[#lines + 1] = '  Retail-only and left out here: the 1.5.3 filled CHAT / DETAILS layout and the chat tabs on the CHAT header' end
	return lines
end

function Restore:ResourceLines()
	local art = _G.BanzaiCompat
	local out = {}
	for _, name in ipairs({ 'Resource', 'PlayerBars', 'Shotokan', 'Target', 'Meter' }) do -- (1.6.0-dev part 3b: + the Shotokan block; part 3c: + the target visibility and the meters; by name - one missing never hides the rest)
		local module = art and art[name]
		if module and module.Lines then
			local ok, lines = pcall(module.Lines)
			if ok and type(lines) == 'table' then
				for _, line in ipairs(lines) do out[#out + 1] = line end
			end
		end
	end
	return out
end

local detailsEvents = CreateFrame('Frame')
detailsEvents:RegisterEvent('PLAYER_REGEN_ENABLED')
detailsEvents:SetScript('OnEvent', function()
	if Restore.detailsStylePending then Restore:ApplyDetailsStyle() end
	if Restore.shotokanPending then Restore:ShotokanMove() end -- 1.6.0-dev (part 3b): ElvUI's Player frame waited for combat to end
	if Restore.plateHeightPending then Restore:ApplyPlateHeight() end -- 1.6.0-dev (part 3c): ElvUI's nameplates waited for combat to end
	if Restore.detailsGeometryPending then -- 1.3.6: the gutter's window places waited for combat to end
		Restore.detailsGeometryPending = nil
		Restore:LayoutDetails(true)
	end
end)

---------------------------------------------------------------------------
-- Popup, slash, lifecycle
---------------------------------------------------------------------------
StaticPopupDialogs.BANZAI_RELOAD = {
	text = 'BANZAI ' .. VERSION .. '\n\nReload the UI to finish.',
	button1 = 'Reload now',
	button2 = 'Later',
	OnAccept = function() ReloadUI() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}
-- 1.6.0-dev (part 3d): the automatic setup's one question (Setup.lua words it)
StaticPopupDialogs.BANZAI_SETUP = {
	text = '%s',
	button1 = 'Reload now',
	button2 = 'Later',
	OnAccept = function() ReloadUI() end,
	OnCancel = function() Print('BANZAI is applied on this character: type /reload when you are ready, so ElvUI builds its frames from the BANZAI profile.') end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

-- 1.6.0-dev (part 3d) THE RELOAD QUESTION, ONE GATE (the EllesmereUI edition 1.1.2's Commands.OfferReload, its kill
-- switch): every BANZAI reload question passes here. While the automatic setup runs (Setup.Run) the setup's own
-- question is asked instead of the plain one; with /banzai reloadprompt off one chat line replaces either.
-- Returns true when a question was shown.
function Restore:ReloadPrompt() return DB().reloadPrompt ~= false end
function Restore:AskReload()
	local setup = ns.Setup
	local text = (self.setupRun and setup and setup.Question) and setup.Question(self.setupRun) or nil
	if not self:ReloadPrompt() then
		Print((text and 'BANZAI is set up on this character.' or 'A reload finishes this.') .. ' Type /reload (the reload question is off: /banzai reloadprompt on).')
		return false
	end
	if text then
		StaticPopup_Show('BANZAI_SETUP', text)
	else
		StaticPopup_Show('BANZAI_RELOAD')
	end
	return true
end

-- /banzai reloadprompt on | off. Returns the lines to print.
function Restore:ReloadPromptCommand(rest)
	local arg = string.lower(string.match(rest or '', '^%s*(%S*)') or '')
	if arg == 'on' or arg == 'off' then DB().reloadPrompt = (arg == 'on') end
	return { 'reload question: ' .. (self:ReloadPrompt() and 'ON - BANZAI asks "Reload now / Later" after a change that needs a reload' or 'OFF - one chat line instead of the question')
		.. '. /banzai reloadprompt on | off' }
end

SLASH_BANZAI1 = '/banzai'
SLASH_BANZAI2 = '/bushido'
SlashCmdList.BANZAI = function(input)
	local command, argument = string.match(input or '', '^%s*(%S*)%s*(%S*)')
	local rest = string.match(input or '', '^%s*%S*%s*(.-)%s*$') or '' -- 1.6.0-dev: everything after the command
	command = string.lower(command or '')
	-- 1.6.0-dev (part 3d): beside a refused addon /banzai says why; status still reports and restore still puts this
	-- character's own setup back (the way out), nothing else runs
	local refused = Restore:Refused()
	if refused and command ~= 'restore' then
		Print(ns.Conflicts.Line(refused))
		if command == 'status' then
			for _, line in ipairs(ns.Setup and ns.Setup.Lines() or {}) do Print(line) end
		end
		return
	end
	if command == 'autoapply' then
		-- 1.6.0-dev (part 3d): the automatic setup, once on every character (Setup.lua)
		for _, line in ipairs(ns.Setup and ns.Setup.AutoCommand(rest) or { 'the automatic setup is not loaded' }) do Print(line) end
	elseif command == 'reloadprompt' then
		-- 1.6.0-dev (part 3d): the reload question's kill switch
		for _, line in ipairs(Restore:ReloadPromptCommand(rest)) do Print(line) end
	elseif command == 'resource' then
		-- 1.6.0-dev: the class resource bar (the same choices as BANZAI > CLASS RESOURCE)
		for _, line in ipairs(Restore:ResourceCommand(rest)) do Print(line) end
	elseif command == 'frame' then
		-- 1.6.0-dev: the frame style and the Player's bars (BANZAI > APPEARANCE > PLAYER BARS)
		for _, line in ipairs(Restore:FrameCommand(rest)) do Print(line) end
	elseif command == 'target' then
		-- 1.6.0-dev (part 3c): the target visibility (the same choices as BANZAI > APPEARANCE > TARGET VISIBILITY)
		for _, line in ipairs(Restore:TargetCommand(rest)) do Print(line) end
	elseif command == 'meter' then
		-- 1.6.0-dev (part 3c): the meters' reset and Details windows 3 and up (BANZAI > LAYOUT > DETAILS)
		for _, line in ipairs(Restore:MeterCommand(rest)) do Print(line) end
	elseif command == 'apply' then
		Restore:ApplyHere('manual')
	elseif command == 'restore' then
		Restore:Revert()
	elseif command == 'theme' then
		Restore:SetTheme(argument)
	elseif command == 'role' then
		local roles = ns.Roles
		if roles and roles.SetOverride then
			local ok, message = roles:SetOverride(argument)
			Print(message)
		else
			Print('Role override is unavailable.')
		end
	elseif command == 'editmode' then
		Restore:ImportEditMode()
	elseif command == 'bars' or command == 'bartexture' then
		-- 1.5.1-dev1: /banzai bars smooth | weave (the same choice as BANZAI > APPEARANCE > BAR TEXTURE)
		if argument ~= '' and not Restore:SetBarTexture(argument) then Print('bar texture: smooth or weave') end
		Print('bar texture: ' .. Restore:BarTextureText())
	elseif command == 'arena' then
		-- 1.5.2: who owns each arena enemy frame system (read only)
		for _, line in ipairs(Restore:ArenaReport()) do Print(line) end
	elseif command == 'frames' then
		-- 1.5.2: the bar texture on every kind of unit frame BANZAI dresses (read only)
		for _, line in ipairs(Restore:FrameReport()) do Print(line) end
	elseif command == 'header' then
		-- 1.5.3: the CHAT / DAMAGE / HEALING titles' fonts, their labels' fonts, sizes and opacities, the content gutters (read only)
		for _, line in ipairs(Restore:HeaderReport()) do Print(line) end
	elseif command == 'status' then
		Restore:Status()
		Print('commands: /banzai (options) | status | forever | arena | frames | header | apply | restore | autoapply on|off | reloadprompt on|off | theme vibrant|class | bars smooth|weave | role auto|dps|healer | editmode | resource ... | frame ... | target ... | meter ...')
	elseif command == 'forever' or command == 'preflight' or command == 'client' then
		-- 1.5.0-dev1: the client, the prerequisites as Banzai really uses them, and what the client adapter did
		for _, line in ipairs(Restore:ClientReport()) do Print(line) end
	else
		Print(NAME .. ' ' .. VERSION .. ' (' .. CHANNEL .. ', ' .. (Flavor and Flavor.ClientText() or 'Retail') .. ') - settings: ElvUI options > BANZAI. /banzai status for details.')
		Restore:OpenOptions()
	end
end

-- 1.6.0-dev (part 3d): beside a refused addon one line, at login, says why (and each warning its own line)
function Restore:ConflictNotice()
	local conflicts = ns.Conflicts
	if not conflicts then return nil end
	local result = conflicts.Result()
	for _, hit in ipairs(result.refused) do Print(conflicts.Line(hit)) end
	for _, hit in ipairs(result.warned) do Print(conflicts.WarnLine(hit)) end
	return result.refused[1]
end

-- first login: BANZAI sets itself up once (Setup.lua); a character on an older build: Banzai layer
function Restore:OnLogin()
	local E = Engine()
	if not (E and E.Initialized) then return end
	if self:ConflictNotice() then return 'REFUSED' end -- 1.6.0-dev (part 3d): nothing else runs
	local key = E.mynameRealm
	local record = DB().characters[key]
	local result
	-- 1.0.1: what is left of the 0.9.0 arena-system choice goes (sArena is not Banzai's business any more)
	if record then
		record.arenaSystem = nil
		if record.previous then record.previous.arenaAddonState = nil end
	end
	-- 1.6.0-dev (part 3d): the automatic setup - a new character applies BANZAI once, one that left the BANZAI profile
	-- returns to it (NEW / AWAY: applied now, or after combat); a restored one stays off. Its apply writes the layer
	-- and the version, so the upgrade steps below are not needed after it.
	local setup = ns.Setup and ns.Setup.Login() or nil
	if setup == 'NEW' or setup == 'AWAY' then
		result = ns.Setup.ran or 'WAIT'
	elseif record and record.applied and (record.layer or 0) < T.LAYER then
		result = self:Upgrade()
	elseif record and record.applied and record.applied.version ~= VERSION then
		-- a build without new layer keys: the version only (no reload needed)
		record.applied.version = VERSION
		record.applied.upgraded = date('%Y-%m-%d %H:%M:%S')
		if CHANNEL == 'release' then
			-- 1.5.3: what is new is named once, on the client that has it (WoW Forever keeps its 1.5.2 chat and Details layout)
			-- 1.6.0: the features from the EllesmereUI edition, on both clients (WoW Forever: the resource bar by talent tree)
			local new = ': class resource bars, the Shotokan player layouts, target visibility, BANZAI Weave meters with the meter reset, the automatic setup once per character and BanzaiSland included'
				.. ((Flavor and Flavor.IsForever()) and ' (on WoW Forever the resource bar follows your class and talent tree)' or '')
			Print(format('updated to %s %s (%s)%s. /banzai forever shows the client report.', NAME, VERSION, Flavor and Flavor.ClientText() or 'Retail', new))
		else
			Print(format('updated to %s %s (%s, %s). /banzai forever shows the client report.', NAME, VERSION, CHANNEL, Flavor and Flavor.ClientText() or 'Retail')) -- 1.5.0-dev1
		end
		if self.ApplyDetailsInk then self:ApplyDetailsInk() end -- 1.1.1: a character on parchment gets the readable text at once
		-- 1.3.6: the two windows placed again around the centre gutter (geometry only), on Banzai's Details profile only
		local details = _G.Details
		if details and details.GetCurrentProfileName and details:GetCurrentProfileName() == T.PROFILE then
			self:LayoutDetailsSoon(true)
			-- 1.5.3: and the rows start where the filled window's top is (Details' own row settings, the profile and the two windows)
			if T.Filled() then self:ApplyDetailsStyle() end
		end
		result = true
	end
	-- 1.3.0: the shared Details profile shows this character's meter style (only when it differs from what was applied last)
	local style = self:DetailsStyleHere()
	if record and record.applied and (style ~= T.DetailsStyle(DB().detailsStyleApplied) or (style == 'COMPACT' and (self:CompactNameFace() or false) ~= DB().detailsFaceApplied)
		or (style == 'WEAVE' and not self:DetailsWeaveHeld())) then self:ApplyDetailsStyle() end -- 1.3.1: or the COMPACT names' font; 1.6.0-dev part 3c: or Weave rows Details wrote over
	self:TrackerOwnership('login')
	-- 1.5.2: one arena enemy system - the login check: the notice and the reload question for what was switched while loading
	pcall(self.ArenaProvider, self, 'login')
	-- 1.5.0-dev3: the shared profile shows this character's ELVUI PANELS choice (written only when it differs)
	if record and record.applied and UsesBanzaiProfile(key) then pcall(self.ApplyElvUIPanels, self) end
	return result
end

local frame = CreateFrame('Frame')
frame:RegisterEvent('ADDON_LOADED')
frame:RegisterEvent('PLAYER_ENTERING_WORLD')
frame:SetScript('OnEvent', function(self, event, arg1, arg2)
	if event == 'ADDON_LOADED' then
		if arg1 ~= addonName then return end
		self:UnregisterEvent('ADDON_LOADED')
		Restore:OnAddonLoaded()
		return
	end
	if not (arg1 or arg2) then return end -- isInitialLogin / isReload
	self:UnregisterEvent('PLAYER_ENTERING_WORLD')
	C_Timer.After(3, function() Restore:OnLogin() end)
end)

-- 1.0.2 / 1.0.3: Blizzard's objective tracker checked one frame after each
-- event that puts it back on screen (read from the game's and Eltruism's code;
-- one frame later so the order of the handlers of one event never matters):
--   PLAYER_ENTERING_WORLD              Eltruism re-anchors it (BreakFromFrameManager:
--                                     SetParent UIParent) in a handler registered
--                                     at ElvUI's init, after Banzai's - 1.0.2 lost here
--   FIRST_FRAME_RENDERED, ACTIVE_TALENT_GROUP_CHANGED  Eltruism re-anchors it (not
--                                     listened to before)
--   EDIT_MODE_LAYOUTS_UPDATED          Edit Mode applies the layout (SetParent to
--                                     its managed container or UIParent), then
--                                     Eltruism re-anchors it
--   PLAYER_SPECIALIZATION_CHANGED      Edit Mode applies the layout again
--   EditMode.Exit (EventRegistry)      Edit Mode reverts unsaved changes (same)
--   ADDON_LOADED Blizzard_ObjectiveTracker  the tracker built late
--   PLAYER_REGEN_ENABLED               only when a change waited for combat to end
-- 1.3.1: and whenever anything puts the tracker back on screen while the Banzai
-- tracker shows (Restore:WatchTracker's sentinel, made by the first of these checks)
local trackerEvents = CreateFrame('Frame')
trackerEvents:RegisterEvent('ADDON_LOADED')
trackerEvents:RegisterEvent('PLAYER_ENTERING_WORLD')
trackerEvents:RegisterEvent('PLAYER_REGEN_ENABLED')
-- 1.5.0-dev1: an event one client lacks must not stop this file from loading (registering an unknown event
-- is an error); on Retail all four exist and are registered exactly as before
for _, event in ipairs({ 'FIRST_FRAME_RENDERED', 'EDIT_MODE_LAYOUTS_UPDATED', 'ACTIVE_TALENT_GROUP_CHANGED' }) do
	pcall(trackerEvents.RegisterEvent, trackerEvents, event)
end
pcall(trackerEvents.RegisterUnitEvent, trackerEvents, 'PLAYER_SPECIALIZATION_CHANGED', 'player')
trackerEvents:SetScript('OnEvent', function(_, event, arg1)
	if event == 'ADDON_LOADED' and arg1 ~= 'Blizzard_ObjectiveTracker' then return end
	if event == 'PLAYER_REGEN_ENABLED' and not Restore.trackerPending then return end
	Restore:QueueTrackerOwnership(event)
end)
if _G.EventRegistry and _G.EventRegistry.RegisterCallback then
	_G.EventRegistry:RegisterCallback('EditMode.Exit', function() Restore:QueueTrackerOwnership('EditMode.Exit') end, trackerEvents)
end
