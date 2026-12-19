// ==UserScript==
// @name         Highlight and tidy plain code blocks
// @namespace    local
// @version      1.1.0
// @description  Adds syntax highlighting to code blocks that have none and cleans up their indentation
// @match        https://pkg.go.dev/*
// @match        https://go.dev/*
// @match        https://go-patterns.dev/*
// @require      https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/highlight.min.js
// @resource     lightTheme https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/github.min.css
// @resource     darkTheme  https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/github-dark.min.css
// @grant        GM_getResourceText
// @grant        GM_addStyle
// @run-at       document-idle
// ==/UserScript==

// To use it on more sites, add more @match lines above,
// e.g.  // @match  https://docs.example.com/*

(() => {
  'use strict';

  // Language to use per site when a block doesn't say which language it is.
  // Sites not listed here use auto-detection.
  const SITE_LANGUAGE = {
    'pkg.go.dev': 'go',
    'go.dev': 'go',
    'go-patterns.dev': 'go',
  };

  // Auto-detection confidence needed before colouring a block.
  // Raise it if plain text or terminal output gets coloured by mistake.
  const MIN_AUTO_RELEVANCE = 7;

  // Language labels that mean "the site didn't say": treated as no language.
  const NO_LANGUAGE = new Set(['plaintext', 'text', 'txt', 'plain', 'none', 'nohighlight']);

  // Colour theme: GitHub light, or GitHub dark when the system is in dark mode.
  GM_addStyle(GM_getResourceText('lightTheme'));
  GM_addStyle(`@media (prefers-color-scheme: dark) { ${GM_getResourceText('darkTheme')} }`);
  // Keep the site's own background, padding and font; only add colours.
  GM_addStyle(`
    pre code.hljs, pre.hljs {
      background: transparent !important;
      padding: 0 !important;
      overflow: visible !important;
    }
  `);

  const siteLanguage = SITE_LANGUAGE[location.hostname];

  // Use the language the site declares (class="language-go", "lang-go"), if any.
  function declaredLanguage(el) {
    const classes = `${el.className} ${el.parentElement?.className || ''}`;
    for (const match of classes.matchAll(/\blang(?:uage)?-([\w+#-]+)/g)) {
      const name = match[1].toLowerCase();
      if (!NO_LANGUAGE.has(name) && hljs.getLanguage(name)) return name;
    }
    return null;
  }

  // Clean up layout without changing the code itself:
  // - removes blank lines at the start and end
  // - removes indentation shared by every line (blocks indented as a whole)
  // - removes trailing spaces at line ends
  // Tabs inside the code are kept; the Stylus style sets their width.
  function tidy(text) {
    let lines = text.replace(/\r\n?/g, '\n').split('\n').map((l) => l.trimEnd());
    while (lines.length && !lines[0]) lines.shift();
    while (lines.length && !lines[lines.length - 1]) lines.pop();

    const indents = lines.filter(Boolean).map((l) => l.match(/^[ \t]*/)[0]);
    let common = indents[0] || '';
    for (const indent of indents) {
      while (common && !indent.startsWith(common)) common = common.slice(0, -1);
    }
    if (common) lines = lines.map((l) => (l ? l.slice(common.length) : l));

    return lines.join('\n');
  }

  function process(pre) {
    if (pre.dataset.autoHl) return;
    pre.dataset.autoHl = 'done';

    // Skip editors and blocks that are already highlighted.
    if (pre.closest('.hljs, .shiki, .CodeMirror, .cm-editor, .monaco-editor, .ace_editor')) return;

    const target = pre.querySelector(':scope > code') || pre;

    // Skip blocks that already contain markup: existing colours, or links
    // to other docs (rewriting the block would remove those links).
    if (target.children.length > 0) return;

    const original = target.textContent;
    if (!original.trim()) return;
    const text = tidy(original);

    const language = declaredLanguage(target) || siteLanguage;
    let result = null;
    if (language) {
      result = hljs.highlight(text, { language, ignoreIllegals: true });
    } else {
      const guess = hljs.highlightAuto(text);
      if (guess.relevance >= MIN_AUTO_RELEVANCE) result = guess;
    }

    if (result) {
      // highlight.js escapes the text, so this is safe to insert.
      target.innerHTML = result.value;
      target.classList.add('hljs');
    } else if (text !== original) {
      target.textContent = text; // not highlighted, but still tidied
    }
  }

  const processAll = (root) => root.querySelectorAll('pre').forEach(process);

  processAll(document);

  // Also handle code that the page loads later (tabs, expanders, client-side navigation).
  new MutationObserver((mutations) => {
    for (const mutation of mutations) {
      for (const node of mutation.addedNodes) {
        if (node.nodeType !== Node.ELEMENT_NODE) continue;
        if (node.matches('pre')) process(node);
        else processAll(node);
      }
    }
  }).observe(document.body, { childList: true, subtree: true });
})();
