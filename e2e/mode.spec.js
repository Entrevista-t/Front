// Crossing between the demo and the real app loads the page again, so nothing of one goes on in the other.
const { APP, TOKEN, account, signIn, startApp, openApp, test, expect } = require('./fixtures');

test.use({ viewport: { width: 1366, height: 768 }, api: account() });

const REAL = { user_id: '7', user_name: '"Rosa Real"', user_email: '"rosa@example.test"', user_created_at: '"2026-01-01T00:00:00"', user_photo_url: '"/uploads/profile_pictures/real.png"' };
const signInAsRosa = async context => {
  await signIn(context);
  await context.addInitScript(values => {
    if (sessionStorage.getItem('rosa')) return;
    sessionStorage.setItem('rosa', '1');
    for (const [key, value] of Object.entries(values)) localStorage.setItem(`flutter.${key}`, value);
  }, REAL);
};
const store = page => page.evaluate(() => JSON.stringify(Object.entries(localStorage).sort()));

const mark = page => page.evaluate(() => { window.oldPage = true; });
// Runs `step`, which must load the page again, and waits for the app at the address.
const crosses = async (page, step, address) => {
  await mark(page);
  await step();
  await page.waitForFunction(() => window.oldPage === undefined && document.readyState !== 'loading');
  await page.locator('#loading').waitFor({ state: 'detached', timeout: 90_000 });
  await expect(page).toHaveURL(`${APP}/#${address}`);
};
const typed = (page, address) => () => page.evaluate(to => { location.hash = to; }, address).catch(() => {});
const shows = (page, text) => expect(page.getByText(text).first()).toBeAttached();
const skipTutorial = async page => {
  const skip = page.getByRole('button', { name: 'Omet' });
  await skip.click();
  await expect(skip).toHaveCount(0);
};

test('1 a guest who leaves a waiting demo report asks the API nothing', async ({ page, apiCalls }) => {
  await startApp(page, '/#/demo/results/2');
  await crosses(page, typed(page, '/landing'), '/landing');
  await page.waitForTimeout(6000);
  expect(apiCalls).toEqual([]);
  expect(await store(page)).toBe('[]');
});

test.describe('2 a real report that is not ready', () => {
  const real = account();
  test.use({ api: { answer: request => new URL(request.url()).pathname === '/entrevistas/9/informe'
    ? { json: { id_entrevista: 9, estat_proces: 'processant' } } : real.answer(request) } });

  test('does not follow into the demo and back', async ({ context, page, apiCalls }) => {
    await signInAsRosa(context);
    await startApp(page, '/#/results/9');
    await expect.poll(() => apiCalls).toContain('GET /entrevistas/9/informe');
    const before = await store(page);
    expect(before).toContain('Rosa Real');
    await crosses(page, typed(page, '/demo/home'), '/demo/home');
    const asked = apiCalls.length;
    await page.waitForTimeout(6000);
    expect(apiCalls.length).toBe(asked);
    expect(await store(page)).toBe(before);
    await crosses(page, typed(page, '/home'), '/home');
    await shows(page, 'Programació');
    expect(await store(page)).toBe(before);
    expect(apiCalls.slice(asked)).not.toContain('GET /entrevistas/9/informe');
  });
});

test('3 a refusal that comes too late does not sign out', async ({ context, page, apiCalls }) => {
  await signInAsRosa(context);
  let held;
  await page.route('**/categorias', async route => {
    if (held) return route.fallback();
    held = route;
  });
  await startApp(page, '/#/home');
  await expect.poll(() => !!held).toBe(true);
  const before = await store(page);
  await crosses(page, typed(page, '/demo/home'), '/demo/home');
  await held.fulfill({ status: 401, headers: { 'access-control-allow-origin': '*' }, json: {} }).catch(() => {});
  await page.waitForTimeout(2000);
  expect(await store(page)).toBe(before);
  await crosses(page, typed(page, '/home'), '/home');
  await shows(page, 'Programació');
  expect(await store(page)).toBe(before);
});

test('4 landing, demo by a click, back and forward', async ({ page, apiCalls }) => {
  let loads = 0;
  page.on('load', () => loads++);
  await openApp(page, '/#/landing');
  await crosses(page, () => page.getByRole('button', { name: 'Entra a la demo' }).click(), '/demo/home');
  await skipTutorial(page);
  await shows(page, 'Finances');
  await crosses(page, () => page.goBack({ waitUntil: 'commit' }), '/landing');
  await shows(page, 'Comença ara');
  await crosses(page, () => page.goForward({ waitUntil: 'commit' }), '/demo/home');
  await skipTutorial(page);
  await shows(page, 'Finances');
  await crosses(page, () => page.goBack({ waitUntil: 'commit' }), '/landing');
  await page.waitForTimeout(5000);
  expect(loads).toBe(5); // one per crossing
  expect(apiCalls).toEqual([]);
});

test('4b a signed-in visitor leaves by the landing address, and goes back and forward', async ({ context, page }) => {
  await signInAsRosa(context);
  let loads = 0;
  page.on('load', () => loads++);
  await startApp(page, '/#/home');
  await crosses(page, typed(page, '/demo/home'), '/demo/home');
  await crosses(page, typed(page, '/landing'), '/home');
  await shows(page, 'Programació');
  await crosses(page, () => page.goBack({ waitUntil: 'commit' }), '/demo/home');
  await skipTutorial(page);
  await shows(page, 'Finances');
  await crosses(page, () => page.goForward({ waitUntil: 'commit' }), '/home');
  await shows(page, 'Programació');
  await page.waitForTimeout(3000);
  expect(loads).toBe(5);
});

test('4c back twice while the page is still loading', async ({ page }) => {
  await startApp(page, '/#/faq');
  await typed(page, '/landing')();
  await expect(page).toHaveURL(`${APP}/#/landing`);
  await page.waitForTimeout(1000);
  await crosses(page, typed(page, '/demo/home'), '/demo/home');
  await page.route(`${APP}/`, async route => { await new Promise(done => setTimeout(done, 1500)); await route.continue().catch(() => {}); });
  // Both from the page itself: the test cannot reach it any more while the next one is on its way.
  await crosses(page, () => page.evaluate(() => {
    setTimeout(() => history.back(), 300);
    history.back();
  }), '/faq');
});

test('4d a demo address with a second # is loaded once', async ({ page }) => {
  let loads = 0;
  page.on('load', () => loads++);
  await startApp(page, '/#/demo#x');
  await page.waitForTimeout(3000);
  expect(loads).toBeLessThanOrEqual(2);
  await expect(page).toHaveURL(`${APP}/#/demo/home`);
});

for (const back of [false, true]) {
  test(`5 leaving a recording for the demo asks once, ${back ? 'browser back' : 'address changed'}`, async ({ context, page, apiCalls }) => {
    test.slow();
    await signInAsRosa(context);
    const dialogs = [];
    page.on('dialog', dialog => { dialogs.push(dialog.type()); dialog.accept(); });
    const address = '/interview/1?name=Programaci%C3%B3';
    if (back) {
      await startApp(page, '/#/demo/home');
      await crosses(page, typed(page, address), address);
    } else {
      await startApp(page, `/#${address}`);
    }
    const button = name => page.getByRole('button', { name });
    await button('Omet').click();
    await expect(button('Omet')).toHaveCount(0);
    await button('Comença a gravar').click();
    await expect(button('Atura i envia')).toBeVisible();

    await mark(page);
    const leave = () => back ? page.goBack({ waitUntil: 'commit' }) : typed(page, '/demo/home')();
    await leave();
    await expect(button('Queda’t aquí')).toHaveCount(1);
    await button('Queda’t aquí').click();
    await expect(page).toHaveURL(`${APP}/#${address}`);
    await expect(button('Atura i envia')).toBeVisible();
    expect(await page.evaluate(() => window.oldPage === true)).toBe(true);

    await leave();
    await crosses(page, () => button('Descarta-la i surt').click(), '/demo/home');
    expect(dialogs).toEqual([]); // the browser's own question does not come on top
    expect(apiCalls).not.toContain('POST /analyze');
    expect(await page.evaluate(() => localStorage.getItem('flutter.auth_token'))).toBe(JSON.stringify(TOKEN));
  });
}
