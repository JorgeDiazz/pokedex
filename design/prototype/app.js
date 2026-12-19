'use strict';
/* Cartel prototype. Throwaway: judges look and motion, not architecture. */

const API = 'https://pokeapi.co/api/v2/pokemon';
const spriteUrl = id => `https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/${id}.png`;

// [label, bright, deep]. bright: light hero field, chips, bars (ink on it >= 6.2:1).
// deep: dark hero field (light ink on it >= 5.2:1). Checked by selfCheck(), ?check=1.
const TYPES = {
  normal: ['Normal', '#BDBAA8', '#55534A'], fire: ['Fuego', '#FE8F5B', '#8C2F0A'], water: ['Agua', '#6FB1FF', '#0E4A94'],
  electric: ['Eléctrico', '#F6CF3A', '#6B5200'], grass: ['Planta', '#7BD26B', '#1F6B24'], ice: ['Hielo', '#86DDE0', '#0F5F66'],
  fighting: ['Lucha', '#F5787F', '#8A1F2B'], poison: ['Veneno', '#C891EC', '#5E2A86'], ground: ['Tierra', '#DDB877', '#6E4A12'],
  flying: ['Volador', '#A9BEF7', '#2F4A9A'], psychic: ['Psíquico', '#FF86B0', '#8F1F4E'], bug: ['Bicho', '#B5CC3F', '#4C5E0C'],
  rock: ['Roca', '#CDB86E', '#5F5020'], ghost: ['Fantasma', '#A99AE6', '#43318F'], dragon: ['Dragón', '#8FA0FF', '#2B35A8'],
  dark: ['Siniestro', '#A8978D', '#3F342E'], steel: ['Acero', '#9DC1CE', '#2F5564'], fairy: ['Hada', '#F7A8DC', '#8A2E6C'],
};
const STATS = [['hp', 'PS'], ['attack', 'Ataque'], ['defense', 'Defensa'], ['special-attack', 'Ataque especial'], ['special-defense', 'Defensa especial'], ['speed', 'Velocidad']];
const WHY = {
  offline: 'No hay conexión a internet.', timeout: 'El servidor tardó más de 10 segundos en responder.',
  server: 'El servidor respondió con un error.', unexpected: 'La respuesta no tiene el formato esperado.',
};
const ICON = {
  back: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 12H5M11 5l-7 7 7 7"/></svg>',
  saved: '<svg class="i-saved" viewBox="0 0 24 24"><path d="M5 11l5 5 9-10M4 21h16"/></svg>',
  go: '<svg class="i-go" viewBox="0 0 24 24"><path d="M4 12h15M13 5l7 7-7 7"/></svg>',
};

const $ = (s, r = document) => r.querySelector(s);
const [app, list, scroll, body, rows, foot, pane, banner, proto, title, rule, sub, refreshBtn] =
  ['app', 'list', 'scroll', 'body', 'rows', 'foot', 'pane', 'banner', 'proto', 'title', 'rule', 'sub', 'refresh'].map(id => document.getElementById(id));
const root = document.documentElement;
const qs = new URLSearchParams(location.search);

const S = {
  items: [], total: null, next: 0, busy: false, foot: 'idle', gen: 0,
  forced: ['skeleton', 'error', 'empty', 'notfound'].includes(qs.get('state')) ? qs.get('state') : null,
  offline: qs.get('state') === 'offline', rm: qs.get('rm') === '1',
  cache: new Map(), sel: null, seq: 0, tap: null, flight: null, ctl: null, paneAnim: null, lastInsert: 0,
  stats: qs.get('stats') === 'radar' ? 'radar' : 'bars', // bars by default; remembered while the page is open
};

// ───────── Motion tokens ─────────
const M = { fast: 100, quick: 150, base: 250, emphasis: 400, slow: 600 };
const E = { enter: 'cubic-bezier(.05,.7,.1,1)', exit: 'cubic-bezier(.3,0,.8,.15)', move: 'cubic-bezier(.2,0,0,1)', pop: 'cubic-bezier(.175,.885,.32,1.275)' };
// A damped spring (mass 1) sampled into a CSS linear() easing, so one token drives CSS and WAAPI alike.
function spring(k, c) {
  let x = 0, v = 0, n = 0; const dt = 1 / 240, pts = [];
  while (n < 480 && !(Math.abs(x - 1) < 5e-4 && Math.abs(v) < 5e-3)) { v += (-k * (x - 1) - c * v) * dt; x += v * dt; if (++n % 4 === 0) pts.push(+x.toFixed(4)); }
  const at = ms => { const f = ms * .06 - 1, i = Math.floor(f); return ms <= 0 ? 0 : i < 0 ? pts[0] * (f + 1) : i >= pts.length - 1 ? 1 : pts[i] + (pts[i + 1] - pts[i]) * (f - i); };
  return { easing: `linear(0,${pts.join(',')},1)`, duration: Math.round(n * dt * 1000), peak: Math.max(...pts), at };
}
const SP = { press: spring(1400, 67.3), settle: spring(380, 31.2) };
root.style.setProperty('--spring-press', SP.press.easing);
root.style.setProperty('--spring-press-d', SP.press.duration + 'ms');

const mqRM = matchMedia('(prefers-reduced-motion: reduce)');
const mqWide = matchMedia('(min-width: 840px)');
const mqDark = matchMedia('(prefers-color-scheme: dark)');
const RM = () => S.rm || mqRM.matches;
const wide = () => mqWide.matches;

const anim = (el, kf, o) => el.animate(kf, { fill: 'backwards', ...o });
/** Small entrance: rise and fade. Under reduced motion, a 150 ms fade. */
function enter(el, { y = 12, delay = 0, duration = M.base, easing = E.enter } = {}) {
  if (RM()) return anim(el, { opacity: [0, 1] }, { duration: M.quick });
  return anim(el, { opacity: [0, 1], transform: [`translateY(${y}px)`, 'none'] }, { duration, delay, easing });
}
function countUp(el, to, delay) {
  if (RM()) { el.textContent = to; return; }
  const t0 = performance.now() + delay;
  (function tick(now) {
    const p = Math.min(1, Math.max(0, (now - t0) / M.slow));
    el.textContent = Math.round(to * (1 - (1 - p) ** 3));
    if (p < 1) requestAnimationFrame(tick);
  })(performance.now());
}

// ───────── Formatting ─────────
const esc = s => String(s).replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);
const pad = id => String(id).padStart(4, '0'); // 10001+ simply use five digits
const nice = slug => slug.split('-').map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(' ');
const dec = n => n.toLocaleString('es', { minimumFractionDigits: 1, maximumFractionDigits: 1 });
const sleep = ms => new Promise(r => setTimeout(r, ms));
const html = s => { const t = document.createElement('template'); t.innerHTML = s.trim(); return t.content.firstElementChild; };

// ───────── Network ─────────
class Fail extends Error { constructor(kind) { super(kind); this.kind = kind; } }
async function get(url, signal) {
  let res;
  try { res = await fetch(url, { signal: AbortSignal.any([AbortSignal.timeout(10000), ...(signal ? [signal] : [])]) }); }
  catch (e) { if (e.name === 'AbortError') throw e; throw new Fail(e.name === 'TimeoutError' ? 'timeout' : 'offline'); }
  if (res.status === 404) throw new Fail('notfound');
  if (!res.ok) throw new Fail('server');
  try { return await res.json(); } catch { throw new Fail('unexpected'); }
}
function compact(j) { // keep only what the app shows
  try {
    return {
      id: j.id, name: nice(j.name), types: j.types.map(t => t.type.name), h: j.height, w: j.weight,
      abil: j.abilities.map(a => ({ n: nice(a.ability.name), h: a.is_hidden })),
      stats: STATS.map(([k]) => j.stats.find(s => s.stat.name === k).base_stat),
      art: j.sprites.other['official-artwork'].front_default,
    };
  } catch { throw new Fail('unexpected'); }
}
const typeOf = t => TYPES[t] || TYPES.normal;
function save(p) { S.cache.set(p.id, p); syncSub(); try { localStorage.setItem('cartel.d.' + p.id, JSON.stringify(p)); } catch { /* private mode: memory only */ } }
function restore() {
  try {
    for (let i = 0; i < localStorage.length; i++) {
      const k = localStorage.key(i);
      if (k.startsWith('cartel.d.')) { const p = JSON.parse(localStorage.getItem(k)); S.cache.set(p.id, p); }
    }
  } catch { /* ignore */ }
}

/** The list header counts what has been opened, so the colour in the list has a number. */
function syncSub() { if (S.total) sub.textContent = `${S.total} Pokémon · ${S.cache.size} de ${S.total} abiertos`; }

// ───────── Theme ─────────
let themePref = ['dark', 'light'].includes(qs.get('theme')) ? qs.get('theme') : 'system';
function applyTheme(animate) {
  const set = () => { root.dataset.theme = themePref === 'system' ? (mqDark.matches ? 'dark' : 'light') : themePref; themeColor(); };
  if (animate && !RM() && document.startViewTransition) document.startViewTransition(set); else set(); // every colour cross-fades 250 ms
  $('[data-p=theme]').textContent = 'Tema: ' + { system: 'sistema', light: 'claro', dark: 'oscuro' }[themePref];
}
function themeColor() { // the hero colour also tints the browser chrome
  const d = $('.detail.inked', pane);
  $('meta[name=theme-color]').content = getComputedStyle(d || root).getPropertyValue(d ? '--f1' : '--paper').trim();
}

// ───────── List ─────────
const skRows = n => Array.from({ length: n }, (_, i) =>
  `<div class="sk-row" aria-hidden="true"><i class="sk sk-sprite"></i><span><i class="sk sk-num"></i><i class="sk sk-name" style="width:${[52, 68, 44, 60, 74, 48][i % 6]}%"></i></span></div>`).join('');

function rowHTML(p) {
  const c = S.cache.get(p.id);
  const [t1, t2 = t1] = c ? c.types.map(typeOf) : [];
  return `<li><a class="row${c ? ' inked' : ''}" href="#/pokemon/${p.id}" data-id="${p.id}"${c ? ` style="--b1:${t1[1]};--b2:${t2[1]}"` : ''}
    aria-label="${esc(p.name)}, número ${p.id}${c ? ', guardado' : ''}"${S.sel === p.id ? ' aria-current="true"' : ''}>
    <span class="row__spine"></span>
    <span class="row__in">
      <img class="row__sprite" src="${spriteUrl(p.id)}" alt="" width="96" height="96" loading="lazy" decoding="async">
      <span class="row__text"><span class="row__num mono">#${pad(p.id)}</span><span class="row__name">${esc(p.name)}</span></span>
      <span class="row__mark" aria-hidden="true">${ICON.saved}${ICON.go}</span>
    </span></a></li>`;
}
const rowEl = id => $(`.row[data-id="${id}"]`, rows);
function inkRow(p) {
  const r = rowEl(p.id); if (!r) return;
  const [t1, t2 = t1] = p.types.map(typeOf);
  r.style.setProperty('--b1', t1[1]); r.style.setProperty('--b2', t2[1]);
  r.classList.add('inked'); r.setAttribute('aria-label', `${p.name}, número ${p.id}, guardado`);
}
function mark(id) {
  $('.row[aria-current]', rows)?.removeAttribute('aria-current');
  if (id != null) rowEl(id)?.setAttribute('aria-current', 'true');
}

function setFoot(kind, why = '') {
  S.foot = kind;
  const retry = '<button class="btn btn--small" type="button" data-act="more"><span class="btn__label">Reintentar</span><i class="spin"></i></button>';
  foot.innerHTML = {
    idle: '',
    loading: `<div class="foot__bar"></div>${skRows(2)}<div class="foot__msg" role="status"><p class="mono">Cargando ${S.next + 1}–${S.next + 20}${S.total ? ' de ' + S.total : ''}</p></div>`,
    error: `<div class="foot__msg" role="alert"><p>No se pudo cargar la página siguiente. ${why}</p>${retry}</div>`,
    offline: `<div class="foot__msg" role="status"><p>Hace falta conexión para cargar más.</p>${retry}</div>`,
    end: `<p class="foot__end"><span>Fin de la lista</span><span class="mono">${S.total}</span></p>`,
  }[kind];
}
const nearEnd = () => foot.getBoundingClientRect().top < scroll.getBoundingClientRect().bottom + 500;

async function loadPage(retry) {
  if (S.busy || S.foot === 'end' || ($('.state', body) && !retry)) return;
  const first = !S.items.length, gen = S.gen;
  if (S.forced === 'skeleton') return;
  if (S.offline && !first) return setFoot('offline'); // prototype: only loaded pages count as saved
  S.busy = true;
  if (!first) setFoot('loading');
  try {
    if (S.forced === 'error') { await sleep(700); throw new Fail('server'); }
    if (S.forced === 'empty') { await sleep(500); throw new Fail('offline'); }
    const j = await get(`${API}?limit=20&offset=${S.next}`);
    if (gen !== S.gen) return;
    if (!Array.isArray(j.results)) throw new Fail('unexpected');
    const page = j.results.map(r => ({ id: +r.url.match(/\/(\d+)\/?$/)[1], name: nice(r.name) })); // id from the URL, never the position
    S.total = j.count; S.next += page.length;
    if (first && !page.length) throw new Fail('offline');
    appendRows(page, first);
    setFoot(j.next ? 'idle' : 'end');
    syncSub();
    const b = $('.cover__b', pane); if (b && !$('.cover--preview', pane)) b.textContent = pad(S.total);
  } catch (e) {
    if (gen !== S.gen) return;
    const kind = e instanceof Fail ? e.kind : 'unexpected';
    if (!first) setFoot(kind === 'offline' ? 'offline' : 'error', WHY[kind] || '');
    else listState(kind === 'offline' ? 'empty' : 'error', WHY[kind]);
  } finally {
    if (gen === S.gen) { S.busy = false; stopRefresh(); if (S.foot === 'idle' && nearEnd()) loadPage(); } // keep filling a tall screen
  }
}

function appendRows(page, first) {
  const from = rows.children.length, stagger = first || nearEnd();
  S.items.push(...page); S.lastInsert = performance.now();
  if (first) { // skeleton fades out over the arriving rows; under 150 ms it was never shown
    $('.state', body)?.remove();
    const sk = $('.sk-wrap', body);
    if (sk && performance.now() - S.skAt < 150) sk.remove();
    else if (sk) { sk.style.cssText = 'position:absolute;inset:0 0 auto 0;z-index:2;background:var(--paper)'; anim(sk, { opacity: [1, 0] }, { duration: M.quick, easing: E.exit, fill: 'forwards' }).onfinish = () => sk.remove(); }
  }
  rows.insertAdjacentHTML('beforeend', page.map(rowHTML).join(''));
  // only rows born on screen stagger: 30 ms apart, capped at 8
  if (stagger) [...rows.children].slice(from, from + 8).forEach((li, i) => enter(li, { delay: (first ? 120 : 0) + i * 30 }));
  if (S.sel != null && page.some(p => p.id === S.sel)) rowEl(S.sel).scrollIntoView({ block: 'nearest' }); // a deep link shows its row
}

function listSkeleton() {
  $('.sk-wrap', body)?.remove(); $('.state', body)?.remove(); S.skAt = performance.now();
  rows.before(html(`<div class="sk-wrap">${skRows(9)}<p class="sk-label mono" role="status">Cargando…</p></div>`));
}
function resetList() {
  S.gen++; S.items = []; S.next = 0; S.busy = false;
  rows.innerHTML = ''; setFoot('idle'); scroll.scrollTop = 0;
  listSkeleton(); loadPage();
}
function stopRefresh() { rule.classList.remove('busy'); refreshBtn.classList.remove('busy'); }

// ───────── States: one motif each ─────────
const STATE = {
  error: { motif: '#----', title: 'No pudimos cargar la Pokédex', act: 'retry-list' },
  empty: { motif: '#0000', title: 'Aquí todavía no hay nada', text: 'No hay conexión y este dispositivo aún no tiene datos guardados. Conéctate y vuelve a intentarlo.', act: 'retry-list' },
  derror: { motif: '#----', title: 'No pudimos cargar este Pokémon', act: 'retry-detail' },
  offline: { motif: '#<b>·</b><b>·</b><b>·</b><b>·</b>', title: 'Sin conexión', act: 'retry-detail' },
  notfound: { title: 'Ese Pokémon no existe', text: 'No hay ninguna entrada con ese número en el índice.', link: 'Volver al listado' },
};
function stateEl(kind, { motif, text, shape } = {}) {
  const s = STATE[kind];
  const el = html(`<div class="state state--${kind}" data-kind="${kind}" role="${kind === 'offline' || kind === 'empty' ? 'status' : 'alert'}">
    ${shape ? `<i class="state__shape" style="--src:url(${shape})"></i>` : ''}
    <div class="state__motif" aria-hidden="true">${motif || s.motif}</div>
    <h2 class="state__title">${s.title}</h2>
    <p class="state__body">${text || s.text || ''}</p>
    ${s.link ? `<a class="btn" href="#/">${s.link}</a>` : `<button class="btn" type="button" data-act="${s.act}"><span class="btn__label">Reintentar</span><i class="spin"></i></button>`}
  </div>`);
  queueMicrotask(() => { // after the caller appends it: a template's own document has no running timeline
    if (RM()) anim(el, { opacity: [0, 1] }, { duration: M.quick });
    else [...el.children].forEach((c, i) => c.matches('.state__motif')
      ? anim(c, { opacity: [0, 1], transform: ['scale(.8)', 'none'] }, { duration: M.base, easing: E.enter })
      : enter(c, { delay: 60 * i }));
  });
  return el;
}
/** A retry that fails again does not redraw: the block shakes its head. */
function sameState(host, kind) {
  const el = $(':scope > .state', host);
  if (el?.dataset.kind !== kind) return false;
  $('.btn', el)?.removeAttribute('aria-busy');
  if (!RM()) el.animate({ transform: ['none', 'translateX(-6px)', 'translateX(6px)', 'translateX(-6px)', 'translateX(6px)', 'none'] }, { duration: 300 });
  return true;
}
function listState(kind, why) {
  if (sameState(body, kind)) return;
  $('.sk-wrap', body)?.remove(); $('.state', body)?.remove(); rows.innerHTML = ''; setFoot('idle');
  body.append(stateEl(kind, { text: kind === 'error' ? `${why} Vuelve a intentarlo en un momento.` : '' }));
}

// ───────── Cover ─────────
function coverEl() {
  return html(`<div class="cover">
    <p class="cover__kicker mono">Índice nacional</p>
    <div class="cover__nums" aria-hidden="true"><span class="cover__a hollow">0001</span><span class="cover__b">${S.total ? pad(S.total) : '····'}</span></div>
    <img class="cover__sprite" alt="" hidden>
    <div><h2 class="cover__title">Elige un Pokémon</h2>
    <p class="cover__hint"><kbd>Tab</kbd><kbd>↑</kbd><kbd>↓</kbd><span>recorrer</span><kbd>Enter</kbd><span>abrir</span><kbd>Esc</kbd><span>cerrar</span></p></div>
  </div>`);
}
let previewTimer;
/** Hovering or focusing a row previews it on the cover: sprite and number come from the id, no request. */
function preview(row) {
  clearTimeout(previewTimer);
  previewTimer = setTimeout(() => {
    const c = $('.cover', pane); if (!c || !wide()) return;
    const img = $('.cover__sprite', c), id = row?.dataset.id;
    if (c.dataset.id === id) return;
    c.classList.toggle('cover--preview', !!row); c.dataset.id = id || '';
    $('.cover__a', c).textContent = row ? pad(id) : '0001';
    $('.cover__b', c).textContent = S.total ? pad(S.total) : '····';
    $('.cover__kicker', c).textContent = row ? 'Vista previa' : 'Índice nacional';
    $('.cover__title', c).textContent = row ? $('.row__name', row).textContent : 'Elige un Pokémon';
    img.hidden = !row;
    if (row) { img.src = spriteUrl(id); if (!RM()) anim(img, { opacity: [0, 1], transform: ['scale(.92)', 'none'] }, { duration: M.quick, easing: E.enter }); }
  }, row ? 70 : 200);
}

// ───────── Detail ─────────
function detailEl(idStr, name) {
  const num = /^\d+$/.test(idStr) ? pad(idStr) : idStr.slice(0, 6);
  return html(`<article class="detail" data-id="${esc(idStr)}">
    <div class="bar"><a class="back" href="#/" aria-label="Volver al listado">${ICON.back}</a><span class="bar__title" aria-hidden="true">${name ? esc(name) : ''}</span></div>
    <header class="hero">
      <div class="hero__field"><div class="hero__flood"></div><span class="hero__ghost" aria-hidden="true">${esc(num)}</span></div>
      <div class="hero__art"><i class="hero__shadow"></i><img class="hero__sprite" alt="" src="${spriteUrl(encodeURIComponent(idStr))}" onerror="this.style.visibility='hidden'"><img class="hero__artwork" alt=""></div>
      <div class="hero__id"><p class="hero__num mono">#${esc(num)}</p><h1 class="hero__name" tabindex="-1">${name ? esc(name) : '&nbsp;'}</h1></div>
    </header>
    <div class="data">
      <div aria-hidden="true"><i class="sk sk-chip"></i><i class="sk sk-chip"></i></div>
      <div class="blk--metrics" aria-hidden="true"><i class="sk sk-metric"></i><i class="sk sk-metric"></i></div>
      <div aria-hidden="true"><i class="sk sk-line"></i>${'<i class="sk sk-bar"></i>'.repeat(6)}</div>
      <p class="sk-label mono" role="status">Cargando…</p>
    </div>
  </article>`);
}
function dataHTML(p) {
  return `
    <section class="blk blk--types"><h2 class="lbl">Tipo</h2><div class="chips">${p.types.map(t => `<span class="chip" style="--c:${typeOf(t)[1]}">${typeOf(t) === TYPES[t] ? TYPES[t][0] : esc(nice(t))}</span>`).join('')}</div></section>
    <section class="blk blk--metrics">
      <div class="metric"><h2 class="lbl">Altura</h2><p><b>${dec(p.h / 10)}</b> m</p></div>
      <div class="metric"><h2 class="lbl">Peso</h2><p><b>${dec(p.w / 10)}</b> kg</p></div>
    </section>
    <section class="blk blk--abil"><h2 class="lbl">Habilidades</h2><ul class="abil">${p.abil.map(a => `<li>${esc(a.n)}${a.h ? '<em>oculta</em>' : ''}</li>`).join('')}</ul></section>
    <section class="blk blk--stats">
      <div class="blk__head"><h2 class="lbl">Estadísticas base</h2>
        <div class="seg" role="group" aria-label="Vista de las estadísticas"><button type="button" data-stats="bars">Barras</button><button type="button" data-stats="radar">Radar</button></div></div>
      <div class="stats-body"></div>
    </section>`;
}

// ───────── Stats: radar (default) or bars ─────────
const ORDER = [0, 1, 2, 5, 4, 3]; // clockwise from the top: PS, Ataque, Defensa, Velocidad, Defensa especial, Ataque especial
const RING = 150; // outer ring; inner rings at 50 and 100. 255 is the real maximum, but it makes most shapes tiny.
/** Radius in chart units (outer ring = 100). Above the scale the vertex breaks out of the frame, up to 10 % further at 255. */
const reach = v => v <= RING ? v / RING * 100 : 100 + Math.min(1, (v - RING) / (255 - RING)) * 10;
const spot = (k, r) => [+(r * Math.sin(k * Math.PI / 3)).toFixed(2), +(-r * Math.cos(k * Math.PI / 3)).toFixed(2)];
const hexPts = r => ORDER.map((_, k) => spot(k, r)).join(' ');
let gradId = 0;
function radarHTML(p) {
  const id = 'rg' + ++gradId, over = p.stats.some(v => v > RING);
  return `<div class="radar"><div class="radar__plot">
    <svg viewBox="-90 -104 180 208" aria-hidden="true">
      <defs><linearGradient id="${id}" x1="0" y1="0" x2="1" y2="1"><stop offset=".3" style="stop-color:var(--b1)"/><stop offset=".7" style="stop-color:var(--b2)"/></linearGradient></defs>
      <polygon class="radar__plate" points="${hexPts(100)}"/>
      <g class="radar__grid"><polygon points="${hexPts(100 / 3)}"/><polygon points="${hexPts(200 / 3)}"/>${ORDER.map((_, k) => `<line x2="${spot(k, 100)[0]}" y2="${spot(k, 100)[1]}"/>`).join('')}</g>
      <polygon class="radar__rim" points="${hexPts(100)}"/>
      <polygon class="radar__shape" fill="url(#${id})" points="${hexPts(0)}"/>
      ${ORDER.map((si, k) => p.stats[si] > RING ? `<polygon class="dot" data-rot="${k * 60}" points="0,-2 6,12 -6,12"/>` : '<rect class="dot" x="-3.4" y="-3.4" width="6.8" height="6.8"/>').join('')}
      <g class="radar__ticks">${[1, 2, 3].map(n => { const c = Math.cos(Math.PI / 6), d = n * 100 / 3 * c - 5, x = +(d * .5).toFixed(2), y = +(-d * c).toFixed(2), t = String(n * RING / 3), w = t.length * 5.4 + 4; return `<rect x="${+(x - w / 2).toFixed(2)}" y="${+(y - 5.2).toFixed(2)}" width="${w}" height="10.4"/><text x="${x}" y="${y}">${t}</text>`; }).join('')}</g>
    </svg>
    ${ORDER.map((si, k) => { const v = p.stats[si], o = v > RING; return `<div class="ax ax--${k}${o ? ' ax--over' : ''}" role="img" aria-label="${STATS[si][1]}, ${v}${o ? ', supera la escala' : ''}"><b data-to="${v}">0</b><span>${STATS[si][1]}</span></div>`; }).join('')}
  </div>
  <div class="radar__info">
    <button type="button" class="info-btn" data-info aria-expanded="false" aria-controls="${id}-tip" aria-label="Cómo leer el radar"><span class="info-btn__glyph" aria-hidden="true">i</span></button>
    ${over ? '<p class="radar__key mono"><b>▲ supera 150</b></p>' : ''}
    <div class="tip" id="${id}-tip" role="status" hidden>
      <strong class="tip__title">Escala del radar</strong>
      <ul class="tip__rows"><li><b>50</b><span>línea interior</span></li><li><b>100</b><span>línea media</span></li><li><b>150</b><span>borde</span></li></ul>
    </div>
  </div></div>`;
}
const barsHTML = p => STATS.map(([, label], i) => `<div class="stat" role="img" aria-label="${label}, ${p.stats[i]} de 255">
  <span class="stat__label">${label}</span><span class="stat__val mono" data-to="${p.stats[i]}">0</span>
  <span class="stat__track"><i class="stat__fill" style="--v:${Math.min(1, p.stats[i] / 255)}"></i></span></div>`).join('');

/** The shape grows from the centre on the spring, one vertex every 40 ms. One clock drives all six. */
function growRadar(el, vals, delay) {
  const shape = $('.radar__shape', el), dots = [...el.querySelectorAll('.dot')], goal = vals.map(reach);
  const draw = at => {
    const P = goal.map((r, k) => spot(k, r * at(k)));
    shape.setAttribute('points', P.join(' '));
    dots.forEach((d, k) => d.setAttribute('transform', `translate(${P[k]}) rotate(${d.dataset.rot || 0})`));
  };
  if (RM()) return draw(() => 1);
  draw(() => 0);
  const t0 = performance.now() + delay, end = SP.settle.duration + 5 * 40;
  (function tick(now) {
    if (!el.isConnected) return;
    const t = now - t0;
    if (t >= end) return draw(() => 1);
    draw(k => SP.settle.at(t - k * 40));
    requestAnimationFrame(tick);
  })(performance.now());
}

function drawStats(d, p, t = 0) {
  const body = $('.stats-body', d); if (!body) return;
  const radar = S.stats === 'radar', total = p.stats.reduce((a, b) => a + b, 0);
  d.querySelectorAll('[data-stats]').forEach(b => b.setAttribute('aria-pressed', b.dataset.stats === S.stats));
  body.className = 'stats-body stats-body--' + S.stats;
  body.innerHTML = (radar ? radarHTML(p) : barsHTML(p))
    + `<div class="total" role="img" aria-label="Total, ${total}"><span class="total__label">Total</span><span class="total__val" data-to="${total}">0</span></div>`;
  if (radar) growRadar(body, ORDER.map(si => p.stats[si]), t);
  if (radar && qs.get('info') === '1') body.querySelector('[data-info]').click(); // for screenshots
  if (!RM()) {
    body.querySelectorAll('.ax, .radar__key').forEach((a, k) => anim(a, { opacity: [0, 1] }, { duration: M.base, delay: t + k * 40 }));
    body.querySelectorAll('.stat').forEach((s, i) => { // bars fill on the spring, 60 ms apart
      anim(s, { opacity: [0, 1] }, { duration: M.quick, delay: t + i * 60 });
      anim($('.stat__fill', s), { transform: ['scaleX(0)', 'none'] }, { duration: SP.settle.duration, delay: t + i * 60, easing: SP.settle.easing });
    });
    enter($('.total', body), { delay: t + (radar ? 240 : 360) });
  }
  body.querySelectorAll('[data-to]').forEach((v, i) => countUp(v, +v.dataset.to, t + i * (radar ? 40 : 60)));
}

function fit(el, min = 26) { // long names shrink to the width instead of wrapping
  if (!el) return;
  el.style.fontSize = '';
  let s = parseFloat(getComputedStyle(el).fontSize);
  while (el.scrollWidth > el.clientWidth + 1 && s > min) el.style.fontSize = (s -= 2) + 'px';
}

function cancelFlight() { S.flight?.cancel(); S.flight = null; }
/** A copy of the row sprite flies to the artwork slot and lands, slightly past, on its contact shadow. */
function fly(from, d, id) {
  const slot = $('.hero__sprite', d), to = slot.getBoundingClientRect();
  const f = Object.assign(new Image(), { src: spriteUrl(id), className: 'flyer', alt: '' });
  Object.assign(f.style, { left: to.left + 'px', top: to.top + 'px', width: to.width + 'px', height: to.height + 'px' });
  document.body.append(f); slot.style.visibility = 'hidden';
  const a = f.animate({ transform: [`translate(${from.left - to.left}px,${from.top - to.top}px) scale(${from.width / to.width})`, 'none'] },
    { duration: SP.settle.duration, easing: SP.settle.easing });
  anim($('.hero__shadow', d), { opacity: [0, .16], transform: ['scaleX(.3)', 'none'] }, { duration: M.base, delay: SP.settle.duration * .45, easing: E.enter });
  const land = () => { f.remove(); slot.style.visibility = ''; };
  S.flight = a; a.done = a.finished.then(land, land);
}

/** Types are known: the colour floods in from the tap, then chips, metrics and bars arrive. */
function ink(d, p, origin, delay = 0) {
  const [t1, t2 = t1] = p.types.map(typeOf);
  [['--b1', t1[1]], ['--b2', t2[1]], ['--d1', t1[2]], ['--d2', t2[2]]].forEach(([k, v]) => d.style.setProperty(k, v));
  d.classList.add('inked'); themeColor(); document.title = p.name;
  const name = $('.hero__name', d);
  if (name.textContent !== p.name) { name.textContent = p.name; fit(name); enter(name, { delay }); }
  $('.bar__title', d).textContent = `#${pad(p.id)} ${p.name}`;

  const hero = $('.hero', d), flood = $('.hero__flood', d), r = hero.getBoundingClientRect();
  if (RM()) anim(flood, { opacity: [0, 1] }, { duration: M.quick });
  else {
    const x = (origin ? origin.x : r.left + r.width / 2) - r.left, y = (origin ? origin.y : r.top + r.height / 2) - r.top;
    const R = Math.hypot(Math.max(x, r.width - x), Math.max(y, r.height - y));
    anim(flood, { clipPath: [`circle(0px at ${x}px ${y}px)`, `circle(${R}px at ${x}px ${y}px)`] }, { duration: M.emphasis, delay, easing: E.enter });
  }

  const data = $('.data', d); data.innerHTML = dataHTML(p);
  const t = delay + 100;
  if (RM()) anim(data, { opacity: [0, 1] }, { duration: M.quick });
  else {
    data.querySelectorAll('.lbl').forEach(l => anim(l, { opacity: [0, 1] }, { duration: M.base, delay: t }));
    data.querySelectorAll('.chip').forEach((c, i) => anim(c, { opacity: [0, 1], transform: ['scale(.8)', 'none'] }, { duration: M.base, delay: t + i * 60, easing: E.enter }));
    data.querySelectorAll('.metric p, .abil').forEach((m, i) => enter(m, { delay: t + 120 + i * 60 }));
    anim($('.seg', data), { opacity: [0, 1] }, { duration: M.base, delay: t });
  }
  drawStats(d, p, t + 200);

  if (p.art) { // the artwork dissolves over the pixel sprite once decoded, then settles on the spring
    const art = $('.hero__artwork', d), px = $('.hero__sprite', d);
    art.alt = `Ilustración oficial de ${p.name}`;
    art.onload = () => (S.flight?.done || Promise.resolve()).then(() => {
      art.style.opacity = 1; px.style.opacity = 0;
      anim(art, { opacity: [0, 1] }, { duration: RM() ? M.quick : M.base });
      anim(px, { opacity: [1, 0] }, { duration: RM() ? M.quick : M.base });
      if (!RM()) $('.hero__art', d).animate({ scale: [.94, 1] }, { duration: SP.settle.duration, easing: SP.settle.easing });
    });
    art.src = p.art;
  }
  inkRow(p);
}

function detailState(d, kind, idStr, name) {
  cancelFlight();
  $('.hero', d)?.remove(); $('.data', d)?.remove();
  if (sameState(d, kind)) return;
  $(':scope > .state', d)?.remove();
  const isId = /^\d+$/.test(idStr);
  d.append(stateEl(kind, {
    motif: kind === 'notfound' ? '#' + esc(isId ? pad(idStr) : idStr.slice(0, 5)) : '',
    shape: kind === 'offline' && isId ? spriteUrl(idStr) : '',
    text: kind === 'offline' ? `${name ? esc(name) : 'Este Pokémon'} todavía no está guardado en este dispositivo. Los que ya abriste llevan una marca en la lista.`
      : kind === 'derror' ? name : '',
  }));
}

async function loadDetail(d, idStr, tap) {
  const seq = S.seq, id = /^\d+$/.test(idStr) ? +idStr : null;
  const known = id && (S.cache.get(id) || S.items.find(p => p.id === id));
  const cached = id && S.cache.get(id);
  if (id === null || S.forced === 'notfound') return detailState(d, 'notfound', idStr);
  if (S.forced === 'skeleton') return;
  if (!cached && S.offline) return detailState(d, 'offline', idStr, known?.name);
  if (!$('.hero', d)) { const fresh = detailEl(idStr, known?.name); d.replaceChildren(...fresh.children); fit($('.hero__name', d)); wire(d); }
  const t0 = performance.now();
  if (tap && !RM()) fly(tap.rect, d, id);
  const origin = tap && { x: tap.x, y: tap.y }, lead = wide() ? M.fast : 60;
  if (cached) return ink(d, cached, origin, lead);
  try {
    S.ctl = new AbortController();
    const p = compact(await get(`${API}/${id}`, S.ctl.signal));
    save(p);
    if (seq === S.seq) ink(d, p, origin, Math.max(0, lead - (performance.now() - t0)));
  } catch (e) {
    if (e.name === 'AbortError' || seq !== S.seq) return;
    const kind = e instanceof Fail ? e.kind : 'unexpected';
    detailState(d, kind === 'notfound' ? 'notfound' : kind === 'offline' ? 'offline' : 'derror', idStr, kind === 'offline' ? known?.name : WHY[kind]);
  }
}

/** Input-driven motion only: the ghost numeral scrolls at half speed and the bar collapses; the pointer drifts the art. */
function wire(d) {
  const hero = $('.hero', d), ghost = $('.hero__ghost', d), art = $('.hero__art', d);
  d.onscroll = () => {
    d.classList.toggle('scrolled', d.scrollTop > 24);
    if (!RM()) ghost.style.transform = `translateY(${d.scrollTop * .5}px)`;
  };
  hero.onpointermove = e => {
    if (RM() || e.pointerType !== 'mouse' || d.scrollHeight > d.clientHeight) return;
    const r = hero.getBoundingClientRect(), dx = (e.clientX - r.left) / r.width - .5, dy = (e.clientY - r.top) / r.height - .5;
    art.style.transform = `translate(${dx * 12}px,${dy * 12}px)`; ghost.style.transform = `translate(${dx * -18}px,${dy * -18}px)`;
  };
  hero.onpointerleave = () => { art.style.transform = ghost.style.transform = ''; };
}

function showDetail(idStr, tap) {
  S.seq++; S.ctl?.abort(); cancelFlight(); S.paneAnim?.cancel(); clearTimeout(previewTimer);
  const id = /^\d+$/.test(idStr) ? +idStr : null;
  const known = id && (S.cache.get(id) || S.items.find(p => p.id === id));
  S.sel = id; mark(id); document.title = known ? known.name : 'Pokédex';
  app.dataset.route = 'detail'; list.inert = !wide();
  const d = detailEl(idStr, known?.name), old = [...pane.children];
  pane.append(d); fit($('.hero__name', d)); wire(d);
  loadDetail(d, idStr, tap); // measures the flight target before any entrance transform starts
  if (wide()) { // fade through: old out, new in rising 12 px
    old.forEach(o => { o.style.pointerEvents = 'none'; anim(o, { opacity: [1, 0] }, { duration: RM() ? M.quick : M.fast, easing: E.exit, fill: 'forwards' }).onfinish = () => o.remove(); });
    enter(d, { delay: M.fast });
  } else {
    old.forEach(o => o.remove());
    anim(d, { opacity: [0, 1] }, { duration: M.quick });
  }
  const name = $('.hero__name', d); // gone if the detail went straight to a state
  if (name && known && !RM()) anim(name, { opacity: [0, 1], transform: ['translateY(18px) scale(1.1)', 'none'] }, // the name lands
    { duration: SP.settle.duration, delay: wide() ? M.fast : 40, easing: SP.settle.easing });
  if (tap?.keyboard) (name || $('.state .btn', d))?.focus({ preventScroll: true }); // Enter moves focus into the detail, Esc returns
}

/** Phone layout, going back: the sprite returns from the artwork slot to its row. No flight under reduced motion. */
function flyBack(id) {
  const row = id != null && rowEl(id), slot = $('.detail .hero__art', pane);
  if (!row || !slot || RM()) return;
  const from = slot.getBoundingClientRect();
  if (from.bottom < 60 || from.top > innerHeight) return; // the artwork was scrolled away: nothing to fly from
  row.scrollIntoView({ block: 'nearest' });
  const img = $('.row__sprite', row); if (!img) return;
  const to = img.getBoundingClientRect();
  const f = Object.assign(new Image(), { src: spriteUrl(id), className: 'flyer', alt: '' });
  Object.assign(f.style, { left: to.left + 'px', top: to.top + 'px', width: to.width + 'px', height: to.height + 'px' });
  document.body.append(f); img.style.visibility = 'hidden';
  f.animate({ opacity: [0, 1] }, { duration: M.fast }); // takes over from the artwork as the page fades
  const a = f.animate({ transform: [`translate(${from.left - to.left}px,${from.top - to.top}px) scale(${from.width / to.width})`, 'none'] },
    { duration: M.emphasis, easing: E.move });
  const land = () => { f.remove(); img.style.visibility = ''; };
  S.flight = a; a.done = a.finished.then(land, land);
}

function showList() {
  const was = S.sel;
  S.seq++; S.ctl?.abort(); cancelFlight(); S.paneAnim?.cancel();
  S.sel = null; mark(null); document.title = 'Pokédex';
  const cover = coverEl();
  const settle = () => { app.dataset.route = 'list'; list.inert = false; pane.replaceChildren(cover); themeColor(); };
  if (app.dataset.route !== 'detail') return settle();
  if (wide()) {
    [...pane.children].forEach(o => { anim(o, { opacity: [1, 0] }, { duration: M.fast, easing: E.exit, fill: 'forwards' }).onfinish = () => o.remove(); });
    app.dataset.route = 'list'; pane.append(cover); enter(cover, { delay: M.fast });
    $('.detail', pane)?.classList.remove('inked'); themeColor();
  } else { // exits are faster than entrances and never stagger
    flyBack(was);
    S.paneAnim = pane.animate({ opacity: [1, 0] }, { duration: M.quick, easing: E.exit });
    S.paneAnim.onfinish = settle;
  }
}

function route() {
  const m = location.hash.match(/^#\/pokemon\/([^/]+)$/), tap = S.tap; S.tap = null;
  if (!m) return showList();
  const idStr = decodeURIComponent(m[1]);
  showDetail(idStr, tap && String(tap.id) === idStr ? tap : null);
}

// ───────── Events ─────────
rows.addEventListener('click', e => { // remember where the tap happened: the flight and the flood start there
  const r = e.target.closest('.row'); if (!r || e.metaKey || e.ctrlKey) return;
  const rect = $('.row__sprite, .row__nosprite', r).getBoundingClientRect(), keyboard = e.detail === 0;
  S.tap = { id: r.dataset.id, rect, keyboard, x: keyboard ? rect.right : e.clientX, y: keyboard ? rect.top + rect.height / 2 : e.clientY };
  if (r.getAttribute('aria-current')) { e.preventDefault(); S.tap = null; }
});
rows.addEventListener('load', e => { // sprite arrival, unless it was already decoded
  if (!e.target.matches('.row__sprite') || RM() || performance.now() - S.lastInsert < 40) return;
  anim(e.target, { opacity: [0, 1], transform: ['scale(.6)', 'none'] }, { duration: M.base, easing: E.pop });
}, true);
rows.addEventListener('error', e => { // a missing image never breaks the row
  if (e.target.matches('.row__sprite')) e.target.replaceWith(html('<span class="row__nosprite" aria-hidden="true">?</span>'));
}, true);
rows.addEventListener('keydown', e => {
  if (e.key !== 'ArrowDown' && e.key !== 'ArrowUp') return;
  const li = e.target.closest('li'), to = e.key === 'ArrowDown' ? li?.nextElementSibling : li?.previousElementSibling;
  if (to) { e.preventDefault(); to.firstElementChild.focus(); }
});
rows.addEventListener('pointerover', e => { const r = e.target.closest('.row'); if (r && e.pointerType === 'mouse') preview(r); });
rows.addEventListener('pointerleave', () => preview(null));
rows.addEventListener('focusin', e => { const r = e.target.closest('.row'); if (r?.matches(':focus-visible')) preview(r); });
rows.addEventListener('focusout', () => preview(null));

document.addEventListener('keydown', e => {
  if (e.key !== 'Escape' || S.sel == null && !$('.detail', pane)) return;
  const id = S.sel; location.hash = '#/'; rowEl(id)?.focus();
});
document.addEventListener('click', async e => {
  const b = e.target.closest('[data-act]'); if (!b) return;
  b.setAttribute('aria-busy', 'true');
  if (b.dataset.act === 'more') { S.busy = false; if (S.offline) { await sleep(500); b.removeAttribute('aria-busy'); } else { S.foot = 'idle'; loadPage(); } }
  if (b.dataset.act === 'retry-list') { S.busy = false; loadPage(true); } // a repeat failure keeps the block and shakes it
  if (b.dataset.act === 'retry-detail') { await sleep(400); const d = $('.detail', pane); if (d) loadDetail(d, d.dataset.id, null); }
});
// Info tip of the radar: opens on press, closes on a second press, a press anywhere else, or Escape.
// While it is open the chart labels its own rings, so the explanation and the drawing say the same thing.
const closeTip = refocus => {
  const b = document.querySelector('[data-info][aria-expanded="true"]'); if (!b) return false;
  b.setAttribute('aria-expanded', 'false'); document.getElementById(b.getAttribute('aria-controls')).hidden = true;
  b.closest('.radar').classList.remove('is-info'); if (refocus) b.focus();
  return true;
};
document.addEventListener('click', e => {
  const b = e.target.closest('[data-info]');
  if (!b) { if (!e.target.closest('.tip')) closeTip(false); return; }
  const wasOpen = b.getAttribute('aria-expanded') === 'true'; closeTip(false); if (wasOpen) return;
  const t = document.getElementById(b.getAttribute('aria-controls'));
  b.setAttribute('aria-expanded', 'true'); t.hidden = false; b.closest('.radar').classList.add('is-info');
  t.classList.toggle('tip--below', b.getBoundingClientRect().top - t.offsetHeight - 8 < 72); // no room above: open below
});
document.addEventListener('keydown', e => { if (e.key === 'Escape' && closeTip(true)) e.stopPropagation(); }, true); // before the detail's own Escape
pane.addEventListener('click', e => { // Radar | Barras
  const b = e.target.closest('[data-stats]'); if (!b || b.dataset.stats === S.stats) return;
  S.stats = b.dataset.stats;
  const d = b.closest('.detail'), p = S.cache.get(+d.dataset.id);
  if (p) drawStats(d, p);
});
refreshBtn.addEventListener('click', () => { rule.classList.add('busy'); refreshBtn.classList.add('busy'); resetList(); });
new IntersectionObserver(es => { if (es.some(x => x.isIntersecting) && S.foot === 'idle' && S.items.length) loadPage(); }, { root: scroll, rootMargin: '500px' }).observe(foot);
new ResizeObserver(() => fit($('.hero__name', pane))).observe(pane);
mqWide.addEventListener('change', () => { list.inert = !wide() && app.dataset.route === 'detail'; });
mqDark.addEventListener('change', () => applyTheme(true));
mqRM.addEventListener('change', () => syncProto());
window.addEventListener('hashchange', route);
document.fonts?.ready.then(() => fit($('.hero__name', pane)));

// ───────── Prototype controls ─────────
function syncProto() {
  root.classList.toggle('rm', RM());
  banner.classList.toggle('on', S.offline);
  $('[data-p=offline]').setAttribute('aria-pressed', S.offline);
  $('[data-p=rm]').setAttribute('aria-pressed', S.rm);
  proto.querySelectorAll('[data-s]').forEach(b => b.setAttribute('aria-pressed', b.dataset.s === (S.forced || '')));
}
proto.addEventListener('click', e => {
  const b = e.target.closest('button'); if (!b) return;
  if (b.dataset.p === 'theme') { themePref = { system: 'light', light: 'dark', dark: 'system' }[themePref]; applyTheme(true); }
  if (b.dataset.p === 'rm') S.rm = !S.rm;
  if (b.dataset.p === 'offline') {
    S.offline = !S.offline;
    if (!S.offline) { // back online: retry what failed for lack of network
      $('#banner-text').textContent = 'Conexión restablecida';
      if (S.foot === 'offline') { S.foot = 'idle'; setFoot('idle'); if (nearEnd()) loadPage(); }
      const d = $('.detail', pane); if (d && $('.state--offline', d)) loadDetail(d, d.dataset.id, null);
    } else $('#banner-text').textContent = 'Sin conexión · mostrando datos guardados';
  }
  if ('s' in b.dataset) {
    S.forced = b.dataset.s || null;
    syncProto();
    if (S.forced === 'notfound') { if (location.hash === '#/pokemon/99999') route(); else location.hash = '#/pokemon/99999'; return; }
    const st = $('.state', body); st?.remove();
    if (location.hash.startsWith('#/pokemon/') && (S.forced || $('.state', pane))) location.hash = '#/';
    resetList();
  }
  syncProto();
});

// ───────── Self-check: ?check=1 ─────────
function selfCheck() {
  const lum = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255).map(c => c <= .03928 ? c / 12.92 : ((c + .055) / 1.055) ** 2.4).reduce((a, c, i) => a + c * [.2126, .7152, .0722][i], 0);
  const cr = (a, b) => (Math.max(lum(a), lum(b)) + .05) / (Math.min(lum(a), lum(b)) + .05);
  const bad = Object.entries(TYPES).filter(([, [, b, d]]) => cr('#141A15', b) < 4.5 || cr('#E1E6E2', d) < 4.5).map(([k]) => k);
  console.assert(!bad.length, 'on-colour below 4.5:1 for', bad);
  console.assert(SP.settle.peak > 1 && SP.settle.peak < 1.05 && SP.press.duration < SP.settle.duration, 'springs out of range', SP);
  console.assert(reach(75) === 50 && reach(150) === 100 && reach(255) === 110 && SP.settle.at(0) === 0 && SP.settle.at(9e3) === 1, 'radar scale');
  console.assert(pad(6) === '0006' && pad(10001) === '10001' && nice('mr-mime') === 'Mr Mime' && dec(1.7) === '1,7', 'formatting');
  document.title = bad.length ? 'CHECK FAILED' : 'CHECK OK';
}

// ───────── Launch ─────────
restore();
applyTheme(false);
syncProto();
if (!location.hash) history.replaceState(null, '', location.pathname + location.search + '#/');
if (S.forced === 'notfound' && !location.hash.startsWith('#/pokemon/')) history.replaceState(null, '', location.pathname + location.search + '#/pokemon/99999');
if (!RM()) { // once per process: the title's weight settles while the rule draws left to right
  anim(title, { opacity: [0, 1], fontWeight: [500, 800] }, { duration: M.emphasis, easing: E.enter });
  anim(rule, { transform: ['scaleX(0)', 'none'] }, { duration: M.slow, easing: E.enter });
  anim(sub, { opacity: [0, 1] }, { duration: M.base, delay: 200 });
}
listSkeleton();
route();
loadPage();
if (qs.has('check')) selfCheck();
