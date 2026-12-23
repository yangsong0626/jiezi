#!/usr/bin/env node
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.dirname(fileURLToPath(import.meta.url));

const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
const scripts = [...html.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/gi)]
  .map((m) => m[1])
  .filter((s) => s.trim().length > 0);
assert.ok(scripts.length >= 1, 'index.html must contain inline script');
for (const s of scripts) new Function(s);

const mainScript = scripts.join('\n');
assert.ok(/function\s+buildFullPool\s*\(/.test(mainScript), 'buildFullPool must exist');
assert.ok(/function\s+pickWeighted\s*\(/.test(mainScript), 'pickWeighted must exist');
assert.ok(html.includes('-webkit-touch-callout:none') && html.includes('blockLoupe'), 'iOS loupe prevention must be present');

execFileSync(process.execPath, ['--check', path.join(root, 'hant-data.js')], { stdio: 'pipe' });

const sw = fs.readFileSync(path.join(root, 'sw.js'), 'utf8');
const coreMatch = sw.match(/const CORE = \[([\s\S]*?)\];/);
assert.ok(coreMatch, 'sw.js must define CORE');
const corePaths = [...coreMatch[1].matchAll(/"([^"]+)"/g)].map((m) => m[1]);
for (const rel of corePaths) {
  if (rel === './') continue;
  assert.ok(fs.existsSync(path.join(root, rel)), `Missing SW asset: ${rel}`);
}

const manifest = JSON.parse(fs.readFileSync(path.join(root, 'manifest.webmanifest'), 'utf8'));
for (const ic of manifest.icons || []) {
  assert.ok(fs.existsSync(path.join(root, ic.src)), `Missing manifest icon: ${ic.src}`);
}

console.log(`PASS jiezi (${scripts.length} inline scripts, hant-data.js, ${corePaths.length} SW assets)`);
