// Test builds talk to this address (--dart-define=API_URL=http://localhost:4422). Nothing has to listen there:
// the tests answer inside the browser. E2E_BASE is only for the read-only @live tests.
const APP = process.env.E2E_BASE || 'http://localhost:4421';
const API = 'http://localhost:4422';

// The browser cannot look up any other host, so a request that a test does not foresee still cannot leave.
// Every script that opens the app must launch with these.
const LAUNCH_ARGS = [
  `--host-resolver-rules=MAP * ~NOTFOUND , EXCLUDE ${new URL(APP).hostname}`,
  '--use-fake-device-for-media-stream',
  '--use-fake-ui-for-media-stream',
];

const { test: base, expect } = require('@playwright/test');

const CORS = { 'access-control-allow-origin': '*', 'access-control-allow-headers': '*', 'access-control-allow-methods': '*' };

// A made-up token: the app only reads `exp` (in seconds).
const tokenUntil = exp => ['{"alg":"HS256"}', JSON.stringify({ sub: '1', exp }), 'x']
  .map(part => Buffer.from(part).toString('base64url')).join('.');
const TOKEN = tokenUntil(4102444800); // 2100

const USER = { id: 1, nom: 'Ada Prova', email: 'ada@example.test', data_creacio: '2026-01-10T10:00:00', url_foto: null };
const CATEGORY = { id: 1, nom: 'Programació', descripcio: 'Preguntes de prova' };
const QUESTION = { id: 1, text_pregunta: 'Què és una API?', id_categoria: 1 };
const METRICS = {
  transcript: 'Una API és un contracte entre dos programes.',
  audio_metrics: { duration_total: 60, active_speech_time: 48, confidence_index: { score: 0.7 }, communication_rhythm_wpm: 140 },
  text_metrics: {
    question_alignment: 0.8, discourse_coherence: { global_coherence: 0.7 }, information_density: 0.6,
    specificity_index: 0.65, lexical_richness: 0.55,
  },
  video_metrics: { emotion_distribution: { positive: 30, neutral: 60, tense: 10 }, dominant_emotion: 'neutral', emotional_stability: 0.2 },
  llm_feedback: 'Resposta clara; afegeix un exemple concret.',
  answer_quality_score: 0.75,
};
const SESSION = {
  id: 7, id_usuari: 1, id_pregunta: 1, data_hora: '2026-02-01T09:30:00', url_video: null, url_informe_pdf: null,
  estat_proces: 'completat', metriques: METRICS,
};

// The API of one account, with a session by default. `newAccount` has none; `status` maps "METHOD /path" to an
// error status that replaces the normal answer.
const account = ({ newAccount = false, status = {} } = {}) => ({
  answer: request => {
    const method = request.method(), path = new URL(request.url()).pathname, call = `${method} ${path}`;
    if (status[call]) return { status: status[call], json: { detail: 'no' } };
    switch (call) {
      case 'POST /auth/login': return { json: { access_token: TOKEN, token_type: 'bearer' } };
      case 'POST /auth/register': return { status: 201, json: USER };
      case 'GET /usuarios/me':
      case 'PATCH /usuarios/1':
      case 'POST /usuarios/me/foto': return { json: USER };
      case 'GET /categorias': return { json: [CATEGORY] };
      case 'GET /preguntas': return { json: [QUESTION] };
      case 'GET /preguntas/random': return { json: QUESTION };
      case 'GET /entrevistas/me': return { json: newAccount ? [] : [SESSION] };
      case 'GET /entrevistas/7': return { json: SESSION };
      case 'GET /entrevistas/7/informe': return { json: { id_entrevista: 7, estat_proces: 'completat', metriques: METRICS } };
      case 'POST /analyze': return { status: 202, json: { message: 'ok', id_entrevista: 7, estat_proces: 'processant' } };
      default: return { status: 404, json: { detail: 'not mocked' } };
    }
  },
});

// Starts the browser as a visitor who is already signed in and has seen the home tutorial. Runs once per tab, so a
// reload keeps whatever the app has stored since.
const signIn = (context, token = TOKEN) => context.addInitScript(token => {
  if (sessionStorage.getItem('seeded')) return;
  sessionStorage.setItem('seeded', '1');
  localStorage.setItem('flutter.auth_token', JSON.stringify(token));
  localStorage.setItem('flutter.home_onboarding_shown', 'true');
}, token);

// The headless shell draws in software: on a busy machine the first frame can take far longer than any later
// step. It has a limit of its own, so that a slow start does not fail a test about something else.
const START_TIMEOUT = 90_000;
const startApp = async (page, path) => {
  await page.goto(path);
  await page.locator('#loading').waitFor({ state: 'detached', timeout: START_TIMEOUT });
};

// The app turns its accessibility tree on by itself, so opening it needs nothing more.
const openApp = startApp;

// Two pictures of the page, or of `clip` of it, five seconds apart.
const moves = async (page, clip) => {
  const first = await page.screenshot({ clip });
  await page.waitForTimeout(5000);
  return !first.equals(await page.screenshot({ clip }));
};

const test = base.extend({
  // The API's answers: test.use({ api: { answer: request => ({ json, status }) } })
  api: [{ answer: () => ({ json: [] }) }, { option: true }],

  // `outside` lists the hosts asked besides the app and the test API. Every test fails if it is not empty at the end.
  outside: async ({}, use) => { await use(new Set()); },
  apiCalls: async ({}, use) => { await use([]); },
  context: async ({ context, outside, apiCalls, api }, use) => {
    await context.route(url => /^https?:$/.test(url.protocol) && url.origin !== new URL(APP).origin, async route => {
      const request = route.request(), url = new URL(request.url());
      if (url.origin !== API) { outside.add(url.host); return route.abort(); }
      if (request.method() === 'OPTIONS') return route.fulfill({ status: 204, headers: CORS });
      apiCalls.push(`${request.method()} ${url.pathname}`);
      return route.fulfill({ headers: CORS, ...api.answer(request) });
    });
    await use(context);
    expect([...outside], 'hosts asked besides the app and the test API').toEqual([]);
  },
});

module.exports = { APP, API, LAUNCH_ARGS, TOKEN, tokenUntil, account, signIn, startApp, openApp, moves, test, expect };
