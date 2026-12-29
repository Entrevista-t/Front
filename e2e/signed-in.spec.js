const { APP, TOKEN, tokenUntil, account, signIn, startApp, openApp, test, expect } = require('./fixtures');

// What a signed-in visitor can do. The assertions are about requests, storage and address, not about looks.
// Every selector and every click position is here, so that a change of the interface changes only this object.
// The positions are for controls that have no name in the accessibility tree; they need the viewport below.
const ui = {
  button: (page, text) => page.locator('flt-semantics[flt-tappable]', { hasText: text }).last(),
  text: (page, text) => page.getByText(text).first(),
  email: page => page.getByRole('textbox', { name: 'Correu electrònic' }),
  password: page => page.getByRole('textbox', { name: 'Contrasenya' }),
  registerName: page => page.getByRole('textbox', { name: 'Nom', exact: true }),
  consent: page => page.getByRole('checkbox', { name: 'Accepto la política de privacitat' }),
  profileName: page => page.locator('input[type="text"]').first(),
  login: 'Inicia sessió',
  wrongPassword: 'El correu o la contrasenya no són correctes.',
  register: 'Crea un compte',
  skipInterviewHelp: page => page.getByRole('button', { name: 'Omet' }),
  record: page => page.getByRole('button', { name: 'Comença a gravar' }),
  stop: 'Atura i envia',
  answerTab: page => page.getByRole('radio', { name: 'Resposta' }),
  reportsTab: page => page.getByRole('radio', { name: 'Informes' }),
  profileReport: page => page.getByRole('button', { name: /^Programació, 1 febr\. de 2026/ }),
  saveProfile: page => page.getByRole('button', { name: 'Desa els canvis' }),
  photo: page => page.getByRole('button', { name: 'Canvia la foto' }),
  accountMenu: page => page.getByRole('button', { name: 'El teu compte' }),
  signOut: 'Tanca la sessió',
};

test.use({ viewport: { width: 1366, height: 768 }, api: account() });

const storedToken = page => page.evaluate(() => JSON.parse(localStorage.getItem('flutter.auth_token')));
const onRoute = (page, route) => expect(page).toHaveURL(`${APP}/#${route}`);

// Typing into a Flutter text field: it takes the keys only once it has the focus.
const type = async (field, value) => {
  await field.click();
  await expect(field).toBeFocused();
  await field.fill(value);
  await expect(field).toHaveValue(value);
};

// The parts of a multipart body, by field name.
const parts = request => Object.fromEntries(request.postDataBuffer().toString('latin1')
  .split(/--dart-http-boundary-[^\r]*?(?:\r\n|--)/)
  .map(part => /name="([^"]+)"(?:; filename="([^"]*)")?[\s\S]*?\r\n\r\n([\s\S]*)\r\n$/.exec(part))
  .filter(Boolean)
  .map(([, name, filename, content]) => [name, { filename, content: Buffer.from(content, 'latin1') }]));

test('a guest who asks for the home screen ends on the landing screen', async ({ page, apiCalls }) => {
  await startApp(page, '/#/home');
  await onRoute(page, '/landing');
  // The accessibility tree is on from the start, so the engine has removed its button for asking for it.
  await expect(page.locator('flt-semantics-placeholder')).toHaveCount(0);
  expect(apiCalls).toEqual([]);
});

test('an expired token ends on the landing screen without asking the API', async ({ context, page, apiCalls }) => {
  await signIn(context, tokenUntil(1_600_000_000)); // 2020
  await startApp(page, '/#/home');
  await onRoute(page, '/landing');
  expect(await storedToken(page)).toBeNull();
  expect(apiCalls).toEqual([]);
});

test('login sends the form, lands on home and keeps the token', async ({ page, apiCalls }) => {
  await openApp(page, '/#/login');
  await type(ui.email(page), 'ada@example.test');
  await type(ui.password(page), 'Secret123');
  const sent = page.waitForRequest(r => r.url().endsWith('/auth/login') && r.method() === 'POST');
  await ui.button(page, ui.login).click();
  const form = new URLSearchParams((await sent).postData());
  expect(Object.fromEntries(form)).toEqual({ username: 'ada@example.test', password: 'Secret123' });
  await onRoute(page, '/home');
  expect(await storedToken(page)).toBe(TOKEN);
  expect(apiCalls).toContain('GET /usuarios/me');
});

test.describe('with a wrong password', () => {
  test.use({ api: account({ status: { 'POST /auth/login': 401 } }) });

  test('login shows an error and stays', async ({ page }) => {
    await openApp(page, '/#/login');
    await type(ui.email(page), 'ada@example.test');
    await type(ui.password(page), 'Wrong1234');
    await ui.button(page, ui.login).click();
    await expect(ui.text(page, ui.wrongPassword)).toBeVisible();
    await onRoute(page, '/login');
    expect(await storedToken(page)).toBeNull();
  });
});

test.describe('with a new account', () => {
  test.use({ api: account({ newAccount: true }) });

  test('registration registers, then logs in', async ({ page, apiCalls }) => {
    await openApp(page, '/#/login?mode=register');
    await type(ui.registerName(page), 'Ada Prova');
    await type(ui.email(page), 'ada@example.test');
    await type(ui.password(page), 'Secret123');
    await ui.consent(page).click();
    await expect(ui.consent(page)).toBeChecked();
    const sent = page.waitForRequest(r => r.url().endsWith('/auth/register') && r.method() === 'POST');
    await ui.button(page, ui.register).click();
    expect((await sent).postDataJSON()).toEqual({ nom: 'Ada Prova', email: 'ada@example.test', password: 'Secret123' });
    await onRoute(page, '/home');
    expect(await storedToken(page)).toBe(TOKEN);
    expect(apiCalls.indexOf('POST /auth/register')).toBeLessThan(apiCalls.indexOf('POST /auth/login'));
  });

  test('the consent box is 22 px wide', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await openApp(page, '/#/login?mode=register');
    // A ticked box is a filled square: its width is that of the run of the fill's colour in the picture.
    await ui.consent(page).click();
    await expect(ui.consent(page)).toBeChecked();
    await page.mouse.move(0, 0);
    await page.waitForTimeout(1000);
    const box = await ui.consent(page).boundingBox();
    const clip = { x: box.x - 8, y: box.y - 8, width: box.width + 16, height: box.height + 16 };
    const picture = (await page.screenshot({ clip })).toString('base64');
    const width = await page.evaluate(async data => {
      const image = await createImageBitmap(await (await fetch(`data:image/png;base64,${data}`)).blob());
      const canvas = new OffscreenCanvas(image.width, image.height);
      const context = canvas.getContext('2d');
      context.drawImage(image, 0, 0);
      const { data: pixels } = context.getImageData(0, 0, image.width, image.height);
      // The accent of the light theme, #4F52D9.
      const columns = [];
      for (let i = 0; i < pixels.length; i += 4) {
        if (Math.abs(pixels[i] - 79) + Math.abs(pixels[i + 1] - 82) + Math.abs(pixels[i + 2] - 217) < 30) {
          columns.push((i / 4) % image.width);
        }
      }
      return Math.max(...columns) - Math.min(...columns) + 1;
    }, picture);
    expect(Math.abs(width - 22)).toBeLessThanOrEqual(1);
  });
});

test.describe('signed in', () => {
  test.beforeEach(async ({ context }) => { await signIn(context); });

  test('interview: record, stop, one upload, then the sent screen', async ({ page, apiCalls }) => {
    test.slow();
    await openApp(page, '/#/interview/1?name=Programaci%C3%B3');
    await expect(page.getByRole('dialog', { name: 'Et donem la benvinguda' })).toBeVisible();
    await ui.skipInterviewHelp(page).click();
    await expect(ui.skipInterviewHelp(page)).toHaveCount(0);
    await ui.record(page).click();
    await expect(ui.button(page, ui.stop)).toBeVisible();
    await page.waitForTimeout(2000); // something to record
    const exit = page.getByRole('button', { name: 'Surt de l’entrevista' });
    await expect(exit).toHaveCount(0);
    let releaseUpload;
    await page.route('**/analyze', async route => {
      await new Promise(resolve => { releaseUpload = resolve; });
      await route.fallback();
    });
    const sent = page.waitForRequest(r => r.url().endsWith('/analyze') && r.method() === 'POST');
    await ui.button(page, ui.stop).click();
    const form = parts(await sent);
    await expect(page.getByRole('heading', { name: 'S’està enviant la resposta' })).toBeVisible();
    await expect(exit).toHaveCount(0);
    await expect.poll(() => !!releaseUpload).toBe(true);
    releaseUpload();
    await onRoute(page, '/report-sent/7');

    expect(form.video.filename).toBe('recording.webm');
    expect(form.video.content.length).toBeGreaterThan(0);
    expect(form.question.content.toString()).toBe('Què és una API?');
    expect(form.language.content.toString()).toBe('ca');
    expect(form.id_pregunta.content.toString()).toBe('1');
    expect(apiCalls.filter(call => call === 'POST /analyze')).toHaveLength(1);
  });

  test('the report shows the transcript and the feedback', async ({ page, apiCalls }) => {
    await openApp(page, '/#/results/7');
    await ui.answerTab(page).click();
    await expect(ui.text(page, 'Una API és un contracte entre dos programes.')).toBeAttached();
    await expect(ui.text(page, 'afegeix un exemple concret')).toBeAttached();
    expect(apiCalls).toContain('GET /entrevistas/7/informe');
  });

  test('the profile lists the sessions', async ({ page, apiCalls }) => {
    await openApp(page, '/#/profile');
    await ui.reportsTab(page).click();
    await expect(ui.profileReport(page)).toBeAttached();
    expect(apiCalls).toContain('GET /entrevistas/me');
  });

  test('saving a new name updates the user', async ({ page }) => {
    await openApp(page, '/#/profile/edit');
    // The field shows its text to the accessibility tree only while it has the focus.
    await ui.profileName(page).click();
    await expect(ui.profileName(page)).toHaveValue('Ada Prova');
    await type(ui.profileName(page), 'Ada Canviada');
    const sent = page.waitForRequest(r => r.url().endsWith('/usuarios/1') && r.method() === 'PATCH');
    await ui.saveProfile(page).click();
    expect((await sent).postDataJSON()).toEqual({ nom: 'Ada Canviada', email: 'ada@example.test' });
    await onRoute(page, '/profile');
  });

  test('choosing a photo uploads it', async ({ page, apiCalls }) => {
    await openApp(page, '/#/profile/edit');
    await expect.poll(() => apiCalls).toContain('GET /usuarios/me');
    await expect(ui.photo(page)).toBeEnabled();
    const chooser = page.waitForEvent('filechooser');
    await ui.photo(page).click();
    const sent = page.waitForRequest(r => r.url().endsWith('/usuarios/me/foto') && r.method() === 'POST');
    await (await chooser).setFiles({ name: 'photo.png', mimeType: 'image/png', buffer: Buffer.from('not a real picture') });
    const form = parts(await sent);
    await expect(page.getByRole('heading', { name: 'S’està enviant la resposta' })).toBeVisible();
    await expect(exit).toHaveCount(0);
    await expect.poll(() => !!releaseUpload).toBe(true);
    releaseUpload();
    expect(form.foto.filename).toBe('photo.png');
    expect(form.foto.content.toString()).toBe('not a real picture');
  });

  test('sign-out clears the token', async ({ page }) => {
    await openApp(page, '/#/home');
    await expect(page.getByRole('button', { name: 'Programació' })).toBeAttached();
    expect(await storedToken(page)).toBe(TOKEN);
    await ui.accountMenu(page).click();
    await ui.button(page, ui.signOut).click();
    await expect.poll(() => storedToken(page)).toBeNull();
  });
});

// A 401 on any read signs out.
for (const [route, call] of [
  ['/home', 'GET /categorias'],
  ['/profile', 'GET /usuarios/me'],
  ['/profile', 'GET /entrevistas/me'],
  ['/results/7', 'GET /entrevistas/7/informe'],
  ['/results/7', 'GET /entrevistas/7'],
  ['/interview/1', 'GET /preguntas/random'],
]) {
  test.describe(`401 on ${call}`, () => {
    test.use({ api: account({ status: { [call]: 401 } }) });

    test('ends on the landing screen without a token', async ({ context, page, apiCalls }) => {
      await signIn(context);
      await startApp(page, `/#${route}`);
      await onRoute(page, '/landing');
      expect(await storedToken(page)).toBeNull();
      expect(apiCalls).toContain(call);
    });
  });
}
