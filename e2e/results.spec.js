// The report: what only a browser can show about its address, its history and its focus.
const { APP, account, signIn, startApp, test, expect } = require('./fixtures');

test.use({ api: account() });

const heading = (page, name) => page.getByRole('heading', { name });
const tab = (page, name) => page.getByRole('radio', { name });

test('a tab stays after a reload, and "back" leaves the report at once', async ({ page, apiCalls }) => {
  await startApp(page, '/#/demo/report-sent/1');
  await page.getByRole('button', { name: 'Obre un informe d’exemple' }).click();
  await expect(heading(page, 'General')).toBeFocused();

  await tab(page, 'Resposta').click();
  await expect(page).toHaveURL(`${APP}/#/demo/results/1?tab=resposta`);
  await tab(page, 'Veu').click();
  await expect(page).toHaveURL(`${APP}/#/demo/results/1?tab=veu`);
  await expect(tab(page, 'Veu')).toBeChecked();
  await page.goBack();
  await expect(page).toHaveURL(`${APP}/#/demo/report-sent/1`);

  await startApp(page, '/#/demo/results/1?tab=veu');
  await page.reload();
  await expect(tab(page, 'Veu')).toBeChecked({ timeout: 90_000 });
  await expect(page.getByText('Fluïdesa').first()).toBeAttached();
  expect(apiCalls).toEqual([]);
});

test('the keyboard moves between the tabs, and the focus stays on them', async ({ context, page }) => {
  await signIn(context);
  await startApp(page, '/#/results/7');
  await expect(heading(page, 'Programació')).toBeFocused();
  // Back, then the current tab: one stop for the five of them.
  await expect(async () => {
    await page.keyboard.press('Tab');
    await expect(tab(page, 'Resum')).toBeFocused({ timeout: 500 });
  }).toPass();

  for (const [key, name, query] of [
    ['End', 'Expressió', '?tab=expressio'],
    ['ArrowRight', 'Resum', ''],
    ['ArrowLeft', 'Expressió', '?tab=expressio'],
    ['Home', 'Resum', ''],
    ['ArrowRight', 'Resposta', '?tab=resposta'],
  ]) {
    await page.keyboard.press(key);
    await expect(page).toHaveURL(`${APP}/#/results/7${query}`);
    await expect(tab(page, name)).toBeFocused();
  }
  await page.keyboard.press('Tab');
  await expect(page.getByRole('button', { name: 'Nova entrevista' })).toBeFocused();
});

test('Enter and Space open and close what the content score comes from', async ({ page }) => {
  await startApp(page, '/#/demo/results/1?tab=llenguatge');
  const button = page.getByRole('button', { name: 'De què surt el contingut' });
  await expect(async () => {
    await page.keyboard.press('Tab');
    await expect(button).toBeFocused({ timeout: 500 });
  }).toPass();
  // The words "densitat informativa" are also in the line under "Contingut".
  const measure = page.getByText('Paraules amb contingut rellevant');
  await page.keyboard.press('Enter');
  await expect(measure).toHaveCount(1);
  await page.keyboard.press('Space');
  await expect(measure).toHaveCount(0);
});

// The page starts to scroll when the three measures appear, and the engine rebuilds what the button sits in.
test('the focus stays on the disclosure when opening it makes the page scroll', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 720 });
  await startApp(page, '/#/demo/results/1?tab=llenguatge');
  const button = page.getByRole('button', { name: 'De què surt el contingut' });
  await expect(async () => {
    await page.keyboard.press('Tab');
    await expect(button).toBeFocused({ timeout: 500 });
  }).toPass();
  for (const count of [1, 0, 1]) {
    await page.keyboard.press('Enter');
    await expect(page.getByText('Paraules amb contingut rellevant')).toHaveCount(count);
    await page.waitForTimeout(600); // the card takes its new height
    await expect(button).toBeFocused();
  }
});
