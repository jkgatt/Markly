# Markly Test Doc

Quick smoke test for **Markly**.

## Inline things

- *italic*, **bold**, `code`, ~~strike~~
- [link to apple](https://apple.com)
- Math inline: $a^2 + b^2 = c^2$

## Block math

$$
\sum_{n=1}^{\infty} \frac{1}{n^2} = \frac{\pi^2}{6}
$$

## Code

```python
def fib(n):
    return n if n < 2 else fib(n-1) + fib(n-2)
```

## Table

| Lang | Year |
|------|------|
| Swift | 2014 |
| Rust  | 2010 |
| Go    | 2009 |

## Mermaid

```mermaid
sequenceDiagram
  Editor->>WebView: setText(md)
  WebView->>markdown-it: parse
  markdown-it-->>WebView: html
  WebView->>KaTeX: math
  WebView->>Mermaid: diagrams
```

## Task list

- [x] Build phase 1
- [x] Build phase 2
- [ ] Ship to App Store
