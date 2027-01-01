const PORTS = [
  { id: 'C1', kind: 'C', max: 100, baseW: 66.0, v: 20, proto: 'PD 3.1', protoKey: 'pd31', device: 'MacBook Pro', tint: '#ff9a4d', on: true },
  { id: 'C2', kind: 'C', max: 65, baseW: 23.4, v: 9, proto: 'Mi Turbo', protoKey: 'mi', device: 'Xiaomi 15', tint: '#5ad7e8', on: true },
  { id: 'C3', kind: 'C', max: 30, baseW: 8.6, v: 5, proto: 'PD 3.0', protoKey: 'pd30', device: 'AirPods / Watch', tint: '#4bd0a0', on: true },
  { id: 'A1', kind: 'A', max: 22.5, baseW: 7.4, v: 5, proto: 'QC 3.0', protoKey: 'qc', device: 'Pin dự phòng', tint: '#5ad7e8', on: true },
];

const MAX_TOTAL = 120;
const RING_CIRCUMFERENCE = 2 * Math.PI * 52;

const MODES = {
  auto: { scale: 1 },
  perf: { scale: 1.06 },
  night: { scale: 0.35 },
};

const state = { mode: 'auto', openId: null, boost: true };

const icons = {
  usbC: '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="2.5" y="8" width="19" height="8" rx="4"/><path d="M7 12h10" stroke-linecap="round"/></svg>',
  usbA: '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="3" y="7" width="18" height="10" rx="2"/><rect x="7.5" y="10" width="9" height="4" rx="1" fill="currentColor" stroke="none"/></svg>',
};

const refs = new Map();
const barRefs = new Map();
const allocRefs = new Map();

const portsEl = document.getElementById('ports');
const barsEl = document.getElementById('tftBars');
const sheetEl = document.getElementById('sheet');
const backdropEl = document.getElementById('sheetBackdrop');
const viewOverview = document.getElementById('viewOverview');
const viewPerf = document.getElementById('viewPerf');
const allocListEl = document.getElementById('allocList');

const els = {
  loadPercent: document.getElementById('loadPercent'),
  totalWatts: document.getElementById('totalWatts'),
  powerBarFill: document.getElementById('powerBarFill'),
  ringFill: document.getElementById('ringFill'),
  effBadge: document.getElementById('effBadge'),
  tempValue: document.getElementById('tempValue'),
  perfTotal: document.getElementById('perfTotal'),
  perfEff: document.getElementById('perfEff'),
  perfTemp: document.getElementById('perfTemp'),
  perfCurrent: document.getElementById('perfCurrent'),
  boostSwitch: document.getElementById('boostSwitch'),
  boostState: document.getElementById('boostState'),
  allocNote: document.getElementById('allocNote'),
  chartLine: document.getElementById('chartLine'),
  chartArea: document.getElementById('chartArea'),
  chartDot: document.getElementById('chartDot'),
};

function buildPorts() {
  portsEl.innerHTML = '';
  PORTS.forEach((p) => {
    const card = document.createElement('article');
    card.className = 'port';
    card.style.setProperty('--tint', p.tint);
    card.innerHTML = `
      <div class="port-head">
        <span class="port-icon">${p.kind === 'C' ? icons.usbC : icons.usbA}</span>
        <button class="switch" type="button" role="switch" aria-checked="${p.on}" aria-label="Bật tắt cổng ${p.id}"></button>
      </div>
      <div class="port-name"><strong>${p.id}</strong><span>${p.max}W</span></div>
      <div class="port-watts"><span class="val">0.0</span><em>W</em></div>
      <div class="port-vi">—</div>
      <div class="port-foot">
        <span class="proto proto-${p.protoKey}">${p.proto}</span>
        <span class="device">${p.device}</span>
      </div>
    `;

    const sw = card.querySelector('.switch');
    sw.addEventListener('click', (e) => {
      e.stopPropagation();
      togglePort(p.id, !p.on);
    });
    card.addEventListener('click', () => openSheet(p.id));

    portsEl.appendChild(card);
    refs.set(p.id, {
      card,
      sw,
      val: card.querySelector('.val'),
      vi: card.querySelector('.port-vi'),
    });
  });
}

function buildBars() {
  barsEl.innerHTML = '';
  PORTS.forEach((p) => {
    const col = document.createElement('div');
    col.className = 'tft-col';
    col.innerHTML = `<span class="tft-bar"><i></i></span><span>${p.id}</span>`;
    barsEl.appendChild(col);
    barRefs.set(p.id, { fill: col.querySelector('i') });
  });
}

function buildAlloc() {
  allocListEl.innerHTML = '';
  PORTS.forEach((p) => {
    const row = document.createElement('div');
    row.className = 'alloc-row';
    row.innerHTML = `
      <span class="alloc-id">${p.id}</span>
      <span class="alloc-bar"><i></i></span>
      <span class="alloc-w"><span>0.0</span><em>W</em></span>
    `;
    allocListEl.appendChild(row);
    allocRefs.set(p.id, {
      row,
      fill: row.querySelector('.alloc-bar i'),
      val: row.querySelector('.alloc-w span'),
    });
  });
}

function computeTotal() {
  let scale = MODES[state.mode].scale;
  if (state.mode === 'perf' && !state.boost) scale = 1;

  let total = 0;
  let current = 0;
  PORTS.forEach((p) => {
    p.w = p.on ? Math.min(p.max, p.baseW * scale) : 0;
    p.a = p.w / p.v;
    total += p.w;
    current += p.a;
  });
  return { total, current };
}

function drawChart(pct) {
  const W = 300;
  const H = 90;
  const n = 28;
  const pts = [];
  for (let i = 0; i < n; i++) {
    const t = i / (n - 1);
    const wobble = Math.sin(i * 0.85) * 5 + Math.sin(i * 1.9) * 3;
    const val = Math.max(3, Math.min(100, pct * (0.84 + 0.16 * t) + wobble * (1 - t * 0.7)));
    pts.push([(i / (n - 1)) * (W - 8) + 4, H - 8 - (val / 100) * (H - 16)]);
  }

  let line = `M ${pts[0][0].toFixed(1)} ${pts[0][1].toFixed(1)}`;
  for (let i = 1; i < pts.length; i++) {
    const [x0, y0] = pts[i - 1];
    const [x1, y1] = pts[i];
    const cx = (x0 + x1) / 2;
    line += ` C ${cx.toFixed(1)} ${y0.toFixed(1)}, ${cx.toFixed(1)} ${y1.toFixed(1)}, ${x1.toFixed(1)} ${y1.toFixed(1)}`;
  }

  els.chartLine.setAttribute('d', line);
  els.chartArea.setAttribute('d', `${line} L ${W - 4} ${H} L 4 ${H} Z`);

  const last = pts[pts.length - 1];
  els.chartDot.setAttribute('cx', last[0].toFixed(1));
  els.chartDot.setAttribute('cy', last[1].toFixed(1));
}

function render() {
  const { total, current } = computeTotal();
  const pct = Math.min(100, (total / MAX_TOTAL) * 100);
  const eff = Math.min(96, Math.round(78 + pct * 0.17));
  const temp = Math.round(24 + pct * 0.205);
  const active = PORTS.filter((p) => p.on).length;

  els.loadPercent.textContent = Math.round(pct) + '%';
  els.totalWatts.textContent = total.toFixed(1);
  els.powerBarFill.style.width = pct.toFixed(1) + '%';
  els.ringFill.style.strokeDashoffset = (RING_CIRCUMFERENCE * (1 - pct / 100)).toFixed(2);
  els.effBadge.textContent = eff + '% hiệu suất';

  els.tempValue.textContent = temp + '°C';
  els.perfTotal.textContent = total.toFixed(1);
  els.perfEff.textContent = eff + '% hiệu suất';
  els.perfTemp.textContent = temp + '°C';
  els.perfCurrent.textContent = current.toFixed(1) + 'A';
  els.boostSwitch.setAttribute('aria-checked', String(state.boost));
  els.boostState.textContent = state.boost ? 'Đang bật' : 'Đang tắt';
  els.allocNote.textContent = `${active} cổng hoạt động`;
  drawChart(pct);

  PORTS.forEach((p) => {
    const r = refs.get(p.id);
    r.card.classList.toggle('on', p.on);
    r.card.classList.toggle('off', !p.on);
    r.sw.setAttribute('aria-checked', String(p.on));
    r.val.textContent = p.w.toFixed(1);
    r.vi.textContent = p.on ? `${p.v}V / ${p.a.toFixed(2)}A` : 'Không tải';

    const fill = barRefs.get(p.id).fill;
    fill.style.height = (p.on ? Math.max(6, (p.w / p.max) * 100) : 4) + '%';
    fill.style.background = p.on ? p.tint : '#1b2b34';

    const a = allocRefs.get(p.id);
    a.row.classList.toggle('off', !p.on);
    a.fill.style.width = (p.on ? Math.max(4, (p.w / p.max) * 100) : 0) + '%';
    a.fill.style.background = p.tint;
    a.val.textContent = p.w.toFixed(1);
  });
}

function togglePort(id, on) {
  const p = PORTS.find((port) => port.id === id);
  if (!p) return;
  p.on = on;
  render();
  if (state.openId === id && !sheetEl.hidden) openSheet(id);
}

function openSheet(id) {
  const p = PORTS.find((port) => port.id === id);
  if (!p) return;
  state.openId = id;

  sheetEl.innerHTML = `
    <div class="sheet-head">
      <div>
        <div class="eyebrow">CỔNG ${p.id} • TỐI ĐA ${p.max}W</div>
        <div class="sheet-title">${p.id} — ${p.device}</div>
      </div>
      <button class="sheet-close" type="button" aria-label="Đóng">✕</button>
    </div>
    <div class="sheet-watts"><span>${p.w.toFixed(1)}</span><em>W</em></div>
    <dl class="sheet-rows">
      <div><dt>Điện áp / dòng</dt><dd>${p.on ? `${p.v}V / ${p.a.toFixed(2)}A` : 'Chưa cấp nguồn'}</dd></div>
      <div><dt>Giao thức</dt><dd>${p.proto}</dd></div>
      <div><dt>Công suất tối đa</dt><dd>${p.max}W</dd></div>
      <div><dt>Thiết bị</dt><dd>${p.device}</dd></div>
    </dl>
    <button class="sheet-toggle" type="button">${p.on ? 'Tắt cổng này' : 'Bật cổng này'}</button>
  `;

  sheetEl.hidden = false;
  backdropEl.hidden = false;
  sheetEl.querySelector('.sheet-close').addEventListener('click', closeSheet);
  sheetEl.querySelector('.sheet-toggle').addEventListener('click', () => {
    togglePort(p.id, !p.on);
    openSheet(p.id);
  });
}

function closeSheet() {
  state.openId = null;
  sheetEl.hidden = true;
  backdropEl.hidden = true;
}

function setMode(mode) {
  state.mode = mode;
  const isPerf = mode === 'perf';
  viewPerf.hidden = !isPerf;
  viewOverview.hidden = isPerf;
  document.querySelectorAll('.mode').forEach((b) => b.classList.toggle('active', b.dataset.mode === mode));
  render();
}

document.getElementById('modes').addEventListener('click', (e) => {
  const btn = e.target.closest('.mode');
  if (!btn) return;
  setMode(btn.dataset.mode);
});

els.boostSwitch.addEventListener('click', (e) => {
  e.preventDefault();
  state.boost = !state.boost;
  render();
});

backdropEl.addEventListener('click', closeSheet);
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') closeSheet();
});

buildPorts();
buildBars();
buildAlloc();
render();
