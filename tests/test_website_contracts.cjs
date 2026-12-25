// Run with node tests/test_website_contracts.cjs. Exercises the generated QML
// modules and browser adapter together without pretending to verify browser pixels.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '..', 'docs', 'website');
const context = vm.createContext({console, assert, structuredClone});
context.window = context;
const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
for (const [, file] of html.matchAll(/<script src="([^"]+)"/g)) {
  if (file !== 'app.js') vm.runInContext(fs.readFileSync(path.join(root, file), 'utf8'), context, {filename:file});
}
const source = fs.readFileSync(path.join(root, 'app.js'), 'utf8');
assert(!source.includes('getDisplayMedia'), 'The live preview must never open a screen or video picker');
const manifest = JSON.parse(fs.readFileSync(path.resolve(root, '../../package/metadata.json'), 'utf8'));
assert.equal(vm.runInContext('ProjectManifest.version', context), manifest.KPlugin.Version);
assert.equal(vm.runInContext('ProjectInfo.currentVersion', context), manifest.KPlugin.Version);
assert.equal(vm.runInContext('ProjectInfo.releaseStatus("3.9.0", "3.10.0")', context), 'Update available');
assert.equal(vm.runInContext(`ProjectInfo.releaseVersion('{"message":"rate limited"}')`, context), '');
assert.equal(vm.runInContext('ProjectInfo.contributors(JSON.stringify([{login:"Helpful-Dev",type:"User",contributions:3},{login:"<script>",type:"User",contributions:2}])).length', context), 1);
assert.equal(vm.runInContext('ProjectInfo.licenseId', context), 'GPL-3.0-or-later');
vm.runInContext(source.slice(source.indexOf('const HYPR ='), source.indexOf('let lastT =')), context);
vm.runInContext(source.slice(source.indexOf('const presetState ='), source.indexOf('function renderPresets()')), context);
vm.runInContext(`
  assert.deepEqual(Array.from(sizeOf(DEFAULTS)), [360, 104]);
  assert(Schema.APPEARANCE_TABS.includes('buttons'));
  const buttonPicker = Schema.SECTIONS.flatMap(s => s.rows).find(r => r.id === 'customButtons');
  assert.equal(buttonPicker.type, 'customStyle');
  assert(buttonPicker.docs.includes('custom-playback-buttons'));
  assert.equal(DEFAULTS.customButtons, '');
  assert.equal(DEFAULTS.customButtonStyles, '');
  assert.equal(typeof DEFAULTS.detailFields, 'string');
  for (const preset of PRESETS) {
    const state = presetState(preset), size = sizeOf(state);
    assert(size.every(v => Number.isFinite(v) && v > 0), preset.id);
    for (const status of ['normal', 'paused', 'idle', 'backend']) {
      const html = widgetHTML(state, status);
      assert(!/NaN|undefined/.test(html), preset.id + ': invalid markup');
    }
  }
  const compact = presetState(PRESETS.find(p => p.id === 'compact'));
  assert.equal(compact.layoutMode, 'compact');
  assert.deepEqual(Array.from(sizeOf(compact)), [200, 84]);
  const artwork = presetState(PRESETS.find(p => p.id === 'cover'));
  assert.equal(artwork.surfaceStyle, 'art');
  assert.equal(nativeState(artwork).artBg, true);
  for (const section of Schema.SECTIONS) for (const row of section.rows) {
    if (row.get) assert.doesNotThrow(() => row.get(nativeState(DEFAULTS)));
    if (row.when) assert.doesNotThrow(() => row.when(nativeState(DEFAULTS), 'kde'));
  }
  const layoutRow = Schema.SECTIONS.flatMap(s => s.rows).find(r => r.k === 'layoutMode');
  for (const mode of ['classic', 'compact', 'orbit', 'pill']) {
    const state = {...DEFAULTS, ...PresetCodec.browser(Schema.rowPatch(layoutRow, mode, nativeState(DEFAULTS)))};
    assert.equal(Schema.rowValue(layoutRow, nativeState(state)), mode);
  }
  const panelIcon = {...DEFAULTS, layoutMode:'pillicon', pillEq:'visualizer'};
  assert(widgetHTML(panelIcon, 'normal').includes('class="art'));
  const artless = widgetHTML({...panelIcon, showArtThumb:false}, 'normal');
  assert(artless.includes('data-c="wave"') && !artless.includes('class="art'), 'Show artwork off leaves only the visualizer');
  assert.equal(DEFAULTS.textStyle, 'none');
  assert(!widgetHTML(DEFAULTS, 'normal').includes('edge-'), 'No text edge by default');
  assert.equal(DEFAULTS.textStyleAutoColor, true);
  const edged = widgetHTML({...DEFAULTS, textStyle:'outline', textStyleAutoColor:false, textStyleColor:'#123456'}, 'normal');
  assert(edged.includes('edge-outline') && edged.includes('--edge:#123456'), 'Text edge reaches the preview');
  // Automatic contrasts with the text: light text, dark edge; dark text, light edge.
  assert(widgetHTML({...DEFAULTS, textStyle:'shadow', useSystemText:false, customTextColor:'#f2f2f2'}, 'normal').includes('--edge:#101318'), 'Automatic edge is dark behind light text');
  const dark = widgetHTML({...DEFAULTS, textStyle:'frosted', useSystemText:false, customTextColor:'#2e333a'}, 'normal');
  assert(dark.includes('--edge:#f4f6f8') && dark.includes('edge-frosted') && dark.includes('ink-dark'), 'Frosted with dark ink takes light glass');
  assert(widgetHTML({...DEFAULTS, showBg:true, surfaceStyle:'solid', solidColor:'#2a2e33'}, 'normal').includes('--solid:#2a2e33'), 'Solid colour reaches the preview');
  const textRow = Schema.SECTIONS.flatMap(s => s.rows).find(r => r.id === 'textColor');
  assert.equal(textRow.auto, 'System');
  assert.deepEqual({...Schema.rowPatch(textRow, '', nativeState(DEFAULTS))}, {useSystemText: true});
  assert.deepEqual({...Schema.rowPatch(textRow, '#ff6fb0', nativeState(DEFAULTS))}, {useSystemText: false, customTextColor: '#ff6fb0'});
  assert(widgetHTML({...panelIcon, pillEq:'live', showArtThumb:false}, 'normal').includes('class="art'), 'The icon never goes blank without a visualizer');
  const motion = layout => Schema.SECTIONS.flatMap(s => s.rows).find(r => r.k === 'pillEq' && r.when({layoutMode:layout})).opts.map(o => o[0]);
  assert(motion('pillicon').includes('visualizer') && !motion('pill').includes('visualizer'));
  const d = derive(DEFAULTS, 'normal');
  for (const mode of ['solid', 'gradient', 'cover', 'palette', 'rainbow']) {
    const stops = colorStops({...DEFAULTS, vizColorMode:mode}, d, 2);
    assert(stops.every(c => [c.r,c.g,c.b,c.a].every(Number.isFinite)));
  }
`, context);
vm.runInContext(`
  assert.deepEqual(Object.keys(audioInputConstraints('')), ['audio']);
  assert.equal(audioInputConstraints('').audio.echoCancellation, false);
  assert.equal(audioInputConstraints('').audio.deviceId, undefined);
  assert.equal(audioInputConstraints('monitor').audio.deviceId.exact, 'monitor');
  assert.equal(audioInputConstraints('monitor').audio.autoGainControl, false);
  const sample = bands(2);
  liveAudio.stream = {getTracks: () => []};
  liveAudio.context = {sampleRate: 48000, state: 'running'};
  liveAudio.analyser = {fftSize: 2048, getByteFrequencyData: data => data.fill(120)};
  liveAudio.left = {getFloatTimeDomainData: data => data.fill(.3)};
  liveAudio.right = {getFloatTimeDomainData: data => data.fill(-.2)};
  liveAudio.frequencies = new Uint8Array(1024);
  liveAudio.leftSamples = new Float32Array(2048);
  liveAudio.rightSamples = new Float32Array(2048);
  sampleLiveAudio();
  const levels = liveLevels(32);
  assert.equal(levels.length, 32);
  assert(levels.every(value => value > 0 && value <= 1));
  assert(liveAudio.bands.bass > 0);
  assert.equal(liveAudio.stereo.length, 32);
  liveAudio.bands = {bass: .7, mid: .4, high: .2, attack: true};
  assert.equal(bands(2).bass, .7);
  assert.equal(spectrum(0, 32, 2), levels[0]);
  liveAudio.stream = null;
  assert.equal(bands(2).bass, sample.bass);
`, context);
// Browser Canvas API test double rejects invalid geometry and color conversions.
let strokes = 0;
const gradient = () => ({addColorStop(p, c) {
  assert(Number.isFinite(p) && p >= 0 && p <= 1);
  assert(!/NaN|undefined|object Object/.test(String(c)), String(c));
}});
const target = {createLinearGradient:gradient, createRadialGradient:gradient, createConicGradient:gradient};
const canvas = new Proxy(target, {
  get(obj,key) {
    if (key in obj) return obj[key];
    if (key === 'createConicalGradient') return undefined;
    return (...args) => { strokes++; for (const value of args) if (typeof value === 'number') assert(Number.isFinite(value), String(key)); };
  },
  set(obj,key,value) { if (/Style$|shadowColor/.test(key) && !(value && typeof value.addColorStop === 'function')) assert(!/NaN|undefined|object Object/.test(String(value)), String(value)); obj[key]=value; return true; }
});
context.canvas = canvas;
vm.runInContext(`
  const element = {clientWidth:160, clientHeight:64, width:0, height:0, dataset:{}, getContext:() => canvas};
  for (let type = 0; type < VIZ.length; type++) {
    const state = {...DEFAULTS, visualizerType:type, vizColorMode:'palette'};
    const entry = {el:element, key:'wave-'+type, getS:()=>state, getStatus:()=> 'normal'};
    for (let frame = 0; frame < 30; frame++) drawWave(entry, frame / 30);
  }
  for (const style of ORBITS) {
    const state = {...DEFAULTS, orbitStyle:style.toLowerCase(), vizColorMode:'palette'};
    const entry = {el:element, key:'orbit-'+style, getS:()=>state, getStatus:()=> 'normal'};
    for (let frame = 0; frame < 30; frame++) drawOrbit(entry, frame / 30);
  }
`, context);
assert(strokes > 0);
console.log('PASS: generated modules, presets, layout sizing, settings conversion, all waveform and orbit drawing paths');
vm.runInContext(source.slice(source.indexOf('function stagePlacement('), source.indexOf('function fitStage()')), context);
vm.runInContext(`
  for (const [sw, sh] of [[600,420], [340,320], [900,520]]) {
    for (const [w, h] of [[360,104], [250,332], [660,44]]) {
      for (const zoom of [1, 2]) {
        const above = h === 44 ? 116 : 0;
        const p = stagePlacement(sw, sh, w, h, 68, 60, zoom, above);
        assert(p.left >= 19.99);
        assert(p.top - above * p.scale >= 67.99);
        assert(p.top + h * p.scale <= sh - 59.99);
        assert(Math.abs(p.left * 2 + w * p.scale - sw) < 1e-6);
      }
    }
  }
`, context);
const catalog = vm.runInContext('StudioCatalog.wallpapers', context);
for (const wallpaper of catalog) {
  assert(fs.existsSync(path.join(root, 'assets/studio/wallpapers', wallpaper.file)));
}
console.log('PASS: stage centering, toolbar/pop-up clearance, zoom bounds, wallpaper assets');
// Settings rows must accept the shared schema's arrays, dynamic options, and
// canonical getters. DOM styling and pixel output require browser visual testing.
const element = () => ({innerHTML:'',dataset:{},style:{setProperty(){}},classList:{toggle(){}},querySelector:()=>element(),querySelectorAll:()=>[],setAttribute(){},addEventListener(){}});
context.document = {createElement:element, activeElement:null};
context.$ = (selector, parent) => parent.querySelector(selector);
context.$$ = (selector, parent) => parent.querySelectorAll(selector);
context.renderProjectInfo = context.renderPresetPicker = context.renderUserPresets = context.renderAnchor = () => () => {};
context.diag = () => '';
context.platformNote = () => '';
vm.runInContext('let S = structuredClone(DEFAULTS); const SCREENS = [];', context);
vm.runInContext(source.slice(source.indexOf('function buildRow('), source.indexOf('function renderSettings()')), context);
vm.runInContext(`
  for (const section of Schema.SECTIONS) for (const row of section.rows.filter(row => !row.nativeOnly)) {
    const built = buildRow(row);
    built.sync(DEFAULTS);
    assert(!/undefined|NaN/.test(built.el.innerHTML), row.k || row.id);
    if (row.type === 'tiles' && row.opts.some(o => o.pv === 'material')) {
      for (const option of row.opts) {
        assert(built.el.innerHTML.includes('data-material="' + option.v + '"'));
        MaterialPreview.draw(canvas, 110, 50, option.v);
      }
      assert(!built.el.innerHTML.includes('>material<'));
    }
  }
`, context);
console.log('PASS: every shared settings row builds and synchronizes');

vm.runInContext(`
  const daily = Schema.dailyLook('2026-09-16');
  assert.equal(JSON.stringify(daily), JSON.stringify(Schema.dailyLook('2026-09-16')));
  assert.notEqual(JSON.stringify(daily.s), JSON.stringify(Schema.dailyLook('2026-09-17').s));
  const scheduled = Schema.dailyUpdate(LOOK_DEFAULTS, {...LOOK_DEFAULTS, autoDailyLook:true, inputSource:'my-monitor', favoritePresets:'["glass"]'}, '2026-09-16');
  assert.equal(scheduled.inputSource, 'my-monitor');
  assert.equal(scheduled.favoritePresets, '["glass"]');
  assert.equal(Schema.dailyUpdate(LOOK_DEFAULTS, {...scheduled, customColor:'#123456'}, '2026-09-16'), null);
  assert.equal(ProjectInfo.count('{"value":"1.2k"}'), '1.2k');
  assert.equal(ProjectInfo.count('{"value":"0"}'), '0');
  assert.equal(ProjectInfo.count('{"value":"not found","isError":true}'), '');
  assert.equal(ProjectInfo.count('<html>offline</html>'), '');
`, context);
console.log('PASS: daily determinism, automatic appearance preservation, optional project statistics');

const readme = fs.readFileSync(path.resolve(root, '../../README.md'), 'utf8');
const badgeUrl = new URL(readme.match(/src="([^"\n]+)" alt="KDE Store Downloads"/)[1]);
const studioBadge = new URL(vm.runInContext("ProjectInfo.statistics.find(s => s.id === 'kde').url", context));
assert.equal(studioBadge.searchParams.get('url'), badgeUrl.searchParams.get('url'));
assert.equal(studioBadge.searchParams.get('query'), badgeUrl.searchParams.get('query'));
vm.runInContext(`
  for (const mode of ['solid', 'gradient', 'cover', 'palette', 'rainbow']) {
    const state = {...DEFAULTS, vizColorMode:mode, controlsColorSource:'visualizer', progressColorSource:'visualizer'};
    const d = derive(state, 'normal');
    assert(d.pgStops.length > 0);
    assert.equal(d.control, d.pgStops[0]);
    for (const style of [4, 5, 7]) {
      const el = {clientWidth:160, clientHeight:18, width:0, height:0, dataset:{}, getContext:()=>canvas};
      drawSeek({el, key:'linked-'+mode+'-'+style, pbs:style, getS:()=>state, getStatus:()=> 'normal'}, 2);
    }
  }
`, context);
// The release check calls syncSettings() as soon as cached data exists, so it
// must not run before the settings are on the page.
const startup = source.split('\n').map(line => line.trim());
assert(startup.lastIndexOf('loadProjectRelease();') > startup.lastIndexOf('renderHero();'), 'release check runs after the first render');
assert.equal(startup.filter(line => line === 'loadProjectRelease();').length, 1);

vm.runInContext(`
  for (const [hide, status, hidden] of [[false, 'paused', false], [true, 'paused', true], [true, 'demo', false]])
    assert.equal(widgetHTML({...DEFAULTS, hideWhenPaused:hide}, status).includes('Hidden while paused'), hidden, 'hide when paused: ' + status);
`, context);

// Every scene paints from the shared SceneDraw module, playing, paused and idle.
vm.runInContext(`
  const scenic = new Proxy(canvas, {get: (target, key) => key === 'measureText' ? text => ({width: text.length * 60}) : target[key]});
  globalThis.document = {...globalThis.document, createElement: () => ({getContext: () => scenic})};
  globalThis.getComputedStyle ??= () => ({fontFamily: 'sans-serif'});
  for (const mode of Layouts.SCENES) {
    const state = {...DEFAULTS, layoutMode:mode, showAlbum:true, showSource:true, alwaysVisible:true};
    for (const status of ['demo', 'paused', 'idle', 'nometa', 'long']) {
      const markup = widgetHTML(state, status);
      assert(markup.includes('data-c="scene"'), mode);
      assert(status === 'idle' || markup.includes('class="dock'), mode + ' keeps its controls');
      const el = {clientWidth:400, clientHeight:252, width:0, height:0, dataset:{title:'A Little Further', artist:'Northbound', extra:'', source:'Player'}, parentNode:{querySelector:()=>null}, getContext:()=>scenic};
      for (const at of [2, 2.05, 2.4]) drawScene({el, key:'scene-'+mode+status, getS:()=>state, getStatus:()=>status}, at);
    }
  }
`, context);
console.log('PASS: scene layouts draw in every playback state');
console.log('PASS: README download source parity and linked colours for every progress canvas');
