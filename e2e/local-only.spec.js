const { APP, API, test, expect } = require('./fixtures');

test('the build under test uses the test API, not the production one', async ({ request }) => {
  const code = await (await request.get(`${APP}/main.dart.js`)).text();
  expect(code.includes(API), 'has the test address').toBe(true);
  expect(code.includes('api-entrevistat.kire.ovh'), 'has the production address').toBe(false);
});

test('the browser itself cannot reach another host', async ({ browser }) => {
  // A context without the request handler of fixtures.js: only the launch arguments are left to stop it.
  const context = await browser.newContext();
  const page = await context.newPage();
  await expect(page.goto('http://example.com/')).rejects.toThrow('ERR_NAME_NOT_RESOLVED');
  await context.close();
});

for (const path of ['/#/landing', '/#/login', '/#/faq', '/#/privacy']) {
  test(`only local addresses are asked: ${path}`, async ({ page }) => {
    await page.goto(path); // the check itself is in fixtures.js, for every test
    await page.locator('flutter-view').waitFor({ state: 'attached' });
    await page.waitForTimeout(5000); // fonts are asked for after the first frames
  });
}
