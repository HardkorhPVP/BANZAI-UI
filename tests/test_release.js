// 1.5.0: the release tooling - what may be in a package (tools/release.js scan), which clients a package is for
// (release.json), how they are named to CurseForge (tools/publish.js), and that the public source keeps
// nothing private (the tracked tools carry no user path). Pure node; no network, nothing written.
'use strict';

const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const release = require('../tools/release');
const publish = require('../tools/publish');
const banzaisland = require('../tools/lib/banzaisland');

function run() {
  const results = [];
  const test = (name, fn) => { try { fn(); results.push({ name, ok: true }); } catch (e) { results.push({ name, ok: false, error: String(e && e.message || e) }); } };
  const expect = (cond, msg) => { if (!cond) throw new Error(msg); };
  const expectEq = (a, b, msg) => { if (a !== b) throw new Error(`${msg}: expected [${b}], got [${a}]`); };
  const scanOf = (files) => release.scan(Object.keys(files), (rel) => Buffer.from(files[rel]));
  const whats = (r) => r.hits.map((h) => h.what).join(' | ');

  test('package scan: a clean two-addon package passes', () => {
    const r = scanOf({ 'BushidoPrivateRestore/Restore.lua': 'local VERSION = "1.5.0"\n', 'BushidoPrivateRestore/BushidoPrivateRestore.toc': '## Interface: 120105, 16001\n## Version: 1.5.0\n' });
    expectEq(r.hits.length, 0, 'no hit: ' + whats(r));
  });

  test('package scan: a proof or candidate version in a TOC stops the package', () => {
    expect(/proof \/ candidate version/.test(whats(scanOf({ 'A/A.toc': '## Interface: 16001\n## Version: 1.5.0-dev3\n' }))), 'a -dev version');
    expect(/proof \/ candidate version/.test(whats(scanOf({ 'A/A.toc': '## Version: 1.5.0-RC1\n' }))), 'an RC version');
    expectEq(scanOf({ 'A/A.toc': '## Version: 1.5.0\n' }).hits.length, 0, 'a release version passes');
  });

  test('package scan: the proof label may stand only on the line that derives the channel', () => {
    const line = "local CHANNEL = string.find(VERSION, '-dev', 1, true) and 'PRIVATE PROOF' or 'release'\n";
    const ok = scanOf({ 'BushidoPrivateRestore/Restore.lua': line });
    expectEq(ok.hits.length, 0, 'the channel line: ' + whats(ok));
    expectEq(ok.allowed.length, 1, 'and it is recorded as an allowance');
    expect(/private proof label/.test(whats(scanOf({ 'BushidoPrivateRestore/Options.lua': "name = 'PRIVATE PROOF build'\n" }))), 'anywhere else in code');
    expect(/private proof label/.test(whats(scanOf({ 'BushidoPrivateRestore/docs/README.md': 'PRIVATE PROOF\n' }))), 'in the documentation');
    // every occurrence is judged, not only the first
    expect(/private proof label/.test(whats(scanOf({ 'BushidoPrivateRestore/Restore.lua': line + "Print('PRIVATE PROOF')\n" }))), 'a second occurrence in the same file');
  });

  test('1.6.0 (part 3e) package scan: the vendored BanzaiSland notices are allowed on their exact paths only', () => {
    const notice = 'usually C:\\WINDOWS\\Fonts\ncontact: someone@example.com\n';
    const bsl = scanOf({ 'BanzaiSland/Media/Banzai/Fonts/OFL.txt': notice, 'BanzaiSland/CHANGELOG.md': '- Discord: https://discord.gg/edwwzTbWBd\n',
      'BanzaiSland/Media/Banzai/Identity/class-provenance.json': '{ "about": "Public provenance" }\n' });
    expectEq(bsl.hits.length, 0, 'the bundle notices: ' + whats(bsl));
    expectEq(bsl.allowed.length, 4, 'and each is recorded as an allowance');
    // the same content anywhere else is still refused
    for (const file of ['BanzaiSland/Fonts/OFL.txt', 'BanzaiSland/Media/Banzai/Fonts/x.lua', 'Other/Media/Banzai/Fonts/OFL.txt', 'BushidoPrivateCompat/Fonts/OFL.txt']) {
      expect(scanOf({ [file]: notice }).hits.length === 2, file + ' keeps both hits');
    }
    expect(/private Discord/.test(whats(scanOf({ 'BanzaiSland/README.md': 'https://discord.gg/edwwzTbWBd\n' }))), 'the invite elsewhere in BanzaiSland');
    expect(/private Discord/.test(whats(scanOf({ 'BanzaiSland/CHANGELOG.md': 'https://discord.gg/sv2WNwk2WZ\n' }))), 'an expired invite in its changelog');
    for (const file of ['BanzaiSland/class-provenance.json', 'BanzaiSland/Media/Banzai/Identity/sources-provenance.json', 'BushidoPrivateCompat/media/BanzaiIdentity/class-provenance.json']) {
      expect(/identity source manifest/.test(whats(scanOf({ [file]: '{}\n' }))), file + ' is refused');
    }
  });

  test('package scan: development and private material never ships', () => {
    for (const [file, what] of [['BushidoPrivateRestore/docs/FOREVER-PROOF-3.md', 'proof document'], ['BushidoPrivateCompat/build/mutation-dev3.txt', 'private folder'],
      ['tests/test_compat.lua', 'private folder'], ['BushidoPrivateCompat/WTF/Config.wtf', 'private folder'], ['BushidoPrivateCompat/media/fonts/WantCoffee.ttf', 'not shipped'],
      ['BushidoPrivateCompat/LiveHud.lua', 'Live HUD'], ['BushidoPrivateCompat/notes.bak', 'scratch'], ['BushidoPrivateCompat/SavedVariables/x.lua', 'private folder']]) {
      const r = scanOf({ [file]: 'x\n' });
      expect(r.hits.length > 0 && new RegExp(what, 'i').test(whats(r)), file + ' is refused: ' + whats(r));
    }
    expect(/backup path/.test(whats(scanOf({ 'A/a.lua': '-- forever-dev3-' + '20261111-200311\n' }))), 'a Forever backup snapshot name');
    expect(/backup path/.test(whats(scanOf({ 'A/a.lua': '-- BANZAI-UI-Forever-Backups\n' }))), 'the Forever backup folder');
    expect(/absolute Windows path/.test(whats(scanOf({ 'A/a.lua': 'local p = "D:\\\\Games\\\\x"\n'.replace(/\\\\/g, '\\') }))), 'a drive path');
    expect(/token/.test(whats(scanOf({ 'A/a.lua': 'key = "ghp_' + 'a'.repeat(30) + '"\n' }))), 'a token');
  });

  test('package scan: only the public community invite may stand in the documentation', () => {
    const invite = '- **Discord** - `https://discord.gg/edwwzTbWBd` - questions\n';
    expectEq(scanOf({ 'BushidoPrivateRestore/docs/SUPPORT.md': invite }).hits.length, 0, 'the public invite in the docs');
    expectEq(scanOf({ 'BushidoPrivateRestore/docs/SUPPORT.md': '- **Discord** - `https://discord.gg/Z2pBTcwMnF` - questions\n' }).hits.length, 0, 'the second permanent invite in the docs');
    expect(/Discord/.test(whats(scanOf({ 'BushidoPrivateRestore/Restore.lua': invite }))), 'not in code');
    expect(/Discord/.test(whats(scanOf({ 'BushidoPrivateRestore/docs/SUPPORT.md': 'https://discord.gg/someOtherInvite\n' }))), 'not another invite');
    expect(/Discord/.test(whats(scanOf({ 'BushidoPrivateRestore/docs/SUPPORT.md': '- **Discord** - `https://discord.gg/sv2WNwk2WZ` - questions\n' }))), 'not the expired invite');
    expect(/Discord/.test(whats(scanOf({ 'BushidoPrivateRestore/docs/SUPPORT.md': 'https://discord.com/api/' + 'webhooks/1/abc\n' }))), 'never a webhook');
  });

  test('clients: the interface numbers name Retail and WoW Forever, and their patch strings', () => {
    expectEq(release.FLAVOR(120105), 'mainline', 'Retail');
    expectEq(release.FLAVOR(16001), 'forever', 'WoW Forever');
    expectEq(release.FLAVOR(16999), 'forever', 'any 16xxx');
    expectEq(release.FLAVOR(17000), 'mainline', 'not above it');
    expectEq(release.FLAVOR(11508), 'mainline', 'nor below it');
    expectEq(publish.patchOf(120105), '12.1.5', 'Retail patch');
    expectEq(publish.patchOf(16001), '1.60.1', 'Forever patch');
    expectEq(publish.CURSE_TYPE.mainline + '/' + publish.CURSE_TYPE.forever, '517/88568', 'CurseForge game-version types');
    // 1.6.0-dev (part 3d): two Retail interfaces - both kept (each a CurseForge game version), the live one first
    expectEq(JSON.stringify(release.CLIENTS([16001, 120105, 120107])), JSON.stringify([{ flavor: 'mainline', interface: 120107 }, { flavor: 'mainline', interface: 120105 }, { flavor: 'forever', interface: 16001 }]), 'Retail first, its newest interface first');
    expectEq(publish.patchOf(120107), '12.1.7', 'the live Retail patch');
  });

  test('the two TOCs: one release version, both clients, the project IDs, no game-type restriction', () => {
    const tocs = ['BushidoPrivateCompat', 'BushidoPrivateRestore'].map((a) => fs.readFileSync(path.join(ROOT, 'addons', a, a + '.toc'), 'utf8'));
    const field = (toc, name) => ((toc.match(new RegExp('^## ' + name + ':\\s*(.+)$', 'm')) || [])[1] || '').trim();
    expectEq(field(tocs[0], 'Version'), field(tocs[1], 'Version'), 'one version');
    expect(/^\d+\.\d+\.\d+(-dev\d+)?$/.test(field(tocs[0], 'Version')), 'a version label');
    for (const toc of tocs) {
      expectEq(field(toc, 'Interface'), '120107, 120105, 16001', 'Retail 12.1.7 (live) and 12.1.5, and WoW Forever, in one TOC (1.6.0-dev part 3d)');
      expectEq(field(toc, 'X-Curse-Project-ID'), '1793334', 'CurseForge project');
      expect(!/AllowLoadGameType|ExcludeLoadGameType/.test(toc), 'no game-type restriction');
    }
    expectEq(field(tocs[0], 'Dependencies') + ' | ' + field(tocs[1], 'Dependencies'), 'ElvUI, JiberishMedia | ElvUI', 'required addons as in 1.4.0');
    for (const optional of ['Details', 'Baganator', 'ZygorGuidesViewerForever']) expect(!new RegExp('Dependencies:.*' + optional).test(tocs[0].split('\n').filter((l) => /^## Dependencies/.test(l)).join('')), optional + ' is not required');
  });

  test('public source: no tracked tool, test or addon file carries a user folder path or a game account folder', () => {
    const walk = (dir, out = []) => { for (const e of fs.readdirSync(dir, { withFileTypes: true })) { const f = path.join(dir, e.name); if (e.isDirectory()) walk(f, out); else out.push(f); } return out; };
    const bad = [];
    for (const dir of ['tools', 'tests', 'addons', 'shared', '.github']) {
      for (const file of walk(path.join(ROOT, dir)).filter((f) => /\.(js|lua|toc|yml|ps1)$/.test(f))) {
        const text = fs.readFileSync(file, 'utf8');
        if (/[A-Za-z]:\\\\Users\\\\[A-Za-z]|Account[\\/]+\d{6,}#\d|'\d{9,}#\d'/.test(text)) bad.push(path.relative(ROOT, file));
      }
    }
    expectEq(bad.join(', '), '', 'files with a private path');
    const source = fs.readFileSync(path.join(ROOT, 'tools', 'lib', 'bushido-source.js'), 'utf8');
    expect(/require\('\.\/local'\)\.REFERENCES/.test(source), 'the build reads its references from the configurable place');
    const workflow = fs.readFileSync(path.join(ROOT, '.github', 'workflows', 'release.yml'), 'utf8');
    expect(/node tools\/fetch-references\.js/.test(workflow) && /node tools\/release\.js/.test(workflow), 'the workflow fetches the public references and builds the package itself');
    expect(/the built package is not the reviewed package/.test(workflow), 'and refuses a package that is not the reviewed one');
    expect(/a different package - nothing is replaced/.test(workflow), 'and never replaces a published release');
    expect(!/CF_API_KEY: [^$]/.test(workflow), 'the secret only by reference');
    // 1.5.1: GitHub and CurseForge only. Wago is not a release channel, and no Wago credential is asked for.
    expect(!/wago/i.test(workflow.replace(/^\s*#.*$/gm, '')), 'the workflow has no Wago step and needs no Wago secret');
    expect(!/wago\.io|WAGO_API_TOKEN/i.test(fs.readFileSync(path.join(ROOT, 'tools', 'publish.js'), 'utf8')), 'the publisher uploads nothing to Wago');
    expect(workflow.indexOf('gh release create') > 0 && workflow.indexOf('gh release create') < workflow.indexOf('node tools/publish.js curseforge'), 'the GitHub Release is made before CurseForge is tried');
    const steps = workflow.replace(/\r\n/g, '\n').split(/\n      - /);
    const releaseStep = steps.findIndex((s) => s.includes('gh release create'));
    for (const step of steps.slice(0, releaseStep)) expect(!/secrets\.CF_API_KEY/.test(step) || /continue-on-error: true/.test(step), 'no step before the GitHub Release can fail on CurseForge');
  });

  // 1.6.0 (part 3e): BanzaiSland, bundled as its own folder - byte for byte the BanzaiSland release tree's bundle copy
  test('BanzaiSland bundle: vendor/BanzaiSland is exactly its manifest (BanzaiSland 1.1.0, a470dd2: every file\'s size and SHA-256, nothing more, nothing less)', () => {
    const manifest = banzaisland.readManifest();
    expectEq(manifest.version + ' ' + manifest.source.commit.slice(0, 7) + ' ' + manifest.folder, '1.1.0 a470dd2 BanzaiSland', 'the release tree\'s 1.1.0 bundle');
    expectEq(banzaisland.treeHash(manifest.files), manifest.treeSha256, 'the manifest\'s own tree hash');
    const result = banzaisland.verify();
    expectEq(result.problems.join('; '), '', 'no difference');
    expectEq(result.files, manifest.files.length, 'every file');
    expectEq(result.files, 169, '169 files');
    // the vendored files keep their bytes in git: no line-ending conversion for that folder (core.autocrlf, text=auto)
    const attributes = fs.readFileSync(path.join(ROOT, '.gitattributes'), 'utf8');
    expect(/^vendor\/BanzaiSland\/\*\* -text -eol$/m.test(attributes), 'stored and checked out exactly as it is');
    // the build and the package check it: the builder copies it, the packager zips it as its own folder
    expect(/banzaisland\.assertVendored\(\)/.test(fs.readFileSync(path.join(ROOT, 'tools', 'build.js'), 'utf8')), 'the build checks before it copies');
    expectEq(release.BUNDLED.join(','), 'BanzaiSland', 'the package bundles BanzaiSland');
    expectEq(release.ADDONS.join(','), 'BushidoPrivateCompat,BushidoPrivateRestore', 'next to the two BANZAI addons (whose version and interfaces are checked)');
  });

  test('BanzaiSland bundle: a changed, added or missing file is refused', () => {
    const manifest = banzaisland.readManifest();
    const files = new Map(manifest.files.map((m) => [m.path.replace(/^BanzaiSland\//, ''), fs.readFileSync(path.join(banzaisland.VENDOR, m.path.replace(/^BanzaiSland\//, '')))]));
    expect(banzaisland.verify(files, manifest).ok, 'the vendored files as a map: accepted');
    const first = manifest.files[0].path.replace(/^BanzaiSland\//, '');
    const changed = new Map(files); changed.set(first, Buffer.concat([files.get(first), Buffer.from(' ')]));
    expect(/changed: /.test(banzaisland.verify(changed, manifest).problems.join(';')), 'a changed file');
    // a checkout that turned LF into CRLF (core.autocrlf on Windows, without the -text rule) must be refused
    const crlf = new Map(files); const lua = [...files.keys()].find((k) => /\.lua$/.test(k) && files.get(k).includes('\n') && !files.get(k).includes('\r\n'));
    crlf.set(lua, Buffer.from(files.get(lua).toString('latin1').replace(/\n/g, '\r\n'), 'latin1'));
    expect(/changed: /.test(banzaisland.verify(crlf, manifest).problems.join(';')), 'a line-ending conversion is a change');
    const extra = new Map(files); extra.set('Extra.lua', Buffer.from('x'));
    expect(/extra file: Extra\.lua/.test(banzaisland.verify(extra, manifest).problems.join(';')), 'an added file');
    const missing = new Map(files); missing.delete(first);
    expect(/missing: /.test(banzaisland.verify(missing, manifest).problems.join(';')), 'a missing file');
  });

  test('BanzaiSland bundle: its TOCs name the same clients as BANZAI\'s, and the BANZAI TOCs load it first when present (OptionalDeps)', () => {
    const toc = fs.readFileSync(path.join(banzaisland.VENDOR, 'BanzaiSland_Mainline.toc'), 'utf8');
    expectEq(((toc.match(/^## Interface:\s*(.+)$/m) || [])[1] || '').trim(), '120107, 120105, 16001', 'Retail 12.1.7, 12.1.5 and WoW Forever');
    expectEq(((toc.match(/^## Version:\s*(.+)$/m) || [])[1] || '').trim(), '1.1.0', 'BanzaiSland 1.1.0');
    for (const a of ['BushidoPrivateCompat', 'BushidoPrivateRestore']) {
      const own = fs.readFileSync(path.join(ROOT, 'addons', a, a + '.toc'), 'utf8');
      expect(/^## OptionalDeps:.*\bBanzaiSland\b/m.test(own), a + ': BanzaiSland loads first when it is there');
      expect(!/^## Dependencies:.*BanzaiSland/m.test(own), a + ': never required');
    }
  });

  test('package: a built release has three folders - BanzaiSland, BushidoPrivateCompat, BushidoPrivateRestore - and the dual-client TOC', () => {
    const version = (fs.readFileSync(path.join(ROOT, 'addons', 'BushidoPrivateRestore', 'BushidoPrivateRestore.toc'), 'utf8').match(/## Version: (\S+)/) || [])[1];
    const audit = path.join(ROOT, 'release', 'release-audit-' + version + '.json');
    if (!fs.existsSync(audit)) return; // (no package built yet in this checkout: tools/release.js writes it)
    const record = JSON.parse(fs.readFileSync(audit, 'utf8'));
    expectEq(record.folders.join(','), 'BanzaiSland,BushidoPrivateCompat,BushidoPrivateRestore', 'three folders');
    expectEq(record.bundled[0].name + ' ' + record.bundled[0].version + ' ' + record.bundled[0].files, 'BanzaiSland 1.1.0 169', 'BanzaiSland 1.1.0, all 169 files');
    expectEq(record.clients.map((c) => c.flavor + ':' + c.interface).join(','), 'mainline:120107,mainline:120105,forever:16001', 'one download for Retail and WoW Forever');
    expectEq(record.scan.clean, true, 'the public-content scan passed');
  });

  const failed = results.filter((r) => !r.ok);
  return { passed: results.length - failed.length, failed: failed.length, output: failed.map((r) => `FAIL ${r.name}\n${r.error}`).join('\n') };
}

module.exports = { run };
