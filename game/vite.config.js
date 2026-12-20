import { defineConfig } from 'vite';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const charactersRoot = path.resolve(__dirname, '../characters');

const CHAR_DIRS = {
  skyler: '01_skyler',
  luna: '02_luna',
  velvet: '03_velvet',
};

function scanCharacterAssets() {
  const out = {};
  for (const [id, folder] of Object.entries(CHAR_DIRS)) {
    const glbDir = path.join(charactersRoot, folder, 'glb');
    const files = fs.existsSync(glbDir)
      ? fs.readdirSync(glbDir).filter((f) => /\.(glb|gltf|fbx)$/i.test(f) && !f.includes('_backup'))
      : [];
    out[id] = {
      folder,
      baseUrl: `/svl-characters/${folder}/glb/`,
      files,
    };
  }
  return out;
}

// Serve ../characters/<member>/glb/<file> + live JSON manifest so there are zero 404s
// and both .glb & Mixamo .fbx animation sets auto-load cleanly!
function svlCharactersPlugin() {
  return {
    name: 'svl-characters-static',
    configureServer(server) {
      server.middlewares.use('/svl-characters', (req, res) => {
        const rel = decodeURIComponent((req.url || '').split('?')[0]).replace(/^\/+/, '');
        if (rel === 'manifest.json') {
          res.setHeader('Content-Type', 'application/json; charset=utf-8');
          res.setHeader('Cache-Control', 'no-store');
          res.end(JSON.stringify(scanCharacterAssets()));
          return;
        }
        const full = path.resolve(charactersRoot, rel);
        if (!full.startsWith(charactersRoot) || !fs.existsSync(full) || fs.statSync(full).isDirectory()) {
          res.statusCode = 404;
          res.end('Not found');
          return;
        }
        const ext = path.extname(full).toLowerCase();
        const mime = ext === '.glb' ? 'model/gltf-binary'
          : ext === '.gltf' ? 'model/gltf+json'
          : ext === '.png' ? 'image/png'
          : ext === '.jpg' || ext === '.jpeg' ? 'image/jpeg'
          : 'application/octet-stream';
        res.setHeader('Content-Type', mime);
        fs.createReadStream(full).pipe(res);
      });
    },
    generateBundle() {
      const manifest = scanCharacterAssets();
      this.emitFile({
        type: 'asset',
        fileName: 'svl-characters/manifest.json',
        source: JSON.stringify(manifest),
      });
      for (const entry of Object.values(manifest)) {
        for (const f of entry.files) {
          const full = path.join(charactersRoot, entry.folder, 'glb', f);
          if (fs.existsSync(full) && fs.statSync(full).isFile()) {
            this.emitFile({
              type: 'asset',
              fileName: `svl-characters/${entry.folder}/glb/${f}`,
              source: fs.readFileSync(full),
            });
          }
        }
      }
    },
  };
}

export default defineConfig({
  plugins: [svlCharactersPlugin()],
  server: {
    host: '127.0.0.1',
    port: 5173,
    strictPort: false,
  },
});
