// Makes icon.ico, icon.icns, icon.png and icon_ios.png from icon.svg and, for 48 pixels and less, icon_small.svg. Needs rsvg-convert, and
// iconutil on a Mac for the icns. Run it after changing the drawing: bun godot/tools/icons.ts
import { mkdtemp, mkdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { inflateSync } from "node:zlib";
import { $ } from "bun";

const assets = import.meta.dir + "/../assets/";
const tmp = await mkdtemp(tmpdir() + "/icons-");
const big = await Bun.file(assets + "icon.svg").text();
// A Mac icon has a margin all round and a shadow; the others fill their square.
await Bun.write(tmp + "/full.svg", big.replace('viewBox="0 0 1024 1024"', 'viewBox="92 92 840 848"'));

async function draw(size: number, mac: boolean): Promise<string> {
  const from = size <= 48 && !(mac && size === 48) ? assets + "icon_small.svg" : mac ? assets + "icon.svg" : tmp + "/full.svg";
  const to = `${tmp}/${mac ? "mac" : "full"}-${size}.png`;
  await $`rsvg-convert -w ${size} -h ${size} ${from} -o ${to}`;
  return to;
}

/** The pixels of an 8 bit RGBA PNG, as rsvg-convert writes them. */
function pixels(png: Buffer): { width: number; height: number; data: Buffer } {
  const width = png.readUInt32BE(16), height = png.readUInt32BE(20);
  if (png[24] !== 8 || png[25] !== 6) throw new Error("not an RGBA PNG");
  const parts: Buffer[] = [];
  for (let at = 8; at < png.length; ) {
    const n = png.readUInt32BE(at);
    if (png.toString("latin1", at + 4, at + 8) === "IDAT") parts.push(png.subarray(at + 8, at + 8 + n));
    at += n + 12;
  }
  const raw = inflateSync(Buffer.concat(parts)), row = width * 4, data = Buffer.alloc(row * height);
  for (let y = 0; y < height; y++) {
    const how = raw[y * (row + 1)]!;
    for (let x = 0; x < row; x++) {
      const a = x >= 4 ? data[y * row + x - 4]! : 0, b = y ? data[(y - 1) * row + x]! : 0, c = x >= 4 && y ? data[(y - 1) * row + x - 4]! : 0;
      const p = a + b - c, pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
      const guess = [0, a, b, (a + b) >> 1, pa <= pb && pa <= pc ? a : pb <= pc ? b : c][how]!;
      data[y * row + x] = raw[y * (row + 1) + 1 + x]! + guess;
    }
  }
  return { width, height, data };
}

/** Small pictures in an ico are safest as plain bitmaps: some parts of Windows cannot read a PNG there. */
function bitmap(png: Buffer): Buffer {
  const { width, height, data } = pixels(png);
  const head = Buffer.alloc(40), maskRow = Math.ceil(width / 32) * 4;
  head.writeUInt32LE(40, 0); head.writeInt32LE(width, 4); head.writeInt32LE(height * 2, 8);
  head.writeUInt16LE(1, 12); head.writeUInt16LE(32, 14); head.writeUInt32LE(width * height * 4 + maskRow * height, 20);
  const body = Buffer.alloc(width * height * 4), mask = Buffer.alloc(maskRow * height);
  for (let y = 0; y < height; y++) for (let x = 0; x < width; x++) {
    const from = (y * width + x) * 4, to = ((height - 1 - y) * width + x) * 4;
    body[to] = data[from + 2]!; body[to + 1] = data[from + 1]!; body[to + 2] = data[from]!; body[to + 3] = data[from + 3]!;
    if (data[from + 3]! < 128) mask[(height - 1 - y) * maskRow + (x >> 3)]! |= 0x80 >> (x & 7);
  }
  return Buffer.concat([head, body, mask]);
}

const sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256];
const pictures = await Promise.all(sizes.map(async s => {
  const png = Buffer.from(await Bun.file(await draw(s, false)).arrayBuffer());
  return s < 256 ? bitmap(png) : png;
}));
const head = Buffer.alloc(6 + 16 * sizes.length);
head.writeUInt16LE(1, 2); head.writeUInt16LE(sizes.length, 4);
let at = head.length;
sizes.forEach((s, i) => {
  const o = 6 + 16 * i;
  head[o] = s % 256; head[o + 1] = s % 256;
  head.writeUInt16LE(1, o + 4); head.writeUInt16LE(32, o + 6); head.writeUInt32LE(pictures[i]!.length, o + 8); head.writeUInt32LE(at, o + 12);
  at += pictures[i]!.length;
});
await Bun.write(assets + "icon.ico", Buffer.concat([head, ...pictures]));
await $`cp ${await draw(512, false)} ${assets}icon.png`;

// An iPhone rounds the corners itself, and Apple wants 1024 pixels without transparency: the drawing to its edges, no shadow.
const round = /<clipPath id="p">.*?<\/clipPath>/s, shadow = /<path [^>]*transform="translate\(0 12\)"[^>]*\/>/, rim = /<path [^>]*stroke="#9cc0d8"[^>]*\/>/;
const soft = 'id="soft" x="-30%" y="-30%" width="160%" height="160%"'; // too tight at this size: it cuts the light of the crack
if (![round, shadow, rim].every(r => r.test(big)) || !big.includes(soft)) throw new Error("icon.svg has changed: look at the icon for iOS again");
await Bun.write(tmp + "/ios.svg", big.replace('viewBox="0 0 1024 1024"', 'viewBox="100 100 824 824"')
  .replace(round, '<clipPath id="p"><path d="M100 100h824v824H100z"/></clipPath>').replace(shadow, "").replace(rim, "").replace(soft, 'id="soft" x="-60%" y="-200%" width="220%" height="500%"'));
await $`rsvg-convert -w 1024 -h 1024 ${tmp}/ios.svg -o ${tmp}/ios.png`;
const ios = Buffer.from(await Bun.file(tmp + "/ios.png").arrayBuffer());
if (ios[25] !== 2) throw new Error("the icon for iOS is transparent somewhere"); // rsvg-convert leaves alpha out when all is covered
await Bun.write(assets + "icon_ios.png", ios);

if (process.platform === "darwin") {
  const set = tmp + "/icon.iconset";
  await mkdir(set);
  for (const s of [16, 32, 128, 256, 512]) for (const twice of [1, 2])
    await $`cp ${await draw(s * twice, true)} ${set}/icon_${s}x${s}${twice === 2 ? "@2x" : ""}.png`;
  await $`iconutil -c icns ${set} -o ${assets}icon.icns`;
}
await rm(tmp, { recursive: true });
console.log("icon.ico, icon.icns, icon.png, icon_ios.png");
