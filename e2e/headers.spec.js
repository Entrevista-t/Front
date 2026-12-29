const { APP, test, expect } = require('./fixtures');

// What nginx.conf and security-headers.conf promise on every path, the fallback page included.
// /favicon.png is a plain file, so it is the one that `location /` itself answers.
for (const path of ['/', '/favicon.png', '/main.dart.js', '/assets/FontManifest.json', '/assets/AssetManifest.bin.json', '/unknown']) {
  test(`security headers: ${path}`, async ({ request }) => {
    const response = await request.get(APP + path);
    expect(response.status()).toBe(200);
    const headers = response.headers();
    // Were the file gone, nginx would answer index.html, from another block.
    if (path === '/favicon.png') expect(headers['content-type']).toBe('image/png');
    expect(headers['x-content-type-options']).toBe('nosniff');
    expect(headers['referrer-policy']).toBe('strict-origin-when-cross-origin');
    expect(headers['x-frame-options']).toBe('DENY');
    expect(headers['access-control-allow-origin']).toBeUndefined();
  });
}

// These keep their name from build to build, so a browser must ask each time whether they changed.
for (const path of ['/assets/FontManifest.json', '/assets/AssetManifest.bin.json']) {
  test(`always revalidated: ${path}`, async ({ request }) => {
    expect((await request.get(APP + path)).headers()['cache-control']).toBe('no-cache');
  });
}
