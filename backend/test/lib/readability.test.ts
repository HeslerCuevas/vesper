import { describe, expect, it } from 'vitest';
import { snapshotLink, snapshotLinks } from '../../src/lib/links';
import { extractSnapshot, snapshotFromPlainText } from '../../src/lib/readability';
import type { SafeFetch } from '../../src/lib/ssrf-fetch';
import { SsrfError } from '../../src/lib/ssrf-fetch';

const article = `<!doctype html><html lang="es"><head>
<title>  Cómo elegir un apartamento | Blog  </title>
<meta property="og:description" content="Una guía corta.">
<meta property="og:image" content="/img/cover.jpg">
<link rel="shortcut icon" href="/static/fav.png">
<script>var tracking = "do not include me";</script><style>.x{color:red}</style></head>
<body>
<nav><a href="/">Home</a> <a href="/blog">Blog</a> <a href="/about">About</a></nav>
<header><div class="logo">Acme Blog</div></header>
<main><article>
<h1>Cómo elegir un apartamento</h1>
<p>Elegir un apartamento en Santo Domingo depende del presupuesto, la zona y el contrato. Empieza por fijar un máximo mensual realista &amp; respétalo.</p>
<ul><li>Visita de día y de noche</li><li>Pregunta por el depósito</li></ul>
<p>Compara al menos tres opciones antes de decidir, porque los precios cambian mucho entre barrios cercanos y las condiciones también.</p>
<div class="share-buttons">Share on Twitter Facebook</div>
<p>Share</p>
<aside>Artículos relacionados: <a href="/a">uno</a> <a href="/b">dos</a></aside>
<form><label>Suscríbete</label><input name="email"><button>Enviar</button></form>
</article></main>
<footer><p>© 2026 Acme. Todos los derechos reservados.</p></footer>
<script>document.write("injected")</script>
</body></html>`;

describe('extractSnapshot', () => {
  const snap = extractSnapshot(article, 'https://blog.example.com/posts/1');

  it('reads title, description, language, favicon and preview image', () => {
    expect(snap.title).toBe('Cómo elegir un apartamento | Blog');
    expect(snap.description).toBe('Una guía corta.');
    expect(snap.lang).toBe('es');
    expect(snap.faviconUrl).toBe('https://blog.example.com/static/fav.png');
    expect(snap.previewImageUrl).toBe('https://blog.example.com/img/cover.jpg');
  });

  it('keeps the article body and list items, decoded', () => {
    expect(snap.text).toContain('Elegir un apartamento en Santo Domingo');
    expect(snap.text).toContain('máximo mensual realista & respétalo');
    expect(snap.text).toContain('- Visita de día y de noche');
    expect(snap.text).toContain('Compara al menos tres opciones');
    expect(snap.text).toContain('Cómo elegir un apartamento');
  });

  it('drops scripts, styles, navigation, forms, footers, asides and share chrome', () => {
    for (const junk of ['tracking', 'color:red', 'Home', 'Suscríbete', 'Enviar', 'Todos los derechos', 'Artículos relacionados', 'Twitter', 'injected', 'Acme Blog']) {
      expect(snap.text, junk).not.toContain(junk);
    }
    expect(snap.text).not.toMatch(/^Share$/m);
  });

  it('separates blocks with a blank line', () => {
    expect(snap.text.split('\n\n').length).toBeGreaterThanOrEqual(4);
  });

  it('truncates to the limit on a paragraph boundary', () => {
    const para = (i: number) => `<p>${`Sentence number ${i} says something useful. `.repeat(8)}</p>`;
    const html = `<html><body><main>${Array.from({ length: 80 }, (_, i) => para(i)).join('')}</main></body></html>`;
    const out = extractSnapshot(html, 'https://x.example.com/', 12_000);
    expect(out.text.length).toBeLessThanOrEqual(12_000);
    expect(out.text.length).toBeGreaterThan(9_000);
    expect(out.text.endsWith('.')).toBe(true);
  });

  it('falls back to the whole body when there is no main or article', () => {
    const out = extractSnapshot('<html><body><div><p>A plain page with a single paragraph that is long enough to keep.</p></div></body></html>', 'https://x.example.com/');
    expect(out.text).toContain('single paragraph');
    expect(out.faviconUrl).toBe('https://x.example.com/favicon.ico');
  });

  it('survives hostile and malformed HTML in linear time', () => {
    const nasty = `<html><body>${'<div><p>'.repeat(20_000)}text${'<a href="x'.repeat(5_000)}</body>`;
    const started = Date.now();
    const out = extractSnapshot(nasty, 'https://x.example.com/');
    expect(Date.now() - started).toBeLessThan(2000);
    expect(typeof out.text).toBe('string');
  });

  it('never returns non-http URLs for favicon or preview', () => {
    const out = extractSnapshot(
      '<html><head><link rel="icon" href="javascript:alert(1)"><meta property="og:image" content="data:image/png;base64,AAAA"></head><body><p>Body text that is long enough to count as content.</p></body></html>',
      'https://x.example.com/a/b',
    );
    expect(out.faviconUrl).toBe('https://x.example.com/favicon.ico');
    expect(out.previewImageUrl).toBeUndefined();
  });
});

describe('snapshotFromPlainText', () => {
  it('normalizes whitespace and cuts', () => {
    const s = snapshotFromPlainText('a \t b\r\n\r\n\r\n\r\nc', 'https://x.example.com/');
    expect(s.text).toBe('a b\n\nc');
  });
});

describe('snapshotLink(s)', () => {
  const page = (text: string, contentType: 'text/html' | 'text/plain' | 'application/pdf' = 'text/html') =>
    (async (url: string) => ({
      url,
      finalUrl: url,
      status: 200,
      contentType,
      ...(contentType === 'application/pdf' ? {} : { text }),
      truncated: false,
      redirects: 0,
    })) as SafeFetch;

  it('turns a fetched page into a snapshot', async () => {
    const s = await snapshotLink(page('<html><head><title>T</title></head><body><p>Hello readable world, this is content.</p></body></html>'), 'https://x.example.com/');
    expect(s.title).toBe('T');
    expect(s.text).toContain('Hello readable world');
    expect(s.error).toBeUndefined();
  });

  it('keeps PDFs as a link without text', async () => {
    const s = await snapshotLink(page('', 'application/pdf'), 'https://x.example.com/a.pdf');
    expect(s).toMatchObject({ text: '', contentType: 'application/pdf' });
  });

  it('records the error code instead of throwing', async () => {
    const failing = (async () => {
      throw new SsrfError('blocked_address', 'no');
    }) as unknown as SafeFetch;
    expect(await snapshotLink(failing, 'http://10.0.0.1/')).toEqual({ url: 'http://10.0.0.1/', text: '', error: 'blocked_address' });
  });

  it('keeps input order under bounded concurrency', async () => {
    const urls = Array.from({ length: 8 }, (_, i) => `https://x.example.com/${i}`);
    const slowFirst = (async (url: string) => {
      await new Promise((r) => setTimeout(r, url.endsWith('/0') ? 30 : 1));
      return { url, finalUrl: url, status: 200, contentType: 'text/plain', text: url, truncated: false, redirects: 0 };
    }) as unknown as SafeFetch;
    const out = await snapshotLinks(slowFirst, urls, 3);
    expect(out.map((o) => o.url)).toEqual(urls);
  });
});
