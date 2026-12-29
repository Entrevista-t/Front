const { APP, TOKEN, account, signIn, startApp, test, expect } = require('./fixtures');

// The demo's promise, on every path through it: no request, no camera, nothing stored.
test.use({ api: account() });
test.describe.configure({ mode: 'parallel' });

const origin = new URL(APP).origin;
const notice = 'Mode demo: dades de mostra, no es crida cap servei extern.';
const categories = [
  ['Enginyeria de Software', 1, 3, 'Com decideixes que un codi ja està prou bé per publicar-lo?'],
  ['Disseny UX/UI', 2, 8, 'Com sabries si un disseny confon la gent?'],
  ['General', 3, 1, 'Explica’m un repte que hagis resolt recentment.'],
  ['Màrqueting', 4, 6, 'Com sabries si una campanya ha funcionat?'],
  ['Finances', 5, 9, 'Com explicaries un pressupost a algú que no hi entén?'],
  ['Recursos humans i administració de personal', 6, 10, 'Com gestionaries un conflicte entre dues persones de l’equip?'],
];

const button = (page, name) => page.getByRole('button', { name, exact: true });
// A card's name goes on with its description.
const card = (page, name) => page.getByRole('button', { name: new RegExp(`^${name}`) });
// The web engine also writes messages into its announcer, so look only at what is on the page.
const shown = (page, words) => page.locator('flt-semantics').getByText(words, { exact: true });
const radio = (page, name) => page.getByRole('radio', { name, exact: true });

const storage = async (context, page) => ({
  ...await page.evaluate(async () => ({
    local: Object.fromEntries(Object.entries(localStorage)),
    session: Object.fromEntries(Object.entries(sessionStorage)),
    databases: (await indexedDB.databases()).sort((a, b) => a.name.localeCompare(b.name)),
  })),
  cookies: (await context.cookies()).sort((a, b) => a.name.localeCompare(b.name)),
});

// The name of each screen in the browser's tab.
const tabs = [
  [/^\/demo\/home$/, 'Inici'],
  [/^\/demo\/interview\//, 'Entrevista'],
  [/^\/demo\/report-sent\//, 'Enviada'],
  [/^\/demo\/results\//, 'Informe'],
  [/^\/demo\/profile$/, 'Perfil'],
  [/^\/demo\/profile\/edit$/, 'Edita el perfil'],
  [/^\/demo\/faq$/, 'FAQ'],
  [/^\/demo\/privacy$/, 'Privacitat'],
];

const auditDemo = async (context, page, baseline) => {
  await context.addInitScript(() => {
    if (!/^#\/demo(?:\/|$)/.test(location.hash)) return;
    const calls = [];
    Object.defineProperty(window, 'demoExternalCalls', { value: calls });
    for (const name of ['WebSocket', 'EventSource', 'MediaRecorder']) {
      window[name] = function () {
        calls.push(name);
        throw new Error(`${name} is unavailable in the demo test`);
      };
    }
    for (const name of ['getUserMedia', 'enumerateDevices']) {
      navigator.mediaDevices[name] = async () => {
        calls.push(name);
        throw new Error(`${name} is unavailable in the demo test`);
      };
    }
    navigator.sendBeacon = () => { calls.push('sendBeacon'); return false; };
  });

  const unexpected = [];
  let entered = false;
  let exited = false;
  const navigated = frame => {
    if (frame !== page.mainFrame()) return;
    if (/^#\/demo(?:\/|$)/.test(new URL(frame.url()).hash)) entered = true;
    else if (entered) exited = true;
  };
  const request = req => {
    if (exited) return;
    const url = new URL(req.url());
    if (!/^https?:$/.test(url.protocol)) return;
    const staticFile = /^(?:\/$|\/(?:assets|canvaskit|icons)\/|\/(?:index\.html|favicon\.png|version\.json|flutter\.js|flutter_bootstrap\.js|main\.dart\.js)$)/.test(url.pathname);
    if (url.origin !== origin || req.method() !== 'GET' || !staticFile) {
      unexpected.push(`${req.method()} ${url.origin}${url.pathname}`);
    }
  };
  const chooser = () => unexpected.push('file chooser');
  context.on('request', request);
  page.on('framenavigated', navigated);
  page.on('filechooser', chooser);

  return {
    async check(path, title) {
      await expect.poll(() => new URL(page.url()).hash.split('?')[0]).toBe(`#${path}`);
      await expect(page).toHaveTitle(`${tabs.find(([pattern]) => pattern.test(path))[1]} | Entrevista’t`);
      if (title) await expect(page.getByRole('heading', { name: title, exact: true })).toBeVisible();
      await expect(shown(page, notice)).toBeVisible();
      expect(await storage(context, page)).toEqual(baseline);
      expect(await page.evaluate(() => window.demoExternalCalls)).toEqual([]);
      expect(unexpected).toEqual([]);
    },
    finish() {
      context.off('request', request);
      page.off('framenavigated', navigated);
      page.off('filechooser', chooser);
      expect(unexpected).toEqual([]);
    },
  };
};

const stepThroughHome = async (page, press) => {
  for (let step = 1; step <= 3; step++) {
    await expect(shown(page, `${step} de 4`)).toBeVisible();
    await press(button(page, 'Següent'));
  }
  await expect(shown(page, '4 de 4')).toBeVisible();
  await press(button(page, 'Entesos'));
};

const interview = async (page, audit, press, [category, categoryId, reportId, question], first) => {
  await press(card(page, category));
  if (first) {
    await expect(page.getByRole('dialog', { name: 'Et donem la benvinguda' })).toBeVisible();
    await press(button(page, 'Omet'));
  }
  await audit.check(`/demo/interview/${categoryId}`, question);
  await press(button(page, 'Comença a gravar'));
  await audit.check(`/demo/interview/${categoryId}`, question);
  await press(button(page, 'Atura i envia'));
  await audit.check(`/demo/report-sent/${reportId}`, 'Entrevista enviada');
  await press(button(page, 'Obre un informe d’exemple'));
  await audit.check(`/demo/results/${reportId}`, category);
};

for (const viewport of [{ width: 1440, height: 900 }, { width: 390, height: 844 }]) {
  for (const signedIn of [false, true]) {
    test(`${signedIn ? 'signed-in visitor' : 'guest'} completes the demo in isolation at ${viewport.width}px`, { tag: signedIn ? [] : '@live' }, async ({ context, page, apiCalls }) => {
      test.setTimeout(300_000);
      await page.setViewportSize(viewport);
      if (signedIn) await signIn(context);
      await startApp(page, signedIn ? '/#/home' : '/#/landing');
      await expect(card(page, signedIn ? 'Programació' : 'Entra a la demo')).toBeVisible();

      const before = await storage(context, page);
      const audit = await auditDemo(context, page, before);
      const press = control => control.click();
      if (signedIn) await page.evaluate(() => { location.hash = '/demo/home'; }).catch(() => {});
      else await press(button(page, 'Entra a la demo'));
      await stepThroughHome(page, press);
      await audit.check('/demo/home');

      const search = page.getByRole('textbox', { name: 'Cerca una categoria', exact: true });
      await search.click();
      await search.fill('disseny');
      await expect(card(page, 'Disseny UX/UI')).toBeVisible();
      await expect(card(page, 'Finances')).toHaveCount(0);
      await search.fill('');
      await audit.check('/demo/home');

      for (const [i, item] of categories.entries()) {
        await interview(page, audit, press, item, i === 0);
        for (const name of ['Resum', 'Resposta', 'Veu', 'Llenguatge', 'Expressió']) {
          await press(radio(page, name));
          await expect(radio(page, name)).toBeChecked();
          await audit.check(`/demo/results/${item[2]}`, item[0]);
        }
        await press(button(page, 'Nova entrevista'));
        await audit.check(`/demo/interview/${item[1]}`, item[3]);
        await press(button(page, 'Surt de l’entrevista'));
        await audit.check('/demo/home');
      }

      await press(button(page, 'El teu compte'));
      await press(button(page, 'Perfil'));
      await audit.check('/demo/profile', 'Compte demo');
      for (const name of ['Evolució', 'Informes', 'Preferències']) {
        await press(radio(page, name));
        await expect(radio(page, name)).toBeChecked();
        await audit.check('/demo/profile', 'Compte demo');
      }
      await press(button(page, 'Edita el perfil'));
      await audit.check('/demo/profile/edit', 'Edita el perfil');
      await press(button(page, 'Canvia la foto'));
      await expect(shown(page, 'La demo no puja fotos')).toBeVisible();
      const name = page.getByRole('textbox', { name: 'Nom', exact: true });
      await name.click();
      await name.fill('Nom de prova');
      await press(button(page, 'Desa els canvis'));
      await audit.check('/demo/profile', 'Compte demo');

      await press(radio(page, 'Preferències'));
      await press(button(page, 'El teu compte'));
      await press(button(page, 'Preguntes freqüents'));
      await audit.check('/demo/faq', 'Preguntes freqüents');
      await press(button(page, 'Torna al perfil'));
      await expect(radio(page, 'Preferències')).toBeChecked();
      await press(button(page, 'Política de privacitat'));
      await audit.check('/demo/privacy', 'Política de privacitat');
      await press(button(page, 'Torna al perfil'));
      await expect(radio(page, 'Preferències')).toBeChecked();
      await press(radio(page, 'Fosc'));
      await press(radio(page, 'Aturat'));
      await expect(radio(page, 'Fosc')).toBeChecked();
      await expect(radio(page, 'Aturat')).toBeChecked();
      await audit.check('/demo/profile', 'Compte demo');

      await press(button(page, 'Elimina el compte'));
      const dialog = page.getByRole('dialog', { name: 'Vols eliminar el compte?' });
      await expect(dialog).toBeVisible();
      expect(await storage(context, page)).toEqual(before);
      const callsBeforeLeaving = apiCalls.length;
      await dialog.getByRole('button', { name: 'Elimina el compte', exact: true }).click();
      await expect(page).toHaveURL(`${APP}/#/${signedIn ? 'home' : 'landing'}`, { timeout: 90_000 });
      await expect(shown(page, 'Demo: no hi havia cap compte per eliminar')).toBeVisible();
      audit.finish();
      if (signedIn) {
        await expect(card(page, 'Programació')).toBeVisible();
        expect((await storage(context, page)).local['flutter.auth_token']).toBe(JSON.stringify(TOKEN));
      }
      expect(apiCalls.slice(callsBeforeLeaving).every(call => signedIn && call.startsWith('GET '))).toBe(true);
    });
  }
}

test('a guest can get from the landing to an example report and leave using only the keyboard', { tag: '@live' }, async ({ context, page, apiCalls }) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await startApp(page, '/#/landing');
  const before = await storage(context, page);
  const audit = await auditDemo(context, page, before);
  const press = async control => {
    await expect(control).toBeVisible();
    await expect(async () => {
      if (await control.evaluate(node => node !== document.activeElement)) await page.keyboard.press('Tab');
      await expect(control).toBeFocused({ timeout: 350 });
    }).toPass({ timeout: 12_000, intervals: [0] });
    await page.keyboard.press('Enter');
  };

  await press(button(page, 'Entra a la demo'));
  await stepThroughHome(page, press);
  await audit.check('/demo/home');
  await interview(page, audit, press, categories[2], true);
  await expect(async () => {
    await page.keyboard.press('Tab');
    await expect(radio(page, 'Resum')).toBeFocused({ timeout: 350 });
  }).toPass({ timeout: 12_000, intervals: [0] });
  await page.keyboard.press('ArrowRight');
  await expect(radio(page, 'Resposta')).toBeChecked();
  await audit.check('/demo/results/1', 'General');
  await press(button(page, 'Surt de la demo'));
  await expect(page).toHaveURL(`${APP}/#/landing`, { timeout: 90_000 });
  audit.finish();
  expect(apiCalls).toEqual([]);
});
