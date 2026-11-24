// Fetch + readability for every captured URL (Archivist input). A failing link never throws:
// the memory keeps the URL and the card simply has no snapshot for it.
import { extractSnapshot, snapshotFromPlainText, SNAPSHOT_MAX_CHARS } from './readability';
import { SsrfError, type SafeFetch, type SsrfErrorCode } from './ssrf-fetch';

export interface LinkSnapshot {
  url: string;
  finalUrl?: string;
  title?: string;
  description?: string;
  /** Clean text, at most 12,000 characters. Empty for PDFs and failed fetches. */
  text: string;
  faviconUrl?: string;
  previewImageUrl?: string;
  contentType?: string;
  error?: SsrfErrorCode;
}

export async function snapshotLink(safeFetch: SafeFetch, url: string): Promise<LinkSnapshot> {
  try {
    const page = await safeFetch(url);
    if (page.contentType === 'application/pdf') {
      return { url, finalUrl: page.finalUrl, text: '', contentType: page.contentType };
    }
    const html = page.text ?? '';
    const snap =
      page.contentType === 'text/html'
        ? extractSnapshot(html, page.finalUrl, SNAPSHOT_MAX_CHARS)
        : snapshotFromPlainText(html, page.finalUrl, SNAPSHOT_MAX_CHARS);
    return { url, finalUrl: page.finalUrl, contentType: page.contentType, ...snap };
  } catch (err) {
    return { url, text: '', error: err instanceof SsrfError ? err.code : 'network' };
  }
}

/** Fetches links with bounded concurrency, preserving input order. */
export async function snapshotLinks(safeFetch: SafeFetch, urls: readonly string[], concurrency = 3): Promise<LinkSnapshot[]> {
  const results: LinkSnapshot[] = new Array(urls.length);
  let next = 0;
  const worker = async () => {
    while (next < urls.length) {
      const i = next++;
      results[i] = await snapshotLink(safeFetch, urls[i]!);
    }
  };
  await Promise.all(Array.from({ length: Math.min(concurrency, urls.length) }, worker));
  return results;
}
