import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const desktopRoot = path.resolve(__dirname, '..');
const gameDist = path.resolve(desktopRoot, '..', 'game', 'dist');
const appDist = path.join(desktopRoot, 'app-dist');
const buildDir = path.join(desktopRoot, 'build');
const requireFromGame = createRequire(path.resolve(desktopRoot, '..', 'game', 'package.json'));

if (!fs.existsSync(path.join(gameDist, 'index.html'))) {
  throw new Error(`Missing built web bundle at ${gameDist}. Run "npm run build" in ../game first.`);
}

// 1. Copy ../game/dist cleanly into desktop/app-dist (excluding .vercel deploy cache)
fs.rmSync(appDist, { recursive: true, force: true });
fs.cpSync(gameDist, appDist, {
  recursive: true,
  filter: (src) => {
    const base = path.basename(src);
    return base !== '.vercel' && base !== '.gitignore';
  },
});
console.log('Copied dist ->', appDist);

// 2. Render SVL Glitch Butterfly PNG + multi-res Windows ICO when missing or forced
fs.mkdirSync(buildDir, { recursive: true });
const iconPngPath = path.join(buildDir, 'icon.png');
const iconIcoPath = path.join(buildDir, 'icon.ico');
if (fs.existsSync(iconPngPath) && fs.existsSync(iconIcoPath) && !process.argv.includes('--regen-icons')) {
  console.log('Using existing icon.png and icon.ico');
  process.exit(0);
}
const sharp = requireFromGame('sharp');

const iconSvg = Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="#07080f"/>
      <stop offset="100%" stop-color="#15102b"/>
    </linearGradient>
    <linearGradient id="wl" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="#00e6a8"/>
      <stop offset="100%" stop-color="#ed70a7"/>
    </linearGradient>
    <linearGradient id="wr" x1="1" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#3b82f6"/>
      <stop offset="100%" stop-color="#a855f7"/>
    </linearGradient>
  </defs>
  <rect width="512" height="512" rx="108" fill="url(#bg)"/>
  <rect x="18" y="18" width="476" height="476" rx="94" fill="none" stroke="#00e6a8" stroke-opacity="0.42" stroke-width="8"/>
  <path d="M242 238 C148 92, 46 112, 62 214 C70 282, 148 296, 224 264 C144 312, 108 378, 170 396 C216 408, 238 332, 242 284" fill="none" stroke="url(#wl)" stroke-width="24" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M270 238 C364 92, 466 112, 450 214 C442 282, 364 296, 288 264 C368 312, 404 378, 342 396 C296 408, 274 332, 270 284" fill="none" stroke="url(#wr)" stroke-width="24" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M256 142 L256 364 M218 258 L294 258" stroke="#f8fafc" stroke-width="18" stroke-linecap="round"/>
  <circle cx="256" cy="204" r="24" fill="#f8fafc"/>
  <text x="256" y="458" text-anchor="middle" font-family="Segoe UI, Arial, sans-serif" font-size="52" font-weight="900" letter-spacing="10" fill="#f8fafc">SVL</text>
</svg>`);

await sharp(iconSvg).png().toFile(path.join(buildDir, 'icon.png'));

const icoSizes = [256, 128, 64, 48, 32, 16];
const pngBuffers = await Promise.all(
  icoSizes.map((sz) => sharp(iconSvg).resize(sz, sz).png().toBuffer())
);

const headerSize = 6 + icoSizes.length * 16;
let offset = headerSize;
const dirEntries = [];
for (let i = 0; i < icoSizes.length; i++) {
  const sz = icoSizes[i];
  const buf = pngBuffers[i];
  const entry = Buffer.alloc(16);
  entry.writeUInt8(sz >= 256 ? 0 : sz, 0);
  entry.writeUInt8(sz >= 256 ? 0 : sz, 1);
  entry.writeUInt8(0, 2);
  entry.writeUInt8(0, 3);
  entry.writeUInt16LE(1, 4);
  entry.writeUInt16LE(32, 6);
  entry.writeUInt32LE(buf.length, 8);
  entry.writeUInt32LE(offset, 12);
  offset += buf.length;
  dirEntries.push(entry);
}

const header = Buffer.alloc(6);
header.writeUInt16LE(0, 0);
header.writeUInt16LE(1, 2);
header.writeUInt16LE(icoSizes.length, 4);

const icoBuffer = Buffer.concat([header, ...dirEntries, ...pngBuffers]);
fs.writeFileSync(path.join(buildDir, 'icon.ico'), icoBuffer);
console.log('Generated icon.png and multi-res icon.ico (' + (icoBuffer.length / 1024).toFixed(1) + ' KB)');
