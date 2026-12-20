import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { NodeIO } from '@gltf-transform/core';
import { weld, simplify, prune, dedup } from '@gltf-transform/functions';
import { MeshoptSimplifier } from 'meshoptimizer';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const charactersDir = path.resolve(__dirname, '../../characters');

const TARGETS = [
  { folder: '01_skyler', name: 'skyler' },
  { folder: '02_luna', name: 'luna' },
  { folder: '03_velvet', name: 'velvet' },
];

function exportMixamoObj(doc, outDir, charName) {
  fs.mkdirSync(outDir, { recursive: true });
  const root = doc.getRoot();
  const meshes = root.listMeshes();
  if (meshes.length === 0) return;

  // Save baseColor texture image if present
  const mat = root.listMaterials()[0];
  let texFile = null;
  if (mat && mat.getBaseColorTexture()) {
    const tex = mat.getBaseColorTexture();
    const imgBytes = tex.getImage();
    const mime = tex.getMimeType() || 'image/jpeg';
    const ext = mime.includes('png') ? 'png' : 'jpg';
    texFile = `${charName}_albedo.${ext}`;
    fs.writeFileSync(path.join(outDir, texFile), Buffer.from(imgBytes));
  }

  // Write .mtl
  const mtlName = `${charName}.mtl`;
  const mtlLines = [
    `newmtl ${charName}_mat`,
    'Ka 0.2 0.2 0.2',
    'Kd 1.0 1.0 1.0',
    'Ks 0.1 0.1 0.1',
    'Ns 20.0',
    'd 1.0',
  ];
  if (texFile) mtlLines.push(`map_Kd ${texFile}`);
  fs.writeFileSync(path.join(outDir, mtlName), mtlLines.join('\n') + '\n', 'utf8');

  // Gather vertices/UVs/normals/indices from primitive(s), normalize height to 1.70m standing on y=0
  const prim = meshes[0].listPrimitives()[0];
  const posAcc = prim.getAttribute('POSITION');
  const uvAcc = prim.getAttribute('TEXCOORD_0');
  const normAcc = prim.getAttribute('NORMAL');
  const idxAcc = prim.getIndices();

  const vCount = posAcc.getCount();
  let minX = Infinity, minY = Infinity, minZ = Infinity;
  let maxX = -Infinity, maxY = -Infinity, maxZ = -Infinity;
  const tmp = [0, 0, 0];
  for (let i = 0; i < vCount; i++) {
    posAcc.getElement(i, tmp);
    if (tmp[0] < minX) minX = tmp[0];
    if (tmp[1] < minY) minY = tmp[1];
    if (tmp[2] < minZ) minZ = tmp[2];
    if (tmp[0] > maxX) maxX = tmp[0];
    if (tmp[1] > maxY) maxY = tmp[1];
    if (tmp[2] > maxZ) maxZ = tmp[2];
  }
  const height = Math.max(0.001, maxY - minY);
  const scale = 1.70 / height;
  const cx = (minX + maxX) * 0.5;
  const cz = (minZ + maxZ) * 0.5;

  const chunks = [`mtllib ${mtlName}`, `o ${charName}`, `usemtl ${charName}_mat`];
  for (let i = 0; i < vCount; i++) {
    posAcc.getElement(i, tmp);
    const x = ((tmp[0] - cx) * scale).toFixed(5);
    const y = ((tmp[1] - minY) * scale).toFixed(5);
    const z = ((tmp[2] - cz) * scale).toFixed(5);
    chunks.push(`v ${x} ${y} ${z}`);
  }
  const uv = [0, 0];
  if (uvAcc) {
    for (let i = 0; i < uvAcc.getCount(); i++) {
      uvAcc.getElement(i, uv);
      // glTF UV origin is top-left, OBJ UV origin is bottom-left -> flip V!
      chunks.push(`vt ${uv[0].toFixed(5)} ${(1.0 - uv[1]).toFixed(5)}`);
    }
  }
  if (normAcc) {
    for (let i = 0; i < normAcc.getCount(); i++) {
      normAcc.getElement(i, tmp);
      chunks.push(`vn ${tmp[0].toFixed(4)} ${tmp[1].toFixed(4)} ${tmp[2].toFixed(4)}`);
    }
  }

  const hasUV = Boolean(uvAcc);
  const hasN = Boolean(normAcc);
  const fmt = (idx1) => (hasUV && hasN) ? `${idx1}/${idx1}/${idx1}`
    : hasUV ? `${idx1}/${idx1}`
    : hasN ? `${idx1}//${idx1}`
    : `${idx1}`;

  if (idxAcc) {
    const ic = idxAcc.getCount();
    for (let i = 0; i < ic; i += 3) {
      const a = idxAcc.getScalar(i) + 1;
      const b = idxAcc.getScalar(i + 1) + 1;
      const c = idxAcc.getScalar(i + 2) + 1;
      chunks.push(`f ${fmt(a)} ${fmt(b)} ${fmt(c)}`);
    }
  } else {
    for (let i = 1; i <= vCount; i += 3) {
      chunks.push(`f ${fmt(i)} ${fmt(i + 1)} ${fmt(i + 2)}`);
    }
  }

  const objPath = path.join(outDir, `${charName}.obj`);
  fs.writeFileSync(objPath, chunks.join('\n') + '\n', 'utf8');
  console.log(`  Mixamo OBJ written: ${objPath} (${(fs.statSync(objPath).size / 1048576).toFixed(2)} MB)`);
}

async function main() {
  await MeshoptSimplifier.ready;
  const io = new NodeIO();

  for (const t of TARGETS) {
    const glbDir = path.join(charactersDir, t.folder, 'glb');
    const srcBackup = path.join(glbDir, `${t.name}_highpoly_backup.glb`);
    const dstGlb = path.join(glbDir, `${t.name}.glb`);
    if (!fs.existsSync(srcBackup)) {
      console.log(`Skipping ${t.name}: backup not found at ${srcBackup}`);
      continue;
    }

    const beforeMB = fs.statSync(srcBackup).size / 1048576;
    console.log(`\n=== Optimizing ${t.name} (source ${beforeMB.toFixed(2)} MB) ===`);
    const doc = await io.read(srcBackup);

    const primBefore = doc.getRoot().listMeshes()[0]?.listPrimitives()[0];
    const vertsBefore = primBefore?.getAttribute('POSITION')?.getCount() || 0;
    const trisBefore = primBefore?.getIndices() ? primBefore.getIndices().getCount() / 3 : vertsBefore / 3;
    console.log(`  Before: ${vertsBefore} verts, ${Math.round(trisBefore)} tris`);

    // 1. Weld split triangle soup vertices (preserves UV seams cleanly!)
    await doc.transform(
      dedup(),
      weld({ tolerance: 0.00015 }),
      // 2. Simplify 2M-tri sculpt cleanly down to ~36k game-ready triangles while locking UV borders!
      simplify({
        simplifier: MeshoptSimplifier,
        ratio: 0.018,
        error: 0.008,
        lockBorder: true,
      }),
      prune()
    );

    const primAfter = doc.getRoot().listMeshes()[0]?.listPrimitives()[0];
    const vertsAfter = primAfter?.getAttribute('POSITION')?.getCount() || 0;
    const trisAfter = primAfter?.getIndices() ? primAfter.getIndices().getCount() / 3 : vertsAfter / 3;

    await io.write(dstGlb, doc);
    const afterMB = fs.statSync(dstGlb).size / 1048576;
    console.log(`  After:  ${vertsAfter} verts, ${Math.round(trisAfter)} tris | ${beforeMB.toFixed(2)} MB -> ${afterMB.toFixed(2)} MB`);

    // Also export clean Mixamo-ready OBJ + MTL + Albedo texture!
    const mixamoDir = path.join(charactersDir, t.folder, 'mixamo');
    exportMixamoObj(doc, mixamoDir, t.name);
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
