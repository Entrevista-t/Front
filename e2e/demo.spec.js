// The public demo asks nobody and stores nothing.
const { APP, TOKEN, account, signIn, startApp, test, expect } = require('./fixtures');

// The clicks at coordinates fit the old screens at this size.
test.use({ viewport: { width: 1366, height: 768 }, api: account() });

const PHOTO_BUTTON = [719, 180];
const RECORD_BUTTON = [683, 603];

const goTo = async (page, address) => {
  await page.evaluate(to => { location.hash = to; }, address);
  await expect(page).toHaveURL(`${APP}/#${address}`);
};
const text = (page, value) => page.getByText(value).first();
const stored = page => page.evaluate(() => ({
  local: Object.fromEntries(Object.entries(localStorage)),
  session: Object.keys(sessionStorage),
}));
// The tutorial covers the home screen the first time in every page.
const skipTutorial = async page => {
  const skip = page.getByRole('button', { name: 'Omet' });
  await skip.click();
  await expect(skip).toHaveCount(0);
};

// A signed-in visitor with a stored profile of her own. Returns what the storage then holds.
const seedRosa = async context => {
  await signIn(context);
  const real = {
    user_id: '7', user_name: '"Rosa Real"', user_email: '"rosa@example.test"',
    user_created_at: '"2026-01-01T00:00:00"', user_photo_url: '"/uploads/profile_pictures/real.png"',
  };
  await context.addInitScript(values => {
    if (sessionStorage.getItem('rosa')) return;
    sessionStorage.setItem('rosa', '1');
    for (const [key, value] of Object.entries(values)) localStorage.setItem(`flutter.${key}`, value);
  }, real);
  return {
    'flutter.auth_token': JSON.stringify(TOKEN), 'flutter.home_onboarding_shown': 'true',
    ...Object.fromEntries(Object.entries(real).map(([key, value]) => [`flutter.${key}`, value])),
  };
};

test('home, a report, the profile and the FAQ ask for nothing but the files of the site', async ({ page, apiCalls }) => {
  const requests = [];
  page.on('request', request => {
    const url = new URL(request.url());
    if (/^https?:$/.test(url.protocol)) requests.push(`${request.method()} ${url.origin}`);
  });
  await startApp(page, '/#/demo/home');
  await skipTutorial(page);
  await expect(page.getByRole('button', { name: 'Finances' })).toBeAttached();
  await goTo(page, '/demo/results/1');
  await expect(text(page, 'El teu punt fort és la veu.')).toBeAttached();
  await goTo(page, '/demo/profile');
  await expect(text(page, 'Compte demo')).toBeAttached();
  await goTo(page, '/demo/faq');
  await expect(text(page, 'Preguntes freqüents')).toBeAttached();
  await page.waitForTimeout(2000);
  expect([...new Set(requests)]).toEqual([`GET ${new URL(APP).origin}`]);
  expect(apiCalls).toEqual([]);
});

test('a signed-in visitor keeps what is stored, and the demo shows none of it', async ({ context, page, apiCalls }) => {
  const seeded = await seedRosa(context);
  await startApp(page, '/#/demo/home');
  await skipTutorial(page);
  await expect(page.getByText('Rosa Real')).toHaveCount(0);
  await goTo(page, '/demo/profile');
  await expect(text(page, 'Compte demo')).toBeAttached();
  await expect(page.getByText('Rosa Real')).toHaveCount(0);
  await goTo(page, '/demo/profile/edit');
  const name = page.locator('input[type="text"]').first();
  await name.click();
  await expect(name).toHaveValue('Compte demo');
  await expect(page.getByText('Rosa Real')).toHaveCount(0);
  expect((await stored(page)).local).toEqual(seeded);
  expect(apiCalls).toEqual([]);

  // Back in the real app the same session is signed in.
  await page.evaluate(() => { location.hash = '/home'; }).catch(() => {});
  await expect(text(page, 'Programació')).toBeAttached({ timeout: 90_000 });
  await expect(page).toHaveURL(`${APP}/#/home`);
  expect(await page.evaluate(() => localStorage.getItem('flutter.auth_token'))).toBe(JSON.stringify(TOKEN));
});

test('leaving the demo from the account menu keeps the stored session', async ({ context, page, apiCalls }) => {
  const seeded = await seedRosa(context);
  await startApp(page, '/#/demo/home');
  await skipTutorial(page);
  await page.getByRole('button', { name: 'El teu compte' }).click();
  await page.getByRole('group', { name: 'El teu compte' }).getByRole('button', { name: 'Surt de la demo' }).click();
  // The landing sends a signed-in visitor on to the real home.
  await expect(page).toHaveURL(`${APP}/#/home`, { timeout: 90_000 });
  await expect(text(page, 'Programació')).toBeAttached({ timeout: 90_000 });
  expect((await stored(page)).local).toEqual(seeded);
});

test('the interview of the demo touches neither camera nor microphone', async ({ page, apiCalls }) => {
  await page.addInitScript(() => {
    window.mediaCalls = 0;
    const count = () => { window.mediaCalls++; return Promise.reject(new Error('not in the demo')); };
    navigator.mediaDevices.getUserMedia = count;
    window.MediaRecorder = function () { window.mediaCalls++; };
  });
  await startApp(page, '/#/demo/interview/1');
  await expect(text(page, 'Com funciona?')).toBeAttached();
  await page.mouse.click(...RECORD_BUTTON);
  await page.waitForTimeout(3000);
  expect(await page.evaluate(() => window.mediaCalls)).toBe(0);
  expect(apiCalls).toEqual([]);
});

test('a reload stays on the report of the demo', async ({ page }) => {
  await startApp(page, '/#/demo/results/3');
  const date = text(page, '12 de desembre de 2026');
  await expect(date).toBeAttached();
  await page.reload();
  await expect(date).toBeAttached({ timeout: 90_000 });
  await expect(page).toHaveURL(`${APP}/#/demo/results/3`);
});

for (const [address, title] of [['/demo/faq', 'Preguntes freqüents'], ['/demo/privacy', 'Política de privacitat']]) {
  test(`${address} opens by a fresh load and in the open demo`, async ({ page }) => {
    await startApp(page, `/#${address}`);
    await expect(text(page, title)).toBeAttached();
    await expect(page).toHaveURL(`${APP}/#${address}`);

    await goTo(page, '/demo/results/1');
    await expect(page.getByText(title)).toHaveCount(0);
    await goTo(page, address);
    await expect(text(page, title)).toBeAttached();
    await expect(page).toHaveURL(`${APP}/#${address}`);
  });
}

test('a guest changes a photo and a name, and nothing is sent or stored', async ({ page, apiCalls }) => {
  let choosers = 0;
  page.on('filechooser', () => choosers++);
  await startApp(page, '/#/demo/home');
  await skipTutorial(page);
  await goTo(page, '/demo/profile/edit');
  // The button has no name to wait for: click its place until the screen is there and answers.
  await expect(page.locator('input[type="text"]').first()).toBeAttached();
  await expect(async () => {
    await page.mouse.click(...PHOTO_BUTTON);
    await expect(text(page, 'La demo no puja fotos')).toBeAttached({ timeout: 2000 });
  }).toPass();
  await page.locator('flt-semantics[flt-tappable]', { hasText: 'Guardar canvis' }).last().click();
  await expect(text(page, 'Demo: els canvis no es desen')).toBeAttached();
  await expect(page).toHaveURL(`${APP}/#/demo/profile`);
  expect(await stored(page)).toEqual({ local: {}, session: [] });

  // No reload in between: the tutorial stays dismissed.
  await goTo(page, '/demo/home');
  await expect(text(page, 'Finances')).toBeAttached();
  await page.waitForTimeout(3000);
  await expect(page.getByText('Omet')).toHaveCount(0);
  expect(await stored(page)).toEqual({ local: {}, session: [] });
  expect(apiCalls).toEqual([]);
  expect(choosers).toBe(0);
});
