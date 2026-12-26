'use strict';
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
$$('[data-project-version]').forEach(el => { el.textContent = 'v' + ProjectManifest.version; });

/* ─── page tab switcher ─── */
(function() {
  const pages = $$('main div[data-page]');
  const navLinks = $$('nav.jump a[data-page]');
  function showPage(id) {
    if (id !== 'studio') stopLiveAudio();
    pages.forEach(p => { p.hidden = p.dataset.page !== id; });
    navLinks.forEach(a => {
      if (a.dataset.page === id) a.setAttribute('aria-current', 'page');
      else a.removeAttribute('aria-current');
    });
    window.scrollTo(0, 0);
    requestAnimationFrame(() => { fitStage(); fitPresets(); fitHero(); });
  }
  window.showPage = showPage;
  $$('a[data-page]').forEach(a => {
    a.addEventListener('click', e => { e.preventDefault(); showPage(a.dataset.page); });
  });
})();

/* ─── config model & schema ─────────────────────────────────────── */
const HYPR = HostDefaults.hyprland;
const EXISTING = Object.fromEntries(Object.entries(ConfigSchema).map(([key, entry]) => [key, entry.default]));
const LOOK_DEFAULTS = { ...EXISTING, ...HYPR };
const DEFAULTS = PresetCodec.browser(LOOK_DEFAULTS);
const nativeState = PresetCodec.fromBrowser;

const VIZ = Schema.VIZ;
const PBS = Schema.PBS;
const ORBITS = Schema.ORBITS;
const PALETTES = Schema.PALETTES;
const SWATCHES = Schema.SWATCHES;
const BGSWATCHES = Schema.BGSWATCHES;
const isPill = s => Schema.isPill(s);
const sizeOf = s => Layouts.size(nativeState(s));
const pct = Schema.pct;
const PRESETS = Schema.PRESETS.map(p => ({ ...p, s: PresetCodec.browser(p.s) }));

/* ─── sample music ─────────────────────────────────────────────── */
const TRACKS = [
  { title: 'A Little Further', artist: 'Northbound', album: 'Open Horizons', year: 2026, len: 238, app: 'Spotify', genre: 'Indie folk', no: 3, of: 11, format: 'Ogg Vorbis · 320 kbps',
    lyrics: ['Take the long road home tonight', 'where the hills forget the light', 'just a little further now', 'I can hear the morning somehow'],
    pal: { accent: '#bfdc9f', p1: '#c9c48a', p2: '#4d6a58', p3: '#17271f' },
    cover: "url('assets/studio/covers/open-horizons.svg')" },
  { title: 'Neon Hours', artist: 'Velvet Static', album: 'Afterglow City', year: 2025, len: 204, app: 'Tidal', genre: 'Synthwave', no: 1, of: 9, format: 'FLAC · 44.1 kHz · 16-bit',
    lyrics: ['City lights in violet rain', 'every signal calls your name', 'we were neon, we were gold', 'running hot and never old'],
    pal: { accent: '#ff6fb0', p1: '#ff3d8b', p2: '#5b2cff', p3: '#140b30' },
    cover: "url('assets/studio/covers/afterglow-city.svg')" },
  { title: 'After the Rain', artist: 'Lumen Coast', album: 'Tidewater', year: 2026, len: 262, app: 'Elisa', genre: 'Ambient pop', no: 7, of: 12, format: 'FLAC · 96 kHz · 24-bit',
    lyrics: ['Salt on the window, sun on the sea', 'the storm took the noise away from me', 'after the rain there is only the tide', 'and everything quiet we held inside'],
    pal: { accent: '#f5b26b', p1: '#f2a65a', p2: '#1f6f78', p3: '#0b2328' },
    cover: "url('assets/studio/covers/tidewater.svg')" },
];
const LONG = { title: 'Everything We Said Before the Summer Ended (Extended Night Version)', artist: 'Northbound feat. Ada Lin' };

const P = { playing: true, pos: 91, track: 0, shuffle: false, repeat: false, volume: .8, sysAccent: '#5ef2c1' };
const fmtTime = s => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;
const esc = s => String(s || '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const initials = s => (s || '').split(/\s+/).slice(0, 2).map(w => w[0]).join('').toUpperCase();
const hashHue = s => { let h = 0; for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) % 360; return h; };
const ICONS = {
  play: 'M8 5v14l11-7z', pause: 'M6 19h4V5H6v14zm8-14v14h4V5h-4z',
  prev: 'M6 6h2v12H6zm3.5 6 8.5 6V6z', next: 'M6 18l8.5-6L6 6v12zM16 6v12h2V6h-2z',
  shuffle: 'M10.59 9.17 5.41 4 4 5.41l5.17 5.17 1.42-1.41zM14.5 4l2.04 2.04L4 18.59 5.41 20 17.96 7.46 20 9.5V4h-5.5zm.33 9.42-1.41 1.41 3.13 3.13L14.5 20H20v-5.5l-2.04 2.04-3.13-3.12z',
  repeat: 'M7 7h10v3l4-4-4-4v3H5v6h2V7zm10 10H7v-3l-4 4 4 4v-3h12v-6h-2v4z',
  note: 'M12 3v10.55c-.59-.34-1.27-.55-2-.55-2.21 0-4 1.79-4 4s1.79 4 4 4 4-1.79 4-4V7h4V3h-6z',
};
const icon = name => `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${ICONS[name] || ''}"/></svg>`;
const appName = d => d.t.app || 'Player';
const lyricIndexAt = t => Math.min(t.lyrics.length - 1, Math.floor(P.pos / (t.len / t.lyrics.length)));
const lyricAt = t => t.lyrics[lyricIndexAt(t)];

let colorTime = 0;
function derive(s, status) {
  const t = TRACKS[P.track];
  const hasPlayer = status !== 'idle';
  const playing = hasPlayer && (status === 'demo' || (status !== 'paused' && P.playing));
  const surf = s.showBg ? s.surfaceStyle : 'none';
  const canonical = nativeState(s);
  const appearance = ColourStyle.appearance(canonical, P.sysAccent, '#eff0f1', t.pal.accent, hasPlayer && status !== 'nocover');
  const {light, text} = appearance, accent = ColourStyle.hex(appearance.wave);
  const dock = s.useSystemDockBg ? (light ? '#2a33241a' : '#00000047') : `color-mix(in srgb,${s.customDockBgColor} 55%,transparent)`;
  const dockSoft = s.useSystemDockBg ? '#ffffff1f' : s.customDockBgColor;
  const dockOutline = s.useSystemDockBg ? '#00000014' : s.customDockBgColor;
  const dockTinted = s.useSystemDockBg ? `color-mix(in srgb,${accent} 28%,transparent)` : s.customDockBgColor;
  const linked = ColourStyle.linked(canonical, accent, appearance.control, P.sysAccent, t.pal.p1, t.pal.p2, bands(colorTime).high, colorTime);
  const control = ColourStyle.hex(linked.control), controlAccent = ColourStyle.hex(linked.controlAccent);
  const progress = ColourStyle.hex(linked.progressWave), pg1 = ColourStyle.hex(linked.start), pg2 = ColourStyle.hex(linked.end);
  const pgStops = linked.progressStops.map(ColourStyle.hex);
  return { t, hasPlayer, playing, surf, light, accent, text, control, controlAccent, progress, dock, dockSoft, dockOutline, dockTinted, pg1, pg2, pgStops };
}
const colorVars = d => `--accent:${d.accent};--text:${d.text};--control:${d.control};--control-accent:${d.controlAccent};--progress:${d.progress};--dock:${d.dock};--dock-soft:${d.dockSoft};--dock-outline:${d.dockOutline};--dock-tinted:${d.dockTinted};--pg1:${d.pg1};--pg2:${d.pg2};${d.pgStops.length ? `--pg-fill:linear-gradient(90deg,${(d.pgStops.length === 1 ? [d.pgStops[0], d.pgStops[0]] : d.pgStops).join(',')});--ring-fill:conic-gradient(${d.pgStops.map((c,i) => `${c} calc(var(--p) * ${i / Math.max(1,d.pgStops.length-1)*360}deg)`).join(',')},#ffffff26 0);` : ''}`;

function artHTML(s, d, size, o) {
  const shape = s.artShape, cls = ['art', shape, 'b-' + s.artBorder];
  if (!o.coverOK) cls.push('empty', 'fb-' + s.artFallback);
  if ((shape === 'vinyl' || shape === 'cd') && d.playing && o.coverOK) cls.push('spin');
  if (s.artGlow && o.coverOK) cls.push('glow');
  if (s.artTilt) cls.push('tilt');
  if (s.artReflect && !o.small) cls.push('reflect');
  if (s.artGrayPaused && d.hasPlayer && !d.playing) cls.push('gray');
  if (s.artClick === 'zoom' && o.coverOK) cls.push('zoomable');
  let inner = '';
  if (!o.coverOK) inner = s.artFallback === 'letters' && o.title ? `<b>${esc(initials(o.title))}</b>` : s.artFallback === 'gradient' && o.title ? '' : icon('note');
  const act = s.artClick !== 'none' && o.coverOK && !o.small ? 'data-act="art"' : '';
  const art = `<div class="${cls.join(' ')}" ${act} style="--a:${size}px;--fh:${hashHue(o.title || 'x')}">${inner}</div>`;
  if (!o.ring) return art;
  const wr = ['circle', 'vinyl', 'cd'].includes(shape) ? 'round' : shape === 'squircle' ? 'sq' : '';
  return `<div class="artwrap ${wr}" style="--a:${size}px">${art}<i class="rg"></i></div>`;
}
function dockHTML(s, playing) {
  const b = (n, cls = '') => `<button class="${cls}" data-act="${n}" aria-label="${n}">${icon(n)}</button>`;
  return `<div class="dock ${s.dockStyle}">${s.showShuffleRepeat ? b('shuffle', 'xs' + (P.shuffle ? ' on' : '')) : ''}${s.showSkipButtons ? b('prev') : ''}<button class="play" data-act="play" aria-label="${playing ? 'Pause' : 'Play'}">${icon(playing ? 'pause' : 'play')}</button>${s.showSkipButtons ? b('next') : ''}${s.showShuffleRepeat ? b('repeat', 'xs' + (P.repeat ? ' on' : '')) : ''}</div>`;
}
function pbHTML(style, o, on, len, fixed) {
  if (style === -1) return '';
  const rem = o.timeFormat === 'remaining';
  const el = fixed == null ? fmtTime(P.pos) : '1:31';
  const tot = rem ? '-' + fmtTime(len - (fixed == null ? P.pos : 91)) : fmtTime(len);
  return `<div class="pb pb${style} ${o.showTimes ? '' : 'notimes'} ${on ? 'on' : ''} ${o.textAlign === 'center' ? 'center' : ''}" data-act="seek" ${fixed != null ? `style="--p:${fixed}"` : ''}><div class="track"><div class="fill"><i class="sweep"></i></div><i class="knob"></i></div><canvas data-c="seek"></canvas><div class="times"><span ${fixed == null ? 'data-el' : ''}>${el}</span><span ${fixed == null && rem ? 'data-rem' : ''}>${tot}</span></div></div>`;
}
function detailRows(s, d) {
  const t = d.t, map = {
    album: ['Album', `${esc(t.album)} (${t.year})`], track: ['Track', `${t.no} of ${t.of}`], genre: ['Genre', t.genre],
    length: ['Length', fmtTime(t.len)], format: ['Format', t.format], player: ['Player', appName(d)],
    volume: ['Volume', `<span class="vb" style="--v:${P.volume}"><i></i></span>`],
  };
  return Schema.fields(s.detailFields).filter(k => map[k]).map(k => `<dt>${map[k][0]}</dt><dd>${map[k][1]}</dd>`).join('');
}
function surfHTML(s, cls, fill) {
  const liquid = cls === 'liquid';
  const glass = cls === 'glass' || liquid;
  const extra = glass ? ` t-${s.glassTint}${liquid && s.glassRefraction > .02 ? ' refract' : ''}` : '';
  return `<div class="surf s-${cls}${extra}" style="opacity:${s.artBgTransparency};--bgc:${fill};--blur:${(s.artBgBlur * 24).toFixed(1)}px;--dim:${s.artBgDim};--glass-blur:${(s.glassBlur * 24).toFixed(1)}px;--glass-color:${s.glassTintColor || '#3daee9'}">${cls === 'art' ? '<i class="cover"></i><i class="scrim"></i>' : ''}${liquid ? '<i class="spec"></i>' : ''}<i class="edge ${s.edgeHighlight ? 'hl' : ''}"></i>${s.grain ? '<i class="grain"></i>' : ''}</div>`;
}

function widgetHTML(s, status, opt = {}) {
  if (s.layoutMode === "visualizer")
    s = { ...s, showBg: false, hoverDetails: "off", hoverLift: false, scrollVolume: false };
  const d = derive(s, status);
  const mode = s.layoutMode;
  const [W, H] = sizeOf(s);
  const bg = d.surf !== 'none';
  const pill = isPill(s);
  const radius = pill ? H / 2 : s.bgRadius;
  const base = `--W:${W}px;--H:${H}px;--r:${radius}px;`;
  if (status === 'idle' && !s.alwaysVisible)
    return `<div class="w" style="${base}${pill ? 'width:120px' : ''}"><div class="ghostw">${pill ? 'Hidden' : 'Hidden while nothing plays<br>(“Keep visible” is off)'}</div></div>`;
  if (d.hasPlayer && !d.playing && s.hideWhenPaused)
    return `<div class="w" style="${base}${pill ? 'width:120px' : ''}"><div class="ghostw">${pill ? 'Hidden' : 'Hidden while paused'}</div></div>`;

  let title = d.t.title, artist = d.t.artist, tcls = '', acls = '';
  if (status === 'long') ({ title, artist } = LONG);
  if (status === 'nometa') { title = 'No track metadata'; artist = 'Direct YouTube stream'; tcls = 'unknown'; acls = 'hint'; }
  if (status === 'idle') { title = s.idleText ? 'Nothing playing' : ''; artist = s.idleText ? 'Start music in any player' : ''; tcls = 'idle'; }
  const coverOK = status !== 'nometa' && status !== 'idle';
  const surfCls = d.surf === 'art' && !coverOK ? 'color' : d.surf;
  const artIsBg = d.surf === 'art' && coverOK;
  const fill = d.hasPlayer ? s.bgColor : '#ffffff0f';
  const surf = bg ? surfHTML(s, surfCls, fill) + (s.bassPulse ? '<i class="bglow"></i>' : '') : '';
  const hoverMode = opt.noHover || !d.hasPlayer || status === 'nometa' ? 'off' : s.hoverDetails;
  const hc = hoverMode === 'tooltip' || hoverMode === 'drawer' || (hoverMode === 'flip' && (pill || mode === 'strip'))
    ? `<div class="hc ${hoverMode === 'drawer' ? 'drawer' : ''} ${opt.hcAbove ? 'above' : ''}"><div class="hc-head">${artHTML(s, d, 40, { coverOK, title, small: true })}<div><b>${esc(title)}</b><span>${esc(artist)}</span></div></div><dl>${detailRows(s, d)}</dl>${s.showLyrics ? `<div class="ly" data-ly style="margin-top:8px;font-size:10.5px">${esc(lyricAt(d.t))}</div>` : ''}</div>` : '';
  const vol = s.scrollVolume ? `<div class="vol" data-vol><i style="--v:${P.volume}"></i></div>` : '';
  const cls = ['w', `L-${mode}`, bg && s.cardShadow !== 'none' ? `sh-${s.cardShadow}` : '', s.hoverLift ? 'lift' : '',
    s.dimWhenPaused && d.hasPlayer && !d.playing ? 'dim' : '', pill && !bg ? 'nobg' : '', s.bassPulse || (mode === 'orbit' && (s.orbitCoverPulse || s.orbitGlowRing)) ? 'bass' : '',
    s.surfaceStyle === 'liquid' && s.glassSpecular ? 'specular' : '', s.textStyle !== 'none' ? `edge-${s.textStyle}` : '', ColourStyle.luminance(d.text) <= 0.5 ? 'ink-dark' : ''];
  const vars = `${base}${colorVars(d)}--edge:${ColourStyle.edge(s.textStyleAutoColor, s.textStyleColor, d.text)};--solid:${s.solidColor};--ts:${s.titleSize}px;--cover:${coverOK ? d.t.cover : 'none'};--p1:${d.t.pal.p1};--p2:${d.t.pal.p2};--p3:${d.t.pal.p3}`;

  /* ── panel pill ── */
  if (pill) {
    const ring = s.pillProgress === 'ring' && d.hasPlayer;
    const eq = s.pillEq === 'off' || !d.hasPlayer ? '' : s.pillEq === 'wave' ? `<span style="position:relative;width:${mode === 'pillicon' ? 0 : 64}px;height:20px;flex-shrink:0"><canvas data-c="wave" style="position:absolute;inset:0;width:100%;height:100%"></canvas></span>` : `<span class="eq ${s.pillEq === 'live' && d.playing ? 'live' : ''} ${d.playing ? '' : 'paused'}"><i></i><i></i><i></i><i></i></span>`;
    let body;
    if (mode === 'pillicon' && d.hasPlayer && (s.pillEq === 'wave' || s.pillEq === 'visualizer')) {
      const orbit = s.pillEq === 'wave';
      const canvas = orbit ? '<canvas data-c="orbit" data-r=".45"></canvas>' : '<canvas data-c="wave" style="inset:0;width:100%;height:100%"></canvas>';
      body = `<div class="picon">${canvas}${s.showArtThumb ? artHTML(s, d, orbit ? 18 : 22, { coverOK, title, ring, small: true }) : ''}</div>`;
    } else if (mode === 'pillicon') {
      body = `<div style="position:relative;display:flex">${artHTML(s, d, 22, { coverOK, title, ring, small: true })}${eq}</div>`;
    } else {
      const t1 = title || 'No media', a1 = artist;
      const parts = s.pillContent === 'title' || !a1 ? `<span class="pt">${esc(t1)}</span>`
        : s.pillContent === 'artist-title' ? `<span class="pt">${esc(a1)}</span><span class="psep">—</span><span class="pa">${esc(t1)}</span>`
        : `<span class="pt">${esc(t1)}</span><span class="psep">·</span><span class="pa">${esc(a1)}</span>`;
      const b = n => `<button data-act="${n}" aria-label="${n}">${icon(n)}</button>`;
      const ctl = !d.hasPlayer || s.pillControls === 'none' ? '' : `<span class="pctl${s.pillControlsOnHover ? ' hover-only' : ''}">${s.pillControls === 'all' ? b('prev') : ''}${b(d.playing ? 'pause' : 'play').replace('data-act="pause"', 'data-act="play"')}${s.pillControls === 'all' ? b('next') : ''}</span>`;
      body = `${s.pillArt ? artHTML(s, d, 20, { coverOK, title, ring, small: true }) : ''}${eq}<span class="ptxt ${tcls}">${parts}</span>${ctl}`;
    }
    const line = s.pillProgress === 'underline' && d.hasPlayer ? '<i class="pline"><i></i></i>' : '';
    return `<div class="${cls.join(' ')}" style="${vars};--pad:0"><div class="face">${surf}</div><div class="L" data-act="pill">${body}</div>${line}${hc}${vol}</div>`;
  }

  /* ── cards ── */
  const ringMode = s.progressBarStyle === 10;
  const showArt = mode !== 'compact' && mode !== 'poster' && s.showArtThumb && (!artIsBg || s.artBgKeepThumb);
  const pbStyle = ringMode && !showArt ? 0 : s.progressBarStyle;
  const art = size => showArt ? artHTML(s, d, Math.round(size), { coverOK, title, ring: ringMode && d.hasPlayer }) : '';
  const scaled = (def, cap) => Math.min(cap, def * s.artScale / 100);
  const dock = () => d.hasPlayer ? dockHTML(s, d.playing) : '';
  const faded = s.fadeVizWhenPaused && d.hasPlayer && !d.playing;
  const wave = `<div style="overflow:${s.vizVerticalOffset ? 'hidden' : 'visible'}" class="wavebox ${faded ? 'faded' : ''}"><canvas data-c="wave" style="translate:0 ${Math.max(-1, Math.min(1, s.vizVerticalOffset || 0)) * 100}%"></canvas>${status === 'backend' ? '<div class="bmsg"><span>cava is not installed</span><code>sudo pacman -S cava</code></div>' : ''}</div>`;
  const scene = cls => `<canvas class="${cls || ''}" data-c="scene" role="img" aria-label="${esc(title)}" data-title="${esc(title)}" data-artist="${esc(artist)}" data-extra="${esc(s.showLyrics && coverOK ? lyricAt(d.t) : s.showAlbum && coverOK ? d.t.album : '')}" data-source="${s.showSource && d.hasPlayer ? esc(appName(d)) : ''}"></canvas>`;
  const pb = d.hasPlayer && (!(ringMode && showArt) || s.showTimes) ? pbHTML(ringMode && showArt ? 9 : pbStyle, s, d.playing, d.t.len) : '';
  const marq = s.marquee && title.length > 26;
  const titleInner = marq ? `<span class="mi"><span>${esc(title)}</span><span>${esc(title)}</span></span>` : esc(title);
  const srcOn = (s.showSource || s.showPlayerSwitch) && d.hasPlayer;
  const src = srcOn ? `<div class="src"><i></i>${status === 'nometa' ? 'Firefox' : appName(d)}${s.showPlayerSwitch ? '<button data-act="player" title="Switch player">3 ▾</button>' : ''}</div>` : '';
  const texts = `<div class="texts ${s.textAlign}">${src}<div class="tt ${tcls} ${marq ? 'marq' : ''}" title="${esc(title)}">${titleInner || '&nbsp;'}</div><div class="ta ${acls}">${esc(artist) || '&nbsp;'}</div>${s.showAlbum && coverOK ? `<div class="tal">${esc(d.t.album)} · ${d.t.year}</div>` : ''}${s.showLyrics && coverOK ? `<div class="ly" data-ly>${esc(lyricAt(d.t))}</div>` : ''}</div>`;

  let pad, body;
  switch (mode) {
    case 'visualizer':
      pad = '0';
      body = `<div class="L col">${wave}</div>`;
      break;
    case 'classic': case 'mirrored': {
      pad = bg ? '4px 10px 0' : '0';
      const a = scaled(72, Math.min(72, H - (bg ? 4 : 0) - (d.hasPlayer ? 30 : 0)) - (ringMode ? 6 : 0));
      const col = `<div class="artcol">${showArt ? art(a) : '<i class="g2"></i>'}${dock()}${showArt ? '' : '<i class="g1"></i>'}</div>`;
      body = `<div class="L ${mode === 'mirrored' ? 'rev' : ''}">${col}<div class="maincol">${wave}${pb}${texts}</div></div>`;
      break;
    }
    case 'inline': {
      pad = bg ? '8px 12px 6px 8px' : '0';
      const a = scaled(H - (bg ? 16 : 8), H - (bg ? 14 : 4)) - (ringMode ? 8 : 0);
      body = `<div class="L">${showArt ? `<div class="artcol">${art(a)}</div>` : ''}<div class="maincol">${texts}${wave}<div class="pbrow">${pb}${dock()}</div></div></div>`;
      break;
    }
    case 'hero':
      pad = bg ? '12px 14px 10px' : '0';
      body = `<div class="L col" style="gap:6px">${wave}${pb}<div class="mid">${art(scaled(34, 44))}${texts}${dock()}</div></div>`;
      break;
    case 'stacked':
      pad = bg ? '18px 20px 14px' : '4px';
      body = `<div class="L col" style="gap:10px"><div class="top">${art(scaled(64, 84))}${texts}</div>${wave}<div>${pb}<div class="center" style="margin-top:4px">${dock()}</div></div></div>`;
      break;
    case 'poster': {
      pad = bg ? '12px 16px 10px' : '4px 2px';
      const meta = [artist, s.showAlbum && coverOK ? d.t.album : ''].filter(Boolean).map(esc).join(' · ');
      const viz = s.posterVizBehind ? wave.replace('class="wavebox', 'class="wavebox po-viz') : '';
      const clock = s.posterClock && d.hasPlayer ? `<span class="po-clock" data-el>${fmtTime(P.pos)}</span>` : '';
      const pbP = d.hasPlayer ? pbHTML(pbStyle, { ...s, showTimes: s.posterClock ? false : s.showTimes }, d.playing, d.t.len) : '';
      body = `<div class="L col po ${s.posterAlign === 'center' ? 'center' : ''}" style="--pvo:${s.posterVizOpacity};--pl:${s.posterLines}">${viz}<div class="po-meta ${acls}"><i></i>${meta || '&nbsp;'}</div><div class="po-title ${tcls}" title="${esc(title)}">${esc(title) || '&nbsp;'}</div><div class="po-foot">${pbP}${clock}${dock()}</div></div>`;
      break;
    }
    case 'orbit': {
      pad = bg ? '14px 16px 12px' : '4px';
      const box = W - (bg ? 60 : 28);
      const center = s.orbitCenter || 'cover', inside = center === 'coverText' || center === 'text';
      const cover = Math.round(Math.min(box * .56, box * .38 * s.artScale / 100));
      // With the title inside, the hole opens to 60 % of the ring box.
      const hole = center === 'cover' ? cover : Math.round(box * .6);
      const a = (inside ? Math.round(hole * .36) : cover) - (ringMode ? 8 : 0);
      const glow = s.orbitGlowRing ? `<i class="oglow" style="--gr:${(hole / 2 + 4).toFixed(1)}px"></i>` : '';
      const centre = `<div class="ocentre ${inside ? 'inside' : ''}" style="--in:${Math.floor(hole * Math.SQRT1_2)}px">${center !== 'text' && center !== 'empty' ? art(a) : ''}${inside ? texts : ''}</div>`;
      body = `<div class="L col" style="gap:8px"><div class="orbit ${s.orbitCoverPulse ? 'pulse' : ''}" style="width:${box}px;height:${box}px">${glow}<canvas data-c="orbit" data-r="${(hole / box).toFixed(3)}"></canvas>${centre}</div>${inside ? '' : texts}<div class="pbx">${pb}</div>${dock()}</div>`;
      break;
    }
    case 'skyline': case 'sleeve': case 'needles': case 'bigtype': {
      pad = bg ? '14px' : '4px';
      const foot = `<div class="sc-foot ${s.textAlign}">${texts}${dock()}</div>`;
      const stage = `<div class="sc-stage">${scene()}${mode === 'sleeve' ? art(100).replace('class="art', 'data-sleeve class="art') : ''}</div>`;
      body = `<div class="L col sc">${mode === 'skyline' ? foot + stage : stage + foot}${pb}</div>`;
      break;
    }
    case 'tape': {
      pad = bg ? '12px' : '0';
      const k = Math.min((W - (bg ? 24 : 0)) / SceneDraw.TAPE.width, (H - (bg ? 24 : 0)) / SceneDraw.TAPE.height);
      const line = [artist, s.showAlbum && coverOK ? d.t.album : '', s.showSource && d.hasPlayer ? appName(d) : ''].filter(Boolean).join(' · ');
      const size = Math.max(24, Math.min(44, 36 * s.titleSize / 11, 610 / Math.max(1, title.length)));
      body = `<div class="L tape ${s.textAlign}"><div class="board" style="scale:${k.toFixed(4)}">${scene()}<div class="tp-wave">${wave}</div><div class="tp-title" style="font-size:${size.toFixed(1)}px" title="${esc(title)}">${esc(title)}</div><div class="tp-artist">${esc(line)}</div>${pb}<div class="tp-dock">${dock()}</div></div></div>`;
      break;
    }
    case 'flap':
      pad = bg ? '10px' : '0';
      body = `<div class="L col flapcard">${scene('flaps')}${d.hasPlayer ? `<div class="fl-foot">${d.hasPlayer && pbStyle !== -1 ? pbHTML(pbStyle, { ...s, showTimes: false }, d.playing, d.t.len) : ''}${dock()}</div>` : ''}</div>`;
      break;
    case 'strip':
      pad = bg ? '6px 8px 6px 6px' : '2px';
      body = `<div class="L">${art(H - (bg ? 12 : 4) - (ringMode ? 6 : 0))}${texts}${wave}${dock()}</div>`;
      break;
    case 'lyrics': {
      pad = bg ? '18px 20px' : '10px';
      const idx = lyricIndexAt(d.t);
      const nowColor = s.lyricsHighlight === 'accent' ? 'var(--accent)' : s.lyricsHighlight === 'custom' ? s.lyricsHighlightColor : 'currentColor';
      const head = s.lyricsShowHeader ? `<div class="lyr-head">${esc([title, artist].filter(Boolean).join(' · ')) || '&nbsp;'}</div>` : '';
      const verses = d.t.lyrics.map((line, i) => `<div class="lyr-line ${i === idx ? 'now' : i < idx ? 'past' : 'future'}" data-i="${i}">${esc(line)}</div>`).join('');
      body = `<div class="lyr-wrap ${s.lyricsAlign}" style="--lyr-size:${s.lyricsFontSize}px;--lyr-now-c:${nowColor};--lyr-past:${s.lyricsPastOpacity};--lyr-future:${s.lyricsFutureOpacity}">${head}<div class="lyr-scroll">${verses}</div></div>`;
      break;
    }
    default:
      pad = bg ? '4px 10px 0' : '0';
      body = `<div class="L col" style="gap:0">${wave}${pb}${texts}</div>`;
  }
  const front = `<div class="face front">${surf}${body}</div>`;
  if (hoverMode === 'flip' && mode !== 'strip') {
    const back = `<div class="face back">${surfHTML(s, bg && surfCls !== 'art' ? surfCls : 'glass', fill)}<div class="bk">${artHTML(s, d, Math.min(62, H - 22), { coverOK, title, small: true })}<dl><div class="bt">${esc(title)}</div>${detailRows(s, d)}</dl></div></div>`;
    return `<div class="${cls.join(' ')} flip" style="${vars};--pad:${pad}"><div class="flipin">${front}${back}</div>${vol}</div>`;
  }
  return `<div class="${cls.join(' ')}" style="${vars};--pad:${pad}">${front}${hc}${vol}</div>`;
}

function panelHTML(inner, env, popupHTML, width) {
  const mh = env === 'kde' ? 44 : 36;
  const pop = popupHTML ? `<div class="popup">${popupHTML}</div>` : '';
  const slot = `<div class="slot">${inner}${pop}</div>`;
  const clock = env === 'kde' ? '<div class="pm-clock">16:42<small>Tue 15 Sep</small></div>' : '<div class="pm-clock"> 16:42</div>';
  const tray = '<div class="pm-tray"><i></i><i style="border-radius:50%"></i><i></i></div>';
  const body = env === 'kde'
    ? `<div class="pm-ico"><i style="background:radial-gradient(circle,#fff 0 22%,#3daee9 24%);border-radius:50%"></i></div><div class="pm-ico act"><i style="background:linear-gradient(135deg,#ff9a3d,#e4572e)"></i></div><div class="pm-ico"><i style="background:linear-gradient(135deg,#5bd08b,#1f8f57)"></i></div><div class="pm-ico"><i style="background:linear-gradient(135deg,#8f9bff,#4a50c9)"></i></div><div class="pm-sp"></div>${slot}${tray}${clock}`
    : `<div class="pm-ws"><i></i><i class="on"></i><i></i><i></i></div><div class="pm-sp"></div>${slot}<div class="pm-sp"></div>${tray}${clock}`;
  return { html: `<div class="pmock pm-${env}" style="height:${mh}px;width:${width}px">${body}</div>`, mh };
}
const popupState = s => ({ ...s, layoutMode: 'classic', showBg: true, surfaceStyle: s.showBg ? s.surfaceStyle : 'glass', bgRadius: Math.max(14, s.bgRadius), cardShadow: 'lifted', hoverDetails: 'off' });

/* ─── audio analysis & wave rendering ──────────────────────────── */
const liveAudio = { stream: null, context: null, analyser: null, left: null, right: null,
  frequencies: null, leftSamples: null, rightSamples: null, levels: new Map(), stereo: [],
  bands: { bass: 0, mid: 0, high: 0, attack: false }, previousBass: 0, pending: false, generation: 0 };
const bands = t => liveAudio.stream ? liveAudio.bands : PreviewAudio.bands(t);
const spectrum = (i, n, t) => liveAudio.stream ? (liveLevels(n)[i] || 0) : PreviewAudio.spectrum(i, n, t);
const stereo = t => liveAudio.stream ? liveAudio.stereo : PreviewAudio.stereo(t);

function liveLevels(count) {
  if (liveAudio.levels.has(count)) return liveAudio.levels.get(count);
  const data = liveAudio.frequencies;
  if (!data || !liveAudio.context) return [];
  const hzPerBin = liveAudio.context.sampleRate / liveAudio.analyser.fftSize;
  const low = 45, high = Math.min(12000, liveAudio.context.sampleRate / 2);
  const levels = Array.from({ length: count }, (_, i) => {
    const startHz = low * (high / low) ** (i / count);
    const endHz = low * (high / low) ** ((i + 1) / count);
    const start = Math.max(0, Math.min(data.length - 1, Math.floor(startHz / hzPerBin)));
    const end = Math.max(start + 1, Math.min(data.length, Math.ceil(endHz / hzPerBin)));
    let sum = 0, peak = 0;
    for (let bin = start; bin < end; bin++) { sum += data[bin]; peak = Math.max(peak, data[bin]); }
    return Math.min(1, (sum / (end - start) * .65 + peak * .35) / 180);
  });
  liveAudio.levels.set(count, levels);
  return levels;
}

function sampleLiveAudio() {
  if (!liveAudio.stream || liveAudio.context?.state !== 'running') return;
  liveAudio.analyser.getByteFrequencyData(liveAudio.frequencies);
  liveAudio.levels.clear();
  const values = liveLevels(24);
  const mean = (from, to) => values.slice(from, to).reduce((sum, value) => sum + value, 0) / (to - from);
  const bass = mean(0, 5);
  liveAudio.bands = { bass, mid: mean(5, 15), high: mean(15, 24),
    attack: bass > .18 && bass > liveAudio.previousBass * 1.28 };
  liveAudio.previousBass = bass;
  liveAudio.left.getFloatTimeDomainData(liveAudio.leftSamples);
  liveAudio.right.getFloatTimeDomainData(liveAudio.rightSamples);
  liveAudio.stereo = Array.from({ length: 32 }, (_, i) => {
    const index = Math.floor(i * (liveAudio.leftSamples.length - 1) / 31);
    return [liveAudio.leftSamples[index], liveAudio.rightSamples[index]];
  });
}

function liveStatus(message) {
  const status = $('#liveAudioStatus');
  status.textContent = message || 'For YouTube or Spotify sound, select a system monitor or virtual audio input if your browser lists one. The default input is usually your microphone.';
  const button = $('#liveAudioButton');
  button.textContent = liveAudio.pending ? 'Connecting…' : liveAudio.stream ? 'Stop input' : 'Listen';
  button.disabled = liveAudio.pending;
  button.setAttribute('aria-pressed', String(!!liveAudio.stream));
  $('#statusLabel').textContent = liveAudio.stream ? 'Sample state' : 'State';
  fitStage();
}

function stopLiveAudio(message = '') {
  liveAudio.generation++;
  liveAudio.pending = false;
  if (liveAudio.stream) liveAudio.stream.getTracks().forEach(track => track.stop());
  if (liveAudio.context) liveAudio.context.close().catch(() => {});
  Object.assign(liveAudio, { stream: null, context: null, analyser: null, left: null, right: null,
    frequencies: null, leftSamples: null, rightSamples: null, levels: new Map(), stereo: [],
    bands: { bass: 0, mid: 0, high: 0, attack: false }, previousBass: 0 });
  liveStatus(message);
}

// Voice processing flattens music and can silence monitor sources, so capture the raw signal.
const RAW_AUDIO = { echoCancellation: false, noiseSuppression: false, autoGainControl: false, channelCount: 2 };

function audioInputConstraints(deviceId) {
  return { audio: deviceId ? { ...RAW_AUDIO, deviceId: { exact: deviceId } } : { ...RAW_AUDIO } };
}

async function startLiveAudio() {
  if (!navigator.mediaDevices?.getUserMedia || !window.isSecureContext) {
    liveStatus('Live audio inputs need browser microphone access on an HTTPS page.');
    return;
  }
  const generation = ++liveAudio.generation;
  liveAudio.pending = true;
  liveStatus('Allow audio input access. Choose a system monitor above if your browser lists one.');
  let stream, context;
  try {
    context = new (window.AudioContext || window.webkitAudioContext)();
    const resume = context.resume();
    const deviceId = $('#audioInputSelect').value;
    stream = await navigator.mediaDevices.getUserMedia(audioInputConstraints(deviceId));
    await resume;
    if (generation !== liveAudio.generation) { stream.getTracks().forEach(track => track.stop()); await context.close(); return; }
    if (!stream.getAudioTracks().length) {
      stream.getTracks().forEach(track => track.stop());
      await context.close();
      liveAudio.pending = false;
      liveStatus('The selected input supplied no audio. Choose another input above.');
      return;
    }
    const source = context.createMediaStreamSource(stream);
    const analyser = context.createAnalyser();
    analyser.fftSize = 2048;
    analyser.smoothingTimeConstant = .65;
    source.connect(analyser);
    const splitter = context.createChannelSplitter(2);
    const left = context.createAnalyser(), right = context.createAnalyser();
    left.fftSize = right.fftSize = 2048;
    source.connect(splitter);
    splitter.connect(left, 0);
    splitter.connect(right, 1);
    Object.assign(liveAudio, { stream, context, analyser, left, right,
      frequencies: new Uint8Array(analyser.frequencyBinCount),
      leftSamples: new Float32Array(left.fftSize), rightSamples: new Float32Array(right.fftSize), pending: false });
    stream.getTracks().forEach(track => { track.addEventListener('ended', () => {
      if (liveAudio.stream === stream) stopLiveAudio('Audio input ended. The preview is using sample audio again.');
    }, { once: true }); });
    refreshAudioInputs();
    liveStatus('Using the selected audio input locally. Change Input above at any time. Track details and playback buttons remain sample data.');
  } catch (error) {
    if (stream) stream.getTracks().forEach(track => track.stop());
    if (context) context.close().catch(() => {});
    if (generation !== liveAudio.generation) return;
    liveAudio.pending = false;
    liveStatus(error?.name === 'NotAllowedError' ? 'Audio sharing was cancelled or denied.' : 'Could not open this audio input. Choose another input above.');
  }
}

async function refreshAudioInputs() {
  if (!navigator.mediaDevices?.enumerateDevices) return;
  try {
    const devices = (await navigator.mediaDevices.enumerateDevices()).filter(device => device.kind === 'audioinput');
    const select = $('#audioInputSelect'), selected = select.value;
    select.replaceChildren(new Option('Default input', ''));
    devices.forEach((device, index) => select.add(new Option(device.label || `Audio input ${index + 1}`, device.deviceId)));
    if (devices.some(device => device.deviceId === selected)) select.value = selected;
  } catch (_) { /* Keep the default input when device listing is unavailable. */ }
}

function colorStops(s, d, t) {
  return WaveMath.colorStops(d.accent, s.vizColorMode, s.vizColorMode === 'custom' ? s.vizCustomColors : s.vizPalette,
    d.t.pal.p1, d.t.pal.p2, s.hueReactive, bands(t).high, t, s.reducedMotion);
}

let registry = [];
const memo = new Map();
function mount(container, html, cfg) {
  container.innerHTML = html;
  $$('.w', container).forEach(el => { el._studioState = cfg.getS; el._studioStatus = cfg.getStatus; });
  $$('canvas[data-c]', container).forEach((el, i) => registry.push({ el, kind: el.dataset.c, ...cfg, key: `${cfg.key}:${el.dataset.c}:${i}` }));
}
function prepCanvas(e) {
  const c = e.el, w = c.clientWidth, h = c.clientHeight;
  if (!w || !h) return null;
  const k = (window.devicePixelRatio || 1) * (e.scale ? e.scale() : 1);
  const bw = Math.round(w * k), bh = Math.round(h * k);
  if (c.width !== bw || c.height !== bh) { c.width = bw; c.height = bh; }
  const ctx = c.getContext('2d');
  if (!ctx.createConicalGradient && ctx.createConicGradient) {
    // Qt measures conical gradients counter-clockwise; Canvas is clockwise.
    ctx.createConicalGradient = (x, y, angle) => {
      const gradient = ctx.createConicGradient(-angle, x, y);
      const addStop = gradient.addColorStop.bind(gradient);
      gradient.addColorStop = (position, color) => addStop(1 - position, color);
      return gradient;
    };
  }
  ctx.setTransform(k, 0, 0, k, 0, 0);
  ctx.clearRect(0, 0, w, h);
  return { ctx, w, h, k };
}
// Browser adapters: shared modules own geometry, physics and progress drawing.
function drawWave(e, t) {
  const s = e.getS(), status = e.getStatus(), d = derive(s, status);
  const cv = prepCanvas(e); if (!cv) return;
  const {ctx, w, h, k} = cv;
  let st = memo.get(e.key);
  if (!st) memo.set(e.key, st = {bars: [], energy: 0, cache: {}, peaks: [], particles: [], ripples: [], randomSeed: 1});
  const idle = status === 'idle', tt = idle ? t * .35 : t;
  const target = ((liveAudio.stream && !['idle', 'paused', 'backend'].includes(status)) || d.playing && status !== 'backend') ? 1 : idle && s.idleAmbient ? .22 : 0;
  st.energy += (target - st.energy) * .08;
  const type = (e.viz ?? s.visualizerType) === 21 && s.reducedMotion ? 4 : (e.viz ?? s.visualizerType);
  const n = WaveMath.count(s.numBars, w, type), sm = .3 + .62 * s.noiseReduction;
  for (let i = 0; i < n; i++) st.bars[i] = (st.bars[i] || 0) * sm + Math.min(1, spectrum(i, n, tt) * st.energy * s.sensitivity / 100) * (1 - sm);
  st.bars.length = n;
  const B = bands(tt), stops = colorStops(s, d, t);
  const signature = [type, w, h, n, s.reducedMotion, target > 0].join(':');
  if (st.signature !== signature) { WaveMotion.reset(st); st.signature = signature; }
  Object.assign(st, {style: type, width: w, height: h, numBars: n, maxRange: 1, lineWidth: s.lineWidth,
    frameTime: t * 1000, active: target > 0, reducedMotion: s.reducedMotion, attack: B.attack && !st.attackHeld});
  WaveMotion.advance(st);
  st.attackHeld = B.attack;
  const previousStereo = st.stereoSamples || [];
  st.stereoSamples = stereo(t);
  const options = {width: w, height: h, type, lineWidth: s.lineWidth,
    levels: WaveMath.levels(st.bars, n, 1, st.cache), stops, colored: s.vizColorMode !== 'solid' || s.hueReactive,
    peaks: st.peaks, particles: st.particles, ripples: st.ripples, beatPulse: st.beatPulse,
    stereoSamples: st.stereoSamples, previousStereo, time: tt, fill: s.fillWave,
    glow: s.glowWave && !s.batterySaver, bloom: s.bloom, reducedMotion: s.reducedMotion,
    energy: st.energy, bass: B.bass, mid: B.mid, high: B.high, colorMode: s.vizColorMode,
    curvature: s.ribbonCurvature, fullness: s.ribbonFullness, hueShifted: s.hueReactive};
  ctx.save();
  if (s.vizDirection === 'down' && [1, 6, 7, 8].includes(type)) { ctx.translate(0, h); ctx.scale(1, -1); }
  if (type < 6) {
    if (options.glow) { ctx.shadowColor = String(stops[0]); ctx.shadowBlur = 7 * s.bloom * k; }
    ClassicWaveDraw.draw(ctx, options, st.cache);
  } else WaveDraw.draw(ctx, options);
  ctx.restore();
}

function drawOrbit(e, t) {
  const s = e.getS(), status = e.getStatus(), d = derive(s, status);
  const cv = prepCanvas(e); if (!cv) return;
  const {ctx, w, h} = cv;
  let st = memo.get(e.key);
  if (!st) memo.set(e.key, st = {bars: [], energy: 0, particles: [], _seed: 1, _lastFrame: -1});
  const target = ((liveAudio.stream && !['idle', 'paused', 'backend'].includes(status)) || d.playing && status !== 'backend') ? 1 : status === 'idle' && s.idleAmbient ? .22 : 0;
  st.energy += (target - st.energy) * .08;
  const style = e.orbit === undefined ? s.orbitStyle : ORBITS[e.orbit].toLowerCase();
  const n = s.numBars, sm = .3 + .62 * s.noiseReduction;
  for (let i = 0; i < n; i++) st.bars[i] = (st.bars[i] || 0) * sm + Math.min(1, spectrum(i, n, t) * st.energy * s.sensitivity / 100) * (1 - sm);
  st.bars.length = n;
  Object.assign(st, {width: w, height: h, half: Math.max(12, Math.min(48, n)), maxRange: 1,
    coverRatio: Number(e.el.dataset.r || .38), orbitReach: s.orbitReach, visualFrameTime: t * 1000,
    ringRotation: s.orbitRotate && !s.reducedMotion ? (t * .2) % (Math.PI * 2) : 0,
    sparks: style === 'sparks' && !s.reducedMotion, drawing: target > 0});
  OrbitMotion.advance(st);
  const g = OrbitMotion.geometry(st);
  OrbitDraw.draw(ctx, {width: w, height: h, values: OrbitMotion.values(st), R: g.inner, reach: g.reach,
    lineWidth: s.lineWidth, t, rot: st.ringRotation, stops: colorStops(s, d, t), particles: st.particles, style,
    glow: s.glowWave && !s.batterySaver ? s.bloom : 0, fill: s.fillWave, reducedMotion: s.reducedMotion});
  ctx.shadowBlur = 0; ctx.globalAlpha = 1;
}

// The still part of a scene, painted once per size and look.
function stillLayer(st, key, cv, paint) {
  const full = [key, cv.w, cv.h, cv.k].join();
  if (st.layerKey !== full) {
    st.layerKey = full;
    st.layer ??= document.createElement('canvas');
    st.layer.width = Math.round(cv.w * cv.k); st.layer.height = Math.round(cv.h * cv.k);
    const ctx = st.layer.getContext('2d');
    ctx.scale(cv.k, cv.k);
    paint(ctx);
  }
  return st.layer;
}
// Skyline, Sleeve, Tape, Needles, Big type and Flap board in one canvas each.
function drawScene(e, t) {
  const s = e.getS(), status = e.getStatus(), d = derive(s, status);
  const cv = prepCanvas(e); if (!cv) return;
  const { ctx, w, h } = cv, text = e.el.dataset, still = s.reducedMotion;
  let st = memo.get(e.key);
  if (!st) memo.set(e.key, st = { bars: [], energy: 0, out: d.playing ? 1 : 0, spin: 0, reels: [0, 0], needles: [{ position: 0, speed: 0 }, { position: 0, speed: 0 }], turns: [], last: t });
  const dt = Math.min(.25, t - st.last); st.last = t;
  const target = ((liveAudio.stream && !['idle', 'paused', 'backend'].includes(status)) || d.playing && status !== 'backend') ? 1 : 0;
  st.energy += (target - st.energy) * .08;
  const n = s.numBars, sm = .3 + .62 * s.noiseReduction;
  for (let i = 0; i < n; i++) st.bars[i] = (st.bars[i] || 0) * sm + Math.min(1, spectrum(i, n, t) * st.energy * s.sensitivity / 100) * (1 - sm);
  st.bars.length = n;
  const stops = colorStops(s, d, t), colorAt = x => String(ColourStyle.sample(stops, x));
  switch (s.layoutMode) {
    case 'skyline': {
      const plan = SceneDraw.buildings(w, h), levels = SceneDraw.bands(st.bars, 1, plan.length);
      const wall = String(SceneDraw.mix(d.t.pal.p1, '#0c0b14', .8));
      plan.forEach((b, i) => {
        const light = colorAt(plan.length > 1 ? i / (plan.length - 1) : 0), top = h - b.height - SceneDraw.ROOF + SceneDraw.sink(b, levels[i]);
        const tall = b.height + SceneDraw.ROOF, lit = SceneDraw.litFloors(b, levels[i]) * SceneDraw.FLOOR;
        ctx.save(); ctx.translate(b.x, top);
        SceneDraw.building(ctx, b, wall, light, false);
        ctx.beginPath(); ctx.rect(0, tall - lit, b.width, lit); ctx.clip();
        SceneDraw.building(ctx, b, wall, light, true);
        ctx.restore();
      });
      ctx.fillStyle = wall; ctx.fillRect(0, h - 2, w, 2);
      break;
    }
    case 'sleeve': {
      const cover = $('[data-sleeve]', e.el.parentNode);
      st.out = still ? +d.playing : st.out + (d.playing - st.out) * Math.min(1, dt * 5);
      if (d.playing && !still) st.spin = (st.spin + dt * 200) % 360;
      const size = Math.min(h, w / 1.46) * Math.min(1, s.artScale / 100), disc = size * .95, out = cover ? st.out : 0, shift = out * disc * .46;
      const left = cover ? (w - size - shift) / 2 : (w - size) / 2;
      const x = cover ? left + (size - disc) * (1 - .5 * (1 - out)) + shift : (w - disc) / 2;
      if (cover) { cover.style.setProperty('--a', size + 'px'); cover.style.left = left + 'px'; cover.style.top = (h - size) / 2 + 'px'; }
      ctx.save(); ctx.translate(x, (h - disc) / 2);
      SceneDraw.record(ctx, disc);
      ctx.translate(disc / 2, disc / 2); ctx.rotate(st.spin * Math.PI / 180); ctx.translate(-disc * .18, -disc * .18);
      SceneDraw.label(ctx, disc * .36, colorAt(0), d.t.pal.p1);
      ctx.restore();
      break;
    }
    case 'tape': {
      const T = SceneDraw.TAPE, radii = SceneDraw.reels(d.hasPlayer ? P.pos / d.t.len : 0), first = d.t.pal.p1;
      ctx.fillStyle = '#160c10'; ctx.fillRect(T.hole.x - 4, T.hole.y - 4, T.hole.width + 8, T.hole.height + 8);
      ctx.save(); ctx.beginPath(); ctx.rect(T.hole.x - 4, T.hole.y - 4, T.hole.width + 8, T.hole.height + 8); ctx.clip();
      radii.forEach((radius, i) => {
        if (d.playing && !still) st.reels[i] = (st.reels[i] - dt * 4200 / radius) % 360;
        const x = i ? T.right : T.left;
        ctx.fillStyle = '#4a3028'; ctx.strokeStyle = '#6b4a3c'; ctx.lineWidth = 1.5;
        ctx.beginPath(); ctx.arc(x, T.hubY, radius, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
        ctx.save(); ctx.translate(x, T.hubY); ctx.rotate(st.reels[i] * Math.PI / 180); ctx.translate(-18, -18);
        SceneDraw.hub(ctx); ctx.restore();
      });
      ctx.fillStyle = '#160c10cc'; ctx.strokeStyle = '#ffffff33'; ctx.lineWidth = 1;
      ctx.beginPath(); ctx.roundRect(158, 106, 84, 44, 4); ctx.fill(); ctx.stroke();
      ctx.restore();
      ctx.drawImage(stillLayer(st, first, cv, layer => SceneDraw.cassette(layer, first)), 0, 0, w, h);
      SceneDraw.stripe(ctx, colorAt(0));
      break;
    }
    case 'needles': {
      const M = SceneDraw.METER, width = Math.min((w - 10) / 2, h * M.width / M.height), height = width * M.height / M.width, unit = (width - 6) / M.width;
      const levels = SceneDraw.channelLevels(target ? stereo(t) : [], st.bars, 1);
      levels.forEach((level, i) => {
        if (still) st.needles[i] = { position: level, speed: 0 }; else SceneDraw.swing(st.needles[i], level, dt);
        ctx.save(); ctx.translate(w / 2 + (i ? 5 : -5 - width), (h - height) / 2);
        ctx.fillStyle = '#1b1412'; ctx.beginPath(); ctx.roundRect(0, 0, width, height, 7); ctx.fill();
        ctx.translate(3, 3); ctx.scale(unit, unit);
        ctx.beginPath(); ctx.rect(0, 0, M.width, (height - 6) / unit); ctx.clip();
        SceneDraw.meter(ctx, i ? 'R' : 'L');
        const position = st.needles[i].position;
        ctx.fillStyle = position > M.red ? '#ff3b20' : '#7c1a12'; ctx.beginPath(); ctx.arc(252, 146, 7.5, 0, Math.PI * 2); ctx.fill();
        ctx.save(); ctx.translate(M.pivotX, M.pivotY); ctx.rotate(SceneDraw.needleAngle(position) * Math.PI / 180);
        ctx.fillStyle = '#140c0a'; ctx.fillRect(-1.3, -M.needle, 2.6, M.needle); ctx.restore();
        ctx.fillStyle = '#241a17'; ctx.beginPath(); ctx.arc(M.pivotX, 186, 38, 0, Math.PI * 2); ctx.fill();
        ctx.restore();
      });
      break;
    }
    case 'bigtype': {
      const lines = SceneDraw.bigLines(text.title.toUpperCase(), w / h).map(line => SceneDraw.letters(line));
      const font = size => `900 ${size}px ${getComputedStyle(e.el).fontFamily}`, count = lines.reduce((sum, line) => sum + line.length, 0);
      ctx.font = font(100); ctx.textAlign = 'left'; ctx.textBaseline = 'alphabetic';
      const wide = line => line.reduce((sum, letter) => sum + ctx.measureText(letter).width, 0);
      const size = Math.floor(Math.min(w * 99 / Math.max(1, ...lines.map(wide)), h / Math.max(1, lines.length) / .84));
      const levels = SceneDraw.bands(st.bars, 1, Math.max(1, count)), top = (h - lines.length * size * .84) / 2;
      ctx.font = font(size);
      let place = 0;
      lines.forEach((line, row) => {
        const width = wide(line);
        let x = s.textAlign === 'left' ? 0 : s.textAlign === 'right' ? w - width : (w - width) / 2;
        for (const letter of line) {
          ctx.save(); ctx.translate(x, top + size * .84 * (row + 1) - size * .05); ctx.scale(1, SceneDraw.stretch(levels[place]));
          ctx.fillStyle = colorAt(count > 1 ? place / (count - 1) : 0); ctx.fillText(letter, 0, 0); ctx.restore();
          x += ctx.measureText(letter).width; place++;
        }
      });
      break;
    }
    case 'flap': {
      const columns = SceneDraw.COLUMNS, rows = SceneDraw.flapText(text.title, text.artist, text.extra, columns), flat = rows.flat(), key = flat.join('');
      if (st.text !== key) {
        st.turns = still || !st.flat ? [] : SceneDraw.flapTurns(st.flat, flat);
        st.text = key; st.flat = flat; st.turned = t;
      }
      const left = Math.floor((t - st.turned) / .055), grid = SceneDraw.flapGrid(w, h, columns, 5);
      const total = s.timeFormat === 'remaining' ? '-' + fmtTime(d.t.len - P.pos) : fmtTime(d.t.len);
      const shown = rows.map((row, r) => row.map((char, c) => {
        const turn = (st.turns[r * columns + c] || 0) - left;
        return turn > 0 ? SceneDraw.FLAPS[(c * 7 + r * 11 + turn * 5) % SceneDraw.FLAPS.length] : char;
      }));
      SceneDraw.flaps(ctx, grid, shown.concat([SceneDraw.flapTimes(d.hasPlayer && s.showTimes ? `${fmtTime(P.pos)} – ${total}` : '', text.source, columns)]), ['#fff2dc', '#fff2dc', colorAt(0), colorAt(0)]);
      ctx.translate(0, 4 * (grid.height + grid.gapY));
      SceneDraw.flapLevels(ctx, grid, SceneDraw.bands(st.bars, 1, columns), colorAt);
    }
  }
}

function drawSeek(e, t) {
  const s = e.getS(), d = derive(s, e.getStatus()), style = e.pbs ?? s.progressBarStyle;
  if (![4, 5, 7].includes(style)) return;
  const cv = prepCanvas(e); if (!cv) return;
  const {ctx, w, h} = cv, progress = e.fixedP ?? P.pos / d.t.len;
  let st = memo.get(e.key); if (!st) memo.set(e.key, st = {amp: 0});
  st.amp += ((d.playing && !s.reducedMotion ? 2.2 : 0) - st.amp) * .1;
  const key = d.t.title + '\0' + d.t.artist + '\0' + w;
  if (st.key !== key) { st.heights = ProgressDraw.seedHeights(d.t.title + d.t.artist, Math.floor(w / 5)); st.key = key; }
  ProgressDraw.draw(ctx, {width: w, height: h, style, playhead: Math.round(progress * w),
    heights: st.heights, showPlayhead: progress > 0 && progress < 1, amplitude: st.amp, time: t,
    waveColor: d.progress, textColor: d.text, controlColor: d.control, startColor: d.pg1, stops: d.pgStops});
}

let lastT = performance.now();
function frame(now) {
  const dt = Math.min(.1, (now - lastT) / 1000); lastT = now;
  const t = now / 1000;
  sampleLiveAudio();
  colorTime = t;
  if (P.playing && stageStatus !== 'idle' && stageStatus !== 'paused') {
    P.pos += dt;
    if (P.pos >= TRACKS[P.track].len) { P.pos = 0; if (!P.repeat) P.track = (P.track + 1) % TRACKS.length; renderPlayers(); }
  }
  registry = registry.filter(e => e.el.isConnected);
  for (const e of registry) {
    const s = e.getS(), fps = s.batterySaver ? Math.min(20, s.framerate) : s.framerate;
    if (now - (e.last || 0) < 1000 / fps - 3) continue;
    e.last = now;
    if (e.kind === 'wave') drawWave(e, t);
    else if (e.kind === 'orbit') drawOrbit(e, t);
    else if (e.kind === 'scene') drawScene(e, t);
    else if (e.el.offsetParent) drawSeek(e, t);
  }
  const tr = TRACKS[P.track], prog = String(P.pos / tr.len), txt = fmtTime(P.pos), rem = '-' + fmtTime(tr.len - P.pos), ly = lyricAt(tr);
  const bass = P.playing && stageStatus !== 'idle' ? bands(t).bass : 0;
  $$('.w').forEach(el => {
    el.style.setProperty('--p', prog);
    if (!el._studioState) return;
    const state = el._studioState();
    if (state.controlsColorSource !== 'visualizer' && state.progressColorSource !== 'visualizer') return;
    const d = derive(state, el._studioStatus());
    // Keep markup and playback controls intact while updating animated colours.
    for (const declaration of colorVars(d).split(';')) {
      const colon = declaration.indexOf(':');
      if (colon !== -1) el.style.setProperty(declaration.slice(0, colon), declaration.slice(colon + 1));
    }
  });
  $$('.w.bass').forEach(el => el.style.setProperty('--bass', bass.toFixed(3)));
  $$('.w [data-el]').forEach(el => { if (el.textContent !== txt) el.textContent = txt; });
  $$('.w [data-rem]').forEach(el => { if (el.textContent !== rem) el.textContent = rem; });
  $$('.w [data-ly]').forEach(el => { if (el.textContent !== ly) el.textContent = ly; });
  const lyi = lyricIndexAt(tr);
  $$('.w .lyr-line').forEach(el => {
    const i = +el.dataset.i;
    el.classList.toggle('now', i === lyi);
    el.classList.toggle('past', i < lyi);
    el.classList.toggle('future', i > lyi);
  });
  requestAnimationFrame(frame);
}

/* ─── main stage ───────────────────────────────────────────────── */
let S = load() || structuredClone(DEFAULTS);
const env = 'kde';
let stageStatus = 'normal', zoom = 'fit', backdrop = 'dusk', popupOpen = true, activePreset = null, activeTab = 'presets', query = '', presetFilter = 'all';
function load() {
  try { const o = JSON.parse(localStorage.getItem('pav-lab4')); if (o && typeof o === "object" && !Array.isArray(o)) return PresetCodec.browser({ ...DEFAULTS, ...o }); } catch (e) { }
  return null;
}
function save() { try { localStorage.setItem('pav-lab4', JSON.stringify(S)); } catch (e) { } }

function renderMain() {
  const scaled = $('#mainWidget');
  const isP = isPill(S);
  let html, W, H;
  if (isP) {
    const pW = Math.max(520, sizeOf(S)[0] + 330);
    const pop = popupOpen && S.pillClick === 'popup' ? widgetHTML(popupState(S), stageStatus, { noHover: true, hcAbove: true }) : '';
    const pm = panelHTML(widgetHTML(S, stageStatus), env, pop, pW);
    html = pm.html; W = pW; H = pm.mh;
  } else {
    html = widgetHTML(S, stageStatus);
    [W, H] = sizeOf(S);
  }
  scaled._size = [W, H];
  mount(scaled, html, { key: 'main', getS: () => S, getStatus: () => stageStatus, scale: () => Number(scaled.dataset.scale || 1) });
  fitStage();
  const d = derive(S, 'demo');
  $('#panel').setAttribute('style', colorVars(d) + '--cover:' + d.t.cover + ';--p1:' + d.t.pal.p1 + ';--p2:' + d.t.pal.p2 + ';--p3:' + d.t.pal.p3 + ';--ts:11px;--p:.58');
  $('#lgMap').setAttribute('scale', (S.glassRefraction * 80).toFixed(0));
  const info = `${W} × ${H} px · ${isP ? (env === 'kde' ? 'Plasma panel mock' : 'Hyprland bar mock') : S.layoutMode}`;
  $('#sizeInfo').textContent = info;
  $('#hint').hidden = !isP || S.pillClick !== 'popup';
  if (!isP) $('#hint').textContent = '';
  else $('#hint').innerHTML = `Clicking the pill <b>toggles the popup card</b> · <a href="#" data-poptoggle>${popupOpen ? 'Hide popup' : 'Show popup'}</a>`;
}

function stagePlacement(stageWidth, stageHeight, width, height, topInset, bottomInset, requestedScale, above = 0) {
  const availableWidth = Math.max(1, stageWidth - 40);
  const availableHeight = Math.max(1, stageHeight - topInset - bottomInset);
  const scale = Math.max(.01, Math.min(requestedScale, availableWidth / width, availableHeight / (height + above)));
  return {
    scale,
    left: (stageWidth - width * scale) / 2,
    top: topInset + (availableHeight - (height + above) * scale) / 2 + above * scale
  };
}
function fitStage() {
  const scaled = $('#mainWidget'); if (!scaled || !scaled._size) return;
  const [W, H] = scaled._size;
  const stage = $('#stage'), scaler = $('#scaler');
  if (!stage.clientWidth || !stage.clientHeight) return;
  const topInset = ($('.bar.top', stage)?.offsetHeight || 32) + 24;
  const bottomInset = ($('.bar.bottom', stage)?.offsetHeight || 32) + 24;
  const above = isPill(S) && popupOpen && S.pillClick === 'popup' ? sizeOf(popupState(S))[1] + 12 : 0;
  const placement = stagePlacement(stage.clientWidth, stage.clientHeight, W, H, topInset, bottomInset, zoom === '2' ? 2 : 1, above);
  const sc = placement.scale;
  scaled.dataset.scale = sc;
  scaler.style.width = W * sc + 'px'; scaler.style.height = H * sc + 'px';
  scaler.style.left = placement.left + 'px'; scaler.style.top = placement.top + 'px';
  scaled.style.cssText = `width:${W}px;height:${H}px;transform:scale(${sc});transform-origin:0 0`;
}
window.addEventListener('resize', () => { fitStage(); fitPresets(); fitHero(); });
new ResizeObserver(() => fitStage()).observe($('#stage'));

/* ─── stage event bindings ─────────────────────────────────────── */
$('#liveAudioButton').onclick = () => liveAudio.stream ? stopLiveAudio() : startLiveAudio();
$('#audioInputSelect').onchange = () => { if (liveAudio.stream) { stopLiveAudio(); startLiveAudio(); } };
refreshAudioInputs();
navigator.mediaDevices?.addEventListener?.('devicechange', refreshAudioInputs);
window.addEventListener('pagehide', () => stopLiveAudio());
$('#statusSel').onchange = e => { stageStatus = e.target.value; P.playing = !['paused', 'idle'].includes(stageStatus); renderPlayers(); };
$$('#zoomPicker button').forEach(b => b.onclick = () => {
  zoom = b.dataset.z; $$('#zoomPicker button').forEach(x => x.setAttribute('aria-pressed', x === b)); fitStage();
});
$('#bdPicker').innerHTML = '<span class="lbl">Wallpaper</span>' + StudioCatalog.wallpapers.map(w => `<button class="bdsw" data-bd="${w.id}" title="${esc(w.label)}" aria-label="${esc(w.label)} wallpaper" aria-pressed="${w.id === backdrop}"><span class="bd bd-${w.id}" aria-hidden="true"></span></button>`).join('');
$('#bdPicker').addEventListener('click', e => {
  const b = e.target.closest('[data-bd]'); if (!b) return;
  backdrop = b.dataset.bd;
  $('#stageBd').className = `bd bd-${backdrop}`;
  $$('#bdPicker [data-bd]').forEach(x => x.setAttribute('aria-pressed', x === b));
});


$('#accentPicker').innerHTML = '<span class="lbl">Accent</span>' + SWATCHES.map(c => `<button class="sw" data-acc="${c}" style="background:${c}" aria-label="${c}"></button>`).join('');
$('#accentPicker').addEventListener('click', e => {
  const b = e.target.closest('[data-acc]'); if (!b) return;
  update({ customColor: b.dataset.acc, useSystemAccent: false, accentFromArt: false });
});

document.addEventListener('click', e => {
  const act = e.target.closest('[data-act]');
  if (act) {
    const a = act.dataset.act;
    if (a === 'play') {
      P.playing = !P.playing;
      if (stageStatus === 'paused' && P.playing) stageStatus = 'normal';
      else if (stageStatus === 'normal' && !P.playing) stageStatus = 'paused';
      $('#statusSel').value = stageStatus;
    }
    else if (a === 'next') { P.track = (P.track + 1) % TRACKS.length; P.pos = 0; }
    else if (a === 'prev') { P.track = (P.track - 1 + TRACKS.length) % TRACKS.length; P.pos = 0; }
    else if (a === 'shuffle') P.shuffle = !P.shuffle;
    else if (a === 'repeat') P.repeat = !P.repeat;
    else if (a === 'player') { P.track = (P.track + 1) % TRACKS.length; P.pos = 0; }
    else if (a === 'pill') {
      if (S.pillClick === 'toggle') P.playing = !P.playing;
      else if (S.pillClick === 'popup') popupOpen = !popupOpen;
    } else if (a === 'art') {
      if (S.artClick === 'zoom') {
        const lb = $('#lightbox'); lb.hidden = false;
        lb.innerHTML = `<div class="lb-in"><div class="lb-art" style="background-image:${TRACKS[P.track].cover}"></div><button class="ghost" data-lbclose>Close</button></div>`;
      }
    }
    renderPlayers();
  }
  if (e.target.closest('[data-poptoggle]')) { e.preventDefault(); popupOpen = !popupOpen; renderMain(); }
  if (e.target.closest('[data-lbclose]')) $('#lightbox').hidden = true;
});

document.addEventListener('pointerdown', e => {
  const pb = e.target.closest('.pb[data-act="seek"]');
  if (!pb) return;
  const r = pb.getBoundingClientRect();
  const setP = ev => {
    const p = Math.max(0, Math.min(1, (ev.clientX - r.left) / r.width));
    P.pos = p * TRACKS[P.track].len;
    $$('.w').forEach(el => el.style.setProperty('--p', String(p)));
    $$('.w [data-el]').forEach(el => el.textContent = fmtTime(P.pos));
  };
  setP(e);
  const move = ev => setP(ev);
  const up = () => { window.removeEventListener('pointermove', move); window.removeEventListener('pointerup', up); };
  window.addEventListener('pointermove', move); window.addEventListener('pointerup', up);
});

document.addEventListener('wheel', e => {
  const w = e.target.closest('.w'); if (!w || !S.scrollVolume) return;
  e.preventDefault();
  P.volume = Math.max(0, Math.min(1, P.volume + (e.deltaY < 0 ? .05 : -.05)));
  $$('.w [data-vol] i').forEach(el => el.style.setProperty('--v', String(P.volume)));
}, { passive: false });

document.addEventListener('pointermove', e => {
  const w = e.target.closest('.w.specular'); if (!w) return;
  const r = w.getBoundingClientRect();
  w.style.setProperty('--mx', ((e.clientX - r.left) / r.width * 100).toFixed(1) + '%');
  w.style.setProperty('--my', ((e.clientY - r.top) / r.height * 100).toFixed(1) + '%');
});

/* ─── presets ──────────────────────────────────────────────────── */
const FILTERS = Schema.FILTERS;
$('#filters').innerHTML = FILTERS.map(([k, l]) => `<button data-f="${k}" aria-pressed="${k === presetFilter}">${l}</button>`).join('');
$('#filters').addEventListener('click', e => {
  const b = e.target.closest('[data-f]'); if (!b) return;
  presetFilter = b.dataset.f; $$('[data-f]').forEach(x => x.setAttribute('aria-pressed', x === b)); renderPresets();
});
const presetState = p => ({ ...DEFAULTS, ...p.s });
function presetScene(p, ps, status) {
  if (!isPill(ps)) { const [W, H] = sizeOf(ps); return { html: widgetHTML(ps, status, { noHover: true }), W, H }; }
  const W = Math.max(520, sizeOf(ps)[0] + 330), pm = panelHTML(widgetHTML(ps, status, { noHover: true }), p.env || 'kde', '', W);
  return { html: pm.html, W, H: pm.mh };
}
function renderPresets() {
  const list = PRESETS.filter(p => presetFilter === 'all' || p.cat.includes(presetFilter));
  $('#presets').innerHTML = list.map(p => `<article class="pcard ${activePreset === p.id ? 'active' : ''}" data-preset="${p.id}">
    <div class="pv" title="Apply ${p.name}"><span class="bd bd-${p.bd}"></span><div class="fit"><div class="fi"></div></div></div>
    <div class="meta"><div><h3>${p.name}</h3><p>${p.note}</p><div class="tags">${(p.tags || []).map(([t, k]) => `<span class="new ${k || ''}">${k === 'exist' || k === 'hypr' ? t : 'New · ' + t}</span>`).join('')}</div></div><button class="use">${activePreset === p.id ? 'Applied' : 'Use'}</button></div></article>`).join('');
  $$('.pcard').forEach(card => {
    const p = PRESETS.find(x => x.id === card.dataset.preset), ps = presetState(p);
    const fi = $('.fi', card);
    const getStatus = () => (stageStatus === 'paused' ? 'paused' : 'normal');
    const sc = presetScene(p, ps, getStatus());
    card._size = [sc.W, sc.H];
    mount(fi, sc.html, { key: 'preset-' + p.id, getS: () => ps, getStatus, scale: () => Number(fi.dataset.scale || 1) });
  });
  fitPresets();
}
function fitPresets() {
  $$('.pcard').forEach(card => {
    const [W, H] = card._size || [360, 104];
    const pv = $('.pv', card), fi = $('.fi', card), fit = $('.fit', card);
    if (!pv.clientWidth || !pv.clientHeight) return;
    const sc = Math.max(.01, Math.min(1.25, (pv.clientWidth - 32) / W, (pv.clientHeight - 28) / H));
    fi.dataset.scale = sc;
    fit.style.width = W * sc + 'px'; fit.style.height = H * sc + 'px';
    fi.style.cssText = `width:${W}px;height:${H}px;transform:scale(${sc});transform-origin:0 0`;
  });
}
function renderHero() {
  const p = PRESETS.find(x => x.id === 'liquid'), ps = presetState(p);
  const getStatus = () => (stageStatus === 'paused' ? 'paused' : 'normal');
  const sc = presetScene(p, ps, getStatus());
  const fi = $('#heroFi');
  fi._size = [sc.W, sc.H];
  mount(fi, sc.html, { key: 'hero', getS: () => ps, getStatus, scale: () => Number(fi.dataset.scale || 1) });
  fitHero();
}
function fitHero() {
  const fi = $('#heroFi'); if (!fi || !fi._size) return;
  const [W, H] = fi._size, fit = $('#heroFit'), card = fi.closest('.hero-card');
  if (!card || !card.clientWidth || !card.clientHeight) return;
  const sc = Math.max(.01, Math.min(1.35, (card.clientWidth - 40) / W, (card.clientHeight - 40) / H));
  fi.dataset.scale = sc;
  fit.style.width = W * sc + 'px'; fit.style.height = H * sc + 'px';
  fi.style.cssText = `width:${W}px;height:${H}px;transform:scale(${sc});transform-origin:0 0`;
}
$('#presets').addEventListener('click', e => {
  if (e.target.closest('.w [data-act]')) return;
  const card = e.target.closest('[data-preset]'); if (!card || !(e.target.closest('.use') || e.target.closest('.pv'))) return;
  applyPreset(PRESETS.find(x => x.id === card.dataset.preset));
  showPage('studio');
});

/* ─── presets in settings studio ───────────────────────────────── */
let pickFilter = 'all', playerRev = 0, presetDirty = false;

// Locked parts stay through presets, Surprise me and daily looks.
const LOCKS_HTML = `<div class="locks"><p class="rd">Lock what you like. Presets, Surprise me and daily looks leave it alone.</p><div class="chips" role="group" aria-label="Locked parts">${Schema.LOCK_PARTS.map(p => `<button type="button" data-lock="${p.id}">${p.label.replace('&', '&amp;')}</button>`).join('')}</div></div>`;
function bindLocks(el) {
  $('.locks', el).onclick = e => {
    const button = e.target.closest('[data-lock]'); if (!button) return;
    Object.assign(S, Schema.toggleLock(S, button.dataset.lock));
    save(); syncSettings();
  };
}
function syncLocks(el) {
  const locked = Schema.lockedParts(S);
  $$('[data-lock]', el).forEach(b => b.setAttribute('aria-pressed', locked.includes(b.dataset.lock)));
}

function applyPreset(p) {
  S = PresetCodec.browser(Schema.applyPreset(LOOK_DEFAULTS, nativeState(S), nativeState(presetState(p))));
  activePreset = p.id; presetDirty = false;
  popupOpen = true;
  onChange(); renderPresets();
  toast(`Applied “${p.name}”${Schema.lockedParts(S).length ? ' · kept your locked parts' : ''}`);
}

function presetTile(p, ps, extra) {
  const sc = presetScene(p, ps, 'normal');
  const k = Math.min(1, 138 / sc.W, 58 / sc.H);
  return {
    sc, k,
    html: `<div class="pp" role="button" tabindex="0" data-pid="${p.id}"><div class="ppv"><span class="bd bd-${p.bd || 'breeze'}"></span><div class="fit" style="width:${sc.W * k}px;height:${sc.H * k}px"><div class="fi" style="width:${sc.W}px;height:${sc.H}px;transform:scale(${k});transform-origin:0 0"></div></div></div><div class="tl"><span>${esc(p.name)}</span>${extra || ''}</div></div>`,
  };
}
function fillGrid(grid, list, keyPrefix, extraFn) {
  const tiles = list.map(p => { const ps = presetState(p); return { p, ps, t: presetTile(p, ps, extraFn ? extraFn(p) : '') }; });
  grid.innerHTML = tiles.map(o => o.t.html).join('') || '<div class="rd" style="padding:6px 2px">Nothing saved yet — tune a look, name it below and save.</div>';
  const getStatus = () => (stageStatus === 'paused' ? 'paused' : 'normal');
  tiles.forEach((o, i) => mount($('.fi', grid.children[i]), o.t.sc.html, { key: keyPrefix + o.p.id, getS: () => o.ps, getStatus, scale: () => o.t.k }));
}
function activateOnKey(grid, find) {
  grid.addEventListener('keydown', e => {
    if (e.target.closest('button') || (e.key !== 'Enter' && e.key !== ' ')) return;
    const t = e.target.closest('[data-pid]'); if (!t) return;
    e.preventDefault(); applyPreset(find(t.dataset.pid));
  });
}

function dailyPreset() {
  const p = Schema.dailyLook(Schema.localDay());
  return {...p, s: PresetCodec.browser(p.s)};
}
function savedPresets() { return loadUser().map(p => ({...p, bd: 'breeze', cat: ['mine']})); }
function favoriteIds() { try { return Schema.favoriteIds(localStorage.getItem('pav-favorites')); } catch (_) { return []; } }
function favoriteButton(p) {
  const on = favoriteIds().includes(p.id);
  return `<button class="favorite" data-favorite="${esc(p.id)}" aria-label="${on ? 'Remove from' : 'Add to'} favourites" aria-pressed="${on}">${on ? '★' : '☆'}</button>`;
}
function saveDaily() {
  const p = dailyPreset(), all = loadUser();
  if (!all.some(u => u.id === p.id)) { all.push({id:p.id, name:p.name, s:p.s}); saveUser(all); }
}
function toggleFavorite(id) {
  if (id === dailyPreset().id) saveDaily();
  const ids = favoriteIds();
  try { localStorage.setItem('pav-favorites', JSON.stringify(ids.includes(id) ? ids.filter(x => x !== id) : [...ids, id])); }
  catch (error) { toast('Could not save favourites in this browser'); }
  syncSettings();
}
const projectCounts = {};
let projectContributors = [];
let projectLatestVersion = '';
let projectReleaseState = 'Not checked';
function renderProjectInfo(el) {
  el.innerHTML = `<div class="project-info">
    <div class="project-heading"><img src="assets/studio/icon.png" alt="Plasma Audio Visualizer project icon"><div><h3>${ProjectInfo.name}</h3><div class="project-author"><span class="profile-image"><span aria-hidden="true">M</span><img alt="Muddyblack’s profile picture" hidden></span><a class="ghost-link" href="${ProjectInfo.profile}" target="_blank" rel="noopener">By ${ProjectInfo.author} ↗</a></div></div></div>
    <p>An open-source music visualizer for Plasma and Hyprland. Explore the project, get updates, or help improve it.</p>
    <section class="project-license" aria-label="Version information">
      <strong>Studio version · ${esc(ProjectInfo.currentVersion)}</strong>
      <small>This is the browser studio version, not your installed widget.</small>
      <span data-project-latest></span><span data-project-version-status role="status"></span>
      <div class="project-actions"><a class="ghost-link" data-project-release href="${ProjectInfo.releasesPage}" target="_blank" rel="noopener">View latest release ↗</a>
      <button class="ghost-link" type="button" data-project-check>Check again</button></div>
    </section>
    <div class="project-stats">${ProjectInfo.statistics.map(stat => `<a href="${stat.href}" target="_blank" rel="noopener" data-project-stat="${stat.id}" aria-label="${stat.label}"><span class="project-stat-top"><img src="assets/studio/icons/${stat.icon}" alt="" aria-hidden="true"><b>—</b></span><span>${stat.label} ↗</span></a>`).join('')}</div>
    <div class="project-license"><strong>License · ${ProjectInfo.license}</strong><small>${ProjectInfo.licenseId} · From the bundled LICENSE file</small></div>
    <section class="project-contributors" aria-label="Contributors" hidden></section>
    <section class="project-funding" aria-labelledby="project-funding-title">
      <h4 id="project-funding-title">Support the project</h4>
      <div class="project-funding-links">${ProjectInfo.funding.map(link => `<a href="${link.url}" target="_blank" rel="noopener" aria-label="Support on ${link.label}"><img src="assets/studio/icons/${link.icon}" alt="" aria-hidden="true"><span>${link.label}</span></a>`).join('')}</div>
    </section>
    <div class="project-actions"><a class="ghost-link" href="${ProjectInfo.repository}" target="_blank" rel="noopener">View source on GitHub ↗</a>
    <a class="ghost-link" href="${ProjectInfo.repository}/issues" target="_blank" rel="noopener">Report an issue ↗</a></div></div>`;
  $('[data-project-check]', el).onclick = loadProjectRelease;
  const avatar = $('.profile-image img', el);
  avatar.onload = () => { avatar.hidden = false; };
  avatar.onerror = () => { avatar.hidden = true; };
  return () => {
    if (activeTab !== 'about' && !query) return;
    $('[data-project-latest]', el).textContent = 'Latest stable release · ' + (projectLatestVersion || '—');
    const status = projectLatestVersion ? ProjectInfo.releaseStatus(ProjectInfo.currentVersion, projectLatestVersion) : projectReleaseState;
    $('[data-project-version-status]', el).textContent = status;
    $('[data-project-release]', el).textContent = status === 'Update available' ? 'Get update ↗' : 'View latest release ↗';
    $('[data-project-check]', el).disabled = projectReleaseState === 'Checking…';
    if (!avatar.hasAttribute('src')) avatar.src = ProjectInfo.avatar;
    for (const stat of ProjectInfo.statistics) {
      const item = $(`[data-project-stat="${stat.id}"]`, el), value = projectCounts[stat.id];
      $('b', item).textContent = value || '—';
    }
    const section = $('.project-contributors', el);
    section.hidden = projectContributors.length === 0;
    const signature = projectContributors.map(c => `${c.login}:${c.commits}`).join('|');
    if (signature && section.dataset.signature !== signature) {
      section.dataset.signature = signature;
      section.innerHTML = `<div class="project-contributors-head"><h4>Contributors</h4><a href="${ProjectInfo.contributorsPage}" target="_blank" rel="noopener">See all on GitHub ↗</a></div><div class="project-contributor-list">${projectContributors.map(c => `<a class="project-contributor" href="${c.profile}" target="_blank" rel="noopener"><span class="contributor-avatar"><img src="${c.avatar}" alt="" loading="lazy"></span><span class="contributor-copy"><strong>${esc(c.login)}</strong><small>${c.commits} ${c.commits === 1 ? 'commit' : 'commits'}</small></span></a>`).join('')}</div>`;
    }
  };
}

function renderPresetPicker(el) {
  el.innerHTML = `<div class="pp-top"><select class="sel" data-preset-category aria-label="Preset category">${FILTERS.map(([k, l]) => `<option value="${k}">${k === 'all' ? 'All categories' : l}</option>`).join('')}</select></div>${LOCKS_HTML}
    <p class="rd" data-daily-note hidden></p><div class="pp-grid"></div>
    <button class="ghost" data-save-daily hidden>Save today’s look</button>
    <label class="keep daily-auto" data-auto-row hidden><input type="checkbox" class="switch" data-auto-daily>Apply today’s look automatically</label>
    <p class="rd" data-auto-note hidden>Once per day when opened or left running. Manual changes stay until tomorrow. In this web studio, this affects only this browser.</p>`;
  const grid = $('.pp-grid', el);
  let builtFor = '';
  const list = () => pickFilter === 'daily' ? [dailyPreset()] : pickFilter === 'favorites'
    ? [...PRESETS, ...savedPresets()].filter(p => favoriteIds().includes(p.id))
    : PRESETS.filter(p => pickFilter === 'all' || p.cat.includes(pickFilter));
  const find = id => list().find(p => p.id === id);
  $('[data-preset-category]', el).onchange = e => { pickFilter = e.target.value; syncSettings(); };
  bindLocks(el);
  $('[data-save-daily]', el).onclick = () => { saveDaily(); syncSettings(); toast('Saved to My presets'); };
  $('[data-auto-daily]', el).onchange = e => { S.autoDailyLook = e.target.checked; save(); checkDailyLook(); syncSettings(); };
  grid.addEventListener('click', e => {
    const star = e.target.closest('[data-favorite]');
    if (star) { toggleFavorite(star.dataset.favorite); return; }
    const t = e.target.closest('[data-pid]'); if (t) applyPreset(find(t.dataset.pid));
  });
  activateOnKey(grid, find);
  return () => {
    const want = pickFilter + ':' + playerRev + ':' + Schema.localDay() + ':' + JSON.stringify(favoriteIds()) + ':' + JSON.stringify(loadUser());
    if (builtFor !== want) {
      builtFor = want;
      fillGrid(grid, list(), 'pick-', favoriteButton);
      if (!list().length) grid.innerHTML = '<p class="rd">Star a built-in or saved look to find it here.</p>';
    }
    $('[data-preset-category]', el).hidden = ['daily', 'favorites'].includes(pickFilter);
    $('[data-preset-category]', el).value = pickFilter;
    syncLocks(el);
    $('[data-daily-note]', el).hidden = pickFilter !== 'daily';
    $('[data-daily-note]', el).textContent = dailyPreset().note + '. One look all day. Save it to keep it.';
    $('[data-save-daily]', el).hidden = pickFilter !== 'daily';
    $('[data-save-daily]', el).disabled = loadUser().some(p => p.id === dailyPreset().id);
    $('[data-auto-row]', el).hidden = pickFilter !== 'daily';
    $('[data-auto-note]', el).hidden = pickFilter !== 'daily';
    $('[data-auto-daily]', el).checked = !!S.autoDailyLook;
    $$('[data-pid]', grid).forEach(t => t.setAttribute('aria-pressed', t.dataset.pid === activePreset && !presetDirty));
  };
}

const loadUser = () => { try { return JSON.parse(localStorage.getItem('pav-user-presets')) || []; } catch (e) { return []; } };
const saveUser = list => { try { localStorage.setItem('pav-user-presets', JSON.stringify(list)); } catch (e) { } };
const diffOf = st => PresetCodec.browser(PresetCodec.decode(PresetCodec.encode('Saved look', st, LOOK_DEFAULTS, true), LOOK_DEFAULTS, false).settings);

function renderUserPresets(el) {
  el.innerHTML = `${LOCKS_HTML}<div class="pp-grid"></div>
    <div class="saverow"><input placeholder="Name this look…" maxlength="32" aria-label="Preset name"><button class="primary" data-save>Save current</button></div>
    <div class="saverow"><button class="ghost" data-export>Copy current as JSON</button><button class="ghost" data-import>Import JSON…</button></div>
    <p class="rd share-help">To share a saved look, select it, then Copy current as JSON. Others can use Import JSON. Custom QML files are not included. To suggest a built-in preset for everyone, contribute the JSON and a screenshot in a pull request. <a href="${Schema.SHARE_URL}" target="_blank" rel="noopener">How to contribute ↗</a></p>`;
  const grid = $('.pp-grid', el), name = $('.saverow input', el);
  bindLocks(el);
  let builtFor = '';
  const list = () => loadUser().map(u => ({ ...u, bd: 'breeze', cat: ['mine'] }));
  const find = id => list().find(u => u.id === id);
  $('[data-save]', el).onclick = () => {
    const all = loadUser(), n = name.value.trim() || `My look ${all.length + 1}`;
    all.push({ id: 'u' + Date.now().toString(36), name: n, s: diffOf(S) });
    saveUser(all);
    name.value = ''; activePreset = all[all.length - 1].id; presetDirty = false;
    syncSettings(); toast(`Saved “${n}”`);
  };
  name.onkeydown = e => { if (e.key === 'Enter') $('[data-save]', el).click(); };
  $('[data-export]', el).onclick = async () => {
    const txt = PresetCodec.encode(name.value.trim() || 'Shared look', S, LOOK_DEFAULTS, true);
    try { await navigator.clipboard.writeText(txt); toast('Look copied as JSON'); } catch (e) { prompt('Copy this JSON', txt); }
  };
  $('[data-import]', el).onclick = () => {
    const txt = prompt('Paste a look (JSON)'); if (!txt) return;
    try {
      const o = PresetCodec.decode(txt, LOOK_DEFAULTS, true), all = loadUser();
      const u = { id: 'u' + Date.now().toString(36), name: o.name || 'Imported look', s: o.settings };
      all.push(u); saveUser(all); applyPreset(u);
    } catch (e) { toast(e.message || 'That is not a valid look'); }
  };
  grid.addEventListener('click', e => {
    const star = e.target.closest('[data-favorite]');
    if (star) { toggleFavorite(star.dataset.favorite); return; }
    const del = e.target.closest('[data-del]');
    if (del) { e.stopPropagation(); saveUser(loadUser().filter(u => u.id !== del.dataset.del)); syncSettings(); return; }
    const t = e.target.closest('[data-pid]'); if (t) applyPreset(find(t.dataset.pid));
  });
  activateOnKey(grid, find);
  return () => {
    syncLocks(el);
    const L = list(), want = JSON.stringify(L) + ':' + playerRev + ':' + JSON.stringify(favoriteIds());
    if (builtFor !== want) { builtFor = want; fillGrid(grid, L, 'mine-', u => `${favoriteButton(u)}<button class="del" data-del="${u.id}" aria-label="Delete ${esc(u.name)}">×</button>`); }
    $$('[data-pid]', grid).forEach(t => t.setAttribute('aria-pressed', t.dataset.pid === activePreset && !presetDirty));
  };
}

/* ─── studio diagrams & sections ───────────────────────────────── */
function renderDiagSVG(k) {
  const shapes = Diagrams.shapes[k] || [];
  return shapes.map(s => `<${s.tag} class="${s.cls || ''}" ${Object.entries(s).filter(([attr]) => attr !== 'tag' && attr !== 'cls').map(([attr, val]) => `${attr}="${val}"`).join(' ')}/>`).join('');
}
const diag = k => `<svg class="diag" viewBox="0 0 64 36" aria-hidden="true">${renderDiagSVG(k)}</svg>`;
const TABS = Schema.MAIN_TABS.filter(tab => !tab.nativeOnly).map(tab => ({ ...tab, ic: `<path d="${tab.icon}"/>` }));

function platformNote(topic) {
  const text = Schema.NOTES[topic]?.[env] || '';
  return `<div class="note"><i>◇</i><div><b>${env === 'kde' ? 'On Plasma' : 'On Hyprland'}</b>: ${esc(text)}</div></div>`;
}

function renderAnchor(el) {
  const spots = [];
  for (const v of [.08, .5, .92]) for (const h of ['left', 'center', 'right']) spots.push([h, v]);
  el.innerHTML = `<div class="monitor"><div class="anch">${spots.map(([h, v], i) => `<button data-i="${i}" aria-label="${h} ${v}"><span></span></button>`).join('')}</div></div>`;
  const btns = $$('button', el);
  btns.forEach(b => b.onclick = () => { const [h, v] = spots[b.dataset.i]; update({ hAnchor: h, verticalPosition: v }); });
  return s => btns.forEach(b => { const [h, v] = spots[b.dataset.i]; b.setAttribute('aria-pressed', s.hAnchor === h && Math.abs(s.verticalPosition - v) < .21); });
}

/* ─── settings builder from Schema.SECTIONS ────────────────────── */
let rows = [];
function buildRow(r) {
  const el = document.createElement('div');
  el.className = 'row' + (r.full ? ' full' : '');
  const options = r.opts === 'audioSources' ? [['auto', 'Default output monitor (desktop app lists live sources)']] : r.opts === 'screens' ? [['', 'First available display'], ['all', 'Every monitor']] : (r.opts || []);
  const get = state => Schema.rowValue(r, nativeState(state));
  const set = value => PresetCodec.browser(Schema.rowPatch(r, value, nativeState(S)));
  const isNew = r.isNew;
  const isHypr = r.isHypr || (r.k && HYPR.hasOwnProperty(r.k));
  const badges = `${isNew ? '<span class="new">New</span>' : ''}${isHypr ? '<span class="new hypr">Hyprland</span>' : ''}`;
  const head = r.label ? `<div class="rh"><div class="rt">${r.label}${badges}</div>${r.desc ? `<div class="rd">${r.desc}</div>` : ''}</div>` : '';
  let sync = () => { };

  const fmt = value => Schema.format(r.fmt, value);

  if (r.type === 'switch') {
    el.innerHTML = head + `<div class="rc"><input type="checkbox" class="switch" aria-label="${r.label}"></div>`;
    const inp = $('input', el);
    inp.onchange = () => update(set(inp.checked));
    sync = s => { inp.checked = !!get(s); };
  } else if (r.type === 'range') {
    el.innerHTML = head + `<div class="rc range"><input type="range" min="${r.min}" max="${r.max}" step="${r.step}" aria-label="${r.label}"><output></output></div>`;
    const inp = $('input', el), out = $('output', el);
    inp.oninput = () => update(set(Number(inp.value)));
    sync = s => { const v = get(s); if (document.activeElement !== inp) inp.value = v; out.textContent = fmt ? fmt(v) : v; inp.style.setProperty('--f', (v - r.min) / (r.max - r.min) * 100 + '%'); };
  } else if (r.type === 'seg') {
    el.innerHTML = head + `<div class="rc"><div class="seg" role="group" aria-label="${r.label}">${r.opts.map(([v, l, n], i) => `<button data-i="${i}">${l}${n ? '<span class="new">New</span>' : ''}</button>`).join('')}</div></div>`;
    const btns = $$('button', el);
    btns.forEach(b => b.onclick = () => update(set(r.opts[b.dataset.i][0])));
    sync = s => btns.forEach(b => b.setAttribute('aria-pressed', r.opts[b.dataset.i][0] === get(s)));
  } else if (r.type === 'chips') {
    el.innerHTML = head + `<div class="chips">${r.opts.map(([v, l]) => `<button data-v="${v}">${l}</button>`).join('')}</div>`;
    const btns = $$('button', el);
    btns.forEach(b => b.onclick = () => {
      const cur = Schema.fields(get(S)), v = b.dataset.v;
      const next = cur.includes(v) ? cur.filter(x => x !== v) : r.opts.map(o => o[0]).filter(x => cur.includes(x) || x === v);
      update(set(next.join(',')));
    });
    sync = s => { const cur = Schema.fields(get(s)); btns.forEach(b => b.setAttribute('aria-pressed', cur.includes(b.dataset.v))); };
  } else if (r.type === 'select') {
    el.innerHTML = head + `<div class="rc"><select class="sel" aria-label="${r.label}">${options.map(([v, l]) => `<option value="${v}">${l}</option>`).join('')}</select></div>`;
    const sel = $('select', el);
    sel.onchange = () => update(set(sel.value));
    sync = s => { sel.value = get(s); };
  } else if (r.type === 'color') {
    const sws = r.swatches || SWATCHES;
    el.innerHTML = head + `<div class="rc swatches">${r.auto ? `<button class="sw sw-auto" data-c="" title="${r.auto}" aria-label="${r.auto}"></button>` : ''}${sws.map(c => `<button class="sw" data-c="${c}" style="background:${c}" aria-label="${c}"></button>`).join('')}<label class="swc" title="Pick any colour"><input type="color" aria-label="${r.label}"></label></div>`;
    const btns = $$('.sw', el), inp = $('input', el);
    btns.forEach(b => b.onclick = () => update(set(b.dataset.c)));
    inp.oninput = () => update(set(inp.value));
    sync = s => { const v = String(get(s) || '').toLowerCase(); btns.forEach(b => b.setAttribute('aria-pressed', b.dataset.c === v)); if (document.activeElement !== inp) inp.value = v || '#ffffff'; };
  } else if (r.type === 'tiles') {
    const opts = r.opts.map((o, i) => {
      const v = typeof o === 'object' ? o.v : o[0];
      const label = typeof o === 'object' ? o.label : o[1];
      const pvKind = typeof o === 'object' ? o.pv : 'diagram';
      let pvHtml = '';
      if (pvKind === 'dock') pvHtml = `<span class="dockpv" data-v="${v}"></span>`;
      else if (pvKind === 'material') pvHtml = `<canvas data-c="material" data-material="${v}"></canvas>`;
      else if (pvKind === 'shape') pvHtml = `<span style="--cover:${TRACKS[P.track].cover}">${artHTML({...DEFAULTS, artShape:v}, derive(DEFAULTS, 'demo'), 32, {coverOK:true, small:true})}</span>`;
      else if (pvKind === 'format') pvHtml = `<span class="formatpv ${v}"></span>`;
      else if (pvKind === 'palette') pvHtml = `<span class="palette-preview" style="background:linear-gradient(90deg,${PALETTES[v].join(',')})"></span>`;
      else if (pvKind === 'diagram') pvHtml = diag(v);
      else if (pvKind === 'viz') pvHtml = `<canvas data-c="wave" data-i="${v}"></canvas>`;
      else if (pvKind === 'progress') pvHtml = v === 10 ? '<div class="artwrap" style="--a:32px"><div class="art" style="--a:32px"></div><i class="rg"></i></div>' : `<div class="pbwrap">${pbHTML(v, { showTimes: true, timeFormat: 'total' }, v === 0 || v === 2, 238, .58)}</div>`;
      else if (pvKind === 'orbit') pvHtml = `<canvas data-c="orbit" data-i="${v}"></canvas>`;
      else if (pvKind === 'textEdge') pvHtml = `<span class="edgepv edge-${v}" data-key="${o.colorKey}" data-auto="${o.autoKey}"><b>Aa</b></span>`;
      else pvHtml = o.pv || '';
      return { v, label, pvHtml, isNew: o.isNew };
    });
    el.innerHTML = head + `<div class="tiles" style="--tw:${r.tw || 112}px">${opts.map((o, i) => `<button class="tile" data-i="${i}"><span class="tpv">${o.pvHtml}</span><span class="tl">${o.label}${o.isNew ? '<span class="new">New</span>' : ''}</span></button>`).join('')}</div>`;
    const btns = $$('.tile', el);
    btns.forEach(b => b.onclick = e => { if (!e.target.closest('[data-act]')) update(set(opts[b.dataset.i].v)); });
    $$('canvas[data-c]', el).forEach(c => {
      if (c.dataset.c === 'material') {
        const paint = () => { const cv = prepCanvas({el:c}); if (cv) MaterialPreview.draw(cv.ctx, cv.w, cv.h, c.dataset.material); };
        const observer = new ResizeObserver(paint); observer.observe(c);
        requestAnimationFrame(paint);
        return;
      }
      const ti = Number(c.closest('.tile').dataset.i);
      const optV = opts[ti].v;
      if (c.dataset.c === 'wave') registry.push({ el: c, kind: 'wave', key: 'tile-viz-' + ti, viz: optV, getS: () => S, getStatus: () => 'demo' });
      else if (c.dataset.c === 'orbit') registry.push({ el: c, kind: 'orbit', key: 'tile-orbit-' + ti, orbit: ti, getS: () => S, getStatus: () => 'demo' });
      else registry.push({ el: c, kind: 'seek', key: 'tile-seek-' + ti, pbs: optV, fixedP: .58, getS: () => S, getStatus: () => 'demo' });
    });
    sync = s => {
      btns.forEach(b => b.setAttribute('aria-pressed', opts[b.dataset.i].v === get(s)));
      $$('.edgepv', el).forEach(ep => { const ink = s.useSystemText ? '#ffffff' : s.customTextColor; ep.style.setProperty('--edge', ColourStyle.edge(s[ep.dataset.auto] ?? true, s[ep.dataset.key], ink)); ep.style.color = ink; ep.classList.toggle('ink-dark', ColourStyle.luminance(ink) <= 0.5); });
      $$('.dockpv', el).forEach(dp => { const html = dockHTML({ ...s, dockStyle: dp.dataset.v }, true); if (dp.innerHTML !== html) dp.innerHTML = html; });
    };
  } else if (r.type === 'presets') {
    sync = renderPresetPicker(el);
  } else if (r.type === 'projectInfo') {
    sync = renderProjectInfo(el);
  } else if (r.type === 'userPresets') {
    sync = renderUserPresets(el);
  } else if (r.type === 'note') {
    el.innerHTML = '<div class="nt"></div>';
    const box = $('.nt', el);
    sync = () => { const html = r.html ? r.html() : platformNote(r.note); if (box.innerHTML !== html) box.innerHTML = html; };
  } else if (r.type === 'customStyle') {
    el.innerHTML = `<details><summary>${r.label}</summary><div class="note">${r.desc || ''} Import local QML in the desktop widget. The browser demo shows built-in styles. ${r.docs ? `<a href="${r.docs}">QML interface and example</a>` : ''}</div></details>`;
  } else if (r.type === 'anchor') {
    sync = renderAnchor(el);
  } else if (r.type === 'diagnostics') {
    el.innerHTML = '<div class="note">Browser demo: choose a system monitor or virtual audio input above for live visuals if your browser lists one; the default input is usually a microphone. Track details and playback controls stay as samples. Run diagnostics in the desktop widget to check its own audio capture.</div>';
  } else if (r.type === 'custom') {
    el.innerHTML = head + '<div class="cust"></div>';
    sync = r.render($('.cust', el));
  }
  return { el, r, sync };
}

function renderSettings() {
  $('#tabs').innerHTML = TABS.map(t => `<button role="tab" data-tab="${t.id}" aria-selected="${t.id === activeTab}"><svg viewBox="0 0 24 24">${t.ic}</svg>${t.label}</button>`).join('');
  const body = $('#pbody');
  if (!$('#subtabs')) $('#tabs').insertAdjacentHTML('afterend', '<div id="subtabs" class="studio-subtabs"></div>');
  body.innerHTML = '';
  rows = [];
  for (const sec of Schema.SECTIONS) {
    const wrap = document.createElement('div');
    wrap.className = 'sec'; wrap.dataset.tab = sec.tab; wrap._sec = sec;
    wrap.innerHTML = `<h4>${sec.title}</h4><div class="card"></div>`;
    for (const r of sec.rows.filter(r => !r.nativeOnly)) { const row = buildRow(r); $('.card', wrap).appendChild(row.el); rows.push(row); }
    body.appendChild(wrap);
  }
  body.insertAdjacentHTML('beforeend', '<div class="empty-search" hidden>No settings match that search.</div>');
}

function syncSettings() {
  $$('[data-acc]').forEach(b => b.setAttribute('aria-pressed', !S.useSystemAccent && !S.accentFromArt && b.dataset.acc === S.customColor));
  const q = query.trim().toLowerCase(), state = nativeState(S);
  for (const row of rows) {
    row.el.hidden = !Schema.rowVisible(row.r, {}, state, env, q);
    row.el.classList.toggle('disabled', !!(row.r.disabled && row.r.disabled(nativeState(S), env)));
    if (!row.el.hidden) row.sync(S);
  }
  let any = false;
  $$('.sec', $('#pbody')).forEach(sec => {
    const inTab = q ? true : sec.dataset.tab === activeTab;
    const visRows = $$('.row', sec).filter(r => !r.hidden);
    sec.hidden = !inTab || !visRows.length || (sec._sec.when && !sec._sec.when(nativeState(S), env));
    $$('.row', sec).forEach(r => r.classList.remove('first'));
    if (visRows[0]) visRows[0].classList.add('first');
    if (!sec.hidden) any = true;
  });
  $('.empty-search').hidden = any;
  const group = Schema.tabGroup(activeTab);
  $$('#tabs [data-tab]').forEach(b => b.setAttribute('aria-selected', !q && b.dataset.tab === group));
  const sub = $('#subtabs');
  sub.hidden = !!q || !['presets', 'appearance'].includes(group);
  const choices = group === 'presets' ? Schema.PRESET_VIEWS : StudioCatalog.tabs.filter(t => Schema.APPEARANCE_TABS.includes(t.id)).map(t => [t.id, t.label, t.icon]);
  const selected = group === 'presets' ? activeTab === 'saved' ? 'mine' : ['daily', 'favorites'].includes(pickFilter) ? pickFilter : 'all' : activeTab;
  const signature = group + ':' + selected;
  if (sub.dataset.signature !== signature) {
    sub.dataset.signature = signature;
    sub.innerHTML = `<div class="seg">${choices.map(([id, label, icon]) => `<button data-sub="${id}" aria-pressed="${id === selected}">${icon ? `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${icon}"/></svg>` : ""}${label}</button>`).join('')}</div>`;
    sub.onclick = e => {
      const button = e.target.closest('[data-sub]'); if (!button) return;
      if (group === 'presets') { pickFilter = button.dataset.sub; activeTab = pickFilter === 'mine' ? 'saved' : 'presets'; }
      else activeTab = button.dataset.sub;
      $('#pbody').scrollTop = 0; syncSettings();
    };
  }
}
$('#tabs').addEventListener('click', e => {
  const b = e.target.closest('[data-tab]'); if (!b) return;
  activeTab = b.dataset.tab === 'appearance' ? 'viz' : b.dataset.tab; query = ''; $('#pbody').scrollTop = 0; $('#search').value = ''; syncSettings();
});
$('#search').addEventListener('input', e => { query = e.target.value; syncSettings(); });
document.addEventListener('keydown', e => {
  if (e.key === '/' && !/INPUT|SELECT|TEXTAREA/.test(document.activeElement.tagName)) { e.preventDefault(); $('#search').focus(); }
  if (e.key === 'Escape') $('#lightbox').hidden = true;
});

/* ─── config diff ──────────────────────────────────────────────── */
function configEntries() {
  const out = [];
  const eq = (a, b) => typeof a === 'number' ? Math.abs(a - b) < 1e-6 : JSON.stringify(a) === JSON.stringify(b);
  const canonical = nativeState(S);
  for (const [k, def] of Object.entries(EXISTING)) {
    const v = canonical[k];
    if (!eq(v, def)) out.push([k, v, '']);
  }
  for (const [k, def] of Object.entries(HYPR)) if (!eq(S[k], def)) out.push([k, S[k], 'ishypr']);
  return out;
}
const fmtVal = v => typeof v === 'number' && !Number.isInteger(v) ? String(Math.round(v * 100) / 100) : String(v);
function renderConfig() {
  const list = configEntries();
  const preset = PRESETS.find(p => p.id === activePreset);
  $('#cfgTitle').innerHTML = `Changed settings <span>· ${list.length}${preset ? ` · based on ${preset.name}` : ''}</span>`;
  $('#cfg').innerHTML = list.length ? list.map(([k, v, c]) => `<span class="kv ${c}"><b>${k}</b>${esc(fmtVal(v))}</span>`).join('') : '<span class="none">Everything is at its default — this is the widget exactly as it ships today.</span>';
}
$('#copyCfg').onclick = async () => {
  const txt = '[General]\n' + configEntries().map(([k, v]) => `${k}=${fmtVal(v)}`).join('\n');
  try { await navigator.clipboard.writeText(txt); toast('Config copied'); } catch (e) { toast('Clipboard blocked — see the list above'); }
};
$('#resetAll').onclick = () => { S = { ...structuredClone(DEFAULTS), lockedParts: S.lockedParts }; activePreset = 'classic'; onChange(); renderPresets(); toast('Back to the shipped defaults'); };
$('#shuffle').onclick = () => {
  S = PresetCodec.browser(Schema.surprise(LOOK_DEFAULTS, nativeState(S), ["lyrics"]));
  activePreset = null; popupOpen = true; onChange(); renderPresets();
};

/* ─── gallery statistics ─── */
$('#stats').innerHTML = [[VIZ.length, 'visualizers'], [PBS.length, 'progress bars'], [Layouts.MODES.length + 1, 'layouts'], [PRESETS.length, 'presets']].map(([n, l]) => `<div class="stat-item"><b>${n}</b>${l}</div>`).join('');

// Shields uses the same download sources as the README and supports browser requests.
async function loadProjectCounts() {
  const sources = Object.fromEntries(ProjectInfo.statistics.map(stat => [stat.id, stat.url]));
  await Promise.allSettled(Object.entries(sources).map(async ([key, url]) => {
    try {
      const response = await fetch(url, {signal: AbortSignal.timeout(8000)});
      if (!response.ok) return;
      const count = ProjectInfo.count(await response.text());
      if (!count) return;
      projectCounts[key] = count;
      $$(`[data-count="${key}"]`).forEach(node => {
        node.textContent = count;
        node.setAttribute('aria-label', `${count} ${key === 'stars' ? 'stars' : 'downloads'}`);
      });
      syncSettings();
    } catch (_) { /* Keep unavailable counts hidden; links remain usable. */ }
  }));
}
loadProjectCounts();
async function loadProjectContributors() {
  try {
    const response = await fetch(ProjectInfo.contributorsUrl, {signal: AbortSignal.timeout(8000)});
    if (!response.ok) return;
    projectContributors = ProjectInfo.contributors(await response.text());
    if (projectContributors.length) syncSettings();
  } catch (_) { /* The section appears only when GitHub responds. */ }
}
loadProjectContributors();
async function loadProjectRelease() {
  if (projectReleaseState === 'Checking…') return;
  projectReleaseState = 'Checking…';
  projectLatestVersion = '';
  syncSettings();
  try {
    const response = await fetch(ProjectInfo.latestReleaseUrl, {signal: AbortSignal.timeout(8000)});
    projectLatestVersion = response.ok ? ProjectInfo.releaseVersion(await response.text()) : '';
  } catch (_) { /* Keep the installed version visible when GitHub is unavailable. */ }
  projectReleaseState = projectLatestVersion ? 'Checked' : 'Could not check for updates';
  syncSettings();
}

/* ─── glue ─────────────────────────────────────────────────────── */
let toastTimer;
function toast(msg) { const t = $('#toast'); t.textContent = msg; t.classList.add('on'); clearTimeout(toastTimer); toastTimer = setTimeout(() => t.classList.remove('on'), 1800); }
function update(patch) {
  Object.assign(S, patch);
  presetDirty = true;
  if (activePreset) { $$('.pcard.active').forEach(c => c.classList.remove('active')); $$('.pcard .use').forEach(b => b.textContent = 'Use'); }
  onChange();
}
function onChange() {
  save();
  document.body.classList.toggle('rm', S.reducedMotion);
  renderMain(); syncSettings(); renderConfig();
}
function renderPlayers() { playerRev++; renderMain(); renderPresets(); renderHero(); syncSettings(); }

function checkDailyLook() {
  const next = Schema.dailyUpdate(LOOK_DEFAULTS, nativeState(S), Schema.localDay());
  if (!next) return;
  S = PresetCodec.browser(next);
  activePreset = dailyPreset().id;
  presetDirty = false;
  onChange();
}
setInterval(() => { checkDailyLook(); syncSettings(); }, 30000);
document.addEventListener('visibilitychange', () => {
  if (!document.hidden) { checkDailyLook(); syncSettings(); }
});

renderSettings();
checkDailyLook();
onChange();
renderPresets();
renderHero();
// Reports into the Info tab, so it needs the settings rendered above.
loadProjectRelease();
requestAnimationFrame(frame);
