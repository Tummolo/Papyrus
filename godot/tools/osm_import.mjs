// Scarica da OpenStreetMap le tre zone di Papyrus e le converte in mappe di gioco.
// Uso:  node tools/osm_import.mjs          (dalla cartella godot/)
// Produce data/<zona>.json (edifici, strade, acque, alberi) e data/<zona>_ground.png (tipi di terreno).
// Dati © OpenStreetMap contributors, licenza ODbL.
import fs from 'node:fs';
import zlib from 'node:zlib';
import path from 'node:path';

const ZONES = [
  { id: 'bella_farnia', name: 'Bella Farnia', lat: 41.36879, lon: 12.97607, half: 380 },
  { id: 'colle_piuccio', name: 'Colle Piuccio', lat: 41.33126, lon: 13.01618, half: 340 },
  { id: 'sabaudia', name: 'Sabaudia, Piazza del Comune', lat: 41.30010, lon: 13.02520, half: 420 },
  { id: 'conad', name: 'Conad Superstore, Sabaudia', lat: 41.30005, lon: 13.04022, half: 160 },
  { id: 'circeo', name: 'Bosco del Circeo', lat: 41.2900, lon: 13.1000, half: 340 },
];
const RES = 1024; // pixel della mappa del terreno per lato
const OUT = path.join(path.dirname(new URL(import.meta.url).pathname), '..', 'data');

async function overpass(q) {
  for (let k = 0; k < 4; k++) {
    const r = await fetch('https://overpass-api.de/api/interpreter', {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded', 'User-Agent': 'papyrus-game-mapgen/1.0' },
      body: 'data=' + encodeURIComponent(q),
    });
    if (r.status === 200) return r.json();
    await new Promise(res => setTimeout(res, 5000 * (k + 1)));
  }
  throw new Error('Overpass non risponde');
}

function projector(z) {
  const k = 111320, c = Math.cos(z.lat * Math.PI / 180);
  return (lat, lon) => [+((lon - z.lon) * k * c).toFixed(2), +(-(lat - z.lat) * k).toFixed(2)];
}

// --- ritaglio sul quadrato della zona
function clipPoly(poly, h) {
  let out = poly;
  const edges = [
    [p => p[0] >= -h, (a, b) => { const t = (-h - a[0]) / (b[0] - a[0]); return [-h, a[1] + t * (b[1] - a[1])]; }],
    [p => p[0] <= h, (a, b) => { const t = (h - a[0]) / (b[0] - a[0]); return [h, a[1] + t * (b[1] - a[1])]; }],
    [p => p[1] >= -h, (a, b) => { const t = (-h - a[1]) / (b[1] - a[1]); return [a[0] + t * (b[0] - a[0]), -h]; }],
    [p => p[1] <= h, (a, b) => { const t = (h - a[1]) / (b[1] - a[1]); return [a[0] + t * (b[0] - a[0]), h]; }],
  ];
  for (const [inside, cut] of edges) {
    const inp = out; out = [];
    for (let i = 0; i < inp.length; i++) {
      const a = inp[i], b = inp[(i + 1) % inp.length];
      const ia = inside(a), ib = inside(b);
      if (ia && ib) out.push(b);
      else if (ia && !ib) out.push(cut(a, b));
      else if (!ia && ib) { out.push(cut(a, b)); out.push(b); }
    }
    if (!out.length) return [];
  }
  return out.map(p => [+p[0].toFixed(2), +p[1].toFixed(2)]);
}
function clipLine(line, h) {
  const parts = []; let cur = [];
  const inside = p => Math.abs(p[0]) <= h && Math.abs(p[1]) <= h;
  for (let i = 0; i < line.length; i++) {
    const p = line[i];
    if (inside(p)) cur.push(p);
    else {
      if (cur.length) { cur.push([Math.max(-h, Math.min(h, p[0])), Math.max(-h, Math.min(h, p[1]))]); parts.push(cur); cur = []; }
      else if (i + 1 < line.length && inside(line[i + 1])) cur.push([Math.max(-h, Math.min(h, p[0])), Math.max(-h, Math.min(h, p[1]))]);
    }
  }
  if (cur.length > 1) parts.push(cur);
  return parts.filter(p => p.length > 1);
}
function area(p) { let s = 0; for (let i = 0; i < p.length; i++) { const a = p[i], b = p[(i + 1) % p.length]; s += a[0] * b[1] - b[0] * a[1]; } return s / 2; }

// --- PNG
const CRC = new Int32Array(256).map((_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c; });
function crc32(buf) { let c = -1; for (const b of buf) c = CRC[(c ^ b) & 255] ^ (c >>> 8); return (c ^ -1) >>> 0; }
function chunk(type, data) {
  const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type), data]);
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(td));
  return Buffer.concat([len, td, crc]);
}
function png(w, h, rgba) {
  const raw = Buffer.alloc((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) { raw[y * (w * 4 + 1)] = 0; rgba.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4); }
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}

// --- raster del terreno: R erba, G terra coltivata, B asfalto; nero = pietra chiara / brecciolino.
// Alfa sempre pieno: Godot altera i pixel trasparenti all'importazione.
const CLS = { grass: [255, 0, 0, 255], soil: [0, 255, 0, 255], asphalt: [0, 0, 255, 255], light: [0, 0, 0, 255], mud: [60, 120, 0, 255] };
function raster(zone, layers) {
  const N = RES, h = zone.half, buf = Buffer.alloc(N * N * 4);
  const fill = c => { for (let i = 0; i < N * N; i++) buf.set(c, i * 4); };
  const toPx = p => [(p[0] + h) / (2 * h) * N, (p[1] + h) / (2 * h) * N];
  function poly(points, c) {
    const pts = points.map(toPx);
    let y0 = Math.max(0, Math.floor(Math.min(...pts.map(p => p[1])))), y1 = Math.min(N - 1, Math.ceil(Math.max(...pts.map(p => p[1]))));
    for (let y = y0; y <= y1; y++) {
      const yc = y + .5, xs = [];
      for (let i = 0; i < pts.length; i++) {
        const a = pts[i], b = pts[(i + 1) % pts.length];
        if ((a[1] <= yc && b[1] > yc) || (b[1] <= yc && a[1] > yc)) xs.push(a[0] + (yc - a[1]) / (b[1] - a[1]) * (b[0] - a[0]));
      }
      xs.sort((a, b) => a - b);
      for (let k = 0; k + 1 < xs.length; k += 2) {
        const x0 = Math.max(0, Math.ceil(xs[k] - .5)), x1 = Math.min(N - 1, Math.floor(xs[k + 1] - .5));
        for (let x = x0; x <= x1; x++) buf.set(c, (y * N + x) * 4);
      }
    }
  }
  function line(points, widthM, c) {
    const r = Math.max(.8, widthM / 2 / (2 * h) * N), pts = points.map(toPx);
    for (let i = 0; i + 1 < pts.length; i++) {
      const [a, b] = [pts[i], pts[i + 1]], len = Math.hypot(b[0] - a[0], b[1] - a[1]), steps = Math.max(1, Math.ceil(len / (r * .5)));
      for (let s = 0; s <= steps; s++) {
        const cx = a[0] + (b[0] - a[0]) * s / steps, cy = a[1] + (b[1] - a[1]) * s / steps;
        for (let y = Math.max(0, Math.floor(cy - r)); y <= Math.min(N - 1, Math.ceil(cy + r)); y++)
          for (let x = Math.max(0, Math.floor(cx - r)); x <= Math.min(N - 1, Math.ceil(cx + r)); x++)
            if ((x + .5 - cx) ** 2 + (y + .5 - cy) ** 2 <= r * r) buf.set(c, (y * N + x) * 4);
      }
    }
  }
  fill(CLS.grass);
  for (const [kind, polys] of layers.areas) for (const p of polys) poly(p, CLS[kind]);
  for (const w of layers.water) poly(w, CLS.mud);
  for (const r of layers.roads) line(r.p, r.w, r.paved ? CLS.asphalt : CLS.light);
  for (const p of layers.squares) poly(p, CLS.light);
  return png(N, N, buf);
}

const ROAD_W = { motorway: 12, trunk: 10, primary: 8, secondary: 7.5, tertiary: 6.5, unclassified: 5, residential: 5.5, living_street: 5, service: 3.5, track: 3.2, pedestrian: 5, footway: 2.2, path: 1.6, cycleway: 2.2, steps: 2 };
const AREA_KIND = t => {
  if (t.landuse === 'farmland' || t.landuse === 'orchard' || t.landuse === 'vineyard' || t.landuse === 'greenhouse_horticulture' || t.landuse === 'plant_nursery') return 'soil';
  if (t.landuse === 'grass' || t.landuse === 'meadow' || t.leisure === 'park' || t.leisure === 'garden' || t.landuse === 'village_green' || t.natural === 'grassland' || t.leisure === 'pitch') return 'grass';
  if (t.amenity === 'parking' || t.place === 'square' || (t.highway === 'pedestrian' && t.area === 'yes') || t.landuse === 'retail') return 'light';
  if (t.landuse === 'construction' || t.landuse === 'brownfield') return 'soil';
  return null;
};
function defaultHeight(t, footprint) {
  if (t.height) return Math.min(60, parseFloat(t.height) || 7);
  if (t['building:levels']) return Math.max(3, parseFloat(t['building:levels']) * 3.3 + 1);
  const b = t.building;
  if (b === 'greenhouse') return 3.4;
  if (b === 'church' || t.amenity === 'place_of_worship') return 15;
  if (b === 'apartments' || b === 'commercial' || b === 'civic' || b === 'public' || b === 'townhall') return 12;
  if (b === 'industrial' || b === 'warehouse' || b === 'barn' || b === 'farm_auxiliary') return 6.5;
  if (b === 'shed' || b === 'garage' || b === 'roof' || b === 'hut') return 3;
  return footprint > 250 ? 8.5 : 6.8;
}

async function buildZone(z) {
  const h = z.half, P = projector(z);
  const dLat = (h + 40) / 111320, dLon = (h + 40) / (111320 * Math.cos(z.lat * Math.PI / 180));
  const bb = `${(z.lat - dLat).toFixed(6)},${(z.lon - dLon).toFixed(6)},${(z.lat + dLat).toFixed(6)},${(z.lon + dLon).toFixed(6)}`;
  const q = `[out:json][timeout:120];
  ( way["building"](${bb}); relation["building"](${bb});
    way["highway"](${bb});
    way["landuse"](${bb}); relation["landuse"](${bb});
    way["leisure"](${bb}); way["natural"](${bb}); relation["natural"="water"](${bb});
    way["waterway"](${bb}); way["amenity"](${bb}); way["place"="square"](${bb});
    node["natural"="tree"](${bb}); node["amenity"](${bb}); node["historic"](${bb}); node["tourism"](${bb});
  );
  out body; >; out skel qt;`;
  const data = await overpass(q);
  const nodes = new Map(), ways = new Map();
  for (const e of data.elements) if (e.type === 'node') nodes.set(e.id, e);
  for (const e of data.elements) if (e.type === 'way') ways.set(e.id, e);
  const coords = w => (w.nodes || []).map(id => nodes.get(id)).filter(Boolean).map(n => P(n.lat, n.lon));
  const out = { name: z.name, id: z.id, lat: z.lat, lon: z.lon, half: h, buildings: [], roads: [], water: [], waterways: [], treeRows: [], trees: [], pois: [], fields: [], greenhouses: [], parks: [], woods: [] };
  const layers = { areas: [], water: [], roads: [], squares: [] };
  const areaPolys = { soil: [], grass: [], light: [] };
  const addPoly = (list, poly) => { const c = clipPoly(poly, h); if (c.length >= 3 && Math.abs(area(c)) > 4) list.push(c); return c; };

  // poligoni delle relazioni (solo anelli esterni)
  const relOuter = [];
  for (const e of data.elements) if (e.type === 'relation') {
    for (const m of e.members || []) if (m.type === 'way' && m.role !== 'inner') { const w = ways.get(m.ref); if (w) relOuter.push({ tags: e.tags, way: w }); }
  }
  const all = [...[...ways.values()].map(w => ({ tags: w.tags || {}, way: w })), ...relOuter];
  for (const { tags: t, way: w } of all) {
    const c = coords(w); if (c.length < 2) continue;
    const closed = w.nodes && w.nodes[0] === w.nodes[w.nodes.length - 1];
    const ring = closed ? c.slice(0, -1) : c;
    if (t.building && closed && ring.length >= 3) {
      const cp = clipPoly(ring, h); if (cp.length < 3 || Math.abs(area(cp)) < 6) continue;
      if (cp.length !== ring.length) continue; // edifici tagliati dal bordo: esclusi
      const fp = Math.abs(area(ring));
      out.buildings.push({ p: area(ring) < 0 ? ring.slice().reverse() : ring, h: +defaultHeight(t, fp).toFixed(1), type: t.building === 'yes' ? (t.amenity || 'yes') : t.building, name: t.name || '', tower: /torre|campanile/i.test(t.name || '') || t['building'] === 'tower' || t['man_made'] === 'tower' });
      continue;
    }
    if (t.highway) {
      if (t.area === 'yes') { addPoly(layers.squares, ring); continue; }
      const w0 = ROAD_W[t.highway]; if (!w0) continue;
      const paved = !['track', 'path', 'footway', 'pedestrian', 'steps'].includes(t.highway) && !['unpaved', 'gravel', 'dirt', 'ground', 'compacted', 'fine_gravel', 'sand'].includes(t.surface);
      for (const part of clipLine(c, h)) { const r = { p: part, w: w0, kind: t.highway, paved, name: t.name || '' }; out.roads.push(r); layers.roads.push(r); }
      continue;
    }
    if (t.waterway) { const ww = t.waterway === 'canal' ? 6 : t.waterway === 'river' ? 10 : t.waterway === 'ditch' || t.waterway === 'drain' ? 2 : 3; if (closed && t.waterway === 'riverbank') { const p = addPoly(out.water, ring); if (p.length) layers.water.push(p); } else for (const part of clipLine(c, h)) out.waterways.push({ p: part, w: ww, name: t.name || '' }); continue; }
    if (t.natural === 'tree_row') { for (const part of clipLine(c, h)) out.treeRows.push(part); continue; }
    if (!closed) continue;
    if (t.natural === 'water' || t.landuse === 'reservoir' || t.landuse === 'basin' || t.water) { const p = addPoly(out.water, ring); if (p.length) layers.water.push(p); continue; }
    if (t.natural === 'wood' || t.landuse === 'forest' || t.natural === 'scrub') { addPoly(out.woods, ring); addPoly(areaPolys.grass, ring); continue; }
    if (t.landuse === 'greenhouse_horticulture') addPoly(out.greenhouses, ring);
    if (t.landuse === 'farmland' || t.landuse === 'orchard') addPoly(out.fields, ring);
    if (t.leisure === 'park' || t.leisure === 'garden') addPoly(out.parks, ring);
    const k = AREA_KIND(t); if (k) addPoly(areaPolys[k], ring);
  }
  // prima le aree grandi, poi le piccole (le piccole vincono)
  for (const k of ['soil', 'grass', 'light']) areaPolys[k].sort((a, b) => Math.abs(area(b)) - Math.abs(area(a)));
  const merged = [...areaPolys.soil.map(p => ['soil', p]), ...areaPolys.grass.map(p => ['grass', p]), ...areaPolys.light.map(p => ['light', p])].sort((a, b) => Math.abs(area(b[1])) - Math.abs(area(a[1])));
  layers.areas = merged.map(([k, p]) => [k, [p]]);
  for (const e of data.elements) if (e.type === 'node' && e.tags) {
    const [x, y] = P(e.lat, e.lon); if (Math.abs(x) > h || Math.abs(y) > h) continue;
    if (e.tags.natural === 'tree') out.trees.push([x, y, e.tags.genus || e.tags.species || '']);
    else if (e.tags.name && (e.tags.amenity || e.tags.historic || e.tags.tourism)) out.pois.push({ name: e.tags.name, x, y, kind: e.tags.amenity || e.tags.historic || e.tags.tourism });
  }
  fs.writeFileSync(path.join(OUT, z.id + '.json'), JSON.stringify(out));
  fs.writeFileSync(path.join(OUT, z.id + '_ground.png'), raster(z, layers));
  console.log(`${z.name}: ${out.buildings.length} edifici, ${out.roads.length} strade, ${out.water.length} acque, ${out.waterways.length} canali, ${out.treeRows.length} filari, ${out.trees.length} alberi, ${out.fields.length} campi, ${out.greenhouses.length} serre`);
}

fs.mkdirSync(OUT, { recursive: true });
// node tools/osm_import.mjs sabaudia   → rigenera solo quella zona
const only = process.argv[2];
for (const z of ZONES) { if (only && z.id !== only) continue; await buildZone(z); await new Promise(r => setTimeout(r, 8000)); }
fs.writeFileSync(path.join(OUT, 'ATTRIBUTION.txt'), 'Dati cartografici © OpenStreetMap contributors, disponibili con licenza ODbL: https://www.openstreetmap.org/copyright\n');
