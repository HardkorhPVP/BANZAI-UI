#!/usr/bin/env node
// BANZAI UI - ElvUI edition 1.6.0-dev (part 3a): CLOSE-UP PREVIEWS of the class resource bar on ElvUI, rendered the way
// the EllesmereUI edition's review pictures were (tools/ellesmere-111-pictures.js there):
//   1  the BUILT Banzai Art (dist/BushidoPrivateCompat, its TOC order) runs in the tests' Lua VM (tests/mocks.lua), the
//      BANZAI profile active, BANZAI custom at 100 % with the defaults (slashes and class art, class frames); for every
//      specialisation a full and an empty reading is handed to Resource.lua and what it laid out is read back from its
//      own frames (the frame sprite, the fill and its empty part, every pip, the number) - nothing is re-implemented;
//   2  painted with the built TGA files at 2 pixels a BANZAI unit (one frame texel at 100 % is one pixel), in the
//      client's layer order;
//   3  resampled (linear light, Mitchell) to the game's scale - the BANZAI profile's UI scale 0.71 at 2560 x 1440 is
//      4/3 screen pixel a unit (1x) - and to twice that (2x).
// Not a screenshot: the client's font is not drawn (a stand-in pixel font marks where the number stands).
//
//   npm run build && node tools/resource-preview.js [outDir]      (default docs/preview/3a)
'use strict';

const fs = require('fs');
const path = require('path');
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require('fengari');
const tga = require('./lib/tga');
const png = require('./lib/png');
const rs = require('./lib/resample');
const glyphs = require('./lib/glyphs');

const ROOT = path.join(__dirname, '..');
const DIST = path.join(ROOT, 'dist', 'BushidoPrivateCompat');
const PX = 2; // composite pixels a BANZAI unit
const GAME = 0.71 * 1440 / 768; // screen pixels a unit: the BANZAI profile's UI scale at 2560 x 1440 (1.33)
const BACK = [58, 62, 68];
const CLASS_NAMES = { DEATHKNIGHT: 'Death Knight', DEMONHUNTER: 'Demon Hunter', DRUID: 'Druid', EVOKER: 'Evoker', HUNTER: 'Hunter', MAGE: 'Mage', MONK: 'Monk',
  PALADIN: 'Paladin', PRIEST: 'Priest', ROGUE: 'Rogue', SHAMAN: 'Shaman', WARLOCK: 'Warlock', WARRIOR: 'Warrior' };

// ---------------------------------------------------------------- the layout, by the built Lua itself
const DUMP = String.raw`
local ns = HK_NS
local Theme, Resource, Art = ns.Theme, ns.Resource, ns.ResourceArt
HK_ElvData.current = 'JiberishUI - Bushido Private'
local M = getmetatable(UIParent).__index
local R = { power = {}, max = {}, raw = {}, primary = 0, primaryMax = 100, stagger = 0, healthMax = 1000, auras = {}, fragments = 0 }
function UnitPower(_, kind, raw) if kind == nil then return R.primary end if raw then return R.raw[kind] end return R.power[kind] end
function UnitPowerMax(_, kind) if kind == nil then return R.primaryMax end return R.max[kind] end
function UnitStagger() return R.stagger end
function UnitHealthMax() return R.healthMax end
function GetRuneCooldown(i) if R.runesEmpty then return HK_NOW, 10, false end return 0, 10, true end
function GetPowerRegenForPowerType() return nil end
C_UnitAuras = { GetPlayerAuraBySpellID = function(id) return R.auras[id] end }
C_Spell.GetSpellCastCount = function() return R.fragments end
local player = HK_NewFrame('Frame', 'ElvUF_Player', UIParent)
player.db = { classbar = { enable = true } }
player.CAN_HAVE_CLASSBAR, player.USE_CLASSBAR = true, true
-- a value as plain text (the client's own abbreviation stands in)
function AbbreviateNumbers(v) if v >= 1000 then return string.format('%.0fK', v / 1000) end return tostring(math.floor(v + 0.5)) end

local function J(v)
	local t = type(v)
	if t == 'nil' then return 'null' elseif t == 'boolean' then return tostring(v) elseif t == 'number' then return (v ~= v) and 'null' or string.format('%.6g', v)
	elseif t == 'string' then return string.format('%q', v):gsub('\\\n', '\\n') end
	local n = #v
	local out = {}
	if n > 0 then for i = 1, n do out[i] = J(v[i]) end return '[' .. table.concat(out, ',') .. ']' end
	for k, x in pairs(v) do out[#out + 1] = string.format('%q', tostring(k)) .. ':' .. J(x) end
	return '{' .. table.concat(out, ',') .. '}'
end
local function Rect(r)
	local p = r.points and r.points[1]
	return { x = p and p[4] or 0, y = p and -(p[5] or 0) or 0, w = r.w, h = r.h, point = p and p[1] }
end
local rows = {}
for _, c in ipairs(PV_CASES) do
	HK_UNITS.player = c.class
	HK_SPEC_INDEX = 1
	HK_SPECINFO = { [1] = { c.spec, 'spec', '', 0, 'DAMAGER' } }
	HK_POWER.player = { type = 0, token = c.token, max = c.powerMax }
	Resource.withheld, Resource.fallen = nil, nil
	local rule = Resource.SPECS[c.spec]
	local full = c.state == 'full'
	R.power, R.max, R.raw, R.auras = {}, {}, {}, {}
	if rule.power then R.max[rule.power] = rule.max R.power[rule.power] = full and rule.max or 0 R.raw[rule.power] = (full and rule.max or 0) * 10 end
	R.primaryMax = c.powerMax
	R.primary = full and math.floor(c.powerMax * 0.72) or 0
	R.stagger = full and 380 or 0
	R.runesEmpty = not full
	R.fragments = full and rule.max or 0
	R.auras[Resource.SPELLS.icicles] = full and { applications = rule.max } or nil
	R.auras[Resource.SPELLS.maelstromWeapon] = full and { applications = 5 } or nil
	Resource:Refresh()
	if Resource.holder then Resource.holder.effectiveScale = 0.71 end
	local ok = Resource:Refresh()
	local h = Resource.holder
	local row = { key = rule.art, spec = c.spec, state = c.state, shown = ok, why = Resource.note, w = h.w, h = h.h, treatment = Resource.rule and Resource.rule.treatment }
	if ok then
		row.art = h.art.shown and { path = h.art.path, coords = h.art.coords } or nil
		if h.fillBack.shown then row.back = Rect(h.fillBack) row.back.path = h.fillBack.path row.back.color = h.fillBack.color row.back.colorTexture = h.fillBack.colorTexture end
		if h.bar.shown then row.bar = Rect(h.bar) row.bar.path = h.bar.statusTexture row.bar.color = h.bar.barColor row.bar.min, row.bar.max, row.bar.value = 0, h.bar.max, h.bar.value end
		row.text = h.text.shown and { text = h.text.text, x = h.text.points[1] and h.text.points[1][4] or 0, size = h.text.fontSize } or nil
		row.pips = {}
		for i = 1, Resource.count or 0 do
			local s = h.slots[i]
			local p = s.points[1]
			row.pips[i] = { x = p[4], y = -p[5], w = s.w, h = s.h, empty = s.empty.path, emptyColor = s.empty.color, fill = s.bar.statusTexture,
				min = s.bar.min, max = s.bar.max, value = s.bar.value, vertical = s.bar.orientation == 'VERTICAL', fillAlpha = s.bar.alpha }
		end
	end
	rows[#rows + 1] = row
end
PV_JSON = J(rows)
`;

function dump(cases) {
  const toc = fs.readFileSync(path.join(DIST, 'BushidoPrivateCompat.toc'), 'utf8').split(/\r?\n/).map((l) => l.trim()).filter((l) => l && !l.startsWith('#'));
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);
  const q = (s) => JSON.stringify(s.replace(/\\/g, '/'));
  const casesLua = '{' + cases.map((c) => `{ class = ${q(c.class)}, spec = ${c.spec}, state = ${q(c.state)}, token = ${q(c.token)}, powerMax = ${c.powerMax} }`).join(',\n') + '}';
  const chunk = [
    `HK_FLAVOR = 'retail'`,
    'HK_TEXTURES = {}',
    `HK_FILES = { ${toc.map((f) => q(path.join(DIST, f))).join(', ')} }`,
    `dofile(${q(path.join(ROOT, 'tests', 'mocks.lua'))})`,
    `PV_CASES = ${casesLua}`,
    DUMP,
    'return PV_JSON',
  ].join('\n');
  if (lauxlib.luaL_loadstring(L, to_luastring(chunk)) !== lua.LUA_OK) throw new Error('load: ' + to_jsstring(lua.lua_tostring(L, -1)));
  if (lua.lua_pcall(L, 0, 1, 0) !== lua.LUA_OK) throw new Error('run: ' + to_jsstring(lua.lua_tostring(L, -1)));
  const rows = JSON.parse(to_jsstring(lua.lua_tostring(L, -1)));
  for (const r of rows) if (!Array.isArray(r.pips)) r.pips = []; // (an empty Lua table reads as an object)
  return rows;
}

// the specialisations in the addon's own order, from the built Resource.lua
function specs() {
  const text = fs.readFileSync(path.join(DIST, 'Resource.lua'), 'utf8');
  const order = /Resource\.SPEC_ORDER = \{([^}]*)\}/.exec(text)[1].split(',').map((s) => Number(s.trim())).filter(Boolean);
  const powers = {};
  for (const m of /Resource\.SPEC_POWER = \{([\s\S]*?)\n\}/.exec(text)[1].matchAll(/\[(\d+)\] = '([A-Z_]+)'/g)) powers[Number(m[1])] = m[2];
  return order.map((id) => {
    const m = new RegExp(`\\[${id}\\] = [PS]\\('([A-Z]+)', '([^']+)', '([A-Z_]+)'`).exec(text);
    if (!m) throw new Error('no rule for ' + id);
    const token = powers[id] || 'MANA';
    return { id, class: m[1], specName: m[2], key: m[3], token, powerMax: token === 'MANA' ? 250000 : 100 };
  });
}

// ---------------------------------------------------------------- painting
function make(w, h, c) {
  const img = { w, h, px: Buffer.alloc(w * h * 4) };
  for (let i = 0; i < w * h; i++) { img.px[i * 4] = c[0]; img.px[i * 4 + 1] = c[1]; img.px[i * 4 + 2] = c[2]; img.px[i * 4 + 3] = 255; }
  return img;
}
function sample(tex, u, v, lim) { // bilinear, premultiplied, clamped to the texel rectangle
  const x = Math.max(lim[0] + 0.5, Math.min(lim[1] - 0.5, u)) - 0.5; const y = Math.max(lim[2] + 0.5, Math.min(lim[3] - 0.5, v)) - 0.5;
  const x0 = Math.floor(x); const y0 = Math.floor(y); const fx = x - x0; const fy = y - y0;
  let r = 0; let g = 0; let b = 0; let a = 0;
  for (const [dx, dy, wgt] of [[0, 0, (1 - fx) * (1 - fy)], [1, 0, fx * (1 - fy)], [0, 1, (1 - fx) * fy], [1, 1, fx * fy]]) {
    if (wgt <= 0) continue;
    const X = Math.min(tex.w - 1, Math.max(0, x0 + dx)); const Y = Math.min(tex.h - 1, Math.max(0, y0 + dy));
    const o = (Y * tex.w + X) * 4; const pa = tex.px[o + 3] / 255;
    r += tex.px[o] * pa * wgt; g += tex.px[o + 1] * pa * wgt; b += tex.px[o + 2] * pa * wgt; a += pa * wgt;
  }
  return [r, g, b, a];
}
function over(img, X, Y, pr, pg, pb, a) {
  if (X < 0 || Y < 0 || X >= img.w || Y >= img.h || a <= 0) return;
  const o = (Y * img.w + X) * 4;
  img.px[o] = Math.round(Math.min(255, pr + img.px[o] * (1 - a))); img.px[o + 1] = Math.round(Math.min(255, pg + img.px[o + 1] * (1 - a)));
  img.px[o + 2] = Math.round(Math.min(255, pb + img.px[o + 2] * (1 - a))); img.px[o + 3] = 255;
}
// a texture region stretched over a rectangle, the vertex colour multiplying; share: the status bar's filled part
function draw(img, tex, src, dst, o = {}) {
  const v = o.vertex || [1, 1, 1, 1]; const alpha = (v[3] == null ? 1 : v[3]) * (o.alpha == null ? 1 : o.alpha);
  const lim = [Math.min(src[0], src[2]), Math.max(src[0], src[2]), Math.min(src[1], src[3]), Math.max(src[1], src[3])];
  for (let Y = Math.floor(dst[1]); Y < Math.ceil(dst[1] + dst[3]); Y++) for (let X = Math.floor(dst[0]); X < Math.ceil(dst[0] + dst[2]); X++) {
    const cx = X + 0.5; const cy = Y + 0.5;
    if (cx < dst[0] || cy < dst[1] || cx > dst[0] + dst[2] || cy > dst[1] + dst[3]) continue;
    const tu = (cx - dst[0]) / dst[2]; const tv = (cy - dst[1]) / dst[3];
    if (o.share != null && (o.vertical ? (1 - tv) > o.share : tu > o.share)) continue;
    const [r, g, b, a] = sample(tex, src[0] + tu * (src[2] - src[0]), src[1] + tv * (src[3] - src[1]), lim);
    over(img, X, Y, r * v[0] * alpha, g * v[1] * alpha, b * v[2] * alpha, a * alpha);
  }
}
function rect(img, dst, c, a) {
  for (let Y = Math.floor(dst[1]); Y < Math.ceil(dst[1] + dst[3]); Y++) for (let X = Math.floor(dst[0]); X < Math.ceil(dst[0] + dst[2]); X++) over(img, X, Y, c[0] * a, c[1] * a, c[2] * a, a);
}
// the stand-in pixel font (tools/lib/glyphs.js and the letters it lacks)
const MORE = {
  J: ['00111', '00010', '00010', '00010', '00010', '10010', '01100'], K: ['10001', '10010', '10100', '11000', '10100', '10010', '10001'],
  O: ['01110', '10001', '10001', '10001', '10001', '10001', '01110'], P: ['11110', '10001', '10001', '11110', '10000', '10000', '10000'],
  R: ['11110', '10001', '10001', '11110', '10100', '10010', '10001'], V: ['10001', '10001', '10001', '10001', '10001', '01010', '00100'],
  W: ['10001', '10001', '10001', '10101', '10101', '10101', '01010'], X: ['10001', '10001', '01010', '00100', '01010', '10001', '10001'],
  Y: ['10001', '10001', '01010', '00100', '00100', '00100', '00100'], Z: ['11111', '00001', '00010', '00100', '01000', '10000', '11111'],
  ' ': ['00000', '00000', '00000', '00000', '00000', '00000', '00000'], '.': ['00000', '00000', '00000', '00000', '00000', '01100', '01100'],
  ',': ['00000', '00000', '00000', '00000', '01100', '00100', '01000'], ':': ['00000', '01100', '01100', '00000', '01100', '01100', '00000'],
  '%': ['11001', '11010', '00010', '00100', '01000', '01011', '10011'], '/': ['00001', '00010', '00010', '00100', '01000', '01000', '10000'],
  '(': ['00010', '00100', '01000', '01000', '01000', '00100', '00010'], ')': ['01000', '00100', '00010', '00010', '00010', '00100', '01000'],
  '+': ['00000', '00100', '00100', '11111', '00100', '00100', '00000'], '=': ['00000', '00000', '11111', '00000', '11111', '00000', '00000'],
  "'": ['00100', '00100', '01000', '00000', '00000', '00000', '00000'],
};
const FONT = { ...glyphs.GLYPHS, ...MORE };
function text(img, str, x, y, colour, g, outline) {
  const s = String(str).toUpperCase();
  const put = (ox, oy, c) => {
    for (let i = 0; i < s.length; i++) {
      const rows = FONT[s[i]] || FONT[' '];
      for (let r = 0; r < 7; r++) for (let k = 0; k < 5; k++) {
        if (rows[r][k] !== '1') continue;
        for (let dy = 0; dy < g; dy++) for (let dx = 0; dx < g; dx++) over(img, x + ox + (i * 6 + k) * g + dx, y + oy + r * g + dy, c[0], c[1], c[2], 1);
      }
    }
  };
  if (outline) for (const [ax, ay] of [[-1, 0], [1, 0], [0, -1], [0, 1], [1, 1]]) put(ax, ay, [0, 0, 0]);
  put(0, 0, colour);
  return s.length * 6 * g;
}

function painter() {
  const cache = new Map();
  const tex = (gamePath) => { // Interface\AddOns\BushidoPrivateCompat\media\BanzaiResource\x -> dist/.../x.tga
    const rel = gamePath.replace(/^Interface\\AddOns\\BushidoPrivateCompat\\/, '').replace(/\\/g, '/') + '.tga';
    if (!cache.has(rel)) {
      const file = path.join(DIST, rel);
      if (!fs.existsSync(file)) throw new Error('the build has no ' + rel);
      cache.set(rel, tga.read(file));
    }
    return cache.get(rel);
  };
  const whole = (t) => [0, 0, t.w, t.h];
  const coordsOf = (t, c) => (c && c.length >= 4) ? [c[0] * t.w, c[2] * t.h, c[1] * t.w, c[3] * t.h] : whole(t);
  return function paint(r) {
    if (!r.shown) throw new Error(`${r.key} ${r.state}: not drawn - ${r.why}`);
    const pad = 10;
    const img = make(Math.ceil(r.w * PX) + 2 * pad, Math.ceil(r.h * PX) + 2 * pad, BACK);
    const box = (q) => [pad + q.x * PX, pad + q.y * PX, q.w * PX, q.h * PX];
    if (r.back) {
      if (r.back.path) draw(img, tex(r.back.path), whole(tex(r.back.path)), box(r.back), { vertex: r.back.color });
      else if (r.back.colorTexture) rect(img, box(r.back), r.back.colorTexture.slice(0, 3).map((v) => v * 255), r.back.colorTexture[3]);
    }
    if (r.bar) {
      const t = tex(r.bar.path);
      const share = r.bar.max > 0 ? Math.max(0, Math.min(1, r.bar.value / r.bar.max)) : 0;
      if (share > 0) draw(img, t, whole(t), box(r.bar), { vertex: r.bar.color, share });
    }
    if (r.art) { const t = tex(r.art.path); draw(img, t, coordsOf(t, r.art.coords), [pad, pad, r.w * PX, r.h * PX]); }
    for (const p of r.pips || []) {
      const d = [pad + (p.x - p.w / 2) * PX, pad + (p.y - p.h / 2) * PX, p.w * PX, p.h * PX];
      if (p.empty) draw(img, tex(p.empty), whole(tex(p.empty)), d, { vertex: p.emptyColor });
      let share;
      if (p.vertical) share = Math.max(0, Math.min(1, p.value)); // a rune: its own 0..1 fill
      else share = (p.max > p.min) ? Math.max(0, Math.min(1, (p.value - p.min) / (p.max - p.min))) : 0;
      if (share > 0) draw(img, tex(p.fill), whole(tex(p.fill)), d, { share, vertical: p.vertical, alpha: p.fillAlpha == null ? 1 : p.fillAlpha });
    }
    if (r.text && r.text.text && r.bar) {
      const b = box(r.bar);
      const g = Math.max(1, Math.round((r.text.size || 11) * PX / 9));
      const w = String(r.text.text).length * 6 * g;
      text(img, r.text.text, Math.round(b[0] + b[2] + r.text.x * PX - w), Math.round(b[1] + b[3] / 2 - 3.5 * g), [255, 255, 255], g, true);
    }
    return img;
  };
}

function atScale(img, k) {
  const W = Math.round(img.w * k); const H = Math.round(img.h * k);
  const out = rs.transform(img, W, H, k, 0, 0, 0, 0);
  for (let i = 0; i < W * H; i++) out.px[i * 4 + 3] = 255;
  return out;
}
function blit(dst, src, x, y) {
  for (let Y = 0; Y < src.h; Y++) for (let X = 0; X < src.w; X++) {
    const tx = x + X; const ty = y + Y;
    if (tx < 0 || ty < 0 || tx >= dst.w || ty >= dst.h) continue;
    src.px.copy(dst.px, (ty * dst.w + tx) * 4, (Y * src.w + X) * 4, (Y * src.w + X) * 4 + 4);
  }
}
function captioned(img, lines, g) {
  const head = (6 + 10 * lines.length) * g;
  const out = make(Math.max(img.w, 8 + Math.max(...lines.map((l) => l.length)) * 6 * g), img.h + head, [18, 20, 24]);
  lines.forEach((l, i) => text(out, l, 4 * g, (3 + 10 * i) * g, i ? [190, 194, 198] : [156, 255, 77], g, false));
  blit(out, img, 0, head);
  return out;
}
function grid(cells, cols, title, notes) {
  const gap = 10;
  const cw = Math.max(...cells.map((c) => c.img.w)); const chs = [];
  for (let i = 0; i < cells.length; i += cols) chs.push(Math.max(...cells.slice(i, i + cols).map((c) => c.img.h + 14)));
  const head = 30 + 12 * notes.length;
  const width = Math.max(cols * (cw + gap) + gap, 20 + Math.max(title.length * 12, ...notes.map((n) => n.length * 6)));
  const out = make(width, head + chs.reduce((a, b) => a + b + gap, 0) + gap, [18, 20, 24]);
  text(out, title, gap, 8, [156, 255, 77], 2, false);
  notes.forEach((l, i) => text(out, l, gap, 30 + 12 * i, [190, 194, 198], 1, false));
  let y = head + gap;
  chs.forEach((ch, row) => {
    for (let c = 0; c < cols; c++) {
      const cell = cells[row * cols + c]; if (!cell) continue;
      const x = gap + c * (cw + gap);
      text(out, cell.label, x, y, [220, 220, 220], 1, false);
      blit(out, cell.img, x, y + 12);
    }
    y += ch + gap;
  });
  return out;
}
const slug = (s) => s.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
const save = (file, img) => fs.writeFileSync(file, png.encode(img.w, img.h, img.px));

function main(outDir) {
  outDir = outDir || path.join(ROOT, 'docs', 'preview', '3a');
  fs.mkdirSync(outDir, { recursive: true });
  const version = /## Version: (\S+)/.exec(fs.readFileSync(path.join(DIST, 'BushidoPrivateCompat.toc'), 'utf8'))[1];
  const list = specs();
  const cases = [];
  for (const s of list) for (const state of ['full', 'empty']) cases.push({ ...s, spec: s.id, state });
  const rows = dump(cases);
  const paint = painter();
  const files = []; const index = [];
  const overview = []; const perClass = new Map();
  const head = `BANZAI UI - ElvUI edition ${version} + 1.6.0-dev part 3a - BANZAI custom at 100 %, slashes and class art, class frames`;
  const source = 'RENDERED FROM THE BUILT BANZAI ART (ITS LUA AND TGA FILES) - NOT A SCREENSHOT - THE NUMBER IN A STAND-IN FONT';
  list.forEach((s, i) => {
    const name = `${String(i + 1).padStart(2, '0')}-${slug(CLASS_NAMES[s.class])}-${slug(s.specName)}`;
    const entry = { class: CLASS_NAMES[s.class], spec: s.specName, key: s.key, files: [] };
    for (const state of ['full', 'empty']) {
      const row = rows.find((r) => r.spec === s.id && r.state === state);
      const comp = paint(row);
      for (const [tag, k, g] of [['1x', GAME / PX, 1], ['2x', 2 * GAME / PX, 2]]) {
        const img = captioned(atScale(comp, k), [`${CLASS_NAMES[s.class]} - ${s.specName} - ${state} - ${tag === '1x' ? 'in-game scale (UI scale 0.71, 2560 x 1440)' : '2 x the in-game scale'}`, head], g);
        const file = path.join(outDir, `${name}-${state}-${tag}.png`);
        save(file, img); files.push(file); entry.files.push(path.basename(file));
        if (tag === '1x') {
          const cell = { label: `${CLASS_NAMES[s.class]} ${s.specName} - ${state}`, img: atScale(comp, k) };
          if (!perClass.has(s.class)) perClass.set(s.class, []);
          perClass.get(s.class).push(cell);
          if (state === 'full') overview.push({ label: `${String(i + 1).padStart(2, '0')} ${CLASS_NAMES[s.class]} ${s.specName}`, img: cell.img });
        }
      }
      entry[state] = { treatment: row.treatment, pips: (row.pips || []).length, art: row.art && path.basename(row.art.path), fill: row.bar && path.basename(row.bar.path), number: row.text && row.text.text, note: row.why };
    }
    index.push(entry);
  });
  for (const [cls, cells] of perClass) {
    const file = path.join(outDir, `class-${slug(CLASS_NAMES[cls])}.png`);
    save(file, grid(cells, 2, `${CLASS_NAMES[cls]} - every specialisation, full and empty - in-game scale`, [head, source]));
    files.push(file);
  }
  const ov = path.join(outDir, 'overview-all-40-specs.png');
  save(ov, grid(overview, 4, 'All 40 specialisations - full - in-game scale (UI scale 0.71, 2560 x 1440)', [head, source]));
  files.push(ov);
  fs.writeFileSync(path.join(outDir, 'index.json'), JSON.stringify({ version, part: '1.6.0-dev part 3a', scale: { '1x': `${GAME.toFixed(4)} screen pixel a BANZAI unit (the BANZAI profile's UI scale 0.71 at 2560 x 1440)`, '2x': 'twice that' },
    specs: index, files: files.map((f) => path.basename(f)) }, null, 1) + '\n');
  return { files, outDir };
}

if (require.main === module) {
  const r = main(process.argv[2] ? path.resolve(process.argv[2]) : null);
  console.log(`previews: ${r.files.length} files in ${path.relative(ROOT, r.outDir)}`);
}
// (1.6.0-dev part 3b: the painting helpers are tools/shotokan-preview.js's too)
module.exports = { main, dump, specs, make, draw, rect, text, atScale, captioned, grid, blit, save, slug, PX, GAME, BACK, CLASS_NAMES };
