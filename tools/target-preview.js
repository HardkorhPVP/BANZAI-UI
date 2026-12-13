#!/usr/bin/env node
// BANZAI UI - ElvUI edition 1.6.0-dev (part 3c): CLOSE-UP PREVIEWS of TARGET VISIBILITY and the BANZAI Weave meter
// rows, rendered as the 3a / 3b previews were (tools/resource-preview.js: its painting helpers):
//   1  the BUILT Banzai Art (dist/BushidoPrivateCompat, its TOC order) runs in the tests' Lua VM (tests/mocks.lua), the
//      BANZAI profile active; for each glow colour and arrow style Target.lua dresses its ring around an enemy plate's
//      health bar (ElvUI's plate: 150 x 12, the profile's nameplate) and the focus' ring, and what it laid out is read
//      back from its own textures (two corners each, colour, file) - nothing is re-implemented;
//   2  the Weave rows' sizes come from the BUILT BushidoPrivateRestore (T.DetailsWeaveRow on the filled window: 224.655
//      x 128 UI units at Details' window scale 0.75), painted with the built BanzaiBar / BanzaiWeaveStrands TGA files,
//      the strands one texel a screen pixel as Theme:BarWeave lays them;
//   3  at the game's scale - the BANZAI profile's UI scale 0.71 at 2560 x 1440 is 4/3 screen pixel a unit (1x) - and
//      twice that (2x).
// Not a screenshot: the client's font is not drawn (a stand-in pixel font marks the names and values), Details' class
// and spec icons are stand-in squares in the class colour, the game's 150 % target size is not applied.
//
//   npm run build && node tools/target-preview.js [outDir]      (default docs/preview/3c)
'use strict';

const fs = require('fs');
const path = require('path');
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require('fengari');
const tga = require('./lib/tga');
const P = require('./resource-preview');

const ROOT = path.join(__dirname, '..');
const DIST = path.join(ROOT, 'dist');
const { make, draw, rect, text, atScale, captioned, grid, blit, save, GAME } = P;
const PX = 4; // composite pixels a UI unit (painted large, resampled to the game's scale)
const BACK = [44, 48, 52];
const BAR = { w: 150, h: 12 }; // the BANZAI profile's enemy nameplate health bar (UI units)

function luaState(addon, flavor) {
  const toc = fs.readFileSync(path.join(DIST, addon, addon + '.toc'), 'utf8').split(/\r?\n/).map((l) => l.trim()).filter((l) => l && !l.startsWith('#'));
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);
  const q = (s) => JSON.stringify(s.replace(/\\/g, '/'));
  return { L, prelude: [`HK_FLAVOR = ${q(flavor || 'retail')}`, 'HK_TEXTURES = {}', `HK_FILES = { ${toc.map((f) => q(path.join(DIST, addon, f))).join(', ')} }`, `dofile(${q(path.join(ROOT, 'tests', 'mocks.lua'))})`] };
}
function run(addon, body) {
  const { L, prelude } = luaState(addon);
  const chunk = [...prelude, JSON_LUA, body, 'return PV_JSON'].join('\n');
  if (lauxlib.luaL_loadstring(L, to_luastring(chunk)) !== lua.LUA_OK) throw new Error('load: ' + to_jsstring(lua.lua_tostring(L, -1)));
  if (lua.lua_pcall(L, 0, 1, 0) !== lua.LUA_OK) throw new Error('run: ' + to_jsstring(lua.lua_tostring(L, -1)));
  return JSON.parse(to_jsstring(lua.lua_tostring(L, -1)));
}
const JSON_LUA = String.raw`
function PV_J(v)
	local t = type(v)
	if t == 'nil' then return 'null' elseif t == 'boolean' then return tostring(v) elseif t == 'number' then return (v ~= v) and 'null' or string.format('%.6g', v)
	elseif t == 'string' then return (string.format('%q', v):gsub('\\\n', '\\n')) end
	if type(v) == 'table' and v.GetObjectType then return '"<frame>"' end
	local n = #v
	local out = {}
	if n > 0 then for i = 1, n do out[i] = PV_J(v[i]) end return '[' .. table.concat(out, ',') .. ']' end
	for k, x in pairs(v) do out[#out + 1] = string.format('%q', tostring(k)) .. ':' .. PV_J(x) end
	return '{' .. table.concat(out, ',') .. '}'
end
`;

// ---------------------------------------------------------------- the rings, by the built Target.lua
const RINGS = String.raw`
local ns = HK_NS
local Theme, Target = ns.Theme, ns.Target
HK_ElvData.current = 'JiberishUI - Bushido Private'
HK_UNITS = { player = 'DRUID', target = 'MAGE', focus = 'PRIEST' }
local function Plate(unit)
	local base = HK_NewFrame('Frame', nil, UIParent)
	local frame = HK_NewFrame('Button', nil, base)
	frame.unit, frame.frameType = unit, 'ENEMY_PLAYER'
	frame.Health = HK_NewFrame('StatusBar', nil, frame)
	frame.Health.w, frame.Health.h = PV_BAR.w, PV_BAR.h
	base.unitFrame = frame
	return base
end
HK_PLATES.target, HK_PLATES.focus = Plate('target'), Plate('focus')
local rings = Target.Build()
-- the BANZAI profile's UI scale at 2560 x 1440: 0.71 x 1440 / 768 screen pixels a unit
rings.target.effectiveScale, rings.focus.effectiveScale = 0.71, 0.71
local function Tex(t, layer)
	if not t or not t.shown then return nil end
	local pts = {}
	for i, p in ipairs(t.points or {}) do pts[i] = { p[1], p[3], p[4], p[5] } end
	return { points = pts, color = t.color, path = t.path, layer = layer }
end
local function Collect(f)
	local out = {}
	local function add(list, layer) for _, t in ipairs(list or {}) do local x = Tex(t, layer) if x then out[#out + 1] = x end end end
	add(f.outline, 1) add(f.edges, 2) add(f.halo, 3) add(f.rowsBack, 4) add(f.rows, 5)
	if f.arrow then local x = Tex(f.arrow, 6) if x then out[#out + 1] = x end end
	return out
end
local rows = {}
for _, c in ipairs(PV_CASES) do
	local db = Theme:DB()
	db.targetFocus, db.targetGlow, db.targetArrow, db.targetArrowStyle = true, c.glow, c.arrow ~= 'OFF', (c.arrow ~= 'OFF') and c.arrow or 'CHEVRON'
	Target.Update()
	local f = rings[c.role]
	rows[#rows + 1] = { glow = c.glow, arrow = c.arrow, role = c.role, shown = f.shown, head = f.head, style = f.arrowStyle, textures = Collect(f) }
end
PV_JSON = PV_J(rows)
`;

// ---------------------------------------------------------------- the Weave rows, by the built Transform.lua
const WEAVE = String.raw`
local T = HK_NS.Transform
local L = T.DETAILS_LAYOUT_FILL
local scale = 0.75
local row = T.DetailsWeaveRow({}, L.height / scale, 1 / scale, T.DETAILS_STYLE.text)
local height, gap = T.MeterRows(L.height / scale, 1 / scale)
PV_JSON = PV_J({ width = L.width, height = L.height, scale = scale, rowHeight = height * scale, gap = gap * scale, rows = T.DETAILS_WEAVE.rows,
	pad = T.DETAILS_WEAVE.pad, font = row.font_size * scale, empty = T.DETAILS_WEAVE_EMPTY, ink = row.fixed_text_color, texture = row.texture, icons = row.icon_file })
`;

// the corners of a texture held by two points of the ring (the ring = the health bar's rectangle)
function resolve(tex, box) {
  const at = (rel, x, y) => {
    const X = { TOPLEFT: box.x, BOTTOMLEFT: box.x, TOPRIGHT: box.x + box.w, BOTTOMRIGHT: box.x + box.w, TOP: box.x + box.w / 2, BOTTOM: box.x + box.w / 2 }[rel];
    const Y = { TOPLEFT: box.y, TOPRIGHT: box.y, TOP: box.y, BOTTOMLEFT: box.y + box.h, BOTTOMRIGHT: box.y + box.h, BOTTOM: box.y + box.h }[rel];
    return [X + x, Y - y];
  };
  const tl = tex.points.find((p) => p[0] === 'TOPLEFT'); const br = tex.points.find((p) => p[0] === 'BOTTOMRIGHT');
  const a = at(tl[1], tl[2], tl[3]); const b = at(br[1], br[2], br[3]);
  return [a[0], a[1], b[0] - a[0], b[1] - a[1]];
}

const texCache = new Map();
function texOf(gamePath) {
  const rel = gamePath.replace(/^Interface\\AddOns\\BushidoPrivateCompat\\/, '').replace(/\\/g, '/') + '.tga';
  if (!texCache.has(rel)) {
    const file = path.join(DIST, 'BushidoPrivateCompat', rel);
    if (!fs.existsSync(file)) throw new Error('the build has no ' + rel);
    texCache.set(rel, tga.read(file));
  }
  return texCache.get(rel);
}

// one ring around a stand-in plate: the health bar (a hostile fill on its dark track) and its name above it
function paintRing(r) {
  if (!r.shown) throw new Error(`${r.role} ${r.glow} ${r.arrow}: not drawn`);
  const W = BAR.w + 60; const H = BAR.h + 90;
  const img = make(W * PX, H * PX, BACK);
  const box = { x: 30, y: H - BAR.h - 14, w: BAR.w, h: BAR.h };
  rect(img, [box.x * PX, box.y * PX, box.w * PX, box.h * PX], [14, 18, 16], 1);
  rect(img, [box.x * PX, box.y * PX, box.w * 0.64 * PX, box.h * PX], [222, 46, 38], 1);
  const g = Math.max(1, Math.round(11 * PX / 9));
  const name = r.role === 'focus' ? 'FOCUS' : 'ENEMY';
  text(img, name, Math.round((box.x + box.w / 2) * PX - name.length * 3 * g), Math.round((box.y - 3 - 11) * PX), [255, 255, 255], g, true);
  for (const t of [...r.textures].sort((a, b) => a.layer - b.layer)) {
    const d = resolve(t, box).map((v) => v * PX);
    const c = t.color || [1, 1, 1, 1];
    if (t.path && t.layer === 6) {
      const tex = texOf(t.path);
      draw(img, tex, [0, 0, tex.w, tex.h], d, { vertex: [c[0], c[1], c[2], c[3] == null ? 1 : c[3]] });
    } else {
      rect(img, d, [c[0] * 255, c[1] * 255, c[2] * 255], c[3] == null ? 1 : c[3]);
    }
  }
  return img;
}

// the strands sheet one texel a screen pixel over a bar (tiled), as Theme:BarWeave lays it
function strands(img, sheet, d) {
  for (let y = 0; y < d[3]; y += sheet.h) {
    for (let x = 0; x < d[2]; x += sheet.w) {
      const w = Math.min(sheet.w, d[2] - x); const h = Math.min(sheet.h, d[3] - y);
      draw(img, sheet, [0, 0, w, h], [d[0] + x, d[1] + y, w, h]);
    }
  }
}

// the BANZAI Weave rows of one window at 1x (screen pixels): fill, empty, strands, icon, rank + name, total (per second)
// (short names and values: the stand-in font is far wider than the client's)
const ACTORS = [
  ['KAITO', [0.53, 0.53, 0.93], 1, '1.2M (41K)'], ['DARREN', [0.96, 0.55, 0.73], 0.86, '1.0M (35K)'], ['SHIRO', [1, 0.96, 0.41], 0.71, '858K (29K)'],
  ['HANA', [0, 0.44, 0.87], 0.58, '702K (24K)'], ['RYU', [0.25, 0.78, 0.92], 0.44, '531K (18K)'], ['PET', null, 0.2, '242K (8K)'],
];
function paintMeter(w, title, scale) {
  const S = scale; // screen pixels a UI unit
  const width = Math.round(w.width * S); const height = Math.round(w.height * S);
  const img = make(width + 16, height + 30, [16, 22, 19]);
  text(img, title, 8, 6, title === 'DAMAGE' ? [255, 77, 66] : [82, 245, 102], Math.max(1, Math.round(S)), true);
  const bar = texOf('Interface\\AddOns\\BushidoPrivateCompat\\media\\BanzaiBar');
  const sheet = texOf('Interface\\AddOns\\BushidoPrivateCompat\\media\\BanzaiWeaveStrands');
  const rowH = w.rowHeight * S; const gap = w.gap * S; const top = 24;
  const neutral = [0.36, 0.47, 0.42];
  const g = Math.max(1, Math.round(w.font * S / 9));
  for (let i = 0; i < w.rows; i++) {
    const a = ACTORS[i];
    const c = a[1] || neutral;
    const y = top + i * (rowH + gap);
    const icon = [8, y, rowH, rowH];
    const d = [8 + rowH, y, width - rowH, rowH];
    rect(img, d, w.empty.map((v) => v * 255), 1); // the row's background: the unit frames' empty tone
    draw(img, bar, [0, 0, bar.w, bar.h], d, { vertex: [c[0], c[1], c[2], 1], share: a[2] });
    strands(img, sheet, d.map(Math.round));
    rect(img, icon, c.map((v) => v * 140), 1); // stand-in for Details' spec / class icon
    rect(img, [icon[0] + 2, icon[1] + 2, icon[2] - 4, icon[3] - 4], c.map((v) => v * 230), 1);
    const ty = Math.round(y + rowH / 2 - 3.5 * g);
    text(img, `${i + 1}. ${a[0]}`, Math.round(d[0] + w.pad * S), ty, [255, 255, 255], g, true);
    const vw = a[3].length * 6 * g;
    text(img, a[3], Math.round(d[0] + d[2] - w.pad * S - vw), ty, [255, 255, 255], g, true);
  }
  return img;
}

function main(outDir) {
  outDir = outDir || path.join(ROOT, 'docs', 'preview', '3c');
  fs.mkdirSync(outDir, { recursive: true });
  const version = /## Version: (\S+)/.exec(fs.readFileSync(path.join(DIST, 'BushidoPrivateCompat', 'BushidoPrivateCompat.toc'), 'utf8'))[1];
  const theme = fs.readFileSync(path.join(DIST, 'BushidoPrivateCompat', 'Theme.lua'), 'utf8');
  const glows = /Theme\.TARGET_GLOW_ORDER = \{([^}]*)\}/.exec(theme)[1].match(/'([A-Z]+)'/g).map((s) => s.replace(/'/g, ''));
  const arrows = /Theme\.TARGET_ARROW_ORDER = \{([^}]*)\}/.exec(theme)[1].match(/'([A-Z]+)'/g).map((s) => s.replace(/'/g, ''));
  const cases = [];
  for (const glow of glows) for (const arrow of arrows) cases.push({ glow, arrow, role: 'target' });
  for (const glow of ['RED', 'CYAN']) cases.push({ glow, arrow: 'CHEVRON', role: 'focus' });
  cases.push({ glow: 'RED', arrow: 'OFF', role: 'target' });
  const q = (s) => JSON.stringify(s);
  const casesLua = 'PV_CASES = {' + cases.map((c) => `{ glow = ${q(c.glow)}, arrow = ${q(c.arrow)}, role = ${q(c.role)} }`).join(',') + '}\nPV_BAR = { w = ' + BAR.w + ', h = ' + BAR.h + ' }';
  const rows = run('BushidoPrivateCompat', casesLua + '\n' + RINGS);
  const weave = run('BushidoPrivateRestore', WEAVE);
  const head = `BANZAI UI - ElvUI edition ${version} + 1.6.0-dev part 3c`;
  const source = 'RENDERED FROM THE BUILT BANZAI ART AND BANZAI (LUA AND TGA FILES) - NOT A SCREENSHOT - STAND-IN FONT';
  const files = [];
  const label = (r) => r.role === 'focus' ? `FOCUS (TARGET GLOW ${r.glow})` : `${r.glow} - ${r.arrow === 'OFF' ? 'ARROW OFF' : r.arrow}`;
  const cells1 = []; const cells2 = [];
  rows.forEach((r) => {
    const comp = paintRing(r);
    cells1.push({ label: label(r), img: atScale(comp, GAME / PX) });
    cells2.push({ label: label(r), img: atScale(comp, 2 * GAME / PX) });
  });
  const notes = [head, source, 'THE RING AROUND THE HEALTH BAR, THE NAME INSIDE ITS TOP, THE GLOW PULSING (SHOWN AT ITS BRIGHTEST), THE ARROW BOBBING', 'THE GAME\'S 150 % TARGET SIZE AND THE 55 % OTHER PLATES ARE NOT APPLIED HERE'];
  const g1 = path.join(outDir, 'target-rings-1x.png'); save(g1, grid(cells1, 3, 'TARGET VISIBILITY - 6 GLOWS X 3 ARROWS, THE FOCUS - IN-GAME SCALE (UI SCALE 0.71, 2560 X 1440)', notes)); files.push(g1);
  const g2 = path.join(outDir, 'target-rings-2x.png'); save(g2, grid(cells2, 3, 'TARGET VISIBILITY - 6 GLOWS X 3 ARROWS, THE FOCUS - 2 X THE IN-GAME SCALE', notes)); files.push(g2);
  for (const [tag, k] of [['1x', GAME], ['2x', 2 * GAME]]) {
    const dmg = paintMeter(weave, 'DAMAGE', k); const heal = paintMeter(weave, 'HEALING', k);
    const both = make(dmg.w + heal.w + 12, Math.max(dmg.h, heal.h), [16, 22, 19]);
    blit(both, dmg, 0, 0); blit(both, heal, dmg.w + 12, 0);
    const lines = [`BANZAI WEAVE METER ROWS - ${tag === '1x' ? 'IN-GAME SCALE' : '2 X THE IN-GAME SCALE'} - ${weave.rows} ROWS A WINDOW (${weave.width} X ${weave.height} UI UNITS)`, head,
      'BANZAI SMOOTH IN THE CLASS COLOUR UNDER THE BANZAI WEAVE STRANDS (THE BAR TEXTURE IN USE), A ROW WITHOUT A CLASS IN THE NEUTRAL TONE', 'STAND-IN SQUARES FOR DETAILS\' SPEC / CLASS ICONS, STAND-IN FONT FOR THE TEXT'];
    const file = path.join(outDir, `weave-meter-${tag}.png`);
    save(file, captioned(both, lines, tag === '1x' ? 1 : 2)); files.push(file);
  }
  fs.writeFileSync(path.join(outDir, 'index.json'), JSON.stringify({ version, part: '1.6.0-dev part 3c', scale: { '1x': `${GAME.toFixed(4)} screen pixel a UI unit (the BANZAI profile's UI scale 0.71 at 2560 x 1440)`, '2x': 'twice that' },
    rings: rows.map((r) => ({ glow: r.glow, arrow: r.arrow, role: r.role, drawnArrow: r.style || null, textures: r.textures.length })),
    weave: { rows: weave.rows, rowHeight: Number(weave.rowHeight.toFixed(3)), gap: Number(weave.gap.toFixed(3)), font: Number(weave.font.toFixed(3)), texture: weave.texture, icons: weave.icons },
    files: files.map((f) => path.basename(f)) }, null, 1) + '\n');
  return { files, outDir };
}

if (require.main === module) {
  const r = main(process.argv[2] ? path.resolve(process.argv[2]) : null);
  console.log(`previews: ${r.files.length} files in ${path.relative(ROOT, r.outDir)}`);
}
module.exports = { main };
