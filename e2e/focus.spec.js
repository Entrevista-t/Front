const { account, signIn, startApp, test, expect } = require('./fixtures');

test.use({ api: account({ status: { 'GET /entrevistas/7/informe': 500 } }) });

test('a new screen has the focus on its heading, and Tab goes on to its first button', async ({ context, page }) => {
  await signIn(context);
  await startApp(page, '/#/results/7');
  await expect(page.getByRole('heading', { name: 'No s’han pogut carregar els resultats' })).toBeFocused();
  await page.keyboard.press('Tab');
  await expect(page.getByRole('button', { name: 'Torna-ho a provar' })).toBeFocused();
});

test('a click leaves no focus ring, the keyboard shows it', async ({ context, page }) => {
  await signIn(context);
  await page.emulateMedia({ reducedMotion: 'reduce' }); // nothing else may change between the pictures
  await startApp(page, '/#/results/7');
  const account = page.getByRole('button', { name: 'El teu compte' });
  const retry = page.getByRole('button', { name: 'Torna-ho a provar' });
  await expect(retry).toBeVisible();
  // The middle of the ring's line is 4 px outside the control.
  const ringOf = async control => {
    const { x, y, width } = await control.boundingBox();
    return (await page.screenshot({ clip: { x: x + width / 2, y: y - 5, width: 1, height: 3 } })).toString('base64');
  };
  await page.mouse.move(5, 500);
  await page.waitForTimeout(1000);
  const [accountPlain, retryPlain] = [await ringOf(account), await ringOf(retry)];

  await account.click();
  await expect(page.getByText('Tanca la sessió')).toBeVisible();
  await page.waitForTimeout(500);
  expect(await ringOf(account)).toBe(accountPlain);

  await page.keyboard.press('Escape');
  await expect(page.getByText('Tanca la sessió')).toBeHidden();
  await expect(async () => {
    await page.keyboard.press('Tab');
    await expect(retry).toBeFocused({ timeout: 500 });
  }).toPass();
  await expect.poll(() => ringOf(retry)).not.toBe(retryPlain);
});

test('the account menu: entries are buttons, Tab closes it', async ({ context, page }) => {
  await signIn(context);
  await startApp(page, '/#/results/7');
  await expect(page.getByRole('button', { name: 'Entrevista’t, inici' })).toBeVisible(); // a link, see AppPressable
  const entry = page.getByRole('button', { name: 'Edita el perfil' });
  await page.getByRole('button', { name: 'El teu compte' }).click();
  await expect(entry).toBeVisible();
  await page.keyboard.press('ArrowDown');
  await page.keyboard.press('Tab');
  await expect(entry).toBeHidden();
});
