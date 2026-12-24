// Writes dist/index.html: one file, everything inlined, works from disk.
import { mkdir } from "node:fs/promises";

const here = import.meta.dir;
async function bundle(entry: string): Promise<string> {
  const r = await Bun.build({ entrypoints: [here + "/" + entry], minify: true, target: "browser" });
  if (!r.success) { for (const l of r.logs) console.error(l); process.exit(1); }
  return r.outputs[0]!.text();
}
const [js, css] = await Promise.all([bundle("src/main.ts"), bundle("src/style.css")]);
let html = await Bun.file(here + "/index.html").text();
function swap(tag: RegExp, next: string) {
  if (!tag.test(html)) throw new Error("index.html has no " + tag);
  html = html.replace(tag, () => next);
}
swap(/<link rel="stylesheet"[^>]*>/, "<style>" + css.trim() + "</style>");
swap(/<script type="module" src=[^>]*><\/script>/, '<script type="module">' + js.replaceAll("</script", "<\\/script").trim() + "</script>");
await mkdir(here + "/dist", { recursive: true });
await Bun.write(here + "/dist/index.html", html);
console.log("dist/index.html", (html.length / 1024).toFixed(1) + " kB");
