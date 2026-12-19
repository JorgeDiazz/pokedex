{{flutter_js}}
{{flutter_build_config}}

// The app registers its own service worker, which tool/service_worker.dart
// writes into the build, so that it opens offline (decision 0004, AC-O11).
// It is registered after the first frame, so that saving the app never
// competes with starting it.
if ('serviceWorker' in navigator) {
  addEventListener('flutter-first-frame', async () => {
    // On the first visit the page loaded the engine and the compiled app
    // before any worker controlled it: the worker is told which files the
    // page loaded, and saves them.
    const loaded = performance
      .getEntriesByType('resource')
      .map((entry) => entry.name);
    try {
      await navigator.serviceWorker.register('service_worker.js');
      const { active } = await navigator.serviceWorker.ready;
      active.postMessage({ loaded });
    } catch (error) {
      console.warn('The app will not open offline: no service worker.', error);
    }
  }, { once: true });
}

// Without serviceWorkerSettings: Flutter's own worker only unregisters
// itself, and on the same scope it would take this one down with it.
_flutter.loader.load();
