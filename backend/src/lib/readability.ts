// Readability-style text snapshot of an HTML page, with no DOM and no native dependency.
// htmlparser2 streams the document (linear time), and we keep readable blocks only: main/article
// content when present, minus navigation, footers, forms, ads and link farms.
import { Parser } from 'htmlparser2';

export interface PageSnapshot {
  title?: string;
  description?: string;
  /** Clean text, blocks separated by a blank line, at most `maxChars`. */
  text: string;
  faviconUrl?: string;
  previewImageUrl?: string;
  lang?: string;
}

export const SNAPSHOT_MAX_CHARS = 12_000;
const COLLECT_LIMIT = 250_000;

const DROPPED = new Set(['script', 'style', 'noscript', 'template', 'svg', 'iframe', 'canvas', 'object', 'embed', 'select', 'button', 'head']);
const CHROME = new Set(['nav', 'footer', 'aside', 'form', 'menu', 'dialog']);
const BLOCKS = new Set([
  'p', 'div', 'section', 'article', 'main', 'li', 'ul', 'ol', 'blockquote', 'pre', 'tr', 'table', 'header',
  'footer', 'figure', 'figcaption', 'dd', 'dt', 'dl', 'hr', 'br', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'details', 'summary', 'address',
]);
const HEADINGS = new Set(['h1', 'h2', 'h3', 'h4', 'h5', 'h6']);
const CHROME_HINT = /(^|[\s_-])(cookie|consent|sidebar|breadcrumb|newsletter|share|social|comments?|advert|popup|modal|promo)([\s_-]|$)/i;
const CHROME_ROLES = new Set(['navigation', 'banner', 'contentinfo', 'complementary', 'search', 'dialog']);

interface Block {
  text: string;
  linkChars: number;
  heading: boolean;
  item: boolean;
  inMain: boolean;
}

function resolveHttp(href: string | undefined, base: string): string | undefined {
  if (!href) return undefined;
  try {
    const u = new URL(href.trim(), base);
    return u.protocol === 'http:' || u.protocol === 'https:' ? u.toString() : undefined;
  } catch {
    return undefined;
  }
}

const collapse = (s: string) => s.replace(/\s+/g, ' ').trim();

export function extractSnapshot(html: string, baseUrl: string, maxChars = SNAPSHOT_MAX_CHARS): PageSnapshot {
  const blocks: Block[] = [];
  const meta = new Map<string, string>();
  let title = '';
  let favicon: string | undefined;
  let lang: string | undefined;
  let firstH1 = '';

  const stack: Array<{ name: string; dropped: boolean; chrome: boolean; main: boolean; link: boolean; pre: boolean }> = [];
  let droppedDepth = 0;
  let chromeDepth = 0;
  let mainDepth = 0;
  let linkDepth = 0;
  let preDepth = 0;
  let inTitle = false;
  let collected = 0;
  let cur: Block = { text: '', linkChars: 0, heading: false, item: false, inMain: false };

  const flush = () => {
    const text = collapse(cur.text);
    if (text) {
      blocks.push({ ...cur, text });
      collected += text.length;
    }
    cur = { text: '', linkChars: 0, heading: false, item: false, inMain: false };
  };

  const parser = new Parser(
    {
      onopentag(name, attrs) {
        if (name === 'html' && attrs.lang) lang = attrs.lang.slice(0, 16);
        if (name === 'title') inTitle = true;
        if (name === 'meta') {
          const key = (attrs.property ?? attrs.name ?? '').toLowerCase();
          if (key && attrs.content && !meta.has(key)) meta.set(key, attrs.content);
        }
        if (name === 'link' && !favicon && /(^|\s)(shortcut icon|icon|apple-touch-icon)(\s|$)/i.test(attrs.rel ?? '')) {
          favicon = attrs.href;
        }
        const role = (attrs.role ?? '').toLowerCase();
        const hint = `${attrs.class ?? ''} ${attrs.id ?? ''}`;
        const frame = {
          name,
          dropped: DROPPED.has(name) || attrs.hidden !== undefined || attrs['aria-hidden'] === 'true',
          chrome: CHROME.has(name) || CHROME_ROLES.has(role) || (hint.trim() !== '' && CHROME_HINT.test(hint)),
          main: name === 'article' || name === 'main' || role === 'main',
          link: name === 'a',
          pre: name === 'pre',
        };
        // Void elements never get a close tag: do not push them.
        if (name === 'br' || name === 'hr' || name === 'img' || name === 'meta' || name === 'link' || name === 'input') {
          if (name === 'br' || name === 'hr') flush();
          return;
        }
        if (BLOCKS.has(name)) flush();
        stack.push(frame);
        if (frame.dropped) droppedDepth++;
        if (frame.chrome) chromeDepth++;
        if (frame.main) mainDepth++;
        if (frame.link) linkDepth++;
        if (frame.pre) preDepth++;
      },
      ontext(text) {
        if (inTitle) {
          title += text;
          return;
        }
        if (droppedDepth > 0 || chromeDepth > 0 || collected > COLLECT_LIMIT) return;
        if (cur.text === '') {
          const top = stack[stack.length - 1]?.name ?? '';
          cur.inMain = mainDepth > 0;
          cur.heading = HEADINGS.has(top) || stack.some((f) => HEADINGS.has(f.name));
          cur.item = stack.some((f) => f.name === 'li');
        }
        cur.text += preDepth > 0 ? text : text.replace(/\s+/g, ' ');
        if (linkDepth > 0) cur.linkChars += text.trim().length;
      },
      onclosetag(name) {
        if (name === 'title') inTitle = false;
        // Pop to the matching frame (tolerates unclosed tags in sloppy HTML).
        let i = stack.length - 1;
        while (i >= 0 && stack[i]!.name !== name) i--;
        if (i < 0) {
          if (BLOCKS.has(name)) flush();
          return;
        }
        while (stack.length > i) {
          const frame = stack.pop()!;
          if (BLOCKS.has(frame.name)) flush();
          if (frame.dropped) droppedDepth--;
          if (frame.chrome) chromeDepth--;
          if (frame.main) mainDepth--;
          if (frame.link) linkDepth--;
          if (frame.pre) preDepth--;
        }
      },
    },
    { decodeEntities: true, lowerCaseTags: true, lowerCaseAttributeNames: true },
  );
  parser.write(html);
  parser.end();
  flush();

  const h1 = blocks.find((b) => b.heading && b.text.length > 0);
  firstH1 = h1?.text ?? '';

  // Prefer content inside <main>/<article> when it is substantial.
  const mainBlocks = blocks.filter((b) => b.inMain);
  const mainChars = mainBlocks.reduce((n, b) => n + b.text.length, 0);
  const pool = mainChars >= 400 ? mainBlocks : blocks;

  const kept: Block[] = [];
  for (const b of pool) {
    const linkDensity = b.text.length === 0 ? 0 : b.linkChars / b.text.length;
    if (linkDensity > 0.6 && b.text.length < 160) continue; // menus and link lists
    const sentenceLike = /[.!?:;…。]/.test(b.text) || b.text.length >= 60;
    if (!b.heading && !b.item && !sentenceLike) continue; // "Share", "Menu", "Sign in"
    if (b.text.length < 3) continue;
    if (kept.length > 0 && kept[kept.length - 1]!.text === b.text) continue;
    kept.push(b);
  }

  const paragraphs = kept.map((b) => (b.item && !b.heading ? `- ${b.text}` : b.text));
  let text = paragraphs.join('\n\n');
  if (text.length > maxChars) {
    const cut = text.lastIndexOf('\n\n', maxChars);
    text = text.slice(0, cut > maxChars * 0.5 ? cut : maxChars).trimEnd();
  }

  const clean = (s: string | undefined, max: number) => {
    const v = s ? collapse(s) : '';
    return v ? v.slice(0, max) : undefined;
  };
  const snapshot: PageSnapshot = { text };
  const t = clean(title, 300) ?? clean(meta.get('og:title'), 300) ?? clean(firstH1, 300);
  if (t) snapshot.title = t;
  const description = clean(meta.get('og:description') ?? meta.get('description'), 500);
  if (description) snapshot.description = description;
  const icon = resolveHttp(favicon, baseUrl) ?? resolveHttp('/favicon.ico', baseUrl);
  if (icon) snapshot.faviconUrl = icon;
  const preview = resolveHttp(meta.get('og:image') ?? meta.get('twitter:image'), baseUrl);
  if (preview) snapshot.previewImageUrl = preview;
  if (lang) snapshot.lang = lang;
  return snapshot;
}

/** Plain-text pages need no parsing: just normalize and cut. */
export function snapshotFromPlainText(text: string, baseUrl: string, maxChars = SNAPSHOT_MAX_CHARS): PageSnapshot {
  const normalized = text.replace(/\r\n/g, '\n').replace(/[ \t]+/g, ' ').replace(/\n{3,}/g, '\n\n').trim();
  const icon = resolveHttp('/favicon.ico', baseUrl);
  return { text: normalized.slice(0, maxChars), ...(icon ? { faviconUrl: icon } : {}) };
}
