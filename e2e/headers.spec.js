const { APP, test, expect } = require('./fixtures');

// What nginx.conf and security-headers.conf promise on every path, the fallback page included.
for (const path of ['/', '/main.dart.js', '/assets/FontManifest.json', '/unknown']) {
  test(`security headers: ${path}`, async ({ request }) => {
    const response = await request.get(APP + path);
    expect(response.status()).toBe(200);
    const headers = response.headers();
    expect(headers['x-content-type-options']).toBe('nosniff');
    expect(headers['referrer-policy']).toBe('strict-origin-when-cross-origin');
    expect(headers['x-frame-options']).toBe('DENY');
    expect(headers['access-control-allow-origin']).toBeUndefined();
  });
}
