// Editor declarations for the parts of Quarto's Deno runtime that _resources.ts
// uses. Quarto supplies the implementations and the stdlib aliases at render time.
declare namespace Deno {
  namespace env {
    function get(key: string): string | undefined;
  }
  function readTextFileSync(path: string): string;
  function writeTextFileSync(path: string, data: string): void;
  function mkdirSync(path: string, options?: { recursive?: boolean }): void;
  function copyFileSync(from: string, to: string): void;
}

declare module "stdlib/fs" {
  export function existsSync(path: string, options?: { isFile?: boolean }): boolean;
}

declare module "stdlib/path" {
  export const SEPARATOR: string;
  export function dirname(path: string): string;
  export function extname(path: string): string;
  export function join(...paths: string[]): string;
  export function relative(from: string, to: string): string;
}

declare module "stdlib/yaml" {
  export function parse(text: string): unknown;
}
