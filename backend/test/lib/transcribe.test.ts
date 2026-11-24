import fc from 'fast-check';
import { describe, expect, it } from 'vitest';
import { alignSegments, alignTopics } from '../../src/crew/align';
import {
  TranscribeError,
  parseTranscribeResult,
  plainTranscript,
  reduceToLines,
  transcribeAudio,
  type TranscribeDeps,
  type TranscriptWord,
} from '../../src/lib/transcribe';

const resultJson = {
  results: {
    language_code: 'en-US',
    items: [
      { type: 'pronunciation', start_time: '0.40', end_time: '0.80', alternatives: [{ content: 'I' }] },
      { type: 'pronunciation', start_time: '0.80', end_time: '1.20', alternatives: [{ content: 'looked' }] },
      { type: 'pronunciation', start_time: '1.20', end_time: '1.60', alternatives: [{ content: 'today' }] },
      { type: 'punctuation', alternatives: [{ content: '.' }] },
      { type: 'pronunciation', start_time: '3.10', end_time: '3.50', alternatives: [{ content: 'Rent' }] },
      { type: 'pronunciation', start_time: '3.50', end_time: '3.90', alternatives: [{ content: 'is' }] },
      { type: 'pronunciation', start_time: '3.90', end_time: '4.50', alternatives: [{ content: '1150' }] },
    ],
  },
};

function fakes(opts: { statuses?: string[]; body?: string | undefined; failureReason?: string } = {}) {
  const sent: Array<{ name: string; input: Record<string, unknown> }> = [];
  const statuses = [...(opts.statuses ?? ['IN_PROGRESS', 'COMPLETED'])];
  let t = 0;
  const deps: TranscribeDeps = {
    bucket: 'media',
    transcribe: {
      send: async (cmd: { constructor: { name: string }; input: Record<string, unknown> }) => {
        sent.push({ name: cmd.constructor.name, input: cmd.input });
        if (cmd.constructor.name === 'GetTranscriptionJobCommand') {
          const status = statuses.shift() ?? 'IN_PROGRESS';
          return { TranscriptionJob: { TranscriptionJobStatus: status, FailureReason: opts.failureReason } };
        }
        return {};
      },
    } as never,
    s3: {
      send: async (cmd: { input: Record<string, unknown> }) => {
        sent.push({ name: 'GetObject', input: cmd.input });
        const body = 'body' in opts ? opts.body : JSON.stringify(resultJson);
        return { Body: body === undefined ? undefined : { transformToString: async () => body } };
      },
    } as never,
    sleep: async (ms) => void (t += ms),
    now: () => t,
    newSuffix: () => 'abc',
  };
  return { deps, sent, elapsed: () => t };
}

const req = { jobId: 'job_01', key: 'uploads/card_1/x.webm', mime: 'audio/webm', durationSec: 5 };

describe('parseTranscribeResult', () => {
  it('builds words with attached punctuation', () => {
    const { words, language } = parseTranscribeResult(resultJson);
    expect(language).toBe('en-US');
    expect(words.map((w) => w.text)).toEqual(['I', 'looked', 'today.', 'Rent', 'is', '1150']);
    expect(words[2]).toEqual({ text: 'today.', start: 1.2, end: 1.6 });
  });

  it('rejects unexpected shapes', () => {
    expect(() => parseTranscribeResult({ nope: true })).toThrow(TranscribeError);
  });
});

describe('transcribeAudio', () => {
  it.each([
    ['audio/webm', 'webm'],
    ['audio/mp4', 'mp4'],
    ['audio/m4a', 'mp4'],
    ['audio/webm;codecs=opus', 'webm'],
  ])('maps %s to MediaFormat %s', async (mime, format) => {
    const { deps, sent } = fakes();
    await transcribeAudio(deps, { ...req, mime });
    const start = sent.find((s) => s.name === 'StartTranscriptionJobCommand')!;
    expect(start.input.MediaFormat).toBe(format);
  });

  it('starts one job on the uploaded object with language detection and an output key in transcripts/', async () => {
    const { deps, sent } = fakes();
    await transcribeAudio(deps, req);
    const start = sent.find((s) => s.name === 'StartTranscriptionJobCommand')!.input;
    expect(start).toMatchObject({
      TranscriptionJobName: 'vesper-job_01-abc',
      Media: { MediaFileUri: 's3://media/uploads/card_1/x.webm' },
      IdentifyLanguage: true,
      OutputBucketName: 'media',
      OutputKey: 'transcripts/vesper-job_01-abc.json',
    });
    expect((start.LanguageOptions as string[]).length).toBeGreaterThan(1);
    expect(sent.find((s) => s.name === 'GetObject')!.input).toEqual({ Bucket: 'media', Key: 'transcripts/vesper-job_01-abc.json' });
  });

  it('polls until the job completes, then parses word timestamps', async () => {
    const { deps, sent, elapsed } = fakes({ statuses: ['IN_PROGRESS', 'IN_PROGRESS', 'COMPLETED'] });
    const t = await transcribeAudio(deps, req);
    expect(sent.filter((s) => s.name === 'GetTranscriptionJobCommand')).toHaveLength(3);
    expect(elapsed()).toBe(6000);
    expect(t.words).toHaveLength(6);
    expect(t.language).toBe('en-US');
    expect(t.durationSec).toBe(5); // the declared duration wins when it is longer than the last word
  });

  it('refuses media types Transcribe cannot take, before calling AWS', async () => {
    const { deps, sent } = fakes();
    await expect(transcribeAudio(deps, { ...req, mime: 'audio/aiff' })).rejects.toMatchObject({ code: 'unsupported_media' });
    expect(sent).toHaveLength(0);
  });

  it('reports a failed job with its reason', async () => {
    const { deps } = fakes({ statuses: ['FAILED'], failureReason: 'Unsupported codec' });
    await expect(transcribeAudio(deps, req)).rejects.toMatchObject({ code: 'job_failed', message: expect.stringContaining('Unsupported codec') });
  });

  it('times out instead of waiting forever', async () => {
    const { deps } = fakes({ statuses: Array(500).fill('IN_PROGRESS') });
    await expect(transcribeAudio({ ...deps, timeoutMs: 10_000 }, req)).rejects.toMatchObject({ code: 'timeout' });
  });

  it('fails on a missing or malformed result file', async () => {
    await expect(transcribeAudio(fakes({ body: undefined }).deps, req)).rejects.toMatchObject({ code: 'bad_result' });
    await expect(transcribeAudio(fakes({ body: '{not json' }).deps, req)).rejects.toMatchObject({ code: 'bad_result' });
  });

  it('copes with silence: no words, duration from the declared length', async () => {
    const { deps } = fakes({ body: JSON.stringify({ results: { items: [] } }) });
    expect(await transcribeAudio(deps, req)).toEqual({ words: [], durationSec: 5 });
  });
});

describe('reduceToLines', () => {
  const words = parseTranscribeResult(resultJson).words;

  it('breaks at sentence ends and pauses and stamps each line with its first word time', () => {
    expect(reduceToLines(words)).toBe('[0.4] I looked today.\n[3.1] Rent is 1150');
  });

  it('breaks long runs of words and never loses a word (property)', () => {
    fc.assert(
      fc.property(fc.array(fc.string({ minLength: 1, maxLength: 8 }).filter((s) => !/[\s.!?]/.test(s)), { minLength: 0, maxLength: 80 }), (texts) => {
        const w: TranscriptWord[] = texts.map((text, i) => ({ text, start: i * 0.3, end: i * 0.3 + 0.25 }));
        const out = reduceToLines(w, { maxWordsPerLine: 10 });
        const lines = out === '' ? [] : out.split('\n');
        expect(lines.length).toBe(Math.ceil(texts.length / 10));
        const rebuilt = lines.map((l) => l.replace(/^\[[\d.]+\] /, '')).join(' ');
        expect(rebuilt).toBe(texts.join(' '));
      }),
    );
  });

  it('plainTranscript joins the words', () => {
    expect(plainTranscript(words)).toBe('I looked today. Rent is 1150');
  });
});

describe('alignSegments (Medium output vs Transcribe words, +/- 1 s)', () => {
  const words = parseTranscribeResult(resultJson).words;

  it('snaps edges that are within a second of a word boundary', () => {
    const out = alignSegments([{ text: 'I looked today.', startSec: 0.1, endSec: 1.9 }], words, 5);
    expect(out).toEqual([{ text: 'I looked today.', startSec: 0.4, endSec: 1.6 }]);
  });

  it('keeps order, removes overlaps, clamps to the duration and drops empty or inverted segments', () => {
    const out = alignSegments(
      [
        { text: 'second', startSec: 3.0, endSec: 9 },
        { text: 'first', startSec: 0.5, endSec: 3.3 },
        { text: '  ', startSec: 1, endSec: 2 },
        { text: 'inverted', startSec: 4, endSec: 3 },
      ],
      words,
      5,
    );
    expect(out.map((s) => s.text)).toEqual(['first', 'second']);
    for (let i = 0; i < out.length; i++) {
      expect(out[i]!.startSec).toBeLessThan(out[i]!.endSec);
      expect(out[i]!.endSec).toBeLessThanOrEqual(5);
      if (i > 0) expect(out[i]!.startSec).toBeGreaterThanOrEqual(out[i - 1]!.endSec);
    }
  });

  it('always satisfies 0 <= start < end <= total and no overlap for arbitrary model output (property)', () => {
    fc.assert(
      fc.property(
        fc.array(fc.record({ text: fc.string({ minLength: 1 }), startSec: fc.double({ min: -5, max: 700, noNaN: true }), endSec: fc.double({ min: -5, max: 700, noNaN: true }) }), { maxLength: 30 }),
        (segments) => {
          const out = alignSegments(segments, words, 600);
          let prevEnd = 0;
          for (const s of out) {
            expect(s.startSec).toBeGreaterThanOrEqual(0);
            expect(s.startSec).toBeLessThan(s.endSec);
            expect(s.endSec).toBeLessThanOrEqual(600);
            expect(s.startSec).toBeGreaterThanOrEqual(prevEnd);
            prevEnd = s.endSec;
          }
        },
      ),
    );
  });
});

describe('alignTopics', () => {
  const words = parseTranscribeResult(resultJson).words;

  it('snaps to the nearest word start, sorts and removes duplicates and out-of-range topics', () => {
    const out = alignTopics(
      [
        { title: 'Rent', boundarySec: 3.0 },
        { title: 'Intro', boundarySec: 0.2 },
        { title: 'Dup', boundarySec: 3.2 },
        { title: 'Past the end', boundarySec: 99 },
        { title: ' ', boundarySec: 1 },
      ],
      words,
      5,
    );
    expect(out).toEqual([
      { title: 'Intro', boundarySec: 0.4 },
      { title: 'Rent', boundarySec: 3.1 },
    ]);
  });
});
