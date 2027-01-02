const CHARGER = {
  C1: {
    max: 100,
    nightA: 1.0,
    profiles: [
      { proto: 'PD 3.1', protoKey: 'pd31', v: 20, a: 5 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 15, a: 3 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 9, a: 3 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 3 },
    ],
  },
  C2: {
    max: 65,
    nightA: 0.5,
    profiles: [
      { proto: 'Mi Turbo', protoKey: 'mi', v: 20, a: 3.25 },
      { proto: 'Mi Turbo', protoKey: 'mi', v: 9, a: 3 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 9, a: 3 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 3 },
    ],
  },
  C3: {
    max: 30,
    nightA: 0.5,
    profiles: [
      { proto: 'PD 3.0', protoKey: 'pd30', v: 15, a: 2 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 9, a: 2 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 2 },
    ],
  },
  A1: {
    max: 22.5,
    nightA: 0.5,
    profiles: [
      { proto: 'QC 3.0', protoKey: 'qc', v: 9, a: 2 },
      { proto: 'QC 3.0', protoKey: 'qc', v: 5, a: 2.4 },
    ],
  },
};

// One shared device catalog: every device can be plugged into any port and
// each lists the profiles it supports, best first. Which protocol ends up on
// screen depends on what the port and the device can agree on.
const DEVICE_CATALOG = [
  {
    name: 'MacBook Pro',
    profiles: [
      { proto: 'PD 3.1', protoKey: 'pd31', v: 20, a: 3.30 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 15, a: 3.00 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 9, a: 3.00 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 3.00 },
    ],
  },
  {
    name: 'iPad Pro',
    profiles: [
      { proto: 'PD 3.1', protoKey: 'pd31', v: 15, a: 2.33 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 9, a: 3.00 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 3.00 },
    ],
  },
  {
    name: 'Xiaomi 15',
    profiles: [
      { proto: 'Mi Turbo', protoKey: 'mi', v: 9, a: 2.60 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 9, a: 3.00 },
      { proto: 'QC 3.0', protoKey: 'qc', v: 9, a: 2.00 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 3.00 },
    ],
  },
  {
    name: 'Samsung S25',
    profiles: [
      { proto: 'PD 3.0', protoKey: 'pd30', v: 9, a: 2.78 },
      { proto: 'QC 3.0', protoKey: 'qc', v: 9, a: 2.00 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 3.00 },
    ],
  },
  {
    name: 'iPhone 16 Pro',
    profiles: [
      { proto: 'PD 3.0', protoKey: 'pd30', v: 9, a: 3.00 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 3.00 },
    ],
  },
  {
    name: 'iPhone 16',
    profiles: [
      { proto: 'PD 3.0', protoKey: 'pd30', v: 9, a: 2.00 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 2.40 },
    ],
  },
  {
    name: 'Nintendo Switch',
    profiles: [
      { proto: 'PD 3.0', protoKey: 'pd30', v: 15, a: 1.60 },
      { proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 3.00 },
    ],
  },
  {
    name: 'AirPods / Watch',
    profiles: [{ proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 1.73 }],
  },
  {
    name: 'Quạt mini',
    profiles: [{ proto: 'PD 3.0', protoKey: 'pd30', v: 5, a: 1.20 }],
  },
  {
    name: 'Pin dự phòng',
    profiles: [{ proto: 'QC 3.0', protoKey: 'qc', v: 5, a: 1.48 }],
  },
  {
    name: 'Loa Bluetooth',
    profiles: [
      { proto: 'QC 3.0', protoKey: 'qc', v: 9, a: 1.50 },
      { proto: 'QC 3.0', protoKey: 'qc', v: 5, a: 2.00 },
    ],
  },
  {
    name: 'Tai nghe có dây',
    profiles: [{ proto: 'QC 3.0', protoKey: 'qc', v: 5, a: 0.86 }],
  },
];

const PORTS = [
  { id: 'C1', kind: 'C', tint: '#ff9a4d', on: true, deviceIdx: 0, detecting: false, timerOff: null, timerOn: null },
  { id: 'C2', kind: 'C', tint: '#5ad7e8', on: true, deviceIdx: 2, detecting: false, timerOff: null, timerOn: null },
  { id: 'C3', kind: 'C', tint: '#4bd0a0', on: true, deviceIdx: 7, detecting: false, timerOff: null, timerOn: null },
  { id: 'A1', kind: 'A', tint: '#b98cff', on: true, deviceIdx: 9, detecting: false, timerOff: null, timerOn: null },
];

const MAX_TOTAL = 120;
const RING_CIRCUMFERENCE = 2 * Math.PI * 52;
const DETECT_MS = 800;

const MODES = {
  auto: { scale: 1 },
  perf: { scale: 1.06 },
  night: { scale: 0.35 },
};

const state = {
  mode: 'auto',
  openId: null,
  sheetKind: null,
  boost: true,
  ai: true,
  wakeMin: 6 * 60,
  nowMin: 19 * 60 + 20,
  nightEnded: false,
  overnightEnabled: false,
  settings: { scene: 1, timeout: 1, offIdle: false, dirLock: false, usbLow: false },
  history: [],
  chartMode: 'live',
  notifyEnabled: false,
};

// Overnight plan: the charger walks down from a 5V bulk stage to trickle and
// finally switches every port off when the wake-up time is reached.
const NIGHT_STAGES = [
  { name: 'Sạc', detail: 'Sạc nhanh 5V', mult: 3 },
  { name: 'Ổn định', detail: 'Giữ ổn định 5V', mult: 2 },
  { name: 'Nhỏ giọt', detail: 'Nhỏ giọt 5V', mult: 1 },
  { name: 'Ngắt', detail: 'Đã ngắt sạc', mult: 0 },
];

const icons = {
  usbC: '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="2.5" y="8" width="19" height="8" rx="4"/><path d="M7 12h10" stroke-linecap="round"/></svg>',
  usbA: '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="3" y="7" width="18" height="10" rx="2"/><rect x="7.5" y="10" width="9" height="4" rx="1" fill="currentColor" stroke="none"/></svg>',
};

const refs = new Map();
const barRefs = new Map();
const allocRefs = new Map();
const nightAllocRefs = new Map();
const detectTimers = new Map();

const portsEl = document.getElementById('ports');
const barsEl = document.getElementById('tftBars');
const sheetEl = document.getElementById('sheet');
const backdropEl = document.getElementById('sheetBackdrop');
const viewOverview = document.getElementById('viewOverview');
const viewPerf = document.getElementById('viewPerf');
const viewNight = document.getElementById('viewNight');
const allocListEl = document.getElementById('allocList');
const nightAllocListEl = document.getElementById('nightAllocList');
const stagesEl = document.getElementById('stages');

const els = {
  statusTime: document.getElementById('statusTime'),
  bleButton: document.getElementById('bleButton'),
  settingsButton: document.getElementById('settingsButton'),
  bleDot: document.getElementById('bleDot'),
  bleLabel: document.getElementById('bleLabel'),
  tempPill: document.getElementById('tempPill'),
  loadPercent: document.getElementById('loadPercent'),
  totalWatts: document.getElementById('totalWatts'),
  powerBarFill: document.getElementById('powerBarFill'),
  ringFill: document.getElementById('ringFill'),
  ringSpin: document.getElementById('ringSpin'),
  effBadge: document.getElementById('effBadge'),
  tftEyebrow: document.getElementById('tftEyebrow'),
  tftTitle: document.getElementById('tftTitle'),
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
  chartLive: document.getElementById('chartLive'),
  chartHistory: document.getElementById('chartHistory'),
  perfScenes: document.getElementById('perfScenes'),
  toast: document.getElementById('toast'),
  nightTotal: document.getElementById('nightTotal'),
  nightEyebrowText: document.getElementById('nightEyebrowText'),
  nightDeviceNote: document.getElementById('nightDeviceNote'),
  nightRestart: document.getElementById('nightRestart'),
  overnightSwitch: document.getElementById('overnightSwitch'),
  overnightState: document.getElementById('overnightState'),
  nightBadge: document.getElementById('nightBadge'),
  nightTemp: document.getElementById('nightTemp'),
  nightCurrent: document.getElementById('nightCurrent'),
  nightWakeChip: document.getElementById('nightWakeChip'),
  nightAllocNote: document.getElementById('nightAllocNote'),
  aiSwitch: document.getElementById('aiSwitch'),
  aiState: document.getElementById('aiState'),
  wakeTime: document.getElementById('wakeTime'),
  wakeLeft: document.getElementById('wakeLeft'),
  wakeNote: document.getElementById('wakeNote'),
};

function formatClock(min) {
  const m = ((min % 1440) + 1440) % 1440;
  return String(Math.floor(m / 60)).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0');
}

// Live telemetry from the charger replaces the simulated numbers as soon as
// the MiOT session is authenticated.
function liveState() {
  const ble = window.CuktechBLE;
  if (!ble || !ble.state || !ble.state.authenticated) return null;
  return ble.state;
}

/* ---------- Lịch sử công suất, thông báo, log ---------- */

const HISTORY_KEY = 'cuktech-power-history-v1';
const MAX_HISTORY = 360;
const logEntries = [];
let toastTimer = null;
let lastLoggedStage = null;
let lastBleStatusLogged = null;
let lastAuthLogged = null;
let historyWrites = 0;

function loadHistory() {
  try {
    const raw = JSON.parse(localStorage.getItem(HISTORY_KEY) || '[]');
    if (Array.isArray(raw)) {
      state.history = raw
        .filter((item) => item && typeof item.w === 'number' && typeof item.t === 'number')
        .slice(-MAX_HISTORY);
    }
  } catch (e) {
    state.history = [];
  }
}

function recordHistory(total) {
  state.history.push({ t: state.nowMin, w: Math.round(total * 10) / 10 });
  if (state.history.length > MAX_HISTORY) state.history.shift();
  historyWrites = (historyWrites + 1) % 10;
  if (historyWrites === 0) {
    try {
      localStorage.setItem(HISTORY_KEY, JSON.stringify(state.history));
    } catch (e) {
      /* storage unavailable */
    }
  }
}

function showToast(text) {
  const el = els.toast;
  if (!el) return;
  el.textContent = text;
  el.hidden = false;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => {
    el.hidden = true;
  }, 3500);
}

function logLine(text) {
  logEntries.push(`[${formatClock(state.nowMin)}] ${text}`);
  if (logEntries.length > 300) logEntries.shift();
}

function notifyEvent(title, body) {
  showToast(`${title}: ${body}`);
  logLine(`${title}: ${body}`);
  try {
    if (state.notifyEnabled && typeof Notification !== 'undefined' && Notification.permission === 'granted') {
      new Notification(title, { body, icon: 'favicon.png' });
    }
  } catch (e) {
    /* notifications are optional */
  }
}

function buildLogText() {
  const ble = window.CuktechBLE;
  const live = ble ? ble.state : null;
  const lines = [];
  lines.push('CUKTECH 10 ULTRA — log chẩn đoán');
  lines.push('Thời điểm xuất: ' + new Date().toISOString());
  lines.push('Trình duyệt: ' + navigator.userAgent);
  lines.push('Web Bluetooth: ' + (navigator.bluetooth ? 'có' : 'không'));
  lines.push('Chế độ: ' + state.mode + ' · đồng hồ ' + formatClock(state.nowMin) + ' · giờ thức ' + formatClock(state.wakeMin));
  lines.push('Thông báo: ' + (state.notifyEnabled ? 'bật' : 'tắt'));
  if (live) {
    lines.push('--- BLE ---');
    lines.push('Trạng thái: ' + live.status);
    lines.push('Thiết bị: ' + (live.deviceName || '—') + ' (quảng bá: ' + (live.advertisedName || '—') + ')');
    lines.push('Firmware: ' + (live.firmware || '—'));
    lines.push('Xác thực MiOT: ' + (live.authenticated ? 'có' : 'không'));
    lines.push('Chế độ sạc (PIID 5): ' + (live.scene == null ? '—' : live.scene));
    lines.push('Nhỏ giọt cổng A: ' + (live.usbALowCurrent == null ? '—' : live.usbALowCurrent));
    lines.push('Tắt màn hình (PIID 6): ' + (live.screenTimeout == null ? '—' : live.screenTimeout));
    lines.push('Tắt khi rảnh: ' + (live.screenOffIdle == null ? '—' : live.screenOffIdle));
    lines.push('Khóa xoay: ' + (live.screenDirLock == null ? '—' : live.screenDirLock));
    lines.push('Mask cổng: ' + (live.mask == null ? '—' : live.mask));
    PORTS.forEach((p, i) => {
      const r = live.readings[i + 1];
      const proto = live.protocols[i + 1];
      lines.push(
        `Cổng ${p.id}: ` +
          (r ? `${r.watts.toFixed(1)}W ${r.volts}V ${r.amps.toFixed(2)}A` : 'chưa có số đo') +
          ` · giao thức ${proto && proto.code ? proto.label : '—'}` +
          ` · hẹn tắt ${live.countdowns[i + 1] || 0}p`
      );
    });
  } else {
    lines.push('--- BLE: chưa kết nối (mô phỏng) ---');
    PORTS.forEach((p) => {
      lines.push(`Cổng ${p.id}: ${p.on ? 'bật' : 'tắt'} · ${p.w.toFixed(1)}W · ${p.proto}`);
    });
  }
  lines.push('--- Lịch sử công suất (' + state.history.length + ' mẫu, 1 mẫu = 1 phút mô phỏng) ---');
  const values = state.history.map((item) => item.w);
  if (values.length) {
    const max = Math.max.apply(null, values);
    const avg = values.reduce((sum, v) => sum + v, 0) / values.length;
    lines.push(`Cao nhất ${max.toFixed(1)}W · trung bình ${avg.toFixed(1)}W · gần nhất ${values[values.length - 1].toFixed(1)}W`);
  }
  lines.push('--- Nhật ký ---');
  logEntries.forEach((line) => lines.push(line));
  return lines.join('\n');
}

function exportLog() {
  logLine('Xuất log chẩn đoán');
  const text = buildLogText();
  try {
    const blob = new Blob([text], { type: 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.download = 'cuktech-log-' + formatClock(state.nowMin).replace(':', '') + '.txt';
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    setTimeout(() => URL.revokeObjectURL(url), 2000);
    showToast('Đã tải log chẩn đoán');
  } catch (e) {
    showToast('Không xuất được log: ' + (e && e.message ? e.message : e));
  }
}

function updateBleHeader() {
  const ble = window.CuktechBLE;
  if (!ble) return;
  const st = ble.state;
  els.bleDot.className = 'status-dot' + (st.authenticated ? '' : st.connected ? ' warn' : ' off');
  if (st.connected) els.bleLabel.textContent = (st.deviceName || 'CUKTECH 10 Ultra') + ' · Đã kết nối';
  else els.bleLabel.textContent = 'Chưa kết nối BLE';
}

function timerAhead(at) {
  return (at - state.nowMin + 1440) % 1440;
}

function nightRemaining() {
  return (state.wakeMin - state.nowMin + 1440) % 1440;
}

function nightStage() {
  if (state.nightEnded) return { index: 3, ...NIGHT_STAGES[3] };
  const remaining = nightRemaining();
  if (remaining === 0) return { index: 3, ...NIGHT_STAGES[3] };
  if (remaining > 360) return { index: 0, ...NIGHT_STAGES[0] };
  if (remaining > 180) return { index: 1, ...NIGHT_STAGES[1] };
  return { index: 2, ...NIGHT_STAGES[2] };
}

function nextTimer(p) {
  const list = [];
  if (p.timerOff !== null) list.push({ kind: 'off', at: p.timerOff, ahead: timerAhead(p.timerOff) });
  if (p.timerOn !== null) list.push({ kind: 'on', at: p.timerOn, ahead: timerAhead(p.timerOn) });
  if (!list.length) return null;
  list.sort((a, b) => a.ahead - b.ahead);
  return list[0];
}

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
      <div class="port-name"><strong>${p.id}</strong><span>${CHARGER[p.id].max}W</span><span class="port-timer"></span></div>
      <div class="port-watts"><span class="val">0.0</span><em>W</em></div>
      <div class="port-vi">—</div>
      <div class="port-foot">
        <span class="proto"></span>
        <span class="device"></span>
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
      proto: card.querySelector('.proto'),
      device: card.querySelector('.device'),
      timer: card.querySelector('.port-timer'),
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

function buildPerfScenes() {
  const container = els.perfScenes;
  if (!container) return;
  container.innerHTML = '';
  SCENE_OPTIONS.forEach((option) => {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'perf-scene';
    btn.dataset.scene = String(option.id);
    btn.textContent = option.title.replace(' (ĐƠN)', '').replace(' (ĐÔI)', '');
    btn.title = option.sub;
    btn.addEventListener('click', () => applySetting('scene', option.id));
    container.appendChild(btn);
  });
}

function buildAllocRows(container, map) {
  container.innerHTML = '';
  PORTS.forEach((p) => {
    const row = document.createElement('div');
    row.className = 'alloc-row';
    row.innerHTML = `
      <span class="alloc-id">${p.id}</span>
      <span class="alloc-bar"><i></i></span>
      <span class="alloc-w"><span>0.0</span><em>W</em></span>
    `;
    container.appendChild(row);
    map.set(p.id, {
      row,
      fill: row.querySelector('.alloc-bar i'),
      val: row.querySelector('.alloc-w span'),
    });
  });
}

// Simulates the handshake between the charger port and the plugged device:
// the device offers its profiles best first, the port grants the first one it
// can speak, otherwise everything falls back to 5V.
function negotiate(p) {
  const charger = CHARGER[p.id];
  const dev = DEVICE_CATALOG[p.deviceIdx];
  const low = charger.profiles[charger.profiles.length - 1];
  const devLow = dev.profiles[dev.profiles.length - 1];

  if (p.detecting) {
    return { proto: 'Đang dò…', protoKey: 'scan', deviceName: 'Đang nhận diện…', v: 0, a: 0, w: 0, matched: false };
  }

  if (!p.on) {
    const top = dev.profiles[0];
    return { proto: top.proto, protoKey: top.protoKey, deviceName: dev.name, v: 0, a: 0, w: 0, matched: false };
  }

  if (state.mode === 'night' && state.ai) {
    const d5 = dev.profiles.find((x) => x.v === low.v) || devLow;
    const stage = nightStage();
    const a = Math.min(low.a, charger.nightA * stage.mult, d5.a);
    return { proto: low.proto, protoKey: low.protoKey, deviceName: dev.name, v: low.v, a, w: low.v * a, matched: true };
  }

  let pick = null;
  for (const dp of dev.profiles) {
    const cp = charger.profiles.find((x) => x.proto === dp.proto && x.v === dp.v);
    if (cp) {
      pick = { proto: cp.proto, protoKey: cp.protoKey, v: cp.v, a: Math.min(cp.a, dp.a), maxA: cp.a, matched: true };
      break;
    }
  }

  if (!pick) {
    const d5 = dev.profiles.find((x) => x.v === low.v) || devLow;
    pick = { proto: low.proto, protoKey: low.protoKey, v: low.v, a: Math.min(low.a, d5.a), maxA: low.a, matched: false };
  }

  let a = pick.a;
  if (state.mode === 'perf' && state.boost) a = Math.min(pick.maxA, a * 1.06);
  if (state.mode === 'night') a = a * MODES.night.scale;

  let w = pick.v * a;
  if (w > charger.max) {
    w = charger.max;
    a = w / pick.v;
  }

  return { proto: pick.proto, protoKey: pick.protoKey, deviceName: dev.name, v: pick.v, a, w, matched: pick.matched };
}

function computeTotal() {
  const live = liveState();
  let total = 0;
  let current = 0;

  PORTS.forEach((p, i) => {
    if (live) {
      const portIndex = i + 1;
      const reading = live.readings[portIndex] || null;
      const proto = live.protocols[portIndex] || null;
      const maskKnown = live.mask !== null && live.mask !== undefined;
      if (maskKnown) p.on = Boolean((live.mask >>> i) & 1);
      p.detecting = false;
      p.proto = proto && proto.code ? proto.label : 'Chưa nhận diện';
      p.protoKey = proto && proto.code ? proto.key : 'scan';
      p.deviceName = DEVICE_CATALOG[p.deviceIdx].name;
      p.matched = true;
      p.vNow = reading ? reading.volts : 0;
      p.a = reading && p.on ? reading.amps : 0;
      p.w = reading && p.on ? reading.watts : 0;
      total += p.w;
      current += p.a;
      return;
    }

    const n = negotiate(p);
    p.proto = n.proto;
    p.protoKey = n.protoKey;
    p.deviceName = n.deviceName;
    p.matched = n.matched;
    p.vNow = n.v || DEVICE_CATALOG[p.deviceIdx].profiles[0].v;
    p.a = n.a;
    p.w = p.on && !p.detecting ? n.w : 0;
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
  els.chartDot.setAttribute('r', '3.5');
  els.chartDot.setAttribute('cx', last[0].toFixed(1));
  els.chartDot.setAttribute('cy', last[1].toFixed(1));
}

// Power history recorded by the 1-second tick (one sample per simulated minute).
function drawChartHistory() {
  const W = 300;
  const H = 90;
  const values = state.history.map((item) => item.w);
  if (values.length < 2) {
    els.chartLine.setAttribute('d', '');
    els.chartArea.setAttribute('d', '');
    els.chartDot.setAttribute('r', '0');
    return;
  }
  const peak = Math.max(120, Math.max.apply(null, values));
  const pts = values.map((value, i) => [
    4 + (i / (values.length - 1)) * (W - 8),
    H - 8 - (Math.max(0, value) / peak) * (H - 16),
  ]);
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
  els.chartDot.setAttribute('r', '3.5');
  els.chartDot.setAttribute('cx', last[0].toFixed(1));
  els.chartDot.setAttribute('cy', last[1].toFixed(1));
}

// Colour of the load: mint at idle, cyan around 35%, amber around 70% and red
// when the charger is close to its 120W limit.
function loadRgb(pct) {
  const stops = [
    [0, [75, 208, 160]],
    [35, [90, 215, 232]],
    [70, [255, 179, 71]],
    [100, [255, 90, 77]],
  ];
  const p = Math.max(0, Math.min(100, pct));
  let a = stops[0];
  let b = stops[stops.length - 1];
  for (let i = 0; i < stops.length - 1; i++) {
    if (p >= stops[i][0] && p <= stops[i + 1][0]) {
      a = stops[i];
      b = stops[i + 1];
      break;
    }
  }
  const t = b[0] === a[0] ? 0 : (p - a[0]) / (b[0] - a[0]);
  return a[1].map((v, i) => Math.round(v + (b[1][i] - v) * t));
}

function mixRgb(a, b, t) {
  return a.map((v, i) => Math.round(v + (b[i] - v) * t));
}

// The ring is painted with a gradient whose stops keep mixing the current load
// colour with cyan, indigo and amber, and the whole gradient is rotated every
// frame so the colour appears to run around the circle while current flows.
const flowGrad = document.getElementById('ringFlow');
const flowStops = flowGrad.querySelectorAll('stop');
let flowActive = false;
let flowSpeed = 60;
let flowAngle = 0;
let flowLast = 0;

function paintFlow(rgb) {
  const palette = [
    rgb,
    mixRgb(rgb, [90, 215, 232], 0.65),
    mixRgb(rgb, [123, 157, 255], 0.75),
    mixRgb(rgb, [255, 179, 71], 0.8),
    rgb,
  ];
  flowStops.forEach((stop, i) => {
    stop.setAttribute('stop-color', `rgb(${palette[i].join(', ')})`);
  });
}

function tickFlow(now) {
  if (!flowLast) flowLast = now;
  const dt = Math.min(0.05, (now - flowLast) / 1000);
  flowLast = now;
  if (flowActive) {
    flowAngle = (flowAngle + flowSpeed * dt) % 360;
    flowGrad.setAttribute('gradientTransform', `rotate(${flowAngle.toFixed(1)} 60 60)`);
  }
  requestAnimationFrame(tickFlow);
}

requestAnimationFrame(tickFlow);

let lastTotalShown = null;

function render() {
  const { total, current } = computeTotal();
  const pct = Math.min(100, (total / MAX_TOTAL) * 100);
  const eff = Math.min(96, Math.round(78 + pct * 0.17));
  const temp = Math.round(24 + pct * 0.205);
  const active = PORTS.filter((p) => p.on).length;

  const rgb = loadRgb(pct);
  const flowing = total > 0.05;
  const color = flowing ? `rgb(${rgb.join(', ')})` : 'rgb(139, 161, 173)';
  const glow = `rgba(${rgb.join(', ')}, 0.45)`;

  paintFlow(rgb);
  flowActive = flowing;
  flowSpeed = 45 + pct * 1.25;

  els.loadPercent.textContent = Math.round(pct) + '%';
  els.loadPercent.style.color = color;

  const shown = total.toFixed(1);
  if (lastTotalShown !== null && shown !== lastTotalShown) {
    els.totalWatts.classList.remove('bump');
    void els.totalWatts.offsetWidth;
    els.totalWatts.classList.add('bump');
  }
  lastTotalShown = shown;

  els.totalWatts.textContent = shown;
  els.totalWatts.style.color = color;
  els.totalWatts.style.textShadow = flowing ? `0 0 20px ${glow}` : 'none';
  els.powerBarFill.style.width = pct.toFixed(1) + '%';
  els.ringFill.style.strokeDashoffset = (RING_CIRCUMFERENCE * (1 - pct / 100)).toFixed(2);
  els.ringFill.style.stroke = flowing ? 'url(#ringFlow)' : '#22343d';
  els.ringSpin.style.stroke = 'url(#ringFlow)';
  els.ringSpin.style.opacity = flowing ? '1' : '0';
  els.ringSpin.style.animationDuration = Math.max(1.4, 4 - pct * 0.025).toFixed(2) + 's';
  els.effBadge.textContent = eff + '% hiệu suất';

  // TFT strip: mirrors what the charger reports once MiOT is authenticated
  const live = liveState();
  if (live) {
    els.tftEyebrow.textContent = 'MÀN HÌNH TFT CỦ SẠC • TRỰC TIẾP';
    let top = null;
    PORTS.forEach((p, i) => {
      const proto = live.protocols[i + 1];
      if (!p.on || !proto || !proto.code) return;
      const watts = p.w > 0 ? p.w : proto.watts;
      if (!top || watts > top.watts) top = { label: proto.label, watts };
    });
    if (top) {
      els.tftTitle.textContent = `${top.label} • ${Math.round(top.watts)}W`;
    } else {
      els.tftTitle.textContent = active ? 'Đang sạc • Chưa thoả thuận giao thức' : 'Chưa có cổng sạc';
    }
  } else {
    els.tftEyebrow.textContent = 'MÀN HÌNH TFT CỦ SẠC';
    els.tftTitle.textContent = 'PD 3.1 • Sạc siêu nhanh';
  }

  els.tempValue.textContent = temp + '°C';
  els.statusTime.textContent = formatClock(state.nowMin);
  els.tempPill.hidden = Boolean(liveState());
  updateBleHeader();

  // Performance view
  els.perfTotal.textContent = total.toFixed(1);
  els.perfTotal.style.color = color;
  els.perfTotal.style.textShadow = flowing ? `0 0 20px ${glow}` : 'none';
  els.perfEff.textContent = eff + '% hiệu suất';
  els.perfTemp.textContent = live ? '—' : temp + '°C';
  els.perfCurrent.textContent = current.toFixed(1) + 'A';
  els.boostSwitch.setAttribute('aria-checked', String(state.boost));
  els.boostState.textContent = live ? (state.boost ? 'MAX PORT' : 'AI AUTO') : state.boost ? 'Đang bật' : 'Đang tắt';
  els.allocNote.textContent = live ? `Trực tiếp · ${sceneLabel(live.scene)}` : `${active} cổng hoạt động`;
  if (state.chartMode === 'history') drawChartHistory();
  else drawChart(pct);
  els.chartLive.classList.toggle('active', state.chartMode !== 'history');
  els.chartHistory.classList.toggle('active', state.chartMode === 'history');
  const sceneNow = live && live.scene != null ? live.scene : state.settings.scene;
  document.querySelectorAll('.perf-scene').forEach((btn) => {
    btn.classList.toggle('active', Number(btn.dataset.scene) === sceneNow);
  });

  // Night view
  const wake = formatClock(state.wakeMin);
  const stage = nightStage();
  const remainingRaw = nightRemaining();
  const remain = remainingRaw || 1440;
  const remainH = Math.floor(remain / 60);
  const remainM = remain % 60;
  const liveNight = Boolean(live);

  els.nightTotal.textContent = total.toFixed(1);
  els.nightTotal.style.color = color;
  els.nightTotal.style.textShadow = flowing ? `0 0 20px ${glow}` : 'none';
  els.nightEyebrowText.textContent = state.overnightEnabled
    ? `${state.ai ? 'AI QUA ĐÊM' : 'QUA ĐÊM'} • ${stage.name.toUpperCase()}`
    : 'QUA ĐÊM • ĐANG TẮT';
  els.nightBadge.textContent = !state.overnightEnabled
    ? 'Đang tắt'
    : state.nightEnded
      ? `Đã ngắt lúc ${wake}`
      : liveNight
        ? 'Số đo trực tiếp'
        : `Giảm ${Math.max(0, Math.round(100 - pct))}% tải`;
  els.nightTemp.textContent = liveNight ? '—' : temp + '°C';
  els.nightCurrent.textContent = current.toFixed(1) + 'A';
  els.nightWakeChip.textContent = wake;
  els.nightAllocNote.textContent = `${active} cổng ngủ`;
  els.aiSwitch.setAttribute('aria-checked', String(state.ai));
  els.aiState.textContent = state.ai ? 'Đang bật' : 'Đang tắt';
  els.overnightSwitch.setAttribute('aria-checked', String(state.overnightEnabled));
  els.overnightState.textContent = state.overnightEnabled
    ? 'Sạc qua đêm đang bật — củ sạc tự hạ dòng theo giai đoạn'
    : 'Sạc qua đêm đang tắt — ban ngày củ sạc sạc bình thường';
  els.wakeTime.textContent = wake;
  els.wakeLeft.textContent = state.nightEnded ? 'Đã ngắt' : `Còn ${remainH}h${String(remainM).padStart(2, '0')}`;
  els.wakeNote.textContent = state.nightEnded ? `Đã ngắt lúc ${wake}` : `Ngắt lúc ${wake}`;
  els.nightRestart.hidden = !state.nightEnded;

  Array.from(stagesEl.children).forEach((stageEl, i) => {
    stageEl.classList.toggle('active', i === stage.index);
    stageEl.classList.toggle('done', i < stage.index);
  });

  if (liveNight) {
    const parts = PORTS.map((p, i) => {
      const cd = live.countdowns[i + 1];
      return p.on && cd ? `${p.id} ${cd}p` : null;
    }).filter(Boolean);
    const info = [];
    if (live.scene !== null && live.scene !== undefined) info.push(`chế độ ${sceneLabel(live.scene)}`);
    if (live.usbALowCurrent !== null && live.usbALowCurrent !== undefined) {
      info.push(`nhỏ giọt A ${live.usbALowCurrent ? 'bật' : 'tắt'}`);
    }
    if (parts.length) info.push(`hẹn tắt ${parts.join(' · ')}`);
    els.nightDeviceNote.hidden = false;
    els.nightDeviceNote.textContent = info.length
      ? `Củ sạc: ${info.join(' · ')}`
      : 'Củ sạc chưa có thiết lập qua đêm — chỉnh giờ thức dậy để đồng bộ';
  } else {
    els.nightDeviceNote.hidden = true;
    els.nightDeviceNote.textContent = '';
  }

  // Port cards, TFT bars and allocation rows
  PORTS.forEach((p) => {
    const r = refs.get(p.id);
    const max = CHARGER[p.id].max;
    r.card.classList.toggle('on', p.on);
    r.card.classList.toggle('off', !p.on);
    r.sw.setAttribute('aria-checked', String(p.on));
    r.val.textContent = p.detecting ? '—' : p.w.toFixed(1);
    r.vi.textContent = !p.on ? 'Không tải' : p.detecting ? 'Đang đàm phán…' : `${p.vNow}V / ${p.a.toFixed(2)}A`;
    r.proto.textContent = p.proto;
    r.proto.className = 'proto proto-' + p.protoKey;
    r.device.textContent = p.deviceName;

    const next = nextTimer(p);
    r.timer.textContent = next ? `${next.kind === 'off' ? 'Tắt' : 'Bật'} ${formatClock(next.at)}` : '';

    const fill = barRefs.get(p.id).fill;
    fill.style.height = (p.on ? Math.max(6, (p.w / max) * 100) : 4) + '%';
    fill.style.background = p.on ? p.tint : '#1b2b34';

    [allocRefs.get(p.id), nightAllocRefs.get(p.id)].forEach((a) => {
      a.row.classList.toggle('off', !p.on);
      a.fill.style.width = (p.on ? Math.max(4, (p.w / max) * 100) : 0) + '%';
      a.fill.style.background = p.tint;
      a.val.textContent = p.w.toFixed(1);
    });
  });

  saveState();
}

// Runs the detection handshake: the card shows "Đang dò…" while the port and
// the device agree on a protocol, then reveals what was negotiated.
function detect(id) {
  const p = PORTS.find((port) => port.id === id);
  if (!p) return;

  clearTimeout(detectTimers.get(id));
  p.detecting = true;
  render();

  detectTimers.set(id, setTimeout(() => {
    p.detecting = false;
    render();
    if (state.openId === id && !sheetEl.hidden) openSheet(id);
  }, DETECT_MS));
}

function togglePort(id, on) {
  const p = PORTS.find((port) => port.id === id);
  if (!p) return;

  const live = liveState();
  if (live) {
    const index = PORTS.indexOf(p) + 1;
    window.CuktechBLE.setPort(index, on).then((ok) => {
      if (ok && on && state.mode === 'night' && !state.nightEnded) {
        const remaining = Math.max(1, Math.min(1440, nightRemaining() || 1440));
        window.CuktechBLE.setCountdown(index, remaining);
      }
    });
    return;
  }

  if (on && !p.on) {
    p.on = true;
    detect(id);
  } else if (!on) {
    clearTimeout(detectTimers.get(id));
    p.detecting = false;
    p.on = false;
    render();
  }

  if (state.openId === id && !sheetEl.hidden) openSheet(id);
}

function selectDevice(id, idx) {
  const p = PORTS.find((port) => port.id === id);
  if (!p || idx === p.deviceIdx) return;
  p.deviceIdx = idx;
  if (p.on) {
    detect(id);
  } else {
    render();
  }
  if (state.openId === id && !sheetEl.hidden) openSheet(id);
}

function timerRow(kind, label, value) {
  if (value === null) {
    return `<div class="timer-row">
      <span class="timer-label">${label}</span>
      <button class="timer-set" type="button" data-kind="${kind}">+ Đặt hẹn</button>
    </div>`;
  }
  return `<div class="timer-row">
    <span class="timer-label">${label}</span>
    <div class="timer-ctl">
      <button class="timer-step" type="button" data-kind="${kind}" data-delta="-30" aria-label="Sớm hơn 30 phút">−</button>
      <strong>${formatClock(value)}</strong>
      <button class="timer-step" type="button" data-kind="${kind}" data-delta="30" aria-label="Muộn hơn 30 phút">+</button>
      <button class="timer-clear" type="button" data-kind="${kind}" aria-label="Bỏ hẹn">✕</button>
    </div>
  </div>`;
}

function openSheet(id) {
  const p = PORTS.find((port) => port.id === id);
  if (!p) return;
  state.openId = id;
  state.sheetKind = 'port';

  const charger = CHARGER[p.id];
  const live = p.on && !p.detecting;
  const wanted = DEVICE_CATALOG[p.deviceIdx].profiles[0];
  const liveNow = liveState();
  const deviceCountdown = liveNow ? liveNow.countdowns[PORTS.indexOf(p) + 1] : null;
  const fallback =
    live && !p.matched
      ? `<div class="sheet-hint">Cổng ${p.id} không hỗ trợ ${wanted.proto} ${wanted.v}V — đã tự chuyển sang ${p.proto} ${p.vNow}V</div>`
      : '';

  sheetEl.innerHTML = `
    <div class="sheet-head">
      <div>
        <div class="eyebrow">CỔNG ${p.id} • TỐI ĐA ${charger.max}W</div>
        <div class="sheet-title">${p.id} — ${p.deviceName}</div>
      </div>
      <button class="sheet-close" type="button" aria-label="Đóng">✕</button>
    </div>
    <div class="sheet-watts"><span>${p.w.toFixed(1)}</span><em>W</em></div>
    <dl class="sheet-rows">
      <div><dt>Giao thức nhận diện</dt><dd><span class="proto proto-${p.protoKey}">${p.proto}</span></dd></div>
      <div><dt>Điện áp / dòng</dt><dd>${live ? `${p.vNow}V / ${p.a.toFixed(2)}A` : p.detecting ? 'Đang đàm phán…' : 'Chưa cấp nguồn'}</dd></div>
      <div><dt>Công suất tối đa cổng</dt><dd>${charger.max}W</dd></div>
      ${deviceCountdown ? `<div><dt>Hẹn tắt trên củ sạc</dt><dd>${deviceCountdown} phút</dd></div>` : ''}
    </dl>
    ${fallback}
    <div class="sheet-timers">
      <div class="eyebrow">HẸN GIỜ BẬT / TẮT</div>
      <div class="timer-list">
        ${timerRow('off', 'Tắt cổng lúc', p.timerOff)}
        ${timerRow('on', 'Bật cổng lúc', p.timerOn)}
      </div>
    </div>
    <div class="sheet-devices">
      <div class="eyebrow">THIẾT BỊ CẮM THỬ (CHỈ DÙNG CHO MÔ PHỎNG)</div>
      <div class="device-list">
        ${DEVICE_CATALOG.map(
          (d, i) => `<button class="device-option${i === p.deviceIdx ? ' active' : ''}" type="button" data-idx="${i}">${d.name}</button>`
        ).join('')}
      </div>
    </div>
    <button class="sheet-toggle" type="button">${p.on ? 'Tắt cổng này' : 'Bật cổng này'}</button>
  `;

  sheetEl.hidden = false;
  backdropEl.hidden = false;
  sheetEl.querySelector('.sheet-close').addEventListener('click', closeSheet);
  sheetEl.querySelector('.sheet-toggle').addEventListener('click', () => {
    togglePort(p.id, !p.on);
    openSheet(p.id);
  });
  sheetEl.querySelectorAll('.device-option').forEach((btn) => {
    btn.addEventListener('click', () => selectDevice(p.id, Number(btn.dataset.idx)));
  });

  sheetEl.querySelectorAll('.timer-set').forEach((btn) => {
    btn.addEventListener('click', () => setTimer(p.id, btn.dataset.kind, (state.nowMin + 30) % 1440));
  });
  sheetEl.querySelectorAll('.timer-step').forEach((btn) => {
    btn.addEventListener('click', () => {
      const key = btn.dataset.kind === 'off' ? 'timerOff' : 'timerOn';
      const cur = p[key] === null ? state.nowMin + 30 : p[key];
      setTimer(p.id, btn.dataset.kind, (cur + Number(btn.dataset.delta) + 1440) % 1440);
    });
  });
  sheetEl.querySelectorAll('.timer-clear').forEach((btn) => {
    btn.addEventListener('click', () => setTimer(p.id, btn.dataset.kind, null));
  });
}

function setTimer(id, kind, at) {
  const p = PORTS.find((port) => port.id === id);
  if (!p) return;
  if (kind === 'off') {
    p.timerOff = at;
  } else {
    p.timerOn = at;
  }
  const ble = window.CuktechBLE;
  if (liveState() && ble && kind === 'off') {
    const index = PORTS.indexOf(p) + 1;
    if (at === null) {
      ble.setCountdown(index, 0);
    } else {
      const minutes = Math.max(1, Math.min(1440, (at - state.nowMin + 1440) % 1440 || 1440));
      ble.setCountdown(index, minutes);
    }
  }
  render();
  if (state.openId === id && !sheetEl.hidden) openSheet(id);
}

// One simulated minute passes every second, so a scheduled action set a few
// minutes ahead actually fires while the demo is open.
function applyTimers() {
  let changed = false;
  const live = Boolean(liveState());
  PORTS.forEach((p) => {
    if (p.timerOff !== null && p.timerOff === state.nowMin) {
      p.timerOff = null;
      if (p.on) {
        if (live) {
          togglePort(p.id, false);
        } else {
          clearTimeout(detectTimers.get(p.id));
          p.detecting = false;
          p.on = false;
        }
        notifyEvent('Hẹn giờ', `Đã tắt cổng ${p.id}`);
        changed = true;
      }
    }
    if (p.timerOn !== null && p.timerOn === state.nowMin) {
      p.timerOn = null;
      if (!p.on) {
        if (live) {
          togglePort(p.id, true);
        } else {
          p.on = true;
          detect(p.id);
        }
        notifyEvent('Hẹn giờ', `Đã bật cổng ${p.id}`);
        changed = true;
      }
    }
  });
  return changed;
}

setInterval(() => {
  state.nowMin = (state.nowMin + 1) % 1440;
  if (state.overnightEnabled && !state.nightEnded && nightRemaining() === 0) endNight();
  if (state.overnightEnabled && liveState()) applyNightStageToDevice(false);
  if (state.mode === 'perf' && liveState() && !state.overnightEnabled) applyBoostToDevice(false);
  const changed = applyTimers();
  render();
  recordHistory(computeTotal().total);
  if (state.overnightEnabled) {
    const stage = nightStage();
    if (lastLoggedStage !== stage.index) {
      const previous = lastLoggedStage;
      lastLoggedStage = stage.index;
      if (previous !== null) {
        if (state.nightEnded) notifyEvent('Qua đêm', `Đã ngắt sạc lúc ${formatClock(state.wakeMin)}`);
        else notifyEvent('Qua đêm', `Chuyển sang giai đoạn ${stage.name}`);
      }
    }
  } else {
    lastLoggedStage = null;
  }
  if (changed && state.openId && !sheetEl.hidden) openSheet(state.openId);
}, 1000);

function closeSheet() {
  state.openId = null;
  state.sheetKind = null;
  sheetEl.hidden = true;
  backdropEl.hidden = true;
}

/* ---------- Xiaomi login (token fetched through the app server) ---------- */

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

let xiaomiSessionId = null;
let xiaomiAbort = null;

function xiaomiSetStatus(text) {
  const el = document.getElementById('xiaomiStatus');
  if (el) el.textContent = text;
}

function xiaomiCancel() {
  xiaomiSessionId = null;
  if (xiaomiAbort) {
    try {
      xiaomiAbort.abort();
    } catch (e) {
      /* ignore */
    }
    xiaomiAbort = null;
  }
}

async function xiaomiStart() {
  xiaomiCancel();
  const panel = document.getElementById('xiaomiPanel');
  if (panel) panel.hidden = false;
  xiaomiSetStatus('Đang lấy mã QR đăng nhập Xiaomi…');
  if (window.location.protocol === 'file:') {
    xiaomiSetStatus('Bản app cài trên iPhone không có máy chủ nên không đăng nhập Xiaomi được — dán mã token MiOT vào ô phía trên, hoặc dùng bản web trên Chrome để đăng nhập tự động.');
    return;
  }

  let data = null;
  try {
    const response = await fetch('/api/xiaomi/qr', { method: 'POST' });
    data = await response.json();
    if (!response.ok || !data || !data.session) throw new Error('bad_response');
  } catch (e) {
    xiaomiSetStatus('Không gọi được máy chủ đăng nhập Xiaomi (mở app qua Run/Publish để dùng).');
    return;
  }

  xiaomiSessionId = data.session;
  const img = document.getElementById('xiaomiQr');
  if (img) img.src = data.qr;
  const link = document.getElementById('xiaomiOpenPage');
  if (link) link.href = data.loginUrl;
  xiaomiSetStatus('Quét mã QR bằng app Mi Home trên điện thoại khác (cùng tài khoản Xiaomi), hoặc bấm "Mở trang đăng nhập Xiaomi".');
  xiaomiPollLoop(data.session);
}

async function xiaomiPollLoop(id) {
  while (xiaomiSessionId === id) {
    xiaomiAbort = new AbortController();
    let result = null;
    try {
      const response = await fetch('/api/xiaomi/poll?id=' + encodeURIComponent(id), {
        signal: xiaomiAbort.signal,
        cache: 'no-store',
      });
      result = await response.json();
    } catch (e) {
      if (xiaomiSessionId !== id) return;
      xiaomiSetStatus('Mất mạng khi chờ xác nhận, đang thử lại…');
      await sleep(1500);
      continue;
    }
    if (xiaomiSessionId !== id) return;
    if (result && result.state === 'done') {
      xiaomiFinish(id);
      return;
    }
    if (result && result.state === 'expired') {
      xiaomiSetStatus('Mã QR hết hạn, đang lấy mã mới…');
      xiaomiStart();
      return;
    }
    if (result && result.state === 'error') {
      xiaomiSetStatus(result.message || 'Lỗi đăng nhập Xiaomi');
      return;
    }
    await sleep(800);
  }
}

async function xiaomiFinish(id) {
  xiaomiSetStatus('Đã đăng nhập Xiaomi, đang tìm mã token của củ sạc…');
  let data = null;
  try {
    const response = await fetch('/api/xiaomi/devices?id=' + encodeURIComponent(id), { cache: 'no-store' });
    data = await response.json();
  } catch (e) {
    data = null;
  }
  if (xiaomiSessionId !== id) return;

  if (!data || data.error || !data.token) {
    const message = data && data.error === 'no_token'
      ? 'Đăng nhập được nhưng không thấy củ sạc CUKTECH có mã token trong tài khoản — kiểm tra củ sạc đã thêm vào Mi Home chưa.'
      : 'Không lấy được mã token: ' + ((data && data.error) || 'lỗi không rõ');
    xiaomiSetStatus(message);
    return;
  }

  xiaomiSessionId = null;
  if (window.CuktechBLE) window.CuktechBLE.setToken(data.token);
  const input = document.getElementById('bleTokenInput');
  if (input) input.value = data.token;
  const panel = document.getElementById('xiaomiPanel');
  if (panel) panel.hidden = true;
  const label = data.name || 'củ sạc';
  updateBleSheet();
  const statusEl = document.getElementById('sheetBleStatus');
  if (statusEl) statusEl.textContent = `Đã lấy mã token của ${label} — bấm QUÉT THIẾT BỊ CUKTECH để ghép nối`;
}

function openBleSheet() {
  const ble = window.CuktechBLE;
  state.openId = null;
  state.sheetKind = 'ble';

  sheetEl.innerHTML = `
    <div class="sheet-head">
      <div>
        <div class="eyebrow">KẾT NỐI BLUETOOTH</div>
        <div class="sheet-title">CUKTECH 10 Ultra</div>
      </div>
      <button class="sheet-close" type="button" aria-label="Đóng">✕</button>
    </div>
    <div class="ble-status-line">
      <span class="status-dot off" id="sheetBleDot"></span>
      <span id="sheetBleStatus">Chưa kết nối</span>
    </div>
    <label class="ble-field">
      <span class="eyebrow">MÃ TOKEN MIOT (KHÔNG BẮT BUỘC • 24 KÝ TỰ HEX)</span>
      <input class="ble-input" id="bleTokenInput" type="text" inputmode="text" autocomplete="off" autocapitalize="characters" spellcheck="false" placeholder="Bỏ trống nếu chưa có token">
    </label>
    <button class="ble-link xiaomi-start" id="xiaomiLoginBtn" type="button">Đăng nhập Xiaomi để tự lấy mã token</button>
    <div class="xiaomi-panel" id="xiaomiPanel" hidden>
      <img class="xiaomi-qr" id="xiaomiQr" alt="Mã QR đăng nhập Xiaomi">
      <div class="xiaomi-status" id="xiaomiStatus">Đang lấy mã QR đăng nhập Xiaomi…</div>
      <a class="xiaomi-open" id="xiaomiOpenPage" target="_blank" rel="noopener">Mở trang đăng nhập Xiaomi</a>
      <button class="ble-link" id="xiaomiCancel" type="button">Huỷ đăng nhập</button>
    </div>
    <button class="sheet-action" id="bleScanBtn" type="button">QUÉT THIẾT BỊ CUKTECH</button>
    <button class="ble-link" id="bleScanAnyBtn" type="button">Không thấy củ sạc? Chọn thiết bị khác</button>
    <button class="sheet-action secondary" id="bleDisconnectBtn" type="button" hidden>NGẮT KẾT NỐI</button>
    <button class="ble-link" id="bleExportLog" type="button">Tải log chẩn đoán (.txt)</button>
    <dl class="sheet-rows">
      <div><dt>Thiết bị</dt><dd id="bleDeviceRow">—</dd></div>
      <div><dt>Tên quảng bá</dt><dd id="bleAdvertRow">—</dd></div>
      <div><dt>Firmware</dt><dd id="bleFirmwareRow">—</dd></div>
      <div><dt>Xác thực MiOT</dt><dd id="bleAuthRow">Chưa xác thực</dd></div>
      <div><dt>Chế độ hiển thị</dt><dd id="bleModeRow">Mô phỏng</dd></div>
    </dl>
    <p class="ble-note">Tắt hẳn Mi Home / Xiaomi Home trước khi ghép — củ sạc chỉ nhận một kết nối Bluetooth. Không có token vẫn ghép nối được; số đo trực tiếp và điều khiển cổng cần token MiOT 24 ký tự hex. Token chỉ lưu trên máy này.</p>
    <p class="ble-note warn" id="bleUnsupported" hidden>Trình duyệt này không hỗ trợ Web Bluetooth (cần Chrome/Edge trên Android hoặc máy tính). App vẫn chạy ở chế độ mô phỏng.</p>
  `;

  sheetEl.hidden = false;
  backdropEl.hidden = false;

  sheetEl.querySelector('.sheet-close').addEventListener('click', closeSheet);

  const tokenInput = document.getElementById('bleTokenInput');
  tokenInput.value = ble ? ble.state.tokenHex : '';
  tokenInput.addEventListener('change', () => {
    if (!ble) return;
    ble.setToken(tokenInput.value);
    tokenInput.value = ble.state.tokenHex;
  });
  tokenInput.addEventListener('blur', () => {
    if (!ble) return;
    ble.setToken(tokenInput.value);
    tokenInput.value = ble.state.tokenHex;
  });

  document.getElementById('bleScanBtn').addEventListener('click', () => {
    if (ble) ble.connect(false);
  });
  document.getElementById('xiaomiLoginBtn').addEventListener('click', xiaomiStart);
  document.getElementById('xiaomiCancel').addEventListener('click', () => {
    xiaomiCancel();
    const panel = document.getElementById('xiaomiPanel');
    if (panel) panel.hidden = true;
  });
  document.getElementById('bleScanAnyBtn').addEventListener('click', () => {
    if (ble) ble.connect(true);
  });
  document.getElementById('bleDisconnectBtn').addEventListener('click', () => {
    if (ble) ble.disconnect();
  });
  document.getElementById('bleExportLog').addEventListener('click', exportLog);

  updateBleSheet();
}

function updateBleSheet() {
  const ble = window.CuktechBLE;
  if (!ble || state.sheetKind !== 'ble' || sheetEl.hidden) return;
  const st = ble.state;
  const dot = document.getElementById('sheetBleDot');
  if (dot) dot.className = 'status-dot' + (st.authenticated ? '' : st.connected ? ' warn' : ' off');
  const setText = (id, text) => {
    const el = document.getElementById(id);
    if (el) el.textContent = text;
  };
  setText('sheetBleStatus', st.status);
  setText('bleDeviceRow', st.deviceName || '—');
  setText('bleAdvertRow', st.advertisedName || '—');
  setText('bleFirmwareRow', st.firmware || '—');
  setText('bleAuthRow', st.authenticated ? 'Đã xác thực' : 'Chưa xác thực');
  setText('bleModeRow', liveState() ? 'Trực tiếp từ củ sạc' : 'Mô phỏng');
  const scan = document.getElementById('bleScanBtn');
  const scanAny = document.getElementById('bleScanAnyBtn');
  const disc = document.getElementById('bleDisconnectBtn');
  if (scan) scan.hidden = st.connected;
  if (scanAny) scanAny.hidden = st.connected;
  if (disc) disc.hidden = !st.connected;
  const note = document.getElementById('bleUnsupported');
  if (note) note.hidden = Boolean(st.supported);
}

/* ---------- Cài đặt củ sạc ---------- */

const SCENE_OPTIONS = [
  { id: 1, title: 'AI AUTO', sub: 'Tự động chia dòng' },
  { id: 2, title: 'APPLE FOCUS', sub: 'Ưu tiên Apple' },
  { id: 3, title: 'MAX PORT (ĐƠN)', sub: 'Dồn công suất 1 cổng' },
  { id: 4, title: 'BALANCED (ĐÔI)', sub: 'Cân bằng đa thiết bị' },
];
const TIMEOUT_OPTIONS = [
  { id: 5, label: '1 phút' },
  { id: 1, label: '5 phút' },
  { id: 2, label: '10 phút' },
  { id: 3, label: '30 phút' },
  { id: 4, label: 'Luôn bật' },
];

function settingsValues() {
  const live = liveState();
  const sim = state.settings;
  return {
    live: Boolean(live),
    scene: live && live.scene != null ? live.scene : sim.scene,
    timeout: live && live.screenTimeout != null ? live.screenTimeout : sim.timeout,
    offIdle: live && live.screenOffIdle != null ? live.screenOffIdle : sim.offIdle,
    dirLock: live && live.screenDirLock != null ? live.screenDirLock : sim.dirLock,
    usbLow: live && live.usbALowCurrent != null ? live.usbALowCurrent : sim.usbLow,
  };
}

function openSettingsSheet() {
  state.openId = null;
  state.sheetKind = 'settings';

  sheetEl.innerHTML = `
    <div class="sheet-head">
      <div>
        <div class="eyebrow">CÀI ĐẶT CỦ SẠC</div>
        <div class="sheet-title">Chế độ sạc & màn hình</div>
      </div>
      <button class="sheet-close" type="button" aria-label="Đóng">✕</button>
    </div>
    <div class="settings-block">
      <div class="eyebrow">CHẾ ĐỘ SẠC (4 CHẾ ĐỘ)</div>
      <div class="scene-list">
        ${SCENE_OPTIONS.map(
          (o) => `<button class="scene-option" type="button" data-scene="${o.id}"><strong>${o.title}</strong><span>${o.sub}</span></button>`
        ).join('')}
      </div>
    </div>
    <div class="settings-block">
      <div class="eyebrow">TỰ TẮT MÀN HÌNH</div>
      <div class="timeout-list">
        ${TIMEOUT_OPTIONS.map((o) => `<button class="timeout-chip" type="button" data-timeout="${o.id}">${o.label}</button>`).join('')}
      </div>
    </div>
    <div class="settings-block">
      <div class="eyebrow">CÔNG TẮC KHÁC</div>
      <div class="switch-row"><span>Tắt khi rảnh</span><button class="switch" id="setOffIdle" type="button" role="switch" aria-checked="false" aria-label="Tắt khi rảnh"></button></div>
      <div class="switch-row"><span>Khóa xoay màn hình</span><button class="switch" id="setDirLock" type="button" role="switch" aria-checked="false" aria-label="Khóa xoay màn hình"></button></div>
      <div class="switch-row"><span>Sạc nhỏ giọt cổng A</span><button class="switch" id="setUsbLow" type="button" role="switch" aria-checked="false" aria-label="Sạc nhỏ giọt cổng A"></button></div>
      <div class="switch-row"><span>Thông báo khi tới giờ / đổi giai đoạn</span><button class="switch" id="setNotify" type="button" role="switch" aria-checked="false" aria-label="Thông báo"></button></div>
    </div>
    <p class="ble-note" id="settingsNote">Cần kết nối Bluetooth và xác thực MiOT để đọc/ghi cài đặt xuống củ sạc; chưa kết nối thì các nút chỉ đổi trên giao diện (mô phỏng).</p>
  `;

  sheetEl.hidden = false;
  backdropEl.hidden = false;

  sheetEl.querySelector('.sheet-close').addEventListener('click', closeSheet);
  sheetEl.querySelectorAll('.scene-option').forEach((btn) => {
    btn.addEventListener('click', () => applySetting('scene', Number(btn.dataset.scene)));
  });
  sheetEl.querySelectorAll('.timeout-chip').forEach((btn) => {
    btn.addEventListener('click', () => applySetting('timeout', Number(btn.dataset.timeout)));
  });
  document.getElementById('setOffIdle').addEventListener('click', () => applySetting('offIdle', !settingsValues().offIdle));
  document.getElementById('setDirLock').addEventListener('click', () => applySetting('dirLock', !settingsValues().dirLock));
  document.getElementById('setUsbLow').addEventListener('click', () => applySetting('usbLow', !settingsValues().usbLow));
  document.getElementById('setNotify').addEventListener('click', () => {
    state.notifyEnabled = !state.notifyEnabled;
    if (state.notifyEnabled && typeof Notification !== 'undefined' && Notification.permission === 'default') {
      try {
        Notification.requestPermission();
      } catch (e) {
        /* notifications are optional */
      }
    }
    logLine('Thông báo: ' + (state.notifyEnabled ? 'bật' : 'tắt'));
    render();
    updateSettingsSheet();
  });

  updateSettingsSheet();
}

function applySetting(kind, value) {
  const ble = window.CuktechBLE;
  const live = liveState();
  logLine(`Cài đặt ${kind} → ${value}`);
  if (kind === 'scene') state.settings.scene = value;
  else if (kind === 'timeout') state.settings.timeout = value;
  else if (kind === 'offIdle') state.settings.offIdle = value;
  else if (kind === 'dirLock') state.settings.dirLock = value;
  else if (kind === 'usbLow') state.settings.usbLow = value;

  if (live && ble) {
    if (kind === 'scene') ble.setScene(value);
    else if (kind === 'timeout') ble.setScreenTimeout(value);
    else if (kind === 'offIdle') ble.setScreenOffIdle(value);
    else if (kind === 'dirLock') ble.setScreenDirLock(value);
    else if (kind === 'usbLow') ble.setUsbALowCurrent(value);
  }
  render();
  updateSettingsSheet();
}

function updateSettingsSheet() {
  if (state.sheetKind !== 'settings' || sheetEl.hidden) return;
  const values = settingsValues();
  sheetEl.querySelectorAll('.scene-option').forEach((btn) => {
    btn.classList.toggle('active', Number(btn.dataset.scene) === values.scene);
  });
  sheetEl.querySelectorAll('.timeout-chip').forEach((btn) => {
    btn.classList.toggle('active', Number(btn.dataset.timeout) === values.timeout);
  });
  const setSwitch = (id, on) => {
    const el = document.getElementById(id);
    if (el) el.setAttribute('aria-checked', String(Boolean(on)));
  };
  setSwitch('setOffIdle', values.offIdle);
  setSwitch('setDirLock', values.dirLock);
  setSwitch('setUsbLow', values.usbLow);
  setSwitch('setNotify', state.notifyEnabled);
  const note = document.getElementById('settingsNote');
  if (note) note.hidden = values.live;
}

function setMode(mode) {
  state.mode = mode;
  viewOverview.hidden = mode !== 'auto';
  viewPerf.hidden = mode !== 'perf';
  viewNight.hidden = mode !== 'night';
  document.querySelectorAll('.mode').forEach((b) => b.classList.toggle('active', b.dataset.mode === mode));

  // Qua đêm có công tắc riêng nên đổi tab không tự bật/tắt; rời tab Hiệu năng
  // (khi không bật Qua đêm) thì trả củ sạc về thiết lập thường.
  if (mode === 'night') {
    lastNightApplied = null;
    if (state.overnightEnabled) syncNightToDevice();
  } else if (!state.overnightEnabled) {
    restoreNormalOnDevice();
  }

  render();
  if (mode === 'perf' && !state.overnightEnabled) applyBoostToDevice(true);
}

// Master switch for the overnight mode: only when on are the stage settings
// sent to the charger; turning it off returns the charger to normal charging.
function setOvernight(enabled) {
  state.overnightEnabled = enabled;
  lastNightApplied = null;
  lastLoggedStage = null;
  logLine('Sạc qua đêm → ' + (enabled ? 'bật' : 'tắt'));
  if (enabled) {
    state.nightEnded = false;
    if (liveState()) {
      syncNightToDevice();
      notifyEvent('Qua đêm', 'Đã bật sạc qua đêm — áp dụng cho củ sạc');
    }
  } else {
    const ble = window.CuktechBLE;
    const live = liveState();
    if (ble && live) {
      if (live.scene !== 1) ble.setScene(1);
      if (live.usbALowCurrent === true) ble.setUsbALowCurrent(false);
      PORTS.forEach((p, i) => {
        if (p.on) ble.setCountdown(i + 1, 0);
      });
    }
  }
  render();
}

// Ends the overnight session: every port is switched off and the plan shows
// the final "Ngắt" step until the user starts again.
function endNight() {
  if (state.nightEnded) return;
  state.nightEnded = true;
  const live = liveState();
  PORTS.forEach((p, i) => {
    if (!p.on) return;
    if (live) {
      window.CuktechBLE.setPort(i + 1, false).then(() => {
        if (window.CuktechBLE) window.CuktechBLE.setCountdown(i + 1, 0);
      });
    } else {
      clearTimeout(detectTimers.get(p.id));
      p.detecting = false;
      p.on = false;
    }
  });
  applyNightStageToDevice(true);
  render();
}

// Hands the wake-up time to a real charger as a per-port countdown (PIID 9..12),
// so it switches off on its own even if the app is closed.
function syncNightToDevice() {
  const ble = window.CuktechBLE;
  if (!ble || !liveState() || !state.overnightEnabled || state.nightEnded) return;
  const remaining = Math.max(1, Math.min(1440, nightRemaining() || 1440));
  PORTS.forEach((p, i) => {
    if (p.on) ble.setCountdown(i + 1, remaining);
  });
  applyNightStageToDevice(true);
}

let lastNightApplied = null;

function sceneLabel(value) {
  if (value === 1) return 'AI AUTO';
  if (value === 2) return 'APPLE FOCUS';
  if (value === 3) return 'MAX PORT';
  if (value === 4) return 'BALANCED';
  return '—';
}

// Sends the real charger the settings that lower the load for the current
// overnight stage: PIID 5 selects the charging scene (AI AUTO for bulk,
// BALANCED for hold and trickle) and PIID 0x0F switches on the port-A
// low-current trickle during the trickle stage.
function applyNightStageToDevice(force) {
  const ble = window.CuktechBLE;
  const live = liveState();
  if (!ble || !live || !state.overnightEnabled) return;
  const stage = nightStage();
  const token = state.ai ? stage.index : 'plain';
  if (!force && lastNightApplied === token) return;
  lastNightApplied = token;
  const targetScene = !state.ai || stage.index === 0 || stage.index === 3 ? 1 : 4;
  const targetLow = state.ai && stage.index === 2;
  if (live.scene !== targetScene) ble.setScene(targetScene);
  if (live.usbALowCurrent !== targetLow) ble.setUsbALowCurrent(targetLow);
}

// Puts the charger back on its normal settings when leaving the overnight screen.
function restoreNormalOnDevice() {
  const ble = window.CuktechBLE;
  const live = liveState();
  lastNightApplied = null;
  lastBoostApplied = null;
  if (!ble || !live) return;
  if (live.scene !== 1) ble.setScene(1);
  if (live.usbALowCurrent === true) ble.setUsbALowCurrent(false);
}

let lastBoostApplied = null;

// Boost in the performance screen maps to the charger's MAX PORT scene
// (PIID 5 = 3); switching it off returns the charger to AI AUTO (1).
function applyBoostToDevice(force) {
  const ble = window.CuktechBLE;
  const live = liveState();
  if (!ble || !live || state.mode !== 'perf') return;
  const target = state.boost ? 3 : 1;
  if (!force && lastBoostApplied === target) return;
  lastBoostApplied = target;
  if (live.scene !== target) ble.setScene(target);
}

function restartNight() {
  state.nightEnded = false;
  state.wakeMin = (state.nowMin + 8 * 60) % 1440;
  PORTS.forEach((p) => {
    if (p.on) return;
    if (liveState()) togglePort(p.id, true);
    else {
      p.on = true;
      detect(p.id);
    }
  });
  syncNightToDevice();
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
  if (state.mode === 'perf') applyBoostToDevice(true);
});

els.aiSwitch.addEventListener('click', (e) => {
  e.preventDefault();
  state.ai = !state.ai;
  render();
  if (state.mode === 'night') applyNightStageToDevice(true);
});

document.getElementById('wakeDown').addEventListener('click', () => {
  state.wakeMin = (state.wakeMin - 30 + 1440) % 1440;
  render();
  if (state.mode === 'night') syncNightToDevice();
});

document.getElementById('wakeUp').addEventListener('click', () => {
  state.wakeMin = (state.wakeMin + 30) % 1440;
  render();
  if (state.mode === 'night') syncNightToDevice();
});

els.nightRestart.addEventListener('click', restartNight);

backdropEl.addEventListener('click', closeSheet);
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') closeSheet();
});

// Keeps ports, schedules and the running clock between visits, so a schedule
// set before leaving the app still fires afterwards.
const STORAGE_KEY = 'cuktech-10ultra-state-v1';
let lastSaveAt = 0;

function saveState(force) {
  const now = Date.now();
  if (!force && now - lastSaveAt < 400) return;
  lastSaveAt = now;
  const data = {
    savedAt: Date.now(),
    nowMin: state.nowMin,
    mode: state.mode,
    boost: state.boost,
    ai: state.ai,
    wakeMin: state.wakeMin,
    nightEnded: state.nightEnded,
    overnightEnabled: state.overnightEnabled,
    settings: state.settings,
    notifyEnabled: state.notifyEnabled,
    ports: PORTS.map((p) => ({
      id: p.id,
      on: p.on,
      deviceIdx: p.deviceIdx,
      timerOff: p.timerOff,
      timerOn: p.timerOn,
    })),
  };
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(data));
  } catch (e) {
    /* storage unavailable: the app still works for this session */
  }
}

function restoreState() {
  let data = null;
  try {
    data = JSON.parse(localStorage.getItem(STORAGE_KEY) || 'null');
  } catch (e) {
    data = null;
  }
  if (!data || typeof data !== 'object') return;

  if (typeof data.nowMin === 'number') state.nowMin = ((Math.floor(data.nowMin) % 1440) + 1440) % 1440;
  if (data.mode && MODES[data.mode]) state.mode = data.mode;
  state.boost = data.boost !== false;
  state.ai = data.ai !== false;
  if (typeof data.wakeMin === 'number') state.wakeMin = ((Math.floor(data.wakeMin) % 1440) + 1440) % 1440;
  state.nightEnded = data.nightEnded === true;
  state.overnightEnabled = data.overnightEnabled === true;
  if (data.settings && typeof data.settings === 'object') {
    state.settings = { ...state.settings, ...data.settings };
  }
  state.notifyEnabled = data.notifyEnabled === true;

  if (Array.isArray(data.ports)) {
    data.ports.forEach((sp) => {
      const p = PORTS.find((x) => x.id === sp.id);
      if (!p) return;
      p.on = Boolean(sp.on);
      if (Number.isInteger(sp.deviceIdx) && sp.deviceIdx >= 0 && sp.deviceIdx < DEVICE_CATALOG.length) {
        p.deviceIdx = sp.deviceIdx;
      }
      p.timerOff = Number.isInteger(sp.timerOff) ? sp.timerOff : null;
      p.timerOn = Number.isInteger(sp.timerOn) ? sp.timerOn : null;
    });
  }

  // The clock runs 60x while the page is open, so the same rate is applied to
  // the time that passed while it was closed, then every crossed schedule fires
  // in order.
  const savedAt = typeof data.savedAt === 'number' ? data.savedAt : Date.now();
  const missed = Math.max(0, Math.min(1440, Math.floor((Date.now() - savedAt) / 1000)));
  for (let i = 0; i < missed; i++) {
    state.nowMin = (state.nowMin + 1) % 1440;
    applyTimers();
    if (state.overnightEnabled && !state.nightEnded && nightRemaining() === 0) endNight();
  }
}

window.addEventListener('pagehide', () => saveState(true));
document.addEventListener('visibilitychange', () => {
  if (document.hidden) saveState(true);
});

document.getElementById('bleButton').addEventListener('click', openBleSheet);
els.settingsButton.addEventListener('click', openSettingsSheet);
if (els.overnightSwitch) {
  els.overnightSwitch.addEventListener('click', () => setOvernight(!state.overnightEnabled));
}

if (window.CuktechBLE) {
  window.CuktechBLE.onUpdate(() => {
    const st = window.CuktechBLE.state;
    if (st.status !== lastBleStatusLogged) {
      lastBleStatusLogged = st.status;
      logLine('BLE: ' + st.status);
    }
    if (lastAuthLogged === false && st.authenticated) {
      notifyEvent('Bluetooth', 'Đã xác thực CUKTECH — đang đọc số đo trực tiếp');
    }
    lastAuthLogged = st.authenticated;
    render();
    if (state.mode === 'perf') applyBoostToDevice(false);
    if (!sheetEl.hidden && state.sheetKind === 'ble') updateBleSheet();
    else if (!sheetEl.hidden && state.sheetKind === 'settings') updateSettingsSheet();
    else if (!sheetEl.hidden && state.sheetKind === 'port' && state.openId) openSheet(state.openId);
  });
}

els.chartLive.addEventListener('click', () => {
  state.chartMode = 'live';
  render();
});

els.chartHistory.addEventListener('click', () => {
  state.chartMode = 'history';
  render();
});

buildPorts();
buildBars();
buildAllocRows(allocListEl, allocRefs);
buildAllocRows(nightAllocListEl, nightAllocRefs);
buildPerfScenes();
loadHistory();
restoreState();
setMode(state.mode);
