--[[
	BANZAI - PlayerBars.lua  (Banzai Art)
	Part of BANZAI UI. Credits and notices: the docs folder of the Banzai addon.

	1.6.0-dev (part 3a): BANZAI > APPEARANCE > PLAYER BARS, the EllesmereUI edition 1.1.2's three choices for the
	Player's own bars, on ElvUI's Player frame (ElvUF_Player). Per character, carried by Character Sync.

	  Player health colour  CLASS   Class colour - ElvUI's own colouring of the Player's health, untouched (the BANZAI
	                                profile colours health by class)
	                        BANZAI  BANZAI pink - the Player's health bar in BANZAI's pink: after ElvUI's own colour pass
	                                (its PostUpdateColor, hooked once), and in BANZAI SPLIT the split surface's ramp
	  Player bar fill       WEAVE   Slashes - the bar texture in use (BANZAI > APPEARANCE > BAR TEXTURE) on the Player
	                        CLEAN   Clean - no slashes on the Player's bars (one smooth surface); the class resource
	                                bar's skin in the power's colour
	                        ART     Slashes and class art - the bar texture in use on the Player, the class resource bar's
	                                skin in the class art's own painted fill (the default)
	  Player frame art      CLASS   the class frames around the class resource bar (around the Player's health bar
	                                with the Shotokan layouts of part 3b)
	                        NEUTRAL the neutral BANZAI frame instead

	Nothing here writes ElvUI's profile; switching back gives ElvUI's own colour back at once (its element updated).
	A colour is BANZAI's own constant, never derived from a unit value (Midnight: health itself is never read).
	WoW Forever (1.6.0 part 3e): the same three choices - ElvUF_Player is the same ElvUI frame there.
]]
local _, ns = ...
local Theme = ns.Theme

local PlayerBars = {}
ns.PlayerBars = PlayerBars
if ns.Compat then ns.Compat.PlayerBars = PlayerBars end

PlayerBars.HEALTH_COLORS = { CLASS = 'Class colour', BANZAI = 'BANZAI pink' }
PlayerBars.HEALTH_ORDER = { 'CLASS', 'BANZAI' }
PlayerBars.BAR_FILLS = { WEAVE = 'Slashes', CLEAN = 'Clean', ART = 'Slashes and class art' }
PlayerBars.FILL_ORDER = { 'WEAVE', 'CLEAN', 'ART' }
PlayerBars.FRAME_ARTS = { CLASS = 'Class frames', NEUTRAL = 'Neutral BANZAI frame' }
PlayerBars.ART_ORDER = { 'CLASS', 'NEUTRAL' }
PlayerBars.PINK = { 0.96, 0.55, 0.73 }
-- the slash command's words: { setting, { word = choice } }
PlayerBars.WORDS = {
	health = { 'playerHealthColor', { class = 'CLASS', banzai = 'BANZAI', pink = 'BANZAI' } },
	fill = { 'playerBarFill', { slashes = 'WEAVE', slash = 'WEAVE', weave = 'WEAVE', clean = 'CLEAN', art = 'ART' } },
	art = { 'playerFrameArt', { class = 'CLASS', neutral = 'NEUTRAL', plain = 'NEUTRAL' } },
}

local function Active()
	local compat = ns.Compat
	return (compat and compat.Active and compat.Active()) and true or false
end

-- 1.6.0 (part 3e): Retail and WoW Forever
function PlayerBars.Supported()
	return true
end

-- the Player's health in BANZAI pink now: chosen, the BANZAI profile active
function PlayerBars.Pink(db)
	db = db or Theme:DB()
	return db.playerHealthColor == 'BANZAI' and PlayerBars.Supported() and Active()
end

-- the slashes on the Player's bars: off only for Clean (and wherever Banzai Art is not drawing)
function PlayerBars.Slashes(db)
	db = db or Theme:DB()
	return db.playerBarFill ~= 'CLEAN' or not PlayerBars.Supported()
end

-- the split surface's ramp for the Player's health (Split.lua): pink when chosen, else the unit's own
function PlayerBars.HealthRamp(frame, ramp)
	if ramp and frame and frame == _G.ElvUF_Player and PlayerBars.Pink() then return Theme.Ramp(PlayerBars.PINK) end
	return ramp
end

-- after ElvUI's own colour pass on the Player's health (in combat too: a colour of BANZAI's own frame element, no
-- protected call)
function PlayerBars.OnColor(health)
	if not PlayerBars.Pink() or not (health and health.SetStatusBarColor) then return end
	local c = PlayerBars.PINK
	health:SetStatusBarColor(c[1], c[2], c[3])
	local bg = health.bg
	local mu = bg and bg.multiplier
	if bg and bg.SetVertexColor and type(mu) == 'number' and not (issecretvalue and issecretvalue(mu)) then
		bg:SetVertexColor(c[1] * mu, c[2] * mu, c[3] * mu)
	end
end

-- the fill: the slashes on the Player's health and power bars shown or not (they follow the bar texture in use)
function PlayerBars.Fill(frame)
	frame = frame or _G.ElvUF_Player
	if not frame then return false end
	local slashes = PlayerBars.Slashes()
	local any = false
	for _, bar in ipairs({ frame.Health, frame.Power }) do
		local entry = bar and Theme:BarWeaveOf(bar)
		if entry then
			Theme:ShowBarWeave(entry, slashes)
			any = true
		end
	end
	return any
end

-- Banzai Art's refresh: the colour pass hooked once, the colour now (pink, or ElvUI's own again), the fill
function PlayerBars:Refresh()
	local frame = _G.ElvUF_Player
	local health = frame and frame.Health
	PlayerBars.Fill(frame)
	if not health then return false end
	if not PlayerBars.hooked and hooksecurefunc and type(health.PostUpdateColor) == 'function' then
		hooksecurefunc(health, 'PostUpdateColor', PlayerBars.OnColor)
		PlayerBars.hooked = true
	end
	local pink = PlayerBars.Pink()
	if pink then
		PlayerBars.OnColor(health)
	elseif PlayerBars.painted and type(health.ForceUpdate) == 'function' then
		pcall(health.ForceUpdate, health) -- ElvUI's own colour again
	end
	PlayerBars.painted = pink
	return pink
end

-- one choice, if it is one; Banzai Art keeps it and refreshes (this, the class resource bar and BANZAI SPLIT too)
function PlayerBars.Choose(key, value)
	local sets = { playerHealthColor = PlayerBars.HEALTH_COLORS, playerBarFill = PlayerBars.BAR_FILLS, playerFrameArt = PlayerBars.FRAME_ARTS }
	if not (sets[key] and sets[key][value]) then return false end
	local compat = ns.Compat
	if compat and compat.Set then return compat:Set(key, value) end
	Theme:DB()[key] = value
	PlayerBars:Refresh()
	return true
end

function PlayerBars.Lines()
	local db = Theme:DB()
	local lines = {
		'Player bars: health ' .. PlayerBars.HEALTH_COLORS[db.playerHealthColor] .. ', fill ' .. PlayerBars.BAR_FILLS[db.playerBarFill] .. ', frame art ' .. PlayerBars.FRAME_ARTS[db.playerFrameArt],
	}
	if not Active() then
		lines[#lines + 1] = '  the BANZAI profile is not active on this character: ElvUI\'s own colours'
	end
	lines[#lines + 1] = '  frame art: the class frames around the class resource bar (and around the Player\'s health bar with the Shotokan layouts)'
	return lines
end

-- (1.6.0-dev part 3b: + the Shotokan layouts and their choices - Shotokan.lua)
PlayerBars.HELP = '/banzai frame split | shotokan | ghost | shotokansplit | classic | opacity <5-40> | castbar above|below | emblem gap|touch | health class|banzai | fill slashes|clean|art | art class|neutral'
-- /banzai frame health | fill | art <word>: returns the lines to print, or nil when the words are not these
function PlayerBars.Command(rest)
	local sub, arg = string.match(string.lower(rest or ''), '^(%S*)%s*(%S*)')
	local words = PlayerBars.WORDS[sub]
	local out = {}
	if words and words[2][arg] then
		PlayerBars.Choose(words[1], words[2][arg])
	elseif sub ~= '' then
		return { PlayerBars.HELP }
	end
	for _, line in ipairs(PlayerBars.Lines()) do out[#out + 1] = line end
	if sub == '' then out[#out + 1] = PlayerBars.HELP end
	return out
end
