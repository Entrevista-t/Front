const { startApp, moves, test, expect } = require('./fixtures');

// The FAQ page has nothing that moves but the background glows.
const open = async page => {
  await startApp(page, '/#/faq');
  await page.waitForTimeout(5000); // fonts arrive after the first frames
};

test.setTimeout(180_000);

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

// The landing page in a window wide enough for the floating cards. The first card is at the top left.
const landing = async page => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await startApp(page, '/#/landing');
  await page.waitForTimeout(5000); // the fonts and the entrance, whose last card is in after 4 s
};
const CARD = { x: 30, y: 100, width: 300, height: 120 };
// The row of chips, between its faded edges.
const CHIPS = async page => {
  const box = await page.getByText(/^Què mesura l’informe/).boundingBox();
  return { x: box.x + 60, y: box.y + box.height - 34, width: box.width - 120, height: 34 };
};

// Whether anything sharp in `clip` moved within five seconds. The glows drift behind the chips and shift their colour
// by a shade, so the pictures are not compared byte for byte.
const travels = async (page, clip) => {
  const shot = async () => (await page.screenshot({ clip })).toString('base64');
  const first = await shot();
  await page.waitForTimeout(5000);
  return page.evaluate(async pictures => {
    const [a, b] = await Promise.all(pictures.map(async picture => {
      const bytes = Uint8Array.from(atob(picture), c => c.charCodeAt(0));
      const bitmap = await createImageBitmap(new Blob([bytes], { type: 'image/png' }));
      const context = new OffscreenCanvas(bitmap.width, bitmap.height).getContext('2d');
      context.drawImage(bitmap, 0, 0);
      return context.getImageData(0, 0, bitmap.width, bitmap.height).data;
    }));
    return a.some((value, i) => Math.abs(value - b[i]) > 24);
  }, [first, await shot()]);
};

test('the cards and the chips move, the chips stop under the pointer', async ({ page }) => {
  await landing(page);
  const chips = await CHIPS(page);
  expect(await travels(page, CARD)).toBe(true);
  expect(await travels(page, chips)).toBe(true);

  await page.mouse.move(chips.x + chips.width / 2, chips.y + chips.height / 2);
  await page.waitForTimeout(1000);
  expect(await travels(page, chips)).toBe(false);
  await page.mouse.move(5, 500);
  await page.waitForTimeout(1000);
  expect(await travels(page, chips)).toBe(true);
});

test('the pause button stops cards, chips and glows, also after a reload', async ({ page }) => {
  await landing(page);
  const pause = page.getByRole('switch', { name: 'Atura el moviment' });
  await pause.click();
  await page.mouse.move(5, 500);
  await page.waitForTimeout(1000);
  expect(await moves(page)).toBe(false);
  expect(await page.evaluate(() => localStorage.getItem('flutter.motion_paused'))).toBe('true');

  await page.reload();
  await landing(page);
  expect(await moves(page)).toBe(false);
  await expect(pause).toBeChecked();
});

test('a reload keeps the dark theme', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  const openLanding = async () => {
    await startApp(page, '/#/landing');
    await page.waitForTimeout(5000);
  };
  await openLanding();
  await expect(page.getByRole('heading', { name: 'Entrevista’t' })).toBeFocused();
  // A corner of the page, away from the button and its hover look.
  const corner = () => page.screenshot({ clip: { x: 0, y: 0, width: 300, height: 200 } });
  const light = await corner();

  await page.getByRole('button', { name: 'Canvia entre tema clar i fosc' }).click();
  expect(await page.evaluate(() => localStorage.getItem('flutter.theme_mode'))).toBe('"dark"');
  await page.reload();
  await openLanding();
  const dark = await corner();
  expect(dark.equals(light)).toBe(false);

  await page.reload();
  await openLanding();
  expect((await corner()).equals(dark)).toBe(true);
});
