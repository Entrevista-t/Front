// Camera errors, sending again, and leaving a recording. The camera is the browser's fake one.
const { APP, TOKEN, account, signIn, startApp, test, expect } = require('./fixtures');

test.use({ viewport: { width: 1366, height: 768 }, api: account() });

const INTERVIEW = '/interview/1?name=Programaci%C3%B3';
const DISCARD = 'Vols sortir sense enviar-la?';
const button = (page, name) => page.getByRole('button', { name });
const heading = (page, name) => page.getByRole('heading', { name });

test.beforeEach(async ({ context }) => {
  await signIn(context);
  await context.addInitScript(() => {
    localStorage.setItem('flutter.interview_onboarding_shown', 'true');
    window.tracks = [];
    const real = navigator.mediaDevices.getUserMedia.bind(navigator.mediaDevices);
    navigator.mediaDevices.getUserMedia = async constraints => {
      const stream = await real(constraints);
      window.tracks.push(...stream.getTracks());
      return stream;
    };
  });
});

const liveTracks = page => page.evaluate(() => window.tracks.filter(track => track.readyState !== 'ended').length);
// What the browser would do when the tab is closed: ask, or not.
const asksOnClose = page => page.evaluate(() => {
  const event = new Event('beforeunload', { cancelable: true });
  window.dispatchEvent(event);
  return event.defaultPrevented;
});
const goTo = (page, address) => page.evaluate(to => { location.hash = to; }, address);

const record = async page => {
  await button(page, 'Comença a gravar').click();
  await expect(button(page, 'Atura i envia')).toBeVisible();
  await page.waitForTimeout(1000); // something to record
};

for (const [method, error, title] of [
  ['getUserMedia', 'NotAllowedError', 'Cal accés a la càmera i al micròfon'],
  ['getUserMedia', 'NotFoundError', 'No s’ha trobat cap càmera'],
  ['getUserMedia', 'NotReadableError', 'No s’ha trobat cap càmera'],
  ['getUserMedia', 'AbortError', 'No s’ha pogut començar la gravació'],
  ['enumerateDevices', 'NotAllowedError', 'Cal accés a la càmera i al micròfon'],
  ['enumerateDevices', 'NotFoundError', 'No s’ha trobat cap càmera'],
  ['enumerateDevices', 'NotReadableError', 'No s’ha trobat cap càmera'],
]) {
  test(`${method} failing with ${error} shows its page, and retry keeps the question`, async ({ page, apiCalls }) => {
    await page.addInitScript(([method, error]) => {
      window.broken = true;
      const real = navigator.mediaDevices[method].bind(navigator.mediaDevices);
      navigator.mediaDevices[method] = (...args) =>
        window.broken ? Promise.reject(new DOMException('broken', error)) : real(...args);
    }, [method, error]);
    await startApp(page, `/#${INTERVIEW}`);
    await expect(heading(page, title)).toBeVisible();
    await page.evaluate(() => { window.broken = false; });
    await button(page, 'Torna-ho a provar').click();
    await expect(button(page, 'Comença a gravar')).toBeEnabled();
    expect(apiCalls.filter(call => call === 'GET /preguntas/random')).toHaveLength(1);
  });
}

test('a failed upload keeps the recording and sends the same one again', async ({ page }) => {
  test.slow();
  const uploads = [];
  await page.route('**/analyze', async route => {
    if (route.request().method() !== 'POST') return route.fallback();
    uploads.push(route.request().postDataBuffer());
    if (uploads.length > 1) return route.fallback();
    return route.fulfill({ status: 500, headers: { 'access-control-allow-origin': '*' }, json: {} });
  });
  await startApp(page, `/#${INTERVIEW}`);
  await record(page);
  await button(page, 'Atura i envia').click();
  await expect(heading(page, 'No s’ha pogut enviar la resposta')).toBeVisible();
  expect(await asksOnClose(page)).toBe(true);

  // Leaving asks first, and staying keeps the recording.
  await button(page, 'Torna a l’inici').click();
  await expect(page.getByText(DISCARD)).toBeAttached();
  await button(page, 'Queda’t aquí').click();
  await expect(page.getByText(DISCARD)).toHaveCount(0);

  await button(page, 'Torna a enviar').click();
  await expect(page).toHaveURL(`${APP}/#/report-sent/7`);
  expect(uploads).toHaveLength(2);
  expect(uploads[1].length).toBe(uploads[0].length);
  expect(await asksOnClose(page)).toBe(false);
});

// The visitor asks to leave while the upload is on its way, and it ends before the answer.
const leaves = {
  'browser back': page => page.goBack({ waitUntil: 'commit' }),
  'a demo address': page => goTo(page, '/demo/home'),
};
const answerDuringUpload = async (page, leave, ends) => {
  let release;
  await page.route('**/analyze', async route => {
    if (route.request().method() === 'POST') await new Promise(done => { release = done; });
    await route.fallback();
  });
  await startApp(page, '/#/home');
  await goTo(page, INTERVIEW);
  await record(page);
  await button(page, 'Atura i envia').click();
  await expect.poll(() => !!release).toBe(true);
  await leave(page);
  await expect(page.getByText(DISCARD)).toBeAttached();
  release();
  await expect(page).toHaveURL(`${APP}/#${ends}`);
  await expect(page.getByText(DISCARD)).toHaveCount(0);
  // Nothing comes after it.
  await page.waitForTimeout(2000);
  await expect(page).toHaveURL(`${APP}/#${ends}`);
};

for (const [name, leave] of Object.entries(leaves)) {
  test(`an upload that ends while ${name} is being asked about goes on to the sent screen`, async ({ page }) => {
    test.slow();
    await answerDuringUpload(page, leave, '/report-sent/7');
  });
}

// The camera plugin tells nobody about a recorder that dies; stopping it is what finds out.
test('a recorder that died while recording shows its own page and sends nothing', async ({ page, apiCalls }) => {
  await page.addInitScript(() => {
    const Real = window.MediaRecorder;
    window.MediaRecorder = class extends Real {
      constructor(...args) { super(...args); window.recorder = this; }
    };
  });
  await startApp(page, `/#${INTERVIEW}`);
  await record(page);
  await page.evaluate(() => {
    window.recorder.stop(); // as a browser does after an error
    window.recorder.dispatchEvent(new ErrorEvent('error', { message: 'broken' }));
  });
  await button(page, 'Atura i envia').click();
  await expect(heading(page, 'No s’ha pogut començar la gravació')).toBeVisible();
  await expect.poll(() => liveTracks(page)).toBe(0);
  expect(await asksOnClose(page)).toBe(false);
  await button(page, 'Torna-ho a provar').click();
  await record(page);
  expect(apiCalls).not.toContain('POST /analyze');
});

test.describe('with a refused token', () => {
  test.use({ api: account({ status: { 'POST /analyze': 401 } }) });

  test('an upload signs out without asking to stay', async ({ page }) => {
    test.slow();
    await startApp(page, `/#${INTERVIEW}`);
    await record(page);
    await button(page, 'Atura i envia').click();
    await expect(page.getByText('S’ha tancat la sessió: la resposta no s’ha enviat').first()).toBeAttached();
    await expect(page).toHaveURL(`${APP}/#/landing`);
    await expect(page.getByText(DISCARD)).toHaveCount(0);
    expect(await page.evaluate(() => localStorage.getItem('flutter.auth_token'))).toBeNull();
  });

  for (const [name, leave] of Object.entries(leaves)) {
    test(`a refused upload signs out although ${name} is being asked about`, async ({ page }) => {
      test.slow();
      await answerDuringUpload(page, leave, '/landing');
      expect(await page.evaluate(() => localStorage.getItem('flutter.auth_token'))).toBeNull();
    });
  }
});

test('browser back during a recording asks, and leaving releases the camera', async ({ page, apiCalls }) => {
  test.slow();
  await startApp(page, '/#/home');
  await goTo(page, INTERVIEW);
  await expect(button(page, 'Comença a gravar')).toBeEnabled();
  expect(await asksOnClose(page)).toBe(false);
  await record(page);
  expect(await asksOnClose(page)).toBe(true);

  await page.goBack({ waitUntil: 'commit' });
  await button(page, 'Queda’t aquí').click();
  await expect(page).toHaveURL(`${APP}/#${INTERVIEW}`);
  await expect(button(page, 'Atura i envia')).toBeVisible();
  expect(await liveTracks(page)).toBeGreaterThan(0);

  await page.goBack({ waitUntil: 'commit' });
  await button(page, 'Descarta-la i surt').click();
  await expect(page).toHaveURL(`${APP}/#/home`);
  await expect.poll(() => liveTracks(page)).toBe(0);
  expect(apiCalls).not.toContain('POST /analyze');
});

test('staying after a changed address still sends once, with the token', async ({ page }) => {
  test.slow();
  const uploads = [];
  page.on('request', r => { if (r.url().endsWith('/analyze') && r.method() === 'POST') uploads.push(r); });
  await startApp(page, `/#${INTERVIEW}`);
  await record(page);
  await goTo(page, '/demo/home');
  await button(page, 'Queda’t aquí').click();
  await expect(page).toHaveURL(`${APP}/#${INTERVIEW}`);
  await button(page, 'Atura i envia').click();
  await expect(page).toHaveURL(`${APP}/#/report-sent/7`);
  expect(uploads).toHaveLength(1);
  expect((await uploads[0].allHeaders()).authorization).toBe(`Bearer ${TOKEN}`);
});

test('leaving an idle interview does not ask and releases the camera', async ({ page }) => {
  await startApp(page, `/#${INTERVIEW}`);
  await expect(button(page, 'Comença a gravar')).toBeEnabled();
  expect(await liveTracks(page)).toBeGreaterThan(0);
  await button(page, 'Surt de l’entrevista').click();
  await expect(page).toHaveURL(`${APP}/#/home`);
  await expect.poll(() => liveTracks(page)).toBe(0);
});
