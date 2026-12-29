const { account, signIn, startApp, test, expect } = require('./fixtures');

// No screen asks another host: fonts and the drawing engine come from this site. fixtures.js answers every other
// host with a failure and lists it in `outside`.
const opensCleanly = async ({ page, outside }, path, waitForScreen = () => {}) => {
  const asked = [];
  page.on('request', request => asked.push(request.url()));
  await startApp(page, path);
  await waitForScreen();
  await page.waitForTimeout(5000); // fonts are asked for after the first frames
  expect([...outside]).toEqual([]);
  // A request there means that a font or a character the app needs is not bundled.
  expect(asked.filter(url => url.includes('/assets/fallback-fonts/'))).toEqual([]);
};

for (const name of ['landing', 'login', 'faq', 'privacy']) {
  test(`${name} asks only this site`, { tag: '@live' }, async ({ page, outside }) => {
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
      // Camera initialization can take longer than the wait for delayed fonts.
      await opensCleanly({ page, outside }, path, () => expect.poll(() => apiCalls, { timeout: 30_000 }).toContain(call));
    });
  }
});
