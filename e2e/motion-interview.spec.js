// Record pulse and dot on the real interview, using the browser's fake camera.
const { account, signIn, startApp, moves, test, expect } = require('./fixtures');

test.use({ viewport: { width: 1366, height: 768 }, api: account() });

const start = page => page.getByRole('button', { name: 'Comença a gravar' });
const stop = page => page.getByRole('button', { name: 'Atura i envia' });
const clip = async (target, left, top, width, height) => {
  const box = await target.boundingBox();
  return { x: Math.round(box.x + left), y: Math.round(box.y + top), width, height };
};

const openInterview = async (page, context, paused) => {
  await signIn(context);
  if (paused) {
    await context.addInitScript(() => localStorage.setItem('flutter.motion_paused', 'true'));
  }
  await startApp(page, '/#/interview/1?name=Programaci%C3%B3');
  const help = page.getByRole('dialog', { name: 'Et donem la benvinguda' });
  await help.getByRole('button', { name: 'Omet' }).click();
  await expect(help).toHaveCount(0);
  await expect(start(page)).toBeEnabled();
};

for (const paused of [false, true]) {
  test(`record pulse and dot ${paused ? 'stay still with movement paused' : 'move'}`, async ({ page, context }) => {
    await openInterview(page, context, paused);
    // Include the area beyond the record button so the expanding ring is visible.
    expect(await moves(page, await clip(start(page), -18, -18, 100, 100))).toBe(!paused);
    await start(page).click();
    await expect(stop(page)).toBeVisible();
    // The dot is 16px left of the badge text, against the badge fill.
    const badge = page.getByText('Gravant', { exact: true }).first();
    expect(await moves(page, await clip(badge, -16, 5, 8, 8))).toBe(!paused);
  });
}

test('the recording clock continues past one minute', async ({ context, page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.clock.install();
  await openInterview(page, context, false);
  await start(page).click();
  await expect(stop(page)).toBeVisible();
  const now = await page.evaluate(() => Date.now());
  await page.clock.pauseAt(now + 100);
  const accessibility = () => page.locator('body').ariaSnapshot();
  const elapsed = /Temps gravat 0:(\d{2})/.exec(await accessibility());
  expect(elapsed).not.toBeNull();
  await page.clock.runFor((61 - Number(elapsed[1])) * 1000);
  expect(await accessibility()).toContain('Temps gravat 1:01');
  await expect(stop(page)).toBeVisible();
});
