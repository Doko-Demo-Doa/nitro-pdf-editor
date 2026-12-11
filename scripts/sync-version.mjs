import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const version = process.argv[2];
if (!version) {
  console.error('Usage: node scripts/sync-version.mjs <version>');
  process.exit(1);
}

const repoRoot = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '..'
);

const targets = [
  'packages/nitro-ui-pdf-editor/package.json',
  'packages/pdf-editor-core/package.json',
];

for (const relativePath of targets) {
  const fullPath = path.join(repoRoot, relativePath);
  const pkg = JSON.parse(fs.readFileSync(fullPath, 'utf8'));
  pkg.version = version;
  fs.writeFileSync(fullPath, `${JSON.stringify(pkg, null, 2)}\n`);
  console.log(`Updated ${relativePath} -> ${version}`);
}

execFileSync('git', ['add', ...targets], { cwd: repoRoot, stdio: 'inherit' });
