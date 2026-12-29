const { APP, account, signIn, startApp, test, expect } = require('./fixtures');

test.use({ api: account() });

test.describe('FAQ', () => {
  test('header and footer match SPEC 2.2 in signed-out, demo and signed-in modes', async ({ context, page }) => {
    // Signed out
    await startApp(page, '/#/faq');
    await expect(page.getByRole('heading', { name: 'Preguntes freqüents' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Torna a la portada' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Inicia sessió' })).toBeVisible();
    await expect(page.getByText('Política de privacitat')).toBeVisible();
    await expect(page.getByText('Mode demo: dades de mostra')).toHaveCount(0);
    await expect(page.getByText('plans premium')).toHaveCount(0);

    // Demo
    await startApp(page, '/#/demo/faq');
    await expect(page.getByRole('button', { name: 'Torna a l’inici' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'El teu compte' })).toBeVisible();
    await expect(page.getByText('Mode demo: dades de mostra, no es crida cap servei extern.')).toBeVisible();
    await expect(page.getByRole('button', { name: 'Inicia sessió' })).toHaveCount(0);

    // Signed in
    await signIn(context);
    await startApp(page, '/#/faq');
    await expect(page.getByRole('button', { name: 'Torna a l’inici' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'El teu compte' })).toBeVisible();
    await expect(page.getByText('Mode demo: dades de mostra')).toHaveCount(0);
    await expect(page.getByRole('button', { name: 'Inicia sessió' })).toHaveCount(0);
  });

  test('keyboard opens and closes items, one open at a time', async ({ page }) => {
    await startApp(page, '/#/faq');
    const q2 = page.getByRole('button', { name: 'Quines categories hi ha?' });
    const a1 = page.getByText('Entrevista’t és una plataforma per practicar entrevistes');
    const a2 = page.getByText('N’hi ha de diferents sectors professionals');

    await expect(a1).toBeVisible();
    await expect(a2).toHaveCount(0);

    await q2.focus();
    await page.keyboard.press('Enter');
    await expect(a2).toBeVisible();
    await expect(a1).toHaveCount(0);

    await page.keyboard.press('Space');
    await expect(a2).toHaveCount(0);
  });

  test('back returns to /profile?tab=informes with ?from=informes in signed-in and demo', async ({ context, page }) => {
    await startApp(page, '/#/demo/faq?from=informes');
    await page.getByRole('button', { name: 'Torna al perfil' }).click();
    await expect(page).toHaveURL(`${APP}/#/demo/profile?tab=informes`);

    await signIn(context);
    await startApp(page, '/#/faq?from=informes');
    await page.getByRole('button', { name: 'Torna al perfil' }).click();
    await expect(page).toHaveURL(`${APP}/#/profile?tab=informes`);
  });

  test('privacy link inside Q6 stays in the demo and preserves ?from=', async ({ page }) => {
    await startApp(page, '/#/demo/faq?from=informes');
    await page.getByRole('button', { name: 'Què passa amb les meves gravacions?' }).click();
    await page.getByText('política de privacitat').click();
    await expect(page).toHaveURL(`${APP}/#/demo/privacy?from=informes`);
  });
});

test.describe('Privacy policy', () => {
  test('header and footer match SPEC 2.2 in signed-out, demo and signed-in modes', async ({ context, page }) => {
    // Signed out
    await startApp(page, '/#/privacy');
    await expect(page.getByRole('heading', { name: 'Política de privacitat' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Torna a la portada' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Inicia sessió' })).toBeVisible();
    await expect(page.getByText('Preguntes freqüents')).toBeVisible();
    await expect(page.getByText('Mode demo: dades de mostra')).toHaveCount(0);

    // Demo
    await startApp(page, '/#/demo/privacy');
    await expect(page.getByRole('button', { name: 'Torna a l’inici' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'El teu compte' })).toBeVisible();
    await expect(page.getByText('Mode demo: dades de mostra, no es crida cap servei extern.')).toBeVisible();
    await expect(page.getByRole('button', { name: 'Inicia sessió' })).toHaveCount(0);

    // Signed in
    await signIn(context);
    await startApp(page, '/#/privacy');
    await expect(page.getByRole('button', { name: 'Torna a l’inici' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'El teu compte' })).toBeVisible();
    await expect(page.getByText('Mode demo: dades de mostra')).toHaveCount(0);
    await expect(page.getByRole('button', { name: 'Inicia sessió' })).toHaveCount(0);
  });

  test('pager, select and Mostra-ho tot navigate the 10 sections', async ({ page }) => {
    await startApp(page, '/#/privacy');
    await expect(page.getByRole('heading', { name: 'Introducció' })).toBeVisible();

    await page.getByRole('button', { name: 'Apartat següent' }).click();
    await expect(page.getByRole('heading', { name: 'Dades que recopilem' })).toBeVisible();

    await page.getByRole('button', { name: '2. Dades que recopilem' }).click();
    await page.getByText('3. Com utilitzem les teves dades').click();
    await expect(page.getByRole('heading', { name: 'Com utilitzem les teves dades' })).toBeVisible();

    await page.getByRole('switch', { name: 'Mostra-ho tot' }).click();
    await expect(page.getByRole('switch', { name: 'Mostra-ho per apartats' })).toBeChecked();
    await expect(page.getByRole('heading', { name: 'Contacte' })).toBeVisible();
  });

  test('back returns to /profile?tab=preferencies with ?from=preferencies in signed-in and demo', async ({ context, page }) => {
    await startApp(page, '/#/demo/privacy?from=preferencies');
    await page.getByRole('button', { name: 'Torna al perfil' }).click();
    await expect(page).toHaveURL(`${APP}/#/demo/profile?tab=preferencies`);

    await signIn(context);
    await startApp(page, '/#/privacy?from=preferencies');
    await page.getByRole('button', { name: 'Torna al perfil' }).click();
    await expect(page).toHaveURL(`${APP}/#/profile?tab=preferencies`);
  });
});
