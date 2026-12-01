import assert from "node:assert/strict";
import { existsSync, statSync } from "node:fs";
import { createRequire } from "node:module";
import { join } from "node:path";

const [out] = process.argv.slice(2);

assert.ok(out, "Missing output path");

for (const path of [
  "package.json",
  "index.ts",
  "completions.ts",
  "config.ts",
  "title.ts",
  "node_modules/jsonc-parser/package.json",
]) {
  assert.ok(
    statSync(join(out, path), { throwIfNoEntry: false })?.isFile(),
    `Missing or invalid file: ${path}`,
  );
}

assert.ok(
  !existsSync(join(out, "node_modules/@earendil-works/pi-coding-agent")),
  "Pi host-provided package must not be bundled",
);

const require = createRequire(join(out, "package.json"));

const { applyEdits, modify, parse, printParseErrorCode } = require("jsonc-parser");

assert.equal(typeof printParseErrorCode, "function");

const text = '{"enabled":true,}';

assert.equal(parse(text, [], { allowTrailingComma: true }).enabled, true);

assert.equal(parse(applyEdits(text, modify(text, ["enabled"], false, {}))).enabled, false);
