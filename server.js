/* Small Node server for the web app:
   - serves the static front end (index.html, styles.css, app.js, bluetooth.js)
   - proxies the Xiaomi cloud login so the page can fetch the charger's MiOT token
     (the Xiaomi endpoints do not allow cross-origin browser requests).
   Login flow ported from Sources/XiaomiCloud.swift of the iOS app. */
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');

const PORT = Number(process.env.PORT || 8080);
const HOST = '0.0.0.0';
const APP_DIR = __dirname;

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.png': 'image/png',
};
const STATIC_FILES = new Set(['/index.html', '/styles.css', '/app.js', '/bluetooth.js', '/favicon.png', '/apple-touch-icon.png']);
const SERVERS = ['sg', 'de', 'cn', 'us', 'ru', 'tw', 'in', 'i2'];

const sessions = new Map();

/* ---------- helpers ---------- */

function randomString(length) {
  const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  let out = '';
  for (let i = 0; i < length; i++) out += chars[crypto.randomInt(chars.length)];
  return out;
}

function makeUserAgent() {
  return 'Android-7.1.1-1.0.0-ONEPLUS A3010-136-' + randomString(11) + ' MIIO/' + randomString(6);
}

function b64(buf) {
  return Buffer.from(buf).toString('base64');
}

function isToken(value) {
  return typeof value === 'string' && /^[0-9a-fA-F]{24}$/.test(value);
}

function parseXiaomiJson(text) {
  const cleaned = String(text || '')
    .replace(/&&&START&&&/g, '')
    .trim();
  try {
    const parsed = JSON.parse(cleaned);
    return parsed && typeof parsed === 'object' ? parsed : null;
  } catch (e) {
    return null;
  }
}

function collectCookies(jar, response) {
  let list = [];
  try {
    if (typeof response.headers.getSetCookie === 'function') {
      list = response.headers.getSetCookie();
    } else {
      const raw = response.headers.get('set-cookie');
      if (raw) list = raw.split(/,(?=\s*[^;=\s]+=)/);
    }
  } catch (e) {
    list = [];
  }
  for (const line of list) {
    const pair = String(line).split(';')[0];
    const index = pair.indexOf('=');
    if (index > 0) jar.set(pair.slice(0, index).trim(), pair.slice(index + 1).trim());
  }
}

function cookieHeader(jar) {
  return Array.from(jar.entries())
    .map(([key, value]) => key + '=' + value)
    .join('; ');
}

async function fetchWithCookies(url, options, jar, maxRedirects) {
  let current = url;
  let opts = { ...options, headers: { ...(options.headers || {}) } };
  let response = null;
  for (let i = 0; i < (maxRedirects || 6); i++) {
    opts.headers.Cookie = cookieHeader(jar);
    response = await fetch(current, { ...opts, redirect: 'manual' });
    collectCookies(jar, response);
    if (response.status >= 300 && response.status < 400) {
      const location = response.headers.get('location');
      if (!location) break;
      current = new URL(location, current).toString();
      opts = { ...opts, method: 'GET', body: undefined };
      continue;
    }
    break;
  }
  return response;
}

/* ---------- Xiaomi signing ---------- */

function rc4Process(key) {
  const state = new Uint8Array(256);
  for (let i = 0; i < 256; i++) state[i] = i;
  let j = 0;
  for (let i = 0; i < 256; i++) {
    j = (j + state[i] + key[i % key.length]) & 0xff;
    const tmp = state[i];
    state[i] = state[j];
    state[j] = tmp;
  }
  let i = 0;
  j = 0;
  return function process(data) {
    const out = Buffer.alloc(data.length);
    for (let k = 0; k < data.length; k++) {
      i = (i + 1) & 0xff;
      j = (j + state[i]) & 0xff;
      const tmp = state[i];
      state[i] = state[j];
      state[j] = tmp;
      out[k] = data[k] ^ state[(state[i] + state[j]) & 0xff];
    }
    return out;
  };
}

function rc4Context(signedNonce) {
  const key = Buffer.from(signedNonce, 'base64');
  const process = rc4Process(key);
  process(Buffer.alloc(1024)); // drop the first 1024 bytes, like ARC4 of token_extractor
  return process;
}

function rc4Encrypt(signedNonce, payload) {
  const process = rc4Context(signedNonce);
  return process(Buffer.from(payload, 'utf8')).toString('base64');
}

function rc4Decrypt(signedNonce, payload) {
  const process = rc4Context(signedNonce);
  const input = Buffer.from(String(payload).trim(), 'base64');
  return process(input).toString('utf8');
}

function makeNonce() {
  const bytes = Buffer.alloc(12);
  for (let i = 0; i < 8; i++) bytes[i] = crypto.randomInt(256);
  const minutes = Math.floor(Date.now() / 60000) >>> 0;
  bytes.writeUInt32BE(minutes, 8);
  return bytes.toString('base64');
}

function signedNonceFor(ssecurity, nonce) {
  const secret = Buffer.from(ssecurity, 'base64');
  const raw = Buffer.from(nonce, 'base64');
  return crypto.createHash('sha256').update(secret).update(raw).digest('base64');
}

function encSignature(url, signedNonce, pairs) {
  let rest = url;
  const com = url.indexOf('com');
  if (com >= 0) rest = url.slice(com + 3).replace('/app/', '/');
  const parts = ['POST', rest];
  for (const [key, value] of pairs) parts.push(key + '=' + value);
  parts.push(signedNonce);
  return crypto.createHash('sha1').update(parts.join('&'), 'utf8').digest('base64');
}

function apiCookieHeader(session) {
  const serviceToken = session.jar.get('serviceToken') || '';
  const userId = session.userId || session.jar.get('userId') || '';
  return [
    'userId=' + userId,
    'yetAnotherServiceToken=' + serviceToken,
    'serviceToken=' + serviceToken,
    'locale=en_GB',
    'timezone=GMT+02:00',
    'is_daylight=1',
    'dst_offset=3600000',
    'channel=MI_APP_STORE',
  ].join('; ');
}

async function apiCall(session, base, pathName, data) {
  const url = base + pathName;
  const nonce = makeNonce();
  const signedNonce = signedNonceFor(session.ssecurity, nonce);

  let pairs = [['data', data]];
  const hash = encSignature(url, signedNonce, pairs);
  pairs.push(['rc4_hash__', hash]);
  pairs = pairs.map(([key, value]) => [key, rc4Encrypt(signedNonce, value)]);
  const signature = encSignature(url, signedNonce, pairs);
  pairs.push(['signature', signature]);
  pairs.push(['ssecurity', session.ssecurity]);
  pairs.push(['_nonce', nonce]);

  const query = pairs.map(([key, value]) => encodeURIComponent(key) + '=' + encodeURIComponent(value)).join('&');
  const response = await fetch(url + '?' + query, {
    method: 'POST',
    headers: {
      'User-Agent': session.userAgent,
      'Accept-Encoding': 'identity',
      'Content-Type': 'application/x-www-form-urlencoded',
      'x-xiaomi-protocal-flag-cli': 'PROTOCAL-HTTP2',
      'MIOT-ENCRYPT-ALGORITHM': 'ENCRYPT-RC4',
      Cookie: apiCookieHeader(session),
    },
    signal: AbortSignal.timeout(20000),
  });
  const text = await response.text();
  if (response.status !== 200) throw new Error('HTTP ' + response.status);
  const decrypted = rc4Decrypt(signedNonce, text);
  const parsed = JSON.parse(decrypted);
  if (!parsed || typeof parsed !== 'object') throw new Error('bad_response');
  return parsed;
}

/* ---------- Login flow ---------- */

async function startQrSession() {
  const session = {
    id: crypto.randomBytes(8).toString('hex'),
    jar: new Map(),
    userAgent: makeUserAgent(),
    createdAt: Date.now(),
    lp: '',
    loginUrl: '',
    location: '',
    ssecurity: '',
    userId: '',
  };

  const millis = Date.now();
  const params = [
    ['_qrsize', '480'],
    ['qs', '%3Fsid%3Dxiaomiio%26_json%3Dtrue'],
    ['callback', 'https://sts.api.io.mi.com/sts'],
    ['_hasLogo', 'false'],
    ['sid', 'xiaomiio'],
    ['serviceParam', ''],
    ['_locale', 'en_GB'],
    ['_dc', String(millis)],
  ];
  const url = 'https://account.xiaomi.com/longPolling/loginUrl?' +
    params.map(([key, value]) => encodeURIComponent(key) + '=' + encodeURIComponent(value)).join('&');

  const response = await fetch(url, {
    headers: { 'User-Agent': session.userAgent },
    signal: AbortSignal.timeout(15000),
  });
  collectCookies(session.jar, response);
  const payload = parseXiaomiJson(await response.text());
  if (!payload || !payload.qr || !payload.lp || !payload.loginUrl) throw new Error('bad_response');

  session.lp = payload.lp;
  session.loginUrl = payload.loginUrl;
  session.timeout = payload.timeout || 300;
  sessions.set(session.id, session);

  return { session: session.id, qr: payload.qr, loginUrl: payload.loginUrl, timeout: session.timeout };
}

async function pollSession(session) {
  if (session.ssecurity && session.jar.get('serviceToken')) return { state: 'done' };

  if (!session.location) {
    let response;
    try {
      response = await fetch(session.lp, {
        headers: { 'User-Agent': session.userAgent, Cookie: cookieHeader(session.jar) },
        redirect: 'manual',
        signal: AbortSignal.timeout(9000),
      });
    } catch (e) {
      return { state: 'pending' };
    }
    collectCookies(session.jar, response);
    if (response.status !== 200) return { state: 'pending' };
    const payload = parseXiaomiJson(await response.text());
    if (!payload || !payload.ssecurity || !payload.location) return { state: 'expired' };
    session.ssecurity = String(payload.ssecurity);
    if (payload.userId !== undefined && payload.userId !== null) session.userId = String(payload.userId);
    session.location = String(payload.location);
  }

  try {
    const response = await fetchWithCookies(
      session.location,
      { method: 'GET', headers: { 'User-Agent': session.userAgent }, signal: AbortSignal.timeout(15000) },
      session.jar
    );
    if (response) await response.text();
  } catch (e) {
    return { state: 'error', message: 'Không lấy được service token từ Xiaomi' };
  }

  if (!session.userId && session.jar.get('userId')) session.userId = session.jar.get('userId');
  if (!session.jar.get('serviceToken')) return { state: 'error', message: 'Xiaomi không trả service token' };
  return { state: 'done' };
}

function textOf(value) {
  if (typeof value === 'string') return value;
  if (typeof value === 'number') return String(value);
  return '';
}

async function findCharger(session) {
  const candidates = [];
  for (const server of SERVERS) {
    const base = server === 'cn' ? 'https://api.io.mi.com/app' : 'https://' + server + '.api.io.mi.com/app';
    let homes;
    try {
      homes = await apiCall(session, base, '/v2/homeroom/gethome', '{"fg":true,"fetch_share":true,"fetch_share_dev":true,"limit":300,"app_ver":7}');
    } catch (e) {
      continue;
    }
    const homelist = homes && homes.result && Array.isArray(homes.result.homelist) ? homes.result.homelist : [];
    const found = [];
    for (const home of homelist) {
      const homeId = home && home.id;
      const ownerId = (home && home.uid) || Number(session.userId);
      if (!homeId || !ownerId) continue;
      let list;
      try {
        list = await apiCall(
          session,
          base,
          '/v2/home/home_device_list',
          '{"home_owner": ' + ownerId + ', "home_id": ' + homeId + ', "limit": 200, "get_split_device": true, "support_smart_home": true}'
        );
      } catch (e) {
        continue;
      }
      const devices = list && list.result && Array.isArray(list.result.device_info) ? list.result.device_info : [];
      for (const raw of devices) {
        const did = textOf(raw.did);
        const name = textOf(raw.name);
        const model = textOf(raw.model);
        const mac = textOf(raw.mac);
        let token = textOf(raw.token);
        const haystack = (name + ' ' + model).toLowerCase();
        const isCuktech = haystack.includes('cuktech') || haystack.includes('ad1204') ||
          haystack.includes('10 ultra') || haystack.includes('10ultra');
        if (isCuktech && !isToken(token) && did) {
          try {
            const keyResponse = await apiCall(session, base, '/v2/device/blt_get_beaconkey', '{"did":"' + did + '","pdid":1}');
            const result = keyResponse && keyResponse.result;
            const key = textOf(result && result.beaconkey) || textOf(result && result.key);
            if (isToken(key)) token = key;
          } catch (e) {
            /* beacon key is optional */
          }
        }
        if (isToken(token)) found.push({ did, name, model, mac, token, isCuktech });
      }
    }
    const match = found.find((device) => device.isCuktech);
    if (match) return match;
    candidates.push(...found);
  }
  return candidates[0] || null;
}

function cleanupSessions() {
  const cutoff = Date.now() - 15 * 60 * 1000;
  for (const [id, session] of sessions) {
    if (session.createdAt < cutoff) sessions.delete(id);
  }
}

/* ---------- HTTP server ---------- */

function sendJson(res, status, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(body);
}

const server = http.createServer(async (req, res) => {
  try {
    const url = new URL(req.url, 'http://localhost');
    cleanupSessions();

    if (url.pathname === '/api/xiaomi/qr' && req.method === 'POST') {
      try {
        sendJson(res, 200, await startQrSession());
      } catch (err) {
        sendJson(res, 502, { error: 'Không lấy được mã QR từ Xiaomi' });
      }
      return;
    }

    if (url.pathname === '/api/xiaomi/poll' && req.method === 'GET') {
      const session = sessions.get(url.searchParams.get('id') || '');
      if (!session) {
        sendJson(res, 200, { state: 'expired' });
        return;
      }
      sendJson(res, 200, await pollSession(session));
      return;
    }

    if (url.pathname === '/api/xiaomi/devices' && req.method === 'GET') {
      const session = sessions.get(url.searchParams.get('id') || '');
      if (!session || !session.jar.get('serviceToken')) {
        sendJson(res, 200, { error: 'not_logged_in' });
        return;
      }
      try {
        const device = await findCharger(session);
        if (!device) {
          sendJson(res, 200, { error: 'no_token' });
          return;
        }
        sendJson(res, 200, { token: device.token, name: device.name, model: device.model });
      } catch (err) {
        sendJson(res, 200, { error: 'Không đọc được danh sách thiết bị Xiaomi' });
      }
      return;
    }

    let file = url.pathname === '/' ? '/index.html' : url.pathname;
    if (!STATIC_FILES.has(file)) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Not found');
      return;
    }
    const fullPath = path.join(APP_DIR, file.slice(1));
    const data = await fs.promises.readFile(fullPath);
    res.writeHead(200, {
      'Content-Type': MIME[path.extname(fullPath)] || 'application/octet-stream',
      'Cache-Control': 'no-cache',
    });
    res.end(data);
  } catch (err) {
    sendJson(res, 500, { error: 'server_error' });
  }
});

server.listen(PORT, HOST, () => {
  console.log('CUKTECH app server listening on ' + HOST + ':' + PORT);
});
