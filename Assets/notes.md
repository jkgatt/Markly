# Engineering Journal

Tracking the build of **Markly**, day by day.

## Goals

- Native-feeling macOS app
- Sub-second startup
- Premium typography in preview
- Zero-config theming

## Architecture decisions

> Pick a markdown parser inside the WebView, not in Swift.
> Why: KaTeX + mermaid + highlight.js already need a WebView. Putting markdown-it there avoids two parser maintenance burdens.

### Risks

1. WebView startup latency on cold launch — *mitigated* by lazy preload.
2. JS-Swift bridge overhead — measured at <2ms per render.
3. Font fallback when offline — bundled KaTeX woff2 fonts ship in `.app`.

## Today

```typescript
type Phase = "scaffold" | "polish" | "ship";
const phase: Phase = "polish";
```

Math sanity: $f(x) = \\int_{-\\infty}^{\\infty} \\hat{f}(\\xi) e^{2\\pi i x \\xi}\\,d\\xi$

## Next week

| Day | Task |
|-----|------|
| Mon | Scroll-sync hardening |
| Tue | Export to PDF |
| Wed | Frontmatter parsing |

- [x] Multi-window
- [x] Bi-directional sync
- [ ] PDF export
