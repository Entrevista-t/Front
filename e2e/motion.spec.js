const { test, expect } = require('./fixtures');

// The FAQ page has nothing that moves but the background glows.
const open = async page => {
  await page.goto('/#/faq');
  await page.locator('flutter-view').waitFor({ state: 'attached' });
  await page.waitForTimeout(5000); // fonts arrive after the first frames
};

// Two pictures of the page, five seconds apart.
const moves = async page => {
  const first = await page.screenshot();
  await page.waitForTimeout(5000);
  return !first.equals(await page.screenshot());
};

test.setTimeout(120_000);

test('the background follows the reduced-motion setting, also when it changes', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await open(page);
  expect(await page.evaluate(() => matchMedia('(prefers-reduced-motion: reduce)').matches)).toBe(true);
  expect(await moves(page)).toBe(false);

  await page.emulateMedia({ reducedMotion: 'no-preference' });
  await page.waitForTimeout(1000);
  expect(await moves(page)).toBe(true);
});

test('a saved pause stops the background', async ({ page, context }) => {
  await context.addInitScript(() => localStorage.setItem('flutter.motion_paused', 'true'));
  await open(page);
  expect(await moves(page)).toBe(false);
});

test('a reload keeps the dark theme', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await open(page);
  // A corner of the page, away from the button and its hover look.
  const corner = () => page.screenshot({ clip: { x: 0, y: 0, width: 300, height: 200 } });
  const light = await corner();

  // The theme button has no name yet: it sits in the bottom right corner.
  const { width, height } = page.viewportSize();
  await page.mouse.click(width - 38, height - 38);
  await page.mouse.move(0, height - 1);
  await page.waitForTimeout(2000);
  expect(await page.evaluate(() => localStorage.getItem('flutter.theme_mode'))).toBe('"dark"');
  const dark = await corner();
  expect(dark.equals(light)).toBe(false);

  await page.reload();
  await open(page);
  expect((await corner()).equals(dark)).toBe(true);
});
