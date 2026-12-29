// The grey cards of the loading home: they pulse, and stand still with reduced motion.
const { account, signIn, startApp, moves, test, expect } = require('./fixtures');

test.use({ viewport: { width: 1366, height: 768 }, api: account() });

// Inside the first grey card of the second row, clear of the text above.
const CARD = { x: 370, y: 540, width: 100, height: 80 };

const loading = async (context, page) => {
  await signIn(context);
  await page.route('**/categorias', () => {}); // never answers
  await startApp(page, '/#/home');
  await expect(page.getByText('Carregant les categories…').first()).toBeAttached();
  await page.waitForTimeout(1000);
};

test('the grey cards pulse', async ({ context, page }) => {
  // The glows behind drift too: the visitor's switch stops them, and it does not stop the cards.
  await context.addInitScript(() => localStorage.setItem('flutter.motion_paused', 'true'));
  await loading(context, page);
  expect(await moves(page, CARD)).toBe(true);
});

test('with reduced motion they stand still', async ({ context, page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await loading(context, page);
  expect(await moves(page, CARD)).toBe(false);
});
