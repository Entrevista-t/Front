{{flutter_js}}
{{flutter_build_config}}

// Browsers that visited before still hold these lists as "immutable"; this replaces their copy.
const refresh = (url) => fetch(url, { cache: "no-cache" });
// main.dart.js only if this browser has a copy: otherwise a first visit would download it twice.
const app = fetch("main.dart.js", { cache: "only-if-cached", mode: "same-origin" }).then(() => refresh("main.dart.js"));
Promise.allSettled([app, refresh("assets/FontManifest.json"), refresh("assets/AssetManifest.bin.json")])
  .then(() => _flutter.loader.load({
    // Fallback fonts are looked up on this site, never on Google's servers.
    config: { fontFallbackBaseUrl: "assets/fallback-fonts/" },
    serviceWorkerSettings: { serviceWorkerVersion: {{flutter_service_worker_version}} },
  }));
