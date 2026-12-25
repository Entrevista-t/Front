const { account, signIn, test, expect } = require('./fixtures');

// No screen asks another host: fonts and the drawing engine come from this site. fixtures.js answers every other
// host with a failure and lists it in `outside`.
const opensCleanly = async ({ page, outside }, path, { fallbackFonts = true } = {}) => {
  const asked = [];
  page.on('request', request => asked.push(request.url()));
  await page.goto(path);
  await page.locator('flutter-view').waitFor({ state: 'attached' });
  await page.waitForTimeout(5000); // fonts are asked for after the first frames
  expect([...outside]).toEqual([]);
  // A request there means that a font or a character the app needs is not bundled.
  if (fallbackFonts) expect(asked.filter(url => url.includes('/assets/fallback-fonts/'))).toEqual([]);
};

test('landing asks no other host', async ({ page, outside }) => {
  // The old landing screen still uses emoji, which no bundled font has; T11 replaces it and removes this exclusion.
  await opensCleanly({ page, outside }, '/#/landing', { fallbackFonts: false });
});

for (const name of ['login', 'faq', 'privacy']) {
  test(`${name} asks only this site`, async ({ page, outside }) => {
    await opensCleanly({ page, outside }, `/#/${name}`);
  });
}

test.describe('signed in', () => {
  test.use({ api: account() });
  test.beforeEach(async ({ context }) => { await signIn(context); });

  for (const [name, path, call] of [
    ['home', '/#/home', 'GET /categorias'],
    ['interview', '/#/interview/1', 'GET /preguntas/random'],
    ['report', '/#/results/7', 'GET /entrevistas/7/informe'],
    ['profile', '/#/profile', 'GET /entrevistas/me'],
  ]) {
    test(`${name} asks only this site and the API`, async ({ page, outside, apiCalls }) => {
      await opensCleanly({ page, outside }, path);
      expect(apiCalls).toContain(call); // the screen itself was reached, not only the loading page
    });
  }
});
