// Bundles one Edge Function folder into a single minified file for deploying through the
// Supabase connector (no CLI on this machine). Same code as the repository, smaller payload.
//   node scripts/bundle-edge.mjs analise-treino <out.ts>
import { rolldown } from 'rolldown';
import { writeFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const [fn, out] = process.argv.slice(2);
if (!fn || !out) throw new Error('uso: node scripts/bundle-edge.mjs <funcao> <saida>');
const root = fileURLToPath(new URL('..', import.meta.url));
const bundle = await rolldown({
  input: resolve(root, 'supabase/functions', fn, 'index.ts'),
  platform: 'neutral',
  external: [/^npm:/, /^jsr:/, /^https?:/],
  resolve: { extensionAlias: { '.ts': ['.ts'] } },
});
try {
  const { output } = await bundle.generate({ format: 'esm', minify: true });
  await writeFile(out, `// @ts-nocheck\n// Bundle of supabase/functions/${fn} (scripts/bundle-edge.mjs).\n${output[0].code}`);
  console.log(fn, output[0].code.length, 'bytes');
} finally {
  await bundle.close();
}
