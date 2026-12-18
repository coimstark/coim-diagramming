import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '../..');
const bundlePath = path.join(
  __dirname,
  'node_modules/bpmn-js/dist/bpmn-modeler.development.js',
);

let outDir = null;
for (let i = 2; i < process.argv.length; i++) {
  if (process.argv[i] === '--out-dir' && process.argv[i + 1]) {
    outDir = path.resolve(process.argv[++i]);
  }
}

const fixturesDir = path.join(__dirname, 'fixtures/rendering');
const fixtureSpecs = [
  ...fs
      .readdirSync(fixturesDir)
      .filter((f) => f.endsWith('.bpmn'))
      .sort()
      .map((f) => ({
        name: path.basename(f, '.bpmn'),
        filePath: path.join(fixturesDir, f),
      })),
  {
    name: '06_upstream_complex',
    filePath: path.join(repoRoot, '.upstream/bpmn-js/test/fixtures/bpmn/complex.bpmn'),
  },
];

const fixturesPayload = fixtureSpecs.map((spec) => ({
  name: spec.name,
  xml: fs.readFileSync(spec.filePath, 'utf8'),
}));

function findChromeBinary() {
  const candidates = [
    process.env.CHROME_BIN,
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    '/Applications/Chromium.app/Contents/MacOS/Chromium',
  ].filter(Boolean);

  for (const candidate of candidates) {
    if (fs.existsSync(candidate)) {
      return candidate;
    }
  }

  for (const name of ['google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser']) {
    const res = spawnSync('which', [name], { encoding: 'utf8' });
    if (res.status === 0 && res.stdout.trim()) {
      return res.stdout.trim();
    }
  }

  throw new Error(
    'No Chrome/Chromium binary found for bpmn-js@18.33.1 rendering oracle (set CHROME_BIN).',
  );
}

const WANT_RASTER = outDir !== null;

const BROWSER_HARNESS = String.raw`
(async () => {
  const WANT_RASTER = ${JSON.stringify(WANT_RASTER)};

  function parseTransformTranslate(attr) {
    if (!attr) return { x: 0, y: 0 };
    const m = /translate\(\s*([-+0-9.eE]+)[,\s]+([-+0-9.eE]+)\s*\)/.exec(attr);
    if (m) return { x: parseFloat(m[1]), y: parseFloat(m[2]) };
    const mat = /matrix\(\s*1[,\s]+0[,\s]+0[,\s]+1[,\s]+([-+0-9.eE]+)[,\s]+([-+0-9.eE]+)\s*\)/.exec(attr);
    if (mat) return { x: parseFloat(mat[1]), y: parseFloat(mat[2]) };
    return { x: 0, y: 0 };
  }

  async function rasterizeSvg(svgText) {
    const parser = new DOMParser();
    const doc = parser.parseFromString(svgText, 'image/svg+xml');
    const svgEl = doc.documentElement;
    const vb = (svgEl.getAttribute('viewBox') || '0 0 800 600').trim().split(/[\s,]+/).map(Number);
    const w = Math.max(100, Math.ceil((vb[2] || 800) * 1.5));
    const h = Math.max(100, Math.ceil((vb[3] || 600) * 1.5));
    svgEl.setAttribute('width', String(w));
    svgEl.setAttribute('height', String(h));
    if (!svgEl.style.background) {
      svgEl.style.background = '#f8fafc';
    }
    const serialized = new XMLSerializer().serializeToString(svgEl);
    const url = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(serialized);

    return await new Promise((resolve, reject) => {
      const img = new Image();
      img.onload = () => {
        const canvas = document.createElement('canvas');
        canvas.width = w;
        canvas.height = h;
        const ctx = canvas.getContext('2d');
        ctx.fillStyle = '#f8fafc';
        ctx.fillRect(0, 0, w, h);
        ctx.drawImage(img, 0, 0, w, h);
        resolve(canvas.toDataURL('image/png'));
      };
      img.onerror = (e) => reject(new Error('SVG rasterization failed'));
      img.src = url;
    });
  }

  async function inspectFixture(fixture) {
    const container = document.createElement('div');
    container.style.width = '1280px';
    container.style.height = '800px';
    document.body.appendChild(container);
    const m = new window.BpmnJS({ container });
    try {
      await m.importXML(fixture.xml);
      const { svg } = await m.saveSVG();
      const elementRegistry = m.get('elementRegistry');
      const canvas = m.get('canvas');
      const root = canvas.getRootElement();

      // Mount exported SVG briefly to read accurate getBBox() values per visual element
      const host = document.createElement('div');
      host.style.position = 'absolute';
      host.style.left = '-99999px';
      host.innerHTML = svg;
      document.body.appendChild(host);
      const svgEl = host.querySelector('svg');
      const viewBox = (svgEl.getAttribute('viewBox') || '').trim().split(/[\s,]+/).map(Number);

      const elements = {};
      for (const el of elementRegistry.getAll()) {
        if (!el || el === root || el.hidden) continue;
        if (el.type === 'label') {
          const bo = el.businessObject;
          const targetText = bo && (bo.name || bo.text || (bo.categoryValueRef && bo.categoryValueRef.value) || '');
          if (!String(targetText).trim()) continue;
        }
        const domGroup = svgEl.querySelector('[data-element-id="' + CSS.escape(el.id) + '"]');
        if (!domGroup) continue;
        const visual = domGroup.querySelector('.djs-visual') || domGroup;
        const paths = visual.querySelectorAll('path').length;
        const rects = visual.querySelectorAll('rect').length;
        const circles = visual.querySelectorAll('circle').length;
        const polygons = visual.querySelectorAll('polygon').length;
        const polylines = visual.querySelectorAll('polyline').length;
        const texts = visual.querySelectorAll('text').length;

        const isConn = Array.isArray(el.waypoints);
        const tr = parseTransformTranslate(domGroup.getAttribute('transform'));
        let bbox = null;
        try {
          const rawBox = visual.getBBox();
          bbox = {
            x: Number((rawBox.x + tr.x).toFixed(2)),
            y: Number((rawBox.y + tr.y).toFixed(2)),
            width: Number(rawBox.width.toFixed(2)),
            height: Number(rawBox.height.toFixed(2)),
          };
        } catch {
          bbox = null;
        }

        let modelBounds;
        if (isConn && el.waypoints.length > 0) {
          let minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;
          for (const wp of el.waypoints) {
            minX = Math.min(minX, wp.x);
            minY = Math.min(minY, wp.y);
            maxX = Math.max(maxX, wp.x);
            maxY = Math.max(maxY, wp.y);
          }
          modelBounds = {
            x: Number(minX.toFixed(2)),
            y: Number(minY.toFixed(2)),
            width: Number((maxX - minX).toFixed(2)),
            height: Number((maxY - minY).toFixed(2)),
          };
        } else {
          modelBounds = {
            x: Number((el.x || 0).toFixed(2)),
            y: Number((el.y || 0).toFixed(2)),
            width: Number((el.width || 0).toFixed(2)),
            height: Number((el.height || 0).toFixed(2)),
          };
        }

        const textStr = Array.from(visual.querySelectorAll('text'))
          .map((t) => t.textContent || '')
          .join(' ')
          .replace(/\s+/g, ' ')
          .trim();

        elements[el.id] = {
          id: el.id,
          type: el.type,
          isConnection: isConn,
          isLabel: el.type === 'label',
          modelBounds,
          visualBBox: bbox,
          text: textStr,
          primitives: { paths, rects, circles, polygons, polylines, texts },
          waypoints: isConn ? el.waypoints.map((w) => ({ x: Number(w.x.toFixed(2)), y: Number(w.y.toFixed(2)) })) : undefined,
        };
      }
      host.remove();

      const pngDataUrl = WANT_RASTER ? await rasterizeSvg(svg) : undefined;
      return {
        name: fixture.name,
        viewBox,
        elementCount: Object.keys(elements).length,
        elements,
        svg: WANT_RASTER ? svg : undefined,
        pngDataUrl,
      };
    } finally {
      m.destroy();
      container.remove();
    }
  }

  try {
    const resp = await fetch('/fixtures');
    const fixtures = await resp.json();
    const out = {};
    for (const fx of fixtures) {
      out[fx.name] = await inspectFixture(fx);
    }
    await fetch('/result', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(out),
    });
  } catch (err) {
    await fetch('/error', {
      method: 'POST',
      headers: { 'content-type': 'text/plain' },
      body: String(err && err.stack ? err.stack : err),
    });
  }
})();
`;

const chromeBin = findChromeBinary();
const bundleBytes = fs.readFileSync(bundlePath);
const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'bpmn-js-render-oracle-'));

let chromeProc = null;
let settled = false;
let resultJson = null;
let errorText = null;

function handleFinished() {
  if (errorText) {
    console.error(errorText);
    process.exit(1);
  }
  const parsed = JSON.parse(resultJson);
  if (outDir) {
    fs.mkdirSync(outDir, { recursive: true });
    for (const [name, data] of Object.entries(parsed)) {
      if (data.svg) {
        fs.writeFileSync(path.join(outDir, `${name}_upstream.svg`), data.svg);
        delete data.svg;
      }
      if (data.pngDataUrl) {
        const b64 = data.pngDataUrl.replace(/^data:image\/png;base64,/, '');
        fs.writeFileSync(
          path.join(outDir, `${name}_upstream.png`),
          Buffer.from(b64, 'base64'),
        );
        delete data.pngDataUrl;
      }
    }
  }
  process.stdout.write(JSON.stringify(parsed), () => process.exit(0));
}

function shutdown(code) {
  if (chromeProc && chromeProc.exitCode === null && chromeProc.signalCode === null) {
    try {
      chromeProc.kill('SIGTERM');
    } catch {}
  } else {
    try {
      fs.rmSync(tmpDir, { recursive: true, force: true });
    } catch {}
    if (errorText || code !== 0) {
      if (errorText) console.error(errorText);
      process.exit(code || 1);
    } else if (resultJson !== null) {
      handleFinished();
      return;
    }
    process.exit(code);
  }
}

const server = http.createServer((req, res) => {
  if (req.url === '/bpmn-modeler.development.js') {
    res.writeHead(200, { 'content-type': 'application/javascript; charset=utf-8' });
    res.end(bundleBytes);
    return;
  }
  if (req.url === '/fixtures') {
    res.writeHead(200, { 'content-type': 'application/json; charset=utf-8' });
    res.end(JSON.stringify(fixturesPayload));
    return;
  }
  if (req.url === '/result' && req.method === 'POST') {
    const chunks = [];
    req.on('data', (c) => chunks.push(c));
    req.on('end', () => {
      resultJson = Buffer.concat(chunks).toString('utf8');
      res.writeHead(200);
      res.end('ok');
      settled = true;
      server.close();
      shutdown(0);
    });
    return;
  }
  if (req.url === '/error' && req.method === 'POST') {
    const chunks = [];
    req.on('data', (c) => chunks.push(c));
    req.on('end', () => {
      errorText = Buffer.concat(chunks).toString('utf8');
      res.writeHead(200);
      res.end('ok');
      settled = true;
      server.close();
      shutdown(1);
    });
    return;
  }
  res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
  res.end(`<!doctype html>
<html>
<head><meta charset="utf-8"><title>bpmn-js 18.33.1 rendering oracle</title></head>
<body>
<script src="/bpmn-modeler.development.js"></script>
<script>${BROWSER_HARNESS}</script>
</body>
</html>`);
});

await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
const port = server.address().port;

chromeProc = spawn(
  chromeBin,
  [
    '--headless=new',
    '--disable-gpu',
    '--no-first-run',
    '--no-default-browser-check',
    '--no-sandbox',
    '--disable-dev-shm-usage',
    `--user-data-dir=${tmpDir}`,
    `http://127.0.0.1:${port}/`,
  ],
  { stdio: ['ignore', 'ignore', 'pipe'] },
);

const chromeStderr = [];
chromeProc.stderr.on('data', (c) => chromeStderr.push(c.toString('utf8')));

const timeout = setTimeout(() => {
  if (!settled) {
    errorText =
      'Timed out after 45s waiting for Chrome rendering oracle.\n' + chromeStderr.join('');
    settled = true;
    server.close();
    shutdown(1);
  }
}, 45000);

chromeProc.on('exit', (code, signal) => {
  clearTimeout(timeout);
  try {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  } catch {}
  if (!settled) {
    settled = true;
    server.close();
    console.error(
      `Chrome exited prematurely (code=${code}, signal=${signal}):\n${chromeStderr.join('')}`,
    );
    process.exit(1);
  }
  if (errorText) {
    console.error(errorText);
    process.exit(1);
  }
  if (resultJson !== null) {
    handleFinished();
    return;
  }
  process.exit(1);
});
