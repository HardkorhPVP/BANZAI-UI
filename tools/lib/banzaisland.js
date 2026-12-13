// 1.6.0 (part 3e): BanzaiSland, bundled with BANZAI UI as its own folder (Darren's decisions D-A / D-B of 2026-12-12:
// one maintained source, the BanzaiSland release tree). vendor/BanzaiSland/ is that tree's bundle copy, BYTE FOR BYTE
// (BanzaiSland 1.1.0, release/1.1.0 a470dd2: its dist/bundle/BanzaiSland/), and vendor/banzaisland-bundle-manifest.json
// is the manifest it came with (every file with its size and SHA-256). The build and the package check the folder
// against it before anything is copied or zipped: a file changed, added or missing stops them. .gitattributes keeps
// the vendored files exactly as they are (no line-ending conversion of any kind, whatever core.autocrlf says).
'use strict';

const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const ROOT = path.join(__dirname, '..', '..');
const FOLDER = 'BanzaiSland';
const VENDOR = path.join(ROOT, 'vendor', FOLDER);
const MANIFEST = path.join(ROOT, 'vendor', 'banzaisland-bundle-manifest.json');

const sha256 = (buf) => crypto.createHash('sha256').update(buf).digest('hex');

function listFiles(dir, base = dir) {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) out.push(...listFiles(full, base));
    else out.push(path.relative(base, full).split(path.sep).join('/'));
  }
  return out.sort();
}

function readManifest(file = MANIFEST) {
  const manifest = JSON.parse(fs.readFileSync(file, 'utf8'));
  if (manifest.folder !== FOLDER || !Array.isArray(manifest.files) || !manifest.files.length) throw new Error(`${file} is not a BanzaiSland bundle manifest`);
  return manifest;
}

// The tree hash the manifest states: sha256 of the lines "<file sha256>  <path>\n" in the order of files[].
function treeHash(files) {
  return sha256(Buffer.from(files.map((f) => `${f.sha256}  ${f.path}\n`).join(''), 'utf8'));
}

// Checks a BanzaiSland folder (or a map of its files: { 'Core.lua': Buffer }) against the manifest. Returns
// { ok, problems, files, bytes, version, commit }; never throws for a mismatch (the caller decides).
function verify(folderOrFiles = VENDOR, manifest = readManifest()) {
  const expected = new Map(manifest.files.map((f) => [f.path.replace(new RegExp(`^${FOLDER}/`), ''), f]));
  const read = typeof folderOrFiles === 'string'
    ? { list: () => listFiles(folderOrFiles), get: (rel) => fs.readFileSync(path.join(folderOrFiles, rel)) }
    : { list: () => [...folderOrFiles.keys()].sort(), get: (rel) => folderOrFiles.get(rel) };
  const actual = read.list();
  const problems = [];
  let bytes = 0;
  for (const rel of actual) {
    const want = expected.get(rel);
    if (!want) { problems.push(`extra file: ${rel}`); continue; }
    const buf = read.get(rel);
    bytes += buf.length;
    if (buf.length !== want.bytes || sha256(buf) !== want.sha256) problems.push(`changed: ${rel}`);
  }
  const have = new Set(actual);
  for (const rel of expected.keys()) if (!have.has(rel)) problems.push(`missing: ${rel}`);
  if (manifest.fileCount !== undefined && manifest.fileCount !== manifest.files.length) problems.push(`the manifest lists ${manifest.files.length} files but says ${manifest.fileCount}`);
  if (manifest.treeSha256 && treeHash(manifest.files) !== manifest.treeSha256) problems.push('the manifest\'s tree hash does not match its own file list');
  return { ok: problems.length === 0, problems, files: actual.length, bytes, version: manifest.version, commit: manifest.source && manifest.source.commit };
}

// Throws unless the vendored folder is exactly the manifest's.
function assertVendored() {
  if (!fs.existsSync(VENDOR)) throw new Error('vendor/BanzaiSland is missing (BanzaiSland is bundled with BANZAI UI)');
  const result = verify(VENDOR);
  if (!result.ok) throw new Error(`vendor/BanzaiSland does not match its manifest (BanzaiSland ${result.version}, ${result.commit}):\n  ${result.problems.join('\n  ')}`);
  return result;
}

module.exports = { FOLDER, VENDOR, MANIFEST, readManifest, verify, assertVendored, treeHash, listFiles };
