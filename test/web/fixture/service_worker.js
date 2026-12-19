// The service worker of the app on the web (decision 0004, AC-O11).
//
// It keeps the files of one build in a cache named after that build and
// answers with them before asking the network, so that the app opens without
// a connection. Every page of the app, a deep link like /pokemon/25 included,
// is answered with the saved index.html, as Hosting answers it online.
//
// It never touches a request to another origin: the API and the sprites are
// asked for by the app, and the local database is the only copy of the data
// (0003).
//
// This file is a template: `dart run tool/service_worker.dart build/web`
// writes it into the build as service_worker.js, with BUILD filled in from
// the precache manifest that `--web-content-hash` leaves there.

'use strict';

// `precache` is what the app needs to start in any browser, saved when the
// worker installs. `onDemand` is the rest of the build, saved the first time
// a page asks for it: above all the engine and the compiled app, of which
// each browser loads one variant.
const BUILD = {
  "version": "4d7434a9f7a35f95",
  "precache": [
    "assets/FontManifest.e9b101f9.json",
    "flutter_bootstrap.js",
    "index.html"
  ],
  "onDemand": [
    "assets/NOTICES.56dcea03",
    "canvaskit/canvaskit.js",
    "canvaskit/skwasm.js",
    "main.dart.0037f7c2.mjs",
    "main.dart.b011fc5c.js"
  ]
};

const PREFIX = 'pokedex-';
const CACHE = PREFIX + BUILD.version;
const FILES = new Set([...BUILD.precache, ...BUILD.onDemand]);

// A mark in the cache: the start of this browser is saved, every file of the
// build that its page loaded is there. Only then are the pages of the app
// answered from the cache: before, offline, they would get an index.html
// without the engine to run it, and a blank screen.
const STARTED = '.offline';

// The URL of the file of the build at `path`.
const urlOf = (path) => new URL(path, self.registration.scope).href;

// The path inside the app of `url`, or null when it is not the app's: another
// origin, or a path outside the scope of the worker.
function pathOf(url) {
  const { origin, pathname } = new URL(url);
  const scope = new URL(self.registration.scope);
  if (origin !== scope.origin || !pathname.startsWith(scope.pathname)) {
    return null;
  }
  return pathname.slice(scope.pathname.length);
}

// The name of a file without its content hash, which is the same from one
// build to the next: main.dart.c326a2a4.wasm is main.dart.wasm. Hosting
// recognizes a hash the same way.
const unhashed = (path) => path.replace(/\.[0-9a-f]{8}(?=(\.[a-z0-9]+)?$)/, '');

self.addEventListener('install', (event) => event.waitUntil(install()));

// Saves what the app needs to start and the variants of the engine and of the
// compiled app that this browser used with an earlier build. The new build
// then opens offline even if no page of it has run yet.
async function install() {
  const used = new Set();
  for (const name of await caches.keys()) {
    if (!name.startsWith(PREFIX) || name === CACHE) continue;
    for (const request of await (await caches.open(name)).keys()) {
      const path = pathOf(request.url);
      if (path !== null) used.add(unhashed(path));
    }
  }
  const variants = BUILD.onDemand.filter((path) => used.has(unhashed(path)));
  const cache = await caches.open(CACHE);
  await cache.addAll([...BUILD.precache, ...variants].map(urlOf));
  if (used.has(STARTED)) await cache.put(urlOf(STARTED), new Response());
}

// No skipWaiting: a new build takes over only once no page runs the old one,
// so a page never mixes the files of two builds. Then the caches of earlier
// builds go.
self.addEventListener('activate', (event) => event.waitUntil(activate()));

async function activate() {
  for (const name of await caches.keys()) {
    if (name.startsWith(PREFIX) && name !== CACHE) await caches.delete(name);
  }
  await self.clients.claim();
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  const path = request.method === 'GET' ? pathOf(request.url) : null;
  if (path === null) return;
  // A page of the app: a path without an extension, as Hosting rewrites it.
  if (request.mode === 'navigate' && !path.includes('.')) {
    event.respondWith(page(event));
  } else if (FILES.has(path)) {
    event.respondWith(answer(event, path));
  }
});

// The saved index.html once the start of this browser is saved; until then
// the network's answer, or without network the page of the browser.
async function page(event) {
  const cache = await caches.open(CACHE);
  if (await cache.match(urlOf(STARTED))) return answer(event, 'index.html');
  return fetch(event.request);
}

// The saved file at `path`, or the network's answer, which is saved when it
// is a success.
async function answer(event, path) {
  const cache = await caches.open(CACHE);
  const saved = await cache.match(urlOf(path));
  if (saved) return saved;
  const response = await fetch(urlOf(path));
  if (response.ok) event.waitUntil(cache.put(urlOf(path), response.clone()));
  return response;
}

// On its first visit the page loads the engine and the compiled app before
// this worker controls it, so the worker never sees those requests. The page
// sends the URLs it loaded, and the files of the build among them are saved:
// one visit is enough to open offline. It sends them on every visit, so the
// start of this browser is saved as soon as all of them are.
self.addEventListener('message', (event) => {
  const loaded = event.data?.loaded;
  if (Array.isArray(loaded)) event.waitUntil(keep(loaded));
});

async function keep(urls) {
  const cache = await caches.open(CACHE);
  const missing = new Set();
  for (const url of urls) {
    const path = pathOf(url);
    if (path === null || !FILES.has(path)) continue;
    if (!(await cache.match(urlOf(path)))) missing.add(urlOf(path));
  }
  await cache.addAll([...missing]);
  await cache.put(urlOf(STARTED), new Response());
}
