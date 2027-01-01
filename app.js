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

const state = { mode: 'auto', openId: null };

const icons = {
  usbC: '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="2.5" y="8" width="19" height="8" rx="4"/><path d="M7 12h10" stroke-linecap="round"/></svg>',
  usbA: '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="3" y="7" width="18" height="10" rx="2"/><rect x="7.5" y="10" width="9" height="4" rx="1" fill="currentColor" stroke="none"/></svg>',
};

const refs = new Map();
const barRefs = new Map();

const portsEl = document.getElementById('ports');
const barsEl = document.getElementById('tftBars');
const sheetEl = document.getElementById('sheet');
const backdropEl = document.getElementById('sheetBackdrop');

const els = {
  loadPercent: document.getElementById('loadPercent'),
  totalWatts: document.getElementById('totalWatts'),
  powerBarFill: document.getElementById('powerBarFill'),
  ringFill: document.getElementById('ringFill'),
  effBadge: document.getElementById('effBadge'),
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

function computeTotal() {
  const scale = MODES[state.mode].scale;
  let total = 0;
  PORTS.forEach((p) => {
    p.w = p.on ? Math.min(p.max, p.baseW * scale) : 0;
    p.a = p.w / p.v;
    total += p.w;
  });
  return total;
}

function render() {
  const total = computeTotal();
  const pct = Math.min(100, (total / MAX_TOTAL) * 100);

  els.loadPercent.textContent = Math.round(pct) + '%';
  els.totalWatts.textContent = total.toFixed(1);
  els.powerBarFill.style.width = pct.toFixed(1) + '%';
  els.ringFill.style.strokeDashoffset = (RING_CIRCUMFERENCE * (1 - pct / 100)).toFixed(2);
  els.effBadge.textContent = Math.min(96, Math.round(78 + pct * 0.17)) + '% hiệu suất';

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

document.getElementById('modes').addEventListener('click', (e) => {
  const btn = e.target.closest('.mode');
  if (!btn) return;
  state.mode = btn.dataset.mode;
  document.querySelectorAll('.mode').forEach((b) => b.classList.toggle('active', b === btn));
  render();
});

backdropEl.addEventListener('click', closeSheet);
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') closeSheet();
});

buildPorts();
buildBars();
render();
