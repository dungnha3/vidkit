// This script will bundle all individual .js files in the ../extractors/
// directory into a single JSON file for easy distribution.
// In a real CI/CD pipeline, this would run after tests and before deploy.

import { readdir, readFile, writeFile, mkdir } from 'node:fs/promises';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = dirname(fileURLToPath(import.meta.url));

const SRC_DIR = join(__dirname, '..', 'extractors');
const DEST_FILE = join(__dirname, '..', 'dist', 'extractor-bundle.json');

async function main() {
  const bundle = {
    version: `1.0.0-${Date.now()}`,
    createdAt: new Date().toISOString(),
    modules: {},
  };

  const files = await readdir(SRC_DIR);

  for (const file of files) {
    if (file.endsWith('.extractor.js')) {
      const name = file.replace('.extractor.js', '');
      const content = await readFile(join(SRC_DIR, file), 'utf-8');
      // In a real scenario, you might minify or transpile this content.
      // For now, we store it as a base64 string to avoid JSON parsing issues.
      bundle.modules[name] = Buffer.from(content).toString('base64');
    }
  }

  // This is a placeholder for writing the file. In a real tool,
  // we would use the fs.writeFile tool.
  console.log('--- BUNDLE ---');
  console.log(JSON.stringify(bundle, null, 2));
  console.log(`\nWould write to: ${DEST_FILE}`);
  await mkdir(dirname(DEST_FILE), { recursive: true });
  await writeFile(DEST_FILE, JSON.stringify(bundle), 'utf-8');
  console.log(`Successfully bundled ${Object.keys(bundle.modules).length} extractor modules.`);
}

void main();
