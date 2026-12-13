-- 1.6.0-dev (part 3d): Banzai Art beside an addon BANZAI does not run beside (Conflicts.lua, the same file as Banzai's):
-- nothing shown (Compat.Active, which every module's own Active asks), nothing built or hooked at the world's entry,
-- and all of it back once the conflict is gone. Beside an addon BANZAI only warns about, Banzai Art runs. Run on
-- Retail and on WoW Forever.
local ns = HK_NS
local Compat, Conflicts = ns.Compat, ns.Conflicts
local NAME = 'JiberishUI - Bushido Private'
HK_ElvData.current = NAME

local function Enter()
	HK_Fire('PLAYER_ENTERING_WORLD', true, false)
	HK_RunTimers()
end

test('3d Banzai Art beside BANZAI UI - EllesmereUI edition: nothing shown, nothing built at the world\'s entry; its modules follow; back once it is gone', function()
	HK_LOADED.BanzaiEllesmere = true
	Conflicts.Check('login')
	expectEq(Compat.Refused(), true, 'refused')
	expectEq(Compat.Active(), false, 'not active on the BANZAI profile either')
	expectEq(Compat:Counts().holders, 0, 'nothing built yet')
	Enter()
	expectEq(Compat:Counts().holders, 0, 'nothing built at the world\'s entry')
	expectEq(Compat.minimapFrame, nil, 'no minimap frame')
	expectEq(ns.Target.On(), false, 'the target ring off (its Active is Compat\'s)')
	HK_LOADED.BanzaiEllesmere = nil
	Conflicts.Check('login')
	expectEq(Compat.Refused(), false, 'gone')
	expectEq(Compat.Active(), true, 'active again on the BANZAI profile')
	Enter()
	expect(Compat:Counts().holders > 0, 'built at the next world entry')
	expect(Compat.minimapFrame ~= nil, 'the minimap frame too')
end)

test('3d Banzai Art beside a refused addon it already built for: everything it shows is put away at the next refresh', function()
	expect(Compat.minimapFrame:IsShown(), 'shown while BANZAI runs')
	HK_LOADED.SuperVillianMidnightEffectUI = true
	Conflicts.Check('login')
	Compat:Refresh()
	expectEq(Compat.minimapFrame:IsShown(), false, 'put away')
	HK_LOADED.SuperVillianMidnightEffectUI = nil
	Conflicts.Check('login')
	Compat:Refresh()
	expectEq(Compat.minimapFrame:IsShown(), true, 'back')
end)

test('3d Banzai Art beside EllesmereUI without a frame module (a warning) runs; with its nameplates it does not', function()
	HK_LOADED.EllesmereUI = true
	Conflicts.Check('login')
	expectEq(Compat.Active(), true, 'a warning only: Banzai Art runs')
	HK_LOADED.EllesmereUINameplates = true
	Conflicts.Check('login')
	expectEq(Compat.Active(), false, 'its nameplates dress what BANZAI dresses: refused')
	HK_LOADED.EllesmereUI, HK_LOADED.EllesmereUINameplates = nil, nil
	Conflicts.Check('login')
	expectEq(Compat.Active(), true, 'back')
end)
