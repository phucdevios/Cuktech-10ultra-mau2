/* Web Bluetooth bridge for the CUKTECH 10 Ultra charger (Xiaomi MiOT, service FE95).
   Follows the same handshake as the iOS app: auth 0xA4 → key exchange → token login
   (HKDF-SHA256 + HMAC) → AES-128-CCM frames on 001A / 001B. */
(function () {
  const SERVICE = '0000fe95-0000-1000-8000-00805f9b34fb';
  const CHAR = {
    firmware: '00000004-0000-1000-8000-00805f9b34fb',
    deviceInfo: '0000001c-0000-1000-8000-00805f9b34fb',
    authCtrl: '00000010-0000-1000-8000-00805f9b34fb',
    authData: '00000019-0000-1000-8000-00805f9b34fb',
    cmdSend: '0000001a-0000-1000-8000-00805f9b34fb',
    cmdRecv: '0000001b-0000-1000-8000-00805f9b34fb',
  };
  const TOKEN_KEY = 'cuktech-miot-token';
  const CHARGER_NAME = 'CUKTECH 10 Ultra';
  const CHARGER_PRODUCT_ID = 0x660e;
  const encoder = new TextEncoder();
  const ZERO_IV = new Uint8Array(16);

  const supported = typeof navigator !== 'undefined' && !!navigator.bluetooth;

  const listeners = [];
  const state = {
    supported,
    status: 'Chưa kết nối',
    deviceName: null,
    advertisedName: '',
    connected: false,
    authenticated: false,
    firmware: null,
    readings: {},
    protocols: {},
    mask: null,
    countdowns: {},
    scene: null,
    usbALowCurrent: null,
    screenTimeout: null,
    screenOffIdle: null,
    screenDirLock: null,
    tokenHex: '',
  };

  try {
    state.tokenHex = localStorage.getItem(TOKEN_KEY) || '';
  } catch (e) {
    /* storage unavailable */
  }

  function emit() {
    listeners.forEach((fn) => {
      try {
        fn(state);
      } catch (e) {
        /* ignore listener errors */
      }
    });
  }

  function setStatus(text) {
    state.status = text;
    emit();
  }

  const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

  // The charger advertises random MiBeacon-style names, so it is recognised by
  // the name hints or by product ID 0x660E in its FE95 beacon data — same rule
  // as the iOS app — and always shown as "CUKTECH 10 Ultra".
  function looksLikeChargerName(name) {
    const lower = String(name || '').toLowerCase();
    return lower.includes('cuktech') || lower.includes('njcuk') || lower.includes('ad1204');
  }

  function productIdFromBeacon(value) {
    if (!value || value.byteLength < 4) return null;
    const view = value instanceof DataView ? value : new DataView(value.buffer, value.byteOffset, value.byteLength);
    return view.getUint8(2) | (view.getUint8(3) << 8);
  }

  function watchBeacon(target) {
    if (!target || typeof target.watchAdvertisements !== 'function') return;
    target.addEventListener('advertisementreceived', (event) => {
      try {
        const serviceData = event.serviceData;
        if (!serviceData) return;
        let isCharger = false;
        serviceData.forEach((value, key) => {
          if (String(key).toLowerCase().includes('fe95') && productIdFromBeacon(value) === CHARGER_PRODUCT_ID) {
            isCharger = true;
          }
        });
        if (isCharger && state.deviceName !== CHARGER_NAME) {
          state.deviceName = CHARGER_NAME;
          emit();
        }
      } catch (e) {
        /* advertisement parsing is best effort */
      }
    });
    try {
      const watched = target.watchAdvertisements();
      if (watched && watched.catch) watched.catch(() => {});
    } catch (e) {
      /* watching advertisements is optional */
    }
  }

  function bytes(...list) {
    return new Uint8Array(list);
  }

  function concat(...parts) {
    const total = parts.reduce((sum, p) => sum + p.length, 0);
    const out = new Uint8Array(total);
    let at = 0;
    parts.forEach((p) => {
      out.set(p, at);
      at += p.length;
    });
    return out;
  }

  function eq(a, b) {
    if (!a || !b || a.length !== b.length) return false;
    let diff = 0;
    for (let i = 0; i < a.length; i++) diff |= a[i] ^ b[i];
    return diff === 0;
  }

  function u32le(value) {
    return new Uint8Array([value & 0xff, (value >>> 8) & 0xff, (value >>> 16) & 0xff, (value >>> 24) & 0xff]);
  }

  function fromHex(text) {
    const clean = String(text || '')
      .replace(/[\s:]/g, '')
      .toLowerCase();
    if (!/^[0-9a-f]{24}$/.test(clean)) return null;
    const out = new Uint8Array(12);
    for (let i = 0; i < 12; i++) out[i] = parseInt(clean.substr(i * 2, 2), 16);
    return out;
  }

  /* ---------- Crypto (same layout as CuktechCrypto.swift) ---------- */

  async function hkdf(token, salt, info, length) {
    const key = await crypto.subtle.importKey('raw', token, 'HKDF', false, ['deriveBits']);
    const bits = await crypto.subtle.deriveBits({ name: 'HKDF', hash: 'SHA-256', salt, info }, key, length * 8);
    return new Uint8Array(bits);
  }

  async function hmac(keyBytes, data) {
    const key = await crypto.subtle.importKey('raw', keyBytes, { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
    return new Uint8Array(await crypto.subtle.sign('HMAC', key, data));
  }

  async function aesBlock(keyBytes, block) {
    const key = await crypto.subtle.importKey('raw', keyBytes, { name: 'AES-CBC' }, false, ['encrypt']);
    const out = await crypto.subtle.encrypt({ name: 'AES-CBC', iv: ZERO_IV }, key, block);
    return new Uint8Array(out).slice(0, 16);
  }

  async function ccmAuthTag(plain, key, nonce, tagLength) {
    const flags = (((tagLength - 2) / 2) << 3) | 0x02;
    const b0 = new Uint8Array(16);
    b0[0] = flags;
    b0.set(nonce, 1);
    b0[13] = (plain.length >> 16) & 0xff;
    b0[14] = (plain.length >> 8) & 0xff;
    b0[15] = plain.length & 0xff;
    let mac = await aesBlock(key, b0);
    for (let offset = 0; offset < plain.length; offset += 16) {
      const block = new Uint8Array(16);
      block.set(plain.subarray(offset, Math.min(offset + 16, plain.length)));
      for (let i = 0; i < 16; i++) mac[i] ^= block[i];
      mac = await aesBlock(key, mac);
    }
    return mac.slice(0, tagLength);
  }

  function ccmCounterBlock(nonce, counter) {
    const block = new Uint8Array(16);
    block[0] = 0x02;
    block.set(nonce, 1);
    block[13] = (counter >> 16) & 0xff;
    block[14] = (counter >> 8) & 0xff;
    block[15] = counter & 0xff;
    return block;
  }

  async function ccmCryptCtr(input, key, nonce, startCounter) {
    const out = new Uint8Array(input.length);
    let counter = startCounter;
    for (let offset = 0; offset < input.length; offset += 16, counter++) {
      const stream = await aesBlock(key, ccmCounterBlock(nonce, counter));
      const end = Math.min(offset + 16, input.length);
      for (let i = offset; i < end; i++) out[i] = input[i] ^ stream[i - offset];
    }
    return out;
  }

  async function ccmEncrypt(plain, key, nonce, tagLength) {
    const mac = await ccmAuthTag(plain, key, nonce, tagLength);
    const s0 = await aesBlock(key, ccmCounterBlock(nonce, 0));
    const cipher = await ccmCryptCtr(plain, key, nonce, 1);
    const tag = mac.map((value, i) => value ^ s0[i]);
    return { cipher, tag };
  }

  async function ccmDecrypt(input, key, nonce, tagLength) {
    if (input.length < tagLength) throw new Error('Khung dữ liệu MiOT không hợp lệ.');
    const cipher = input.slice(0, input.length - tagLength);
    const supplied = input.slice(input.length - tagLength);
    const plain = await ccmCryptCtr(cipher, key, nonce, 1);
    const mac = await ccmAuthTag(plain, key, nonce, tagLength);
    const s0 = await aesBlock(key, ccmCounterBlock(nonce, 0));
    const expected = mac.map((value, i) => value ^ s0[i]);
    if (!eq(expected, supplied)) throw new Error('Xác thực mã hóa AES-CCM thất bại.');
    return plain;
  }

  async function deriveSession(token, appRandom, deviceRandom) {
    const salt = concat(appRandom, deviceRandom);
    const derived = await hkdf(token, salt, encoder.encode('mible-login-info'), 64);
    return {
      deviceKey: derived.slice(0, 16),
      appKey: derived.slice(16, 32),
      deviceIV: derived.slice(32, 36),
      appIV: derived.slice(36, 40),
    };
  }

  async function verifyDevice(session, deviceRandom, appRandom, supplied) {
    const expected = await hmac(session.deviceKey, concat(deviceRandom, appRandom));
    return eq(expected.slice(0, 32), supplied.slice(0, 32));
  }

  async function appProof(session, appRandom, deviceRandom) {
    const proof = await hmac(session.appKey, concat(appRandom, deviceRandom));
    return proof.slice(0, 32);
  }

  async function encryptFrame(session, plain, counter) {
    const nonce = concat(session.appIV, new Uint8Array(4), u32le(counter));
    const { cipher, tag } = await ccmEncrypt(plain, session.appKey, nonce, 4);
    return concat(cipher, tag);
  }

  async function decryptFrame(session, cipherAndTag, counter) {
    const nonce = concat(session.deviceIV, new Uint8Array(4), u32le(counter));
    return ccmDecrypt(cipherAndTag, session.deviceKey, nonce, 4);
  }

  /* ---------- BLE session ---------- */

  let device = null;
  let chars = {};
  let session = null;
  let sendCounter = 0;
  let deviceCounterHigh = 0;
  let lastDeviceCounterLow = 0;
  let miotSequence = 1;
  let commandInFlight = false;
  let isReceivingCommandFragments = false;
  let pollingTimer = null;
  let pollCycle = 0;
  const pendingPropertyValues = new Map();
  const propertyWaiters = new Map();

  function resetSession() {
    session = null;
    chars = {};
    queues.clear();
    waiters.clear();
    pendingPropertyValues.clear();
    propertyWaiters.clear();
    if (pollingTimer) {
      clearInterval(pollingTimer);
      pollingTimer = null;
    }
    state.connected = false;
    state.authenticated = false;
    state.deviceName = null;
    state.advertisedName = '';
    state.firmware = null;
    state.readings = {};
    state.protocols = {};
    state.mask = null;
    state.countdowns = {};
    state.scene = null;
    state.usbALowCurrent = null;
    state.screenTimeout = null;
    state.screenOffIdle = null;
    state.screenDirLock = null;
  }

  const queues = new Map();
  const waiters = new Map();

  function notify(name, data) {
    const waiter = waiters.get(name);
    if (waiter) {
      clearTimeout(waiter.timer);
      waiters.delete(name);
      waiter.resolve(data);
      return;
    }
    const q = queues.get(name) || [];
    if (q.length >= 100) q.shift();
    q.push(data);
    queues.set(name, q);
  }

  function waitNotification(name, timeoutMs) {
    const q = queues.get(name);
    if (q && q.length) return Promise.resolve(q.shift());
    return new Promise((resolve) => {
      const existing = waiters.get(name);
      if (existing) {
        clearTimeout(existing.timer);
        existing.resolve(null);
      }
      const timer = setTimeout(() => {
        const current = waiters.get(name);
        if (current && current.timer === timer) {
          waiters.delete(name);
          resolve(null);
        }
      }, timeoutMs || 4000);
      waiters.set(name, { resolve, timer });
    });
  }

  async function write(name, data) {
    const characteristic = chars[name];
    if (!characteristic) throw new Error('Thiếu kênh MiOT trên thiết bị này');
    const props = characteristic.properties || {};
    if (props.write && characteristic.writeValueWithResponse) {
      await characteristic.writeValueWithResponse(data);
    } else if (characteristic.writeValueWithoutResponse) {
      await characteristic.writeValueWithoutResponse(data);
    } else {
      await characteristic.writeValueWithResponse(data);
    }
  }

  function handleNotification(name, value) {
    const data = new Uint8Array(value.buffer.slice(value.byteOffset, value.byteOffset + value.byteLength));
    if (name === 'authData') notify('auth_data', data);
    else if (name === 'authCtrl') notify('auth_ctrl', data);
    else if (name === 'cmdSend') notify('cmd_send', data);
    else if (name === 'cmdRecv') {
      if (state.authenticated && !isReceivingCommandFragments) processCommandNotification(data);
      else notify('cmd_recv', data);
    }
  }

  /* ---------- MIoT frames ---------- */

  function buildMiotFrame(sequence, piid, value, typeOverride, lengthOverride) {
    let payload;
    let type;
    let opcode;
    if (value !== null && value !== undefined) {
      opcode = 0x00;
      if (typeOverride !== undefined && lengthOverride !== undefined) {
        type = typeOverride;
        payload = new Uint8Array(lengthOverride);
        for (let i = 0; i < lengthOverride; i++) payload[i] = (value >>> (8 * i)) & 0xff;
      } else if (value <= 0xff) {
        payload = bytes(value);
        type = 1;
      } else {
        payload = u32le(value);
        type = 5;
      }
    } else {
      opcode = 0x02;
      payload = bytes(0);
      type = 1;
    }
    const tl = (type << 12) | payload.length;
    const header = bytes(
      (11 + payload.length) & 0xff,
      0x20,
      sequence,
      0x00,
      opcode,
      0x01,
      0x02,
      piid & 0xff,
      (piid >> 8) & 0xff,
      tl & 0xff,
      (tl >> 8) & 0xff
    );
    return concat(header, payload);
  }

  function protoInfo(code, watts) {
    const map = {
      0: ['Chưa nhận diện', 'scan'],
      1: ['5V', 'pd30'],
      2: ['5V', 'pd30'],
      3: ['QC', 'qc'],
      4: ['AFC', 'qc'],
      5: ['FCP', 'qc'],
      6: ['SCP', 'qc'],
      7: ['PD', 'pd30'],
      8: ['PPS', 'pd30'],
      9: ['PPS', 'pd30'],
      10: ['UFCS', 'mi'],
      0x60: ['USB-A', 'qc'],
      0x70: ['QC', 'qc'],
      0x80: ['PD', 'pd30'],
    };
    const entry = map[code] || map[0];
    return { label: entry[0], key: entry[1], code, watts };
  }

  function applyProperty(piid, valueBytes, value) {
    if (piid >= 1 && piid <= 4) {
      let amps;
      let volts;
      if (valueBytes.length >= 4) {
        amps = valueBytes[2] / 10;
        volts = valueBytes[3] / 10;
      } else if (valueBytes.length >= 3) {
        amps = valueBytes[1] / 10;
        volts = valueBytes[2] / 10;
      } else {
        return;
      }
      state.readings[piid] = { watts: Math.round(amps * volts * 10) / 10, volts, amps, powered: valueBytes[0] !== 0 };
    } else if (piid === 16) {
      state.mask = value >>> 0;
    } else if (piid === 17 || piid === 18) {
      state.protocols[piid === 17 ? 1 : 3] = protoInfo((value >>> 24) & 0xff, (value >>> 16) & 0xff);
      state.protocols[piid === 17 ? 2 : 4] = protoInfo((value >>> 8) & 0xff, value & 0xff);
    } else if (piid >= 9 && piid <= 12) {
      state.countdowns[piid - 8] = value & 0xffff;
    } else if (piid === 5) {
      state.scene = value & 0xff;
    } else if (piid === 6) {
      state.screenTimeout = value & 0xff;
    } else if (piid === 0x0f) {
      state.usbALowCurrent = value !== 0;
    } else if (piid === 0x13) {
      state.screenOffIdle = value !== 0;
    } else if (piid === 0x14) {
      state.screenDirLock = value !== 0;
    }
  }

  async function processCommandNotification(packet) {
    if (packet.length < 4 || !session) return;
    let encrypted;
    if (packet[2] === 0x02) {
      try {
        await write('cmdRecv', bytes(0x00, 0x00, 0x03, 0x00));
      } catch (e) {
        /* ignore */
      }
      encrypted = packet.slice(4);
    } else if (packet[2] === 0x00 && packet.length >= 6) {
      const frameCount = Math.min(packet[4] | (packet[5] << 8), 100);
      try {
        await write('cmdRecv', bytes(0x00, 0x00, 0x01, 0x01));
      } catch (e) {
        /* ignore */
      }
      isReceivingCommandFragments = true;
      let payload = new Uint8Array(0);
      for (let i = 0; i < frameCount; i++) {
        const fragment = await waitNotification('cmd_recv', 3000);
        if (!fragment || fragment.length < 2) break;
        payload = concat(payload, fragment.slice(2));
      }
      isReceivingCommandFragments = false;
      try {
        await write('cmdRecv', bytes(0x00, 0x00, 0x01, 0x00));
      } catch (e) {
        /* ignore */
      }
      encrypted = payload;
    } else {
      return;
    }

    if (!encrypted || encrypted.length < 6) return;
    const low = encrypted[0] | (encrypted[1] << 8);
    if (low < lastDeviceCounterLow && lastDeviceCounterLow - low > 32768) {
      deviceCounterHigh = (deviceCounterHigh + 1) >>> 0;
    }
    lastDeviceCounterLow = low;
    const counter = (((deviceCounterHigh >>> 0) << 16) | low) >>> 0;

    let plain;
    try {
      plain = await decryptFrame(session, encrypted.slice(2), counter);
    } catch (e) {
      setStatus('Gói mã hóa không hợp lệ · Đang đồng bộ lại');
      return;
    }
    if (!plain || plain.length < 11 || plain[1] !== 0x20) return;

    const opcode = plain[4];
    const siid = plain[6];
    const piid = plain[7] | (plain[8] << 8);
    if (siid !== 2) return;

    let valueBytes;
    if (opcode === 0x03) {
      if (plain.length < 13) return;
      const length = plain[11];
      if (length > 0 && plain.length >= 13 + length) valueBytes = plain.slice(13, 13 + length);
      else if (plain.length > 13) valueBytes = plain.slice(13);
      else return;
    } else if (opcode === 0x04) {
      if (plain.length >= 11 && plain[9] > 0 && plain.length >= 11 + plain[9]) {
        valueBytes = plain.slice(11, 11 + plain[9]);
      } else if (plain.length >= 13 && plain[11] > 0 && plain.length >= 13 + plain[11]) {
        valueBytes = plain.slice(13, 13 + plain[11]);
      } else {
        return;
      }
    } else {
      return;
    }
    if (!valueBytes || !valueBytes.length) return;

    let value = 0;
    for (let i = 0; i < valueBytes.length; i++) value = (value | (valueBytes[i] << (8 * i))) >>> 0;

    if (opcode === 0x03) {
      const waiter = propertyWaiters.get(piid);
      if (waiter) {
        clearTimeout(waiter.timer);
        propertyWaiters.delete(piid);
        waiter.resolve(value);
      } else {
        pendingPropertyValues.set(piid, value);
      }
    }

    applyProperty(piid, valueBytes, value);
    emit();
  }

  async function getProperty(piid) {
    if (!state.authenticated || !session) return null;
    while (commandInFlight) await sleep(40);
    commandInFlight = true;
    try {
      const sequence = miotSequence;
      miotSequence = (miotSequence + 1) & 0xff;
      const frame = buildMiotFrame(sequence, piid, null);
      queues.set('cmd_send', []);
      const counter = sendCounter;
      const encrypted = await encryptFrame(session, frame, counter);
      const counterPrefix = bytes(counter & 0xff, (counter >>> 8) & 0xff);
      await write('cmdSend', bytes(0x00, 0x00, 0x00, 0x00, 0x01, 0x00));
      if (!eq(await waitNotification('cmd_send', 4000), bytes(0x00, 0x00, 0x01, 0x01))) return null;
      await write('cmdSend', concat(bytes(0x01, 0x00), counterPrefix, encrypted));
      sendCounter = (sendCounter + 1) >>> 0;
      if (!eq(await waitNotification('cmd_send', 4000), bytes(0x00, 0x00, 0x01, 0x00))) return null;
      if (pendingPropertyValues.has(piid)) {
        const value = pendingPropertyValues.get(piid);
        pendingPropertyValues.delete(piid);
        return value;
      }
      return await new Promise((resolve) => {
        const timer = setTimeout(() => {
          const current = propertyWaiters.get(piid);
          if (current && current.timer === timer) {
            propertyWaiters.delete(piid);
            resolve(null);
          }
        }, 5000);
        propertyWaiters.set(piid, { resolve, timer });
      });
    } catch (e) {
      return null;
    } finally {
      commandInFlight = false;
    }
  }

  async function setProperty(piid, value, typeOverride, lengthOverride) {
    if (!state.authenticated || !session) return false;
    while (commandInFlight) await sleep(40);
    commandInFlight = true;
    try {
      const sequence = miotSequence;
      miotSequence = (miotSequence + 1) & 0xff;
      const frame = buildMiotFrame(sequence, piid, value, typeOverride, lengthOverride);
      pendingPropertyValues.delete(piid);
      queues.set('cmd_send', []);
      const counter = sendCounter;
      const encrypted = await encryptFrame(session, frame, counter);
      const counterPrefix = bytes(counter & 0xff, (counter >>> 8) & 0xff);
      await write('cmdSend', bytes(0x00, 0x00, 0x00, 0x00, 0x01, 0x00));
      if (!eq(await waitNotification('cmd_send', 4000), bytes(0x00, 0x00, 0x01, 0x01))) return false;
      await write('cmdSend', concat(bytes(0x01, 0x00), counterPrefix, encrypted));
      sendCounter = (sendCounter + 1) >>> 0;
      if (!eq(await waitNotification('cmd_send', 4000), bytes(0x00, 0x00, 0x01, 0x00))) return false;
      await sleep(250);
      return true;
    } catch (e) {
      return false;
    } finally {
      commandInFlight = false;
    }
  }

  async function verifyValue(piid, expected) {
    for (let attempt = 0; attempt < 4; attempt++) {
      await sleep(attempt === 0 ? 150 : 450);
      pendingPropertyValues.delete(piid);
      const value = await getProperty(piid);
      if (value === expected) return true;
    }
    return false;
  }

  async function setPort(portIndex, enabled) {
    if (!state.authenticated) return false;
    let baseline = null;
    for (let attempt = 0; attempt < 3; attempt++) {
      if (attempt > 0) await sleep(350);
      pendingPropertyValues.delete(16);
      const value = await getProperty(16);
      if (value !== null && value !== undefined) {
        baseline = value;
        break;
      }
      setStatus('Không đọc được trạng thái các cổng · Đã hủy lệnh để bảo vệ cổng khác');
    }
    if (baseline === null) return false;
    const bit = 1 << (portIndex - 1);
    const updated = (enabled ? baseline | bit : baseline & ~bit) >>> 0;
    if (!(await setProperty(16, updated)) || !(await verifyValue(16, updated))) {
      setStatus('Chưa xác minh được trạng thái sau lệnh · Không báo thành công');
      return false;
    }
    state.mask = updated;
    emit();
    return true;
  }

  async function setCountdown(portIndex, minutes) {
    if (!state.authenticated) return false;
    if (!(portIndex >= 1 && portIndex <= 4)) return false;
    const clamped = Math.max(0, Math.min(1440, Math.round(minutes)));
    const piid = 8 + portIndex;
    if (!(await setProperty(piid, clamped, 3, 2))) return false;
    if (!(await verifyValue(piid, clamped))) return false;
    state.countdowns[portIndex] = clamped;
    emit();
    return true;
  }

  async function setScene(scene) {
    if (!state.authenticated) return false;
    const value = Math.max(1, Math.min(4, Math.round(scene)));
    if (!(await setProperty(5, value))) return false;
    if (!(await verifyValue(5, value))) return false;
    state.scene = value;
    emit();
    return true;
  }

  async function setUsbALowCurrent(enabled) {
    if (!state.authenticated) return false;
    const raw = enabled ? 1 : 0;
    if (!(await setProperty(0x0f, raw))) return false;
    if (!(await verifyValue(0x0f, raw))) return false;
    state.usbALowCurrent = Boolean(enabled);
    emit();
    return true;
  }

  async function setScreenTimeout(value) {
    if (!state.authenticated) return false;
    const timeout = Math.max(1, Math.min(5, Math.round(value)));
    if (!(await setProperty(6, timeout))) return false;
    if (!(await verifyValue(6, timeout))) return false;
    state.screenTimeout = timeout;
    emit();
    return true;
  }

  async function setFlagProperty(piid, key, enabled) {
    if (!state.authenticated) return false;
    const raw = enabled ? 1 : 0;
    if (!(await setProperty(piid, raw))) return false;
    if (!(await verifyValue(piid, raw))) return false;
    state[key] = Boolean(enabled);
    emit();
    return true;
  }

  function setScreenOffIdle(enabled) {
    return setFlagProperty(0x13, 'screenOffIdle', enabled);
  }

  function setScreenDirLock(enabled) {
    return setFlagProperty(0x14, 'screenDirLock', enabled);
  }

  async function refreshAllProperties() {
    for (const piid of [1, 2, 3, 4, 5, 6, 16, 17, 18, 0x0f, 0x13, 0x14, 9, 10, 11, 12]) {
      if (!state.authenticated) return;
      await getProperty(piid);
    }
  }

  function startPolling() {
    if (pollingTimer) clearInterval(pollingTimer);
    pollCycle = 0;
    pollingTimer = setInterval(async () => {
      if (!state.authenticated) return;
      await getProperty(3);
      await getProperty(4);
      if (pollCycle % 2 === 0) {
        await getProperty(1);
        await getProperty(2);
      }
      pollCycle++;
    }, 3000);
  }

  async function receiveAuthPayload() {
    const packet = await waitNotification('auth_data', 5000);
    if (!packet || packet.length < 4) return null;
    if (packet[2] === 0x02) {
      try {
        await write('authData', bytes(0x00, 0x00, 0x03, 0x00));
      } catch (e) {
        /* ignore */
      }
      return packet.slice(4);
    }
    if (packet[2] === 0x00 && packet.length >= 6) {
      const count = Math.min(packet[4] | (packet[5] << 8), 100);
      try {
        await write('authData', bytes(0x00, 0x00, 0x01, 0x01));
      } catch (e) {
        /* ignore */
      }
      let payload = new Uint8Array(0);
      for (let i = 0; i < count; i++) {
        const frame = await waitNotification('auth_data', 4000);
        if (!frame || frame.length < 2) break;
        payload = concat(payload, frame.slice(2));
      }
      try {
        await write('authData', bytes(0x00, 0x00, 0x01, 0x00));
      } catch (e) {
        /* ignore */
      }
      return payload;
    }
    return null;
  }

  async function drainInitialNotifications() {
    const pending = queues.get('cmd_recv') || [];
    queues.set('cmd_recv', []);
    for (const packet of pending) {
      await processCommandNotification(packet);
    }
  }

  async function authenticate(token) {
    if (state.authenticated) return;
    try {
      setStatus('Đang xác thực MiOT với CUKTECH…');
      queues.clear();
      await write('authCtrl', bytes(0xa4));
      const initResponse = await waitNotification('auth_data', 5000);
      if (!initResponse || initResponse.length < 3) throw new Error('Củ sạc không trả lời lệnh mở phiên');
      const initAck = new Uint8Array(initResponse);
      initAck[2] = (initAck[2] + 1) & 0xff;
      await write('authData', initAck);

      let keyExchange = await waitNotification('auth_data', 6000);
      if (keyExchange && keyExchange.length < 20 && keyExchange.length >= 3 && keyExchange[2] === 0x04) {
        keyExchange = await waitNotification('auth_data', 12000);
      }
      if (!keyExchange || keyExchange.length < 4) throw new Error('Không nhận được khoá của củ sạc');
      const placeholder = concat(bytes(0x00, 0x00, 0x05, 0x01), new Uint8Array(keyExchange.length - 4).fill(0xf2));
      await write('authData', placeholder);
      await sleep(600);
      queues.set('auth_data', []);

      if (chars.authCtrl && chars.authCtrl.properties && chars.authCtrl.properties.notify) {
        try {
          await chars.authCtrl.startNotifications();
        } catch (e) {
          /* already subscribed */
        }
      }
      await sleep(100);
      await write('authCtrl', bytes(0x24, 0x00, 0x00, 0x00));

      const appRandom = new Uint8Array(16);
      crypto.getRandomValues(appRandom);
      await write('authData', bytes(0x00, 0x00, 0x00, 0x0b, 0x01, 0x00));
      if (!eq(await waitNotification('auth_data', 4000), bytes(0x00, 0x00, 0x01, 0x01))) {
        throw new Error('Bắt tay bước 1 thất bại');
      }
      await write('authData', concat(bytes(0x01, 0x00), appRandom));
      if (!eq(await waitNotification('auth_data', 4000), bytes(0x00, 0x00, 0x01, 0x00))) {
        throw new Error('Bắt tay bước 2 thất bại');
      }

      const deviceRandomRaw = await receiveAuthPayload();
      const deviceHMACRaw = await receiveAuthPayload();
      if (!deviceRandomRaw || deviceRandomRaw.length < 16 || !deviceHMACRaw || deviceHMACRaw.length < 32) {
        throw new Error('Không nhận được nonce của củ sạc');
      }
      const deviceRandom = deviceRandomRaw.slice(0, 16);
      const suppliedHMAC = deviceHMACRaw.slice(0, 32);
      const sessionKeys = await deriveSession(token, appRandom, deviceRandom);
      if (!(await verifyDevice(sessionKeys, deviceRandom, appRandom, suppliedHMAC))) {
        throw new Error('Sai mã token · HMAC của củ sạc không khớp');
      }
      session = sessionKeys;

      await write('authData', bytes(0x00, 0x00, 0x00, 0x0a, 0x01, 0x00));
      if (!eq(await waitNotification('auth_data', 4000), bytes(0x00, 0x00, 0x01, 0x01))) {
        throw new Error('Đăng nhập bước 1 thất bại');
      }
      await write('authData', concat(bytes(0x01, 0x00), await appProof(sessionKeys, appRandom, deviceRandom)));
      await waitNotification('auth_data', 3000);

      let responseData = null;
      const deadline = Date.now() + 8000;
      while (Date.now() < deadline) {
        const packet = await waitNotification('auth_data', 1000);
        if (!packet) continue;
        if (packet.length >= 3 && packet[2] === 0x0d) {
          await write('authData', bytes(0x00, 0x00, 0x03, 0x00));
        } else if (packet.length >= 3 && packet[2] === 0x0c) {
          responseData = packet;
          await write('authData', bytes(0x00, 0x00, 0x03, 0x00));
          await write('authData', bytes(0x00, 0x00, 0x00, 0x0a, 0x01, 0x00));
        } else if (eq(packet, bytes(0x00, 0x00, 0x01, 0x01)) || eq(packet, bytes(0x00, 0x00, 0x01, 0x00))) {
          break;
        }
      }
      if (responseData && responseData.length > 3) {
        await write('authData', concat(bytes(0x01, 0x00, 0x0c), responseData.slice(3)));
        await waitNotification('auth_data', 3000);
      }

      const result = await waitNotification('auth_ctrl', 6000);
      if (!result || !result.length) throw new Error('Củ sạc không trả kết quả xác thực');
      const code = result[0];
      if (code !== 0x21 && code !== 0x11) {
        throw new Error('Củ sạc từ chối xác thực · mã 0x' + code.toString(16).toUpperCase().padStart(2, '0'));
      }

      state.authenticated = true;
      sendCounter = 0;
      deviceCounterHigh = 0;
      lastDeviceCounterLow = 0;
      setStatus('Đã xác thực CUKTECH · Đang đọc dữ liệu');
      await drainInitialNotifications();
      await refreshAllProperties();
      startPolling();
    } catch (err) {
      session = null;
      state.authenticated = false;
      setStatus('Không xác thực được MiOT: ' + (err && err.message ? err.message : err));
      emit();
    }
  }

  let userDisconnect = false;

  function onDisconnected() {
    resetSession();
    if (userDisconnect) {
      userDisconnect = false;
      setStatus('Đã ngắt kết nối');
    } else {
      setStatus('Mất kết nối · Bấm quét để ghép lại');
    }
    emit();
  }

  async function connect(acceptAll) {
    if (!supported) {
      setStatus('Trình duyệt này không hỗ trợ Web Bluetooth');
      return;
    }
    try {
      setStatus('Đang tìm CUKTECH 10 Ultra…');
      const options = acceptAll
        ? { acceptAllDevices: true, optionalServices: [SERVICE] }
        : { filters: [{ services: [SERVICE] }], optionalServices: [SERVICE] };
      const picked = await navigator.bluetooth.requestDevice(options);
      if (!picked) return;

      if (pollingTimer) {
        clearInterval(pollingTimer);
        pollingTimer = null;
      }
      if (device && device !== picked) {
        device.removeEventListener('gattserverdisconnected', onDisconnected);
        if (device.gatt && device.gatt.connected) device.gatt.disconnect();
      }

      device = picked;
      state.advertisedName = picked.name || '';
      state.deviceName = looksLikeChargerName(picked.name) ? CHARGER_NAME : picked.name || 'Thiết bị BLE';
      device.addEventListener('gattserverdisconnected', onDisconnected);
      watchBeacon(device);
      setStatus('Đang kết nối BLE…');

      const server = await device.gatt.connect();
      setStatus('Đã kết nối · Đang đọc dịch vụ FE95…');
      const service = await server.getPrimaryService(SERVICE);
      chars = {};

      const wanted = [
        ['authCtrl', CHAR.authCtrl],
        ['authData', CHAR.authData],
        ['cmdSend', CHAR.cmdSend],
        ['cmdRecv', CHAR.cmdRecv],
        ['deviceInfo', CHAR.deviceInfo],
        ['firmware', CHAR.firmware],
      ];
      for (const [name, uuid] of wanted) {
        try {
          chars[name] = await service.getCharacteristic(uuid);
        } catch (e) {
          /* characteristic missing */
        }
      }

      state.connected = true;
      emit();

      if (chars.firmware) {
        try {
          const value = await chars.firmware.readValue();
          const text = new TextDecoder().decode(value).replace(/[\u0000-\u001f]/g, '').trim();
          if (text) {
            state.firmware = text;
            emit();
          }
        } catch (e) {
          /* firmware is optional */
        }
      }

      for (const name of ['cmdRecv', 'cmdSend', 'authData', 'authCtrl']) {
        const characteristic = chars[name];
        if (!characteristic || !characteristic.properties || !characteristic.properties.notify) continue;
        characteristic.addEventListener('characteristicvaluechanged', (event) => handleNotification(name, event.target.value));
        try {
          await characteristic.startNotifications();
        } catch (e) {
          /* ignore */
        }
      }

      if (!chars.authCtrl || !chars.authData || !chars.cmdSend || !chars.cmdRecv) {
        setStatus('Thiết bị này không có kênh MiOT của củ sạc (thiếu 0010 / 0019 / 001A / 001B)');
        return;
      }

      // It exposes the charger's MiOT channels, so from here on it is named
      // CUKTECH 10 Ultra whatever the browser showed in its chooser.
      state.deviceName = CHARGER_NAME;
      emit();

      const token = fromHex(state.tokenHex);
      if (!token) {
        if (state.tokenHex) {
          setStatus('Đã kết nối CUKTECH · Token không hợp lệ (cần đúng 24 ký tự hex)');
        } else {
          setStatus('Đã kết nối CUKTECH · Bỏ qua bước nhập token');
        }
        return;
      }

      await sleep(500);
      await authenticate(token);
    } catch (err) {
      if (err && err.name === 'NotFoundError') setStatus('Đã huỷ chọn thiết bị');
      else if (err && err.name === 'SecurityError') setStatus('Cần bật Bluetooth và cho phép trình duyệt dùng Bluetooth');
      else setStatus('Lỗi Bluetooth: ' + (err && err.message ? err.message : err));
      if (!state.connected) resetSession();
    }
  }

  function disconnect() {
    if (pollingTimer) {
      clearInterval(pollingTimer);
      pollingTimer = null;
    }
    if (device && device.gatt && device.gatt.connected) {
      userDisconnect = true;
      device.gatt.disconnect();
    } else {
      resetSession();
      setStatus('Đã ngắt kết nối');
      emit();
    }
  }

  function setToken(text) {
    const clean = String(text || '')
      .replace(/[\s:]/g, '')
      .toLowerCase();
    state.tokenHex = clean;
    try {
      localStorage.setItem(TOKEN_KEY, clean);
    } catch (e) {
      /* storage unavailable */
    }
    emit();
    if (state.connected && !state.authenticated) {
      const token = fromHex(clean);
      if (token && chars.authData) authenticate(token);
    }
  }

  window.CuktechBLE = {
    state,
    connect,
    disconnect,
    setPort,
    setCountdown,
    setScene,
    setUsbALowCurrent,
    setScreenTimeout,
    setScreenOffIdle,
    setScreenDirLock,
    setToken,
    fromHex,
    onUpdate(fn) {
      listeners.push(fn);
    },
  };
})();
