(function () {
  const content = document.getElementById('content');

  const md = window.markdownit({
    html: false,
    linkify: true,
    typographer: true,
    breaks: false,
    highlight: function (code, lang) {
      const display = (lang || '').toLowerCase();
      if (display === 'mermaid') {
        return '<pre><code class="language-mermaid">' + md.utils.escapeHtml(code) + '</code></pre>';
      }
      if (display && window.hljs && hljs.getLanguage(display)) {
        try {
          const inner = hljs.highlight(code, { language: display, ignoreIllegals: true }).value;
          return '<div class="markly-code"><span class="markly-code-lang">' + display + '</span><pre><code class="hljs language-' + display + '">' + inner + '</code></pre></div>';
        } catch (e) {}
      }
      return '<div class="markly-code"><pre><code class="hljs">' + md.utils.escapeHtml(code) + '</code></pre></div>';
    }
  });

  if (window.markdownitTaskLists) {
    md.use(window.markdownitTaskLists, { enabled: true, label: true });
  }

  // Source-map plugin: attach data-source-line to block opens.
  function attachSourceLines(md) {
    function injectLine(tokens, idx) {
      const tok = tokens[idx];
      if (tok && tok.map && tok.map.length) {
        tok.attrJoin('data-source-line', String(tok.map[0]));
      }
    }
    const blockOpens = ['paragraph_open', 'heading_open', 'blockquote_open', 'bullet_list_open',
                        'ordered_list_open', 'list_item_open', 'table_open', 'hr', 'code_block', 'fence', 'html_block'];
    blockOpens.forEach(name => {
      const orig = md.renderer.rules[name];
      md.renderer.rules[name] = function (tokens, idx, options, env, self) {
        injectLine(tokens, idx);
        return orig ? orig(tokens, idx, options, env, self) : self.renderToken(tokens, idx, options);
      };
    });
  }
  attachSourceLines(md);

  function extractMath(src) {
    const blocks = [];
    let out = '';
    let i = 0;
    const n = src.length;
    while (i < n) {
      if (src[i] === '`' && src[i + 1] === '`' && src[i + 2] === '`') {
        const end = src.indexOf('\n```', i + 3);
        if (end === -1) { out += src.slice(i); break; }
        const stop = end + 4;
        out += src.slice(i, stop);
        i = stop;
        continue;
      }
      if (src[i] === '`') {
        const end = src.indexOf('`', i + 1);
        if (end === -1) { out += src.slice(i); break; }
        out += src.slice(i, end + 1);
        i = end + 1;
        continue;
      }
      if (src[i] === '$' && src[i + 1] === '$') {
        const end = src.indexOf('$$', i + 2);
        if (end === -1) { out += src.slice(i); break; }
        const expr = src.slice(i + 2, end);
        const idx = blocks.length;
        blocks.push({ expr: expr, display: true });
        out += '\n\n@@MARKLY_MATH_' + idx + '@@\n\n';
        i = end + 2;
        continue;
      }
      if (src[i] === '$') {
        const end = src.indexOf('$', i + 1);
        if (end !== -1 && end > i + 1) {
          const expr = src.slice(i + 1, end);
          const before = src[i - 1] || '';
          const after = src[end + 1] || '';
          if (!/\d/.test(before) && !/\d/.test(after) && !/\s/.test(src[i + 1]) && !/\s/.test(src[end - 1])) {
            const idx = blocks.length;
            blocks.push({ expr: expr, display: false });
            out += '@@MARKLY_MATH_' + idx + '@@';
            i = end + 1;
            continue;
          }
        }
        out += src[i];
        i++;
        continue;
      }
      out += src[i];
      i++;
    }
    return { src: out, blocks: blocks };
  }

  function renderMath(html, blocks) {
    return html.replace(/@@MARKLY_MATH_(\d+)@@/g, function (_, n) {
      const blk = blocks[+n];
      if (!blk) return '';
      try {
        return katex.renderToString(blk.expr, {
          displayMode: blk.display,
          throwOnError: false,
          output: 'html'
        });
      } catch (e) {
        return '<span class="markly-err">math: ' + (e.message || e) + '</span>';
      }
    });
  }

  function renderMermaid(root) {
    if (!window.mermaid) return;
    const nodes = root.querySelectorAll('pre > code.language-mermaid');
    nodes.forEach((code, idx) => {
      const wrap = document.createElement('div');
      wrap.className = 'mermaid';
      wrap.id = 'mermaid-' + Date.now() + '-' + idx;
      const parentPre = code.parentElement;
      const sourceLine = parentPre.parentElement && parentPre.parentElement.getAttribute('data-source-line');
      if (sourceLine != null) wrap.setAttribute('data-source-line', sourceLine);
      wrap.textContent = code.textContent;
      const codeWrap = parentPre.closest('.markly-code') || parentPre;
      codeWrap.parentNode.replaceChild(wrap, codeWrap);
    });
    try {
      mermaid.run({ querySelector: '.mermaid' });
    } catch (e) {
      console.warn('mermaid run failed', e);
    }
  }

  function slugify(text) {
    return text.toLowerCase()
      .replace(/[^\w\s-]/g, '')
      .trim()
      .replace(/\s+/g, '-')
      .replace(/-+/g, '-') || 'section';
  }

  function addHeadingIds(root) {
    const counts = {};
    root.querySelectorAll('h1, h2, h3, h4, h5, h6').forEach(h => {
      const base = slugify(h.textContent);
      counts[base] = (counts[base] || 0);
      const id = counts[base] === 0 ? base : base + '-' + counts[base];
      counts[base]++;
      h.id = id;
    });
  }

  function interceptLinks(root) {
    root.querySelectorAll('a[href]').forEach(a => {
      const href = a.getAttribute('href');
      if (!href || href.startsWith('#')) return;
      a.addEventListener('click', function (e) {
        e.preventDefault();
        window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.markly &&
          window.webkit.messageHandlers.markly.postMessage({ type: 'openURL', url: href });
      });
    });
  }

  function ensureMermaid(theme) {
    if (!window.mermaid) return;
    const mermaidTheme = (theme === 'dark' || theme === 'nord') ? 'dark' :
                         (theme === 'solarized') ? 'forest' : 'default';
    mermaid.initialize({ startOnLoad: false, theme: mermaidTheme, securityLevel: 'loose' });
  }

  function render(text) {
    const extracted = extractMath(text);
    const rawHtml = md.render(extracted.src);
    const finalHtml = renderMath(rawHtml, extracted.blocks);
    content.innerHTML = finalHtml;
    addHeadingIds(content);
    interceptLinks(content);
    renderMermaid(content);
    updateActiveHeading();
  }

  function setTheme(theme) {
    const link = document.getElementById('markly-theme');
    if (link) link.href = 'themes/' + theme + '.css';
    const hljsLink = document.getElementById('hljs-theme');
    if (hljsLink) {
      const dark = (theme === 'dark' || theme === 'nord' || theme === 'solarized');
      hljsLink.href = dark ? 'lib/highlight-github-dark.css' : 'lib/highlight-github-light.css';
    }
    document.documentElement.dataset.theme = theme;
    ensureMermaid(theme);
    if (window.__marklyLastText) render(window.__marklyLastText);
  }

  function scrollTo(id) {
    const el = document.getElementById(id);
    if (el) {
      window.__marklyScrollLock = true;
      el.scrollIntoView({ behavior: 'smooth', block: 'start' });
      clearScrollLockSoon();
    }
  }

  function clearScrollLockSoon() {
    clearTimeout(window.__marklyScrollLockTimer);
    window.__marklyScrollLockTimer = setTimeout(() => {
      window.__marklyScrollLock = false;
    }, 350);
  }

  function scrollToLine(line) {
    window.__marklyScrollLock = true;
    const nodes = content.querySelectorAll('[data-source-line]');
    let best = null;
    let bestVal = -1;
    nodes.forEach(n => {
      const v = parseInt(n.getAttribute('data-source-line'), 10);
      if (!isNaN(v) && v <= line && v > bestVal) {
        bestVal = v;
        best = n;
      }
    });
    if (best) {
      const rect = best.getBoundingClientRect();
      const scrollTop = window.scrollY + rect.top - 32;
      window.scrollTo({ top: Math.max(0, scrollTop), behavior: 'instant' in window ? 'auto' : 'auto' });
    }
    clearScrollLockSoon();
  }

  function updateActiveHeading() {
    const heads = content.querySelectorAll('h1, h2, h3, h4, h5, h6');
    let active = null;
    const threshold = window.innerHeight * 0.25;
    for (const h of heads) {
      const top = h.getBoundingClientRect().top;
      if (top < threshold) active = h.id;
      else if (active) break;
    }
    if (active !== window.__marklyActiveHeading) {
      window.__marklyActiveHeading = active;
      postMessage({ type: 'activeHeading', id: active });
    }
  }

  function postMessage(payload) {
    try {
      window.webkit.messageHandlers.markly.postMessage(payload);
    } catch (e) {}
  }

  function reportTopSourceLine() {
    if (window.__marklyScrollLock) return;
    const threshold = 48;
    const nodes = content.querySelectorAll('[data-source-line]');
    let best = null;
    let bestTop = -Infinity;
    nodes.forEach(n => {
      const top = n.getBoundingClientRect().top;
      if (top <= threshold && top > bestTop) {
        bestTop = top;
        best = n;
      }
    });
    if (best) {
      const line = parseInt(best.getAttribute('data-source-line'), 10);
      if (!isNaN(line)) postMessage({ type: 'topSourceLine', line: line });
    }
  }

  let scrollRaf = 0;
  window.addEventListener('scroll', function () {
    if (scrollRaf) cancelAnimationFrame(scrollRaf);
    scrollRaf = requestAnimationFrame(function () {
      updateActiveHeading();
      reportTopSourceLine();
    });
  }, { passive: true });

  function exportHTML() {
    const doc = document.documentElement.cloneNode(true);
    doc.querySelectorAll('script').forEach(n => n.remove());
    const wrap = document.createElement('div');
    wrap.appendChild(doc);
    const head = doc.querySelector('head');
    if (head) {
      let css = '';
      for (const sheet of document.styleSheets) {
        try { for (const rule of sheet.cssRules) css += rule.cssText + '\n'; } catch (e) {}
      }
      head.querySelectorAll('link[rel="stylesheet"], style').forEach(n => n.remove());
      const style = document.createElement('style');
      style.textContent = css;
      head.appendChild(style);
    }
    return '<!DOCTYPE html>\n' + doc.outerHTML;
  }

  window.Markly = {
    setText: function (t) {
      window.__marklyLastText = t;
      render(t);
    },
    setTheme: setTheme,
    scrollTo: scrollTo,
    scrollToLine: scrollToLine,
    exportHTML: exportHTML
  };

  ensureMermaid('light');
})();
