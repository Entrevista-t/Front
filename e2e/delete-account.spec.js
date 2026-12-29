const { APP, account, openApp, signIn, test, expect } = require('./fixtures');

test.use({ api: account() });

const preferences = '/profile?tab=preferencies';
const deletePath = 'DELETE /usuarios/1';
const title = 'Vols eliminar el compte?';
const prompt = page => page.getByRole('dialog', { name: title });
const deleteButton = scope => scope.getByRole('button', { name: 'Elimina el compte', exact: true });
const stored = page => page.evaluate(() => Object.fromEntries(Object.entries(localStorage)));
const deletions = calls => calls.filter(call => call === deletePath);

const api = status => ({
  answer: request => `${request.method()} ${new URL(request.url()).pathname}` === deletePath
    ? { status, json: {} }
    : account().answer(request),
});

test.describe('signed in', () => {
  test.use({ api: api(200) });
  test('keeping the account sends nothing and confirming deletes once', async ({ context, page, apiCalls }) => {
    await signIn(context);
    await openApp(page, `/#${preferences}`);
    const dialog = prompt(page);
    const keep = dialog.getByRole('button', { name: 'Conserva el compte' });

    await deleteButton(page).click();
    await expect(keep).toBeFocused();
    await keep.click();
    await expect(dialog).toBeHidden();
    expect(deletions(apiCalls)).toEqual([]);
    await expect(page).toHaveURL(`${APP}/#${preferences}`);

    await deleteButton(page).click();
    await deleteButton(dialog).click();
    await expect(page).toHaveURL(`${APP}/#/landing`);
    await expect(page.getByText('S’ha eliminat el compte', { exact: true }).first()).toBeVisible();
    expect(deletions(apiCalls)).toEqual([deletePath]);
    expect((await stored(page))['flutter.auth_token']).toBeUndefined();
  });
});

test.describe('deletion fails', () => {
  test.use({ api: api(500) });
  test('the error closes the dialog and keeps the signed-in session', async ({ context, page, apiCalls }) => {
    await signIn(context);
    await openApp(page, `/#${preferences}`);
    const before = await stored(page);

    await deleteButton(page).click();
    await deleteButton(prompt(page)).click();
    await expect(prompt(page)).toBeHidden();
    await expect(page.getByText('No s’ha pogut eliminar el compte. Torna-ho a provar.', { exact: true }).first()).toBeVisible();
    await expect(page).toHaveURL(`${APP}/#${preferences}`);
    expect(deletions(apiCalls)).toEqual([deletePath]);
    expect(await stored(page)).toEqual(before);
  });
});

// The notice has to outlive the page: leaving the demo loads a new one.
for (const [who, address] of [['a signed-in visitor', '/home'], ['a guest', '/landing']]) {
  test(`demo deletion says so once to ${who} and sends nothing`, async ({ context, page, apiCalls }) => {
    if (address === '/home') await signIn(context);
    await openApp(page, `/#/demo${preferences}`);
    const before = await stored(page);

    await deleteButton(page).click();
    await deleteButton(prompt(page)).click();
    // The web engine also writes the words into its announcer, so count the ones on the page.
    const notice = page.locator('flt-semantics').getByText('Demo: no hi havia cap compte per eliminar', { exact: true });
    await expect(notice).toBeVisible();
    await expect(notice).toHaveCount(1);
    await expect(page).toHaveURL(`${APP}/#${address}`);
    expect(deletions(apiCalls)).toEqual([]);
    expect(await stored(page)).toEqual(before);
  });
}
