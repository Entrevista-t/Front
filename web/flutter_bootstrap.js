{{flutter_js}}
{{flutter_build_config}}

// Earlier builds installed a service worker that kept answering with its own copy of the site after a deploy.
// Remove it and its copies. index.html asks for this file with a query, which that worker does not know.
const dropWorker = async () => {
  if (!navigator.serviceWorker) return;
  const workers = await navigator.serviceWorker.getRegistrations();
  await Promise.all(workers.map((worker) => worker.unregister()));
  await Promise.all(["flutter-app-cache", "flutter-temp-cache", "flutter-app-manifest"].map((name) => caches.delete(name)));
};

// Browsers that visited before still hold these lists as "immutable"; this replaces their copy.
const refresh = (url) => fetch(url, { cache: "no-cache" });
// main.dart.js only if this browser has a copy: otherwise a first visit would download it twice.
const refreshApp = () =>
  fetch("main.dart.js", { cache: "only-if-cached", mode: "same-origin" }).then(() => refresh("main.dart.js"));
dropWorker()
  .catch(() => {})
  .then(() => Promise.allSettled([refreshApp(), refresh("assets/FontManifest.json"), refresh("assets/AssetManifest.bin.json")]))
  .then(() => _flutter.loader.load({
    // Fallback fonts are looked up on this site, never on Google's servers.
    config: { fontFallbackBaseUrl: "assets/fallback-fonts/" },
  }));
