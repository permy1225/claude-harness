#!/usr/bin/env node
// .drawio ファイルからプレビュー用 HTML を生成する（外部依存ゼロ）
// draw.io GraphViewer で静的レンダリング
// Usage: node drawio-preview.mjs <path-to-drawio-file> [output-html-path]

import { readFileSync, writeFileSync } from "node:fs";
import { resolve, basename } from "node:path";

const inputPath = process.argv[2];
if (!inputPath) {
  console.error("Usage: node drawio-preview.mjs <path-to-drawio-file> [output-html-path]");
  process.exit(1);
}

const absInput = resolve(inputPath);
const xml = readFileSync(absInput, "utf8");
const outputPath = process.argv[3] || absInput + ".preview.html";
const title = basename(absInput);

// XML を JSON 文字列として安全に埋め込む
// data-mxgraph の JSON 内に含めるため、二重エスケープが必要
const config = JSON.stringify({
  highlight: "#0000ff",
  nav: true,
  resize: true,
  toolbar: "zoom layers lightbox",
  xml: xml,
});

// HTML 属性値内に入れるため、引用符をエスケープ
const safeAttr = config
  .replace(/&/g, "&amp;")
  .replace(/'/g, "&#39;")
  .replace(/</g, "&lt;")
  .replace(/>/g, "&gt;");

const html = `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>Preview: ${title}</title>
<style>
  body { margin: 0; padding: 20px; background: #f5f5f5; }
</style>
</head>
<body>
<div class="mxgraph" data-mxgraph='${safeAttr}'></div>
<script src="https://viewer.diagrams.net/js/viewer-static.min.js"><\/script>
</body>
</html>`;

writeFileSync(outputPath, html, "utf8");
console.log(outputPath);
