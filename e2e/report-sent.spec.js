// The page that confirms an answer was sent.
const { APP, account, signIn, startApp, test, expect } = require('./fixtures');

test.use({ api: account() });

const heading = page => page.getByRole('heading', { name: 'Entrevista enviada' });

test('the demo says that nothing was sent and opens the example report of its address', async ({ page, apiCalls }) => {
  await startApp(page, '/#/demo/report-sent/3');
  await expect(heading(page)).toBeFocused();
  await expect(page.getByText('Aquest enviament és simulat')).toBeAttached();
  await page.keyboard.press('Tab');
  await expect(page.getByRole('button', { name: 'Obre un informe d’exemple' })).toBeFocused();
  await page.keyboard.press('Enter');
  await expect(page).toHaveURL(`${APP}/#/demo/results/3`);
  expect(apiCalls).toEqual([]);
});

test('a signed-in visitor goes from there to the reports', async ({ context, page }) => {
  await signIn(context);
  await startApp(page, '/#/report-sent/7');
  await expect(heading(page)).toBeFocused();
  await expect(page.getByText('El teu vídeo s’ha enviat correctament.')).toBeAttached();
  await page.getByRole('button', { name: 'Mostra els informes' }).click();
  await expect(page).toHaveURL(`${APP}/#/profile?tab=informes`);
});
