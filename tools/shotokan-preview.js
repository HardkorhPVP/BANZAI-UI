#!/usr/bin/env node
// BANZAI UI - ElvUI edition 1.6.0-dev (part 3b): CLOSE-UP PREVIEWS of the Shotokan Player layouts on ElvUI, rendered as
// part 3a's class resource bar previews were (tools/resource-preview.js, whose painting helpers this uses):
//   1  the BUILT Banzai Art (dist/BushidoPrivateCompat, its TOC order) runs in the tests' Lua VM (tests/mocks.lua), the
//      BANZAI profile active with the Shotokan layer (the profile's marker as BushidoPrivateRestore writes it); for each
//      case Resource.lua and Shotokan.lua lay out the block and what they laid out is read back from their own frames
//      (the resource frame, its pips and strip, the health frame, its fill and channel mask, the emblem, the ghost, the
//      cast bar's place, the texts' places) - nothing is re-implemented;
//   2  painted with the built TGA files at 2 pixels a BANZAI unit, in the client's layer order;
//   3  resampled to the game's scale (the BANZAI profile's UI scale 0.71 at 2560 x 1440: 1x) and twice that (2x).
// THE LAYOUT MOCK: the bamboo cast bar is drawn as a plain outline with its fill and name (its bamboo pieces are not
// painted), the texts in a stand-in pixel font, ElvUI's Player frame (ElvUF_Player - its click area, invisible in the
// game) as a dashed outline. Not a screenshot.
//
//   npm run build && node tools/shotokan-preview.js [outDir]      (default docs/preview/3b)
'use strict';

const fs = require('fs');
const path = require('path');
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require('fengari');
const tga = require('./lib/tga');
const R = require('./resource-preview');

const ROOT = path.join(__dirname, '..');
const DIST = path.join(ROOT, 'dist', 'BushidoPrivateCompat');
const { PX, GAME, BACK } = R;

const DUMP = String.raw`
local ns = HK_NS
local Theme, Resource, Shotokan, Split = ns.Theme, ns.Resource, ns.Shotokan, ns.Split
local E = ElvUI[1]
HK_ElvData.current = 'JiberishUI - Bushido Private'
HK_PLAYER_NAME = 'Banzai'
local V = { power = {}, max = {}, raw = {}, primary = 0, primaryMax = 100, health = 750, healthMax = 1000 }
function UnitPower(_, kind, raw) if kind == nil then return V.primary end if raw then return V.raw[kind] end return V.power[kind] end
function UnitPowerMax(_, kind) if kind == nil then return V.primaryMax end return V.max[kind] end
function UnitHealth() return V.health end
function UnitHealthMax() return V.healthMax end
function UnitStagger() return 0 end
function GetRuneCooldown() return 0, 10, true end
function GetPowerRegenForPowerType() return nil end
C_UnitAuras = { GetPlayerAuraBySpellID = function() return nil end }
function AbbreviateNumbers(v) if v >= 1000 then return string.format('%.0fK', v / 1000) end return tostring(math.floor(v + 0.5)) end
function E:CreateMover(parent, name) local m = HK_NewFrame('Frame', name, UIParent) parent:ClearAllPoints() parent:SetPoint('CENTER', m, 'CENTER', 0, 0) end
function E:EnableMover() end
function E:DisableMover() end
function HK_UF:Configure_ClassBar() end
local player = HK_NewFrame('Button', 'ElvUF_Player', UIParent)
player.db = { classbar = { enable = true } }
player.CAN_HAVE_CLASSBAR, player.USE_CLASSBAR = true, true
player.Health = HK_NewFrame('StatusBar', 'ElvUF_PlayerHealth', player)
player.Power = HK_NewFrame('StatusBar', 'ElvUF_PlayerPower', player)
E.db = E.db or {}
E.db.unitframe = E.db.unitframe or { units = {} }
E.db.unitframe.units.player = E.db.unitframe.units.player or {}
E.db.unitframe.units.player.customTexts = { ['b-SplitName'] = { enable = false, banzaiSplit = true, banzaiSpec = true, banzaiShotokan = true } }

local function J(v)
	local t = type(v)
	if t == 'nil' then return 'null' elseif t == 'boolean' then return tostring(v) elseif t == 'number' then return (v ~= v) and 'null' or string.format('%.6g', v)
	elseif t == 'string' then return (string.format('%q', v):gsub('\\\n', '\\n')) elseif t ~= 'table' then return 'null' end
	local n = #v
	local out = {}
	if n > 0 then for i = 1, n do out[i] = J(v[i]) end return '[' .. table.concat(out, ',') .. ']' end
	for k, x in pairs(v) do if type(x) ~= 'function' and type(x) ~= 'userdata' then out[#out + 1] = string.format('%q', tostring(k)) .. ':' .. J(x) end end
	return '{' .. table.concat(out, ',') .. '}'
end
local function P(f) local p = f.points and f.points[1] return p and { p[1], p[3], p[4] or 0, p[5] or 0 } or nil end
local function Plain(s) return type(s) == 'string' and HK_Plain(s) or nil end
local rows = {}
for _, c in ipairs(PV_CASES) do
	local db = Theme:DB()
	db.frameStyle, db.shotokanCast, db.emblemGap, db.resourceStrip, db.ghostOpacity = c.style, c.cast, c.gap, c.strip, 0.15
	db.resourceStyle, db.resourceScale, db.splitCastBar, db.playerBarFill, db.playerFrameArt = 'CUSTOM', 1, true, 'ART', 'CLASS'
	HK_UNITS.player = c.class
	HK_SPEC_INDEX = 1
	HK_SPECINFO = { [1] = { c.spec, c.specName, '', 0, 'DAMAGER' } }
	HK_POWER.player = { type = 0, token = c.token, max = c.powerMax }
	Resource.withheld, Resource.fallen, Resource.stripWithheld = nil, nil, nil
	local rule = Resource.SPECS[c.spec]
	V.power, V.max, V.raw = {}, {}, {}
	if rule.power then V.max[rule.power] = rule.max V.power[rule.power] = math.max(1, rule.max - 1) V.raw[rule.power] = (rule.max - 1) * 10 end
	V.primaryMax, V.primary = c.powerMax, math.floor(c.powerMax * 0.72)
	Split.session, Split.sessionShotokan = nil, nil
	HK_CASTS.player = nil
	Resource:Refresh()
	if Resource.holder then Resource.holder.effectiveScale = 0.71 end
	Resource:Refresh()
	HK_CASTS.player = { kind = 'cast', name = c.castName, start = 1000, finish = 3000 }
	HK_NOW = 2.2
	Shotokan.CastEvent('UNIT_SPELLCAST_START')
	local g, h, rh, sh = Shotokan.geometry, Resource.holder, Shotokan.holder, Resource.holder and Resource.holder.strip
	local row = { name = c.name, shown = Shotokan.result == 'SHOWN', why = Shotokan.note, err = Shotokan.lastError, g = g }
	if row.shown then
		row.res = { w = h.w, h = h.h, art = h.art.shown and { path = h.art.path, coords = h.art.coords } or nil, pips = {}, treatment = Resource.rule and Resource.rule.treatment }
		if h.fillBack.shown then row.res.back = { p = P(h.fillBack), w = h.fillBack.w, h = h.fillBack.h, path = h.fillBack.path, color = h.fillBack.color, ct = h.fillBack.colorTexture } end
		if h.bar.shown then row.res.bar = { p = P(h.bar), w = h.bar.w, h = h.bar.h, path = h.bar.statusTexture, color = h.bar.barColor, max = h.bar.max, value = h.bar.value } end
		for i = 1, Resource.count or 0 do
			local s = h.slots[i]
			row.res.pips[i] = { p = P(s), w = s.w, h = s.h, empty = s.empty.path, emptyColor = s.empty.color, fill = s.bar.statusTexture, min = s.bar.min, max = s.bar.max, value = s.bar.value, vertical = s.bar.orientation == 'VERTICAL' }
		end
		if Resource.strip and sh.shown then
			row.res.strip = { mode = c.strip, p = P(sh), w = sh.w, h = sh.h, ct = sh.back.colorTexture, color = sh.bar.barColor, max = sh.bar.max, value = sh.bar.value,
				bar = { p = P(sh.bar), w = sh.bar.w, h = sh.bar.h, all = sh.bar.allPoints and true or false, path = sh.bar.statusTexture },
				art = sh.artLayer.shown and { path = sh.art.path, coords = sh.art.coords } or nil }
		end
		row.hp = { art = rh.art.shown and { path = rh.art.path, coords = rh.art.coords } or nil, bar = { p = P(rh.bar), w = rh.bar.w, h = rh.bar.h, path = rh.bar.statusTexture, color = rh.bar.barColor, max = rh.bar.max, value = rh.bar.value },
			floor = rh.floor.shown and rh.floor.colorTexture or nil, masked = Shotokan.masked, mask = Shotokan.masked and g.mask or nil, over = g.over, trough = Resource.TROUGH,
			value = rh.valueText.shown and { text = rh.valueText.text, p = P(rh.valueText), size = rh.valueText.fontSize } or nil,
			percent = rh.percentText.shown and { text = rh.percentText.text, p = P(rh.percentText), size = rh.percentText.fontSize } or nil,
			name = { text = Plain(rh.nameText.text), p = P(rh.nameText), size = rh.nameText.fontSize },
			spec = { text = Plain(rh.specText.text), p = P(rh.specText), size = rh.specText.fontSize } }
		row.emblem = rh.emblem.shown and { p = P(rh.emblem), w = rh.emblem.w, path = rh.emblem.icon.path, coords = rh.emblem.icon.coords, alpha = Shotokan.emblemAlpha, kind = Shotokan.emblemKind } or nil
		row.ghost = rh.ghost.shown and { p = P(rh.ghost), w = rh.ghost.w, path = rh.ghost.icon.path, coords = rh.ghost.icon.coords, alpha = rh.ghost.alpha } or nil
		local bar = Shotokan.castBar
		row.cast = bar and bar.shown and { p = P(bar), w = bar.w, h = bar.h, inset = bar.inset, min = bar.status.min, max = bar.status.max, value = bar.status.value, name = Plain(bar.name.text) } or nil
		row.elvui = { w = c.elvW, h = c.elvH }
	end
	HK_CASTS.player = nil
	Shotokan.CastEvent('UNIT_SPELLCAST_STOP')
	rows[#rows + 1] = row
end
PV_JSON = J(rows)
`;

function dump(cases) {
  const toc = fs.readFileSync(path.join(DIST, 'BushidoPrivateCompat.toc'), 'utf8').split(/\r?\n/).map((l) => l.trim()).filter((l) => l && !l.startsWith('#'));
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);
  const q = (s) => JSON.stringify(String(s).replace(/\\/g, '/'));
  const casesLua = '{' + cases.map((c) => `{ name = ${q(c.name)}, class = ${q(c.class)}, spec = ${c.spec}, specName = ${q(c.specName)}, token = ${q(c.token)}, powerMax = ${c.powerMax}, style = ${q(c.style)}, cast = ${q(c.cast)}, gap = ${q(c.gap)}, strip = ${q(c.strip)}, castName = ${q(c.castName)}, elvW = ${c.elvW}, elvH = ${c.elvH} }`).join(',\n') + '}';
  const chunk = ['HK_FLAVOR = \'retail\'', 'HK_TEXTURES = {}', `HK_FILES = { ${toc.map((f) => q(path.join(DIST, f))).join(', ')} }`, `dofile(${q(path.join(ROOT, 'tests', 'mocks.lua'))})`, `PV_CASES = ${casesLua}`, DUMP, 'return PV_JSON'].join('\n');
  if (lauxlib.luaL_loadstring(L, to_luastring(chunk)) !== lua.LUA_OK) throw new Error('load: ' + to_jsstring(lua.lua_tostring(L, -1)));
  if (lua.lua_pcall(L, 0, 1, 0) !== lua.LUA_OK) throw new Error('run: ' + to_jsstring(lua.lua_tostring(L, -1)));
  const rows = JSON.parse(to_jsstring(lua.lua_tostring(L, -1)));
  for (const r of rows) if (r.res && !Array.isArray(r.res.pips)) r.res.pips = [];
  return rows;
}

// ---------------------------------------------------------------- painting (part 3a's helpers)
const cache = new Map();
function tex(gamePath) {
  const rel = gamePath.replace(/^Interface\\AddOns\\BushidoPrivateCompat\\/, '').replace(/\\/g, '/') + '.tga';
  if (!cache.has(rel)) {
    const file = path.join(DIST, rel);
    if (!fs.existsSync(file)) throw new Error('the build has no ' + rel);
    cache.set(rel, tga.read(file));
  }
  return cache.get(rel);
}
const whole = (t) => [0, 0, t.w, t.h];
const coordsOf = (t, c) => (c && c.length >= 4) ? [c[0] * t.w, c[2] * t.h, c[1] * t.w, c[3] * t.h] : whole(t);
// a texture over a rectangle, kept where the mask (alpha channel) lets it through
function drawMasked(img, t, src, dst, o, mask) {
  if (!mask) return R.draw(img, t, src, dst, o);
  const layer = R.make(img.w, img.h, [0, 0, 0]);
  for (let i = 0; i < layer.w * layer.h; i++) layer.px[i * 4 + 3] = 0;
  const copy = { w: img.w, h: img.h, px: Buffer.from(img.px) };
  R.draw(copy, t, src, dst, o);
  for (let Y = Math.floor(dst[1]); Y < Math.ceil(dst[1] + dst[3]); Y++) for (let X = Math.floor(dst[0]); X < Math.ceil(dst[0] + dst[2]); X++) {
    if (X < 0 || Y < 0 || X >= img.w || Y >= img.h) continue;
    const tx = Math.floor((X + 0.5 - mask.x) / mask.w * mask.tex.w); const ty = Math.floor((Y + 0.5 - mask.y) / mask.h * mask.tex.h);
    const a = (tx < 0 || ty < 0 || tx >= mask.tex.w || ty >= mask.tex.h) ? 0 : mask.tex.px[(ty * mask.tex.w + tx) * 4 + 3] / 255;
    const k = (Y * img.w + X) * 4;
    for (let ch = 0; ch < 3; ch++) img.px[k + ch] = Math.round(img.px[k + ch] * (1 - a) + copy.px[k + ch] * a);
  }
}
function dashed(img, x, y, w, h, c) {
  const put = (X, Y) => { if (((X + Y) >> 2) % 2 === 0 && X >= 0 && Y >= 0 && X < img.w && Y < img.h) { const k = (Y * img.w + X) * 4; img.px[k] = c[0]; img.px[k + 1] = c[1]; img.px[k + 2] = c[2]; } };
  for (let X = Math.round(x); X <= Math.round(x + w); X++) { put(X, Math.round(y)); put(X, Math.round(y + h)); }
  for (let Y = Math.round(y); Y <= Math.round(y + h); Y++) { put(Math.round(x), Y); put(Math.round(x + w), Y); }
}

function paint(r) {
  if (!r.shown) throw new Error(`${r.name}: not drawn - ${r.why} ${r.err || ''}`);
  const g = r.g;
  // every part's rectangle in BANZAI units from the block's root (x right, y up): its centre and size
  const parts = [];
  const res = { cx: g.resX, cy: g.resY, w: r.res.w, h: r.res.h };
  const hp = { cx: g.frameX, cy: g.frameY, w: g.frameW, h: g.frameH };
  parts.push(res, hp);
  if (r.emblem) parts.push({ cx: r.emblem.p[2], cy: r.emblem.p[3], w: r.emblem.w, h: r.emblem.w });
  if (r.ghost) parts.push({ cx: r.ghost.p[2], cy: r.ghost.p[3], w: r.ghost.w, h: r.ghost.w });
  if (r.cast) parts.push({ cx: r.cast.p[2], cy: r.cast.p[3], w: r.cast.w, h: r.cast.h });
  const lines = (r.hp.name.size || 12) * 2.6;
  parts.push({ cx: hp.cx, cy: hp.cy - hp.h / 2 - (g.labelDrop || 0) - lines / 2, w: hp.w, h: lines });
  if (r.res.strip && r.res.strip.mode === 'BELOW') parts.push({ cx: res.cx, cy: res.cy - res.h / 2 - r.res.strip.h, w: r.res.strip.w, h: 2 * r.res.strip.h });
  if (g.split) parts.push({ cx: (g.left + g.right) / 2, cy: 0, w: g.rowW, h: 1 });
  const minX = Math.min(...parts.map((p) => p.cx - p.w / 2)); const maxX = Math.max(...parts.map((p) => p.cx + p.w / 2));
  const minY = Math.min(...parts.map((p) => p.cy - p.h / 2)); const maxY = Math.max(...parts.map((p) => p.cy + p.h / 2));
  const pad = 12;
  const img = R.make(Math.ceil((maxX - minX) * PX) + 2 * pad, Math.ceil((maxY - minY) * PX) + 2 * pad, BACK);
  const X = (x) => pad + (x - minX) * PX; const Y = (y) => pad + (maxY - y) * PX;
  const box = (p) => [X(p.cx - p.w / 2), Y(p.cy + p.h / 2), p.w * PX, p.h * PX];
  // a child's rectangle from its parent's top-left corner (TOPLEFT x, -y)
  const child = (parentBox, q) => [parentBox[0] + q.p[2] * PX, parentBox[1] - q.p[3] * PX, q.w * PX, q.h * PX];
  // 1 the ghost (BACKGROUND strata), 2 the emblem
  if (r.ghost) { const t = tex(r.ghost.path); R.draw(img, t, coordsOf(t, r.ghost.coords), box({ cx: r.ghost.p[2], cy: r.ghost.p[3], w: r.ghost.w, h: r.ghost.w }), { alpha: r.ghost.alpha }); }
  if (r.emblem && r.emblem.path) { const t = tex(r.emblem.path); R.draw(img, t, coordsOf(t, r.emblem.coords), box({ cx: r.emblem.p[2], cy: r.emblem.p[3], w: r.emblem.w, h: r.emblem.w }), { alpha: r.emblem.alpha == null ? 1 : r.emblem.alpha }); }
  // 3 the class resource bar (part 3a's frame): its empty part, its bar, its art, its pips, its strip
  const rb = box(res);
  const q = r.res;
  if (q.back) {
    const d = child(rb, q.back);
    if (q.back.path) R.draw(img, tex(q.back.path), whole(tex(q.back.path)), d, { vertex: q.back.color });
    else if (q.back.ct) R.rect(img, d, q.back.ct.slice(0, 3).map((v) => v * 255), q.back.ct[3]);
  }
  if (q.bar && q.bar.max > 0) R.draw(img, tex(q.bar.path), whole(tex(q.bar.path)), child(rb, q.bar), { vertex: q.bar.color, share: Math.max(0, Math.min(1, q.bar.value / q.bar.max)) });
  const strip = q.strip;
  const stripBox = strip && (strip.mode === 'BELOW' ? [rb[0] + strip.p[2] * PX, rb[1] + rb[3] - strip.p[3] * PX, strip.w * PX, strip.h * PX] : child(rb, strip));
  const stripBar = () => {
    const d = strip.bar.all ? stripBox : child(stripBox, strip.bar);
    if (strip.ct) R.rect(img, d, strip.ct.slice(0, 3).map((v) => v * 255), strip.ct[3]);
    if (strip.max > 0) R.draw(img, tex(strip.bar.path), whole(tex(strip.bar.path)), d, { vertex: strip.color, share: Math.max(0, Math.min(1, strip.value / strip.max)) });
  };
  // (the strip "inside" lies over a pip frame's painted trough and under its pips; under a skin's art - Resource.lua)
  const pips = q.treatment === 'PIPS';
  if (strip && strip.mode === 'INSIDE' && !pips) stripBar();
  if (q.art) { const t = tex(q.art.path); R.draw(img, t, coordsOf(t, q.art.coords), rb); }
  if (strip && strip.mode === 'INSIDE' && pips) stripBar();
  for (const p of q.pips) {
    const d = [rb[0] + (p.p[2] - p.w / 2) * PX, rb[1] - (p.p[3] + p.h / 2) * PX, p.w * PX, p.h * PX];
    if (p.empty) R.draw(img, tex(p.empty), whole(tex(p.empty)), d, { vertex: p.emptyColor });
    const share = p.vertical ? Math.max(0, Math.min(1, p.value)) : ((p.max > p.min) ? Math.max(0, Math.min(1, (p.value - p.min) / (p.max - p.min))) : 0);
    if (share > 0) R.draw(img, tex(p.fill), whole(tex(p.fill)), d, { share, vertical: p.vertical });
  }
  if (strip && strip.mode === 'BELOW') {
    stripBar();
    if (strip.art) { const t = tex(strip.art.path); R.draw(img, t, coordsOf(t, strip.art.coords), stripBox); }
  }
  // 4 the health frame: the floor, the empty part, the fill (cut to the channel), the art - under or over it
  const hb = box(hp);
  const h = r.hp;
  const fill = child(hb, h.bar);
  const mask = h.mask ? { tex: tex('Interface\\AddOns\\BushidoPrivateCompat\\media\\BanzaiChannel\\' + h.mask.file), x: hb[0] + h.mask.x * PX, y: hb[1] + h.mask.y * PX, w: h.mask.w * PX, h: h.mask.h * PX } : null;
  const artFirst = h.over;
  const drawArt = () => { if (h.art) { const t = tex(h.art.path); R.draw(img, t, coordsOf(t, h.art.coords), hb); } };
  if (artFirst) drawArt();
  if (h.floor) R.rect(img, fill, h.floor.slice(0, 3).map((v) => v * 255), 1);
  const trough = h.trough.map((v) => v * 255);
  if (mask) drawMasked(img, tex(h.bar.path), whole(tex(h.bar.path)), fill, { vertex: [h.trough[0] * 0.6, h.trough[1] * 0.6, h.trough[2] * 0.6, 0.94] }, mask);
  else R.rect(img, fill, trough, 0.94);
  if (h.bar.max > 0) drawMasked(img, tex(h.bar.path), whole(tex(h.bar.path)), fill, { vertex: h.bar.color, share: Math.max(0, Math.min(1, h.bar.value / h.bar.max)) }, mask);
  if (!artFirst) drawArt();
  // 5 the texts (stand-in font): value and percent in the room, the name and the specialisation under the frame
  const roomBox = [hb[0] + g.x0 * PX, hb[1] + g.y0 * PX, g.ww * PX, g.wh * PX];
  const gl = (size) => Math.max(1, Math.round((size || 11) * PX / 9));
  if (h.value && h.value.text) { const k = gl(h.value.size); R.text(img, h.value.text, Math.round(roomBox[0] + h.value.p[2] * PX), Math.round(roomBox[1] + roomBox[3] / 2 - 3.5 * k), [255, 255, 255], k, true); }
  if (h.percent && h.percent.text) { const k = gl(h.percent.size); const w = String(h.percent.text).length * 6 * k; R.text(img, h.percent.text, Math.round(roomBox[0] + roomBox[2] + h.percent.p[2] * PX - w), Math.round(roomBox[1] + roomBox[3] / 2 - 3.5 * k), [255, 255, 255], k, true); }
  const under = hb[1] + hb[3];
  if (h.name.text && h.name.p) { const k = gl(h.name.size); R.text(img, h.name.text, Math.round(hb[0] + h.name.p[2] * PX), Math.round(under - h.name.p[3] * PX), [156, 255, 77], k, true); }
  if (h.spec.text && h.spec.p) { const k = gl(h.spec.size); const w = String(h.spec.text).length * 6 * k; R.text(img, h.spec.text, Math.round(hb[0] + hb[2] + h.spec.p[2] * PX - w), Math.round(under - h.spec.p[3] * PX), [214, 196, 255], k, true); }
  // 6 the cast bar - LAYOUT MOCK: the bamboo outline, the dark interior, the amber fill, the name
  if (r.cast) {
    const c = r.cast; const d = box({ cx: c.p[2], cy: c.p[3], w: c.w, h: c.h }); const ins = (c.inset || 4) * PX;
    R.rect(img, d, [118, 146, 74], 1);
    const inner = [d[0] + ins, d[1] + ins, d[2] - 2 * ins, d[3] - 2 * ins];
    R.rect(img, inner, [6, 16, 12], 0.84);
    const share = (c.max > c.min) ? Math.max(0, Math.min(1, (c.value - c.min) / (c.max - c.min))) : 0;
    R.rect(img, [inner[0], inner[1], inner[2] * share, inner[3]], [255, 178, 0], 1);
    if (c.name) { const k = Math.max(1, Math.round(inner[3] / 12)); const w = c.name.length * 6 * k; R.text(img, c.name, Math.round(inner[0] + inner[2] / 2 - w / 2), Math.round(inner[1] + inner[3] / 2 - 3.5 * k), [245, 242, 230], k, true); }
  }
  // 7 ElvUI's Player frame under the health room (its click area; invisible in the game) - dashed
  const ex = g.wx - r.elvui.w / 2; const ey = g.wy + r.elvui.h / 2;
  dashed(img, X(ex), Y(ey), r.elvui.w * PX, r.elvui.h * PX, [80, 220, 255]);
  return img;
}

// ---------------------------------------------------------------- the cases
// the nominal ElvUI frame the layer writes at 100 % (Transform T.ShotokanGeometry: 374 x 35 texels at 0.5 units)
const ELV = { w: 187, h: 18 };
const SPECS = [
  { key: 'arcane', class: 'MAGE', spec: 62, specName: 'Arcane', token: 'MANA', powerMax: 250000, castName: 'Arcane Blast', note: 'pip frame, channel mask, mirrored in the row' },
  { key: 'arms', class: 'WARRIOR', spec: 71, specName: 'Arms', token: 'RAGE', powerMax: 100, castName: 'Slam', note: 'skin frame, the fill in its window' },
  { key: 'retribution', class: 'PALADIN', spec: 70, specName: 'Retribution', token: 'MANA', powerMax: 250000, castName: 'Flash of Light', note: 'pip frame, channel mask' },
];
const LAYOUTS = [
  { tag: 'shotokan', style: 'SHOTOKAN', cast: 'ABOVE', gap: 'GAP', strip: 'INSIDE', label: 'SHOTOKAN - the cast bar in the emblem\'s slot (the emblem dimmed under it)' },
  { tag: 'ghost', style: 'GHOST', cast: 'ABOVE', gap: 'GAP', strip: 'INSIDE', label: 'SHOTOKAN GHOST - the faded emblem behind the bars (15 %)' },
  { tag: 'split-gap-above', style: 'SHOTOKANSPLIT', cast: 'ABOVE', gap: 'GAP', strip: 'INSIDE', label: 'SHOTOKAN SPLIT - emblem gap, cast bar above the row' },
  { tag: 'split-touch-below', style: 'SHOTOKANSPLIT', cast: 'BELOW', gap: 'TOUCH', strip: 'INSIDE', label: 'SHOTOKAN SPLIT - emblem touching, cast bar below the row' },
];
const STRIPS = [
  { tag: 'strip-inside', style: 'SHOTOKAN', strip: 'INSIDE', label: 'the mana strip INSIDE the pip frame' },
  { tag: 'strip-below', style: 'SHOTOKAN', strip: 'BELOW', label: 'the mana strip in a small frame BELOW (the block makes room)' },
  { tag: 'strip-off', style: 'SHOTOKAN', strip: 'OFF', label: 'the mana strip OFF' },
  { tag: 'split-strip-below', style: 'SHOTOKANSPLIT', strip: 'BELOW', label: 'SHOTOKAN SPLIT, the mana strip BELOW (the name line under it)' },
];

function main(outDir) {
  outDir = outDir || path.join(ROOT, 'docs', 'preview', '3b');
  fs.mkdirSync(outDir, { recursive: true });
  const version = /## Version: (\S+)/.exec(fs.readFileSync(path.join(DIST, 'BushidoPrivateCompat.toc'), 'utf8'))[1];
  const cases = [];
  for (const s of SPECS) for (const l of LAYOUTS) cases.push({ ...s, ...l, name: `${s.key}-${l.tag}`, elvW: ELV.w, elvH: ELV.h, specLabel: s.note });
  const arcane = SPECS[0];
  for (const l of STRIPS) cases.push({ ...arcane, cast: 'ABOVE', gap: 'GAP', ...l, name: `arcane-${l.tag}`, elvW: ELV.w, elvH: ELV.h, specLabel: arcane.note });
  const rows = dump(cases);
  const head = `BANZAI UI - ElvUI edition ${version} + 1.6.0-dev part 3b - resource bar BANZAI custom at 100 %, slashes and class art, class frames`;
  const source = 'RENDERED FROM THE BUILT BANZAI ART (LUA + TGA) - LAYOUT MOCK: CAST BAR OUTLINE, STAND-IN FONT, DASHED = ELVUF_PLAYER (CLICK AREA)';
  const files = []; const index = []; const cells = [];
  cases.forEach((c, i) => {
    const row = rows[i];
    const comp = paint(row);
    const name = `${String(i + 1).padStart(2, '0')}-${c.name}`;
    const caption = `${R.CLASS_NAMES[c.class]} ${c.specName} (${c.note}) - ${c.label}`;
    for (const [tag, k, gl] of [['1x', GAME / PX, 1], ['2x', 2 * GAME / PX, 2]]) {
      const img = R.captioned(R.atScale(comp, k), [caption, `${tag === '1x' ? 'in-game scale (UI scale 0.71, 2560 x 1440)' : '2 x the in-game scale'} - ${head}`, source], gl);
      const file = path.join(outDir, `${name}-${tag}.png`);
      R.save(file, img); files.push(file);
      if (tag === '1x') cells.push({ label: `${String(i + 1).padStart(2, '0')} ${R.CLASS_NAMES[c.class]} ${c.specName} - ${c.label}`.slice(0, 96), img: R.atScale(comp, k) });
    }
    const g = row.g;
    index.push({ file: `${name}-1x.png`, class: R.CLASS_NAMES[c.class], spec: c.specName, style: c.style, castbar: c.cast, emblemGap: c.gap, strip: c.strip, note: row.why,
      health: { mask: row.hp.mask ? row.hp.mask.file : null, over: row.hp.over, mirrored: !!g.mirrored, room: [g.ww, g.wh] }, emblem: row.emblem ? row.emblem.kind : null, ghost: !!row.ghost,
      cast: row.cast ? { place: g.castPlace || 'SLOT', y: g.castY } : null, stripDrawn: row.res.strip ? row.res.strip.mode : null });
  });
  const ov = path.join(outDir, 'overview-shotokan-layouts.png');
  R.save(ov, R.grid(cells, 2, 'Shotokan, Shotokan Ghost, Shotokan Split and the power strip - in-game scale', [head, source]));
  files.push(ov);
  fs.writeFileSync(path.join(outDir, 'index.json'), JSON.stringify({ version, part: '1.6.0-dev part 3b', scale: { '1x': `${GAME.toFixed(4)} screen pixel a BANZAI unit (the BANZAI profile's UI scale 0.71 at 2560 x 1440)`, '2x': 'twice that' },
    mock: 'the bamboo cast bar as a plain outline with its fill and name; the texts in a stand-in pixel font; ElvUF_Player (ElvUI\'s frame, its click area) dashed at the layer\'s nominal 187 x 18', cases: index, files: files.map((f) => path.basename(f)) }, null, 1) + '\n');
  return { files, outDir };
}

if (require.main === module) {
  const r = main(process.argv[2] ? path.resolve(process.argv[2]) : null);
  console.log(`previews: ${r.files.length} files in ${path.relative(ROOT, r.outDir)}`);
}
module.exports = { main, dump };
