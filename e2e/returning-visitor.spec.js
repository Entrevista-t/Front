const { startApp, test, expect } = require('./fixtures');

// Earlier builds left a service worker that answers with its own copy of the site. A visitor who still has it must
// get this build at the first opening after a deploy, and lose the worker. All other tests block service workers.
test.use({ serviceWorkers: 'allow' });

test('a visitor with the service worker of an earlier build gets this one at once', async ({ page }) => {
  await page.goto('/version.json');
  await page.evaluate(async () => {
    await navigator.serviceWorker.register('/flutter_service_worker.js?v=1');
    const { active } = await navigator.serviceWorker.ready;
    // It empties its copies while it is being activated.
    while (active.state !== 'activated') await new Promise(done => { setTimeout(done, 50); });
    const copies = await caches.open('flutter-app-cache');
    for (const file of ['flutter_bootstrap.js', 'main.dart.js']) {
      await copies.put(`/${file}`, new Response('window.earlierBuild = true;', { headers: { 'content-type': 'text/javascript' } }));
    }
  });

  // The page of the old build never starts, so look at what ran before waiting for the app.
  await page.goto('/#/landing', { waitUntil: 'load' });
  expect(await page.evaluate(() => window.earlierBuild)).toBeUndefined();
  await startApp(page, '/#/landing');
  await expect(page.getByRole('button', { name: 'Entra a la demo' })).toBeAttached();
  expect(await page.evaluate(() => window.earlierBuild)).toBeUndefined();
  expect(await page.evaluate(async () => (await navigator.serviceWorker.getRegistrations()).length)).toBe(0);
});
