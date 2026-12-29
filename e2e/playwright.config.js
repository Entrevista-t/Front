const { defineConfig } = require('@playwright/test');
const { APP, LAUNCH_ARGS } = require('./fixtures');

module.exports = defineConfig({
  testDir: __dirname,
  // The app draws with WebGL, which a headless shell does in software: on a busy machine the start and each new
  // screen take several times longer than the defaults allow.
  timeout: 150_000,
  expect: { timeout: 15_000 },
  use: {
    baseURL: APP,
    // The default bundled headless shell. Never set `channel`: a fresh profile of an installed Chrome or Edge
    // can lock the Windows account of the person who runs this.
    launchOptions: { args: LAUNCH_ARGS },
    permissions: ['camera', 'microphone'],
    serviceWorkers: 'block',
  },
});
