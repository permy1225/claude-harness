# Visual Verification

After generating a `.drawio` file, you can visually verify the diagram using the preview script bundled with this skill. This catches layout issues (overlapping nodes, broken arrows, clipped labels) that are invisible at the XML level.

## Prerequisites

- Node.js (v18+)
- A browser automation MCP (Playwright MCP or Chrome DevTools MCP)
- A local HTTP server (e.g. `python3 -m http.server`)

## Workflow

1. **Generate the preview HTML** from the `.drawio` file:

```bash
node ~/.claude/skills/drawio/scripts/drawio-preview.mjs <path-to-drawio-file> /tmp/drawio-preview.html
```

The script has zero external dependencies (uses Node.js built-in `zlib`). It produces a self-contained HTML file that loads draw.io's GraphViewer from CDN to render the diagram.

2. **Serve and open** via a local HTTP server (needed because `file://` is blocked by browser automation tools):

```bash
cd /tmp && python3 -m http.server 8765 &
```

3. **Navigate and screenshot** using the browser automation MCP:

```
browser_navigate → http://localhost:8765/drawio-preview.html
browser_wait_for → time: 5  (wait for GraphViewer to render)
browser_take_screenshot → fullPage: true
```

4. **Analyze the screenshot** — check for:
   - Overlapping or colliding nodes
   - Arrows crossing through unrelated components
   - Labels cut off or illegible
   - Missing connections between components
   - Unbalanced or hard-to-read layout
   - Container boundaries not enclosing their children

5. **If issues are found**, fix the XML, rewrite the `.drawio` file, regenerate the preview, and repeat from step 1.

## When to verify

- Always verify complex diagrams (10+ nodes, nested containers, multi-layer architectures)
- Skip verification for simple diagrams (< 5 nodes, no containers)
