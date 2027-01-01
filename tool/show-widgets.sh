#!/usr/bin/env bash
# Render every widget (iOS + Android, all states, light + dark) and open a filterable
# HTML dashboard (platform / widget / state filters + light-dark toggle).
# Usage: tool/show-widgets.sh
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="$(pwd)/build/widget-snapshots-all"
rm -rf "$OUT"; mkdir -p "$OUT"
rendered=0

if xcrun simctl list devices booted 2>/dev/null | grep -q Booted; then
  echo "== iOS =="; tool/render-widgets.sh; rendered=1
else
  echo "== iOS skipped (no booted simulator) =="
fi
if adb devices 2>/dev/null | grep -q "	device$"; then
  echo "== Android =="; tool/render-widgets-android.sh; rendered=1
else
  echo "== Android skipped (no running emulator/device) =="
fi
[ "$rendered" = 1 ] || { echo "nothing rendered"; exit 1; }

# One record per PNG, metadata parsed from the filename.
{
  echo "window.RENDERS = ["
  for f in build/widget-snapshots/*.png; do
    [ -e "$f" ] || continue
    IFS='-' read -r w size st t <<< "$(basename "$f" .png)"
    echo "  {p:'ios',w:'$w',st:'$st',size:'$size',t:'$t',f:'../widget-snapshots/$(basename "$f")'},"
  done
  for f in build/widget-snapshots-android/*.png; do
    [ -e "$f" ] || continue
    IFS='-' read -r w st size t <<< "$(basename "$f" .png)"
    echo "  {p:'android',w:'$w',st:'$st',size:'$size',t:'$t',f:'../widget-snapshots-android/$(basename "$f")'},"
  done
  echo "];"
} > "$OUT/data.js"

cat > "$OUT/index.html" <<'HTML'
<!doctype html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Widget renders</title>
<style>
  :root { color-scheme: light dark; }
  * { box-sizing: border-box; }
  body { margin: 0; font: 14px -apple-system, system-ui, sans-serif; transition: background .15s, color .15s; }
  body.light { background: #fff; color: #1c1b1f; }
  body.dark  { background: #111214; color: #e9e9ee; }
  header { position: sticky; top: 0; backdrop-filter: blur(8px);
    padding: 12px 16px; display: flex; flex-wrap: wrap; gap: 18px; align-items: center;
    border-bottom: 1px solid #8884; }
  body.light header { background: #ffffffcc; }
  body.dark  header { background: #111214cc; }
  .group { display: flex; gap: 6px; align-items: center; }
  .group > b { opacity: .5; font-weight: 600; margin-right: 2px; font-size: 12px; text-transform: uppercase; letter-spacing: .04em; }
  button { font: inherit; padding: 4px 11px; border-radius: 999px; cursor: pointer;
    border: 1px solid #8886; background: transparent; color: inherit; }
  button.on { background: #3b82f6; border-color: #3b82f6; color: #fff; }
  main { padding: 20px; display: flex; flex-wrap: wrap; gap: 20px; align-items: flex-start; }
  figure { margin: 0; display: flex; flex-direction: column; gap: 6px; align-items: center; }
  figure img { display: block; filter: drop-shadow(0 2px 7px #00000026); cursor: zoom-in; }
  figcaption { font-size: 11px; opacity: .6; }
  #count { opacity: .5; font-size: 12px; }
  #lb { position: fixed; inset: 0; z-index: 50; display: none; align-items: center; justify-content: center;
    background: #000a; cursor: zoom-out; }
  #lb.on { display: flex; }
  #lb img { max-width: 92vw; max-height: 92vh; filter: drop-shadow(0 8px 30px #0008); }
</style>
</head>
<body class="light">
<header>
  <div class="group"><b>theme</b><span id="theme"></span></div>
  <div class="group"><b>platform</b><span id="platform"></span></div>
  <div class="group"><b>widget</b><span id="widget"></span></div>
  <div class="group"><b>state</b><span id="state"></span></div>
  <div class="group"><b>zoom</b><span id="zoom"></span></div>
  <span id="count"></span>
</header>
<main id="grid"></main>
<div id="lb"><img alt=""></div>
<script src="data.js"></script>
<script>
const R = window.RENDERS || [];
const sel = { t: 'light', p: 'all', w: 'all', st: 'all' };
let zoom = 0.4;
const lb = document.getElementById('lb');
const lbImg = lb.querySelector('img');
lb.onclick = () => lb.classList.remove('on');
const sizeImg = img => { if (img.naturalWidth) img.style.width = Math.round(img.naturalWidth * zoom) + 'px'; };
const labels = { st: { standard:'Standard', expired:'Expired', nodepartures:'No departures', noconnection:'No connection', nodata:'Get started' } };

function chips(host, key, values, withAll) {
  const box = document.getElementById(host);
  const opts = withAll ? ['all', ...values] : values;
  box.innerHTML = '';
  opts.forEach(v => {
    const b = document.createElement('button');
    b.textContent = (labels[key] && labels[key][v]) || (v === 'all' ? 'All' : v[0].toUpperCase() + v.slice(1));
    b.onclick = () => { sel[key] = v; draw(); };
    b.dataset.k = key; b.dataset.v = v;
    box.append(b);
  });
}

function uniq(key) { return [...new Set(R.map(r => r[key]))].sort(); }

function draw() {
  document.body.className = sel.t;
  document.querySelectorAll('header button').forEach(b => b.classList.toggle('on', sel[b.dataset.k] === b.dataset.v));
  const grid = document.getElementById('grid');
  grid.innerHTML = '';
  const shown = R.filter(r => r.t === sel.t
    && (sel.p === 'all' || r.p === sel.p)
    && (sel.w === 'all' || r.w === sel.w)
    && (sel.st === 'all' || r.st === sel.st))
    .sort((a, b) => (a.p+a.w+a.st+a.size).localeCompare(b.p+b.w+b.st+b.size));
  shown.forEach(r => {
    const fig = document.createElement('figure');
    const img = document.createElement('img'); img.loading = 'lazy';
    img.onload = () => sizeImg(img);
    img.onclick = () => { lbImg.src = r.f; lb.classList.add('on'); };
    img.src = r.f;
    const cap = document.createElement('figcaption');
    cap.textContent = `${r.p} · ${r.w} · ${(labels.st[r.st]||r.st)} · ${r.size}`;
    fig.append(img, cap); grid.append(fig);
  });
  document.getElementById('count').textContent = shown.length + ' shown';
}

chips('theme', 't', ['light', 'dark'], false);
chips('platform', 'p', uniq('p'), true);
chips('widget', 'w', uniq('w'), true);
chips('state', 'st', uniq('st'), true);

const zbox = document.getElementById('zoom');
[['S', 0.4], ['M', 0.6], ['L', 0.9]].forEach(([lab, v]) => {
  const b = document.createElement('button'); b.textContent = lab;
  b.classList.toggle('on', v === zoom);
  b.onclick = () => { zoom = v; zbox.querySelectorAll('button').forEach(x => x.classList.toggle('on', x === b)); document.querySelectorAll('#grid img').forEach(sizeImg); };
  zbox.append(b);
});
draw();
</script>
</body>
</html>
HTML

echo "Dashboard: $OUT/index.html"
open "$OUT/index.html"
