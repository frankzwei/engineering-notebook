import { existsSync } from "stdlib/fs";
import { dirname, extname, join, relative, SEPARATOR } from "stdlib/path";
import { parse } from "stdlib/yaml";

interface Catalog {
  "base-url": string;
  files: Record<string, { local?: string; r2?: string }>;
}

const production = Deno.env.get("QUARTO_PROFILE")?.split(/[, ]+/).includes("production");
const output = Deno.env.get("QUARTO_PROJECT_OUTPUT_DIR");
const pages = Deno.env.get("QUARTO_PROJECT_OUTPUT_FILES");
if (!output || pages === undefined) {
  throw new Error("Run this script as a Quarto post-render hook.");
}

const catalog = parse(Deno.readTextFileSync("_resources.yaml")) as Catalog;
const overrides = "_resources.local.yaml";
const localPaths = !production && existsSync(overrides)
  ? (parse(Deno.readTextFileSync(overrides)) ?? {}) as Record<string, string>
  : {};
const previewDir = join(output, "references");
const copied = new Set<string>();

function r2Url(id: string, key?: string): string {
  const base = new URL(catalog["base-url"]);
  if (base.protocol !== "https:" || base.search || base.hash) {
    throw new Error("_resources.yaml: base-url must be an HTTPS URL without a query or fragment.");
  }

  if (typeof key !== "string" || key.split("/").some((part) => !part || part === "." || part === "..")) {
    throw new Error(`Set a valid R2 object key for "${id}" in _resources.yaml.`);
  }

  return `${base.href.replace(/\/+$/, "")}/${key.split("/").map(encodeURIComponent).join("/")}`;
}

function findLocalFile(path: string | undefined, chapterDir: string) {
  if (!path) {
    return;
  }

  // Absolute paths (including Windows drives and UNC paths) bypass the chapter.
  if (chapterDir && !/^(?:[\\/]|[a-z]:)/i.test(path)) {
    const source = join(chapterDir, path);
    if (existsSync(source, { isFile: true })) {
      // The same ID can refer to different local copies in different folders.
      return { source, dir: join(previewDir, chapterDir) };
    }
  }

  // Keep existing website-relative paths and personal overrides working.
  if (existsSync(path, { isFile: true })) return { source: path, dir: previewDir };
}

function destination(id: string, page: string, chapterDir: string): string {
  if (!/^[a-z0-9][a-z0-9_-]*$/.test(id) || !Object.hasOwn(catalog.files, id)) {
    throw new Error(`${page}: unknown resource "${id}". Check _resources.yaml.`);
  }

  const file = catalog.files[id];
  if (production) {
    return r2Url(id, file.r2);
  }

  // A browser cannot open a file:// URL from the preview server. Serve just
  // the requested files under stable names, even for sources outside the repo.
  const overridden = Object.hasOwn(localPaths, id);
  const path = overridden ? localPaths[id] : file.local;
  const local = findLocalFile(path, chapterDir);
  if (!local) {
    if (overridden) {
      throw new Error(`${overrides}: cannot find "${path}" for ${id} on ${page}.`);
    }

    return r2Url(id, file.r2);
  }
  const target = join(local.dir, id + extname(local.source));
  if (!copied.has(target)) {
    Deno.mkdirSync(local.dir, { recursive: true });
    Deno.copyFileSync(local.source, target);
    copied.add(target);
  }

  return relative(dirname(page), target).split(SEPARATOR).map(encodeURIComponent).join("/");
}

for (const page of pages.split(/\r?\n/)) {
  if (!page.endsWith(".html")) continue;
  // Quarto mirrors each .qmd's directory below the website output directory.
  const chapterDir = relative(output, dirname(page));
  const html = Deno.readTextFileSync(page);
  // Leave query strings and fragments (e.g. #page=42) in place.
  const updated = html.replace(
    /(<a\b[^>]*?\shref=")resource:([^"?#]*)/g,
    (_, prefix, id) => prefix + destination(id, page, chapterDir),
  );

  if (updated !== html) {
    Deno.writeTextFileSync(page, updated);
  }
}