#!/usr/bin/env node
// BANZAI targeted mutation tests: only the contracts a milestone changed. Each mutant breaks one rule;
// the suite that guards it must fail. Not a full-project mutation run.
//   1.3.2  the matte segmentation, the seam unmixing / decontamination, the class-source mapping and
//          its uniqueness, the runtime asset validation, the BANZAI-first chain, the per-class fallback
//   1.3.3  the PvP frames' forbidden geometry removed and the safe emphasis (combat deferral), the
//          TARGET NPC preview's isolation (no live / protected object, no asynchronous game media), the
//          125 % Player / Target identity, the spell icon in the centre, the radial progress gone, the
//          class art restored, the bamboo cast bar's geometry and progress direction, interrupted /
//          failed cleanup, the non-interruptible flag unread, BANZAI CLASSIC isolated
//   1.3.4  the PvP access gate, the retired in-tree decoration, no child / script / geometry on a unit frame,
//          refusals cached; the lower cast bar (height, its own bamboo proportions), the text sizes, the width,
//          the central spell-icon states
//   1.3.5  Banzai's line ownership (no Line, rotation or warp; the outlines bound to one health bar), the
//          PvP visuals' cleanup lifecycle (target / focus clears, sweeps, the inactive state, refusals, no
//          polling), developer surfaces hidden by default, the PvP safe layer (the roots), the Details
//          divider (its existence, bounds, width, gradient, alpha, the materials, only on Banzai's frame)
//   1.3.6  the Details centre gutter: its geometry (both layouts), the outer panel kept, both meters equal,
//          every row inside its own window, the update placing the windows geometry only, on Banzai's
//          Details profile only and after combat
//   1.3.7  HARDKORH PARCHMENT as one material: the body tile (repeating, never stretched, its phase), the edge strips
//          (repeated along, mirrored halves, the rows turned), the corners (square, their quadrants, continuing the
//          strips), the seams (no overlap, no crack, the body under the worn pieces, the band's end clear), the brightness
//          on every piece, one shared renderer (every panel; Banzai Art = the preview), the 1.3.6 Details gutter kept
//          (tools/lib/panel.js mutants run the parchment suite, tests/test_parchment.js)
//   3e     1.6.0: the WoW Forever gating rules (node tools/mutate.js 3e)
//   1.5.3  the CHAT + DETAILS full-chassis layout: content bounds, the frozen frames and titles, the header labels' font
//          inheritance, half size and opacity states, the real chat tabs' routing, title collision and truncation,
//          Details label ownership, DAMAGE / HEALING symmetry, the materials, the fallback, WoW Forever untouched
//          (node tools/mutate.js 1.5.3)
//   node tools/mutate.js font-bakeoff   (after npm run build: only private font-selector contracts)
//   node tools/mutate.js [1.3.2|1.3.3|1.3.4|1.3.5|1.3.6|1.3.7|1.3.8] [word]   (after npm run build: the Lua mutants change dist/
//          copies; the milestone's set, 1.3.8 by default; word: only those mutants)
// Every file is put back exactly as it was, whatever happens.
'use strict';

const fs = require('fs');
const path = require('path');
const { spawnSync } = require('child_process');

const ROOT = path.join(__dirname, '..');
const ID_LUA = 'dist/BushidoPrivateCompat/Identity.lua';
const PVP = 'dist/BushidoPrivateCompat/PvPFrames.lua';
const SPLIT = 'dist/BushidoPrivateCompat/Split.lua';
const CASTBAR = 'dist/BushidoPrivateCompat/CastBar.lua';
const THEME = 'dist/BushidoPrivateCompat/Theme.lua';
const TRANSFORM = 'dist/BushidoPrivateRestore/Transform.lua';
const RESTORE = 'dist/BushidoPrivateRestore/Restore.lua';
const COMPAT = 'dist/BushidoPrivateCompat/Compat.lua';
const PREVIEW = 'dist/BushidoPrivateCompat/Preview.lua';

const MUTANTS_132 = [
  // matte segmentation (tools/lib/matte.js)
  ['segmentation', 'tools/lib/matte.js', 'a hole may be tinted (no neutrality test)', ' && st.chroma <= o.maxChroma', ''],
  ['segmentation', 'tools/lib/matte.js', 'a hole may be shaded (no flatness test)', 'st.sd <= o.maxSd && ', ''],
  ['segmentation', 'tools/lib/matte.js', 'a hole may be another grey (no offset test)', 'st.offset <= o.maxOffset && ', ''],
  ['segmentation', 'tools/lib/matte.js', 'a hole may have soft edges (no hard-edge test)', ' && st.hard >= o.minHard', ''],
  ['segmentation', 'tools/lib/matte.js', 'matte holes inside the art never removed', 'if (isHole(st, o.hole)) {', 'if (false) {'],
  ['segmentation', 'tools/lib/matte.js', 'a global colour key (every matte-grey region removed)', 'if (comp.border) {', 'if (true) {'],
  // seam alpha and decontamination
  ['decontamination', 'tools/lib/matte.js', 'the seam colour left as it is (matte grey stays in it)', 'col = est.map((e, k) => F[k] + (e - F[k]) * t);', 'col = C;'],
  ['decontamination', 'tools/lib/matte.js', 'binary alpha (no solved coverage)', 'let a = bestA;', 'let a = isBg ? 0 : 1;'],
  ['decontamination', 'tools/lib/matte.js', 'the deepest pixel as the art colour (the fill behind a thin outline)', 'const score = res - 0.05 * Math.sqrt(ff) + 0.5 * Math.hypot(dx, dy);', 'const score = -toBg[j];'],
  // composition
  ['composition', 'tools/lib/classart.js', 'the ring off the canvas centre', 'fit.cx, fit.cy, size / 2, size / 2);', 'fit.cx, fit.cy, size / 2 + 8, size / 2);'],
  ['composition', 'tools/lib/classart.js', 'protrusions ignored (horns clipped)', '(room * f.R) / f.maxR', 'room'],
  // the class-source manifest
  ['class mapping', 'tools/lib/classart.js', 'a source mapped twice accepted', 'if (used[s]) errors.push(`${s} is mapped twice', 'if (false) errors.push(`${s} is mapped twice'],
  ['class mapping', 'tools/lib/classart.js', 'a missing class accepted', 'if (missing.length) errors.push(', 'if (false) errors.push('],
  ['class mapping', 'tools/lib/classart.js', 'an unmapped file in the folder accepted', 'if (!used[f] && !excluded.includes(f)) errors.push(', 'if (false) errors.push('],
  ['class mapping', 'tools/lib/classart.js', 'a changed source accepted', 'if (hash !== e.sha256) errors.push(', 'if (false) errors.push('],
  // runtime asset validation (tools/lib/identity.js)
  ['runtime validation', 'tools/lib/identity.js', 'a broken master shipped anyway', "result.rejected.push({ name, file: sourceName(name), errors }); continue; }", 'result.rejected.push({ name, file: sourceName(name), errors }); }'],
  ['runtime validation', 'tools/lib/identity.js', 'matte left in the corners accepted', 'if (outside > 0) errors.push(', 'if (false) errors.push('],
  ['runtime validation', 'tools/lib/identity.js', 'transparent pixels not bled (black pulled into the edge)', 'return resampleLib.bleed({ w: CONTRACT.runtime, h: CONTRACT.runtime, px: resample(img, CONTRACT.runtime) });', 'return { w: CONTRACT.runtime, h: CONTRACT.runtime, px: resample(img, CONTRACT.runtime) };'],
  // the BANZAI-first chain and the per-class fallback (the built Identity.lua)
  ['banzai first', ID_LUA, 'BANZAI art never chosen', 'local file = mode ~= \'FABLED\' and Identity.BanzaiFits(where) and Identity.BanzaiFile(classToken)', 'local file = false'],
  ['per-class fallback', ID_LUA, 'one class\'s file used for another', 'manifest.classes[classToken]', 'manifest.classes.MAGE'],
  ['per-class fallback', ID_LUA, 'a bad manifest entry used', "if type(file) == 'string' and string.match(file, '^%l+$') then return file end", "if type(file) == 'string' then return file end"],
  ['per-class fallback', ID_LUA, 'a file the client refuses kept', "== false and art.kind == 'BANZAI' then", "== 'never' then"],
  ['banzai first', ID_LUA, 'the full art at any size', 'return size == nil or size >= Identity.BANZAI_MIN', 'return true'],
  ['banzai first', ID_LUA, 'the frozen nameplate hub given the new art', 'if where.plate or where.noBanzai then return false end', 'if where.noBanzai then return false end'],
  ['banzai first', ID_LUA, 'the classic circles changed under AUTO', "if not c.def.arena and (mode == 'BANZAI' or mode == 'CLASS') then", 'if not c.def.arena then'],
  ['banzai first', ID_LUA, 'the arena enemy circles changed', "if not c.def.arena and (mode == 'BANZAI' or mode == 'CLASS') then", "if (mode == 'BANZAI' or mode == 'CLASS') then"],
];

const MUTANTS_133 = [
  // the PvP frames: no geometry after creation, nothing called on what the client made forbidden, the emphasis shown once
  ['forbidden PvP geometry', PVP, 'Emphasize resizes the border again (1.3.2)', 'for _, edge in ipairs(set) do edge:SetShown(thickness == level.border) end', 'for _, edge in ipairs(set) do edge:SetShown(thickness == level.border) edge:SetHeight(thickness) end'],
  ['forbidden PvP geometry', PVP, 'a forbidden part emphasised (no IsForbidden first)', '\tif not Accessible(parts.frame) then return false end\n\tlocal key = Level(', '\tlocal key = Level('],
  ['forbidden PvP geometry', PVP, 'parts made on a forbidden icon', '\tif not Accessible(button) then return nil end -- 1.3.3: nothing is made on a forbidden icon\n', ''],
  ['forbidden PvP geometry', PVP, 'a forbidden unit frame\'s trinket refreshed', '\tif not (Accessible(c.unitFrame) and Accessible(c)) then return nil end -- 1.3.3: a forbidden tree is left alone\n', ''],
  ['safe overlay emphasis', PVP, 'every refresh re-emphasises every part (1.3.2)', '\tif self.applied == wanted and not force then return false end\n', ''],
  ['safe combat deferral', PVP, 'a level change applied in combat', '\tif InCombatLockdown() then\n\t\tself.emphasisPending = true\n\t\treturn false\n\tend\n', ''],
  // the TARGET NPC preview: synthetic, Banzai media only, no live or protected object
  ['NPC preview isolation', SPLIT, 'the game icon back on the NPC sample (FileData 134153)', 'path = Split.SAMPLE.npcCrest, coords = { 0, 1, 0, 1 }', "path = 'Interface\\\\Icons\\\\INV_Misc_Head_Dragon_01', coords = { 0, 1, 0, 1 }"],
  ['no live preview object', SPLIT, 'the NPC sample asks the live target (portrait, unit tokens)', "\t\tns.Identity.PaintArt(u.hub, { kind = 'CREST'", "\t\tSplit.PaintIdentity(u.hub, 'target', def) ns.Identity.PaintArt(u.hub, { kind = 'CREST'"],
  ['NPC preview isolation', SPLIT, 'the NPC sample casts (a game spell icon)', '\t\t\tif s.npc then -- 1.3.3', '\t\t\tif false then -- 1.3.3'],
  ['no asynchronous preview media', SPLIT, 'the sample\'s media not requested at load', '\tfor i, path in ipairs(Split.NPC_MEDIA) do\n', '\tfor i, path in ipairs({}) do\n'],
  ['no live preview object', SPLIT, 'the NPC sample hub with the radial parts (a cooldown widget, the game shield)', 'local withBar = def.castInterior ~= nil and ns.CastBar ~= nil -- 1.3.3: Player / Target as live', 'local withBar = def.castInterior ~= nil and ns.CastBar ~= nil and not sample.npc -- 1.3.3: Player / Target as live'],
  // the identity 125 %
  ['icon 125 %', SPLIT, 'the Player / Target hubs at their 1.3.2 size', ' * (def.identity or 1) -- 1.3.3: Player / Target 125 %', ''],
  ['icon 125 %', SPLIT, 'Focus enlarged too', "focus = { frame = 'ElvUF_Focus', unit = 'focus', bar = 110,", "focus = { frame = 'ElvUF_Focus', unit = 'focus', identity = 1.25, bar = 110,"],
  ['icon 125 %', TRANSFORM, 'the split layer keeps the 1.3.2 hub (the bars under the larger hub)', ' * (d.identity or 1) -- 1.3.3: Player / Target 125 %', ''],
  // the spell icon alone in the centre, the radial progress gone, the class art back
  ['spell icon replaces the class icon', SPLIT, 'the class art left under the spell icon', '\t\tSplit.Veil(hub, true)\n\t\ttimed = false', '\t\ttimed = false'],
  ['spell icon replaces the class icon', SPLIT, 'no spell icon in the centre (the radial removal taken too far)', "\thub.spell:SetTexture(info.texture) -- the game's icon, unread\n\thub.spell:SetDesaturated(false)\n\thub.spell:Show()", "\thub.spell:SetTexture(info.texture) -- the game's icon, unread\n\thub.spell:SetDesaturated(false)\n\tif not hub.barHub then hub.spell:Show() end"],
  ['radial progress removed', ID_LUA, 'the Player / Target hubs keep the radial cooldown', '\tif bar then return Identity.BarHub(h) end -- 1.3.3', '\tif false then return Identity.BarHub(h) end -- 1.3.3'],
  ['class icon restoration', SPLIT, 'the class art not restored after a cast', '\tif hub.barHub then -- 1.3.3: the class art back, the bar gone\n\t\tSplit.Veil(hub, false)\n', '\tif hub.barHub then -- 1.3.3: the class art back, the bar gone\n'],
  ['class icon restoration', SPLIT, 'the interrupted moment keeps the spell icon', '\t\thub.spell:Hide()\n\t\thub.spell:SetDesaturated(false)\n\t\tSplit.Veil(hub, false)\n\t\tif hub.clock then hub.clock:Hide() end\n\t\tif hub.bar then ns.CastBar.Interrupt', '\t\tif hub.clock then hub.clock:Hide() end\n\t\tif hub.bar then ns.CastBar.Interrupt'],
  ['class icon restoration', ID_LUA, 'the class ring over the full BANZAI art (its own ring hidden)', 'if c.barHub then c.ring:SetShown(not (c.artFull and not c.veiled)) end', 'if c.barHub then c.ring:SetShown(true) end'],
  // the bamboo cast bar
  ['cast bar geometry', SPLIT, 'the bar as wide as one side only', 'g.castWidth = 2 * (g.inner + g.bar) -- the whole composition', 'g.castWidth = g.bar -- the whole composition'],
  ['cast bar geometry', SPLIT, 'the bar over the values (no lift)', 'g.castLift = math.max(math.floor(g.height / 2 + 0.5) + def.castValues, hub / 2) + C.gap', 'g.castLift = math.floor(g.height / 2 + 0.5)'],
  ['cast bar geometry', SPLIT, 'the interior no thicker than the bar', 'castInterior = 37.5, castStalk = 7.5', 'castInterior = 24, castStalk = 7.5'],
  ['cast bar geometry', CASTBAR, 'the spell name off centre', "bar.name:SetPoint('CENTER', bar, 'CENTER', 0, 0)", "bar.name:SetPoint('LEFT', bar, 'LEFT', 12, 0)"],
  ['cast bar geometry', TRANSFORM, 'the class bar left where the cast bar goes', '\tif opts.splitCastBar ~= false then bottom = Round(g.castLift + g.castHeight + C.gap) end\n', ''],
  ['progress direction', CASTBAR, 'a channel fills like a cast', "local direction = (info.kind == 'channel') and Enum.StatusBarTimerDirection.RemainingTime or Enum.StatusBarTimerDirection.ElapsedTime", 'local direction = Enum.StatusBarTimerDirection.ElapsedTime'],
  ['progress direction', CASTBAR, 'a plain-time channel grows', 'bar.status:SetValue(p.channel and (p.start + p.finish - now) or now)', 'bar.status:SetValue(now)'],
  ['progress direction', CASTBAR, 'a fill invented without the game\'s timing', '\tstatus:SetShown(timed) -- the game keeps the timing', '\tstatus:SetShown(true) -- the game keeps the timing'],
  ['interrupted / failed cleanup', SPLIT, 'a FAILED cast kept on the bar', "\t\tif label ~= 'INTERRUPTED' then return Split.Idle(hub) end", '\t\tif false then return Split.Idle(hub) end'],
  ['interrupted / failed cleanup', CASTBAR, 'the bar left on screen after the cast', '\tUnlock(bar)\n\tbar:Hide()\nend', '\tUnlock(bar)\nend'],
  ['interrupted / failed cleanup', CASTBAR, 'no crimson moment', '\tbar.flash:Show()\n', ''],
  ['non-interruptible', CASTBAR, 'the game\'s flag tested (a secret boolean read)', '\t\tif t.SetAlphaFromBoolean then\n\t\t\tt:Show()\n\t\t\tt:SetAlphaFromBoolean(notInterruptible, on, 0)\n\t\telseif', '\t\tif notInterruptible then t:Show() elseif'],
  // BANZAI CLASSIC isolated, the settings carried
  ['classic isolation', SPLIT, 'the split frames built in a CLASSIC session', '\tif not self:Session() or InCombatLockdown() then return false end\n\tfor _, key in ipairs(Split.ORDER) do BuildUnit(key) end', '\tif InCombatLockdown() then return false end\n\tfor _, key in ipairs(Split.ORDER) do BuildUnit(key) end'],
  ['classic isolation', RESTORE, 'the cast-bar choice in a CLASSIC layer\'s signature', "\tif T.FrameStyle(CompatSetting('frameStyle', 'CLASSIC')) == 'SPLIT' then\n\t\topts.frameStyle = 'SPLIT'", "\topts.splitCastBar = true\n\tif T.FrameStyle(CompatSetting('frameStyle', 'CLASSIC')) == 'SPLIT' then\n\t\topts.frameStyle = 'SPLIT'"],
  ['character sync', THEME, 'the cast bar choices not BANZAI settings (not synced)', '\tsplitCastBar = true,        -- the bamboo cast bar', '\t-- splitCastBar = true,        -- the bamboo cast bar'],
];
const MUTANTS_134 = [
  // the PvP frames hands-off: one access gate, nothing decorated inside a unit frame's tree, refusals cached
  ['forbidden object gate', PVP, 'the access gate asks nothing (every frame accessible)', '\t\tif ask and ask(object) then return false end\n', '\t\tif false then return false end\n'],
  ['forbidden object gate', PVP, 'the secret-aspect questions dropped (IsForbidden only, as 1.3.3)', "PvP.ACCESS = { 'IsForbidden', 'HasAnySecretAspect', 'IsAnchoringSecret' }", "PvP.ACCESS = { 'IsForbidden' }"],
  ['forbidden object gate', PVP, 'a hidden swipe state tested', "if IsSecret(running) or not Accessible(c.cd) then PvP.PaintTrinket(c, 'UNKNOWN') else", "if false then PvP.PaintTrinket(c, 'UNKNOWN') else"],
  ['unsafe Decorate removal', PVP, 'the aura icons decorated again on the refresh', '\t\tself:UpdateMarkers(entry)\n\tend\nend', "\t\tself:UpdateMarkers(entry)\n\t\tfor _, key in ipairs({ 'Auras', 'Debuffs' }) do local el = entry.frame[key] if type(el) == 'table' then for b in pairs(el.buttons or {}) do CreateFrame('Frame', nil, b) end end end\n\tend\nend"],
  ['unsafe Decorate removal', PVP, 'Decorate makes a part on the icon again', 'function PvP.Decorate() return nil end', "function PvP.Decorate(button) if type(button) == 'table' then CreateFrame('Frame', nil, button) end return nil end"],
  ['no child CreateFrame on protected PvP frames', PVP, 'the trinket circle a child of the unit frame again (1.3.3)', 'local c = PvP.Trinket(PvP.Layer(), size)', 'local c = PvP.Trinket(frame, size)'],
  ['no child CreateFrame on protected PvP frames', PVP, 'the TARGET marker a child of the arena frame again', "entry.target = PvP.Marker(PvP.Layer(), health, PvP.COLORS.target, 'TARGET', 2, -6)", "entry.target = PvP.Marker(frame, health, PvP.COLORS.target, 'TARGET', 2, -6)"],
  ['no SetScript / HookScript on protected PvP frames', PVP, 'a script assigned on the unit frame', "c.cd:SetScript('OnCooldownDone', function() PvP:UpdateTrinket(c) end) -- Banzai's own cooldown widget", "frame:SetScript('OnShow', function() PvP:UpdateTrinket(c) end) -- Banzai's own cooldown widget"],
  ['no protected geometry mutation', PVP, 'the unit frame re-levelled by Banzai', '\t\t\t\t\tRaise(c, 6)\n', '\t\t\t\t\tRaise(c, 6)\n\t\t\t\t\tframe:SetFrameLevel(type(level) == \'number\' and level or 1)\n'],
  ['unsafe frames cached / skipped', PVP, 'a refused frame probed again on every refresh', '\t\t\tif frame and not built[frame] and not refused[frame] then', '\t\t\tif frame and not built[frame] then'],
  ['unsafe frames cached / skipped', PVP, 'a refused entry asked again on every refresh', '\tif entry.refused or refused[entry.frame] then return false end\n', ''],
  ['unsafe frames cached / skipped', PVP, 'refusals never reconsidered after a loading screen', "\tif event == 'PLAYER_ENTERING_WORLD' then PvP:Reconsider() end\n", ''],
  // the lower bamboo cast bar
  ['cast-bar 40 % height reduction', SPLIT, 'the 1.3.3 interior back (Player)', 'castInterior = 22.5, castStalk = 4.5', 'castInterior = 37.5, castStalk = 4.5'],
  ['cast-bar 40 % height reduction', SPLIT, 'the 1.3.3 bamboo back (Target)', 'castInterior = 19.5, castStalk = 3.75', 'castInterior = 19.5, castStalk = 5.25'],
  ['cast-bar 40 % height reduction', CASTBAR, 'the bamboo squashed (the strip not at its own proportions)', 'local strip = (P.texH / P.texD) * d', 'local strip = d'],
  ['cast-bar 40 % height reduction', TRANSFORM, 'the class bar left at the 1.3.3 height', 'identity = 1.25, castInterior = 22.5, castStalk = 4.5, castValues = 20', 'identity = 1.25, castInterior = 37.5, castStalk = 7.5, castValues = 20'],
  ['text size preservation', SPLIT, 'the spell name made smaller to fit', 'castValues = 20, castName = 16, castTime = 12', 'castValues = 20, castName = 12, castTime = 12'],
  ['text size preservation', SPLIT, 'the timer made smaller', 'castValues = 18, castName = 15, castTime = 11', 'castValues = 18, castName = 15, castTime = 8'],
  ['full-width preservation', SPLIT, 'the bar narrowed', 'g.castWidth = 2 * (g.inner + g.bar) -- the whole composition', 'g.castWidth = 2 * g.bar -- the whole composition'],
  ['central spell-icon state preservation', SPLIT, 'the class art left under the spell icon', '\t\tSplit.Veil(hub, true)\n\t\ttimed = false', '\t\ttimed = false'],
  ['central spell-icon state preservation', SPLIT, 'the class art not back after the cast', '\tif hub.barHub then -- 1.3.3: the class art back, the bar gone\n\t\tSplit.Veil(hub, false)\n', '\tif hub.barHub then -- 1.3.3: the class art back, the bar gone\n'],
  ['central spell-icon state preservation', ID_LUA, 'the radial ring back on the Player / Target hubs', '\tif bar then return Identity.BarHub(h) end -- 1.3.3', '\tif false then return Identity.BarHub(h) end -- 1.3.3'],
];
const MUTANTS_135 = [
  // persistent-line ownership: nothing of Banzai's can reach across the world view
  ['persistent-line ownership', PVP, 'a TARGET / FOCUS outline stretched to the screen corner', "\tm:SetPoint('BOTTOMRIGHT', region, 'BOTTOMRIGHT', inset, -inset)", "\tm:SetPoint('BOTTOMRIGHT', UIParent, 'BOTTOMRIGHT', inset, -inset)"],
  ['persistent-line ownership', PVP, 'an outline edge anchored outside its outline', '\t\tt:SetPoint(side[2], m, side[2], 0, 0)', '\t\tt:SetPoint(side[2], UIParent, side[2], 0, 0)'],
  ['persistent-line ownership', COMPAT, 'a rotated Banzai texture (the divider turned)', "\t\tt:SetTexture(WHITE)\n\t\tif t.SetSnapToPixelGrid then", "\t\tt:SetTexture(WHITE)\n\t\tt:SetRotation(0.6)\n\t\tif t.SetSnapToPixelGrid then"],
  // the cleanup lifecycle
  ['cleanup lifecycle', PVP, 'a target / focus change waits for the debounced refresh (a cleared TARGET lingers)', "\tif event == 'PLAYER_TARGET_CHANGED' or event == 'PLAYER_FOCUS_CHANGED' then", "\tif event == 'PLAYER_FOCUS_CHANGED' then"],
  ['cleanup lifecycle', PVP, 'no sweep on a loading screen', 'PvP.SWEEP_EVENTS = { PLAYER_ENTERING_WORLD = true, ZONE_CHANGED_NEW_AREA = true, PLAYER_SPECIALIZATION_CHANGED = true }', 'PvP.SWEEP_EVENTS = { ZONE_CHANGED_NEW_AREA = true, PLAYER_SPECIALIZATION_CHANGED = true }'],
  ['cleanup lifecycle', PVP, 'no sweep on a spec change', 'ZONE_CHANGED_NEW_AREA = true, PLAYER_SPECIALIZATION_CHANGED = true }', 'ZONE_CHANGED_NEW_AREA = true }'],
  ['cleanup lifecycle', PVP, 'the spec change not watched', "'PLAYER_REGEN_ENABLED', 'PLAYER_SPECIALIZATION_CHANGED' }) do", "'PLAYER_REGEN_ENABLED' }) do"],
  ['cleanup lifecycle', PVP, 'the sweep hides nothing', '\t\tif entry.root and Accessible(entry.root) then entry.root:Hide() end', '\t\tif false then entry.root:Hide() end'],
  ['cleanup lifecycle', COMPAT, 'Banzai Art switched off: nothing swept', '\tif not active and ns.PvPFrames and ns.PvPFrames.Sweep then ns.PvPFrames:Sweep() end\n', ''],
  ['cleanup lifecycle', PVP, 'the PvP visuals kept while Banzai Art is off', '\tif root and Accessible(root) then root:SetShown(usable and Active()) end', '\tif root and Accessible(root) then root:SetShown(usable) end'],
  ['cleanup lifecycle', PVP, 'a refused entry left showing (not hidden at its root)', '\tif root and Accessible(root) then root:SetShown(usable and Active()) end', '\tif usable and root and Accessible(root) then root:SetShown(Active()) end'],
  ['cleanup lifecycle', PVP, 'a polling loop (OnUpdate refresh)', "events:SetScript('OnEvent', function(_, event)", "events:SetScript('OnUpdate', function() PvP:Refresh() end)\nevents:SetScript('OnEvent', function(_, event)"],
  // developer surfaces hidden by default
  ['debug UI hidden-by-default', THEME, 'a preview surface shown by default (a default-on setting)', "\tpreviewState = 'NORMAL',", "\tpreviewState = 'NORMAL', previewShown = true,"],
  ['debug UI hidden-by-default', PREVIEW, 'a preview sample shown at login', "events:RegisterEvent('PLAYER_REGEN_DISABLED')\nevents:SetScript('OnEvent', function()\n", "events:RegisterEvent('PLAYER_REGEN_DISABLED')\nevents:RegisterEvent('PLAYER_ENTERING_WORLD')\nevents:SetScript('OnEvent', function(_, event)\n\tif event == 'PLAYER_ENTERING_WORLD' then Preview:Show('party', true) return end\n"],
  ['debug UI hidden-by-default', PREVIEW, 'the previews not hidden when combat starts', "events:RegisterEvent('PLAYER_REGEN_DISABLED')\n", ''],
  ['debug UI hidden-by-default', PREVIEW, 'a preview shown in combat', '\tif show and InCombatLockdown() then', '\tif false then'],
  // the PvP safe layer (1.3.4) kept with the roots
  ['PvP safe-layer preservation', PVP, 'the root a child of the unit frame', "\t\t\t\t\tlocal root = CreateFrame('Frame', nil, PvP.Layer())", "\t\t\t\t\tlocal root = CreateFrame('Frame', nil, frame)"],
  ['PvP safe-layer preservation', PVP, 'the root anchored to the health bar (refusals would reach it)', '\t\t\t\t\troot:SetAllPoints(PvP.Layer())', '\t\t\t\t\troot:SetAllPoints(health)'],
  ['PvP safe-layer preservation', PVP, 'the trinket circle outside the root (never swept)', '\t\t\t\t\tlocal c = PvP.Trinket(root, size)', '\t\t\t\t\tlocal c = PvP.Trinket(PvP.Layer(), size)'],
  ['PvP safe-layer preservation', PVP, 'the sweep touches the unit frame', '\t\tif entry.root and Accessible(entry.root) then entry.root:Hide() end', '\t\tif entry.root and Accessible(entry.root) then entry.root:Hide() entry.health:SetAlpha(1) end'],
  ['PvP safe-layer preservation', PVP, 'a UNIT_AURA watcher back', "'PLAYER_REGEN_ENABLED', 'PLAYER_SPECIALIZATION_CHANGED' }) do", "'PLAYER_REGEN_ENABLED', 'PLAYER_SPECIALIZATION_CHANGED', 'UNIT_AURA' }) do"],
  // the Details divider
  ['Details divider existence', COMPAT, 'no divider', '\tframe.divider = DetailsDivider(frame)\n', ''],
  ['Details divider existence', COMPAT, 'shown with one meter closed', '\t\tlocal both = visible and loaded and DetailsWindow(1) ~= nil and DetailsWindow(2) ~= nil or false', '\t\tlocal both = visible and loaded or false'],
  ['Details divider existence', COMPAT, 'drawn on a Details window (not Banzai\'s frame)', '\tframe.divider = DetailsDivider(frame)', '\tframe.divider = DetailsDivider(_G.DetailsBaseFrame2 or frame)'],
  ['Details divider bounds', COMPAT, 'through the top stalk and the titles', '\tlocal top = P.outer + d + V.pad * d\n', '\tlocal top = P.outer\n'],
  ['Details divider bounds', COMPAT, 'through the bottom stalk', '\tlocal bottom = frame.bh - (P.outer + d + V.pad * d)', '\tlocal bottom = frame.bh'],
  ['Details divider bounds', COMPAT, 'off the centre (over a meter)', '\tlocal x, y = frame.bw / 2 - width / 2, top', '\tlocal x, y = frame.bw / 2 - width / 2 + 8, top'],
  ['Details divider bounds', COMPAT, 'over the stalks (OVERLAY)', "\t\tlocal t = holder:CreateTexture(nil, 'BORDER')", "\t\tlocal t = holder:CreateTexture(nil, 'OVERLAY')"],
  ['Details divider bounds', COMPAT, 'a thick bar (6 px)', 'Compat.DETAILS_DIVIDER = { px = 2,', 'Compat.DETAILS_DIVIDER = { px = 6,'],
  ['Details divider bounds', COMPAT, 'blurred (not snapped to the pixel grid)', 'if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(true) end -- crisp', 'if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end -- crisp'],
  ['Details divider material compatibility', COMPAT, 'a neon beam (full alpha)', 'fade = 14, alpha = 0.5, parchment = 0.72 }', 'fade = 14, alpha = 1, parchment = 0.72 }'],
  ['Details divider material compatibility', COMPAT, 'invisible on the parchment', "\tlocal a = Theme:DB().panelBackground == 'PARCHMENT' and V.parchment or V.alpha", "\tlocal a = Theme:DB().panelBackground == 'PARCHMENT' and 0 or V.alpha"],
  ['Details divider material compatibility', COMPAT, 'the gradient upside down', "\t\t\tTheme:Gradient(t, 'VERTICAL', S[i], S[i - 1], a, a)", "\t\t\tTheme:Gradient(t, 'VERTICAL', S[i - 1], S[i], a, a)"],
];
const MUTANTS_136 = [
  // the gutter's geometry (Compat.DETAILS for Banzai Art, T.DETAILS_LAYOUT for the windows Banzai places)
  ['gutter geometry', COMPAT, 'the 1.3.5 gap back (6, the windows 212)', 'width = 207.5, height = 124, gap = 15,', 'width = 212, height = 124, gap = 6,'],
  ['gutter geometry', TRANSFORM, 'the 1.3.5 gap back in the layout Banzai places (6, 212)', 'T.DETAILS_LAYOUT = { width = 207.5, height = 124, gap = 15,', 'T.DETAILS_LAYOUT = { width = 212, height = 124, gap = 6,'],
  ['gutter geometry', COMPAT, 'a 30 px gutter (beyond the 18 - 20 asked)', 'width = 207.5, height = 124, gap = 15,', 'width = 203.75, height = 124, gap = 22.5,'],
  // the outer panel kept
  ['outer panel preserved', COMPAT, 'the panel widened instead (the windows kept at 212)', 'width = 207.5, height = 124, gap = 15,', 'width = 212, height = 124, gap = 15,'],
  ['outer panel preserved', COMPAT, 'the bamboo frame made wider', 'frameWidth = 493.31, frameHeight = 161,', 'frameWidth = 502.31, frameHeight = 161,'],
  // both meters equal
  ['equal meters', RESTORE, 'the left meter wider (into the gutter)', '\t\twindow.posicao.normal.w = L.width / scale', '\t\twindow.posicao.normal.w = (window == left and L.width + 4.5 or L.width) / scale'],
  ['equal meters', RESTORE, 'the left window shifted into the gutter', '\tplace(left, L.right - L.width - L.gap)', '\tplace(left, L.right - L.width - L.gap + 4.5)'],
  // nothing of a meter past its window's edge
  ['rows inside their window', TRANSFORM, 'the CURRENT rows run past the window\'s right edge', '\t\t\t\trow.row_offsets = { left = 0, right = 0, top = S.rowOffset, bottom = 0 }', '\t\t\t\trow.row_offsets = { left = 0, right = 6, top = S.rowOffset, bottom = 0 }'],
  ['rows inside their window', TRANSFORM, 'the COMPACT rows run past the window\'s right edge', '\trow.row_offsets = { left = 0, right = 0, top = C.rowOffset, bottom = 0 }', '\trow.row_offsets = { left = 0, right = 8, top = C.rowOffset, bottom = 0 }'],
  ['rows inside their window', TRANSFORM, 'the value anchored past the bar\'s right end', "\t\t[4] = DetailsText('right', 0, 'right'),", "\t\t[4] = DetailsText('right', 6, 'right'),"],
  // the update places the windows, geometry only
  ['geometry-only update', RESTORE, 'the update forces DAMAGE | HEALING back', '\tif not geometryOnly then\n\t\tlocal segment', '\tif true then\n\t\tlocal segment'],
  ['geometry-only update', RESTORE, 'the update reopens a closed window', '\tif not geometryOnly then\n\t\tfor _, window in ipairs', '\tif true then\n\t\tfor _, window in ipairs'],
  ['geometry-only update', RESTORE, 'no placement at the update (the old 212 / 6 windows stay)', ' then self:LayoutDetailsSoon(true) end', ' then end'],
  // only on Banzai's Details profile, after combat when it is on
  ['update scope', RESTORE, 'another Details profile\'s windows moved', 'details:GetCurrentProfileName() == T.PROFILE then self:LayoutDetailsSoon(true) end', 'details:GetCurrentProfileName() then self:LayoutDetailsSoon(true) end'],
  ['update scope', RESTORE, 'in combat: never placed (no wait for the end of combat)', '\t\tif geometryOnly then self.detailsGeometryPending = true end\n', ''],
  ['update scope', RESTORE, 'after combat the full arrangement (displays forced)', '\t\tRestore:LayoutDetails(true)\n', '\t\tRestore:LayoutDetails()\n'],
];
const PANEL_JS = 'tools/lib/panel.js';
const MUTANTS_137 = [
  // the body: one tile repeating at a fixed density, never stretched
  ['no texture stretching', COMPAT, 'the body stretched to the panel (the tile once over the whole paper, the 1.3.6 fault)', 'local u1, v1 = u0 + pw * M.density / M.tileW, v0 + ph * M.density / M.tileH', 'local u1, v1 = u0 + 1, v0 + 1'],
  ['no texture stretching', COMPAT, 'the body squashed down (half the density down)', 'local u1, v1 = u0 + pw * M.density / M.tileW, v0 + ph * M.density / M.tileH', 'local u1, v1 = u0 + pw * M.density / M.tileW, v0 + ph * M.density / M.tileH / 2'],
  ['no texture stretching', COMPAT, 'the grain scaled with the border (density x the stalk)', 'local u1, v1 = u0 + pw * M.density / M.tileW, v0 + ph * M.density / M.tileH', 'local u1, v1 = u0 + pw * M.density * d / 10 / M.tileW, v0 + ph * M.density * d / 10 / M.tileH'],
  ['centre tiles', COMPAT, 'the body clamped instead of repeating', "tile = { Theme.MEDIA .. 'BanzaiParchmentTile', 'REPEAT', 'REPEAT' }", "tile = { Theme.MEDIA .. 'BanzaiParchmentTile', 'CLAMP', 'CLAMP' }"],
  ['centre tiles', COMPAT, 'every panel the same patch of paper (no phase)', 'local phase = M.phase[kind] or M.phase.chat', 'local phase = M.phase.chat'],
  ['centre tiles', PANEL_JS, 'the tile not seamless (its noise not wrapped)', 'const x0 = ((xi % nx) + nx) % nx; const x1 = (x0 + 1) % nx;', 'const x0 = ((xi % nx) + nx) % nx; const x1 = x0 + 1;'],
  ['centre tiles', PANEL_JS, 'the tile\'s grain stretched across (half the cells across)', 'const fibre = oct(640, 320, 1) * 0.25 + oct(186, 93, 2) * 0.5 + oct(43, 21, 3) * 0.25;', 'const fibre = oct(320, 320, 1) * 0.25 + oct(93, 93, 2) * 0.5 + oct(21, 21, 3) * 0.25;'],
  ['centre tiles', PANEL_JS, 'the paper colour changed (the 10 % lift lost)', '* k * PARCH.lift));', '* k));'],
  // the worn edge strips: repeated along, at the corners' density
  ['edge tiling', COMPAT, 'the top / bottom strips stretched over their half (one period whatever the length)', 'local uw, uh = (mx - c) / period, (my - c) / period', 'local uw, uh = 1, (my - c) / period'],
  ['edge tiling', COMPAT, 'the side strips stretched', 'local uw, uh = (mx - c) / period, (my - c) / period', 'local uw, uh = (mx - c) / period, 1'],
  ['edge tiling', COMPAT, 'the strips clamped along instead of repeating', "edge = { Theme.MEDIA .. 'BanzaiParchmentEdge', 'REPEAT', 'CLAMP' }", "edge = { Theme.MEDIA .. 'BanzaiParchmentEdge', 'CLAMP', 'CLAMP' }"],
  ['edge tiling', COMPAT, 'the right half not mirrored (a step where the halves meet)', "add('top2', 'edge', mx, 0, pw - c, c, uw, 0, uw, 0.25, 0, 0, 0, 0.25)", "add('top2', 'edge', mx, 0, pw - c, c, 0, 0, 0, 0.25, uw, 0, uw, 0.25)"],
  ['edge tiling', PANEL_JS, 'the torn line not repeating over the strip (a step every period)', 'w += weight * Math.sin((2 * Math.PI * n * phase) / PERIOD + seed * m);', 'w += weight * Math.sin((2 * Math.PI * n * 1.1 * phase) / PERIOD + seed * m);'],
  ['edge tiling', PANEL_JS, 'neighbouring strip rows not turned (filtering bleeds across rows)', 'const depth = row % 2 === 0 ? t : BAND - t;', 'const depth = t;'],
  // the corners keep their shape and continue the strips
  ['corner preservation', COMPAT, 'the corners stretched (a third of the panel wide)', 'local c = math.min(Compat.PANEL.parchmentCorner * d, pw / 2, ph / 2)', 'local c = math.min(pw / 3, ph / 2)'],
  ['corner preservation', COMPAT, 'a corner reading the wrong quadrant', "add('TOPRIGHT', 'corners', pw - c, 0, pw, c, 0.5, 0, 0.5, 0.5, 1, 0, 1, 0.5)", "add('TOPRIGHT', 'corners', pw - c, 0, pw, c, 0, 0, 0, 0.5, 0.5, 0, 0.5, 0.5)"],
  ['corner preservation', PANEL_JS, 'the corners not continuing the strips (phase not run backwards)', 'const ph = -Math.abs(sx - half); const pv = -Math.abs(sy - half);', 'const ph = sx - half; const pv = sy - half;'],
  // seams: no overlap, no crack, the body under the worn pieces, the band's end clear
  ['seam handling', COMPAT, 'the old overlap allowance back (doubled darkening at every join)', "t:SetPoint('BOTTOMRIGHT', holder, 'TOPLEFT', inset + piece.x1, -(inset + piece.y1))", "t:SetPoint('BOTTOMRIGHT', holder, 'TOPLEFT', inset + piece.x1 + 0.25, -(inset + piece.y1 + 0.25))"],
  ['seam handling', COMPAT, 'a strip half short of its corner (an open crack)', "add('left2', 'edge', 0, my, c, ph - c, uh, 1, 0, 1, uh, 0.75, 0, 0.75)", "add('left2', 'edge', 0, my, c, ph - c - 1, uh, 1, 0, 1, uh, 0.75, 0, 0.75)"],
  ['seam handling', COMPAT, 'the worn pieces on the body\'s sublevel (in any order with it)', "piece.texture == 'tile' and 0 or 1", '0'],
  ['seam handling', PANEL_JS, 'the darkening still running at the band\'s end (a line where the strips end)', 'fade: 1.1, fadeDark: 0.2', 'fade: 2.6, fadeDark: 0.2'],
  ['seam handling', PANEL_JS, 'the torn line lost (nothing darkened outside it)', 'if (dist < 0) return WEAR.outside;', 'if (dist < 0) return 1;'],
  // brightness on the whole material alike
  ['brightness propagation', COMPAT, 'the brightness on the body only', 't:SetVertexColor(k, k, k, 1)', "if t.piece == 'body' then t:SetVertexColor(k, k, k, 1) end"],
  ['brightness propagation', PANEL_JS, 'the worn pieces coloured (a tint the brightness scales unevenly)', 'px[o] = 0; px[o + 1] = 0; px[o + 2] = 0;', 'px[o] = 40; px[o + 1] = 30; px[o + 2] = 20;'],
  // one shared renderer: every panel, Banzai Art and the preview alike
  ['shared renderer', COMPAT, 'BUFFS with a parchment of its own (a thinner edge)', 'local pieces = Compat.ParchmentLayout(W - 2 * inset, H - 2 * inset, d, holder.artKind)', "local pieces = Compat.ParchmentLayout(W - 2 * inset, H - 2 * inset, holder.artKind == 'buffs' and 7 or d, holder.artKind)"],
  ['shared renderer', PANEL_JS, 'the preview lays the parchment out unlike Banzai Art (its strips half as long)', 'const uw = (mx - c) / period; const uh = (my - c) / period;', 'const uw = (mx - c) / period / 2; const uh = (my - c) / period;'],
  // the 1.3.6 Details gutter and the divider kept
  ['Details gutter preservation', COMPAT, 'the gutter closed again (the 1.3.5 windows)', 'width = 207.5, height = 124, gap = 15,', 'width = 212, height = 124, gap = 6,'],
  ['Details gutter preservation', COMPAT, 'the parchment over the divider (its body on BORDER)', "local t = holder:CreateTexture(nil, 'BACKGROUND', nil, piece.texture == 'tile' and 0 or 1)", "local t = holder:CreateTexture(nil, piece.texture == 'tile' and 'BORDER' or 'BACKGROUND', nil, piece.texture == 'tile' and 0 or 1)"],
];
// 1.3.8: the launcher host (BanzaiSland hosts the top-centre identity; the saved logo preference is never written)
const MUTANTS_138 = [
  ['host registration', COMPAT, 'the host ignored (the standalone wordmark stays)', "self.logo:SetShown(active and db.logo and not combat and not self:LauncherHosted() and true or false)", "self.logo:SetShown(active and db.logo and not combat and true or false)"],
  ['host registration', COMPAT, 'the push side lost (SetLauncherHost records nothing)', 'Compat.launcherHost = host\n\tCompat:UpdateBranding()', 'Compat:UpdateBranding()'],
  ['host registration', COMPAT, 'the pull side lost (the API never asked)', "if type(api) == 'table' and type(api.HostsBanzaiLauncher) == 'function' then", 'if false then'],
  ['host registration', COMPAT, "a host answer of anything counts (the API's false taken as hosting)", 'return ok and hosted == true', 'return ok'],
  ['host release', COMPAT, 'a release ignored (nil keeps the last host)', "if type(host) ~= 'string' or host == '' then host = nil end", "if type(host) ~= 'string' or host == '' then host = Compat.launcherHost end"],
  ['host release', COMPAT, 'the (name, false) form hosts instead of releasing', 'if on == false then host = nil end', 'if on == true then host = nil end'],
  ['saved preference preservation', COMPAT, 'the host written into the saved preference', 'Compat.launcherHost = host\n\tCompat:UpdateBranding()', 'Compat.launcherHost = host\n\tTheme:DB().logo = not host\n\tCompat:UpdateBranding()'],
  ['saved preference preservation', COMPAT, 'the preference ignored while unhosted', "self.logo:SetShown(active and db.logo and not combat and not self:LauncherHosted() and true or false)", "self.logo:SetShown(active and not combat and not self:LauncherHosted() and true or false)"],
  ['no polling', COMPAT, 'a ticker polling the host', 'Compat.launcherHost = host\n\tCompat:UpdateBranding()', "Compat.launcherHost = host\n\tC_Timer.After(1, function() Compat:UpdateBranding() end)\n\tCompat:UpdateBranding()"],
  ['BANZAI-only state', COMPAT, 'the standalone hidden whenever BanzaiSland merely exists (API present, not hosting)', 'return ok and hosted == true', 'return true'],
];
const MUTANTS_FONT_BAKEOFF = [
  ['selection lock default', 'dist/BushidoPrivateCompat/FontBakeoff.lua', 'the semantic default no longer resolves to Shojumaru', 'local DEFAULT_KEY = "SHOJUMARU"', 'local DEFAULT_KEY = "INFORMATION"'],
  ['selection lock scale', 'dist/BushidoPrivateCompat/FontBakeoff.lua', 'BANZAI Default loses its 105% base', 'local DEFAULT_SCALE = 1.05', 'local DEFAULT_SCALE = 1'],
  ['selection lock migration', THEME, 'a retired saved face survives normalization', "if not self.DISPLAY_FACE_SET[db.displayFace] then db.displayFace = 'BANZAI_DEFAULT' end", "if false then db.displayFace = 'BANZAI_DEFAULT' end"],
  ['selection lock fallback', 'dist/BushidoPrivateCompat/FontBakeoff.lua', 'unsupported text does not use Information Font as a whole', 'if face.information or not supports(face, text) then return self:SmallFont() end', 'if face.information then return self:SmallFont() end'],
  ['selection lock fallback size', 'dist/BushidoPrivateCompat/FontBakeoff.lua', 'default fallback retains the 105% scaled size', 'if defaultChoice and id == DEFAULT_KEY and path == self:SmallFont() then adjusted = fallbackSize end', 'if defaultChoice and id == DEFAULT_KEY and path == self:SmallFont() then adjusted = size end'],
];
// 1.5.0-dev1 (private Forever proof): the client adapter and what Banzai does differently on WoW Forever. Each mutant
// names the one suite that guards it (client: the adapter on Retail; forever_restore / forever_compat: the Forever stand-in).
const FLAVOR_R = 'dist/BushidoPrivateRestore/Flavor.lua';
const FLAVOR_C = 'dist/BushidoPrivateCompat/Flavor.lua';
const ROLES = 'dist/BushidoPrivateRestore/Roles.lua';
const TAGS = 'dist/BushidoPrivateCompat/Tags.lua';
const BAR = 'dist/BushidoPrivateCompat/Bar.lua';
const SYNC = 'dist/BushidoPrivateRestore/Sync.lua';
const MUTANTS_FOREVER = [
  // the macro-condition adapter (Transform T.AdaptConditions)
  ['condition adapter', TRANSFORM, 'the pet battle condition stays on WoW Forever', 'neverTrue = { petbattle = true },', 'neverTrue = {},', 'client'],
  ['condition adapter', TRANSFORM, 'an always-true condition stays', 'alwaysTrue = { nopetbattle = true },', 'alwaysTrue = {},', 'client'],
  ['condition adapter', TRANSFORM, 'a numbered-spec condition is carried over', 'unknown = { spec = true, nospec = true },', 'unknown = {},', 'client'],
  ['condition adapter', TRANSFORM, 'a bracket that can never be true is kept without its condition (the bar would always hide)', 'if not never then kept[#kept + 1]', 'if true then kept[#kept + 1]', 'client'],
  ['condition adapter', TRANSFORM, 'an emptied setting is written as an empty string', "if string.gsub(out, '[%s;]', '') == '' then return nil, removed end", 'if false then return nil, removed end', 'client'],
  ['condition adapter', TRANSFORM, 'the space before the result is lost with the dropped bracket', 'text = text .. bracket.text .. (i == #kept and finalGap or bracket.gap)', 'text = text .. bracket.text .. bracket.gap', 'client'],
  ['Retail untouched', TRANSFORM, 'Retail conditions are adapted too', 'local rules = T.CLIENTS[flavor]\n\tlocal removed, seen = {}, {}', 'local rules = T.CLIENTS[flavor] or T.CLIENTS.FOREVER\n\tlocal removed, seen = {}, {}', 'client'],
  ['Retail untouched', TRANSFORM, 'the Retail profile is adapted too', "local rules = T.CLIENTS[flavor]\n\tif type(profile) ~= 'table' or not rules then return report end", "local rules = T.CLIENTS[flavor] or T.CLIENTS.FOREVER\n\tif type(profile) ~= 'table' or not rules then return report end", 'client'],
  // the profile adapter (Transform T.AdaptProfile)
  ['profile adapter', TRANSFORM, 'a setting that cannot be carried over is left in the profile', 'if adapted == nil then removals[#removals + 1] = { owner, key } else owner[key] = adapted end', 'if adapted ~= nil then owner[key] = adapted end', 'client'],
  ['profile adapter', TRANSFORM, 'every string is treated as a macro condition', "if key == 'visibility' or string.find(parent, '%.paging$') then", 'if true then', 'client'],
  ['profile adapter', TRANSFORM, 'an unregistered datatext is rewritten', "if value ~= '' and datatexts[value] == false then", "if value ~= '' and datatexts[value] == false then owner[key] = '' end if value ~= '' and datatexts[value] == false then", 'client'],
  ['profile adapter', TRANSFORM, 'a name the client was not asked about is reported as missing', 'if name and tags[name] == false then', 'if name and not tags[name] then', 'client'],
  ['profile adapter', TRANSFORM, 'a tag is named with its prefix', "local first = string.match(bracket, '^.*>()') or 2", 'local first = 2', 'client'],
  // the client and the talent trees (shared/Flavor.lua, as built into Banzai)
  ['client detection', FLAVOR_R, 'no project constants reads as WoW Forever', 'if project ~= nil and camelot ~= nil and project == camelot then return Flavor.FOREVER end', 'if project == camelot then return Flavor.FOREVER end', 'client'],
  ['client detection', FLAVOR_R, 'ElvUI\'s own Forever flag is ignored', "if type(E) == 'table' and E.Forever == true then return Flavor.FOREVER end", '', 'client'],
  ['client detection', FLAVOR_R, 'any interface from 16000 up is WoW Forever (Retail too)', 'if interface and interface >= 16000 and interface < 17000 then return Flavor.FOREVER end', 'if interface and interface >= 16000 then return Flavor.FOREVER end', 'client'],
  ['client detection', FLAVOR_R, 'an older interface is WoW Forever (Classic Era too)', 'if interface and interface >= 16000 and interface < 17000 then return Flavor.FOREVER end', 'if interface and interface < 17000 then return Flavor.FOREVER end', 'client'],
  ['client detection', FLAVOR_R, 'everything exists on every client', 'return not (absent and absent[feature])', 'return true', 'forever_restore'],
  ['talent trees', FLAVOR_R, 'a tie names a tree', 'if not best or tied or best.points <= 0 then return nil, trees end', 'if not best or best.points <= 0 then return nil, trees end', 'forever_restore'],
  ['talent trees', FLAVOR_R, 'no points names a tree', 'if not best or tied or best.points <= 0 then return nil, trees end', 'if not best or tied then return nil, trees end', 'forever_restore'],
  ['talent trees', FLAVOR_R, 'uncommitted points are counted', 'if traits.ConfigHasStagedChanges and First(traits.ConfigHasStagedChanges, configID) ~= false then', 'if false then', 'forever_restore'],
  ['talent trees', FLAVOR_R, 'the list order instead of the game\'s order', 'if a.order ~= b.order then return a.order < b.order end', '', 'forever_restore'],
  ['talent trees', FLAVOR_R, 'a tree without a name is accepted', 'if not (groupID and name) or byGroup[groupID] then return nil end', 'if not groupID then return nil end', 'forever_restore'],
  ['talent trees', FLAVOR_R, 'unreadable points are accepted', 'if not (spent and spent >= 0) or answered[tree] then return nil end', 'if answered[tree] then return nil end', 'forever_restore'],
  ['talent trees', FLAVOR_R, 'a tree answered twice is accepted', 'if not (spent and spent >= 0) or answered[tree] then return nil end', 'if not (spent and spent >= 0) then return nil end', 'forever_restore'],
  ['talent trees', FLAVOR_R, 'pending edits show another configuration\'s trees', 'return kept and kept.configID == configID and kept.trees or nil', 'return kept and kept.trees or nil', 'forever_restore'],
  ['talent trees', FLAVOR_R, 'the talent reading is skipped on WoW Forever', 'if Flavor.IsForever() then\n\t\tlocal tree, trees = Flavor.TalentTree()', 'if false then\n\t\tlocal tree, trees = Flavor.TalentTree()', 'forever_restore'],
  ['role mapping', ROLES, 'the verified Restoration tree loses its HEALER layout', "if role == 'HEALER' or role == 'DPS' then return role, 'verified class/tree position' end", "if role == 'DPS' then return role, 'verified class/tree position' end", 'forever_restore'],
  // APPLY BANZAI on WoW Forever (Restore.lua)
  ['prerequisites', RESTORE, 'a missing required component does not stop the apply', 'if Flavor and Flavor.IsForever() then\n\t\tlocal pre = self:Preflight()\n\t\tif pre.blocked then', 'if false then\n\t\tlocal pre = self:Preflight()\n\t\tif pre.blocked then', 'forever_restore'],
  ['prerequisites', SYNC, 'a blocked apply leaves a pre-Banzai snapshot behind', 'if ns.Flavor and ns.Flavor.IsForever() and ns.Restore.Preflight then', 'if false then', 'forever_restore'],
  ['prerequisites', RESTORE, 'an optional component blocks', "if item.required and (item.state == 'MISSING' or item.state == 'NOT READY') and not out.blocked then", "if (item.state == 'MISSING' or item.state == 'NOT READY') and not out.blocked then", 'forever_restore'],
  ['prerequisites', RESTORE, 'a loaded addon is READY whatever it lacks', "item.state = problem and 'NOT READY' or 'READY'", "item.state = 'READY'", 'forever_restore'],
  ['adapter wiring', RESTORE, 'the adapter does not run at APPLY BANZAI', "self:AdaptClient(reason or 'manual', true)", 'local _ = 0', 'forever_restore'],
  ['adapter wiring', RESTORE, 'the adapter does not run when the character layer is written', "self:AdaptClient('character layer')", 'local _ = 0', 'forever_restore'],
  ['adapter wiring', RESTORE, 'a profile carried over is not adapted while the addons load', "self:AdaptClient('addon loaded')", 'local _ = 0', 'forever_restore'],
  ['adapter wiring', RESTORE, 'a failing adapter stops the apply', 'local ok, report = pcall(T.AdaptProfile, profile, flavor, state.known)', 'local ok, report = true, T.AdaptProfile(profile, flavor, state.known)', 'forever_restore'],
  ['adapter wiring', RESTORE, 'the adapter runs on Retail', "local flavor = Flavor and Flavor.Id() or 'RETAIL'\n\tif not T.CLIENTS[flavor] then return nil end\n\tlocal profile = _G.ElvDB", "local flavor = 'FOREVER'\n\tlocal profile = _G.ElvDB", 'client'],
  ['adapter report', RESTORE, 'a re-apply forgets what was adapted', "local changes = (#report.changes == 0 and type(earlier) == 'table') and earlier or report.changes", 'local changes = report.changes', 'forever_restore'],
  ['adapter report', RESTORE, 'every tag is taken as registered', 'known.tags[name] = ok and method ~= nil', 'known.tags[name] = true', 'forever_restore'],
  // Banzai Art on WoW Forever
  ['no inspect spec', TAGS, 'another player is inspected for a spec', "if ns.Flavor and not ns.Flavor.Has('inspectSpecialization') then return false end", '', 'forever_compat'],
  ['no inspect spec', TAGS, 'another player gets a spec', "elseif IsOtherPlayer(unit) and not (ns.Flavor and not ns.Flavor.Has('inspectSpecialization')) then", 'elseif IsOtherPlayer(unit) then', 'forever_compat'],
  ['talent identity', TAGS, 'the identity line skips the talent tree', 'if Flavor and Flavor.IsForever() then\n\t\tlocal spec = Flavor.PlayerSpec()\n\t\treturn spec and spec.name or nil', 'if false then\n\t\tlocal spec = Flavor.PlayerSpec()\n\t\treturn spec and spec.name or nil', 'forever_compat'],
  ['talent identity', ID_LUA, 'the Fabled icon ignores Jiberish Icons\' talent reading', 'if ns.Flavor and ns.Flavor.IsForever() then\n\t\t\tlocal JI = Jiberish()', 'if false then\n\t\t\tlocal JI = Jiberish()', 'forever_compat'],
  ['no inspect spec', ID_LUA, 'another player gets spec art', 'if ns.Flavor and ns.Flavor.IsForever() then return nil end\n\tif arenaIndex and GetArenaOpponentSpec then', 'if arenaIndex and GetArenaOpponentSpec then', 'forever_compat'],
  ['no inspect spec', ID_LUA, 'arena preparation reads the starter ID', 'if ns.Flavor and ns.Flavor.IsForever() then return nil end -- 1.5.0-dev1: a starter ID there', 'do end -- 1.5.0-dev1: a starter ID there', 'forever_compat'],
  ['absent entries', BAR, 'every panel entry shows on every client', 'return not (def.needs and Flavor and not Flavor.Has(def.needs))', 'return true', 'forever_compat'],
  ['absent entries', FLAVOR_C, 'everything exists on every client (Banzai Art)', 'return not (absent and absent[feature])', 'return true', 'forever_compat'],
];
// 1.5.0-dev3 (private Forever proof): the Forever chat layout, the window skins' load order, enable / disable, optional-addon
// absence, material selection, adapter ownership, and the Restore side. Each mutant names the suite that guards it.
const CHAT = 'dist/BushidoPrivateCompat/ChatLayout.lua';
const SKINS = 'dist/BushidoPrivateCompat/Skins.lua';
const ADAPT = 'dist/BushidoPrivateCompat/SkinAdapters.lua';
const OPTIONS = 'dist/BushidoPrivateRestore/Options.lua';
const FS = 'forever_skins';
const MUTANTS_DEV3 = [
  // chat layout application
  ['chat layout', CHAT, 'the stray window is never docked', 'local ok = Call(dockFrame, item.chat, count + 1, false)', 'local ok = true', FS],
  ['chat layout', CHAT, 'the docked window takes the place of General on show', 'count + 1, false)', 'count + 1, true)', FS],
  ['chat layout', CHAT, 'General is not made ElvUI\'s left-panel window', 'profile.panelSnapLeftID = id', 'profile.panelSnapLeftID = nil', FS],
  ['chat layout', CHAT, 'ElvUI is not asked to position its chat windows', "if type(CH.PositionChats) == 'function' then Call(CH.PositionChats, CH) end", '', FS],
  ['chat layout', CHAT, 'a window floating anywhere is docked', 'if Chat.Overlaps(chat, zone) then', 'if true then', FS],
  ['chat layout', CHAT, 'a whisper window is docked', ' and not chat.isTemporary', '', FS],
  ['chat layout', CHAT, 'the combat log is docked', 'and not (_G.IsCombatLog and _G.IsCombatLog(chat)) then', 'then', FS],
  ['chat layout', CHAT, 'chat windows are docked in combat', "\tif InCombatLockdown() then\n\t\tself.pending = true\n\t\treturn false, 'waiting (combat)'\n\tend", '', FS],
  ['chat layout', CHAT, 'the chat is arranged off the Banzai profile', 'return (ns.Flavor and ns.Flavor.IsForever() and Compat.Active() and Theme:DB().chatFrame and true) or false', 'return (ns.Flavor and ns.Flavor.IsForever() and Theme:DB().chatFrame and true) or false', FS],
  ['chat layout', CHAT, 'the chat is arranged with the Banzai chat frame off', 'return (ns.Flavor and ns.Flavor.IsForever() and Compat.Active() and Theme:DB().chatFrame and true) or false', 'return (ns.Flavor and ns.Flavor.IsForever() and Compat.Active() and true) or false', FS],
  ['Retail untouched', CHAT, 'the chat is arranged on Retail too', 'return (ns.Flavor and ns.Flavor.IsForever() and Compat.Active() and Theme:DB().chatFrame and true) or false', 'return (Compat.Active() and Theme:DB().chatFrame and true) or false', 'retail_skins'],
  // Restore behaviour of the chat adapter
  ['restore', CHAT, 'where a docked window was is not kept', 'saved[item.frame] = Placement(item) or before or false -- where it is now', 'saved[item.frame] = before or false -- where it is now', FS],
  ['restore', CHAT, 'an older place is kept when a window is docked again', 'saved[item.frame] = Placement(item) or before or false -- where it is now', 'saved[item.frame] = before or Placement(item) or false -- where it is now', FS],
  ['restore', CHAT, 'a hand-back blocked by combat is forgotten', 'self.pending = (count == nil) -- blocked by combat', 'self.pending = false -- blocked by combat', FS],
  ['chat layout', CHAT, 'ElvUI does not position its chat windows after a dock when it already holds General', "if docked and type(CH.PositionChats) == 'function' then Call(CH.PositionChats, CH) end", '', FS],
  ['chat layout', COMPAT, 'the chat windows and skins are passed over on every roster change', ' and not self.rosterBuild then', ' then', FS],
  ['material', SKINS, 'ElvUI\'s recolour of a cleared panel is not followed', 'if panel ~= nil and muted[panel] ~= nil then Skins:Mute(panel) end', '', FS],
  ['ownership', SKINS, 'any ElvUI panel is cleared when ElvUI recolours it', 'if panel ~= nil and muted[panel] ~= nil then Skins:Mute(panel) end', 'if panel ~= nil then Skins:Mute(panel) end', FS],
  ['restore', OPTIONS, 'the glass opacity does not reach ElvUI\'s panels', 'if R.ApplyElvUIPanels then R:ApplyElvUIPanels() end Notify() end, { isPercent = true }),', 'Notify() end, { isPercent = true }),', 'forever_restore'],
  ['restore', CHAT, 'a window renamed since is undocked too', " and (type(place) ~= 'table' or place.name == WindowName(chat))", '', FS],
  ['restore', CHAT, 'the General window can be undocked', 'if Usable(chat) and chat ~= primary and chat.isDocked and type(undock)', 'if Usable(chat) and chat.isDocked and type(undock)', FS],
  ['restore', CHAT, 'the record of docked windows is never cleared', '\tTheme:DB().chatDocked = nil\n\tself.state = { reason = reason, released = count }', '\tself.state = { reason = reason, released = count }', FS],
  ['restore', CHAT, 'a handed-back window is not put where it was', "chat:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', place.x, place.y)", '', FS],
  ['restore', CHAT, 'switching the chat frame off keeps the windows docked', "local count, why = self:Release('chat frame off')", 'local count, why = 0, nil', FS],
  ['restore', RESTORE, 'RESTORE PRE-BANZAI does not hand the chat windows back', "local ok, count = pcall(art.ChatLayout.Release, art.ChatLayout, 'restore')", 'local ok, count = true, 0', 'forever_restore'],
  // load order
  ['load order', SKINS, 'a late window is skinned before its owner\'s own skin ran', 'if C_Timer and C_Timer.After then C_Timer.After(0, run) else run() end\n\treturn #mine', 'run()\n\treturn #mine', FS],
  ['load order', SKINS, 'any addon loading triggers every adapter', 'if adapter.addon == name then mine[#mine + 1] = adapter end', 'mine[#mine + 1] = adapter', FS],
  ['load order', SKINS, 'an addon loading later is ignored', "if event == 'ADDON_LOADED' then\n\t\tSkins:OnAddonLoaded(name)", "if event == 'ADDON_LOADED' then\n\t\tdo end", FS],
  ['load order', SKINS, 'windows are skinned in combat', "\tif InCombatLockdown() then\n\t\tself.pending = true\n\t\tstate.status = 'COMBAT'\n\t\treturn state.status\n\tend", '', FS],
  ['load order', SKINS, 'what waited for combat is never done', '\telseif Skins.pending then\n\t\tSkins.pending = false', '\telseif false then\n\t\tSkins.pending = false', FS],
  ['load order', SKINS, 'the OnShow post-hook is made again at every pass', "if not hooked[window] and window.HookScript then\n\t\thooked[window] = adapter\n\t\twindow:HookScript('OnShow', function() Skins:Touch(hooked[window]) end)\n\tend\n\treturn true", "if window.HookScript then\n\t\thooked[window] = adapter\n\t\twindow:HookScript('OnShow', function() Skins:Touch(hooked[window]) end)\n\tend\n\treturn true", FS],
  ['load order', SKINS, 'an adapter attaches again at every pass', 'adapter.attached = (ok and result ~= false) or nil', 'adapter.attached = nil', FS],
  // skin enable / disable
  ['enable / disable', SKINS, 'a skin ignores its switch', 'return (Skins.Supported() and Compat.Active() and self:GroupEnabled(id)) or false', 'return (Skins.Supported() and Compat.Active()) or false', FS],
  ['enable / disable', SKINS, 'windows are skinned off the Banzai profile', 'return (Skins.Supported() and Compat.Active() and self:GroupEnabled(id)) or false', 'return (Skins.Supported() and self:GroupEnabled(id)) or false', FS],
  ['enable / disable', SKINS, 'one switch governs every group', 'return Theme:DB()[group.key] and true or false', 'return Theme:DB().skinBlizzard and true or false', FS],
  ['enable / disable', SKINS, 'a switched-off skin stays on the window', "for _, spec in ipairs(list) do self:UnskinWindow(adapter, spec) end\n\t\tstate.status, state.detail, state.count = 'OFF', nil, 0", "state.status, state.detail, state.count = 'OFF', nil, 0", FS],
  ['enable / disable', SKINS, 'taking the skin off leaves ElvUI\'s panel clear', '\tif s.base then\n\t\tself:Unmute(s.base)\n\t\ts.base = nil\n\tend', '', FS],
  ['enable / disable', SKINS, 'taking the skin off leaves the BANZAI heading font', '\tif s.title then\n\t\tself:RestoreTitle(s.title)\n\t\ts.title = nil\n\tend', '', FS],
  ['enable / disable', THEME, 'ElvUI panels are recoloured by default', 'skinElvUI = false,', 'skinElvUI = true,', FS],
  ['enable / disable', THEME, 'a damaged switch value is kept', "if type(db[key]) ~= 'boolean' then db[key] = self.DEFAULTS[key] end", '', 'retail_skins'],
  ['Retail untouched', SKINS, 'windows are skinned on Retail', 'return (ns.Flavor and ns.Flavor.IsForever()) or false', 'return true', 'retail_skins'],
  // optional-addon absence
  ['optional addon absent', SKINS, 'an adapter works on an addon that is not loaded', 'if not AddonLoaded(adapter.requires) then', 'if false then', FS],
  ['optional addon absent', ADAPT, 'Baganator\'s item buttons and search box are treated as windows', "if type(details) ~= 'table' or details.regionType ~= 'ButtonFrame' then return false end", "if type(details) ~= 'table' then return false end", FS],
  ['optional addon absent', ADAPT, 'Baganator is skinned under any of its themes', "if current ~= 'elvui' then return false,", 'if false then return false,', FS],
  // material selection
  ['material', SKINS, 'the material is always glass', "if mode == 'SOLID' or mode == 'PARCHMENT' then return mode end", 'if false then return mode end', FS],
  ['material', SKINS, 'parchment is laid on a window without a heading band', 'local band = parchment and s.header ~= nil and s.header > 0', 'local band = parchment', FS],
  ['material', SKINS, 'the parchment band shows on glass and solid', 'local band = parchment and s.header ~= nil and s.header > 0', 'local band = s.header ~= nil and s.header > 0', FS],
  ['material', SKINS, 'a window\'s glass may be as thin as the HUD\'s', 'Theme:Glass(s.glass, math.max(self.GLASS_MIN, tonumber(db.glassOpacity) or 0.72))', 'Theme:Glass(s.glass, tonumber(db.glassOpacity) or 0.72)', FS],
  ['material', SKINS, 'the heading is inked on a dark surface', 'self:StyleTitle(fs, s.banded)', 'self:StyleTitle(fs, true)', FS],
  ['material', SKINS, 'the ink stays when the parchment goes', "elseif saved.inked and type(saved.r) == 'number' then", 'elseif false then', FS],
  ['material', SKINS, 'the glass lies over ElvUI\'s opaque panel', 'if base and self:Mute(base) then\n\t\ts.base = base', 'if false then\n\t\ts.base = base', FS],
  ['material', SKINS, 'ElvUI\'s recoloured panel is not cleared again', '\telseif a ~= 0 then\n\t\tmuted[base] = a', '\telseif false then\n\t\tmuted[base] = a', FS],
  // adapter ownership
  ['ownership', SKINS, 'a frame BANZAI already owns can be skinned a second time', ' and not self.GROUP[adapter.group].owned', '', FS],
  ['ownership', ADAPT, 'a window ElvUI has not skinned gets the surface (BANZAI would cover stock art)', "if Skins.Base(spec.frame) then return true end\n\treturn false, 'ElvUI has not skinned it'", "do return true end\n\treturn false, 'ElvUI has not skinned it'", FS],
  ['ownership', ADAPT, 'Zygor is re-tinted while its skin is off', "if not Skins:Owns('zygor') then return end", '', FS],
  ['ownership', ADAPT, 'Zygor\'s own opacity is overridden', 'alpha * (ownAlpha or 1) }', 'alpha }', FS],
  ['ownership', ADAPT, 'BANZAI\'s own tint is taken for Zygor\'s colour', 'if not Same(current, self.set[part.id]) then self.own[part.id] = current end', 'self.own[part.id] = current', FS],
  ['ownership', ADAPT, 'switching Zygor off leaves the BANZAI colours on it', 'if on then self:Tint(material) else self:Untint() end', 'if on then self:Tint(material) end', FS],
  ['ownership', ADAPT, 'Zygor\'s skin pass is not followed', "if type(viewer[method]) == 'function' then hooksecurefunc(viewer, method, Zygor.AfterSkin) end", '', FS],
  ['ownership', ADAPT, 'a BANZAI surface is laid over Zygor\'s own body', 'return { { frame = bar, anchor = bar, accentOnly = true } }', 'return { { frame = bar, anchor = bar } }', FS],
  ['ownership', COMPAT, 'the dev2 button containment runs beside the button addon', "\tlocal owner = Compat.MinimapButtonManager()\n\tif owner then\n\t\tself.minimapButtonsPending = nil\n\t\treturn false, 'left to ' .. owner\n\tend", '', FS],
  ['ownership', COMPAT, 'Eltruism\'s button bar is driven beside the button addon', "\tif Compat.MinimapButtonManager() then -- 1.5.0-dev3: the button addon's business; Eltruism's bar is not driven from here\n\t\tself.minimapButtonsPending = nil\n\t\treturn\n\tend", '', FS],
  ['ownership', COMPAT, 'a button addon is always assumed (dev2 containment lost without one)', 'if loaded(name) then return name end', 'do return name end', 'forever_compat'],
  ['ownership', RESTORE, 'the button addon\'s position is written on WoW Forever', "if Flavor and Flavor.IsForever() then return 'left to MinimapButtonButton' end", '', 'forever_restore'],
  ['Retail untouched', RESTORE, 'the button addon is left alone on Retail too (1.4.0 placed it)', "if Flavor and Flavor.IsForever() then return 'left to MinimapButtonButton' end", "do return 'left to MinimapButtonButton' end", 'client'],
  // Restore side of the window skins
  ['restore', RESTORE, 'ELVUI PANELS is written with its switch off', "local on = CompatSetting('skinElvUI', false) == true", 'local on = true', 'forever_restore'],
  ['restore', RESTORE, 'BANZAI\'s own tone is recorded as the profile\'s panel colour', 'elseif not SameColor(general.backdropfadecolor, state.written) and not SameColor(general.backdropfadecolor, want) then', 'elseif not SameColor(general.backdropfadecolor, want) then', 'forever_restore'],
  ['restore', RESTORE, 'a rebuilt profile\'s own panel colour is never recorded', 'elseif not SameColor(general.backdropfadecolor, state.written) and not SameColor(general.backdropfadecolor, want) then', 'elseif false then', 'forever_restore'],
  ['restore', RESTORE, 'switching ELVUI PANELS off leaves the BANZAI tone', "general.backdropfadecolor = T.DeepCopy(db.elvuiPanels.previous) or nil -- (none before: ElvUI's own default again)", '', 'forever_restore'],
  ['restore', RESTORE, 'ElvUI is told to recolour in combat', " and not InCombatLockdown() then\n\t\tif type(E.UpdateMedia) == 'function'", " then\n\t\tif type(E.UpdateMedia) == 'function'", 'forever_restore'],
  ['restore', RESTORE, 'any setting passes as a window-skin switch', 'if not self.WINDOW_SKINS[key] then return false end', '', 'forever_restore'],
  ['Retail untouched', RESTORE, 'the ElvUI panel colour is written on Retail', "if not (skins and skins.Supported and skins.Supported()) then return 'not on this client' end", "if not skins then return 'not on this client' end", 'client'],
  ['Retail untouched', OPTIONS, 'the WINDOW SKINS page shows on Retail', '}, { hidden = function() return not Options.SkinsSupported() end }),', '}, { hidden = function() return false end }),', 'client'],
];
// 1.5.0 release: what may be in a package, which clients it is for, and how they are named to the platforms
// (tools/release.js, tools/publish.js; guarded by tests/test_release.js).
const RELEASE_JS = 'tools/release.js';
const PUBLISH_JS = 'tools/publish.js';
const MUTANTS_RELEASE = [
  ['package scan', RELEASE_JS, 'a -dev version in a TOC may ship', '{ re: /^## Version:.*-(dev|RC)/i,', '{ re: /^## Version:.*-(RC)/i,', 'release'],
  ['package scan', RELEASE_JS, 'the proof label may stand anywhere', 'allow: (f, line) => /(Theme|Restore)\\.lua$/.test(f) && ', 'allow: (f, line) => true || ', 'release'],
  ['package scan', RELEASE_JS, 'only the first occurrence in a file is judged', 'for (const m of text.matchAll(every)) {', 'for (const m of [...text.matchAll(every)].slice(0, 1)) {', 'release'],
  ['package scan', RELEASE_JS, 'any Discord invite may stand in the documentation', " && /https:\\/\\/discord\\.gg\\/(edwwzTbWBd|Z2pBTcwMnF)\\b/.test(line || '')", '', 'release'],
  ['package scan', RELEASE_JS, 'a proof document may ship', '[/FOREVER-PROOF|FOREVER-PREP|mutation-|', '[/FOREVER-PREP|mutation-|', 'release'],
  ['package scan', RELEASE_JS, 'a Forever backup snapshot name may ship', '{ re: /BANZAI-UI-Forever-Backups|forever-dev\\d+-\\d{8}/,', '{ re: /BANZAI-UI-Forever-Backups-never/,', 'release'],
  ['clients', RELEASE_JS, 'Retail is advertised as WoW Forever', "(n >= 16000 && n < 17000 ? 'forever' : 'mainline')", "(n >= 16000 ? 'forever' : 'mainline')", 'release'],
  ['clients', RELEASE_JS, 'WoW Forever is advertised as Retail', "(n >= 16000 && n < 17000 ? 'forever' : 'mainline')", "(n >= 16000 && n < 17000 ? 'mainline' : 'mainline')", 'release'],
  ['clients', PUBLISH_JS, 'the patch string is derived wrongly', '`${Math.floor(n / 10000)}.', '`${Math.floor(n / 1000)}.', 'release'],
  ['clients', PUBLISH_JS, 'WoW Forever is sent to CurseForge as a Retail version', 'forever: 88568', 'forever: 517', 'release'],
];
// 1.5.1 BANZAI Weave (dev2: the approved slashed surface, filled and empty part alike): only the contracts of the bar
// texture - the selection (Smooth / Weave, the default), the active fill routing (the sheet over the whole bar, pixel
// locked, never tied to the fill), the empty texture routing (the dark neutral surface under the fill, a bar's own
// track), the fallback (unknown choice, refused file, refused bar, no size), the media lookup, the setting's
// persistence, the owned-surface routing, the overlay preservation (regions of the bar, nothing re-levelled) and the
// asset itself.   node tools/mutate.js weave [word]
const WEAVE_JS = 'tools/lib/weave.js';
const COOLDOWN = 'dist/BushidoPrivateCompat/CooldownBars.lua';
const PLATE = 'dist/BushidoPrivateCompat/TargetPlate.lua';
const MUTANTS_WEAVE = [
  // selection
  // the default (1.5.1: BANZAI Weave) and the upgrade
  ['default', THEME, 'BANZAI Smooth is still the default', "\tbarTexture = 'WEAVE',       -- WEAVE", "\tbarTexture = 'SMOOTH',       -- WEAVE", 'barweave'],
  ['default', THEME, 'an unknown choice becomes BANZAI Smooth, not the default', "db.barTexture = self.BAR_TEXTURE_DEFAULT end -- 1.5.1: an unknown bar texture is the BANZAI default", "db.barTexture = self.BAR_TEXTURE_FALLBACK end -- 1.5.1: an unknown bar texture is the BANZAI default", 'barweave'],
  ['default', THEME, 'a private proof\'s written Smooth is kept as if it were a choice (no upgrade step)', "\t\tdb.barTexture = nil\n\tend,\n\t[9] = function(db)", "\tend,\n\t[9] = function(db)", 'barweave'],
  ['default', THEME, 'the upgrade step never runs (the schema is not raised)', 'Theme.SCHEMA = 10\n', 'Theme.SCHEMA = 9\n', 'barweave'],
  ['default', THEME, 'the upgrade step runs at every load (a chosen BANZAI Smooth is lost)', "\t\tdb.schema = self.SCHEMA\n", "\t\tdb.schema = self.SCHEMA - 1\n", 'barweave'],
  ['default', THEME, 'the default listed second', "Theme.BAR_TEXTURE_ORDER = { 'WEAVE', 'SMOOTH' }", "Theme.BAR_TEXTURE_ORDER = { 'SMOOTH', 'WEAVE' }", 'barweave'],
  ['default', RESTORE, 'the settings read BANZAI Smooth for a character without a choice', "Restore.BAR_TEXTURE_DEFAULT = 'WEAVE'", "Restore.BAR_TEXTURE_DEFAULT = 'SMOOTH'"],
  ['default', OPTIONS, 'BANZAI Smooth is marked as the default on the page', "the empty part dark (default)', SMOOTH = R.BAR_TEXTURES.SMOOTH .. '   one continuous surface' },", "the empty part dark', SMOOTH = R.BAR_TEXTURES.SMOOTH .. '   one continuous surface (default)' },"],
  ['default', RESTORE, 'the page lists BANZAI Smooth first', "Restore.BAR_TEXTURE_ORDER = { 'WEAVE', 'SMOOTH' }", "Restore.BAR_TEXTURE_ORDER = { 'SMOOTH', 'WEAVE' }"],
  ['default', SPLIT, 'the sample\'s weave sheet is not requested at load (asked of the disk when the sample shows)', ", Theme.WHITE, Theme.MEDIA .. Theme.BAR_TEXTURES.WEAVE.strands }", ", Theme.WHITE }", 'test_compat'],
  ['selection', THEME, 'the weave is drawn whatever is chosen', "\treturn key\nend\n\nfunction Theme:BarTexture()", "\treturn 'WEAVE'\nend\n\nfunction Theme:BarTexture()", 'barweave'],
  ['selection', THEME, 'BANZAI Smooth never hides the sheet again', '\tentry.sheet:SetShown(on)', '\tentry.sheet:SetShown(true)', 'barweave'],
  ['selection', THEME, 'BANZAI Smooth builds on the bar too (something is made on every bar)', "\tif on and not entry.sheet then\n", "\tif not entry.sheet then\n", 'barweave'],
  ['selection', COMPAT, 'a new choice is not drawn until something else refreshes', "\tTheme:RefreshBarWeave() -- 1.5.1: the bar texture in use, on every bar BANZAI gave it to\n", '', 'barweave'],
  ['selection', THEME, 'the weave stays when Banzai Art is switched off', ' and not (compat and compat.Active and not compat.Active())', '', 'barweave'],
  ['selection', THEME, 'a bar told to hide its weave (the old target\'s plate) shows it anyway', '\tentry.shown = shown and true or false', '\tentry.shown = true', 'barweave'],
  // active fill routing: the sheet
  ['active fill', THEME, 'the sheet under the fill (no slashes on the colour)', "\tlocal sheet = bar:CreateTexture(nil, 'OVERLAY', nil, -8)", "\tlocal sheet = bar:CreateTexture(nil, 'BACKGROUND', nil, -8)", 'barweave'],
  ['active fill', THEME, 'the sheet tied to the fill (no slashes on the empty part)', "\tsheet:SetAllPoints(bar)\n\tsheet:Hide()", "\tsheet:SetAllPoints(bar:GetStatusBarTexture())\n\tsheet:Hide()", 'barweave'],
  ['active fill', THEME, 'the sheet counted in UI units (the slashes grow with the UI scale)', '\t\t\t\tsheet:SetTexCoord(0, w * px / W.width, 0, h * px / W.height)', '\t\t\t\tsheet:SetTexCoord(0, w / W.width, 0, h / W.height)', 'barweave'],
  ['active fill', THEME, 'one sheet stretched over the bar', '\t\t\t\tsheet:SetTexCoord(0, w * px / W.width, 0, h * px / W.height)', '\t\t\t\tsheet:SetTexCoord(0, 1, 0, 1)', 'barweave'],
  ['active fill', THEME, 'the sheet counted square (the slashes squeezed flat)', '\t\t\t\tsheet:SetTexCoord(0, w * px / W.width, 0, h * px / W.height)', '\t\t\t\tsheet:SetTexCoord(0, w * px / W.width, 0, h * px / W.width)', 'barweave'],
  ['active fill', THEME, 'the sheet clamped, not repeated', "pcall(sheet.SetTexture, sheet, path, 'REPEAT', 'REPEAT', 'NEAREST')", "pcall(sheet.SetTexture, sheet, path, 'CLAMP', 'CLAMP', 'NEAREST')", 'barweave'],
  ['active fill', THEME, 'the texels blended (soft)', "pcall(sheet.SetTexture, sheet, path, 'REPEAT', 'REPEAT', 'NEAREST')", "pcall(sheet.SetTexture, sheet, path, 'REPEAT', 'REPEAT', 'LINEAR')", 'barweave'],
  ['active fill', THEME, 'a new bar size is not laid out', "\tsizer:SetScript('OnSizeChanged', function() Theme:PaintBarWeave(entry) end)\n", '', 'barweave'],
  ['active fill', THEME, 'a bar gets a second sheet when it is asked again', '\tlocal entry = weaveOf[bar]\n\tif not entry then', '\tlocal entry = nil\n\tif not entry then', 'barweave'],
  ['active fill', THEME, 'the bar\'s own fill faded out under the sheet', "\tsheet:SetAllPoints(bar)\n\tsheet:Hide()", "\tsheet:SetAllPoints(bar)\n\tsheet:Hide()\n\tbar:GetStatusBarTexture():SetAlpha(0)", 'barweave'],
  // empty texture routing: the surface under the fill
  ['empty texture', THEME, 'no empty surface (the slashes vanish on the near-black trough)', "\t\tif on then self:WeaveEmpty(entry.base) end\n\t\tentry.base:SetShown(on)", "\t\tentry.base:SetShown(false)", 'barweave'],
  ['empty texture', THEME, 'the empty surface over the fill (the colour covered)', "\t\tbase = bar:CreateTexture(nil, 'BORDER', nil, 7)", "\t\tbase = bar:CreateTexture(nil, 'OVERLAY', nil, 7)", 'barweave'],
  ['empty texture', THEME, 'the empty surface tied to the fill, not the whole bar', "\t\tbase:SetAllPoints(bar)\n\t\tbase:Hide()", "\t\tbase:SetAllPoints(bar:GetStatusBarTexture())\n\t\tbase:Hide()", 'barweave'],
  ['empty texture', THEME, 'the empty part as bright as a fill', 'top = { 0.150, 0.182, 0.168 }', 'top = { 0.750, 0.782, 0.768 }', 'barweave'],
  ['empty texture', THEME, 'the empty part black (the slashes cannot be seen)', 'empty = { bottom = { 0.085, 0.108, 0.098 }, top = { 0.150, 0.182, 0.168 }', 'empty = { bottom = { 0.010, 0.012, 0.011 }, top = { 0.020, 0.024, 0.022 }', 'barweave'],
  ['empty texture', THEME, 'the empty part tinted like health (green)', 'top = { 0.150, 0.182, 0.168 }', 'top = { 0.050, 0.300, 0.080 }', 'barweave'],
  ['empty texture', THEME, 'the empty part translucent (it fades with what is behind the bar)', 'top = { 0.150, 0.182, 0.168 }, alpha = 1 }', 'top = { 0.150, 0.182, 0.168 }, alpha = 0.4 }', 'barweave'],
  ['empty texture', THEME, 'the empty surface left on under BANZAI Smooth', "\t\tif on then self:WeaveEmpty(entry.base) end\n\t\tentry.base:SetShown(on)", "\t\tif on then self:WeaveEmpty(entry.base) end\n\t\tentry.base:SetShown(true)", 'barweave'],
  ['empty texture', THEME, 'a bar\'s own track is ignored (a second surface is made)', "\tlocal base = entry.track\n", "\tlocal base = nil\n", 'barweave'],
  ['empty texture', THEME, 'a bar\'s own track is not coloured for the weave', "\t\tself:WeaveEmpty(entry.base) -- BANZAI's own track of this bar: the textured empty surface ...", "\t\tself:Trough(entry.base) -- BANZAI's own track of this bar: the textured empty surface ...", 'barweave'],
  ['empty texture', THEME, 'a bar\'s own track keeps the weave colour under BANZAI Smooth', "\t\tself:Trough(entry.base)     -- ... and the plain dark trough again", "\t\tself:WeaveEmpty(entry.base)     -- ... and the plain dark trough again", 'barweave'],
  ['empty texture', SPLIT, 'the split bars\' track is not the empty surface', 'weave = Theme:BarWeave(bar, track) } -- 1.5.1', 'weave = Theme:BarWeave(bar) } -- 1.5.1', 'barweave'],
  ['empty texture', COOLDOWN, 'the cooldown bars\' track is not the empty surface', '\tbar.weave = Theme:BarWeave(bar.status, bar.track) -- 1.5.1', '\tbar.weave = Theme:BarWeave(bar.status) -- 1.5.1', 'barweave'],
  // fallback
  ['fallback', THEME, 'an unknown choice is kept in the settings', "\tif not self.BAR_TEXTURES[db.barTexture] then db.barTexture = self.BAR_TEXTURE_DEFAULT end -- 1.5.1: an unknown bar texture is the BANZAI default\n", '', 'barweave'],
  ['fallback', THEME, 'the fallback is the weave itself (a refused file is still the texture in use)', "Theme.BAR_TEXTURE_FALLBACK = 'SMOOTH'", "Theme.BAR_TEXTURE_FALLBACK = 'WEAVE'", 'barweave'],
  // (not a mutant: Theme:BarTextureKey's own "if not def" guard. Theme:DB() has already brought an unknown value back to
  // BANZAI Smooth when the key is read, so changing the guard changes nothing a test could see - it is a second line of
  // defence only. The first line is the mutant above.)
  ['fallback', THEME, 'a refused weave file is not noticed when it is set', '\t\t\tif loaded == false then', '\t\t\tif loaded == nil then', 'barweave'],
  ['fallback', THEME, 'a refused file is forgotten (BANZAI Weave still reported in use)', "\t\t\t\tbarMedia[def.strands] = false -- refused after all: BANZAI Smooth from here on\n", '', 'barweave'],
  ['fallback', THEME, 'the probe ignores a refusal', 'if self.barProbe:SetTexture(self.MEDIA .. file) == false then barMedia[file] = false end', 'if self.barProbe:SetTexture(self.MEDIA .. file) == nil then barMedia[file] = false end', 'barweave'],
  ['fallback', THEME, 'a texture whose files are refused is still the one in use', "\tif def.strands and not (self:BarMediaOK(def.strands) and self:BarMediaOK(def.file)) then return self.BAR_TEXTURE_FALLBACK end\n", '', 'barweave'],
  ['fallback', THEME, 'a bar the client refuses to build on raises an error', '\t\t\tok, built = pcall(BuildWeave, entry)', '\t\t\tok, built = true, BuildWeave(entry)', 'barweave'],
  ['fallback', THEME, 'a refused bar is tried again at every refresh', '\t\t\tif not ok then entry.refused = true end\n', '', 'barweave'],
  ['fallback', THEME, 'a bar without a size is drawn anyway (a stretched or empty sheet)', "\tif type(w) ~= 'number' or type(h) ~= 'number' or IsSecret(w) or IsSecret(h) or w < 1 or h < 1 then return nil end", "\tif type(w) ~= 'number' or type(h) ~= 'number' then return 1, 1 end", 'barweave'],
  // media lookup
  ['media lookup', THEME, 'BANZAI Weave registered with the smooth file', "media:Register('statusbar', def.label, Theme.MEDIA .. def.file .. '.tga')", "media:Register('statusbar', def.label, Theme.MEDIA .. 'BanzaiBar' .. '.tga')", 'barweave'],
  ['media lookup', THEME, 'the textures registered under their keys, not their names', "media:Register('statusbar', def.label, Theme.MEDIA .. def.file .. '.tga')", "media:Register('statusbar', key, Theme.MEDIA .. def.file .. '.tga')", 'barweave'],
  ['media lookup', THEME, 'the old "Banzai" name no longer registered', "\t\tmedia:Register('statusbar', 'Banzai', Theme.MEDIA .. 'BanzaiBar.tga')\n", '', 'barweave'],
  ['media lookup', THEME, 'the sheet is the opaque tile (a grey sheet over the bar)', "\t\t\tlocal path = self.MEDIA .. def.strands", "\t\t\tlocal path = self.MEDIA .. def.file", 'barweave'],
  ['media lookup', THEME, 'BANZAI Weave names the smooth file', "WEAVE = { label = 'BANZAI Weave', file = 'BanzaiWeave', strands = 'BanzaiWeaveStrands' }", "WEAVE = { label = 'BANZAI Weave', file = 'BanzaiBar', strands = 'BanzaiWeaveStrands' }", 'barweave'],
  ['media lookup', THEME, 'the addon counts a sheet of another size', 'Theme.WEAVE = { width = 256, height = 64,', 'Theme.WEAVE = { width = 32, height = 32,', 'weave'],
  // settings persistence
  ['settings persistence', THEME, 'the setting is not a saved Banzai Art setting', "\tbarTexture = 'WEAVE',       -- WEAVE (BANZAI Weave, the default: the slashed surface, filled and empty) | SMOOTH (BANZAI Smooth: one continuous surface)\n", '', 'barweave'],
  ['settings persistence', RESTORE, 'the choice is not written', "\tCompatSet('barTexture', value)\n\treturn value", '\treturn value'],
  ['settings persistence', RESTORE, 'any name is written', '\tif not self.BAR_TEXTURES[value] then return nil end\n\tCompatSet', '\tCompatSet'],
  ['settings persistence', RESTORE, 'the choice is read from another setting', "\tlocal chosen = CompatSetting('barTexture', self.BAR_TEXTURE_DEFAULT)", "\tlocal chosen = CompatSetting('smoothBars', self.BAR_TEXTURE_DEFAULT)"],
  ['settings persistence', RESTORE, 'choosing asks for a reload', "\tCompatSet('barTexture', value)\n\treturn value", "\tCompatSet('barTexture', value)\n\tStaticPopup_Show('BANZAI_RELOAD')\n\treturn value"],
  ['settings persistence', RESTORE, 'choosing writes the weave into the ElvUI profile', "\tCompatSet('barTexture', value)\n\treturn value", "\tCompatSet('barTexture', value)\n\tlocal profile = BanzaiProfile()\n\tif profile then profile.unitframe.statusbar = self.BAR_TEXTURES[value] end\n\treturn value"],
  ['settings persistence', OPTIONS, 'the page always shows BANZAI Smooth', 'get = function() return (R:BarTexture()) end', "get = function() return 'SMOOTH' end"],
  ['settings persistence', OPTIONS, 'the page does not write the choice', 'set = function(_, value) R:SetBarTexture(value) Notify() end', 'set = function(_, value) Notify() end'],
  ['settings persistence', RESTORE, '/banzai bars does nothing', "if argument ~= '' and not Restore:SetBarTexture(argument) then Print('bar texture: smooth or weave') end", "if argument ~= '' and false then Print('bar texture: smooth or weave') end"],
  ['settings persistence', RESTORE, 'a fallback is not reported', "\tif used ~= chosen then text = text .. ' (not available on this install: '", "\tif false then text = text .. ' (not available on this install: '"],
  // owned-surface routing
  ['owned-surface routing', SPLIT, 'the split bars\' surfaces get no bar texture', 'weave = Theme:BarWeave(bar, track) } -- 1.5.1', 'weave = nil } -- 1.5.1', 'barweave'],
  ['owned-surface routing', CASTBAR, 'the cast bar gets no bar texture', '\tbar.weave = Theme:BarWeave(status)\n', '', 'barweave'],
  ['owned-surface routing', CASTBAR, 'the weave on the cast bar\'s whole frame (bamboo and glass), not its status bar', '\tbar.weave = Theme:BarWeave(status)\n', '\tbar.weave = Theme:BarWeave(bar)\n', 'barweave'],
  ['owned-surface routing', COOLDOWN, 'the cooldown bars get no bar texture', '\tbar.weave = Theme:BarWeave(bar.status, bar.track) -- 1.5.1', '\tbar.weave = nil -- 1.5.1', 'barweave'],
  ['owned-surface routing', PREVIEW, 'the samples get no bar texture', '\tbar.weave = Theme:BarWeave(bar) -- 1.5.1: the samples show the bar texture in use', '\tbar.weave = nil', 'barweave'],
  ['owned-surface routing', PLATE, 'the targeted nameplate gets no bar texture', 'weave = Theme:BarWeave(bar) } -- 1.5.1: the bar texture in use, with the treatment', 'weave = nil }', 'barweave'],
  ['owned-surface routing', PLATE, 'the weave stays on a plate that is no longer the target\'s', '\tTheme:ShowBarWeave(deco.weave, classic) -- 1.5.1\n', '', 'barweave'],
  ['owned-surface routing', COMPAT, 'arena enemy frames are left out again (1.5.1)', "Compat.WEAVE_SKIP = {} --", "Compat.WEAVE_SKIP = { '^ElvUF_Arena' } --", 'barweave'],
  ['owned-surface routing', COMPAT, 'raid frames are left out again (1.5.1)', "Compat.WEAVE_SKIP = {} --", "Compat.WEAVE_SKIP = { '^ElvUF_Raid' } --", 'barweave'],
  ['owned-surface routing', COMPAT, 'a dressed frame\'s resource bar is left out', '\tif frame.Power and not Forbidden(frame.Power) then Theme:BarWeave(frame.Power) end\n', '', 'barweave'],
  ['owned-surface routing', COMPAT, 'a dressed frame\'s health bar is left out', '\tTheme:BarWeave(frame.Health)\n', '', 'barweave'],
  ['owned-surface routing', COMPAT, 'a frame without a name is dressed', "\tif type(name) ~= 'string' or IsSecret(name) then return false end\n\tfor _, pattern in ipairs(Compat.WEAVE_SKIP)", "\tif type(name) ~= 'string' or IsSecret(name) then name = '' end\n\tfor _, pattern in ipairs(Compat.WEAVE_SKIP)", 'barweave'],
  // overlay preservation: absorbs, shields, heal prediction and texts are frames on the bar and stay above the material
  ['overlay preservation', THEME, 'the sheet in a frame of its own (level with the absorb / shield bars)', "\tlocal sheet = bar:CreateTexture(nil, 'OVERLAY', nil, -8)", "\tlocal sheet = CreateFrame('Frame', nil, bar):CreateTexture(nil, 'OVERLAY', nil, -8)", 'barweave'],
  ['overlay preservation', THEME, 'the empty surface in a frame of its own (over the overlays)', "\t\tbase = bar:CreateTexture(nil, 'BORDER', nil, 7)", "\t\tbase = CreateFrame('Frame', nil, bar):CreateTexture(nil, 'BORDER', nil, 7)", 'barweave'],
  ['overlay preservation', THEME, 'the sizer raised over the overlays', "\tsizer:EnableMouse(false)\n", "\tsizer:EnableMouse(false)\n\tsizer:SetFrameLevel(50)\n", 'barweave'],
  ['overlay preservation', THEME, 'the sizer draws the sheet itself (a frame above the overlays)', "\tsizer:EnableMouse(false)\n", "\tsizer:EnableMouse(false)\n\tsizer:CreateTexture(nil, 'OVERLAY'):SetAllPoints(bar)\n", 'barweave'],
  ['overlay preservation', THEME, 'the frames on the bar are hidden under the weave', "\tsizer:EnableMouse(false)\n", "\tsizer:EnableMouse(false)\n\tfor _, child in ipairs({ bar:GetChildren() }) do if child ~= sizer then child:Hide() end end\n", 'barweave'],
  ['overlay preservation', THEME, 'the sizer catches the mouse over the bar', "\tsizer:EnableMouse(false)\n", "\tsizer:EnableMouse(true)\n", 'barweave'],
  ['overlay preservation', CASTBAR, 'the cast bar\'s locked / interrupted layers moved from their 1.5.0 level', '\tover:SetFrameLevel(bar:GetFrameLevel() + 2)\n', '\tover:SetFrameLevel(bar:GetFrameLevel() + 3)\n', 'barweave'],
  // the asset (tools/lib/weave.js; tests/test_weave.js)
  ['asset', WEAVE_JS, 'another number sequence (not the approved strokes)', 'seed: 0xBA27A1,', 'seed: 0xBA27A2,', 'weave'],
  ['asset', WEAVE_JS, 'the slashes mirrored (up to the right, as dev1)', 'slope: 0.44 + r() * 0.14,', 'slope: -0.44 - r() * 0.14,', 'weave'],
  ['asset', WEAVE_JS, 'a regular hatch (every slash at one angle and length)', "length: (bold ? 34 : 16) + r() * (bold ? 50 : 34),\n      slope: 0.44 + r() * 0.14,", "length: 40 + r() * 0,\n      slope: 0.5 + r() * 0,", 'weave'],
  ['asset', WEAVE_JS, 'steep slashes (45 degrees)', 'slope: 0.44 + r() * 0.14,', 'slope: 1.0 + r() * 0.14,', 'weave'],
  ['asset', WEAVE_JS, 'strokes not wrapped around the sheet (a seam)', 'const o = ((((py % h) + h) % h) * w) + (((px % w) + w) % w);', 'if (px < 0 || py < 0 || px >= w || py >= h) continue;\n      const o = py * w + px;', 'weave'],
  ['asset', WEAVE_JS, 'overlapping strokes add up (black blots)', 'dark[o] = Math.max(dark[o], s.depth * cover / (n * n));', 'dark[o] = Math.min(1, dark[o] + s.depth * cover / (n * n));', 'weave'],
  ['asset', WEAVE_JS, 'far too many slashes (the bar is darkened)', 'slashes: 120,', 'slashes: 420,', 'weave'],
  ['asset', WEAVE_JS, 'the broad streaks dropped', 'streaks: 26,', 'streaks: 0,', 'weave'],
  ['asset', WEAVE_JS, 'a colour baked into the sheet', 'px[i * 4] = c; px[i * 4 + 1] = c; px[i * 4 + 2] = c; px[i * 4 + 3] = 255;', 'px[i * 4] = c; px[i * 4 + 1] = c; px[i * 4 + 2] = Math.round(c * 0.8); px[i * 4 + 3] = 255;', 'weave'],
  ['asset', WEAVE_JS, 'a translucent sheet', 'px[i * 4 + 2] = c; px[i * 4 + 3] = 255;', 'px[i * 4 + 2] = c; px[i * 4 + 3] = 200;', 'weave'],
  ['asset', WEAVE_JS, 'the strand layer not the sheet\'s own darkness', 'px[i * 4 + 3] = 255 - source.px[i * 4];', 'px[i * 4 + 3] = 255 - Math.round(source.px[i * 4] * 0.9);', 'weave'],
  ['asset', WEAVE_JS, 'a sheet of another size', 'width: 256, height: 64,', 'width: 128, height: 64,', 'weave'],
];
// 1.5.2 (unified Party / Raid / Boss / Arena unit frames): the arena provider decision and its one setting, the
// duplicate detection, the read-only diagnostic, the bar texture's routing to every dressed group frame, BANZAI
// Smooth, the empty surface, combat deferral, forbidden frames, the overlays and the arena chassis
//   node tools/mutate.js 1.5.2 [word]
const BW = 'barweave';
const MUTANTS_152 = [
  // arena owner selection
  ['arena owner selection', TRANSFORM, 'the game\'s own frames named as the retained provider', "T.ARENA_PROVIDER = 'ELVUI'", "T.ARENA_PROVIDER = 'BLIZZARD'"],
  ['arena owner selection', TRANSFORM, 'the retained provider (ElvUI\'s arena frames) switched off by the layer', "\tarena.enable = true -- 1.0.1: Banzai's arena enemy frames, always", "\tarena.enable = false"],
  ['arena owner selection', RESTORE, 'the game\'s frames reported as BANZAI\'s when they are the only system', "\treturn state.active[1] == T.ARENA_PROVIDER and 'one system: ElvUI\\'s arena frames in the BANZAI design'", "\treturn true and 'one system: ElvUI\\'s arena frames in the BANZAI design'"],
  // duplicate-frame detection
  ['duplicate-frame detection', TRANSFORM, 'a profile that shows both sets is called fine', "\tif type(disabled) == 'table' and disabled.arena == false then return 'BOTH' end", "\tif type(disabled) == 'table' and disabled.arena == 'never' then return 'BOTH' end"],
  ['duplicate-frame detection', TRANSFORM, 'a profile that never changed the setting is called a duplicate', "\tif type(disabled) == 'table' and disabled.arena == false then return 'BOTH' end", "\tif type(disabled) ~= 'table' or disabled.arena ~= true then return 'BOTH' end"],
  ['duplicate-frame detection', RESTORE, 'two active systems are not a duplicate', "\tout.duplicate = #out.active > 1", "\tout.duplicate = false"],
  ['duplicate-frame detection', RESTORE, 'the game\'s frames never count as active', "\t\tblizzard.active = not blizzard.putAway", "\t\tblizzard.active = false"],
  ['duplicate-frame detection', RESTORE, 'frames ElvUI has put away still count as active', "\t\tblizzard.putAway = hidden ~= nil and facts.parentFrame == hidden", "\t\tblizzard.putAway = false"],
  ['duplicate-frame detection', RESTORE, 'the game\'s arena UI not loaded yet is never a duplicate', "\t\tblizzard.active = out.setting == false -- not loaded yet", "\t\tblizzard.active = false -- not loaded yet"],
  ['duplicate-frame detection', RESTORE, 'another arena addon is not seen', "\tthird.active = #third.addons > 0 or #third.frames > 0", "\tthird.active = false"],
  ['duplicate-frame detection', RESTORE, 'ElvUI\'s arena frames count as active while switched off', "\telv.active = elv.enabled and #elv.frames > 0", "\telv.active = #elv.frames > 0"],
  // redundant-system disable
  ['redundant-system disable', TRANSFORM, 'the setting is written the wrong way round', "\tprivate.unitframe.disabledBlizzardFrames.arena = true\n\treturn true", "\tprivate.unitframe.disabledBlizzardFrames.arena = false\n\treturn true"],
  ['redundant-system disable', TRANSFORM, 'other Blizzard frames are switched off with it', "\tprivate.unitframe.disabledBlizzardFrames.arena = true\n", "\tprivate.unitframe.disabledBlizzardFrames.arena = true\n\tprivate.unitframe.disabledBlizzardFrames.party = true\n"],
  ['redundant-system disable', TRANSFORM, 'a profile that is fine is written anyway', "\tif T.ArenaProviderState(private) ~= 'BOTH' then return false end\n", "\tif type(private) ~= 'table' then return false end\n\tprivate.unitframe = private.unitframe or {}\n\tprivate.unitframe.disabledBlizzardFrames = private.unitframe.disabledBlizzardFrames or {}\n"],
  ['redundant-system disable', TRANSFORM, 'APPLY BANZAI carries the duplicate along', "\tT.ApplyArenaProvider(p) -- 1.5.2: one arena enemy system (ElvUI's)\n", ''],
  ['redundant-system disable', RESTORE, 'the load path does not switch it', "\tpcall(self.ArenaProvider, self, 'addon loaded') -- 1.5.2", "\t-- 1.5.2"],
  ['redundant-system disable', RESTORE, 'the login check never asks', "\tpcall(self.ArenaProvider, self, 'login')\n", ''],
  ['redundant-system disable', RESTORE, 'a character on another private profile is written', "private.profileKeys[key] == T.PROFILE) then return 'NOT BANZAI' end", "true) then return 'NOT BANZAI' end"],
  ['redundant-system disable', RESTORE, 'a character on another ElvUI profile is written', "\tif not (record and record.applied and UsesBanzaiProfile(key) and type(private) == 'table'", "\tif not (record and record.applied and type(private) == 'table'"],
  ['redundant-system disable', RESTORE, 'a character BANZAI was never applied to is written', "\tif not (record and record.applied and UsesBanzaiProfile(key) and type(private) == 'table'", "\tif not (record and UsesBanzaiProfile(key) and type(private) == 'table'"],
  ['redundant-system disable', RESTORE, 'a late switch asks for no reload', "\tStaticPopup_Show('BANZAI_RELOAD')\n\treturn 'CHANGED'", "\treturn 'CHANGED'"],
  ['redundant-system disable', RESTORE, 'the question is asked while the addons load', "\t\tif early then return 'CHANGED' end\n\tend\n\tif early then return T.ARENA_PROVIDER end\n", "\tend\n"],
  ['redundant-system disable', RESTORE, 'a switch made while loading asks for no reload (ElvUI keeps the old value)', "\t\tself.arenaProviderReload = true -- ElvUI has already read the old value this session\n", ''],
  ['redundant-system disable', RESTORE, 'the reload is asked for at every login check', "\tif not self.arenaProviderReload then return nil end\n", ''],
  ['arena owner selection', RESTORE, 'the game\'s frames are put away although ElvUI\'s arena frames are off (no enemy frames at all)', "\tif type(arena) == 'table' and arena.enable == false then return 'NOT RETAINED' end\n", ''],
  ['read-only diagnostic', RESTORE, 'a setting that cannot be read is called OFF', "\tif type(disabled) == 'table' then out.setting = disabled.arena end", "\tout.setting = type(disabled) == 'table' and disabled.arena"],
  ['redundant-system disable', RESTORE, 'the decision is not recorded', "\t\trecord.arenaProvider = { retained = T.ARENA_PROVIDER, was = 'BOTH'", "\t\tlocal _ = { retained = T.ARENA_PROVIDER, was = 'BOTH'"],
  // secure combat deferral
  ['secure combat deferral', RESTORE, 'the setting is written and a popup shown in combat', "\t\tif not early and InCombatLockdown() then\n\t\t\tself.arenaProviderPending = true\n\t\t\treturn 'DEFERRED'\n\t\tend\n", ''],
  ['secure combat deferral', RESTORE, 'the reload question is shown in combat', "\tif InCombatLockdown() then\n\t\tself.arenaProviderPending = true\n\t\treturn 'DEFERRED'\n\tend\n\tself.arenaProviderReload, self.arenaProviderPending = nil, nil", "\tself.arenaProviderReload, self.arenaProviderPending = nil, nil"],
  ['secure combat deferral', RESTORE, 'a deferred switch is forgotten when combat ends', "\tif Restore.arenaProviderPending then Restore:ArenaProvider('combat ended') end", "\tif false then Restore:ArenaProvider('combat ended') end"],
  ['secure combat deferral', RESTORE, 'the end of every combat switches again', "\tif Restore.arenaProviderPending then Restore:ArenaProvider('combat ended') end", "\tRestore:ArenaProvider('addon loaded')"],
  ['secure combat deferral', COMPAT, 'the material is built on a group / arena frame in combat', "\tif InCombatLockdown() or (frame.Health and Forbidden(frame.Health)) then", "\tif (frame.Health and Forbidden(frame.Health)) then", BW],
  ['secure combat deferral', COMPAT, 'a frame that waited is forgotten by the deferred build', "\tCompat.WeavePending() -- 1.5.2: unit frames whose bar texture waited (combat, a forbidden moment)\n", '', BW],
  ['secure combat deferral', COMPAT, 'a frame that waited is forgotten when combat ends', "if pending then Compat:Build() else Compat.WeavePending() end", "if pending then Compat:Build() end", BW],
  ['secure combat deferral', COMPAT, 'a frame asked in combat is not remembered', "\t\tweaveWaiting[frame] = true\n\t\treturn false", "\t\treturn false", BW],
  ['secure combat deferral', COMPAT, 'a forbidden health bar is built on', "\tif InCombatLockdown() or (frame.Health and Forbidden(frame.Health)) then", "\tif InCombatLockdown() then", BW],
  ['secure combat deferral', COMPAT, 'a forbidden frame is asked for its name', "\tif Forbidden(frame) then return false end -- (asked first: a forbidden frame answers nothing else, not even its name)\n", "\tif not frame then return false end\n", BW],
  ['secure combat deferral', PVP, 'the arena chassis is made inside the arena frame', "\t\t\t\t\t\tentry.chassis = PvP.Chassis(root, health) -- 1.5.2", "\t\t\t\t\t\tentry.chassis = PvP.Chassis(frame, health) -- 1.5.2", BW],
  ['secure combat deferral', PVP, 'the arena chassis catches the mouse over the secure frame', "\tm:SetPoint('BOTTOMRIGHT', region, 'BOTTOMRIGHT', K.inset, -K.inset)\n\tm:EnableMouse(false)", "\tm:SetPoint('BOTTOMRIGHT', region, 'BOTTOMRIGHT', K.inset, -K.inset)\n\tm:EnableMouse(true)", BW],
  // the diagnostic stays read only
  ['read-only diagnostic', RESTORE, '/banzai arena switches the setting itself', "function Restore:ArenaReport()\n\tlocal state = self:ArenaSystems()", "function Restore:ArenaReport()\n\tself:ArenaProvider('report')\n\tlocal state = self:ArenaSystems()"],
  ['read-only diagnostic', RESTORE, 'a forbidden frame is asked', "\tif facts.forbidden then return facts end\n", ''],
  ['read-only diagnostic', RESTORE, 'the frames\' unit assignments are not reported', "\tfacts.unit = Ask(frame, 'GetAttribute', 'unit')", "\tfacts.unit = nil"],
  ['read-only diagnostic', RESTORE, 'the duplicate\'s cause is not stated', "\t\t\tif id == 'BLIZZARD' then\n", "\t\t\tif id == 'NEVER' then\n"],
  // 1.5.2-dev2: a client without CompactArenaFrame (the diagnostic's adapter)
  ['older arena frames', RESTORE, 'the older frames in place never count as active', "\t\t\tblizzard.active = open > 0\n", "\t\t\tblizzard.active = false\n"],
  ['older arena frames', RESTORE, 'frames ElvUI kept under ElvUF still count as active', "\t\t\tblizzard.putAway, blizzard.active = true, false\n", "\t\t\tblizzard.putAway, blizzard.active = true, true\n"],
  ['older arena frames', RESTORE, 'a frame under ElvUI\'s hidden parent counts as in place', "\t\t\t\tif not (hidden ~= nil and facts.parentFrame == hidden) then open = open + 1 end\n", "\t\t\t\topen = open + 1\n"],
  ['older arena frames', RESTORE, 'a setting that is on is blamed for the older frames', "\t\t\t\tif state.systems[2].legacy and state.setting ~= false then", "\t\t\t\tif false then"],
  // Weave routing and Party / Raid / Boss / Arena coverage
  ['coverage', COMPAT, 'arena enemy frames are left out', "Compat.WEAVE_SKIP = {} --", "Compat.WEAVE_SKIP = { '^ElvUF_Arena' } --", BW],
  ['coverage', COMPAT, 'raid frames are left out', "Compat.WEAVE_SKIP = {} --", "Compat.WEAVE_SKIP = { '^ElvUF_Raid' } --", BW],
  ['coverage', COMPAT, 'the 40-player raid frames are left out', "Compat.WEAVE_SKIP = {} --", "Compat.WEAVE_SKIP = { '^ElvUF_Raid3' } --", BW],
  ['coverage', COMPAT, 'party frames are left out', "Compat.WEAVE_SKIP = {} --", "Compat.WEAVE_SKIP = { '^ElvUF_PartyGroup' } --", BW],
  ['coverage', COMPAT, 'boss frames are left out', "Compat.WEAVE_SKIP = {} --", "Compat.WEAVE_SKIP = { '^ElvUF_Boss' } --", BW],
  ['coverage', COMPAT, 'a group frame\'s resource bar is left out', "\tif frame.Power and not Forbidden(frame.Power) then Theme:BarWeave(frame.Power) end\n", '', BW],
  ['coverage', COMPAT, 'the diagnostic does not see a waiting frame', "local state = (weaveWaiting[frame] and 'WAITING') or Theme:BarWeaveState(", "local state = Theme:BarWeaveState(", BW],
  ['coverage', COMPAT, 'the diagnostic leaves the arena enemies out', "\t{ label = 'Arena enemies', prefix = 'ElvUF_Arena', count = 5 },\n", '', BW],
  ['Weave routing', THEME, 'a bar is reported as Weave whenever it was ever built', "\tif entry.on then return 'WEAVE' end", "\tif entry.sheet then return 'WEAVE' end", BW],
  ['Weave routing', THEME, 'what a bar shows is not recorded', "\tentry.on = on -- 1.5.2", "\t-- 1.5.2", BW],
  // Smooth fallback
  ['Smooth fallback', THEME, 'BANZAI Smooth still draws the slashes on every bar', "\tlocal on = def.strands ~= nil and entry.shown ~= false and not (compat and compat.Active and not compat.Active())", "\tlocal on = entry.shown ~= false and not (compat and compat.Active and not compat.Active())", BW],
  // depleted texture behaviour
  ['depleted texture', THEME, 'the empty part flat black', "empty = { bottom = { 0.085, 0.108, 0.098 }, top = { 0.150, 0.182, 0.168 }, alpha = 1 }", "empty = { bottom = { 0, 0, 0 }, top = { 0, 0, 0 }, alpha = 1 }", BW],
  ['depleted texture', THEME, 'the empty part tinted (a colour, not neutral)', "empty = { bottom = { 0.085, 0.108, 0.098 }, top = { 0.150, 0.182, 0.168 }, alpha = 1 }", "empty = { bottom = { 0.085, 0.108, 0.098 }, top = { 0.150, 0.482, 0.168 }, alpha = 1 }", BW],
  ['depleted texture', THEME, 'the empty part drawn over the fill (the health disappears)', "\t\tbase = bar:CreateTexture(nil, 'BORDER', nil, 7)", "\t\tbase = bar:CreateTexture(nil, 'ARTWORK', nil, 7)", BW],
  ['depleted texture', THEME, 'no empty surface on a bar without a track', "\t\tif on then self:WeaveEmpty(entry.base) end\n\t\tentry.base:SetShown(on)", "\t\tentry.base:SetShown(false)", BW],
  ['depleted texture', THEME, 'the sheet on the filled part only (the slashes stop at the health boundary)', "\tsheet:SetAllPoints(bar)\n", "\tsheet:SetAllPoints(bar:GetStatusBarTexture())\n", BW],
  // overlay preservation
  ['overlay preservation', THEME, 'the sheet in a frame of its own (level with the absorb / prediction bars)', "\tlocal sheet = bar:CreateTexture(nil, 'OVERLAY', nil, -8)", "\tlocal sheet = CreateFrame('Frame', nil, bar):CreateTexture(nil, 'OVERLAY', nil, -8)", BW],
  ['overlay preservation', THEME, 'the sheet at the top of the bar\'s overlay layer', "\tlocal sheet = bar:CreateTexture(nil, 'OVERLAY', nil, -8)", "\tlocal sheet = bar:CreateTexture(nil, 'OVERLAY', nil, 7)", BW],
  // a refusal is reconsidered, never forced
  ['refusal', COMPAT, 'a refused bar is never asked again', "\t\t\tTheme:ReconsiderBarWeave() -- 1.5.2: a loading screen - a bar the client refused is asked once more\n", '', BW],
  ['refusal', THEME, 'a refused bar is asked again on every refresh', "\t\tif not entry.refused then\n\t\t\tok, built = pcall(BuildWeave, entry)", "\t\tif true then\n\t\t\tok, built = pcall(BuildWeave, entry)", BW],
  // the arena chassis
  ['arena chassis', PVP, 'the chassis stays on screen when the arena frame hides', "\tif entry.chassis then entry.chassis:SetShown(on) end", "\tif entry.chassis then entry.chassis:SetShown(true) end", BW],
  ['arena chassis', PVP, 'no chassis on the arena enemy frames', "\t\t\t\t\t\tentry.chassis = PvP.Chassis(root, health) -- 1.5.2\n\t\t\t\t\t\tRaise(entry.chassis, 5)", "\t\t\t\t\t\tif false then Raise(entry.chassis, 5) end", BW],
  ['arena chassis', PVP, 'the chassis over the TARGET / FOCUS outlines', "\t\t\t\t\t\tRaise(entry.chassis, 5)", "\t\t\t\t\t\tRaise(entry.chassis, 9)", BW],
  ['arena chassis', PVP, 'a thick chassis', "PvP.CHASSIS = { inset = 1, thickness = 1, alpha = 0.9 }", "PvP.CHASSIS = { inset = 1, thickness = 4, alpha = 0.9 }", BW],
  ['arena chassis', PVP, 'a chassis that reaches away from the bar', "PvP.CHASSIS = { inset = 1, thickness = 1, alpha = 0.9 }", "PvP.CHASSIS = { inset = 12, thickness = 1, alpha = 0.9 }", BW],
];
// 1.5.3 CHAT + DETAILS FULL-CHASSIS LAYOUT (Midnight): the content regions inside the unchanged frames, the
// header labels' font inheritance, half size and opacity states, the real chat tabs' routing, Details label
// ownership, DAMAGE / HEALING symmetry, the materials, the fallback, and nothing of it on WoW Forever
const HEADER = 'dist/BushidoPrivateCompat/Header.lua';
const HD = 'header';
const FC = 'forever_compat';
const FR = 'forever_restore';
const MUTANTS_153 = [
  // content bounds
  ['content bounds', TRANSFORM, 'the chat panel left at 1.5.2\'s size (the text does not fill the frame)', "T.CHAT_FILL = { x = 9, inset = 9, width = 474, height = 159, tabSelector = 'NONE' }", "T.CHAT_FILL = { x = 9, inset = 9, width = 430, height = 140, tabSelector = 'NONE' }"],
  ['content bounds', TRANSFORM, 'the chat panel 6 too far right (the text over the right stalk)', "T.CHAT_FILL = { x = 9, inset = 9, width = 474, height = 159, tabSelector = 'NONE' }", "T.CHAT_FILL = { x = 15, inset = 9, width = 474, height = 159, tabSelector = 'NONE' }"],
  ['content bounds', TRANSFORM, 'the chat text up under the top stalk (through the CHAT title)', "T.CHAT_FILL = { x = 9, inset = 9, width = 474, height = 159, tabSelector = 'NONE' }", "T.CHAT_FILL = { x = 9, inset = 9, width = 474, height = 168, tabSelector = 'NONE' }"],
  ['content bounds', TRANSFORM, 'the chat panel not written with the character layer (an older character keeps 430 x 140)', "\tT.ApplyChatLayout(p, opts.barHeight) -- 1.5.3: with the panel's size and the tab marks\n", ''],
  ['content bounds', COMPAT, 'Banzai Art\'s chat content out of step with the panel', 'Compat.CHAT_CONTENT = { x = 14, width = 464, height = 127, bottom = 14 }', 'Compat.CHAT_CONTENT = { x = 14, width = 464, height = 136, bottom = 14 }', HD],
  ['content bounds', COMPAT, 'the Details meters left at 1.5.2\'s width', "\twidth = 224.655, height = 128, gap = 15, title = 12, right = -29.995, bottom = 42,", "\twidth = 207.5, height = 128, gap = 15, title = 12, right = -29.995, bottom = 42,", HD],
  ['content bounds', COMPAT, 'the Details meters up to the top stalk (through the titles)', "\twidth = 224.655, height = 128, gap = 15, title = 12, right = -29.995, bottom = 42,", "\twidth = 224.655, height = 140, gap = 15, title = 12, right = -29.995, bottom = 42,", HD],
  ['content bounds', TRANSFORM, 'the Details meters written at 1.5.2\'s size', 'T.DETAILS_LAYOUT_FILL = { width = 224.655, height = 128, gap = 15, right = -29.995, bottom = 42 }', 'T.DETAILS_LAYOUT_FILL = { width = 207.5, height = 124, gap = 15, right = -29.995, bottom = 42 }'],
  ['content bounds', TRANSFORM, 'the rows still 8 under the window top (the tenth row leaves the window)', 'T.DETAILS_ROW_OFFSET_152, T.DETAILS_ROW_OFFSET_FILL = -8, -4', 'T.DETAILS_ROW_OFFSET_152, T.DETAILS_ROW_OFFSET_FILL = -8, -12'],
  ['content bounds', RESTORE, 'an update from 1.5.2 leaves the rows where they were', "\t\t\tif T.Filled() then self:ApplyDetailsStyle() end\n", ''],
  // the frozen frames and titles
  ['frozen geometry', COMPAT, 'the Details frame moves with the wider meters', "\tframeWidth = 493.31, frameHeight = 161, centerX = -232.155, centerY = 70,", "\tframeWidth = 493.31, frameHeight = 161, centerX = -215, centerY = 70,", HD],
  ['frozen geometry', COMPAT, 'the DAMAGE / HEALING titles move out with the wider meters', 'Compat.DETAILS_TITLE.half = 215', 'Compat.DETAILS_TITLE.half = 232.155', HD],
  // title-font inheritance
  ['title-font inheritance', HEADER, 'the labels in the display face whatever the title is really set in', "\t\tif type(path) == 'string' and PlainNumber(size) and size > 0 then return path, size, flags or '' end", "\t\tif false then return path, size, flags or '' end", HD],
  ['title-font inheritance', HEADER, 'the labels in the Information Font always', "\tif fallback then path = want end\n\treturn path, size * self.CONTRACT.ratio, flags, fallback", "\tpath = Theme:SmallFont()\n\treturn path, size * self.CONTRACT.ratio, flags, fallback", HD],
  ['title-font inheritance', HEADER, 'the title\'s flags dropped (no outline on the labels)', "\tlocal ok = fs:SetFont(path, size, flags)\n", "\tlocal ok = fs:SetFont(path, size, '')\n", HD],
  ['title-font inheritance', HEADER, 'ElvUI\'s restyling of a chat window is not followed (its own tab font stays)', "\t\tif type(CH.StyleChat) == 'function' then hooksecurefunc(CH, 'StyleChat', relayout) end\n", '', HD],
  // the 50 % size
  ['half size', HEADER, 'the labels at 60 % of the title', 'Header.CONTRACT = { ratio = 0.5, selected = 1.0, inactive = 0.5, hover = 0.8 }', 'Header.CONTRACT = { ratio = 0.6, selected = 1.0, inactive = 0.5, hover = 0.8 }', HD],
  ['half size', HEADER, 'the labels at the title\'s own size', "\treturn path, size * self.CONTRACT.ratio, flags, fallback", "\treturn path, size, flags, fallback", HD],
  ['half size', HEADER, 'the half size rounded down (11 for a 23 title)', "\treturn path, size * self.CONTRACT.ratio, flags, fallback", "\treturn path, math.floor(size * self.CONTRACT.ratio), flags, fallback", HD],
  // the opacity states
  ['active alpha', HEADER, 'the selected label at 0.9', 'Header.CONTRACT = { ratio = 0.5, selected = 1.0, inactive = 0.5, hover = 0.8 }', 'Header.CONTRACT = { ratio = 0.5, selected = 0.9, inactive = 0.5, hover = 0.8 }', HD],
  ['inactive alpha', HEADER, 'the inactive labels at 0.6 (ElvUI\'s own value)', 'Header.CONTRACT = { ratio = 0.5, selected = 1.0, inactive = 0.5, hover = 0.8 }', 'Header.CONTRACT = { ratio = 0.5, selected = 1.0, inactive = 0.6, hover = 0.8 }', HD],
  ['inactive alpha', HEADER, 'the opacities reversed (the selected label dim)', "\tif selected then return C.selected end\n", "\tif not selected then return C.selected end\n", HD],
  ['inactive alpha', HEADER, 'the game\'s and ElvUI\'s own tab alpha is left standing', "\tif pinning then return end\n\tlocal st = Header.chat.state[tab]", "\tif true then return end\n\tlocal st = Header.chat.state[tab]", HD],
  ['hover alpha', HEADER, 'no feedback under the pointer', "\tif hover then return C.hover end\n", '', HD],
  ['hover alpha', HEADER, 'a tab stays bright after the pointer left', "\t\t\ts.hover = false\n\t\t\tSetTabAlpha(self, s)\n\t\t\tif s.text and s.text.Show then s.text:Show() end", "\t\t\ts.hover = true\n\t\t\tSetTabAlpha(self, s)\n\t\t\tif s.text and s.text.Show then s.text:Show() end", HD],
  // the real tabs and their selection
  ['selected-tab routing', HEADER, 'the first tab is always the selected one', "\t\t\t\tlist[#list + 1] = { chat = chat, tab = tab, text = text, name = name, selected = (chat == selected) }", "\t\t\t\tlist[#list + 1] = { chat = chat, tab = tab, text = text, name = name, selected = (chat == dock.primary) }", HD],
  ['selected-tab routing', HEADER, 'the game\'s own tab update is not followed (its anchors come back)', "\thooksecurefunc('FCFDock_UpdateTabs', function() if not Header:ChatIntact() then relayout() end end)\n", '', HD],
  ['selected-tab routing', HEADER, 'a tab of the dock\'s strip stays in it (cut off outside its rectangle)', "\t\t\tif item.chat ~= dock.primary and tab.GetParent and tab.SetParent and tab:GetParent() ~= dock then tab:SetParent(dock) end\n", '', HD],
  ['selected-tab routing', HEADER, 'the tabs presented while the BANZAI chat frame is hidden', "\tif not (frame and Compat.Active() and Theme:DB().chatFrame and frame:IsShown()) then return false end", "\tif not (frame) then return false end", HD],
  ['selected-tab routing', HEADER, 'every idle dock update lays the tabs out again (work on every frame)', "\thooksecurefunc('FCFDock_UpdateTabs', function() if not Header:ChatIntact() then relayout() end end)", "\thooksecurefunc('FCFDock_UpdateTabs', function() relayout() end)", HD],
  ['selected-tab routing', HEADER, 'a selection the dock holds is not noticed', "\tif #docked ~= C.count or SelectedWindow(dock) ~= C.selected then return false end", "\tif #docked ~= C.count then return false end", HD],
  ['selected-tab routing', HEADER, 'tabs the game anchored and sized again are not noticed', "\t\tif anchor ~= chassis or tab:GetNumPoints() ~= 1 then return false end\n\t\tif not PlainNumber(width) or math.abs(width - math.max(1, st.width or 0)) > 0.01 then return false end\n", '', HD],
  ['selected-tab routing', HEADER, 'the tabs presented though General is not in ElvUI\'s left panel', "\tif not (CH and dock and CH.LeftChatWindow == dock.primary) then return false end", "\tif not (CH and dock) then return false end", HD],
  ['selected-tab routing', HEADER, 'ElvUI\'s tab font is not given back when BANZAI lets go', "\t\t\t\tif CH and CH.db and st.text.FontTemplate then Call(st.text.FontTemplate, st.text, CH.db.tabFont, CH.db.tabFontSize, CH.db.tabFontOutline) end\n", '', HD],
  // title collision, overflow, truncation
  ['title collision', HEADER, 'the labels run over the corners\' rope ties and out of the frame', "\tlocal edge = P.outer + d / 2 + P.tie * d / 2 + S.corner", "\tlocal edge = -60", HD],
  ['title collision', HEADER, 'too many tabs overflow the stalk (nothing is shortened)', "\tfor i = 1, n do out[i] = math.min(widths[i], level) end\n\treturn out, gap, true", "\tfor i = 1, n do out[i] = widths[i] end\n\treturn out, gap, true", HD],
  ['title collision', HEADER, 'every tab on the left of the title', "\tlocal half = math.ceil(#list / 2)", "\tlocal half = #list", HD],
  ['truncation', HEADER, 'a shortened label has no tooltip', "\t\t\tif s.truncated then s.tip = ShowTip(self, s.name) end", "\t\t\tif false then s.tip = ShowTip(self, s.name) end", HD],
  ['truncation', HEADER, 'a shortened label\'s letters keep their full width (they run into the next label)', "\t\t\tif slot.truncated and text.SetWidth then text:SetWidth(math.max(1, slot.width - item.lead - 2 * S.pad)) end\n", '', HD],
  ['frozen geometry', COMPAT, 'the Details frame shifts 17 units while the right window is still 1.5.2\'s width', "\t\tif old and old ~= D and width and math.abs(width - old.width) < math.abs(width - D.width) then centerX = old.centerX end\n", '', HD],
  // DAMAGE / HEALING symmetry
  ['symmetry', COMPAT, 'the right meter 2 further in (unequal outer padding, the gutter off the divider)', "\twidth = 224.655, height = 128, gap = 15, title = 12, right = -29.995, bottom = 42,", "\twidth = 224.655, height = 128, gap = 15, title = 12, right = -31.995, bottom = 42,", HD],
  ['symmetry', RESTORE, 'the left meter 2 lower than the right one', "\t\twindow.libwindow.point, window.libwindow.x, window.libwindow.y, window.libwindow.scale = 'BOTTOMRIGHT', x, bottom, scale", "\t\twindow.libwindow.point, window.libwindow.x, window.libwindow.y, window.libwindow.scale = 'BOTTOMRIGHT', x, (window == left) and bottom - 2 or bottom, scale"],
  ['symmetry', RESTORE, 'the left meter 3 narrower than the right one', "\t\twindow.posicao.normal.w = L.width / scale", "\t\twindow.posicao.normal.w = ((window == left) and L.width - 3 or L.width) / scale"],
  ['symmetry', TRANSFORM, 'the gutter 4 wider than Banzai Art\'s (the left meter over the left stalk)', 'T.DETAILS_LAYOUT_FILL = { width = 224.655, height = 128, gap = 15, right = -29.995, bottom = 42 }', 'T.DETAILS_LAYOUT_FILL = { width = 224.655, height = 128, gap = 19, right = -29.995, bottom = 42 }'],
  // materials
  ['materials', HEADER, 'ElvUI\'s own tab colour is left on the labels', "\tfs:SetTextColor(ink[1], ink[2], ink[3], 1)\n", '', HD],
  ['materials', HEADER, 'the labels on parchment only', "\tif not Header.Available() then return false end\n\tlocal frame = Compat.chatFrame", "\tif not Header.Available() or Theme:DB().panelBackground ~= 'PARCHMENT' then return false end\n\tlocal frame = Compat.chatFrame", HD],
  // fallback
  ['title collision', HEADER, 'the labels run under the CHAT title', "\treturn { from = edge, to = x0 - S.clear }, { from = x1 + S.clear, to = chassis.bw - edge }, line", "\treturn { from = edge, to = x0 + 30 }, { from = x1 + S.clear, to = chassis.bw - edge }, line", HD],
  // outlined letters on the bamboo itself, the CHAT frame's top stalk 2 lower, no Details label
  ['materials', HEADER, 'dark letters (lost in their own black stroke)', "\tink = { 0.96, 0.95, 0.92 }, edge = { 0, 0, 0, 1 }, edgeOffset = 1 }", "\tink = { 0.12, 0.12, 0.12 }, edge = { 0, 0, 0, 1 }, edgeOffset = 1 }", HD],
  ['label stroke', HEADER, 'no black edge under the letters', "\tif fs.SetShadowColor then fs:SetShadowColor(S.edge[1], S.edge[2], S.edge[3], S.edge[4]) end\n", '', HD],
  ['label stroke', HEADER, 'a light edge (light letters on a light stroke)', "edge = { 0, 0, 0, 1 }, edgeOffset = 1 }", "edge = { 0.9, 0.9, 0.9, 1 }, edgeOffset = 1 }", HD],
  ['label stroke', HEADER, 'a half-opaque edge (an inactive label\'s stroke at a quarter)', "edge = { 0, 0, 0, 1 }, edgeOffset = 1 }", "edge = { 0, 0, 0, 0.5 }, edgeOffset = 1 }", HD],
  ['label stroke', HEADER, 'the edge offset dropped (no edge to see)', "\tif fs.SetShadowOffset then fs:SetShadowOffset(S.edgeOffset, -S.edgeOffset) end\n", "\tif fs.SetShadowOffset then fs:SetShadowOffset(0, 0) end\n", HD],
  ['top stalk', COMPAT, 'the CHAT frame\'s top stalk left where it was', "Compat.CHAT_TOP = { drop = 2 }", "Compat.CHAT_TOP = { drop = 0 }", HD],
  ['top stalk', COMPAT, 'the drop is asked for and not laid out', "\tlocal axis = { top = P.outer + half + drop,", "\tlocal axis = { top = P.outer + half,", HD],
  ['top stalk', COMPAT, 'every frame\'s top stalk lowered (DAMAGE / HEALING too)', "\tlocal drop = holder.topDrop or 0\n", "\tlocal drop = 2\n", HD],
  ['top stalk', HEADER, 'the tabs left above the lowered stalk', "\tif not PlainNumber(line) then line = P.outer + d / 2 end\n", "\tline = P.outer + d / 2\n", HD],
  ['fallback', HEADER, 'a label the title\'s face cannot draw stays in it (missing glyphs)', "\tif fallback then path = want end\n", '', HD],
  ['fallback', HEADER, 'a secret name is set in the title\'s face unchecked', "\t\tlocal _, _, _, fallback = self:ApplyFont(item.text, title, item.name or false)", "\t\tlocal _, _, _, fallback = self:ApplyFont(item.text, title, item.name)", HD],
  ['fallback', HEADER, 'a font file the client refuses leaves the label without a font', "\t\tpath, fallback = Theme:SmallFont(), true\n\t\tfs:SetFont(path, size, flags)", "\t\tpath, fallback = Theme:SmallFont(), true", HD],
  ['fallback', HEADER, 'a fallback label smaller than half the title', "\t\tpath, fallback = Theme:SmallFont(), true\n\t\tfs:SetFont(path, size, flags)", "\t\tpath, fallback = Theme:SmallFont(), true\n\t\tfs:SetFont(path, size - 2, flags)", HD],
  // nothing on WoW Forever before its port
  ['Forever untouched', HEADER, 'the header labels run on WoW Forever', "\treturn not (ns.Flavor and ns.Flavor.IsForever())\nend\n\n---------------------------------------------------------------------------\n-- The contract: font, size, opacity", "\treturn true\nend\n\n---------------------------------------------------------------------------\n-- The contract: font, size, opacity", FC],
  ['Forever untouched', COMPAT, 'the filled Details geometry on WoW Forever', 'function Compat.Filled() return not (ns.Flavor and ns.Flavor.IsForever()) end', 'function Compat.Filled() return true end', FC],
  ['Forever untouched', TRANSFORM, 'the filled chat panel and meters written on WoW Forever', 'function T.Filled() return not (ns.Flavor and ns.Flavor.IsForever()) end', 'function T.Filled() return true end', FR],
  ['Forever untouched', TRANSFORM, 'ElvUI\'s tab marks switched off on WoW Forever', "\tif T.CHAT.tabSelector then chat.tabSelector = T.CHAT.tabSelector end\n", "\tchat.tabSelector = 'NONE'\n", FR],
];
// 1.6.0-dev (part 3a) the class resource bar and the Player bars on ElvUI: the 40 specialisations' rules, the client
// gate, the BANZAI-profile gate, ElvUI's own class bar off / given back as its own setting has it (and followed when
// ElvUI configures it again), the scale's bounds, the class switches, out of combat hidden, combat deferral, the mover,
// secret values unread, the live maximum, Stagger's tiers, the frame and fill choices, the aura resources on the ticker,
// the specialisation relayout, the stored choices' normalisation, the Player bars' pink / fill / hook, /banzai resource's
// words and the page's route. No art, colour, coordinate, size or label is mutated. (node tools/mutate.js 3a)
const RESOURCE = 'dist/BushidoPrivateCompat/Resource.lua';
const PLAYERBARS = 'dist/BushidoPrivateCompat/PlayerBars.lua';
const RS = 'resource';
const MUTANTS_3A = [
  // the rules of the 40 specialisations
  ['spec rules', RESOURCE, 'a specialisation of another class is taken', '\tif rule and rule.class == class then return rule end', '\tif rule then return rule end', RS],
  ['spec rules', RESOURCE, 'Feral counts Chi instead of Combo Points', "[103] = P('DRUID', 'Feral', 'DRUID_FERAL', 'power', 'Combo Points', 5, POWER.COMBO)", "[103] = P('DRUID', 'Feral', 'DRUID_FERAL', 'power', 'Combo Points', 5, POWER.CHI)", RS],
  ['spec rules', RESOURCE, 'a withheld value never takes the rule\'s own fallback', '\t\tif data or not rule.fallback then return rule, data, why, nil end', '\t\tif true then return rule, data, why, nil end', RS],
  ['spec rules', RESOURCE, 'a pip row without its frame or sprites counts as art', '\tif rule.treatment == PIPS then return (art.pipframe and art.span and art.pips) and true or false end', '\tif rule.treatment == PIPS then return true end', RS],
  // the gates: style, class switch, BANZAI profile, client
  ['gates', RESOURCE, 'style Normal still draws BANZAI\'s bar', "\telseif db.resourceStyle ~= 'CUSTOM' then", '\telseif false then', RS],
  ['class switches', RESOURCE, 'a class switched off still draws BANZAI\'s bar', '\telseif key and not db[key] then', '\telseif false then', RS],
  ['gates', RESOURCE, 'BANZAI\'s bar on another ElvUI profile', '\telseif not Active() then', '\telseif false then', RS],
  // the scale
  ['scale', RESOURCE, 'no lower bound (below 50 %)', '\tif value < L[1] then return L[1] end\n', '', RS],
  ['scale', RESOURCE, 'a value that is not a number at all (NaN) kept', "\tif type(value) ~= 'number' or value ~= value then return L[3] end", "\tif type(value) ~= 'number' then return L[3] end", RS],
  ['scale', RESOURCE, '/banzai resource scale takes the percent as the scale', 'Resource.ClampScale(percent and percent / 100 or nil)', 'Resource.ClampScale(percent or nil)', RS],
  ['scale', THEME, 'a synced scale out of range kept', '\tdb.resourceScale = math.max(R[1], math.min(R[2], scale))', '\tdb.resourceScale = scale', RS],
  // out of combat hidden, combat deferral
  ['out of combat', RESOURCE, '"in combat only" hides the bar in combat too', '\tlocal hidden = Theme:DB().resourceCombatOnly and not InCombat()', '\tlocal hidden = Theme:DB().resourceCombatOnly', RS],
  ['combat', RESOURCE, 'the bar laid out in combat', "\tif InCombatLockdown and InCombatLockdown() then\n\t\tResource.Visibility()\n\t\tAfterCombat('resource:layout', function() Resource:Refresh() end)\n\t\treturn false\n\tend\n", '', RS],
  ['combat', RESOURCE, 'what waits for combat runs at once', 'local function AfterCombat(key, fn)\n\tif not (InCombatLockdown and InCombatLockdown()) then', 'local function AfterCombat(key, fn)\n\tif true then', RS],
  ['combat', RESOURCE, 'what waited never runs when combat ends', "\t\tif event == 'PLAYER_REGEN_ENABLED' then Resource.RunWaiting() end\n", '', RS],
  // ElvUI's own class bar
  ['ElvUI class bar', RESOURCE, 'ElvUI\'s class bar flagged off but its rule never run (still shown)', '\t\t\tframe.USE_CLASSBAR = false\n\t\t\tpcall(UF.Configure_ClassBar, UF, frame)\n', '\t\t\tframe.USE_CLASSBAR = false\n', RS],
  ['ElvUI class bar', RESOURCE, 'ElvUI\'s class bar given back on although ElvUI\'s own setting has it off', 'frame.USE_CLASSBAR = Resource.ElvUIWantsClassBar(frame)', 'frame.USE_CLASSBAR = true', RS],
  ['ElvUI class bar', RESOURCE, 'ElvUI\'s class bar never given back', '\t\tif frame.banzaiClassBar then', '\t\tif false then', RS],
  ['ElvUI class bar', RESOURCE, 'ElvUI configuring its class bar again is not followed (both bars show)', '\tif frame ~= _G.ElvUF_Player or not Resource.hideElvUI or not frame.USE_CLASSBAR then return end', '\tif true then return end', RS],
  // the mover
  ['mover', RESOURCE, 'the mover listed while ElvUI\'s class bar shows', '\tlocal toggle = Resource.active and E.EnableMover or E.DisableMover', '\tlocal toggle = E.EnableMover', RS],
  // the readings: secret values, the live maximum, pips, Stagger
  ['pips', RESOURCE, 'every pip fills from zero (the value not split across the pips)', '\t\tslot.bar:SetMinMaxValues((i - 1) * data.per, i * data.per)', '\t\tslot.bar:SetMinMaxValues(0, i * data.per)', RS],
  ['pips', RESOURCE, 'the live maximum ignored (a talent\'s extra point missing)', '\tif not Plain(max) or max < 1 then max = rule.max end', '\tmax = rule.max', RS],
  ['secret values', RESOURCE, 'a secret value is rounded into a number', '\t\t\tif not okT and Plain(data.value) then okT, text = true, tostring(math.floor(data.value + 0.5)) end', '\t\t\tif not okT then okT, text = true, tostring(math.floor(data.value + 0.5)) end', RS],
  ['stagger', RESOURCE, 'heavy Stagger never reached', '\tif share >= Resource.STAGGER.heavy then return 3 end', '\tif share > 1 then return 3 end', RS],
  // the frame and the fill
  ['frame choice', RESOURCE, 'the neutral frame chosen but the class frame drawn', "\tif db.playerFrameArt == 'NEUTRAL' then return 'NEUTRAL'", "\tif false then return 'NEUTRAL'", RS],
  ['frame choice', RESOURCE, 'the art drawn larger than it is (no sharpness rule)', '\tif Art.UNIT * Resource.ClampScale(db.resourceScale) * px > Resource.FRAME.crisp then', '\tif false then', RS],
  ['fill', RESOURCE, 'Slashes / Clean still the class art\'s painted fill', "\tlocal clean = neutral or db.playerBarFill ~= 'ART'", '\tlocal clean = neutral', RS],
  ['ticker', RESOURCE, 'the aura resources not read (no aura watcher, no ticker)', 'Resource.TIMED = { runes = true, essence = true, fragments = true, stagger = true, icicles = true, maelstromWeapon = true }', 'Resource.TIMED = { runes = true, essence = true, fragments = true, stagger = true }', RS],
  ['specialisation', RESOURCE, 'a specialisation change waits for a reload', '\t\tResource.withheld, Resource.fallen, Resource.stripWithheld = nil, nil, nil\n\t\tResource:Refresh()\n', '\t\tResource.withheld, Resource.fallen, Resource.stripWithheld = nil, nil, nil\n', RS],
  // the stored choices
  ['choices', RESOURCE, 'an unknown style accepted', '\t\tif not Resource.STYLES[value] then return false end\n', '', RS],
  ['choices', THEME, 'an unknown stored choice kept', '\t\tif not set[db[key]] then db[key] = self.DEFAULTS[key] end\n', '', RS],
  ['class switches', THEME, 'a class switch that is no switch kept', "\tfor _, key in ipairs(self.RESOURCE_SWITCHES) do\n\t\tif type(db[key]) ~= 'boolean' then db[key] = true end", '\tfor _, key in ipairs(self.RESOURCE_SWITCHES) do\n\t\tif false then db[key] = true end', RS],
  // the Player bars
  ['player bars', PLAYERBARS, 'pink outside the BANZAI profile and on WoW Forever', "\treturn db.playerHealthColor == 'BANZAI' and PlayerBars.Supported() and Active()", "\treturn db.playerHealthColor == 'BANZAI'", RS],
  ['player bars', PLAYERBARS, 'class colour chosen but the pink stays until ElvUI repaints', "\telseif PlayerBars.painted and type(health.ForceUpdate) == 'function' then", '\telseif false then', RS],
  ['player bars', PLAYERBARS, 'Clean keeps the slashes on the Player\'s bars', '\t\t\tTheme:ShowBarWeave(entry, slashes)', '\t\t\tTheme:ShowBarWeave(entry, true)', RS],
  ['player bars', PLAYERBARS, 'every frame\'s split ramp turned pink', '\tif ramp and frame and frame == _G.ElvUF_Player and PlayerBars.Pink() then', '\tif ramp and PlayerBars.Pink() then', RS],
  ['player bars', PLAYERBARS, 'ElvUI\'s colour pass not followed (pink lost at the next health update)', "\t\thooksecurefunc(health, 'PostUpdateColor', PlayerBars.OnColor)\n", '', RS],
  // the command and the page
  ['commands', RESTORE, '/banzai resource gets one word only', "\tlocal rest = string.match(input or '', '^%s*%S*%s*(.-)%s*$') or ''", '\tlocal rest = argument'],
  ['options', OPTIONS, 'the page writes the setting past the bar\'s own range checks', '\tlocal function Set(key) return function(_, value) Options.ResourceChoose(key, value) end end', '\tlocal function Set(key) return function(_, value) local art = Art() if art then art:Set(key, value) end end end'],
];
// 1.6.0-dev (part 3b) the Shotokan Player layouts on ElvUI: the session (the profile's Shotokan layer), WoW Forever's gate
// on both sides, whose power ElvUI's bar shows, ElvUI's Player visuals given back, the resource bar's anchor held / let
// go / pinned again after ElvUI makes its mover, the cast bar's place and the emblem's dimming, the emblem gap and the
// mirrored frame, the power strip's room, the ghost opacity's bounds, combat, secret health; the layer (written, the
// split Player skipped, the marker, ElvUI's cast bar), the live switch between Shotokan layouts and its combat deferral,
// the resource scale in the layer, the commands' and the page's routes. No colour, coordinate, size, spacing, border or
// label is mutated. (node tools/mutate.js 3b)
const SHOTOKAN = 'dist/BushidoPrivateCompat/Shotokan.lua';
const SK = 'shotokan';
const MUTANTS_3B = [
  // the session and the client
  ['session', SHOTOKAN, 'the block drawn without the profile\'s Shotokan layer (before the reload)', 'return (Theme.IsShotokan(db.frameStyle) and Shotokan:Session()) and true or false', 'return Theme.IsShotokan(db.frameStyle) and true or false', SK],
  // ElvUI's own Player visuals
  ['power', SHOTOKAN, 'ElvUI\'s power bar left visible while BANZAI\'s bar owns the power', 'local hidePower = shown and ns.Resource and ns.Resource.active and true or false', 'local hidePower = false', SK],
  ['power', SHOTOKAN, 'ElvUI\'s power bar hidden although BANZAI\'s bar is not drawn (the slot empty)', 'local hidePower = shown and ns.Resource and ns.Resource.active and true or false', 'local hidePower = shown and true or false', SK],
  ['release', SHOTOKAN, 'ElvUI\'s Player visuals never given back after a Shotokan layout', '\tif was then Shotokan.ElvUIVisuals(false) end\n', '', SK],
  // the class resource bar's anchor and mover
  ['anchor', SHOTOKAN, 'the resource bar\'s anchor never let go (left on the hidden block)', '\t\tif ns.Resource and ns.Resource.ReleaseAnchor then ns.Resource.ReleaseAnchor() end\n', '', SK],
  ['anchor', RESOURCE, 'the resource bar\'s own mover listed while the block holds the bar', '\t\ttoggle = E.DisableMover\n', '\t\ttoggle = E.EnableMover\n', SK],
  ['anchor', RESOURCE, 'ElvUI\'s new mover takes the anchor off the block (no pin again)', "\t\tns.Shotokan.PinResource() -- (ElvUI's CreateMover put the anchor on the new mover)\n", '', SK],
  // the cast bar and the emblem
  ['cast place', SHOTOKAN, 'the cast bar always above the row', "return (db.shotokanCast == 'BELOW') and 'BELOW' or 'ABOVE'", "return 'ABOVE'", SK],
  ['dim', SHOTOKAN, 'the row dims its hub for a cast (its cast bar is not on the hub)', 'Shotokan.dims = not g.split', 'Shotokan.dims = true', SK],
  ['dim', SHOTOKAN, 'the emblem never dims under the cast bar in its slot', '\tif Shotokan.dims then Shotokan.Dim(true) end', '\tif false then Shotokan.Dim(true) end', SK],
  // the emblem gap and the mirrored frame
  ['emblem gap', SHOTOKAN, 'TOUCH ignored (always the gap)', "\tif Shotokan.EmblemGap(db) ~= 'TOUCH' then return gap end", '\tif true then return gap end', SK],
  ['emblem gap', SHOTOKAN, 'a frame without a measure touches the hub\'s centre (no gap kept)', "\tif type(hub) ~= 'number' or hub <= 0 then return gap end", "\tif type(hub) ~= 'number' then return 0 end", SK],
  ['mirror', SHOTOKAN, 'an asymmetric health frame never mirrored (measured on the wrong end)', '\tif p.sprite and allowed and Shotokan.NeedsMirror(p.sprite, allowed) then', '\tif false then', SK],
  // the power strip's room
  ['strip', RESOURCE, 'the strip below never makes room in the block', '\treturn (Resource.active and Resource.strip and g and g.drop) or 0', '\treturn 0', SK],
  ['strip', SHOTOKAN, 'the vertical block ignores the strip below (the emblem over it)', 'under = under - Resource.StripDrop()', 'under = under', SK],
  // the ghost opacity
  ['opacity', SHOTOKAN, 'a ghost opacity over 40 % kept', '\tif value > L[2] then return L[2] end\n', '', SK],
  ['commands', SHOTOKAN, '/banzai frame opacity takes the percent as the opacity', 'Shotokan.ClampOpacity(percent and percent / 100 or nil)', 'Shotokan.ClampOpacity(percent or nil)', SK],
  // combat and secret values
  ['combat', SHOTOKAN, 'the block built and placed in combat', "\tif InCombat() then\n\t\tif ns.Resource and ns.Resource.AfterCombat then ns.Resource.AfterCombat('shotokan:layout', function() Shotokan:Refresh() end) end\n\t\treturn false\n\tend\n", '', SK],
  ['secret values', SHOTOKAN, 'a secret health value is rounded into a number', "\t\t\tlocal plain = type(value) == 'number' and not IsSecret(value)\n", '\t\t\tlocal plain = true\n', SK],
  // the layer (BushidoPrivateRestore)
  ['layer', TRANSFORM, 'a Shotokan layout writes no layer', "if T.FrameStyle(opts.frameStyle) == 'CLASSIC' then return false end", "if T.FrameStyle(opts.frameStyle) ~= 'SPLIT' then return false end"],
  ['layer', TRANSFORM, 'the split Player written in place of the Shotokan Player', "\t\tif not (shotokan and key == 'player') then", '\t\tif true then'],
  ['marker', TRANSFORM, 'no Shotokan marker (Banzai Art builds the split Player over the block\'s frame)', "\t\tunit('player', true, 'customTexts', 'b-SplitName', 'banzaiShotokan')\n", ''],
  ['cast bar', TRANSFORM, 'ElvUI\'s player cast bar left on under the bamboo cast bar', "\t\tif opts.splitCastBar ~= false then unit('player', false, 'castbar', 'enable') end\n", ''],
  ['follow', RESTORE, 'the resource scale never sizes the Shotokan room', "\t\t\topts.resourceScale = T.ShotokanScale(CompatSetting('resourceScale', 1)) -- the room's size and the block's place\n", ''],
  // the live switch
  ['live switch', RESTORE, 'one Shotokan layout to another asks for a reload', '\tlocal live = T.IsShotokan(before) and T.IsShotokan(Restore.LayerStyle())', '\tlocal live = false'],
  ['combat', RESTORE, 'ElvUI\'s Player frame updated and its movers placed in combat', "\tif InCombatLockdown() then\n\t\tRestore.shotokanPending = true\n\t\treturn 'combat'\n\tend\n", ''],
  // the command and the page
  ['commands', RESTORE, '/banzai frame opacity / castbar / emblem not routed to Banzai Art', 'Restore.SHOTOKAN_WORDS = { opacity = true, castbar = true, emblem = true }', 'Restore.SHOTOKAN_WORDS = {}'],
  ['options', OPTIONS, 'the SHOTOKAN page writes past Banzai Art\'s range checks', "function(_, v) Options.ShotokanChoose('ghostOpacity', v) end", "function(_, v) local art = Art() if art then art:Set('ghostOpacity', v) end end"],
];
// 1.6.0-dev (part 3c, job BZB-20261212-235804-EV3C): TARGET VISIBILITY and the meters - the ring's role and state rules,
// the focus' colour choice, the arrow switch and the refused file, the profile and combat gates of the target's size and
// the enemy nameplates, the fading's target / hidden-answer rules, the arena rings' combat guard, the end of combat;
// the meters' reset triggers and gates, windows 3 and up, the Weave gate, the art hold and its combat wait; the Weave
// rows' routing, the rows given back, the full bar call, WoW Forever, the height layer's signature and its combat wait.
// No colour, coordinate, size, spacing, border or label is mutated. (node tools/mutate.js 3c)
const TARGET = 'dist/BushidoPrivateCompat/Target.lua';
const METER = 'dist/BushidoPrivateCompat/Meter.lua';
const TG = 'target';
const MT = 'test_meter.';
const MR = 'meter_restore';
const MUTANTS_3C = [
  // Target.lua: what is shown
  ['role', TARGET, 'the focus\' highlight wins over the target\'s', "\tif isTarget == true then return 'target' end\n\tif isFocus == true then return 'focus' end", "\tif isFocus == true then return 'focus' end\n\tif isTarget == true then return 'target' end", TG],
  ['glow', TARGET, 'the focus keeps cyan beside a cyan target', 'return Theme.FOCUS_COLORS.clashes[key] and Theme.FOCUS_COLORS.other or Theme.FOCUS_COLORS.usual', 'return Theme.FOCUS_COLORS.usual', TG],
  ['arrow', TARGET, 'the arrow switch ignored', "return role == 'target' and db ~= nil and db.targetArrow == true", "return role == 'target'", TG],
  ['arrow', TARGET, 'a refused arrow file still shown (no block arrow instead)', "drawn = f.arrow:SetTexture(Theme.MEDIA .. A.file, 'CLAMP', 'CLAMP', 'TRILINEAR') ~= false", "f.arrow:SetTexture(Theme.MEDIA .. A.file, 'CLAMP', 'CLAMP', 'TRILINEAR') drawn = true", TG],
  ['state', TARGET, 'a friend gets the ring', "\tif not Hostile(unit) then return nil, 'not an enemy' end\n", '', TG],
  ['state', TARGET, 'the focus that is the target gets a second ring', "\t\tfocusSpot, focusWhy = nil, 'the focus is the target'\n", '', TG],
  ['profile', TARGET, 'the highlight runs on another ElvUI profile', 'return Target.Supported() and Active() and Theme:DB().targetFocus == true', 'return Target.Supported() and Theme:DB().targetFocus == true', TG],
  // the game's settings and ElvUI's plates
  ['combat', TARGET, 'the target\'s size set in combat', "\tif InCombat() then\n\t\tAfterCombat('target:scale', Target.ApplyScale)\n\t\treturn 'COMBAT'\n\tend\n", '', TG],
  ['scale', TARGET, 'the value before overwritten by BANZAI\'s (never the game\'s given back)', 'if root.targetScaleKept == nil then root.targetScaleKept = now end', 'root.targetScaleKept = now', TG],
  ['fade', TARGET, 'the target\'s own plate faded', "\t\t\tif isTarget == true or isFocus == true then\n\t\t\t\tframe:SetAlpha(1)", "\t\t\tif isFocus == true then\n\t\t\t\tframe:SetAlpha(1)", TG],
  ['secret values', TARGET, 'a hidden target answer read as "not the target"', '\t\t\telseif IsSecret(isTarget) then', '\t\t\telseif false then', TG],
  ['combat', TARGET, 'an arena ring anchored to the protected frame in combat', '\tif InCombat() then return nil end\n', '', TG],
  ['combat', TARGET, 'the enemy nameplates switched on in combat', "\tif InCombat() then return 'COMBAT' end\n", '', TG],
  ['events', PLATE, 'what was owed in combat never done when it ends', '\t\tif ns.Target and ns.Target.RunOwed then ns.Target.RunOwed() end\n', '', TG],
  // Meter.lua
  ['reset', METER, 'a login or a reload resets the meters (the same match)', '\tif isLogin == true or isReload == true or not known then return false end', '\tif not known then return false end', MT],
  ['reset', METER, 'reset twice with nothing fought between', '\t\tif Meter.fresh then\n', '\t\tif false then\n', MT],
  ['combat', METER, 'the meters reset in combat', "\tif InCombat() then return false, 'combat' end\n", '', MT],
  ['secret values', METER, 'the meters reset while a window reads a secret size', "\t\tif Meter.DetailsSecret() then return false, 'secret' end\n", '', MT],
  ['profile', METER, 'the meters reset on another ElvUI profile', "\t\tif not Active() then return false, 'inactive' end\n", '', MT],
  ['extra', METER, 'which windows BANZAI closed not kept (never opened again)', '\t\t\troot.detailsExtra[key][index] = true\n', '', MT],
  ['weave', METER, 'the rows woven in every meter style', "\treturn Meter.FrameStands() and Theme:DB().detailsStyle == 'WEAVE'", '\treturn Meter.FrameStands()', MT],
  ['art', METER, 'the skin\'s art not held (Details shows it again)', '\t\tGuard(region, q)\n', '', MT],
  ['combat', METER, 'the art, the colours and the windows changed in combat', "\tif Busy() then\n\t\tAfterCombat('meter:look', Meter.Look)\n\t\treturn rows, 'later'\n\tend\n", '', MT],
  // BushidoPrivateRestore
  ['routing', TRANSFORM, 'BANZAI Weave read as BANZAI Current', "\tif style == 'COMPACT' or style == 'WEAVE' then return style end", "\tif style == 'COMPACT' then return style end", MR],
  ['kept', RESTORE, 'the rows before Weave never given back', '\t\tif kept and kept[index] then T.DetailsRowGiveBack(row, kept[index]) end\n', '', MR],
  ['kept', RESTORE, 'Weave\'s own rows kept as the ones to give back', 'if not T.DetailsWeaveHolds(holder.row_info, weave.height / scale, 1 / scale) then db.detailsRowsKept[index] = T.DetailsRowKeep(holder.row_info) end', 'db.detailsRowsKept[index] = T.DetailsRowKeep(holder.row_info)', MR],
  ['bar call', RESTORE, 'Weave refreshed through the 1.3.0 call (no texture, no colours)', "\t\t\tlocal full = style == 'WEAVE' or (kept and kept[i]) -- the bar's own texture and colours changed too", '\t\t\tlocal full = false', MR],
  ['layer', RESTORE, '12 put into the layer\'s options (every character\'s signature changes)', 'if plateHeight ~= T.NAMEPLATES.height then opts.plateHeight = plateHeight end', 'opts.plateHeight = plateHeight', MR],
  ['combat', RESTORE, 'ElvUI\'s nameplates laid out in combat', "\tif InCombatLockdown() then\n\t\tself.plateHeightPending = true\n\t\treturn 'written - ElvUI\\'s nameplates follow when combat ends'\n\tend\n", '', MR],
];
// 1.6.0-dev (part 3d): the automatic setup's state machine (the default, the refused / off / applied / away / spec /
// restored states and their order), its combat wait and the state looked at again after it, the setup's own question,
// the new character through Character Sync, the away character on the shared profile, a failed apply; the reload
// question's kill switch; the conflicts' EllesmereUI module rule and the login answer; the login, Apply and Banzai Art
// gates. No colour, coordinate, size, spacing, border or label is mutated. (node tools/mutate.js 3d)
const SETUP = 'dist/BushidoPrivateRestore/Setup.lua';
const CONFLICTS = 'dist/BushidoPrivateRestore/Conflicts.lua';
const ST = 'test_setup';
const CF = 'test_conflicts';
const MUTANTS_3D = [
  ['default', SETUP, 'the automatic setup off unless it was switched on', 'function Setup.Auto() return DB().autoApply ~= false end', 'function Setup.Auto() return DB().autoApply == true end', ST],
  ['state', SETUP, 'a refused session still sets itself up', "\tif ns.Conflicts and ns.Conflicts.Refused() then return 'REFUSED' end\n", '', ST],
  ['state', SETUP, '/banzai autoapply off ignored', "\tif not Setup.Auto() then return 'OFF' end\n", '', ST],
  ['state', SETUP, 'a profile switched away counts as applied', "\t\tif Current() == T.PROFILE then return 'APPLIED' end\n", "\t\tdo return 'APPLIED' end\n", ST],
  ['state', SETUP, 'ElvUI\'s spec profiles overridden', "\t\tif SpecProfiles() then return 'SPEC' end\n", '', ST],
  ['restore', SETUP, 'a restored character set up again', "\tif record and record.restored then return 'RESTORED' end\n", '', ST],
  ['restore', SETUP, 'the restore looked at before the apply (a character applied again after a restore stays "restored")', "\tlocal record = Record()\n\tif record and record.applied then", "\tlocal record = Record()\n\tif record and record.restored then return 'RESTORED' end\n\tif record and record.applied then", ST],
  ['combat', SETUP, 'the setup runs in combat', "\tif InCombatLockdown() then\n\t\tSetup.pending = kind\n\t\treturn 'WAIT'\n\tend\n", '', ST],
  ['combat', SETUP, 'the state not looked at again after combat (a change meanwhile ignored)', "\tif state ~= kind then return 'CHANGED' end\n", '', ST],
  ['combat', SETUP, 'the end of combat never runs the waiting setup', 'if Setup.pending then Setup.Run(Setup.pending) end', 'if false then Setup.Run(Setup.pending) end', ST],
  ['question', SETUP, 'the setup\'s own question never asked (the plain one instead)', "\tR.setupRun = kind -- Restore:AskReload asks the setup's question instead of the plain one\n", '', ST],
  ['new', SETUP, 'a new character applied past Character Sync (no backup of its own BANZAI settings)', "\t\t\tif not ns.Sync then return R:Apply('automatic setup') end", "\t\t\tdo return R:Apply('automatic setup') end", ST],
  ['away', SETUP, 'an away character\'s shared profile rebuilt (not reused)', "return R:Apply('automatic setup', { reuse = true })", "return R:Apply('automatic setup')", ST],
  ['failed', SETUP, 'a failed apply reported as set up', 'if not (ok and applied and record and record.applied) then', 'if not ok then', ST],
  ['reload', RESTORE, '/banzai reloadprompt off ignored', 'if not self:ReloadPrompt() then', 'if false then', ST],
  ['conflict', CONFLICTS, 'EllesmereUI refused without a frame module', '\t\t\t\tif #found > 0 then', '\t\t\t\tif true then', ST],
  ['conflict', CONFLICTS, 'the login answer still counts addons that are only enabled', "Conflicts.result = Conflicts.Scan(phase ~= 'login')", 'Conflicts.result = Conflicts.Scan(true)', ST],
  ['gate', RESTORE, 'the login goes on beside a refused addon', "\tif self:ConflictNotice() then return 'REFUSED' end -- 1.6.0-dev (part 3d): nothing else runs\n", '\tself:ConflictNotice()\n', ST],
  ['gate', RESTORE, 'Apply runs beside a refused addon', "\tlocal refused = self:Refused() -- 1.6.0-dev (part 3d)\n\tif refused then\n\t\tPrint(ns.Conflicts.Line(refused))\n\t\treturn false\n\tend\n", '', ST],
  ['art', COMPAT, 'Banzai Art shown beside a refused addon', '\tif Refused() then return false end\n\tlocal E = Engine()', '\tlocal E = Engine()', CF],
];
// 1.6.0 (part 3e): the WoW Forever gating rules - the class resource bar by class + talent tree (the map, its class
// check, no leading tree, an unmapped tree, the tree position, the starter specialisation never read, the Forever Combo
// Points reading and its ticker), the Shotokan block and its emblem on Forever, the layer / Weave / nameplate height
// written on Forever, target visibility and the meters on Forever, the automatic setup's component gate (NEW and AWAY).
// No colour, coordinate, size, spacing, border or label is mutated. (node tools/mutate.js 3e)
const MUTANTS_3E = [
  ['map', RESOURCE, 'WoW Forever takes the Retail rules (the class + tree map skipped)', "\tif Forever() then\n\t\tlocal rule = specID and Resource.FOREVER_RULES[specID]", "\tif false then\n\t\tlocal rule = specID and Resource.FOREVER_RULES[specID]", RS],
  ['map', RESOURCE, 'another class\'s Forever rule taken', "\t\tif rule and rule.class == class then return rule end\n\t\tif specID == nil", "\t\tif rule then return rule end\n\t\tif specID == nil", RS],
  ['map', RESOURCE, 'a Paladin tree mapped (to Retail\'s Holy Power art)', 'WARRIOR = { [1] = 71, [2] = 72, [3] = 73 }, ROGUE', 'WARRIOR = { [1] = 71, [2] = 72, [3] = 73 }, PALADIN = { [3] = 70 }, ROGUE', RS],
  ['no tree', RESOURCE, 'every class without a leading tree gets a Retail class bar', 'if specID == nil and Resource.FOREVER_CLASS[class] then return Resource.FOREVER_CLASS[class] end', 'if specID == nil then return Resource.FOREVER_CLASS[class] or Resource.CLASS_DEFAULT[class] end', RS],
  ['no tree', RESOURCE, 'Warrior and Rogue without a leading tree lose their one resource', 'if specID == nil and Resource.FOREVER_CLASS[class] then return Resource.FOREVER_CLASS[class] end', 'do end', RS],
  ['unmapped', RESOURCE, 'an unmapped tree reads as "no tree"', 'return (specID == nil) and Resource.FOREVER_NO_TREE or Resource.FOREVER_UNMAPPED', 'return Resource.FOREVER_NO_TREE', RS],
  ['tree position', RESOURCE, 'the tree position ignored (always the first tree)', 'return class, (map and map[tree.index]) or false', 'return class, (map and map[1]) or false', RS],
  ['talent tree', RESOURCE, 'WoW Forever reads the specialisation calls instead of the talent trees', "\tif Forever() then\n\t\tlocal tree = ns.Flavor.TalentTree", "\tif false then\n\t\tlocal tree = ns.Flavor.TalentTree", RS],
  ['combo', RESOURCE, 'Combo Points read with the Retail call (UnitPower) on WoW Forever', "local value = points('player', 'target')", "local value = Fn('UnitPower')('player', rule.power)", RS],
  ['combo', RESOURCE, 'no target is a withheld value (ElvUI\'s bar), not zero points', '\tif value == nil then value = 0 end -- no target: no points\n', '', RS],
  ['combo', RESOURCE, 'the Forever points read on the player\'s power events only (a new target never shown)', 'maelstromWeapon = true, combo = true }', 'maelstromWeapon = true }', RS],
  ['shotokan', SHOTOKAN, 'WoW Forever has no Shotokan block', 'function Shotokan.Supported()\n\treturn true', 'function Shotokan.Supported()\n\treturn not (ns.Flavor and ns.Flavor.IsForever and ns.Flavor.IsForever())', SK],
  ['shotokan', SHOTOKAN, 'the Forever emblem painted for the borrowed Retail specialisation', "\tif ns.Flavor and ns.Flavor.IsForever and ns.Flavor.IsForever() then\n\t\tlocal Identity = ns.Identity", "\tif false then\n\t\tlocal Identity = ns.Identity", SK],
  ['layer', RESTORE, 'WoW Forever writes a Shotokan layout as BANZAI SPLIT again', "function Restore.LayerStyle()\n\treturn T.FrameStyle(CompatSetting('frameStyle', 'CLASSIC'))", "function Restore.LayerStyle()\n\tlocal style = T.FrameStyle(CompatSetting('frameStyle', 'CLASSIC'))\n\tif T.IsShotokan(style) and Flavor and Flavor.IsForever() then return 'SPLIT' end\n\treturn style", 'forever_restore'],
  ['layer', RESTORE, 'WoW Forever writes BANZAI Weave as BANZAI Current', "function Restore:DetailsStyleHere()\n\treturn T.DetailsStyle(CompatSetting('detailsStyle', 'CURRENT'))", "function Restore:DetailsStyleHere()\n\tlocal style = T.DetailsStyle(CompatSetting('detailsStyle', 'CURRENT'))\n\tif style == 'WEAVE' and Flavor and Flavor.IsForever() then return 'CURRENT' end\n\treturn style", MR],
  ['layer', RESTORE, 'WoW Forever keeps the nameplates at 12', 'if plateHeight ~= T.NAMEPLATES.height then opts.plateHeight = plateHeight end', 'if plateHeight ~= T.NAMEPLATES.height and not (Flavor and Flavor.IsForever()) then opts.plateHeight = plateHeight end', MR],
  ['target', TARGET, 'WoW Forever draws no target visibility', 'function Target.Supported()\n\treturn true', 'function Target.Supported()\n\treturn not (ns.Flavor and ns.Flavor.IsForever and ns.Flavor.IsForever())', TG],
  ['meter', METER, 'WoW Forever resets no meter', 'function Meter.Supported()\n\treturn true', 'function Meter.Supported()\n\treturn not (ns.Flavor and ns.Flavor.IsForever and ns.Flavor.IsForever())', MT],
  ['setup', SETUP, 'WoW Forever sets a new character up with a required component missing', "\treturn Setup.Blocked() and 'BLOCKED' or 'NEW'\nend", "\treturn 'NEW'\nend", ST],
  ['setup', SETUP, 'WoW Forever switches an away character back with a required component missing', "\t\treturn Setup.Blocked() and 'BLOCKED' or 'AWAY'", "\t\treturn 'AWAY'", ST],
];
const SETS = { '3e': MUTANTS_3E, '3d': MUTANTS_3D, '3c': MUTANTS_3C, '3b': MUTANTS_3B, '3a': MUTANTS_3A, '1.5.3': MUTANTS_153, '1.5.2': MUTANTS_152, weave: MUTANTS_WEAVE, dev3: MUTANTS_DEV3, release: MUTANTS_RELEASE, '1.3.2': MUTANTS_132, '1.3.3': MUTANTS_133, '1.3.4': MUTANTS_134, '1.3.5': MUTANTS_135, '1.3.6': MUTANTS_136, '1.3.7': MUTANTS_137, '1.3.8': MUTANTS_138, 'font-bakeoff': MUTANTS_FONT_BAKEOFF, forever: MUTANTS_FOREVER };

function suiteFor(file) {
  if (file.startsWith('dist/BushidoPrivateRestore/')) return 'restore';
  if (file === PANEL_JS) return 'parchment'; // 1.3.7: the parchment material's generator and the preview's layout
  return file.startsWith('dist/') ? 'compat' : 'icons';
}
// 1.5.0-dev1: the source a built file comes from (the shared client adapter is one file copied into both addons)
// (1.6.0-dev part 3d: and the list of the addons BANZAI does not run beside)
const sourceOf = (rel) => { const m = rel.match(/^dist\/[^/]+\/(Flavor|Conflicts)\.lua$/); return m ? `shared/${m[1]}.lua` : rel.replace(/^dist\//, 'addons/'); };

const originals = new Map();
function restoreAll() { for (const [file, text] of originals) fs.writeFileSync(file, text); originals.clear(); }
process.on('SIGINT', () => { restoreAll(); process.exit(130); });

function main() {
  const set = SETS[process.argv[2]] ? process.argv[2] : '1.3.8';
  const MUTANTS = SETS[set];
  const only = SETS[process.argv[2]] ? process.argv[3] : process.argv[2]; // a word of the mutants to run (all when absent)
  for (const rel of new Set(MUTANTS.map((m) => m[1]).filter((r) => r.startsWith('dist/')))) {
    if (!fs.existsSync(path.join(ROOT, rel))) throw new Error('run npm run build first (the Lua mutants change the built ' + rel + ')');
    if (fs.readFileSync(path.join(ROOT, rel), 'utf8') !== fs.readFileSync(path.join(ROOT, sourceOf(rel)), 'utf8')) throw new Error('dist/ is older than its source (' + rel + ') - run npm run build first');
  }
  // the suites must pass unmutated (1.5.0-dev1: a mutant may name the one suite that guards it)
  for (const suite of [...new Set(MUTANTS.map((m) => m[5] || suiteFor(m[1])))]) {
    const r = spawnSync(process.execPath, [path.join(ROOT, 'tests', 'run.js'), suite], { cwd: ROOT, encoding: 'utf8' });
    if (r.status !== 0) throw new Error(`the ${suite} suite fails without any mutation:\n${r.stdout}`);
  }
  const rows = [];
  console.log(`BANZAI ${set} targeted mutants (${MUTANTS.length})`);
  for (const [contract, rel, what, findText, replaceText, suite] of MUTANTS.filter((m) => !only || m[2].includes(only) || m[0].includes(only))) {
    const file = path.join(ROOT, rel);
    const text = fs.readFileSync(file, 'utf8');
    // 1.5.0-dev1: a mutant written with \n finds its place whatever line ending the checkout gave the file
    const eol = text.includes('\r\n') ? '\r\n' : '\n';
    const find = findText.replace(/\r?\n/g, eol);
    const replace = replaceText.replace(/\r?\n/g, eol);
    const count = text.split(find).length - 1;
    if (count !== 1) { rows.push({ contract, what, rel, result: `NOT APPLIED (${count} matches)` }); continue; }
    originals.set(file, text);
    try {
      fs.writeFileSync(file, text.replace(find, () => replace));
      const t0 = Date.now();
      // 1.5.0-dev3: a mutant that makes a suite run away is stopped after five minutes and counts as caught (the run did not pass)
      const r = spawnSync(process.execPath, [path.join(ROOT, 'tests', 'run.js'), suite || suiteFor(rel)], { cwd: ROOT, encoding: 'utf8', timeout: 300000 });
      const failed = ((r.stdout || '').match(/tests: \d+ passed, (\d+) failed/) || [])[1];
      rows.push({ contract, what, rel, result: r.status !== 0 ? `killed (${failed || '?'} failing)` : 'SURVIVED', ms: Date.now() - t0 });
    } finally { restoreAll(); }
    const last = rows[rows.length - 1];
    console.log(`${last.result.startsWith('killed') ? 'killed  ' : 'SURVIVED'}  [${contract}] ${what}  (${rel}, ${last.ms} ms)`);
  }
  const killed = rows.filter((r) => r.result.startsWith('killed')).length;
  console.log(`\nmutation: ${killed} of ${rows.length} mutants killed` + (killed === rows.length ? '' : ' - survivors: ' + rows.filter((r) => !r.result.startsWith('killed')).map((r) => r.what).join('; ')));
  process.exit(killed === rows.length ? 0 : 1);
}

try { main(); } catch (e) { restoreAll(); console.error(String(e.message || e)); process.exit(1); }
