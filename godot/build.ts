// Builds the game for Mac, Windows and Linux into godot/build/<version>/, one zip for each, and checks what came out.
//   bun godot/build.ts               everything
//   bun godot/build.ts --no-tests    without the tests, which take a few minutes
//   bun godot/build.ts windows       only that one
// Needs Godot with its export templates; $GODOT says where it is. The Mac app can only be signed and zipped on a Mac.
import { mkdir, rm, stat } from "node:fs/promises";
import { homedir, userInfo } from "node:os";
import { $ } from "bun";

const here = import.meta.dir;
const godot = process.env.GODOT ?? (process.platform === "darwin" ? "/Applications/Godot.app/Contents/MacOS/Godot" : "godot");
const args = process.argv.slice(2);
const project = await Bun.file(here + "/project.godot").text();
const version = project.match(/config\/version="([^"]+)"/)![1]!;
const out = `${here}/build/${version}`;

type System = { id: string; preset: string; file: string; start: string; arch: RegExp };
const systems: System[] = [
  { id: "mac", preset: "macOS", file: "Floorboards.app", arch: /universal binary with 2 architectures/, start: `Double-click Floorboards. If it is still in the Downloads folder, drag it to Applications first.

The first time, your Mac says that Apple could not check the app. That is because it was not
signed with a paid Apple account. Click Done, not Move to Trash. Then open System Settings,
Privacy & Security, scroll down, and click Open Anyway next to Floorboards. You have to do this once.

Needs macOS 11 or later, on an Apple or an Intel processor.` },
  { id: "windows", preset: "Windows", file: "Floorboards.exe", arch: /PE32\+ executable.*x86-64/, start: `Unpack the zip first: right-click it, Extract All. Then double-click Floorboards.exe. There is nothing
to install.

The first time, Windows may say that it protected your PC, because it does not know this program.
Click More info, then Run anyway. If there is no such button, Smart App Control or your company
blocks all unknown programs, and the game cannot run on that computer. A virus scanner may also
hesitate at a new program that hardly anybody has: that is a guess, not something it found.

Needs Windows 10 or later, 64 bits. If the picture stays black or the game stops at once, update
the driver of your graphics card, or start it like this from a command prompt in this folder:
    Floorboards.exe --rendering-driver opengl3` },
  { id: "linux", preset: "Linux", file: "Floorboards.x86_64", arch: /ELF 64-bit.*x86-64/, start: `Unpack the zip and double-click Floorboards.x86_64, or run ./Floorboards.x86_64 in a terminal. If nothing
happens, the file may not be allowed to run yet: right-click it, Properties, Permissions, allow
running it as a program, or type
    chmod +x Floorboards.x86_64
There is nothing to install.

Needs a 64 bits system with glibc 2.34 or later (Ubuntu 22.04, Debian 12, Fedora 35, SteamOS 3). If the picture stays black, try
    ./Floorboards.x86_64 --rendering-driver opengl3` },
];

const readme = (s: System) => `FLOORBOARDS ${version}

Build a hiding place before the patrol comes. For one player, or two against each other.


STARTING IT

${s.start}


KEYS

Mouse          choose a job below, then click in the picture
1 to 9         choose a job
Q and E        one layer nearer, one further in (only at the well)
Right-drag     turn the view. The wheel zooms, V puts it back
${s.id === "mac" ? "Cmd + Z       " : "Ctrl + Z      "} undo
${s.id === "mac" ? "Ctrl + Cmd + F" : "F11           "} fill the screen
Esc            menu, and out of it again


WHERE THINGS ARE KEPT

Your progress and settings are in
    ${{ mac: "~/Library/Application Support/Godot/app_userdata/Hiding", windows: "%APPDATA%\\Godot\\app_userdata\\Hiding", linux: "~/.local/share/godot/app_userdata/Hiding" }[s.id]}
The folder still has the first name of the game, so nobody loses anything.
To remove the game, throw away what was in the zip, and that folder.
The game goes on the internet only when you choose to play the duel online.

CREDITS.md names everybody whose work is in the game, LICENCES.txt has the licences.
`;

const problems: string[] = [];
function check(good: boolean, what: string) {
  console.log((good ? "  ok    " : "  WRONG ") + what);
  if (!good) problems.push(what);
}

/** Names that must not travel along: whoever builds this, their home, and the folder the project is in. */
async function secrets(): Promise<string[]> {
  const git = async (key: string) => (await $`git config --global ${key}`.nothrow().quiet().text()).trim();
  const full = process.platform === "darwin" ? (await $`id -F`.nothrow().quiet().text()).trim() : "";
  const list = [userInfo().username, homedir(), here.replace(/\/godot$/, ""), full, await git("user.name"), await git("user.email")];
  return [...new Set(list)].filter(s => s.length > 3);
}

function holds(data: Buffer, text: string): boolean {
  return data.includes(Buffer.from(text, "utf8")) || data.includes(Buffer.from(text, "utf16le"));
}

/** What is in a Godot package, wherever in the file it is. */
function unpack(file: Buffer): Map<string, Buffer> {
  for (let at = file.indexOf("GDPC"); at >= 0; at = file.indexOf("GDPC", at + 4)) {
    const format = file.readUInt32LE(at + 4), major = file.readUInt32LE(at + 8);
    if (format < 2 || format > 9 || major !== 4) continue;
    const flags = file.readUInt32LE(at + 20);
    const base = Number(file.readBigUInt64LE(at + 24)) + (flags & 2 ? at : 0);
    let p = format >= 3 ? at + Number(file.readBigUInt64LE(at + 32)) : at + 96;
    const list = new Map<string, Buffer>();
    const n = file.readUInt32LE(p);
    p += 4;
    for (let i = 0; i < n; i++) {
      const long = file.readUInt32LE(p);
      const path = file.toString("utf8", p + 4, p + 4 + long).replace(/\0+$/, "").replace(/^res:\/\//, "");
      p += 4 + long;
      const from = base + Number(file.readBigUInt64LE(p)), size = Number(file.readBigUInt64LE(p + 8));
      list.set(path, file.subarray(from, from + size));
      p += 36;
    }
    return list;
  }
  throw new Error("no package found");
}

/** Scripts and scenes are packed; a name inside would not show from outside. */
function plain(data: Buffer): Buffer {
  const kind = data.toString("latin1", 0, 4);
  if (kind === "GDSC" && data.readUInt32LE(8) > 0) return Buffer.from(Bun.zstdDecompressSync(data.subarray(12)));
  if (kind === "RSCC") {
    const block = data.readUInt32LE(8), total = data.readUInt32LE(12), n = Math.floor(total / block) + 1;
    let p = 16 + n * 4;
    return Buffer.concat(Array.from({ length: n }, (_, i) => {
      const size = data.readUInt32LE(16 + i * 4);
      p += size;
      return Buffer.from(Bun.zstdDecompressSync(data.subarray(p - size, p)));
    }));
  }
  return data;
}

/** The kinds of resources in an exe: 3 is an icon, 14 a set of icons, 16 the version. */
function resources(exe: Buffer): Map<number, number> {
  const pe = exe.readUInt32LE(60), sections = exe.readUInt16LE(pe + 6), first = pe + 24 + exe.readUInt16LE(pe + 20);
  for (let i = 0; i < sections; i++) {
    const s = first + i * 40;
    if (exe.toString("latin1", s, s + 5) !== ".rsrc") continue;
    const root = exe.readUInt32LE(s + 20), count = exe.readUInt16LE(root + 12) + exe.readUInt16LE(root + 14);
    return new Map(Array.from({ length: count }, (_, k) => {
      const e = root + 16 + k * 8, sub = root + (exe.readUInt32LE(e + 4) & 0x7fffffff);
      return [exe.readUInt32LE(e), exe.readUInt16LE(sub + 12) + exe.readUInt16LE(sub + 14)];
    }));
  }
  return new Map();
}

async function build(s: System, names: string[]): Promise<void> {
  console.log(`\n${s.preset}`);
  const folder = `${out}/Floorboards ${version} ${s.preset}`;
  await rm(folder, { recursive: true, force: true });
  await mkdir(folder, { recursive: true });
  const app = `${folder}/${s.file}`;
  const r = await $`${godot} --headless --path ${here} --export-release ${s.preset} ${app}`.nothrow().quiet();
  const said = (r.stdout.toString() + r.stderr.toString()).split("\n").filter(l => /ERROR|WARNING/.test(l));
  check(r.exitCode === 0 && said.length === 0, "exported" + said.map(l => "\n        " + l).join(""));

  await Bun.write(folder + "/README.txt", s.id === "windows" ? readme(s).replaceAll("\n", "\r\n") : readme(s));
  await $`cp ${here}/CREDITS.md ${folder}/CREDITS.md`;
  await Bun.write(folder + "/LICENCES.txt", licences);
  if (s.id === "linux") await $`cp ${here}/assets/icon.png ${folder}/floorboards.png`;

  // Is it what it should be?
  const inside = s.id === "mac" ? app + "/Contents/MacOS/Floorboards" : app;
  const type = (await $`file ${inside}`.text()).trim();
  check(s.arch.test(type), type.split("\n")[0]!.replace(folder + "/", ""));
  const program = Buffer.from(await Bun.file(inside).arrayBuffer());
  const pack = unpack(s.id === "mac" ? Buffer.from(await Bun.file(app + "/Contents/Resources/Floorboards.pck").arrayBuffer()) : program);
  for (const must of ["project.binary", "CREDITS.md", "assets/fonts/OFL.txt", "scenes/main.tscn.remap", "scenes/duel.tscn.remap", "scripts/platform/keeper.gdc"])
    check(pack.has(must), "has " + must);
  const settings = pack.get("project.binary")!;
  check(holds(settings, "Godot/app_userdata/Hiding") && holds(settings, "godot/app_userdata/Hiding"), "keeps progress where it always was");
  const strange = [...pack.keys()].filter(f => /(^|\/)(tests|tools|build|research|relay|node_modules)\/|DESIGN|PLATFORMS|\.ts$|\.psd$|~$/.test(f));
  check(strange.length === 0, `${pack.size} files, none that do not belong${strange.length ? ": " + strange.join(", ") : ""}`);
  const sources = [...pack.keys()].filter(f => f.endsWith(".gd"));
  check(sources.length === 0, "scripts are compiled");
  if (s.id === "windows") {
    const kinds = resources(program);
    check((kinds.get(3) ?? 0) >= 6 && kinds.has(14) && kinds.has(16), `${kinds.get(3)} sizes of the icon, and a version`);
    check(holds(program, "ProductName") && holds(program, version + ".0"), "says it is Floorboards " + version);
  }
  if (s.id === "mac") {
    const plist = await $`plutil -p ${app}/Contents/Info.plist`.text();
    check(plist.includes(`"CFBundleShortVersionString" => "${version}"`), "says it is version " + version);
    check((await $`codesign --verify --deep --strict ${app}`.nothrow().quiet()).exitCode === 0, "signature holds (for this computer only, not known to Apple)");
  }

  // Nothing private.
  const leaks: string[] = [];
  const files = (await $`find ${folder} -type f`.text()).split("\n").filter(Boolean);
  for (const name of names) {
    for (const f of files) if (holds(Buffer.from(await Bun.file(f).arrayBuffer()), name)) leaks.push(f.replace(folder, ""));
    for (const [f, data] of pack) if (f.includes(name) || holds(plain(data), name)) leaks.push(f);
  }
  check(leaks.length === 0, `no name or folder of whoever built it, also not in ${pack.size} unpacked files${leaks.length ? ": " + leaks.join(", ") : ""}`);

  const zip = `${out}/Floorboards-${version}-${s.id}.zip`;
  await rm(zip, { force: true });
  await $`zip -X -r -y -q -9 ${zip} ${folder.slice(out.length + 1)}`.cwd(out);
  const listed = (await $`unzip -Z1 ${zip}`.text()).trim().split("\n");
  check(listed.every(f => !/__MACOSX|\.DS_Store/.test(f)) && !holds(Buffer.from(await Bun.file(zip).arrayBuffer()), userInfo().username), "clean zip");
  console.log(`  ${zip} ${((await stat(zip)).size / 1e6).toFixed(0)} MB`);
}

for (const line of (await Bun.file(here + "/export_presets.cfg").text()).matchAll(/(?:short_version|application\/version|file_version|product_version)="([^"]*)"/g))
  check(line[1] === version || line[1] === version + ".0", `preset says ${line[1]}`);
if (!args.includes("--no-tests")) {
  console.log("Tests");
  const t = await $`${godot} --headless --path ${here} --script res://tests/run.gd`.nothrow().quiet();
  const last = t.stdout.toString().trim().split("\n").at(-1)!;
  check(t.exitCode === 0, last);
  if (t.exitCode !== 0) { console.error(t.stderr.toString()); process.exit(1); }
} else await $`${godot} --headless --path ${here} --import`.quiet().nothrow();
const licences = (await $`${godot} --headless --no-header --path ${here} --script res://tools/licences.gd`.quiet().text()).trim() + "\n";
await mkdir(out, { recursive: true });
const names = await secrets();
const wanted = systems.filter(s => !args.some(a => !a.startsWith("--")) || args.includes(s.id));
for (const s of wanted) {
  if (s.id === "mac" && process.platform !== "darwin") { console.log("\nmacOS: skipped, needs a Mac"); continue; }
  await build(s, names);
}
if (wanted.some(s => s.id === "mac") && process.platform === "darwin") {
  console.log("\nThe finished Mac app");
  const r = await $`${out}/${"Floorboards " + version + " macOS"}/Floorboards.app/Contents/MacOS/Floorboards --headless --audio-driver Dummy -- --check --fresh`.nothrow().quiet();
  const last = r.stdout.toString().trim().split("\n").slice(-3);
  check(r.exitCode === 0, last.slice(0, -1).join(" "));
  check(last.at(-1)!.endsWith("/Godot/app_userdata/Hiding"), "looks for progress in the folder it always had");
}
console.log(problems.length ? `\n${problems.length} PROBLEMS\n` + problems.join("\n") : "\nAll good.");
process.exit(problems.length ? 1 : 0);
